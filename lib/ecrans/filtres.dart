// Filtres et tris du catalogue, lus dans l'index (`facettes`, `tris`).

import '../declinaisons/declinaison.dart';
import '../donnees/champs.dart';
import '../donnees/modeles.dart';

class EtatFiltres {
  const EtatFiltres({this.option, this.facettes = const {}, this.tri, this.texte = '', this.favorisSeuls = false});

  /// Option du sélecteur propre (liste, phase, jour, rubrique).
  final String? option;

  /// Valeur choisie par facette (id de facette → valeur).
  final Map<String, String> facettes;

  /// Id du tri ; `null` : le premier de l'index.
  final String? tri;
  final String texte;
  final bool favorisSeuls;

  EtatFiltres copie({String? option, Map<String, String>? facettes, String? tri, String? texte, bool? favorisSeuls}) =>
      EtatFiltres(
        option: option ?? this.option,
        facettes: facettes ?? this.facettes,
        tri: tri ?? this.tri,
        texte: texte ?? this.texte,
        favorisSeuls: favorisSeuls ?? this.favorisSeuls,
      );

  bool get actifs => facettes.isNotEmpty || texte.isNotEmpty || favorisSeuls;
}

/// Une facette dont les valeurs sont des booléens (`dispo_nc`) devient une
/// puce bascule (« En NC » : seulement `true`).
bool facetteBooleenne(Facette f) => f.champ == 'dispo_nc' || f.champ.endsWith('.dispo_nc');

bool _correspond(ZimbElement e, Facette f, String valeur) => valeursChamp(e.json, f.champ).any((v) => '$v' == valeur);

/// Éléments retenus par le sélecteur, les facettes, le texte et les favoris.
List<ZimbElement> filtrer(
  List<ZimbElement> elements,
  Categorie c,
  Declinaison d,
  ContexteZimb ctx,
  EtatFiltres f, {
  bool Function(String id)? estFavori,
}) {
  final q = sansAccents(f.texte.trim());
  return elements.where((e) {
    if (f.option != null && !d.dansOption(e, f.option!, ctx)) return false;
    for (final entree in f.facettes.entries) {
      final facette = c.facette(entree.key);
      if (facette != null && !_correspond(e, facette, entree.value)) return false;
    }
    if (f.favorisSeuls && estFavori != null && !estFavori(e.id)) return false;
    if (q.isNotEmpty) {
      final texte = sansAccents([e.titre, e.sousTitre ?? '', ...e.etiquettes].join(' '));
      if (!q.split(RegExp(r'\s+')).every(texte.contains)) return false;
    }
    return true;
  }).toList();
}

Tri? triDe(Categorie c, String? id) {
  for (final t in c.tris) {
    if (t.id == id) return t;
  }
  return c.tris.isEmpty ? null : c.tris.first;
}

/// Trie selon un tri de l'index ; [valeur] remplace la lecture du champ pointé
/// (la déclinaison du ciné trie sur la prochaine séance à venir).
List<ZimbElement> trier(List<ZimbElement> elements, Tri? tri, {Object? Function(ZimbElement)? valeur}) {
  if (tri == null) return elements;
  final l = List.of(elements);
  final lire = valeur ?? (ZimbElement e) => valeurChamp(e.json, tri.champ);
  final valeurs = {for (final e in l) e.id: lire(e)};
  // Tri stable : à valeur égale, l'ordre du catalogue est gardé.
  final rang = {for (final (i, e) in l.indexed) e.id: i};
  l.sort((a, b) {
    final r = comparerValeurs(valeurs[a.id], valeurs[b.id], croissant: tri.croissant);
    return r != 0 ? r : rang[a.id]!.compareTo(rang[b.id]!);
  });
  return l;
}

/// Valeurs d'une facette parmi des éléments, avec leur nombre, les plus
/// fréquentes d'abord (l'ordre de l'index quand il donne les libellés).
List<(String, int)> valeursFacette(List<ZimbElement> elements, Facette f) {
  final comptes = <String, int>{};
  for (final e in elements) {
    for (final v in valeursChamp(e.json, f.champ).map((v) => '$v').toSet()) {
      if (v.isEmpty) continue;
      comptes[v] = (comptes[v] ?? 0) + 1;
    }
  }
  final ordre = f.valeurs.keys.toList();
  final l = comptes.entries.map((e) => (e.key, e.value)).toList();
  l.sort((a, b) {
    final ia = ordre.indexOf(a.$1), ib = ordre.indexOf(b.$1);
    if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
    if (ia >= 0) return -1;
    if (ib >= 0) return 1;
    return b.$2.compareTo(a.$2);
  });
  return l;
}
