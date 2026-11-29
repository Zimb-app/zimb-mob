// Synchronisation incrémentale des catalogues (README de zimb-api,
// « Synchronisation »).
//
// Mode « manifeste » (tv, play, cine) : lire manifeste.json ; à jour si la
// révision locale est la même ; sinon appliquer les journaux r+1 … revision
// tant que r ≥ rattrapable_depuis ; sinon télécharger catalogue.json.
//
// Mode « curseur » (news) : api_v1_changements depuis le curseur gardé,
// tant que `suite` vaut true ; les histoires vues pour la dernière fois il y
// a plus de 7 jours sont oubliées.

import 'api.dart';
import 'magasin.dart';
import 'modeles.dart';

enum ModeResultat { aJour, journaux, complet, curseur }

class ResultatSynchro {
  const ResultatSynchro({
    required this.projet,
    required this.mode,
    this.ajouts = const [],
    this.modifs = 0,
    this.suppressions = 0,
    this.revision,
  });

  final String projet;
  final ModeResultat mode;

  /// Ids des éléments ajoutés pendant cette synchronisation.
  final List<String> ajouts;
  final int modifs;
  final int suppressions;
  final int? revision;

  @override
  String toString() =>
      'ResultatSynchro($projet, $mode, +${ajouts.length} ~$modifs -$suppressions, r$revision)';
}

class Synchro {
  Synchro(this.api, this.magasin, {DateTime Function()? horloge})
      : _maintenant = horloge ?? DateTime.now;

  final ZimbApi api;
  final Magasin magasin;
  final DateTime Function() _maintenant;

  /// Conditions TMDB : pas de données gardées plus de 6 mois. Le catalogue
  /// complet est donc retéléchargé tous les 150 jours, même s'il est à jour
  /// par les journaux, et une catégorie non synchronisée depuis 180 jours est
  /// effacée ([purgerPerimes]).
  static const Duration renouvellementComplet = Duration(days: 150);
  static const Duration peremption = Duration(days: 180);

  /// news : une histoire dont `details.derniere_vue` a plus de 7 jours est oubliée.
  static const Duration oubliHistoires = Duration(days: 7);

  /// Au plus tant de pages de changements par synchronisation (100 par page).
  static const int pagesMax = 30;

  Future<ResultatSynchro> categorie(Categorie c) {
    final s = c.synchronisation;
    if (s.parManifeste) return _parManifeste(c, s.manifeste!);
    if (s.parCurseur) return _parCurseur(c, s.changements!);
    return _complet(c, c.catalogue, null, const EtatLocal());
  }

  /// Efface les catégories dont la dernière synchronisation date de plus de
  /// [peremption] (données TMDB : 6 mois au plus).
  Future<List<String>> purgerPerimes(Iterable<String> projets) async {
    final effaces = <String>[];
    for (final p in projets) {
      final e = await magasin.etat(p);
      final le = e.synchroLe;
      if (le != null && _maintenant().difference(le) > peremption) {
        await magasin.vider(p);
        await magasin.ecrireEtat(p, const EtatLocal());
        effaces.add(p);
      }
    }
    return effaces;
  }

  Future<ResultatSynchro> _parManifeste(Categorie c, String adresse) async {
    final m = await api.manifeste(adresse);
    final etat = await magasin.etat(c.id);
    final r = etat.revision;
    final maintenant = _maintenant();
    final completVieux =
        etat.completLe == null || maintenant.difference(etat.completLe!) > renouvellementComplet;

    if (r != null && r == m.revision && !completVieux) {
      await magasin.ecrireEtat(c.id, etat.copie(synchroLe: maintenant, maj: m.maj));
      return ResultatSynchro(projet: c.id, mode: ModeResultat.aJour, revision: r);
    }

    if (r != null && r < m.revision && r >= m.rattrapableDepuis && !completVieux) {
      try {
        // Tout lire d'abord, puis appliquer dans l'ordre : un journal manquant
        // fait repartir du catalogue complet sans état intermédiaire.
        final journaux = <Journal>[
          for (var n = r + 1; n <= m.revision; n++) await api.journal(m.adresseJournal(n, adresse)),
        ];
        final ajouts = <String>[];
        var modifs = 0, suppressions = 0;
        for (final j in journaux) {
          await magasin.enregistrer(c.id, [...j.ajouts, ...j.modifs]);
          await magasin.supprimer(j.suppressions);
          ajouts.addAll(j.ajouts.map((e) => '${e['id']}'));
          modifs += j.modifs.length;
          suppressions += j.suppressions.length;
        }
        await magasin.ecrireEtat(
          c.id,
          etat.copie(revision: m.revision, maj: m.maj, synchroLe: maintenant),
        );
        return ResultatSynchro(
          projet: c.id,
          mode: ModeResultat.journaux,
          ajouts: ajouts,
          modifs: modifs,
          suppressions: suppressions,
          revision: m.revision,
        );
      } on ErreurApi {
        // Journal introuvable : on repart du catalogue complet.
      }
    }
    return _complet(c, m.catalogue, m, etat);
  }

