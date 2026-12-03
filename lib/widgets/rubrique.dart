// La grammaire commune de DESIGN.md, pour l'application : la rubrique
// (trait de catégorie, titre en capitales, compteur mono, lien d'action, liste,
// filet d'encre de 2 px), l'élément de liste, la puce NC, le séparateur
// « Déjà vu cette semaine » et le lien d'action souligné.

import 'package:flutter/material.dart';

import '../donnees/modeles.dart';
import '../theme/jetons.dart';
import 'images.dart';

/// Trait de catégorie : un rectangle de 18 × 3 posé avant un titre de rubrique.
class TraitCategorie extends StatelessWidget {
  const TraitCategorie(this.couleur, {super.key});
  final Color couleur;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: Mesures.trait,
    child: ColoredBox(color: couleur),
  );
}

/// Lien d'action : Label en capitales, souligné d'un filet clair (« Tout
/// voir », « Voir les 12 autres ») ; cible de 48 dp.
class LienAction extends StatelessWidget {
  const LienAction(this.texte, {super.key, required this.onTap, this.semantique});
  final String texte;
  final VoidCallback onTap;

  /// Libellé lu par TalkBack, quand le texte seul est ambigu (« Tout voir le streaming »).
  final String? semantique;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semantique ?? texte,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Mesures.cible, minWidth: Mesures.cible),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Align(
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Z.filet)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(texte.toUpperCase(), style: Textes.label()),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Rubrique : le composant signature. Trait de catégorie, titre en Headline
/// capitales, compteur en mono gris, lien d'action à droite, la liste, puis
/// le filet d'encre de 2 px qui la ferme.
class Rubrique extends StatelessWidget {
  const Rubrique({
    super.key,
    required this.titre,
    required this.couleur,
    required this.enfants,
    this.compteur,
    this.action,
    this.onAction,
    this.semantiqueAction,
  });

  final String titre;
  final Color couleur;
  final String? compteur;
  final String? action;
  final VoidCallback? onAction;
  final String? semantiqueAction;
  final List<Widget> enfants;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: Z.encre, width: Mesures.filetRubrique),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Padding(padding: const EdgeInsets.only(right: 10), child: TraitCategorie(couleur)),
                        ),
                        TextSpan(text: titre.toUpperCase()),
                        // Le compteur ne se coupe jamais : il passe entier à la ligne.
                        if (compteur != null) ...[
                          const TextSpan(text: ' '),
                          TextSpan(text: compteur!.replaceAll(' ', ' '), style: Textes.chiffres()),
                        ],
                      ],
                    ),
                    style: Textes.rubrique,
                  ),
                ),
              ),
              if (action != null && onAction != null) ...[
                const SizedBox(width: 10),
                LienAction(action!, onTap: onAction!, semantique: semantiqueAction),
              ],
            ],
          ),
          const SizedBox(height: 4),
          ...enfants,
        ],
      ),
    ),
  );
}

/// Puce NC : un libellé par état, en Label couleur d'état, sans fond ni
/// cadre, précédé d'un carré plein de 6 px. [eteinte] : en gris note (déjà vu).
class PuceNc extends StatelessWidget {
  const PuceNc(this.dispo, {super.key, this.eteinte = false});
  final bool? dispo;
  final bool eteinte;

  @override
  Widget build(BuildContext context) {
    final (texte, couleur) = switch (dispo) {
      true => ('Dispo NC', Z.dispo),
      false => ('Absent NC', Z.absent),
      null => ('À vérifier', Z.aVerifier),
    };
    final c = eteinte ? Z.gris : couleur;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 6, height: 6, child: ColoredBox(color: c)),
        const SizedBox(width: 5),
        Text(texte.toUpperCase(), style: Textes.label(c)),
      ],
    );
  }
}

/// Forme de la vignette d'un élément de liste.
enum FormeListe {
  /// 52 × 52 (jeux PC, actus avec image).
  carree,

  /// Icône d'un jeu Android : 52 × 52, arrondie à 22 % comme son visuel.
  icone,

  /// Affiche 2:3 d'un film ou d'une série : 52 × 78.
  affiche,

  /// Pas de vignette (actus sans image).
  aucune,
}

/// Vignette d'un élément de liste : l'image sur le fond de vignette, sans
/// cadre ; la place reste en fond de vignette si l'image manque.
class VignetteListe extends StatelessWidget {
  const VignetteListe({super.key, required this.element, required this.forme});
  final ZimbElement element;
  final FormeListe forme;

  @override
  Widget build(BuildContext context) {
    const l = Mesures.vignette;
    final h = forme == FormeListe.affiche ? Mesures.hauteurAffiche : Mesures.vignette;
    final url = switch (forme) {
      FormeListe.affiche => element.images['portrait'] ?? element.image,
      _ => element.images['carre'] ?? element.image,
    };
    final fond = SizedBox(
      width: l,
      height: h,
      child: ColoredBox(color: Z.vignette),
    );
    final image = url == null
        ? fond
        : SizedBox(
            width: l,
            height: h,
            child: ImageReseau(url, largeur: l, hauteur: h, fond: Z.vignette, repli: fond),
          );
    if (forme == FormeListe.icone) {
      return ClipRRect(borderRadius: BorderRadius.circular(Rayons.iconeJeu(l)), child: image);
    }
    return image;
  }
}

/// Élément de liste : vignette à gauche, puis le titre (Title), la méta
/// (italique, gris note) et une ligne Label. Filet clair au-dessus ; ni cadre,
/// ni fond. [vu] : déjà vu cette semaine, méta et labels en gris note (le
/// titre et la vignette ne changent pas ; jamais d'opacité).
class ElementListe extends StatelessWidget {
  const ElementListe({
    super.key,
    required this.titre,
    required this.onTap,
    this.vignette,
    this.meta,
    this.labels = const [],
    this.filet = true,
    this.styleTitre,
    this.texte,
  });

  final String titre;
  final VoidCallback onTap;
  final Widget? vignette;
  final String? meta;

  /// La ligne Label : surtitre, moment, puce NC.
  final List<Widget> labels;
  final bool filet;

  /// Style du titre (la une des actus : Headline).
  final TextStyle? styleTitre;

  /// Texte courant sous le titre (résumé de la une).
  final String? texte;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: filet ? Border(top: BorderSide(color: Z.filet)) : null,
    ),
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Mesures.cible),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (vignette != null) ...[vignette!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titre,
                      style: styleTitre ?? Textes.titre,
                      maxLines: styleTitre == null ? 2 : 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (meta != null && meta!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(meta!, style: Textes.meta, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                    if (texte != null && texte!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(texte!, style: Textes.corps, maxLines: 4, overflow: TextOverflow.ellipsis),
                    ],
                    if (labels.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: labels),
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
}

/// « DÉJÀ VU CETTE SEMAINE » : filet clair pointillé, puis le Label en gris.
class SeparateurVu extends StatelessWidget {
  const SeparateurVu(this.texte, {super.key});
  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomPaint(size: const Size.fromHeight(1), painter: _Pointilles(Z.filet)),
        const SizedBox(height: 8),
        Text(texte.toUpperCase(), style: Textes.label(Z.gris)),
      ],
    ),
  );
}

class _Pointilles extends CustomPainter {
  const _Pointilles(this.couleur);
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = couleur;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 3, 1), p);
    }
  }

  @override
  bool shouldRepaint(_Pointilles old) => old.couleur != couleur;
}
