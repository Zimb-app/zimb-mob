// Fil des actus, comme sur news.zimb.app : « Sujets de la semaine », « En ce
// moment » (classement des 3 dernières heures), puis « Autres histoires » de la
// plus récente à la plus ancienne, groupées par jour. Chaque carte montre la
// rubrique, « Nouveau » ou « Mis à jour », les médias et articles, le résumé,
// la dernière évolution, depuis quand l'histoire est suivie et ses sujets.

import 'package:flutter/material.dart';

import '../app.dart';
import '../donnees/modeles.dart';
import '../outils/dates.dart';
import '../theme/jetons.dart';
import '../widgets/communs.dart';
import 'declinaison.dart';

DateTime? _date(Object? v) => DateTime.tryParse('${v ?? ''}');

int _entier(Object? v) => v is int ? v : (v is num ? v.toInt() : 0);

String _pluriel(int n, String mot) => '$n $mot${n > 1 ? 's' : ''}';

/// Évolutions d'une histoire, la plus récente d'abord : (quand, texte).
List<(DateTime, String)> evolutions(ZimbElement e) => [
  for (final x in (e.details['evolutions'] is List ? e.details['evolutions'] as List : const []).whereType<Map>())
    if (_date(x['le']) != null && '${x['texte'] ?? ''}'.isNotEmpty) (_date(x['le'])!, '${x['texte']}'),
];

/// « Nouveau » (apparue il y a moins de 45 min) ou « Mis à jour il y a … »
/// (résumé, titre ou évolution changés il y a moins de 45 min), comme le site.
String? badgeHistoire(ZimbElement e, DateTime maintenant) {
  bool recent(DateTime d) => maintenant.difference(d) < const Duration(minutes: 45);
  final premiere = _date(e.details['premiere_vue']);
  final maj = _date(e.details['maj']);
  if (premiere != null && recent(premiere)) return 'Nouveau';
  if (maj != null && premiere != null && maj.isAfter(premiere) && recent(maj)) {
    return 'Mis à jour ${fraicheur(maj, maintenant: maintenant)}';
  }
  return null;
}

/// « 2 h », « 35 min », « 3 jours » (comme le site).
String dureeSuivie(DateTime de, DateTime a) {
  final min = a.difference(de).inMinutes.clamp(1, 1 << 30);
  if (min < 60) return '$min min';
  final h = min ~/ 60;
  return h < 48 ? '$h h' : '${h ~/ 24} jours';
}

/// « Autres histoires » : groupées par jour de dernière apparition (heure de
/// Nouméa), de la plus récente à la plus ancienne, sans celles du classement.
List<(String, List<ZimbElement>)> parJour(List<ZimbElement> elements, Set<String> exclus, DateTime maintenant) {
  final liste = elements.where((e) => !exclus.contains(e.id)).toList()
    ..sort((a, b) {
      final c = '${b.details['derniere_vue'] ?? b.date ?? ''}'.compareTo(
        '${a.details['derniere_vue'] ?? a.date ?? ''}',
      );
      return c != 0 ? c : b.id.compareTo(a.id);
    });
  final groupes = <(String, List<ZimbElement>)>[];
  for (final e in liste) {
    final d = _date(e.details['derniere_vue'] ?? e.date);
    final libelle = d == null ? 'Plus ancien' : libelleJourFil(d, maintenant);
    if (groupes.isEmpty || groupes.last.$1 != libelle) groupes.add((libelle, []));
    groupes.last.$2.add(e);
  }
  return groupes;
}

/// « Aujourd'hui », « Hier », sinon « vendredi 27 novembre ».
String libelleJourFil(DateTime d, DateTime maintenant) {
  final j = jourNoumea(d);
  if (j == jourNoumea(maintenant)) return "Aujourd'hui";
  if (j == jourNoumea(maintenant.subtract(const Duration(days: 1)))) return 'Hier';
  return majuscule(dateJour(d));
}

/// Les slivers du fil : sujets, « En ce moment », « Autres histoires » par jour.
List<Widget> filActus(
  BuildContext context, {
  required ContexteZimb ctx,
  required List<ZimbElement> aLaUne,
  required List<ZimbElement> visibles,
  required List<SujetSemaine> sujets,
  required String? sujetActif,
  required ValueChanged<String?> onSujet,
  required int heures,
}) {
  final maintenant = ctx.maintenant;
  final ids = {for (final e in aLaUne) e.id};
  final jours = parJour(visibles, ids, maintenant);
  return [
    if (sujets.isNotEmpty)
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: TitreSection('Sujets de la semaine', couleur: ctx.encre),
        ),
      ),
    if (sujets.isNotEmpty)
      SliverToBoxAdapter(
        child: SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            children: [
              for (final s in sujets)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _PuceSujet(
                    s,
                    actif: s.tag == sujetActif,
                    ctx: ctx,
                    onTap: () => onSujet(s.tag == sujetActif ? null : s.tag),
                  ),
                ),
            ],
          ),
        ),
      ),
    SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
        child: TitreSection(
          'En ce moment',
          couleur: ctx.encre,
          droite: Flexible(
            child: Text('$heures dernières heures', style: Textes.petit, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
      ),
    ),
    if (aLaUne.isEmpty)
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            visibles.isEmpty
                ? 'Aucune histoire pour le moment.'
                : 'Aucune histoire de ce filtre parmi les plus suivies des $heures dernières heures.',
            style: Textes.meta,
          ),
        ),
      )
    else
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: aLaUne.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) =>
              CarteHistoire(e: aLaUne[i], ctx: ctx, rang: i + 1, heures: heures, onSujet: onSujet),
        ),
      ),
    if (jours.isNotEmpty)
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
          child: TitreSection(
            'Autres histoires',
            couleur: ctx.encre,
            droite: Flexible(
              child: Text(
                "les plus récentes d'abord",
                style: Textes.petit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    for (final (jour, liste) in jours) ...[
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(jour, style: Textes.inter(15, FontWeight.w800)),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: liste.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) => CarteHistoire(e: liste[i], ctx: ctx, heures: heures, onSujet: onSujet),
        ),
      ),
    ],
  ];
}

