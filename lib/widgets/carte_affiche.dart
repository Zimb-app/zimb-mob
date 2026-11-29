// Grande carte portrait (format proche de l'A4) : l'image occupe toute la
// carte, le surtitre, le titre et le sous-titre sont posés sur un dégradé en
// bas de l'image, style magazine ; la ligne propre et les badges suivent
// dessous, sur la surface claire.

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/jetons.dart';
import 'images.dart';

/// Rapport largeur / hauteur du format A4 en portrait.
const double ratioA4 = 1 / 1.414;

/// Ce qu'une catégorie met dans l'image de ses grandes cartes.
class PlanAffiche {
  const PlanAffiche({
    this.image,
    this.plein = true,
    this.premierPlan,
    this.icone = false,
    this.couverture,
    this.ratio = ratioA4,
  });

  /// Image de fond, qui couvre toute la carte. Floutée quand [plein] est faux
  /// (image trop petite ou en paysage) : [premierPlan] est alors posé net au
  /// centre.
  final String? image;
  final bool plein;
  final String? premierPlan;

  /// [premierPlan] est une icône carrée (jeu Android) plutôt qu'une capture.
  final bool icone;

  /// Couverture dessinée, sans image (actus).
  final Widget? couverture;

  /// Largeur / hauteur de l'image.
  final double ratio;
}

class CarteAffiche extends StatelessWidget {
  const CarteAffiche({
    super.key,
    required this.plan,
    required this.surtitre,
    required this.titre,
    required this.accent,
    required this.doux,
    this.sousTitre,
    this.badgesHaut = const [],
    this.texte,
    this.ligne,
    this.badges = const [],
    this.onTap,
    this.compacte = false,
  });

  final PlanAffiche plan;
  final String surtitre;
  final String titre;
  final String? sousTitre;
  final Color accent;
  final Color doux;

  /// Badges posés en haut de l'image (disponibilité NC, note).
  final List<Widget> badgesHaut;

  /// Texte d'accroche sous l'image (résumé d'une histoire).
  final String? texte;

  /// Emplacement « ligne propre » de la catégorie, sous l'image.
  final Widget? ligne;
  final List<Widget> badges;
  final VoidCallback? onTap;

  /// Carte d'une grille à plusieurs colonnes : texte plus petit.
  final bool compacte;

  static const double rayon = 22;

