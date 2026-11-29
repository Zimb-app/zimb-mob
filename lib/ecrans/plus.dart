// Plus : sources (mention de chaque source, logo et phrase TMDB), état de la
// synchronisation par catégorie, conditions d'usage.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../donnees/depot.dart';
import '../donnees/visites.dart';
import '../outils/dates.dart';
import '../outils/liens.dart';
import '../theme/jetons.dart';
import '../widgets/communs.dart';
import '../widgets/mention.dart';

class PlusEcran extends StatelessWidget {
  const PlusEcran({super.key});

  @override
  Widget build(BuildContext context) {
    final depot = context.watch<Depot>();
    final visites = context.watch<Visites>();
    final index = depot.index;
    final maintenant = depot.maintenant();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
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
            const SizedBox(height: 6),
            Text(
              index?.description ?? 'Ce qui est vraiment disponible en Nouvelle-Calédonie.',
              style: Textes.corps.copyWith(color: Z.encreDouce),
            ),
            const SizedBox(height: 24),
            const TitreSection('Sources'),
            const SizedBox(height: 10),
            if (index != null)
              for (final c in index.categories) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: decorationCarte(ombre: false),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(iconeCategorie(c.icone), size: 20, color: c.encre),
                          const SizedBox(width: 8),
                          Text(c.nom, style: Textes.titreSection),
                          const Spacer(),
                          TextButton(
                            onPressed: () => ouvrirLien(context, c.site),
                            child: Text(c.domaine, style: Textes.inter(12.5, FontWeight.w600, couleur: c.encre)),
                          ),
                        ],
                      ),
                      MentionSource(categorie: c, logoSvg: c.id == 'tv' ? depot.logoTmdb : null),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 14),
            const TitreSection('Synchronisation'),
            const SizedBox(height: 10),
            if (index != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: decorationCarte(ombre: false),
                child: Column(
                  children: [
                    for (final c in index.categories)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(c.nom, style: Textes.inter(14, FontWeight.w600))),
                            Text(_etat(depot, c.id, maintenant), style: Textes.petit),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: depot.synchronisationEnCours ? null : depot.rafraichir,
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: Text(depot.synchronisationEnCours ? 'En cours…' : 'Synchroniser'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: visites.marquerVu,
                    icon: const Icon(Icons.done_all_rounded, size: 18),
                    label: const Text('Tout marquer vu'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Les catalogues sont gardés sur le téléphone pour fonctionner hors ligne ; seuls les changements sont '
              'téléchargés. Les données TMDB ne sont jamais gardées plus de six mois.',
              style: Textes.petit,
            ),
            const SizedBox(height: 24),
            const TitreSection('Conditions'),
            const SizedBox(height: 10),
            Text(
              'Application gratuite et sans publicité, à usage non commercial. Aucun compte, aucune donnée '
              'personnelle envoyée : les favoris et la date de dernière visite restent sur ce téléphone. Les noms, '
              'images et textes des plateformes, boutiques, cinémas et journaux appartiennent à leurs propriétaires.',
              style: Textes.meta,
            ),
          ],
        ),
      ),
    );
  }

  String _etat(Depot depot, String projet, DateTime maintenant) {
    final e = depot.etat(projet);
    if (e.enCours) return 'en cours…';
    final n = depot.total(projet);
    final le = e.local.synchroLe;
    final r = e.local.revision;
    return [
      '$n',
      if (r != null) 'rév. $r',
      le == null ? 'jamais' : fraicheur(le, maintenant: maintenant),
      if (e.erreur != null) 'hors ligne',
    ].join(' · ');
  }
}
