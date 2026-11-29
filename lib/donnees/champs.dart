// Lecture des chemins pointés de l'index (facettes, tris) et adresses des
// fiches.

import 'modeles.dart';

/// Valeurs d'un chemin pointé dans le JSON d'un élément.
///
/// `details.genres` rend la liste des genres ; `details.plateformes[].nom`
/// parcourt la liste des plateformes et rend leurs noms ; `dispo_nc` rend
/// `[true]`, `[false]` ou `[]`. Les valeurs nulles sont ignorées.
List<Object> valeursChamp(Map<String, dynamic> json, String champ) {
  Iterable<Object?> courant = [json];
  for (final morceau in champ.split('.')) {
    final liste = morceau.endsWith('[]');
    final cle = liste ? morceau.substring(0, morceau.length - 2) : morceau;
    final suivant = <Object?>[];
    for (final v in courant) {
      if (v is! Map) continue;
      final x = v[cle];
      if (liste) {
        if (x is List) suivant.addAll(x);
      } else {
        suivant.add(x);
      }
    }
    courant = suivant;
  }
  // Une feuille qui est une liste (details.genres) donne ses éléments.
  final sortie = <Object>[];
  for (final v in courant) {
    if (v is List) {
      sortie.addAll(v.whereType<Object>());
    } else if (v != null) {
      sortie.add(v);
    }
  }
  return sortie;
}

/// Première valeur d'un chemin pointé (pour trier), ou `null`.
Object? valeurChamp(Map<String, dynamic> json, String champ) {
  final v = valeursChamp(json, champ);
  return v.isEmpty ? null : v.first;
}

/// Même règle que `fiches.slug()` côté Python : « tv:movie-123 » → « movie-123 ».
String slug(String id) {
  final sansPrefixe = id.contains(':') ? id.split(':').skip(1).join(':') : id;
  final s = sansPrefixe.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-').replaceAll(RegExp(r'^[-.]+|[-.]+$'), '');
  return s.isEmpty ? 'element' : s;
}

/// Fiche web d'un élément : son champ `page`, sinon le modèle `fiche` de sa
/// catégorie.
String? adresseFiche(ZimbElement e, Categorie? c) =>
    e.page ?? (c?.fiche == null ? null : c!.fiche!.replaceAll('<slug>', slug(e.id)));

/// Endpoint JSON d'un élément : son champ `api`, sinon le modèle `element`.
String? adresseElement(ZimbElement e, Categorie? c) =>
    e.api ?? (c?.element == null ? null : c!.element!.replaceAll('<slug>', slug(e.id)));

/// Compare deux valeurs de tri (nombres, textes, dates ISO) ; les valeurs
/// absentes vont toujours à la fin.
int comparerValeurs(Object? a, Object? b, {required bool croissant}) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  int r;
  if (a is num && b is num) {
    r = a.compareTo(b);
  } else {
    r = _sansAccents('$a').compareTo(_sansAccents('$b'));
  }
  return croissant ? r : -r;
}

const _accents = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'á': 'a',
  'ã': 'a',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'í': 'i',
  'ô': 'o',
  'ö': 'o',
  'ó': 'o',
  'õ': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ú': 'u',
  'ÿ': 'y',
  'ñ': 'n',
  'œ': 'oe',
  'æ': 'ae',
};

/// Minuscules sans accents, pour comparer et filtrer.
String sansAccents(String s) => _sansAccents(s);

String _sansAccents(String s) {
  final b = StringBuffer();
  for (final r in s.toLowerCase().split('')) {
    b.write(_accents[r] ?? r);
  }
  return b.toString();
}
