// Jeux (play.zimb.app) : sélecteur des phases (en test, sorties, offerts,
// promos, bientôt), preuve du test sur la carte, section « Phase de test »
// et captures sur la fiche.

import 'package:flutter/material.dart';

import '../donnees/modeles.dart';
import '../outils/dates.dart';
import '../theme/jetons.dart';
import '../widgets/communs.dart';
import '../widgets/section_fiche.dart';
import '../widgets/vignette.dart';
import 'declinaison.dart';
import '../widgets/images.dart';
import '../widgets/carte_affiche.dart';

const _phasesTest = {'acces_anticipe', 'beta', 'alpha', 'test'};
const _phasesSortie = {'sortie', 'nouveaute_play'};

/// Libellés des preuves du test (mêmes textes que play.zimb.app).
const _preuves = {
  'description': 'Annoncé dans la description du jeu',
  'sans_avis': "Pas encore d'avis publics sur le Play Store",
};

class DeclinaisonJeux extends Declinaison {
  const DeclinaisonJeux();

  /// Le sélecteur propre regroupe déjà les phases.
  @override
  Set<String> get facettesCachees => const {'phase'};

  String _phase(ZimbElement e) => '${e.details['phase'] ?? ''}';

  String _libellePhase(ZimbElement e, ContexteZimb ctx) {
    final p = _phase(e);
    if (p == 'promo') return 'Promo';
    return ctx.categorie?.facette('phase')?.libelle(p) ?? p;
  }

  @override
  List<OptionSelecteur> optionsSelecteur(ContexteZimb ctx, List<ZimbElement> elements) {
    bool existe(bool Function(ZimbElement) f) => elements.any(f);
    return [
      if (existe((e) => _phasesTest.contains(_phase(e)))) const OptionSelecteur('test', 'En test'),
      if (existe((e) => _phasesSortie.contains(_phase(e)))) const OptionSelecteur('sorties', 'Sorties'),
      if (existe((e) => _phase(e) == 'offert')) const OptionSelecteur('offert', 'Offerts'),
      if (existe((e) => _phase(e) == 'promo')) const OptionSelecteur('promo', 'Promos'),
      if (existe((e) => e.details['a_venir'] == true)) const OptionSelecteur('bientot', 'Bientôt'),
      const OptionSelecteur(toutes, 'Tout'),
    ];
  }

  @override
  bool dansOption(ZimbElement e, String option, ContexteZimb ctx) => switch (option) {
    'test' => _phasesTest.contains(_phase(e)),
    'sorties' => _phasesSortie.contains(_phase(e)),
    'offert' => _phase(e) == 'offert',
    'promo' => _phase(e) == 'promo',
    'bientot' => e.details['a_venir'] == true,
    _ => true,
  };

  @override
  bool get badgeNc => true;

  @override
  String metaEntete(ContexteZimb ctx, int total, etat) =>
      super.metaEntete(ctx, total, etat).replaceFirst(RegExp(r'éléments?'), total > 1 ? 'jeux' : 'jeu');

  @override
  String resume(ContexteZimb ctx, List<ZimbElement> visibles, String? option) {
    final nc = visibles.where((e) => e.dispoNc == true).length;
    return '${visibles.length} ${visibles.length > 1 ? 'jeux' : 'jeu'} · $nc ${nc > 1 ? 'disponibles' : 'disponible'} en NC';
  }

  @override
  FormeVignette forme(ZimbElement e) => e.details['plateforme'] == 'PC' ? FormeVignette.bandeau : FormeVignette.carree;

  @override
  String surtitreCarte(ZimbElement e, ContexteZimb ctx) {
    final depuis = lireDate(e.details['dispo_nc_depuis'] as String? ?? e.details['vu_le'] as String?);
    final p = _phase(e);
    final quand = depuis == null
        ? null
        : (_phasesTest.contains(p) ? 'depuis le ${dateCourte(depuis)}' : 'repéré le ${dateCourte(depuis)}');
    return [_libellePhase(e, ctx), ?quand].join(' · ');
  }

