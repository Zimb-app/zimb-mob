// Vignette d'un élément : affiche 2:3 (film, série), icône carrée (jeu
// Android), bandeau (jeu PC), ou initiale sur la couleur de la catégorie
// quand il n'y a pas d'image.

import 'package:flutter/material.dart';

import '../donnees/modeles.dart';
import '../theme/jetons.dart';
import 'images.dart';

enum FormeVignette {
  affiche(56, 84, 10),
  carree(64, 64, 16),
  bandeau(96, 45, 10),
  sans(56, 56, 15);

  const FormeVignette(this.largeur, this.hauteur, this.rayon);
  final double largeur, hauteur, rayon;
}

class Vignette extends StatelessWidget {
  const Vignette({
    super.key,
    required this.element,
    required this.categorie,
    required this.forme,
    this.echelle = 1,
    this.contenuSans,
  });

  final ZimbElement element;
  final Categorie? categorie;
  final FormeVignette forme;
  final double echelle;

  /// Contenu de la vignette sans image (actus : nombre de sources).
  final Widget? contenuSans;

  @override
  Widget build(BuildContext context) {
    final l = forme.largeur * echelle, h = forme.hauteur * echelle;
    final doux = categorie?.doux ?? Z.neutreDoux;
    final encre = categorie?.encre ?? Z.neutre;
    final rayon = BorderRadius.circular(forme.rayon * echelle);
    final initiale = Center(
      child:
          contenuSans ??
          Text(
            element.titre.characters.first.toUpperCase(),
            style: Textes.inter(22 * echelle, FontWeight.w800, couleur: encre),
          ),
    );
    // Vignette carrée : la version légère (WebP 480 × 480) quand elle existe,
    // plus légère que l'icône PNG d'origine.
    final image = (forme == FormeVignette.carree ? element.images['carre'] : null) ?? element.image;
    return ClipRRect(
      borderRadius: rayon,
      child: Container(
        width: l,
        height: h,
        color: doux,
        child: image == null || forme == FormeVignette.sans
            ? initiale
            : ImageReseau(image, largeur: l, repli: initiale),
      ),
    );
  }
}