  Future<ResultatSynchro> _complet(Categorie c, String adresse, Manifeste? m, EtatLocal etat) async {
    final avant = {for (final e in await magasin.elements(c.id)) '${e['id']}'};
    final (revision, elements) = await api.catalogue(adresse);
    await magasin.remplacer(c.id, elements);
    final maintenant = _maintenant();
    await magasin.ecrireEtat(
      c.id,
      EtatLocal(
        revision: revision ?? m?.revision,
        maj: m?.maj,
        synchroLe: maintenant,
        completLe: maintenant,
      ),
    );
    final ids = elements.map((e) => '${e['id']}').toSet();
    return ResultatSynchro(
      projet: c.id,
      mode: ModeResultat.complet,
      ajouts: avant.isEmpty ? const [] : ids.difference(avant).toList(),
      suppressions: avant.isEmpty ? 0 : avant.difference(ids).length,
      revision: revision ?? m?.revision,
    );
  }

  Future<ResultatSynchro> _parCurseur(Categorie c, String adresse) async {
    final etat = await magasin.etat(c.id);
    final maintenant = _maintenant();
    var depuis = etat.curseur?['depuis'] as String?;
    var apresId = etat.curseur?['apres_id'] as int?;
    final curseurVieux = depuis == null ||
        maintenant.difference(DateTime.tryParse(depuis) ?? DateTime(2000)) > oubliHistoires;

    final ajouts = <String>[];
    final connus = {for (final e in await magasin.elements(c.id)) '${e['id']}'};
    void noter(List<Map<String, dynamic>> elements) {
      for (final e in elements) {
        final id = '${e['id']}';
        if (connus.add(id)) ajouts.add(id);
      }
    }

    if (curseurVieux) {
      // Premier lancement ou longue absence : les dernières histoires
      // (api_v1_catalogue), puis les changements des dernières 48 heures.
      depuis = null;
      apresId = null;
      if (c.catalogue.isNotEmpty) {
        final (_, elements) = await api.catalogue(c.catalogue);
        await magasin.enregistrer(c.id, elements);
        noter(elements);
      }
    }

    var pages = 0;
    Changements ch;
    do {
      ch = await api.changements(adresse, depuis: depuis, apresId: apresId);
      await magasin.enregistrer(c.id, ch.elements);
      noter(ch.elements);
      if (ch.depuis != null) {
        depuis = ch.depuis;
        apresId = ch.apresId;
      }
      pages++;
    } while (ch.suite && ch.elements.isNotEmpty && pages < pagesMax);

    // Oubli des histoires dont la dernière apparition a plus de 7 jours.
    final limite = maintenant.subtract(oubliHistoires);
    final oublies = <String>[];
    for (final e in await magasin.elements(c.id)) {
      final details = e['details'];
      final vue = details is Map ? DateTime.tryParse('${details['derniere_vue'] ?? ''}') : null;
      if (vue != null && vue.isBefore(limite)) oublies.add('${e['id']}');
    }
    await magasin.supprimer(oublies);

    await magasin.ecrireEtat(
      c.id,
      etat.copie(
        synchroLe: maintenant,
        completLe: curseurVieux ? maintenant : null,
        curseur: depuis == null ? null : {'depuis': depuis, 'apres_id': apresId},
      ),
    );
    return ResultatSynchro(
      projet: c.id,
      mode: ModeResultat.curseur,
      ajouts: ajouts,
      suppressions: oublies.length,
    );
  }
}