  @override
  Widget? ligneCarte(
    BuildContext context,
    ZimbElement e,
    ContexteZimb ctx, {
    String? option,
    Map<String, String> facettes = const {},
  }) {
    final d = e.details;
    String? texte;
    IconData icone = Icons.check_circle_outline;
    if (_phasesTest.contains(_phase(e)) && d['preuves_test'] is List && (d['preuves_test'] as List).isNotEmpty) {
      texte = _preuves['${(d['preuves_test'] as List).first}'] ?? '${(d['preuves_test'] as List).first}';
    } else if (_phase(e) == 'promo' && d['remise'] is num) {
      final fin = d['fin_texte'] ?? (d['fin'] is String ? dateLisible(d['fin'] as String) : null);
      texte = '−${d['remise']} % · ${d['prix_texte'] ?? ''}${fin == null ? '' : ' · jusqu’au $fin'}';
      icone = Icons.sell_outlined;
    } else if (d['avis'] is String) {
      texte = 'Avis ${d['avis']}${d['avis_total'] is int ? ' (${nombre(d['avis_total'] as int)})' : ''}';
      icone = Icons.thumb_up_alt_outlined;
    }
    if (texte == null) return null;
    return Row(
      children: [
        Icon(icone, size: 14, color: ctx.encre),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            texte,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Textes.inter(12.5, FontWeight.w400, couleur: ctx.encre).copyWith(fontStyle: FontStyle.italic),
          ),
        ),
      ],
    );
  }

  @override
  List<Widget> badgesCarte(ZimbElement e, ContexteZimb ctx) {
    final installs = e.details['installations'];
    return [
      BadgeNc(e.dispoNc),
      if (installs is String) Text('$installs installations', style: Textes.petit),
      if (installs is! String && e.note != null) Note(e.note!),
      if (installs is! String && e.details['boutique'] is String) Text('${e.details['boutique']}', style: Textes.petit),
    ];
  }

  /// Cartes carrées : l'icône du jeu quand il en a une.
  @override
  PlanAffiche affiche(ZimbElement e, ContexteZimb ctx) {
    // La version légère (WebP 480 × 480) préparée par le relevé : icône du
    // jeu Android, capture du jeu PC déjà recadrée au carré.
    final carre = e.images['carre'];
    if (carre != null) return PlanAffiche(image: carre, ratio: 1);
    final d = e.details;
    final captures = d['captures'] is List ? (d['captures'] as List).whereType<String>().toList() : const <String>[];
    // L'icône du jeu, carrée, en pleine carte ; les jeux PC (Steam) n'en ont
    // pas : leur première capture, recadrée au carré.
    if (d['plateforme'] != 'PC' && e.image != null) return PlanAffiche(image: imageGrande(e.image!), ratio: 1);
    final capture = captures.isEmpty ? e.image : imageGrande(captures.first);
    return PlanAffiche(image: capture, ratio: 1);
  }

  /// Cartes carrées : deux colonnes sur un téléphone.
  @override
  int colonnes(double largeur) => largeur < 700 ? 2 : 3;

  @override
  String? imageEntete(ZimbElement e) {
    final d = e.details;
    final paysage = e.images['paysage'];
    if (paysage != null) return paysage;
    if (d['banniere'] is String) return d['banniere'] as String;
    if (d['captures'] is List && (d['captures'] as List).isNotEmpty) {
      return '${(d['captures'] as List).first}';
    }
    return e.image;
  }

  @override
  bool get iconeDansTitre => true;

  @override
  String surtitreFiche(ZimbElement e, ContexteZimb ctx) => [ctx.nom, _libellePhase(e, ctx)].join(' · ');

  @override
  String? sousTitreFiche(ZimbElement e, ContexteZimb ctx) {
    final d = e.details;
    return [?d['editeur'] as String?, ?d['genre'] as String?, ?d['age'] as String?].join(' · ');
  }

  @override
  List<Widget> badgesFiche(ZimbElement e, ContexteZimb ctx) {
    final d = e.details;
    final prix = d['prix'];
    final prixTexte =
        d['prix_texte'] as String? ??
        (prix is num ? (prix == 0 ? 'Gratuit' : '${nombre(prix, decimales: 2)} ${d['devise'] ?? ''}') : null);
    Widget p(String t) => Pastille(t, fond: Z.surface, encre: Z.encre, bord: Z.trait10, grande: true);
    return [
      BadgeNc(e.dispoNc, grand: true),
      if (prixTexte != null) p(prixTexte),
      if (e.note != null) Note(e.note!, encadree: true),
      for (final s in (d['styles'] is List ? (d['styles'] as List).whereType<String>().take(2) : const <String>[]))
        Pastille(s, fond: ctx.doux, encre: ctx.encre, grande: true),
    ];
  }

  @override
  String? texteResume(ZimbElement e) => e.details['description_complete'] as String? ?? e.description;

  @override
  List<Widget> sectionsPropres(BuildContext context, ZimbElement e, ContexteZimb ctx) {
    final d = e.details;
    final captures = d['captures'] is List ? (d['captures'] as List).whereType<String>().toList() : <String>[];
    final preuves = d['preuves_test'] is List ? (d['preuves_test'] as List).map((p) => '$p').toList() : <String>[];
    final enTest = _phasesTest.contains(_phase(e));
    final vu = lireDate(d['vu_le'] as String? ?? d['dispo_nc_depuis'] as String?);
    final defile = captures.isEmpty
        ? null
        : SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: captures.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ImageReseau(captures[i], hauteur: 180, repli: Container(width: 100, color: ctx.doux)),
              ),
            ),
          );
    final promo = _phase(e) == 'promo' || d['remise'] is num;
    return [
      if (enTest || preuves.isNotEmpty)
        SectionFiche(
          titre: 'Phase de test',
          droite: vu == null ? null : 'repéré le ${dateCourte(vu)}',
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final p in preuves) _Preuve(_preuves[p] ?? p, ctx.encre),
              if (preuves.isEmpty) _Preuve(_libellePhase(e, ctx), ctx.encre),
              if (defile != null) ...[const SizedBox(height: 12), defile],
            ],
          ),
        ),
      if (promo)
        SectionFiche(
          titre: 'Promotion',
          enfant: LignesInfos([
            if (d['remise'] is num) ('Remise', '−${d['remise']} %'),
            if (d['prix_texte'] is String) ('Prix', d['prix_texte'] as String),
            if (d['prix_initial'] is num)
              ('Prix normal', '${nombre(d['prix_initial'] as num, decimales: 2)} ${d['devise'] ?? ''}'),
            if (d['fin_texte'] is String)
              ('Jusqu’au', d['fin_texte'] as String)
            else if (d['fin'] is String)
              ('Jusqu’au', dateLisible(d['fin'] as String)),
          ]),
        ),
      if (!enTest && defile != null) SectionFiche(titre: 'Captures', enfant: defile),
    ];
  }

  @override
  List<(String, String)> infos(ZimbElement e, ContexteZimb ctx) {
    final d = e.details;
    return [
      if (d['plateforme'] is String)
        ('Plateforme', '${d['plateforme']}${d['boutique'] is String ? ' · ${d['boutique']}' : ''}'),
      if (d['editeur'] is String) ('Éditeur', d['editeur'] as String),
      if (d['genre'] is String) ('Genre', d['genre'] as String),
      if (d['styles'] is List && (d['styles'] as List).isNotEmpty) ('Styles', (d['styles'] as List).join(', ')),
      if (d['age'] is String) ('Âge', d['age'] as String),
      if (d['installations'] is String) ('Installations', d['installations'] as String),
      if (d['note_play'] is num) ('Note Play Store', '${nombre(d['note_play'] as num, decimales: 1)} / 5'),
      if (d['avis'] is String) ('Avis Steam', '${d['avis']}${d['avis_pct'] is num ? ' (${d['avis_pct']} %)' : ''}'),
      if (d['achats_integres'] is bool) ('Achats intégrés', d['achats_integres'] == true ? 'Oui' : 'Non'),
      if (d['maj_play'] is String) ('Mise à jour', dateLisible(d['maj_play'] as String)),
      if (d['dispo_nc_depuis'] is String) ('En NC depuis', dateLisible(d['dispo_nc_depuis'] as String)),
      if (d['sortie'] is String) ('Sortie', dateLisible(d['sortie'] as String)),
    ];
  }

  @override
  String? resumeInfos(ZimbElement e, ContexteZimb ctx) {
    final i = e.details['installations'];
    return i is String ? '$i installations' : e.details['editeur'] as String?;
  }
}

class _Preuve extends StatelessWidget {
  const _Preuve(this.texte, this.encre);
  final String texte;
  final Color encre;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(color: encre.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(Icons.check_rounded, size: 15, color: encre),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(texte, style: Textes.corps.copyWith(fontSize: 14)),
          ),
        ),
      ],
    ),
  );
}
