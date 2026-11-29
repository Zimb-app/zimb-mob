// Accueil « Quoi de neuf » : les catégories, ce soir au ciné, puis les
// nouveautés de chaque catégorie depuis la dernière visite (logique du hub
// zimb.app), avec « Déjà vu cette semaine » et « Marquer comme vu ».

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
import '../widgets/carte_affiche.dart';
import '../widgets/communs.dart';
import '../widgets/images.dart';
import '../widgets/mention.dart';
import 'cartes.dart';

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
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: Z.encre,
          onRefresh: depot.rafraichir,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                sliver: SliverList.list(
                  children: [
                    _Entete(onReglages: () => context.go('/plus')),
                    const SizedBox(height: 16),
                    _FausseRecherche(onTap: () => context.go('/recherche')),
                    const SizedBox(height: 20),
                    if (index == null)
                      MessageEtat(
                        depot.erreurIndex ?? 'Chargement de l’index…',
                        icone: depot.erreurIndex == null ? Icons.downloading_rounded : Icons.cloud_off_rounded,
                        action: depot.erreurIndex == null
                            ? null
                            : OutlinedButton(onPressed: depot.rafraichir, child: const Text('Réessayer')),
                      )
                    else ...[
                      const TitreSection('Catégories'),
                      const SizedBox(height: 12),
                      _Tuiles(depot: depot, index: index),
                    ],
                  ],
                ),
              ),
              if (index != null) ...[
                SliverToBoxAdapter(child: _CeSoir(depot: depot)),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: _BandeauVisite(depot: depot, visites: visites),
                  ),
                ),
                for (final c in index.categories.where((c) => c.nouveautes != null || c.synchronisation.parCurseur))
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: _SectionCategorie(
                        categorie: c,
                        depot: depot,
                        visites: visites,
                        tout: _ouvertes.contains(c.id),
                        onTout: () => setState(() => _ouvertes.add(c.id)),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
                  sliver: SliverList.list(
                    children: [
                      for (final c in index.categories.where((c) => c.attribution?.obligatoire == true)) ...[
                        MentionSource(categorie: c, logoSvg: c.id == 'tv' ? depot.logoTmdb : null, centree: true),
                        const SizedBox(height: 10),
                      ],
                      Center(
                        child: TextButton(
                          onPressed: () => context.go('/plus'),
                          child: Text(
                            'Toutes les sources',
                            style: Textes.inter(13, FontWeight.w600, couleur: Z.base.dispoOui.$1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Entete extends StatelessWidget {
  const _Entete({required this.onReglages});
  final VoidCallback onReglages;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                text: 'zimb',
                children: [
                  TextSpan(
                    text: '.',
                    style: TextStyle(color: Z.lagon),
                  ),
                ],
              ),
              style: Textes.logo,
            ),
            const SizedBox(height: 2),
            Text('Ce qui est vraiment dispo en Nouvelle-Calédonie', style: Textes.meta),
          ],
        ),
      ),
      Material(
        color: Z.surface,
        shape: CircleBorder(side: BorderSide(color: Z.trait10)),
        child: IconButton(
          tooltip: 'Réglages et sources',
          onPressed: onReglages,
          icon: Icon(Icons.settings_outlined, color: Z.encre, size: 21),
        ),
      ),
    ],
  );
}

