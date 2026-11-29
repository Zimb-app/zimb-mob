// Streaming (tv.zimb.app) : sélecteur des listes, logos des plateformes sur
// la carte, section « Où regarder » avec la vérification Netflix NC ; pour
// les séries, nombre de saisons, sortie récente et section « Saisons ».

import 'package:flutter/material.dart';

import '../donnees/modeles.dart';
import '../donnees/series.dart';
import '../outils/dates.dart';
import '../theme/jetons.dart';
import '../widgets/communs.dart';
import '../widgets/section_fiche.dart';
import 'declinaison.dart';
import '../widgets/images.dart';
import '../widgets/carte_affiche.dart';

class DeclinaisonTv extends Declinaison {
  const DeclinaisonTv();

  @override
  String? get facetteSelecteur => 'liste';

  @override
  String? optionParDefaut(List<OptionSelecteur> options) =>
      options.any((o) => o.id == 'a_laffiche') ? 'a_laffiche' : super.optionParDefaut(options);

  @override
  bool get badgeNc => true;

  @override
  String metaEntete(ContexteZimb ctx, int total, etat) {
    final verifies = ctx.categorie?.brut['verifies_nc'];
    final base = super.metaEntete(ctx, total, etat).replaceFirst(RegExp(r'éléments?'), total > 1 ? 'titres' : 'titre');
    return verifies is int ? '$base · $verifies vérifiés en NC' : base;
  }

  @override
  String resume(ContexteZimb ctx, List<ZimbElement> visibles, String? option) {
    final nc = visibles.where((e) => e.dispoNc == true).length;
    return '${visibles.length} ${visibles.length > 1 ? 'titres' : 'titre'} · $nc ${nc > 1 ? 'vérifiés' : 'vérifié'} en NC';
  }

  @override
  String surtitreCarte(ZimbElement e, ContexteZimb ctx) =>
      [ctx.nomType(e.type), ?annee(e.details['date_sortie'] ?? e.date), ?SaisonsSerie.de(e)?.libelleNombre].join(' · ');

  /// Sous la carte : la sortie récente (« Nouvelle saison 4 »…).
  @override
  List<Widget> badgesCarte(ZimbElement e, ContexteZimb ctx) {
    final recente = SaisonsSerie.de(e)?.recente(ctx.maintenant);
    return [...super.badgesCarte(e, ctx), if (recente != null) Pastille(recente, fond: ctx.doux, encre: ctx.encre)];
  }

  @override
  String? sousTitreCarte(ZimbElement e, ContexteZimb ctx) => null;

  List<Map<String, dynamic>> _plateformes(ZimbElement e) =>
      (e.details['plateformes'] is List ? e.details['plateformes'] as List : const [])
          .whereType<Map>()
          .map((p) => p.cast<String, dynamic>())
          .toList();

