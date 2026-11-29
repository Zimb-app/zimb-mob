// Ciné (cine.zimb.app) : sélecteur des jours, séances du jour par salle sur
// la carte (passées barrées), section « Séances » sur la fiche. Pas de badge
// NC : tout est en NC.

import 'package:flutter/material.dart';

import '../donnees/cine.dart';
import '../donnees/modeles.dart';
import '../outils/dates.dart';
import '../outils/liens.dart';
import '../theme/jetons.dart';
import '../widgets/communs.dart';
import '../widgets/section_fiche.dart';
import 'declinaison.dart';
import '../widgets/images.dart';
import '../widgets/carte_affiche.dart';

class DeclinaisonCine extends Declinaison {
  const DeclinaisonCine();

  List<Seance> _seances(ZimbElement e, ContexteZimb ctx) => SeancesCine.duFilm(e, ctx.seances);

  /// Jours à venir qui ont des séances (AAAA-MM-JJ).
  List<String> jours(ContexteZimb ctx, Iterable<ZimbElement> elements) {
    final aujourdhui = jourNoumea(ctx.maintenant);
    final j = <String>{
      for (final e in elements)
        for (final s in _seances(e, ctx))
          if (s.jour.compareTo(aujourdhui) >= 0) s.jour,
    }.toList()..sort();
    return j;
  }

  @override
  List<OptionSelecteur> optionsSelecteur(ContexteZimb ctx, List<ZimbElement> elements) => [
    for (final j in jours(ctx, elements)) OptionSelecteur(j, libelleJour(j, maintenant: ctx.maintenant)),
  ];

  @override
  /// « Prochaine séance » : la prochaine séance encore à venir (du jour
  /// choisi), pas la date du catalogue, qui vieillit entre deux relevés ; un
  /// film sans séance à venir va à la fin.
  @override
  Object? valeurTri(ZimbElement e, Tri tri, ContexteZimb ctx, String? option) {
    if (tri.champ != 'date') return super.valeurTri(e, tri, ctx, option);
    for (final s in _seances(e, ctx)) {
      if (s.debut.isBefore(ctx.maintenant)) continue;
      if (option == null || option == toutes || s.jour == option) return s.debutTexte;
    }
    return null;
  }

  @override
  bool dansOption(ZimbElement e, String option, ContexteZimb ctx) =>
      option == toutes || _seances(e, ctx).any((s) => s.jour == option);

  @override
  String surtitreEntete(ContexteZimb ctx) {
    final salles = ctx.seances?.cinemas.values.map((c) => c.court).toList() ?? const <String>[];
    return salles.isEmpty ? super.surtitreEntete(ctx) : salles.join(' · ');
  }

  @override
  String metaEntete(ContexteZimb ctx, int total, etat) {
    final n = ctx.seances?.parFilm.values.fold<int>(0, (s, l) => s + l.length);
    final releve = lireDate(ctx.seances?.maj);
    return [
      '$total ${total > 1 ? 'films' : 'film'}',
      if (n != null) '$n séances',
      if (releve != null) 'relevées à ${heureNoumea(releve).replaceFirst(':', ' h ')}',
    ].join(' · ');
  }

  @override
  String resume(ContexteZimb ctx, List<ZimbElement> visibles, String? option) {
    final films = '${visibles.length} ${visibles.length > 1 ? 'films' : 'film'}';
    if (option == null || option == toutes) return films;
    final n = visibles.fold<int>(0, (s, e) => s + _seances(e, ctx).where((x) => x.jour == option).length);
    final jour = libelleJour(option, maintenant: ctx.maintenant);
    return '$films · $n séances ${jour == "Aujourd'hui" ? "aujourd'hui" : jour.toLowerCase()}';
  }

  String? _age(ZimbElement e) => e.details['age'] as String?;

  @override
  String surtitreCarte(ZimbElement e, ContexteZimb ctx) => [
    ctx.nomType(e.type),
    if (e.details['duree_min'] is int) duree(e.details['duree_min'] as int),
    ?_age(e),
  ].join(' · ');

  @override
  String? sousTitreCarte(ZimbElement e, ContexteZimb ctx) =>
      e.details['genres'] is List ? (e.details['genres'] as List).join(', ') : null;