class _FausseRecherche extends StatelessWidget {
  const _FausseRecherche({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Rechercher',
    child: Container(
      height: 50,
      decoration: BoxDecoration(
        color: Z.surface,
        borderRadius: BorderRadius.circular(Rayons.champ),
        border: Border.all(color: Z.trait10),
        boxShadow: Ombres.champ,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Rayons.champ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Icons.search_rounded, color: Z.encre, size: 21),
                const SizedBox(width: 10),
                Text('Un film, un jeu, une séance…', style: Textes.inter(15, FontWeight.w400, couleur: Z.encreDouce)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Tuiles extends StatelessWidget {
  const _Tuiles({required this.depot, required this.index});
  final Depot depot;
  final ZimbIndex index;

  @override
  Widget build(BuildContext context) => GridView.count(
    crossAxisCount: 2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: 1.32,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsets.zero,
    children: [for (final c in index.categories) _Tuile(categorie: c, depot: depot)],
  );
}

class _Tuile extends StatelessWidget {
  const _Tuile({required this.categorie, required this.depot});
  final Categorie categorie;
  final Depot depot;

  @override
  Widget build(BuildContext context) {
    final c = categorie;
    final n = depot.total(c.id);
    final enDirect = c.synchronisation.parCurseur;
    final etat = depot.etat(c.id);
    return Container(
      decoration: decorationCarte(rayon: Rayons.tuile),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(Rayons.tuile),
          onTap: () => context.go('/c/${c.id}'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: c.doux, borderRadius: BorderRadius.circular(13)),
                      child: Icon(iconeCategorie(c.icone), color: c.encre, size: 22),
                    ),
                    const Spacer(),
                    if (etat.enCours && n == 0)
                      SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: c.encre))
                    else if (enDirect)
                      Pastille('Direct', fond: c.doux, encre: c.encre, icone: Icons.circle)
                    else if (n > 0)
                      Pastille('$n', fond: c.doux, encre: c.encre),
                  ],
                ),
                const Spacer(),
                Text(c.nom, style: Textes.inter(17, FontWeight.w700, lettres: -0.17)),
                Text(
                  c.accroche,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Textes.inter(12, FontWeight.w400, couleur: Z.encreDouce, interligne: 1.25),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// « Ce soir au ciné » : les prochaines séances du jour, toutes salles.
class _CeSoir extends StatelessWidget {
  const _CeSoir({required this.depot});
  final Depot depot;

  @override
  Widget build(BuildContext context) {
    final c = depot.index?.categorie('cine');
    if (c == null) return const SizedBox.shrink();
    final maintenant = depot.maintenant();
    final aujourdhui = jourNoumea(maintenant);
    final prochaines = <(Seance, ZimbElement)>[];
    for (final e in depot.elements('cine')) {
      for (final s in SeancesCine.duFilm(e, depot.seances)) {
        if (s.jour == aujourdhui && !s.debut.isBefore(maintenant)) {
          prochaines.add((s, e));
          break; // la prochaine séance de chaque film
        }
      }
    }
    if (prochaines.isEmpty) return const SizedBox.shrink();
    prochaines.sort((a, b) => a.$1.debut.compareTo(b.$1.debut));
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TitreSection(
              "Ce soir au ciné",
              couleur: c.encre,
              droite: TextButton(
                onPressed: () => context.go('/c/cine'),
                child: Text('Tout voir', style: Textes.inter(13, FontWeight.w600, couleur: c.encre)),
              ),
            ),
          ),
          // Affiches en portrait, l'heure de la prochaine séance posée dessus.
          SizedBox(
            height: 262,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
              scrollDirection: Axis.horizontal,
              itemCount: prochaines.length.clamp(0, 12),
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final (s, e) = prochaines[i];
                final salle = depot.seances?.cinema(s.cinema).court ?? s.cinema;
                final affiche = declinaisonDe('cine').imageEntete(e);
                return SizedBox(
                  width: 136,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => ouvrirFiche(context, e),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 136,
                          height: 136 / ratioA4,
                          decoration: BoxDecoration(
                            color: c.doux,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: Ombres.carte,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (affiche != null) ImageReseau(affiche, largeur: 136),
                                Positioned(
                                  left: 8,
                                  bottom: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.92),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      s.heure,
                                      style: Textes.inter(
                                        15,
                                        FontWeight.w800,
                                        lettres: -0.3,
                                      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          e.titre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Textes.inter(13.5, FontWeight.w700),
                        ),
                        Text('$salle${s.version == null ? '' : ' · ${s.version}'}', style: Textes.petit),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// « Depuis votre dernière visite, … » et le bouton « Marquer comme vu ».
class _BandeauVisite extends StatelessWidget {
  const _BandeauVisite({required this.depot, required this.visites});
  final Depot depot;
  final Visites visites;

  @override
  Widget build(BuildContext context) {
    final total = depot.nouveautes.values.fold<int>(0, (s, l) => s + (l?.where(visites.estNeuf).length ?? 0));
    final ref = visites.reference;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Quoi de neuf', style: Textes.inter(22, FontWeight.w800, lettres: -0.5))),
            if (total > 0)
              Pastille(
                '$total ${total > 1 ? 'nouveautés' : 'nouveauté'}',
                fond: Z.base.dispoOui.$2,
                encre: Z.base.dispoOui.$1,
                grande: true,
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text.rich(
          ref == null
              ? const TextSpan(text: 'Première visite : les nouveautés de la semaine')
              : TextSpan(
                  text: 'Depuis votre dernière visite, ',
                  children: [
                    TextSpan(
                      text: dateLongue(ref),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
          style: Textes.meta,
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: total == 0 ? null : visites.marquerVu,
          icon: const Icon(Icons.done_all_rounded, size: 18),
          label: const Text('Marquer comme vu'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Z.encre,
            side: BorderSide(color: Z.trait12),
            backgroundColor: Z.surface,
            minimumSize: const Size(0, 44),
            shape: const StadiumBorder(),
            textStyle: Textes.inter(13.5, FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _SectionCategorie extends StatelessWidget {
  const _SectionCategorie({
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

  @override
  Widget build(BuildContext context) {
    final c = categorie;
    final charge = depot.nouveautes.containsKey(c.id);
    final liste = depot.nouveautes[c.id];
    final ctx = contexteDe(depot, c.id);
    final section = liste == null ? null : SectionNouveautes.decouper(liste, visites.estNeuf, tout: tout);

    // Les nouveautés en grandes cartes portrait ; le « déjà vu » en cartes
    // compactes, en retrait.
    final colonnes = declinaisonDe(c.id).colonnes(MediaQuery.sizeOf(context).width);
    Widget carte(Nouveaute n, {required bool vu}) {
      final e = depot.element(n.element.id) ?? n.element;
      final surtitre = [_surtitre(e, ctx), quand(n.ajouteLe, maintenant: ctx.maintenant)].join(' · ');
      final sous = c.synchronisation.parCurseur ? null : e.sousTitre;
      if (vu) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: carteCourte(context, e, ctx, surtitre: surtitre, sousTitre: sous, attenuee: true),
        );
      }
      return carteAffiche(context, e, ctx, surtitre: surtitre, sousTitre: sous, compacte: colonnes > 1);
    }

    final enTete = Row(
      children: [
        Container(
          width: 16,
          height: 3,
          decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 8),
        Text(c.nom, style: Textes.inter(18, FontWeight.w800, lettres: -0.3)),
        const SizedBox(width: 8),
        if (section != null && section.nbNeufs > 0)
          Pastille('${section.nbNeufs} nouveau${section.nbNeufs > 1 ? 'x' : ''}', fond: c.doux, encre: c.encre),
        const Spacer(),
        TextButton(
          onPressed: () => context.go('/c/${c.id}'),
          child: Text('Tout voir', style: Textes.inter(13, FontWeight.w600, couleur: c.encre)),
        ),
      ],
    );

    final corps = <Widget>[];
    if (!charge) {
      corps.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('Chargement…', style: Textes.meta),
        ),
      );
    } else if (section == null) {
      corps.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text("Indisponible pour l'instant.", style: Textes.meta),
        ),
      );
    } else if (liste!.isEmpty) {
      corps.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('Rien cette semaine.', style: Textes.meta),
        ),
      );
    } else {
      if (section.nbNeufs == 0) {
        corps.add(
          _Separateur(
            visites.reference == null
                ? 'Déjà vu cette semaine'
                : 'Rien de neuf depuis votre dernière visite · déjà vu cette semaine',
          ),
        );
      }
      // Une colonne de grandes cartes, deux pour les jeux (cartes carrées).
      for (final ligne in enLignes(section.neufs, colonnes)) {
        corps.add(
          Padding(
            padding: EdgeInsets.only(bottom: colonnes > 1 ? 12 : 18),
            child: colonnes == 1
                ? carte(ligne.first, vu: false)
                : LigneCartes(colonnes: colonnes, cartes: [for (final n in ligne) carte(n, vu: false)]),
          ),
        );
      }
      if (section.neufs.isNotEmpty && section.vus.isNotEmpty) {
        corps.add(const _Separateur('Déjà vu cette semaine'));
      }
      for (final n in section.vus) {
        corps.add(carte(n, vu: true));
      }
    }
    if (c.id == 'tv' && depot.departs.isNotEmpty) {
      corps.add(_Departs(depot.departs, visites));
    }
    if (section != null && section.reste > 0) {
      corps.add(
        Center(
          child: TextButton(
            onPressed: onTout,
            child: Text(
              'Voir les ${section.reste} autres de la semaine',
              style: Textes.inter(13.5, FontWeight.w600, couleur: c.encre),
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [enTete, const SizedBox(height: 6), ...corps],
    );
  }

  String _surtitre(ZimbElement e, ContexteZimb ctx) {
    if (e.projet == 'news') {
      return majuscule('${e.details['categorie'] ?? ctx.nomType(e.type)}');
    }
    // La première étiquette qui n'est pas déjà dans le sous-titre (phase d'un
    // jeu, salle de cinéma…), sinon le type.
    final sous = e.sousTitre ?? '';
    for (final t in e.etiquettes) {
      if (t != "Aujourd'hui" && !sous.contains(t)) return t;
    }
    return ctx.nomType(e.type);
  }
}

class _Separateur extends StatelessWidget {
  const _Separateur(this.texte);
  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 10),
    child: Row(
      children: [
        Expanded(child: Divider(color: Z.trait10)),
        Flexible(
          flex: 8,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              texte,
              textAlign: TextAlign.center,
              style: Textes.inter(12, FontWeight.w600, couleur: Z.encreDouce),
            ),
          ),
        ),
        Expanded(child: Divider(color: Z.trait10)),
      ],
    ),
  );
}

/// « Partis récemment des plateformes » (departs.json de tv).
class _Departs extends StatelessWidget {
  const _Departs(this.departs, this.visites);
  final List<Depart> departs;
  final Visites visites;

  @override
  Widget build(BuildContext context) {
    final ref = visites.reference == null ? '' : jourNoumea(visites.reference!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Separateur('Partis récemment des plateformes'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final d in departs.take(12))
              Opacity(
                opacity: d.date.compareTo(ref) > 0 ? 1 : 0.6,
                child: Pastille(
                  '${d.titre} · ${d.plateforme}, ${dateCourte(lireDate(d.date)!)}',
                  fond: Z.surface,
                  encre: Z.encre,
                  bord: Z.trait10,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}
