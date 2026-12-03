// Accueil : un coup d'œil quotidien (DESIGN.md, « Le programme de la
// semaine »). Le logo, ce qui est arrivé depuis la dernière visite, puis une
// rubrique par catégorie (logique du hub zimb.app : nouveautés, « Déjà vu
// cette semaine », « Voir les N autres »), avec le geste propre au ciné (la
// grille horaire de « Ce soir au ciné ») et aux actus (la une).

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../app.dart';
import '../declinaisons/declinaison.dart';
import '../donnees/cine.dart';
import '../donnees/depot.dart';
import '../donnees/modeles.dart';
import '../donnees/visites.dart';
import '../outils/dates.dart';
import '../theme/jetons.dart';
import '../widgets/communs.dart';
import '../widgets/logo.dart';
import '../widgets/mention.dart';
import '../widgets/rubrique.dart';
import '../widgets/vignette.dart';

class AccueilEcran extends StatefulWidget {
  const AccueilEcran({super.key});

  @override
  State<AccueilEcran> createState() => _AccueilEcranState();
}

class _AccueilEcranState extends State<AccueilEcran> {
  /// Catégories dont on a demandé « Voir les N autres de la semaine ».
  final Set<String> _ouvertes = {};

  @override
  Widget build(BuildContext context) {
    final depot = context.watch<Depot>();
    final visites = context.watch<Visites>();
    final index = depot.index;
    final rubriques = <Widget>[];
    if (index != null) {
      for (final c in index.categories) {
        // La grille horaire du ciné passe avant les nouveautés du programme.
        if (c.id == 'cine') rubriques.add(_CeSoir(depot: depot, categorie: c));
        if (c.nouveautes != null || c.synchronisation.parCurseur) {
          rubriques.add(
            _RubriqueCategorie(
              categorie: c,
              depot: depot,
              visites: visites,
              tout: _ouvertes.contains(c.id),
              onTout: () => setState(() => _ouvertes.add(c.id)),
            ),
          );
        }
      }
    }
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: Z.encre,
          backgroundColor: Z.papier,
          onRefresh: depot.rafraichir,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Mesures.gouttiere),
                sliver: SliverList.list(
                  children: [
                    _Entete(jour: depot.maintenant()),
                    if (index == null)
                      MessageEtat(
                        depot.erreurIndex ?? 'Chargement de l’index…',
                        icone: depot.erreurIndex == null ? Icons.downloading : Icons.cloud_off,
                        action: depot.erreurIndex == null
                            ? null
                            : OutlinedButton(onPressed: depot.rafraichir, child: Text('Réessayer'.toUpperCase())),
                      )
                    else ...[
                      _Raccourcis(index: index, depot: depot, visites: visites),
                      _Visite(depot: depot, visites: visites),
                      for (final r in rubriques) ...[r, const SizedBox(height: 10)],
                      _Pied(index: index, depot: depot),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Le logo, et la date du jour comme en tête d'un programme ; filet d'encre
/// de 1 px dessous.
class _Entete extends StatelessWidget {
  const _Entete({required this.jour});
  final DateTime jour;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: Z.encre, width: Mesures.filet),
      ),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(
        children: [
          const LogoZimb(hauteur: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              majuscule(dateJour(jour)),
              textAlign: TextAlign.end,
              style: Textes.meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Les catalogues, en une rangée de liens sous l'en-tête : le nom de la
/// catégorie et le nombre de nouveautés en mono.
class _Raccourcis extends StatelessWidget {
  const _Raccourcis({required this.index, required this.depot, required this.visites});
  final ZimbIndex index;
  final Depot depot;
  final Visites visites;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: Z.filet)),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (i, c) in index.categories.indexed)
            _Raccourci(
              categorie: c,
              neufs: depot.nouveautes[c.id]?.where(visites.estNeuf).length ?? 0,
              dernier: i == index.categories.length - 1,
            ),
        ],
      ),
    ),
  );
}

class _Raccourci extends StatelessWidget {
  const _Raccourci({required this.categorie, required this.neufs, required this.dernier});
  final Categorie categorie;
  final int neufs;
  final bool dernier;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label:
        '${categorie.nom}${neufs > 0 ? ', $neufs ${neufs > 1 ? 'nouveautés' : 'nouveauté'}' : ''} : ouvrir le catalogue',
    excludeSemantics: true,
    child: InkWell(
      onTap: () => context.go('/c/${categorie.id}'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Mesures.cible),
        child: Padding(
          padding: EdgeInsets.only(right: dernier ? 4 : 18),
          child: Center(
            widthFactor: 1,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: categorie.nom.toUpperCase()),
                  if (neufs > 0) ...[const TextSpan(text: ' '), TextSpan(text: '$neufs', style: Textes.chiffres())],
                ],
              ),
              style: Textes.label(),
            ),
          ),
        ),
      ),
    ),
  );
}

