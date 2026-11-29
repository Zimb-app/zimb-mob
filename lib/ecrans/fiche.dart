import 'package:flutter/material.dart';

import '../donnees/modeles.dart';
import '../widgets/communs.dart';

/// Écran livré à l'étape suivante.
class FicheEcran extends StatelessWidget {
  const FicheEcran({super.key, required this.id, this.apercu});
  final String id;
  final ZimbElement? apercu;

  @override
  Widget build(BuildContext context) => const Scaffold(body: SafeArea(child: MessageEtat('Bientôt.')));
}
