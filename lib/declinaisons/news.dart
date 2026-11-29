// Actus (news.zimb.app) : sélecteur des rubriques, nombre de sources à la
// place de l'image, section « Sources » en chronologie, en-tête en dégradé.

import 'package:flutter/material.dart';

import '../donnees/modeles.dart';
import '../outils/dates.dart';
import '../outils/liens.dart';
import '../theme/jetons.dart';
import '../widgets/communs.dart';
import '../widgets/section_fiche.dart';
import '../widgets/vignette.dart';
import 'declinaison.dart';
import 'fil_actus.dart';
import '../widgets/carte_affiche.dart';

class DeclinaisonActus extends Declinaison {
  const DeclinaisonActus();

  @override
  String? get facetteSelecteur => 'categorie';

  @override
  bool get fil => true;

  @override
  String surtitreEntete(ContexteZimb ctx) => 'Presse francophone';

  @override
  String metaEntete(ContexteZimb ctx, int total, etat) {
    final le = etat.synchroLe;
    return [
      '$total ${total > 1 ? 'histoires' : 'histoire'}',
      if (le != null) 'mis à jour ${fraicheur(le, maintenant: ctx.maintenant)}',
      'résumées par IA',
    ].join(' · ');
  }

  @override
  String resume(ContexteZimb ctx, List<ZimbElement> visibles, String? option) =>
      '${visibles.length} ${visibles.length > 1 ? 'histoires' : 'histoire'} de la semaine';

  int _sources(ZimbElement e) => e.details['nb_sources'] is int ? e.details['nb_sources'] as int : 0;

  @override
  FormeVignette forme(ZimbElement e) => FormeVignette.sans;

