// Carte commune d'un élément : vignette, surtitre (encre de la catégorie),
// titre, sous-titre, ligne propre à la catégorie, puis badges.

import 'package:flutter/material.dart';

import '../theme/jetons.dart';

class CarteElement extends StatelessWidget {
  const CarteElement({
    super.key,
    required this.vignette,
    required this.surtitre,
    required this.titre,
    required this.encre,
    this.sousTitre,
    this.ligne,
    this.badges = const [],
    this.onTap,
    this.attenuee = false,
  });

  final Widget vignette;
  final String surtitre;
  final String titre;
  final Color encre;
  final String? sousTitre;

  /// Emplacement « ligne propre » (séances, plateformes, preuve du test…).
  final Widget? ligne;
  final List<Widget> badges;
  final VoidCallback? onTap;

  /// Déjà vu : un peu en retrait.
  final bool attenuee;

  @override
  Widget build(BuildContext context) {
    final carte = Container(
      decoration: decorationCarte(),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Rayons.carte),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                vignette,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (surtitre.isNotEmpty)
                        Text(
                          surtitre.toUpperCase(),
                          style: Textes.surtitreCarte(encre),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 3),
                      Text(titre, style: Textes.titreCarte, maxLines: 3, overflow: TextOverflow.ellipsis),
                      if (sousTitre != null && sousTitre!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(sousTitre!, style: Textes.meta, maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                      if (ligne != null) ...[const SizedBox(height: 4), ligne!],
                      if (badges.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: badges,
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
    return attenuee ? Opacity(opacity: 0.62, child: carte) : carte;
  }
}