  @override
  Widget? ligneCarte(
    BuildContext context,
    ZimbElement e,
    ContexteZimb ctx, {
    String? option,
    Map<String, String> facettes = const {},
  }) {
    final p = _plateformes(e);
    if (p.isEmpty) {
      return e.sousTitre == null ? null : Text(e.sousTitre!, style: Textes.meta, maxLines: 1);
    }
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final x in p.take(3))
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Logo(x['logo'] as String?, taille: 18, rayon: 5),
              const SizedBox(width: 5),
              Text('${x['nom'] ?? ''}', style: Textes.inter(12.5, FontWeight.w400, couleur: Z.encreDouce)),
            ],
          ),
        if (p.length > 3) Text('+${p.length - 3}', style: Textes.inter(12.5, FontWeight.w600, couleur: Z.encreDouce)),
      ],
    );
  }

  @override
  PlanAffiche affiche(ZimbElement e, ContexteZimb ctx) =>
      e.image == null ? const PlanAffiche() : PlanAffiche(image: imageGrande(e.image!));

  @override
  String? imageEntete(ZimbElement e) => e.details['fond'] as String? ?? e.image;

  @override
  String? sousTitreFiche(ZimbElement e, ContexteZimb ctx) {
    final genres = e.details['genres'] is List
        ? (e.details['genres'] as List).whereType<String>().take(2)
        : const <String>[];
    final morceaux = [?annee(e.details['date_sortie']), if (genres.isNotEmpty) genres.join(', ')];
    return morceaux.isEmpty ? e.sousTitre : morceaux.join(' · ');
  }

  @override
  List<Widget> badgesFiche(ZimbElement e, ContexteZimb ctx) {
    final rang = e.details['rang_incontournable'];
    final listes = ctx.categorie?.facette('liste');
    final premiere = e.details['listes'] is List && (e.details['listes'] as List).isNotEmpty
        ? '${(e.details['listes'] as List).first}'
        : null;
    final base = super.badgesFiche(e, ctx).take(2).toList();
    final recente = SaisonsSerie.de(e)?.recente(ctx.maintenant);
    return [
      ...base,
      if (recente != null) _pastille(recente, ctx),
      if (rang is int)
        _pastille('Incontournable n° $rang', ctx)
      else if (premiere != null && listes != null)
        _pastille(listes.libelle(premiere), ctx),
    ];
  }

  Widget _pastille(String t, ContexteZimb ctx) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: ctx.doux, borderRadius: BorderRadius.circular(999)),
    child: Text(t, style: Textes.puce.copyWith(color: ctx.encre)),
  );

  /// Section « Saisons » : chaque saison avec sa date et son nombre
  /// d'épisodes (la plus récente d'abord), le dernier et le prochain épisode.
  Widget? _sectionSaisons(ZimbElement e, ContexteZimb ctx) {
    final s = SaisonsSerie.de(e);
    if (s == null) return null;
    String jour(DateTime d) => dateCourte(d, annee: true);
    final lignes = <(String, String)>[
      for (final x in s.saisons.reversed.take(_saisonsMax))
        (
          'Saison ${x.numero}',
          [
            x.date == null
                ? 'date pas encore annoncée'
                : (x.date!.isAfter(ctx.maintenant) ? 'à partir du ${jour(x.date!)}' : jour(x.date!)),
            if (x.episodes != null && x.episodes! > 0) '${x.episodes} ${x.episodes! > 1 ? 'épisodes' : 'épisode'}',
          ].join(' · '),
        ),
      if (s.saisons.length > _saisonsMax)
        (
          'Saisons 1 à ${s.saisons.length - _saisonsMax}',
          s.saisons.first.date == null ? '' : 'depuis le ${jour(s.saisons.first.date!)}',
        ),
      if (s.saisons.isEmpty && s.lancee != null) ('Première diffusion', jour(s.lancee!)),
      if (s.dernier != null) ('Dernier épisode', '${_majuscule(s.dernier!.libelle)} · ${jour(s.dernier!.date)}'),
      if (s.prochain != null) ('Prochain épisode', '${_majuscule(s.prochain!.libelle)} · ${jour(s.prochain!.date)}'),
    ].where((l) => l.$2.isNotEmpty).toList();
    if (lignes.isEmpty) return null;
    return SectionFiche(
      titre: s.libelleNombre == null ? 'Saisons' : _majuscule(s.libelleNombre!),
      droite: s.recente(ctx.maintenant),
      enfant: LignesInfos(lignes),
    );
  }

  static const _saisonsMax = 8;

  static String _majuscule(String t) => t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

  @override
  List<Widget> sectionsPropres(BuildContext context, ZimbElement e, ContexteZimb ctx) {
    final saisons = _sectionSaisons(e, ctx);
    final p = _plateformes(e);
    if (p.isEmpty) return [?saisons];
    final netflix = e.details['netflix'] is Map ? (e.details['netflix'] as Map) : const {};
    return [
      ?saisons,
      SectionFiche(
        titre: 'Où regarder',
        enfant: Column(
          children: [
            for (final (i, x) in p.indexed) ...[
              if (i > 0) const SizedBox(height: 12),
              _LignePlateforme(plateforme: x, netflix: x['nom'] == 'Netflix' ? netflix : null),
            ],
          ],
        ),
      ),
    ];
  }

  @override
  List<(String, String)> infos(ZimbElement e, ContexteZimb ctx) {
    final d = e.details;
    final votes = d['votes_tmdb'];
    return [
      if (d['titre_original'] is String && d['titre_original'] != e.titre)
        ('Titre original', d['titre_original'] as String),
      if (d['langue_originale'] is String) ('Langue originale', _langue(d['langue_originale'] as String)),
      if (d['date_sortie'] is String)
        (e.type == 'serie' ? 'Première diffusion' : 'Sortie', dateLisible(d['date_sortie'] as String)),
      if (SaisonsSerie.de(e)?.libelleNombre case final n?) ('Saisons', n),
      if (d['genres'] is List) ('Genres', (d['genres'] as List).join(', ')),
      if (d['date_ajout'] is String) ('Ajouté le', dateLisible(d['date_ajout'] as String)),
      if (d['date_avenir'] is String) ('Arrive le', dateLisible(d['date_avenir'] as String)),
      if (votes is int) ('Votes TMDB', nombre(votes)),
      if (e.note != null) ('Note TMDB', '${nombre(e.note!, decimales: 1)} / 10'),
    ];
  }

  @override
  String? resumeInfos(ZimbElement e, ContexteZimb ctx) {
    final d = e.details;
    final votes = d['votes_tmdb'];
    return [
      if (d['langue_originale'] is String) 'VO ${_langue(d['langue_originale'] as String).toLowerCase()}',
      if (votes is int) '${nombre(votes)} votes TMDB',
    ].join(' · ');
  }

  static String _langue(String code) =>
      const {
        'en': 'Anglaise',
        'fr': 'Française',
        'es': 'Espagnole',
        'ja': 'Japonaise',
        'ko': 'Coréenne',
        'de': 'Allemande',
        'it': 'Italienne',
        'hi': 'Hindi',
        'zh': 'Chinoise',
        'pt': 'Portugaise',
        'tr': 'Turque',
        'da': 'Danoise',
        'sv': 'Suédoise',
        'no': 'Norvégienne',
        'nl': 'Néerlandaise',
        'pl': 'Polonaise',
        'th': 'Thaïe',
        'ta': 'Tamoule',
        'te': 'Télougou',
      }[code] ??
      code.toUpperCase();
}

