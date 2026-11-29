// Magasin sqlite (sqflite) : une ligne par élément, son JSON tel que publié.

import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'magasin.dart';

class MagasinSqlite implements Magasin {
  MagasinSqlite._(this._db);

  final Database _db;

  static Future<MagasinSqlite> ouvrir() async {
    final chemin = p.join(await getDatabasesPath(), 'zimb.db');
    final db = await openDatabase(
      chemin,
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE elements (id TEXT PRIMARY KEY, projet TEXT NOT NULL, json TEXT NOT NULL)',
        );
        await db.execute('CREATE INDEX elements_projet ON elements (projet)');
        await db.execute('CREATE TABLE etats (projet TEXT PRIMARY KEY, json TEXT NOT NULL)');
        await db.execute('CREATE TABLE cache (cle TEXT PRIMARY KEY, valeur TEXT NOT NULL)');
        await db.execute(
          'CREATE TABLE favoris (id TEXT PRIMARY KEY, json TEXT NOT NULL, ajoute_le TEXT NOT NULL)',
        );
      },
    );
    return MagasinSqlite._(db);
  }

  @override
  Future<List<Map<String, dynamic>>> elements(String projet) async {
    final lignes = await _db.query('elements', columns: ['json'], where: 'projet = ?', whereArgs: [projet]);
    return [
      for (final l in lignes) (jsonDecode(l['json'] as String) as Map).cast<String, dynamic>(),
    ];
  }

  Future<void> _ecrire(Batch b, String projet, List<Map<String, dynamic>> elements) async {
    for (final e in elements) {
      b.insert(
        'elements',
        {'id': '${e['id']}', 'projet': projet, 'json': jsonEncode(e)},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  @override
  Future<void> enregistrer(String projet, List<Map<String, dynamic>> elements) async {
    final b = _db.batch();
    await _ecrire(b, projet, elements);
    await b.commit(noResult: true);
  }

  @override
  Future<void> supprimer(List<String> ids) async {
    if (ids.isEmpty) return;
    final b = _db.batch();
    for (final id in ids) {
      b.delete('elements', where: 'id = ?', whereArgs: [id]);
    }
    await b.commit(noResult: true);
  }

  @override
  Future<void> remplacer(String projet, List<Map<String, dynamic>> elements) async {
    await _db.transaction((t) async {
      final b = t.batch();
      b.delete('elements', where: 'projet = ?', whereArgs: [projet]);
      await _ecrire(b, projet, elements);
      await b.commit(noResult: true);
    });
  }

  @override
  Future<void> vider(String projet) async =>
      _db.delete('elements', where: 'projet = ?', whereArgs: [projet]);

  @override
  Future<EtatLocal> etat(String projet) async {
    final l = await _db.query('etats', where: 'projet = ?', whereArgs: [projet]);
    if (l.isEmpty) return const EtatLocal();
    return EtatLocal.fromJson((jsonDecode(l.first['json'] as String) as Map).cast<String, dynamic>());
  }

  @override
  Future<void> ecrireEtat(String projet, EtatLocal etat) async => _db.insert(
        'etats',
        {'projet': projet, 'json': jsonEncode(etat.toJson())},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  @override
  Future<String?> cache(String cle) async {
    final l = await _db.query('cache', where: 'cle = ?', whereArgs: [cle]);
    return l.isEmpty ? null : l.first['valeur'] as String;
  }

  @override
  Future<void> ecrireCache(String cle, String valeur) async => _db.insert(
        'cache',
        {'cle': cle, 'valeur': valeur},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  @override
  Future<List<(String, Map<String, dynamic>)>> favoris() async {
    final l = await _db.query('favoris', orderBy: 'ajoute_le DESC');
    return [
      for (final f in l)
        (f['id'] as String, (jsonDecode(f['json'] as String) as Map).cast<String, dynamic>()),
    ];
  }

  @override
  Future<void> ajouterFavori(String id, Map<String, dynamic> element) async => _db.insert(
        'favoris',
        {'id': id, 'json': jsonEncode(element), 'ajoute_le': DateTime.now().toUtc().toIso8601String()},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  @override
  Future<void> retirerFavori(String id) async =>
      _db.delete('favoris', where: 'id = ?', whereArgs: [id]);
}