  @override
  Widget? ligneCarte(
    BuildContext context,
    ZimbElement e,
    ContexteZimb ctx, {
    String? option,
    Map<String, String> facettes = const {},
  }) {
    final jour = option == null || option == toutes ? null : option;
    var seances = _seances(e, ctx).where((s) => jour == null ? !s.debut.isBefore(ctx.maintenant) : s.jour == jour);
    if (facettes['cinema'] != null) {
      seances = seances.where((s) => s.cinema == facettes['cinema']);
    }
    if (facettes['version'] != null) {
      seances = seances.where((s) => s.version == facettes['version']);
    }
    final liste = seances.toList();
    if (liste.isEmpty) return null;
    final parSalle = <String, List<Seance>>{};
    for (final s in liste) {
      parSalle.putIfAbsent(s.cinema, () => []).add(s);
    }
    final toutesPassees = liste.every((s) => s.debut.isBefore(ctx.maintenant));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entree in parSalle.entries)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 62,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      (ctx.seances?.cinema(entree.key).court ?? entree.key).toUpperCase(),
                      style: Textes.inter(10.5, FontWeight.w700, couleur: Z.encreDouce, lettres: 0.4),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [for (final s in entree.value.take(jour == null ? 3 : 8)) _Heure(s, ctx)],
                  ),
                ),
              ],
            ),
          ),
        if (toutesPassees && jour != null)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text('Séances du jour passées', style: Textes.petit),
          ),
      ],
    );
  }

  /// L'affiche en grand : la version légère du relevé (WebP 600 px), sinon
  /// celle des salles (Origin 600 × 800, Cinécity « medium ») ; celle du
  /// catalogue n'est qu'une vignette.
  String? _affiche(ZimbElement e) {
    final portrait = e.images['portrait'];
    if (portrait != null) return portrait;
    final a = e.details['affiche'];
    if (a is String && a.isNotEmpty) return imageGrande(a);
    return e.image;
  }

  @override
  PlanAffiche affiche(ZimbElement e, ContexteZimb ctx) => PlanAffiche(image: _affiche(e));

  @override
  String? imageEntete(ZimbElement e) => _affiche(e);

  @override
  String? sousTitreFiche(ZimbElement e, ContexteZimb ctx) => [
    if (e.details['duree_min'] is int) duree(e.details['duree_min'] as int),
    if (e.details['genres'] is List) (e.details['genres'] as List).join(', '),
    ?_age(e),
  ].join(' · ');

  @override
  List<Widget> badgesFiche(ZimbElement e, ContexteZimb ctx) {
    final s = _seances(e, ctx);
    final salles = {for (final x in s) x.cinema};
    final versions = {for (final x in s) ?x.version};
    Widget p(String t) => Pastille(t, fond: ctx.doux, encre: ctx.encre, grande: true);
    return [
      for (final c in salles) p(ctx.seances?.cinema(c).nom ?? c),
      for (final v in versions) Pastille(v, fond: Z.surface, encre: Z.encre, bord: Z.trait10, grande: true),
    ];
  }

  Seance? _prochaine(ZimbElement e, ContexteZimb ctx) {
    for (final s in _seances(e, ctx)) {
      if (!s.debut.isBefore(ctx.maintenant)) return s;
    }
    return null;
  }

  @override
  String libelleAction(ZimbElement e, ContexteZimb ctx) {
    final p = _prochaine(e, ctx);
    if (p == null) return e.action ?? 'Réserver';
    final jour = p.jour == jourNoumea(ctx.maintenant)
        ? ''
        : '${libelleJour(p.jour, maintenant: ctx.maintenant).toLowerCase()} ';
    return '${e.action ?? 'Réserver'} · prochaine $jour${p.heure}';
  }

  @override
  String? adresseAction(ZimbElement e, ContexteZimb ctx) {
    final p = _prochaine(e, ctx);
    final reserver = e.details['reserver'];
    if (p != null && reserver is Map && reserver[p.cinema] is String) {
      return reserver[p.cinema] as String;
    }
    return e.url;
  }

  @override
  List<Widget> sectionsPropres(BuildContext context, ZimbElement e, ContexteZimb ctx) {
    final s = _seances(e, ctx);
    if (s.isEmpty) return const [];
    final releve = lireDate(ctx.seances?.maj);
    return [
      SectionFiche(
        titre: 'Séances',
        droite: releve == null ? null : 'relevées à ${heureNoumea(releve).replaceFirst(':', ' h ')}',
        enfant: _SeancesFiche(element: e, seances: s, ctx: ctx),
      ),
    ];
  }

  @override
  List<(String, String)> infos(ZimbElement e, ContexteZimb ctx) {
    final d = e.details;
    return [
      if (d['duree_min'] is int) ('Durée', duree(d['duree_min'] as int)),
      if (d['genres'] is List) ('Genres', (d['genres'] as List).join(', ')),
      if (d['age'] is String) ('Public', d['age'] as String),
      ('Séances', '${_seances(e, ctx).length} cette semaine'),
    ];
  }

  @override
  String? resumeInfos(ZimbElement e, ContexteZimb ctx) =>
      e.details['duree_min'] is int ? duree(e.details['duree_min'] as int) : null;
}

