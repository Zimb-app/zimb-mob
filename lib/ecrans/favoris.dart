// Favoris : gardés sur le téléphone (sans compte), avec une copie de
// l'élément pour rester visibles hors ligne ou après sa sortie du catalogue.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../donnees/depot.dart';
import '../theme/jetons.dart';
import '../widgets/communs.dart';
import 'cartes.dart';

class FavorisEcran extends StatelessWidget {
  const FavorisEcran({super.key});

  @override
  Widget build(BuildContext context) {
    final depot = context.watch<Depot>();
    final favoris = depot.favoris;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
          children: [
            Text('Favoris', style: Textes.titreEcran),
            const SizedBox(height: 4),
            Text('Sur ce téléphone, sans compte.', style: Textes.meta),
            const SizedBox(height: 16),
            if (depot.index == null)
              const MessageEtat('Chargement…')
            else if (favoris.isEmpty)
              const MessageEtat(
                'Touchez le cœur d’une fiche pour la retrouver ici.',
                icone: Icons.favorite_border_rounded,
              )
            else
              for (final e in favoris)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: carteCourte(
                    context,
                    e,
                    contexteDe(depot, e.projet),
                    surtitre: [
                      depot.index!.categorie(e.projet)?.nom ?? e.projet,
                      depot.index!.nomType(e.type),
                    ].join(' · '),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