/// « 421 nouveautés depuis votre dernière visite », la date de cette visite
/// et le bouton « Marquer comme vu » (cadre d'encre).
class _Visite extends StatelessWidget {
  const _Visite({required this.depot, required this.visites});
  final Depot depot;
  final Visites visites;

  @override
  Widget build(BuildContext context) {
    final total = depot.nouveautes.values.fold<int>(0, (s, l) => s + (l?.where(visites.estNeuf).length ?? 0));
    final ref = visites.reference;
    final phrase = Textes.serif(20, FontWeight.w400, interligne: 1.2);
    final TextSpan texte;
    if (ref == null) {
      texte = const TextSpan(text: 'Première visite : les nouveautés de la semaine');
    } else if (total == 0) {
      texte = const TextSpan(text: 'Rien de neuf depuis votre dernière visite');
    } else {
      texte = TextSpan(
        children: [
          TextSpan(
            text: '$total ${total > 1 ? 'nouveautés' : 'nouveauté'}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const TextSpan(text: ' depuis votre dernière visite'),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(texte, style: phrase),
          Row(
            children: [
              Expanded(child: Text(ref == null ? 'Bienvenue' : majuscule(dateLongue(ref)), style: Textes.meta)),
              if (ref == null || total > 0) ...[
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: total == 0 ? null : visites.marquerVu,
                  child: Text('Marquer comme vu'.toUpperCase()),
                ),
              ] else
                const SizedBox(height: Mesures.cible),
            ],
          ),
        ],
      ),
    );
  }
}

/// La vignette d'un élément de liste, d'après la déclinaison de sa catégorie.
FormeListe formeListe(ZimbElement e) => switch (declinaisonDe(e.projet).forme(e)) {
  FormeVignette.affiche => FormeListe.affiche,
  FormeVignette.carree => e.type == 'jeu' ? FormeListe.icone : FormeListe.carree,
  FormeVignette.bandeau => FormeListe.carree,
  FormeVignette.sans => FormeListe.aucune,
};

int _sources(ZimbElement e) => e.details['nb_sources'] is int ? e.details['nb_sources'] as int : 0;

class _RubriqueCategorie extends StatelessWidget {
  const _RubriqueCategorie({
    required this.categorie,
    required this.depot,
    required this.visites,
    required this.tout,
    required this.onTout,
  });

  final Categorie categorie;
  final Depot depot;
  final Visites visites;
  final bool tout;
  final VoidCallback onTout;

  bool get _actus => categorie.synchronisation.parCurseur;

  @override
  Widget build(BuildContext context) {
    final c = categorie;
    final charge = depot.nouveautes.containsKey(c.id);
    final liste = depot.nouveautes[c.id];
    final maintenant = depot.maintenant();
    final section = liste == null ? null : SectionNouveautes.decouper(liste, visites.estNeuf, tout: tout);
    final d = declinaisonDe(c.id);

    Widget element(Nouveaute n, {required bool vu, bool une = false}) {
      final e = depot.element(n.element.id) ?? n.element;
      final forme = formeListe(e);
      final sur = _surtitre(e);
      final moment = quand(n.ajouteLe, maintenant: maintenant);
      return ElementListe(
        titre: e.titre,
        onTap: () => ouvrirFiche(context, e),
        vignette: forme == FormeListe.aucune ? null : VignetteListe(element: e, forme: forme),
        meta: _actus ? _metaActus(e) : e.sousTitre,
        texte: une ? e.description : null,
        styleTitre: une ? Textes.une : null,
        labels: [
          if (sur.isNotEmpty) Text(sur.toUpperCase(), style: Textes.label(vu ? Z.gris : c.encre)),
          Text(moment.toUpperCase(), style: Textes.label(Z.gris)),
          // Seuls les états vérifiés : « à vérifier » sur presque chaque ligne
          // ne dirait rien, et l'ocre attirerait l'œil pour rien.
          if (d.badgeNc && e.dispoNc != null) PuceNc(e.dispoNc, eteinte: vu),
        ],
      );
    }

    final corps = <Widget>[];
    void message(String texte) => corps.add(
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(texte, style: Textes.meta),
      ),
    );

