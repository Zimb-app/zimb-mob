// Le logo « zimb. » : minuscules, Inter 800 dessinée en SVG (le seul élément
// en Inter), lettres à l'encre du mode courant, point lagon. Il ne se
// recompose jamais dans une autre police (DESIGN.md, « Logo »).

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/jetons.dart';

class LogoZimb extends StatelessWidget {
  const LogoZimb({super.key, this.hauteur = 24});

  /// Hauteur du dessin (lettres montantes comprises).
  final double hauteur;

  static const String asset = 'assets/logo/zimb.svg';

  /// Rapport largeur / hauteur de la boîte du SVG (5369 × 1520).
  static const double ratio = 5369 / 1520;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'zimb.',
    image: true,
    excludeSemantics: true,
    child: SvgPicture.asset(
      asset,
      height: hauteur,
      width: hauteur * ratio,
      theme: SvgTheme(currentColor: Z.encre),
      placeholderBuilder: (_) => SizedBox(height: hauteur, width: hauteur * ratio),
    ),
  );
}