  @override
  Widget build(BuildContext context) {
    final dessous = [
      if (texte != null && texte!.isNotEmpty)
        Text(
          texte!,
          style: compacte ? Textes.meta : Textes.corps,
          maxLines: compacte ? 3 : 4,
          overflow: TextOverflow.ellipsis,
        ),
      ?ligne,
      if (badges.isNotEmpty)
        Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: badges),
    ];
    return Semantics(
      button: onTap != null,
      label: titre,
      child: Container(
        decoration: decorationCarte(rayon: rayon),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(rayon),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: plan.ratio,
                    child: LayoutBuilder(
                      builder: (context, c) => Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRect(
                            child: _Fond(plan: plan, largeur: c.maxWidth, accent: accent, doux: doux, titre: titre),
                          ),
                          // Dégradé sous le texte : l'image reste lisible en haut.
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x00091A22), Color(0x00091A22), Color(0x99091A22), Color(0xF0091A22)],
                                stops: [0, 0.42, 0.68, 1],
                              ),
                            ),
                          ),
                          if (badgesHaut.isNotEmpty)
                            Positioned(
                              left: compacte ? 10 : 14,
                              top: compacte ? 10 : 14,
                              right: compacte ? 10 : 14,
                              child: Wrap(spacing: 6, runSpacing: 6, children: [for (final b in badgesHaut) _Verre(b)]),
                            ),
                          Positioned(
                            left: compacte ? 12 : 18,
                            right: compacte ? 12 : 18,
                            bottom: compacte ? 12 : 18,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (surtitre.isNotEmpty)
                                  Row(
                                    children: [
                                      Container(
                                        width: 16,
                                        height: 2,
                                        decoration: BoxDecoration(color: doux, borderRadius: BorderRadius.circular(2)),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          surtitre.toUpperCase(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Textes.surtitre(doux).copyWith(
                                            fontSize: compacte ? 10 : 11.5,
                                            letterSpacing: compacte ? 0.5 : null,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                const SizedBox(height: 6),
                                Text(
                                  titre,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: Textes.inter(
                                    compacte ? 16.5 : 25,
                                    FontWeight.w800,
                                    couleur: Colors.white,
                                    interligne: compacte ? 1.12 : 1.08,
                                    lettres: compacte ? -0.2 : -0.6,
                                  ),
                                ),
                                if (sousTitre != null && sousTitre!.isNotEmpty) ...[
                                  SizedBox(height: compacte ? 3 : 6),
                                  Text(
                                    sousTitre!,
                                    maxLines: compacte ? 1 : 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Textes.inter(
                                      compacte ? 12 : 13.5,
                                      FontWeight.w500,
                                      couleur: Colors.white.withValues(alpha: 0.82),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (dessous.isNotEmpty)
                    Padding(
                      padding: compacte
                          ? const EdgeInsets.fromLTRB(12, 10, 12, 12)
                          : const EdgeInsets.fromLTRB(16, 12, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (i, w) in dessous.indexed) ...[if (i > 0) const SizedBox(height: 8), w],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Fond extends StatelessWidget {
  const _Fond({
    required this.plan,
    required this.largeur,
    required this.accent,
    required this.doux,
    required this.titre,
  });
  final PlanAffiche plan;
  final double largeur;
  final Color accent;
  final Color doux;
  final String titre;

  @override
  Widget build(BuildContext context) {
    final degrade = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [doux, Color.lerp(doux, accent, 0.55)!],
        ),
      ),
    );
    if (plan.couverture != null) return Stack(fit: StackFit.expand, children: [degrade, plan.couverture!]);
    final image = plan.image;
    if (image == null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          degrade,
          Center(
            child: Text(
              titre.characters.first.toUpperCase(),
              style: Textes.inter(120, FontWeight.w800, couleur: accent.withValues(alpha: 0.5)),
            ),
          ),
        ],
      );
    }
    if (plan.plein) return ImageReseau(image, largeur: largeur, fond: doux, repli: degrade);

    // Image en paysage ou trop petite : la même, floutée, en fond, et le
    // premier plan net au centre.
    final net = plan.premierPlan;
    return Stack(
      fit: StackFit.expand,
      children: [
        degrade,
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22, tileMode: TileMode.decal),
          child: Transform.scale(scale: 1.15, child: ImageReseau(image, largeur: 90)),
        ),
        ColoredBox(color: Colors.black.withValues(alpha: 0.18)),
        if (net != null)
          Align(
            alignment: const Alignment(0, -0.32),
            child: plan.icone
                ? Container(
                    width: largeur * 0.42,
                    height: largeur * 0.42,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(largeur * 0.1),
                      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, 14))],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(largeur * 0.1),
                      child: ImageReseau(net, largeur: largeur * 0.42),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.all(Radius.circular(14)),
                          boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, 14))],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: ImageReseau(net, largeur: largeur - 32),
                        ),
                      ),
                    ),
                  ),
          ),
      ],
    );
  }
}

/// Badge posé sur l'image : léger fond blanc pour rester lisible.
class _Verre extends StatelessWidget {
  const _Verre(this.enfant);
  final Widget enfant;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(999),
      boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 3))],
    ),
    child: enfant,
  );
}

/// Cartes en lignes de [colonnes] : chaque ligne prend la hauteur de sa plus
/// grande carte, pour que les cartes voisines s'alignent.
class LigneCartes extends StatelessWidget {
  const LigneCartes({super.key, required this.cartes, required this.colonnes, this.espacement = 12});
  final List<Widget> cartes;
  final int colonnes;
  final double espacement;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < colonnes; i++) ...[
          if (i > 0) SizedBox(width: espacement),
          Expanded(child: i < cartes.length ? cartes[i] : const SizedBox.shrink()),
        ],
      ],
    ),
  );
}

/// Découpe une liste en lignes de [colonnes] éléments.
List<List<T>> enLignes<T>(List<T> liste, int colonnes) => [
  for (var i = 0; i < liste.length; i += colonnes)
    liste.sublist(i, i + colonnes > liste.length ? liste.length : i + colonnes),
];
