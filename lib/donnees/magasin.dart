// Stockage local : les catalogues synchronisés (pour le hors ligne), l'état
// de synchronisation de chaque catégorie, quelques documents mis en cache
// (index, nouveautés, séances) et les favoris.

import 'dart:convert';

/// État de synchronisation d'une catégorie.
class EtatLocal {
  const EtatLocal({
    this.revision,
    this.maj,
    this.synchroLe,
    this.completLe,
    this.curseur,
  });

  /// Révision du catalogue local (mode manifeste).
  final int? revision;

  /// Date de mise à jour des données (`maj` du manifeste).
  final String? maj;

  /// Dernière synchronisation réussie.
  final DateTime? synchroLe;

  /// Dernier téléchargement du catalogue complet.
  final DateTime? completLe;

  /// Curseur `{depuis, apres_id}` (mode curseur, news).
  final Map<String, dynamic>? curseur;

  EtatLocal copie({
    int? revision,
    String? maj,
    DateTime? synchroLe,
    DateTime? completLe,
    Map<String, dynamic>? curseur,
  }) =>
      EtatLocal(
        revision: revision ?? this.revision,
        maj: maj ?? this.maj,
        synchroLe: synchroLe ?? this.synchroLe,
        completLe: completLe ?? this.completLe,
        curseur: curseur ?? this.curseur,
      );

  Map<String, dynamic> toJson() => {
        'revision': revision,
        'maj': maj,
        'synchro_le': synchroLe?.toIso8601String(),
        'complet_le': completLe?.toIso8601String(),
        'curseur': curseur,
      };

  factory EtatLocal.fromJson(Map<String, dynamic> j) => EtatLocal(
        revision: j['revision'] is int ? j['revision'] as int : null,
        maj: j['maj'] is String ? j['maj'] as String : null,
        synchroLe: DateTime.tryParse('${j['synchro_le'] ?? ''}'),
        completLe: DateTime.tryParse('${j['complet_le'] ?? ''}'),
        curseur: j['curseur'] is Map ? (j['curseur'] as Map).cast<String, dynamic>() : null,
      );
}

abstract class Magasin {
  Future<List<Map<String, dynamic>>> elements(String projet);

  /// Ajoute ou remplace des éléments (par id).
  Future<void> enregistrer(String projet, List<Map<String, dynamic>> elements);

  Future<void> supprimer(List<String> ids);

  /// Remplace tout le catalogue d'un projet.
  Future<void> remplacer(String projet, List<Map<String, dynamic>> elements);

  Future<void> vider(String projet);

  Future<EtatLocal> etat(String projet);
  Future<void> ecrireEtat(String projet, EtatLocal etat);

  /// Documents mis en cache (index, nouveautés, séances, logo TMDB).
  Future<String?> cache(String cle);
  Future<void> ecrireCache(String cle, String valeur);

  /// Favoris : (id → copie de l'élément), du plus récent au plus ancien.
  Future<List<(String, Map<String, dynamic>)>> favoris();
  Future<void> ajouterFavori(String id, Map<String, dynamic> element);
  Future<void> retirerFavori(String id);
}

/// Magasin en mémoire, pour les tests.
class MagasinMemoire implements Magasin {
  final Map<String, Map<String, Map<String, dynamic>>> _elements = {};
  final Map<String, EtatLocal> _etats = {};
  final Map<String, String> _cache = {};
  final List<(String, Map<String, dynamic>)> _favoris = [];

  @override
  Future<List<Map<String, dynamic>>> elements(String projet) async =>
      (_elements[projet] ?? {}).values.map((e) => jsonDecode(jsonEncode(e)) as Map<String, dynamic>).toList();

  @override
  Future<void> enregistrer(String projet, List<Map<String, dynamic>> elements) async {
    final p = _elements.putIfAbsent(projet, () => {});
    for (final e in elements) {
      p['${e['id']}'] = e;
    }
  }

  @override
  Future<void> supprimer(List<String> ids) async {
    for (final p in _elements.values) {
      ids.forEach(p.remove);
    }
  }

  @override
  Future<void> remplacer(String projet, List<Map<String, dynamic>> elements) async {
    _elements[projet] = {for (final e in elements) '${e['id']}': e};
  }

  @override
  Future<void> vider(String projet) async => _elements.remove(projet);

  @override
  Future<EtatLocal> etat(String projet) async => _etats[projet] ?? const EtatLocal();

  @override
  Future<void> ecrireEtat(String projet, EtatLocal etat) async => _etats[projet] = etat;

  @override
  Future<String?> cache(String cle) async => _cache[cle];

  @override
  Future<void> ecrireCache(String cle, String valeur) async => _cache[cle] = valeur;

  @override
  Future<List<(String, Map<String, dynamic>)>> favoris() async => List.of(_favoris);

  @override
  Future<void> ajouterFavori(String id, Map<String, dynamic> element) async {
    _favoris.removeWhere((f) => f.$1 == id);
    _favoris.insert(0, (id, element));
  }

  @override
  Future<void> retirerFavori(String id) async => _favoris.removeWhere((f) => f.$1 == id);
}
