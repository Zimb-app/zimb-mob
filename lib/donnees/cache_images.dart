// Cache disque des images. Une image n'est retirée que lorsque plus aucun
// élément local (catalogues, nouveautés, favoris) ne la référence : rien
// n'est retéléchargé tant que l'élément reste accessible.

import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Même clé que le cache par défaut des premières versions : les images déjà
/// téléchargées sont reprises telles quelles.
const String _cle = 'libCachedImageData';

final CacheObjectProvider _repertoire = CacheObjectProvider(databaseName: _cle);

/// Pas de limite de nombre ; une image restée six mois sans être affichée
/// est oubliée (durée maximale de cache des conditions TMDB).
final CacheManager cacheImages = CacheManager(
  Config(_cle, stalePeriod: const Duration(days: 180), maxNrOfCacheObjects: 1000000, repo: _repertoire),
);

/// Variante grand format d'une image, quand sa source en propose une :
/// affiches TMDB en 780 px, affiches Cinécity « medium », captures Steam
/// 1920 × 1080, icônes du Play Store en 480 px. Repli pour les éléments sans
/// versions légères (`ZimbElement.images`, hébergées par zimb, déjà à la
/// bonne taille : elles passent telles quelles).
String imageGrande(String url) {
  if (url.contains('image.tmdb.org/t/p/')) return url.replaceFirst(RegExp(r'/t/p/w\d+/'), '/t/p/w780/');
  if (url.contains('cinecity.nc/movie/poster/') && url.endsWith('/small')) {
    return '${url.substring(0, url.length - 'small'.length)}medium';
  }
  if (url.contains('steamstatic.com') && url.contains('.600x338.')) return url.replaceFirst('.600x338.', '.1920x1080.');
  if (url.contains('play-lh.googleusercontent.com') && url.contains('=w256-h256')) {
    return url.replaceFirst('=w256-h256', '=w480-h480');
  }
  return url;
}

/// Vignette (image fixe) d'une vidéo YouTube.
String vignetteYoutube(String id) => 'https://i.ytimg.com/vi/$id/hqdefault.jpg';

/// Toutes les images qu'un élément peut afficher : chaque adresse de son
/// JSON, sa variante grand format, et les vignettes de ses vidéos.
Set<String> imagesDe(Map<String, dynamic> json) {
  final sortie = <String>{};
  void parcourir(Object? v) {
    if (v is String) {
      if (v.startsWith('http')) {
        sortie.add(v);
        sortie.add(imageGrande(v));
      }
    } else if (v is Map) {
      v.values.forEach(parcourir);
    } else if (v is List) {
      v.forEach(parcourir);
    }
  }

  parcourir(json);
  final medias = json['medias'];
  if (medias is List) {
    for (final m in medias.whereType<Map>()) {
      if (m['type'] == 'youtube' && m['id'] != null) sortie.add(vignetteYoutube('${m['id']}'));
    }
  }
  return sortie;
}

/// Retire du cache les images qu'aucun élément local ne référence plus
/// (élément sorti des catalogues, histoire oubliée). Rend leur nombre.
Future<int> purgerImages(Set<String> utiles) async {
  await _repertoire.open();
  var n = 0;
  for (final o in await _repertoire.getAllObjects()) {
    if (utiles.contains(o.key) || utiles.contains(o.url)) continue;
    await cacheImages.removeFile(o.key);
    n++;
  }
  return n;
}
