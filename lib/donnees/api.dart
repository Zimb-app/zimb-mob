// Client des API publiques zimb. Aucune clé secrète : seule la clé publique
// Supabase (publishable) est utilisée, et les URL des fonctions de news la
// contiennent déjà dans l'index.

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'modeles.dart';

const String adresseIndex = 'https://api.zimb.app/v1/index.json';

/// Projet Supabase commun « zimb » et sa clé publique (lecture seule).
const String supabaseUrl = 'https://tsjehdeifdpdzyzzdhup.supabase.co';
const String clePublique = 'sb_publishable_lR_bdtuSZOh6CF4LcfeHZA_XoVrwa0L';

class ErreurApi implements Exception {
  ErreurApi(this.adresse, this.message);
  final String adresse;
  final String message;
  @override
  String toString() => 'ErreurApi($adresse) : $message';
}

class Manifeste {
  Manifeste({
    required this.revision,
    required this.rattrapableDepuis,
    required this.catalogue,
    required this.journal,
    this.maj,
    this.total,
  });

  final int revision;
  final int rattrapableDepuis;
  final String catalogue;
  final String? maj;
  final int? total;

  /// Adresse de chaque journal listé, par révision.
  final Map<int, String> journal;

  factory Manifeste.fromJson(Map<String, dynamic> j, String adresse) {
    final cat = j['catalogue'];
    final journal = <int, String>{};
    if (j['journal'] is List) {
      for (final x in j['journal'] as List) {
        if (x is Map && x['revision'] is int && x['url'] is String) {
          journal[x['revision'] as int] = x['url'] as String;
        }
      }
    }
    return Manifeste(
      revision: j['revision'] is int ? j['revision'] as int : 0,
      rattrapableDepuis:
          j['rattrapable_depuis'] is int ? j['rattrapable_depuis'] as int : 1 << 30,
      catalogue: cat is Map && cat['url'] is String
          ? cat['url'] as String
          : adresse.replaceFirst('manifeste.json', 'catalogue.json'),
      journal: journal,
      maj: j['maj'] is String ? j['maj'] as String : null,
      total: j['total'] is int ? j['total'] as int : null,
    );
  }

  /// Adresse du journal `n` : celle du manifeste, sinon `journal/<n>.json` à
  /// côté du manifeste.
  String adresseJournal(int n, String adresseManifeste) =>
      journal[n] ??
      adresseManifeste.replaceFirst(RegExp(r'manifeste\.json$'), 'journal/$n.json');
}

class Journal {
  Journal({required this.ajouts, required this.modifs, required this.suppressions});
  final List<Map<String, dynamic>> ajouts;
  final List<Map<String, dynamic>> modifs;
  final List<String> suppressions;

  factory Journal.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> elements(Object? v) => v is List
        ? v.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList()
        : [];
    return Journal(
      ajouts: elements(j['ajouts']),
      modifs: elements(j['modifs']),
      suppressions: j['suppressions'] is List
          ? (j['suppressions'] as List).map((x) => '$x').toList()
          : [],
    );
  }
}

class Changements {
  Changements({required this.elements, required this.suite, this.depuis, this.apresId});
  final List<Map<String, dynamic>> elements;
  final bool suite;
  final String? depuis;
  final int? apresId;
}

class ZimbApi {
  ZimbApi({http.Client? client, this.delai = const Duration(seconds: 25)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration delai;

  Future<Object?> _get(String adresse, {bool fraiche = true}) async {
    final uri = Uri.parse(adresse);
    final http.Response r;
    try {
      r = await _client.get(uri, headers: {
        'Accept': 'application/json',
        if (fraiche) 'Cache-Control': 'no-cache',
      }).timeout(delai);
    } catch (e) {
      throw ErreurApi(adresse, 'réseau : $e');
    }
    if (r.statusCode != 200) throw ErreurApi(adresse, 'HTTP ${r.statusCode}');
    try {
      return jsonDecode(utf8.decode(r.bodyBytes));
    } catch (e) {
      throw ErreurApi(adresse, 'JSON illisible');
    }
  }

  Future<Map<String, dynamic>> _objet(String adresse) async {
    final v = await _get(adresse);
    if (v is! Map) throw ErreurApi(adresse, 'objet JSON attendu');
    return v.cast<String, dynamic>();
  }

  /// Le JSON brut d'une adresse (index, nouveautés, séances…).
  Future<Map<String, dynamic>> lire(String adresse) => _objet(adresse);

  Future<ZimbIndex> index() async => ZimbIndex.fromJson(await _objet(adresseIndex));

  Future<Manifeste> manifeste(String adresse) async =>
      Manifeste.fromJson(await _objet(adresse), adresse);

  Future<Journal> journal(String adresse) async => Journal.fromJson(await _objet(adresse));

  /// Catalogue complet : (révision, éléments).
  Future<(int?, List<Map<String, dynamic>>)> catalogue(String adresse) async {
    final j = await _objet(adresse);
    final elements = j['elements'] is List
        ? (j['elements'] as List).whereType<Map>().map((m) => m.cast<String, dynamic>()).toList()
        : <Map<String, dynamic>>[];
    return (j['revision'] is int ? j['revision'] as int : null, elements);
  }

  /// `api_v1_changements` de news : les histoires nouvelles ou modifiées
  /// après le curseur (sans curseur : les dernières 48 heures).
  Future<Changements> changements(String adresse, {String? depuis, int? apresId}) async {
    final uri = Uri.parse(adresse);
    final params = Map<String, String>.from(uri.queryParameters);
    if (depuis != null) params['depuis'] = depuis;
    if (apresId != null) params['apres_id'] = '$apresId';
    final j = await _objet(uri.replace(queryParameters: params).toString());
    final curseur = j['curseur'] is Map ? (j['curseur'] as Map) : const {};
    return Changements(
      elements: j['elements'] is List
          ? (j['elements'] as List).whereType<Map>().map((m) => m.cast<String, dynamic>()).toList()
          : [],
      suite: j['suite'] == true,
      depuis: curseur['depuis'] is String ? curseur['depuis'] as String : null,
      apresId: curseur['apres_id'] is int ? curseur['apres_id'] as int : null,
    );
  }

  /// Recherche commune (`zimb_recherche`) : tv, play et cine. news n'y est
  /// pas encore.
  Future<List<ZimbElement>> rechercher(String q, {List<String>? projets, int lim = 40}) async {
    const adresse = '$supabaseUrl/rest/v1/rpc/zimb_recherche';
    final http.Response r;
    try {
      r = await _client
          .post(
            Uri.parse(adresse),
            headers: {
              'apikey': clePublique,
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'q': q, 'projets': ?projets, 'lim': lim}),
          )
          .timeout(delai);
    } catch (e) {
      throw ErreurApi(adresse, 'réseau : $e');
    }
    if (r.statusCode != 200) throw ErreurApi(adresse, 'HTTP ${r.statusCode}');
    final v = jsonDecode(utf8.decode(r.bodyBytes));
    if (v is! List) throw ErreurApi(adresse, 'liste attendue');
    return v.whereType<Map>().map((m) => ZimbElement(m.cast<String, dynamic>())).toList();
  }

  /// Texte brut (logo SVG de TMDB).
  Future<String> texte(String adresse) async {
    try {
      final r = await _client.get(Uri.parse(adresse)).timeout(delai);
      if (r.statusCode != 200) throw ErreurApi(adresse, 'HTTP ${r.statusCode}');
      return utf8.decode(r.bodyBytes);
    } on ErreurApi {
      rethrow;
    } catch (e) {
      throw ErreurApi(adresse, 'réseau : $e');
    }
  }
}