    if (!charge) {
      message('Chargement…');
    } else if (section == null) {
      message("Indisponible pour l'instant.");
    } else if (liste!.isEmpty) {
      message('Rien cette semaine.');
    } else {
      var neufs = section.neufs;
      var vus = section.vus;
      // Actus : la une, l'histoire la plus suivie (le plus de sources), en tête.
      Nouveaute? une;
      if (_actus) {
        final pool = neufs.isNotEmpty ? neufs : vus;
        if (pool.isNotEmpty) {
          une = pool.reduce(
            (a, b) =>
                _sources(depot.element(b.element.id) ?? b.element) > _sources(depot.element(a.element.id) ?? a.element)
                ? b
                : a,
          );
          if (neufs.isNotEmpty) {
            neufs = [une, ...neufs.where((x) => !identical(x, une))];
          } else {
            vus = [une, ...vus.where((x) => !identical(x, une))];
          }
        }
      }
      if (section.nbNeufs == 0 && visites.reference != null) {
        message('Rien de neuf depuis votre dernière visite.');
      }
      for (final n in neufs) {
        corps.add(element(n, vu: false, une: identical(n, une)));
      }
      if (vus.isNotEmpty) corps.add(const SeparateurVu('Déjà vu cette semaine'));
      for (final n in vus) {
        corps.add(element(n, vu: true, une: neufs.isEmpty && identical(n, une)));
      }
    }
    if (c.id == 'tv' && depot.departs.isNotEmpty) {
      corps.add(_Departs(depot.departs, visites));
    }
    if (section != null && section.reste > 0) {
      corps.add(
        Align(
          alignment: Alignment.centerLeft,
          child: LienAction(
            section.reste == 1 ? 'Voir le dernier de la semaine' : 'Voir les ${section.reste} autres de la semaine',
            onTap: onTout,
          ),
        ),
      );
    }
    final n = section?.nbNeufs ?? 0;
    return Rubrique(
      titre: c.nom,
      couleur: c.encre,
      compteur: n == 0 ? null : (_actus ? '$n nouvelle${n > 1 ? 's' : ''}' : '$n nouveau${n > 1 ? 'x' : ''}'),
      action: 'Tout voir',
      onAction: () => context.go('/c/${c.id}'),
      semantiqueAction: 'Tout voir : ${c.nom}',
      enfants: corps,
    );
  }

  /// La première étiquette qui n'est pas déjà dans le sous-titre (phase d'un
  /// jeu, plateforme…), sinon le type ; la rubrique pour les actus.
  String _surtitre(ZimbElement e) {
    if (e.projet == 'news') return majuscule('${e.details['categorie'] ?? ''}');
    final sous = e.sousTitre ?? '';
    for (final t in e.etiquettes) {
      if (t != "Aujourd'hui" && !sous.contains(t)) return t;
    }
    return depot.index?.nomType(e.type) ?? e.type;
  }

  String? _metaActus(ZimbElement e) {
    final n = _sources(e);
    return n == 0 ? e.sousTitre : '$n ${n > 1 ? 'sources' : 'source'}';
  }
}

/// « Partis récemment des plateformes » (departs.json de tv) : ceux d'avant
/// la dernière visite en gris note.
class _Departs extends StatelessWidget {
  const _Departs(this.departs, this.visites);
  final List<Depart> departs;
  final Visites visites;

  @override
  Widget build(BuildContext context) {
    final ref = visites.reference == null ? '' : jourNoumea(visites.reference!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SeparateurVu('Partis récemment des plateformes'),
        for (final d in departs.take(6))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: d.titre,
                    style: Textes.serif(16, FontWeight.w500, couleur: d.date.compareTo(ref) > 0 ? Z.encre : Z.gris),
                  ),
                  TextSpan(
                    text: '  ${[if (d.plateforme.isNotEmpty) d.plateforme, dateCourte(lireDate(d.date)!)].join(', ')}',
                    style: Textes.meta,
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
      ],
    );
  }
}

/// « Ce soir au ciné » : la grille horaire, le geste propre au ciné. Une ligne
/// par film, une colonne de mono par cinéma ; les séances passées en gris
/// note, les suivantes à l'encre. Après la dernière séance, celles de demain.
class _CeSoir extends StatelessWidget {
  const _CeSoir({required this.depot, required this.categorie});
  final Depot depot;
  final Categorie categorie;

  static const int lignes = 8;

