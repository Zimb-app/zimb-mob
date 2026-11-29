import 'package:flutter/material.dart';

import '../widgets/communs.dart';

/// Écran livré à l'étape suivante.
class CatalogueEcran extends StatelessWidget {
  const CatalogueEcran({super.key, required this.categorieId});
  final String categorieId;

  @override
  Widget build(BuildContext context) => const Scaffold(body: SafeArea(child: MessageEtat('Bientôt.')));
}
