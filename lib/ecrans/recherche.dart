import 'package:flutter/material.dart';

import '../widgets/communs.dart';

/// Écran livré à l'étape suivante.
class RechercheEcran extends StatelessWidget {
  const RechercheEcran({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: SafeArea(child: MessageEtat('Bientôt.')));
}