class _PuceSujet extends StatelessWidget {
  const _PuceSujet(this.s, {required this.actif, required this.ctx, required this.onTap});
  final SujetSemaine s;
  final bool actif;
  final ContexteZimb ctx;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: actif ? ctx.encre : Z.surface,
    borderRadius: BorderRadius.circular(999),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: actif ? ctx.encre : Z.trait12),
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: s.tag,
                style: Textes.inter(13, FontWeight.w700, couleur: actif ? Colors.white : Z.encre),
              ),
              TextSpan(
                text: '  ${_pluriel(s.histoires, 'histoire')}${s.jours > 1 ? ' · ${s.jours} jours' : ''}',
                style: Textes.inter(11.5, FontWeight.w500, couleur: actif ? Colors.white70 : Z.encreDouce),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Carte d'une histoire, comme sur le site.
class CarteHistoire extends StatelessWidget {
  const CarteHistoire({super.key, required this.e, required this.ctx, this.rang, required this.heures, this.onSujet});
  final ZimbElement e;
  final ContexteZimb ctx;
  final int? rang;
  final int heures;
  final ValueChanged<String?>? onSujet;

  @override
  Widget build(BuildContext context) {
    final d = e.details;
    final maintenant = ctx.maintenant;
    final badge = badgeHistoire(e, maintenant);
    final total = _entier(d['nb_sources']);
    final fenetre = _entier(d['nb_sources_fenetre']);
    final articles = _entier(d['nb_articles']);
    final medias = rang != null && fenetre > 0
        ? '${_pluriel(fenetre, 'média')} en $heures h${total > fenetre ? ' ($total au total)' : ''}'
        : _pluriel(total, 'média');
    final premiere = _date(d['premiere_vue']);
    final derniere = _date(d['derniere_vue'] ?? e.date);
    final recente = derniere != null && maintenant.difference(derniere) < const Duration(minutes: 45);
    final depuis = premiere == null
        ? null
        : rang != null || recente || derniere == null
        ? 'Suivie depuis ${dureeSuivie(premiere, maintenant)}'
        : 'Suivie pendant ${dureeSuivie(premiere, derniere)} · dernier article ${fraicheur(derniere, maintenant: maintenant)}';
    final evo = evolutions(e);
    final tags = (d['tags'] is List ? (d['tags'] as List).whereType<String>() : const <String>[]).toList();

    // Fond et ombre sur le même conteneur : une ombre sous un fond transparent griserait la carte
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Z.surface,
        borderRadius: BorderRadius.circular(Rayons.carte),
        boxShadow: Ombres.carte,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => ouvrirFiche(context, e),
          borderRadius: BorderRadius.circular(Rayons.carte),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (rang != null) ...[
                  SizedBox(
                    width: 30,
                    child: Text('$rang', style: Textes.inter(26, FontWeight.w800, couleur: ctx.encre, interligne: 1)),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (d['categorie'] is String)
                            Pastille(majuscule(d['categorie'] as String), fond: ctx.doux, encre: ctx.encre),
                          if (badge != null)
                            Pastille(
                              badge,
                              fond: badge == 'Nouveau' ? ctx.encre : const Color(0xFFFFF4E5),
                              encre: badge == 'Nouveau' ? Colors.white : const Color(0xFF9A4A00),
                            ),
                          Text('$medias · ${_pluriel(articles, 'article')}', style: Textes.petit),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(e.titre, style: Textes.inter(rang != null ? 17 : 16, FontWeight.w800, interligne: 1.22)),
                      if ((e.description ?? '').isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          e.description!,
                          style: Textes.inter(14, FontWeight.w400, couleur: Z.encreDouce, interligne: 1.42),
                        ),
                      ],
                      if (evo.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                          decoration: BoxDecoration(
                            color: ctx.doux.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(10),
                            border: Border(left: BorderSide(color: ctx.encre, width: 3)),
                          ),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: 'Dernière évolution · ${fraicheur(evo.first.$1, maintenant: maintenant)}  ',
                                  style: Textes.inter(12, FontWeight.w700, couleur: ctx.encre),
                                ),
                                TextSpan(
                                  text: evo.first.$2,
                                  style: Textes.inter(13.5, FontWeight.w400, interligne: 1.38),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (depuis != null || tags.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (depuis != null) Text(depuis, style: Textes.petit),
                            for (final t in tags.take(3))
                              GestureDetector(
                                onTap: onSujet == null ? null : () => onSujet!(t),
                                child: Pastille(t, bord: Z.trait12, fond: Colors.transparent),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