  /// Couverture typographique : le nombre de sources en très grand.
  @override
  PlanAffiche affiche(ZimbElement e, ContexteZimb ctx) => PlanAffiche(
    ratio: 1,
    couverture: Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
      child: Align(
        alignment: Alignment.topLeft,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${_sources(e)}',
              style: Textes.inter(92, FontWeight.w800, couleur: ctx.encre, interligne: 0.95, lettres: -4),
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _sources(e) > 1 ? 'sources' : 'source',
                style: Textes.inter(18, FontWeight.w700, couleur: ctx.encre),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Icon(Icons.newspaper_outlined, size: 30, color: ctx.encre.withValues(alpha: 0.6)),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  String? texteAffiche(ZimbElement e) => e.description;

  @override
  Widget? contenuSans(ZimbElement e, ContexteZimb ctx) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        '${_sources(e)}',
        style: Textes.inter(18, FontWeight.w800, couleur: ctx.encre, interligne: 1, lettres: -0.36),
      ),
      Text(_sources(e) > 1 ? 'sources' : 'source', style: Textes.inter(10, FontWeight.w700, couleur: ctx.encre)),
    ],
  );

  @override
  String surtitreCarte(ZimbElement e, ContexteZimb ctx) => majuscule('${e.details['categorie'] ?? ''}');

  @override
  String? sousTitreCarte(ZimbElement e, ContexteZimb ctx) => null;

  List<Map<String, dynamic>> _liste(ZimbElement e) =>
      (e.details['sources'] is List ? e.details['sources'] as List : const [])
          .whereType<Map>()
          .map((s) => s.cast<String, dynamic>())
          .toList();

  @override
  Widget? ligneCarte(
    BuildContext context,
    ZimbElement e,
    ContexteZimb ctx, {
    String? option,
    Map<String, String> facettes = const {},
  }) {
    final articles = e.details['nb_articles'];
    final domaines = {for (final s in _liste(e)) ?s['domain'] as String?}.toList();
    final maj = DateTime.tryParse('${e.date ?? e.details['maj'] ?? ''}');
    final texte = [
      if (articles is int && articles > 1) '$articles articles',
      if (domaines.isNotEmpty) domaines.take(3).join(', ') + (domaines.length > 3 ? '…' : ''),
      if (maj != null) fraicheur(maj, maintenant: ctx.maintenant),
    ].join(' · ');
    return Text(texte, style: Textes.inter(12.5, FontWeight.w400, couleur: Z.encreDouce), maxLines: 2);
  }

  @override
  List<Widget> badgesCarte(ZimbElement e, ContexteZimb ctx) => const [];

  @override
  String? imageEntete(ZimbElement e) => e.image;

  @override
  Widget? enteteSansImage(ZimbElement e, ContexteZimb ctx) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.newspaper_outlined, size: 30, color: ctx.encre.withValues(alpha: 0.7)),
      const SizedBox(height: 6),
      Text('${_sources(e)}', style: Textes.inter(56, FontWeight.w800, couleur: ctx.encre, interligne: 1, lettres: -2)),
      Text(_sources(e) > 1 ? 'sources' : 'source', style: Textes.inter(14, FontWeight.w700, couleur: ctx.encre)),
    ],
  );

  @override
  String surtitreFiche(ZimbElement e, ContexteZimb ctx) =>
      [ctx.nom, majuscule('${e.details['categorie'] ?? ''}')].where((s) => s.isNotEmpty).join(' · ');

  @override
  String? sousTitreFiche(ZimbElement e, ContexteZimb ctx) {
    final premiere = DateTime.tryParse('${e.details['premiere_vue'] ?? ''}');
    final articles = e.details['nb_articles'];
    return [
      if (premiere != null) 'Suivie depuis ${_moment(premiere, ctx.maintenant)}',
      if (articles is int) '$articles ${articles > 1 ? 'articles' : 'article'}',
    ].join(' · ');
  }

  String _moment(DateTime d, DateTime maintenant) {
    final jour = jourNoumea(d);
    final h = heureNoumea(d).replaceFirst(':', ' h ');
    if (jour == jourNoumea(maintenant)) return "aujourd'hui $h";
    if (jour == jourNoumea(maintenant.subtract(const Duration(days: 1)))) {
      return 'hier $h';
    }
    return 'le ${dateCourte(d)}';
  }

  @override
  List<Widget> badgesFiche(ZimbElement e, ContexteZimb ctx) => [
    for (final t
        in (e.details['tags'] is List ? (e.details['tags'] as List).whereType<String>().take(4) : const <String>[]))
      Pastille(t, fond: ctx.doux, encre: ctx.encre, grande: true),
  ];

  @override
  String libelleAction(ZimbElement e, ContexteZimb ctx) => e.action ?? "Lire l'article source";

  @override
  String? noteResume(ZimbElement e) => 'rédigé par IA';

  @override
  List<Widget> sectionsPropres(BuildContext context, ZimbElement e, ContexteZimb ctx) {
    final sources = _liste(e)..sort((a, b) => '${b['at'] ?? ''}'.compareTo('${a['at'] ?? ''}'));
    final evo = evolutions(e);
    final sites = {for (final s in sources) s['domain']}.length;
    return [
      // Comme le « Fil de l'histoire » du site : les évolutions, la plus récente d'abord
      if (evo.isNotEmpty)
        SectionFiche(
          titre: "Fil de l'histoire",
          droite: '${evo.length} ${evo.length > 1 ? 'évolutions' : 'évolution'}',
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (quand, texte) in evo)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 86,
                        child: Text(
                          fraicheur(quand, maintenant: ctx.maintenant),
                          style: Textes.inter(12.5, FontWeight.w600, couleur: ctx.encre),
                        ),
                      ),
                      Expanded(child: Text(texte, style: Textes.inter(14, FontWeight.w400, interligne: 1.4))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      if (sources.isNotEmpty)
        SectionFiche(
          titre: 'Sources',
          droite: '$sites ${sites > 1 ? 'sites' : 'site'}',
          enfant: Column(
            children: [
              for (final s in sources)
                InkWell(
                  onTap: () => ouvrirLien(context, s['url'] as String?),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 50,
                          child: Text(
                            _heure(s['at'], ctx.maintenant),
                            style: Textes.inter(
                              12.5,
                              FontWeight.w600,
                              couleur: Z.encreDouce,
                            ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                          ),
                        ),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: '${s['domain'] ?? ''}  ', style: Textes.inter(13.5, FontWeight.w700)),
                                TextSpan(
                                  text: '${s['title'] ?? ''}',
                                  style: Textes.inter(13.5, FontWeight.w400, couleur: Z.encreDouce),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
    ];
  }

  String _heure(Object? iso, DateTime maintenant) {
    final d = DateTime.tryParse('${iso ?? ''}');
    if (d == null) return '';
    return jourNoumea(d) == jourNoumea(maintenant) ? heureNoumea(d) : dateCourte(d);
  }

  @override
  List<(String, String)> infos(ZimbElement e, ContexteZimb ctx) {
    final d = e.details;
    DateTime? t(String k) => DateTime.tryParse('${d[k] ?? ''}');
    return [
      if (d['categorie'] is String) ('Rubrique', majuscule(d['categorie'] as String)),
      if (t('premiere_vue') != null) ('Première apparition', dateLongue(t('premiere_vue')!)),
      if (t('derniere_vue') != null) ('Dernière apparition', dateLongue(t('derniere_vue')!)),
      if (d['nb_sources'] is int) ('Sources', '${d['nb_sources']}'),
      if (d['nb_articles'] is int) ('Articles', '${d['nb_articles']}'),
      if (d['nb_versions'] is int) ('Versions du résumé', '${d['nb_versions']}'),
    ];
  }
}
