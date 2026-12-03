// Images réseau : le cache disque partagé (donnees/cache_images.dart), un
// fondu doux et un décodage à la taille affichée.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../donnees/cache_images.dart';
import '../theme/jetons.dart';

export '../donnees/cache_images.dart' show imageGrande, vignetteYoutube;

/// Image réseau avec le cache des images, un fondu doux et un décodage à la taille
/// affichée.
class ImageReseau extends StatelessWidget {
  const ImageReseau(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.largeur,
    this.hauteur,
    this.alignement = Alignment.center,
    this.repli,
    this.fond,
  });

  final String url;
  final BoxFit fit;

  /// Largeur ou hauteur affichée (en points logiques), pour décoder l'image à
  /// la bonne taille au lieu de sa taille d'origine.
  final double? largeur;
  final double? hauteur;
  final Alignment alignement;
  final Widget? repli;
  final Color? fond;

  /// Banc de captures (`captures/`) : fournit les images préchargées en
  /// mémoire, sans cache disque ni réseau. Vide dans l'application.
  @visibleForTesting
  static ImageProvider? Function(String url)? fournisseurDeTest;

  @override
  Widget build(BuildContext context) {
    final test = fournisseurDeTest;
    if (test != null) {
      final vide = fond == null ? const SizedBox.shrink() : ColoredBox(color: fond!);
      final image = test(url);
      if (image == null) return repli ?? vide;
      return Image(
        image: image,
        fit: fit,
        alignment: alignement,
        width: largeur,
        height: hauteur,
        errorBuilder: (_, _, _) => repli ?? vide,
      );
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return CachedNetworkImage(
      imageUrl: url,
      cacheManager: cacheImages,
      fit: fit,
      alignment: alignement,
      width: largeur,
      height: hauteur,
      memCacheWidth: largeur == null ? null : (largeur! * dpr).round(),
      memCacheHeight: largeur == null && hauteur != null ? (hauteur! * dpr).round() : null,
      fadeInDuration: Durees.photo,
      fadeInCurve: courbeDouce,
      placeholder: (_, _) => fond == null ? const SizedBox.shrink() : ColoredBox(color: fond!),
      errorWidget: (_, _, _) => repli ?? (fond == null ? const SizedBox.shrink() : ColoredBox(color: fond!)),
    );
  }
}