  @override
  Widget build(BuildContext context) {
    final maintenant = depot.maintenant();
    final aujourdhui = jourNoumea(maintenant);
    final demain = jourNoumea(maintenant.add(const Duration(days: 1)));

    List<(ZimbElement, List<Seance>)> films(String jour) {
      final r = <(ZimbElement, List<Seance>)>[];
      for (final e in depot.elements('cine')) {
        final s = SeancesCine.duFilm(e, depot.seances).where((s) => s.jour == jour).toList();
        if (s.any((x) => !x.debut.isBefore(maintenant))) r.add((e, s));
      }
      DateTime prochaine(List<Seance> l) => l.firstWhere((x) => !x.debut.isBefore(maintenant)).debut;
      r.sort((a, b) => prochaine(a.$2).compareTo(prochaine(b.$2)));
      return r;
    }

    var jour = aujourdhui;
    var liste = films(aujourdhui);
    if (liste.isEmpty) {
      jour = demain;
      liste = films(demain);
    }
    if (liste.isEmpty) return const SizedBox.shrink();

    // Les cinémas du jour, dans l'ordre de seances.json.
    final connus = depot.seances?.cinemas.keys.toList() ?? const <String>[];
    final codes = {for (final (_, s) in liste) ...s.map((x) => x.cinema)}.toList()
      ..sort((a, b) {
        final ia = connus.indexOf(a), ib = connus.indexOf(b);
        return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
      });
    final salles = depot.seances ?? SeancesCine(cinemas: const {}, parFilm: const {});
    String nomCinema(String code) => salles.cinema(code).court;

    final visibles = liste.take(lignes).toList();
    return Rubrique(
      titre: jour != aujourdhui
          ? 'Demain au ciné'
          : enNoumea(maintenant).hour < 17
          ? "Aujourd'hui au ciné"
          : 'Ce soir au ciné',
      couleur: categorie.encre,
      compteur: '${liste.length} film${liste.length > 1 ? 's' : ''}',
      action: 'Tout voir',
      onAction: () => context.go('/c/cine'),
      semantiqueAction: 'Tout voir : séances du ciné',
      enfants: [
        // En-tête des colonnes : les cinémas.
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 6),
          child: Row(
            children: [
              const Expanded(flex: 5, child: SizedBox.shrink()),
              for (final code in codes)
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      nomCinema(code).toUpperCase(),
                      style: Textes.label(Z.gris),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (final (e, seances) in visibles)
          _LigneHoraire(element: e, seances: seances, codes: codes, maintenant: maintenant, nomCinema: nomCinema),
        if (liste.length > visibles.length)
          Align(
            alignment: Alignment.centerLeft,
            child: LienAction(
              liste.length - visibles.length == 1
                  ? 'Voir le dernier film'
                  : 'Voir les ${liste.length - visibles.length} autres films',
              onTap: () => context.go('/c/cine'),
            ),
          ),
      ],
    );
  }
}

class _LigneHoraire extends StatelessWidget {
  const _LigneHoraire({
    required this.element,
    required this.seances,
    required this.codes,
    required this.maintenant,
    required this.nomCinema,
  });

  final ZimbElement element;
  final List<Seance> seances;
  final List<String> codes;
  final DateTime maintenant;
  final String Function(String) nomCinema;

  @override
  Widget build(BuildContext context) {
    final e = element;
    final versions = {for (final s in seances) ?s.version}.join(' · ');
    final longueur = e.details['duree_min'] is int ? duree(e.details['duree_min'] as int) : null;
    final meta = [?longueur, if (versions.isNotEmpty) versions].join(' · ');
    final aVenir = seances.where((s) => !s.debut.isBefore(maintenant)).toList();
    final semantique = [
      e.titre,
      for (final code in codes)
        if (aVenir.any((s) => s.cinema == code))
          '${nomCinema(code)} : ${aVenir.where((s) => s.cinema == code).map((s) => s.heure).join(', ')}',
    ].join('. ');
    return Semantics(
      button: true,
      label: semantique,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Z.filet)),
        ),
        child: InkWell(
          onTap: () => ouvrirFiche(context, e),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Mesures.cible),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.titre,
                          style: Textes.serif(16.5, FontWeight.w500, interligne: 1.15),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (meta.isNotEmpty)
                          Text(meta, style: Textes.meta, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  for (final code in codes)
                    Expanded(
                      flex: 3,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8, top: 1),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            for (final s in seances.where((s) => s.cinema == code))
                              Text(
                                s.heure,
                                style: Textes.chiffres(s.debut.isBefore(maintenant) ? Z.gris : Z.encre, 15),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pied de l'accueil : les mentions exigées (TMDB : logo et phrase ; IGDB)
/// et le lien vers toutes les sources.
class _Pied extends StatelessWidget {
  const _Pied({required this.index, required this.depot});
  final ZimbIndex index;
  final Depot depot;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 32),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final c in index.categories.where((c) => c.attribution?.obligatoire == true)) ...[
          MentionSource(categorie: c, logoSvg: c.id == 'tv' ? depot.logoTmdb : null),
          const SizedBox(height: 8),
        ],
        LienAction('Toutes les sources', onTap: () => context.go('/plus')),
      ],
    ),
  );
}