class _Heure extends StatelessWidget {
  const _Heure(this.s, this.ctx);
  final Seance s;
  final ContexteZimb ctx;

  @override
  Widget build(BuildContext context) {
    final passee = s.debut.isBefore(ctx.maintenant);
    final tag = s.version == 'VOST' ? 'VOST' : (s.options.contains('VIP') ? 'VIP' : null);
    if (passee) {
      return Text(
        s.heure,
        style: Textes.inter(
          13,
          FontWeight.w500,
          couleur: Z.encrePale,
        ).copyWith(decoration: TextDecoration.lineThrough, fontFeatures: const [FontFeature.tabularFigures()]),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: ctx.doux, borderRadius: BorderRadius.circular(8)),
      child: Text.rich(
        TextSpan(
          text: s.heure,
          style: Textes.inter(13, FontWeight.w700).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          children: [
            if (tag != null)
              TextSpan(
                text: ' $tag',
                style: Textes.inter(10, FontWeight.w700, couleur: const Color(0xFF0369A1)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Séances de la fiche : un jour choisi, puis les horaires par salle ; un
/// horaire mène à la réservation de sa salle.
class _SeancesFiche extends StatefulWidget {
  const _SeancesFiche({required this.element, required this.seances, required this.ctx});
  final ZimbElement element;
  final List<Seance> seances;
  final ContexteZimb ctx;

  @override
  State<_SeancesFiche> createState() => _SeancesFicheState();
}

class _SeancesFicheState extends State<_SeancesFiche> {
  late final List<String> _jours = () {
    final aujourdhui = jourNoumea(widget.ctx.maintenant);
    return {
      for (final s in widget.seances)
        if (s.jour.compareTo(aujourdhui) >= 0) s.jour,
    }.toList()..sort();
  }();
  late String? _jour = _jours.isEmpty ? null : _jours.first;

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    if (_jour == null) {
      return Text('Pas de séance à venir.', style: Textes.meta);
    }
    final duJour = widget.seances.where((s) => s.jour == _jour);
    final parSalle = <String, List<Seance>>{};
    for (final s in duJour) {
      parSalle.putIfAbsent(s.cinema, () => []).add(s);
    }
    final reserver = widget.element.details['reserver'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final j in _jours)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(libelleJour(j, maintenant: ctx.maintenant)),
                    selected: j == _jour,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _jour = j),
                    labelStyle: Textes.inter(13, FontWeight.w600, couleur: j == _jour ? Colors.white : Z.encre),
                    selectedColor: ctx.encre,
                    backgroundColor: Z.surface,
                    side: BorderSide(color: j == _jour ? ctx.encre : Z.trait12),
                    shape: const StadiumBorder(),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final entree in parSalle.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 6),
            child: Text(
              (ctx.seances?.cinema(entree.key).nom ?? entree.key).toUpperCase(),
              style: Textes.inter(11, FontWeight.w700, couleur: Z.encreDouce, lettres: 0.5),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in entree.value)
                _CreneauFiche(
                  seance: s,
                  ctx: ctx,
                  onTap: s.debut.isBefore(ctx.maintenant)
                      ? null
                      : () => ouvrirLien(
                          context,
                          reserver is Map && reserver[s.cinema] is String
                              ? reserver[s.cinema] as String
                              : widget.element.url,
                        ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CreneauFiche extends StatelessWidget {
  const _CreneauFiche({required this.seance, required this.ctx, this.onTap});
  final Seance seance;
  final ContexteZimb ctx;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final passee = onTap == null;
    final detail = [
      ?seance.version,
      ...seance.options.take(1),
      if (seance.prixXpf != null) '${nombre(seance.prixXpf!)} F',
    ].join(' · ');
    return Material(
      color: passee ? Z.piste : ctx.doux,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                seance.heure,
                style: Textes.inter(16, FontWeight.w700, couleur: passee ? Z.encrePale : Z.encre).copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  decoration: passee ? TextDecoration.lineThrough : null,
                ),
              ),
              Text(passee ? 'passée' : detail, style: Textes.inter(11, FontWeight.w500, couleur: Z.encreDouce)),
            ],
          ),
        ),
      ),
    );
  }
}