class _LignePlateforme extends StatelessWidget {
  const _LignePlateforme({required this.plateforme, this.netflix});
  final Map<String, dynamic> plateforme;
  final Map? netflix;

  @override
  Widget build(BuildContext context) {
    final verifie = netflix?['verifie_nc'] == true;
    final dispo = netflix?['disponible_nc'];
    final le = DateTime.tryParse('${netflix?['date_verification'] ?? ''}');
    final regions = plateforme['regions'] is List ? (plateforme['regions'] as List).join(', ') : '';
    final (texte, couleur, icone) = verifie
        ? (dispo == true
              ? (
                  'Vérifié disponible en NC${le == null ? '' : ' le ${dateCourte(le)}'}',
                  Z.base.dispoOui.$1,
                  Icons.check_circle_outline,
                )
              : (
                  'Vérifié absent en NC${le == null ? '' : ' le ${dateCourte(le)}'}',
                  Z.base.dispoNon.$1,
                  Icons.cancel_outlined,
                ))
        : (regions.isEmpty ? 'Non vérifié en NC' : 'Catalogue $regions · non vérifié en NC', Z.encreDouce, null);
    return Row(
      children: [
        _Logo(plateforme['logo'] as String?, taille: 40, rayon: 11),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${plateforme['nom'] ?? ''}', style: Textes.titreSection),
              const SizedBox(height: 2),
              Row(
                children: [
                  if (icone != null) ...[Icon(icone, size: 14, color: couleur), const SizedBox(width: 5)],
                  Flexible(
                    child: Text(texte, style: Textes.inter(12.5, FontWeight.w400, couleur: couleur)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo(this.adresse, {required this.taille, required this.rayon});
  final String? adresse;
  final double taille;
  final double rayon;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(rayon),
    child: Container(
      width: taille,
      height: taille,
      color: Z.piste,
      child: adresse == null ? null : ImageReseau(adresse!, largeur: taille),
    ),
  );
}
