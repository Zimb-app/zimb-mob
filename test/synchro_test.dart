import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zimb/donnees/api.dart';
import 'package:zimb/donnees/magasin.dart';
import 'package:zimb/donnees/modeles.dart';
import 'package:zimb/donnees/synchro.dart';

const base = 'https://tv.zimb.app/api/v1';

Categorie categorieTv() => Categorie.fromJson({
      'id': 'tv',
      'nom': 'Streaming',
      'catalogue': '$base/catalogue.json',
      'synchronisation': {'mode': 'manifeste', 'manifeste': '$base/manifeste.json'},
    });

Map<String, dynamic> el(String id, [String titre = 'x']) => {'id': id, 'type': 'film', 'titre': titre};

/// Serveur factice : des réponses par adresse, et la liste des adresses lues.
class Serveur {
  final Map<String, Object> reponses = {};
  final List<String> lues = [];

  http.Client get client => MockClient((r) async {
        final cle = r.url.replace(queryParameters: {}).toString().replaceAll('?', '');
        lues.add(r.url.toString());
        final rep = reponses[cle];
        if (rep == null) return http.Response('absent', 404);
        return http.Response.bytes(utf8.encode(jsonEncode(rep)), 200);
      });
}

void main() {
  late Serveur serveur;
  late MagasinMemoire magasin;
  late DateTime maintenant;
  late Synchro synchro;

  setUp(() {
    serveur = Serveur();
    magasin = MagasinMemoire();
    maintenant = DateTime.utc(2026, 11, 29, 8);
    synchro = Synchro(ZimbApi(client: serveur.client), magasin, horloge: () => maintenant);
  });

  test('premier lancement : catalogue complet', () async {
    serveur.reponses['$base/manifeste.json'] = {
      'revision': 3,
      'rattrapable_depuis': 1,
      'catalogue': {'url': '$base/catalogue.json'},
      'journal': [],
    };
    serveur.reponses['$base/catalogue.json'] = {
      'revision': 3,
      'elements': [el('tv:a'), el('tv:b')],
    };
    final r = await synchro.categorie(categorieTv());
    expect(r.mode, ModeResultat.complet);
    expect((await magasin.elements('tv')).length, 2);
    expect((await magasin.etat('tv')).revision, 3);
  });

  test('révision identique : rien à télécharger', () async {
    await magasin.ecrireEtat('tv', EtatLocal(revision: 3, completLe: maintenant));
    serveur.reponses['$base/manifeste.json'] = {'revision': 3, 'rattrapable_depuis': 1, 'journal': []};
    final r = await synchro.categorie(categorieTv());
    expect(r.mode, ModeResultat.aJour);
    expect(serveur.lues, hasLength(1));
  });

  test('journaux appliqués dans l’ordre (ajouts, modifs, suppressions)', () async {
    await magasin.remplacer('tv', [el('tv:a', 'A'), el('tv:b', 'B')]);
    await magasin.ecrireEtat('tv', EtatLocal(revision: 1, completLe: maintenant));
    serveur.reponses['$base/manifeste.json'] = {
      'revision': 3,
      'rattrapable_depuis': 1,
      'journal': [
        {'revision': 3, 'url': '$base/journal/3.json'},
        {'revision': 2, 'url': '$base/journal/2.json'},
      ],
    };
    serveur.reponses['$base/journal/2.json'] = {
      'ajouts': [el('tv:c', 'C')],
      'modifs': [el('tv:a', 'A2')],
      'suppressions': [],
    };
    serveur.reponses['$base/journal/3.json'] = {
      'ajouts': [],
      'modifs': [el('tv:a', 'A3')],
      'suppressions': ['tv:b'],
    };
    final r = await synchro.categorie(categorieTv());
    expect(r.mode, ModeResultat.journaux);
    expect(r.ajouts, ['tv:c']);
    final titres = {for (final e in await magasin.elements('tv')) e['id']: e['titre']};
    expect(titres, {'tv:a': 'A3', 'tv:c': 'C'});
    expect((await magasin.etat('tv')).revision, 3);
    expect(serveur.lues.where((u) => u.contains('catalogue')), isEmpty);
  });

  test('trop de retard (r < rattrapable_depuis) : catalogue complet', () async {
    await magasin.remplacer('tv', [el('tv:vieux')]);
    await magasin.ecrireEtat('tv', EtatLocal(revision: 2, completLe: maintenant));
    serveur.reponses['$base/manifeste.json'] = {'revision': 50, 'rattrapable_depuis': 10, 'journal': []};
    serveur.reponses['$base/catalogue.json'] = {
      'revision': 50,
      'elements': [el('tv:neuf')],
    };
    final r = await synchro.categorie(categorieTv());
    expect(r.mode, ModeResultat.complet);
    expect(r.ajouts, ['tv:neuf']);
    expect((await magasin.elements('tv')).map((e) => e['id']), ['tv:neuf']);
  });

  test('journal manquant : repli sur le catalogue complet', () async {
    await magasin.ecrireEtat('tv', EtatLocal(revision: 1, completLe: maintenant));
    serveur.reponses['$base/manifeste.json'] = {'revision': 2, 'rattrapable_depuis': 1, 'journal': []};
    serveur.reponses['$base/catalogue.json'] = {
      'revision': 2,
      'elements': [el('tv:a')],
    };
    final r = await synchro.categorie(categorieTv());
    expect(r.mode, ModeResultat.complet);
    expect(serveur.lues.any((u) => u.endsWith('journal/2.json')), isTrue);
  });

  test('TMDB : catalogue complet renouvelé après 150 jours, purge après 180', () async {
    await magasin.remplacer('tv', [el('tv:a')]);
    final ancien = maintenant.subtract(const Duration(days: 151));
    await magasin.ecrireEtat('tv', EtatLocal(revision: 3, completLe: ancien, synchroLe: maintenant));
    serveur.reponses['$base/manifeste.json'] = {'revision': 3, 'rattrapable_depuis': 1, 'journal': []};
    serveur.reponses['$base/catalogue.json'] = {
      'revision': 3,
      'elements': [el('tv:a')],
    };
    expect((await synchro.categorie(categorieTv())).mode, ModeResultat.complet);

    await magasin.ecrireEtat('tv', EtatLocal(synchroLe: maintenant.subtract(const Duration(days: 181))));
    expect(await synchro.purgerPerimes(['tv']), ['tv']);
    expect(await magasin.elements('tv'), isEmpty);
  });

  group('news (curseur)', () {
    const rpc = 'https://exemple.supabase.co/rest/v1/rpc';
    Categorie news() => Categorie.fromJson({
          'id': 'news',
          'nom': 'Actus',
          'catalogue': '$rpc/api_v1_catalogue?lim=50&apikey=cle',
          'synchronisation': {'mode': 'curseur', 'changements': '$rpc/api_v1_changements?lim=100&apikey=cle'},
        });
    Map<String, dynamic> histoire(String id, DateTime vue) => {
          'id': id,
          'type': 'histoire',
          'titre': id,
          'details': {'derniere_vue': vue.toIso8601String(), 'premiere_vue': vue.toIso8601String()},
        };

    test('premier lancement, pages suivies, curseur gardé, vieilles histoires oubliées', () async {
      var page = 0;
      final client = MockClient((r) async {
        Object rep;
        if (r.url.path.endsWith('api_v1_catalogue')) {
          rep = {
            'elements': [
              histoire('news:1', maintenant.subtract(const Duration(hours: 2))),
              histoire('news:0', maintenant.subtract(const Duration(days: 8))),
            ],
          };
        } else {
          page++;
          expect(r.url.queryParameters['apikey'], 'cle');
          if (page == 1) {
            expect(r.url.queryParameters.containsKey('depuis'), isFalse);
            rep = {
              'elements': [histoire('news:2', maintenant)],
              'curseur': {'depuis': '2026-11-29T07:00:00+00:00', 'apres_id': 2},
              'suite': true,
            };
          } else {
            expect(r.url.queryParameters['depuis'], '2026-11-29T07:00:00+00:00');
            expect(r.url.queryParameters['apres_id'], '2');
            rep = {
              'elements': [histoire('news:3', maintenant)],
              'curseur': {'depuis': '2026-11-29T07:30:00+00:00', 'apres_id': 3},
              'suite': false,
            };
          }
        }
        return http.Response.bytes(utf8.encode(jsonEncode(rep)), 200);
      });
      final s = Synchro(ZimbApi(client: client), magasin, horloge: () => maintenant);
      final r = await s.categorie(news());
      expect(r.mode, ModeResultat.curseur);
      expect(page, 2);
      final ids = (await magasin.elements('news')).map((e) => e['id']).toSet();
      expect(ids, {'news:1', 'news:2', 'news:3'});
      expect((await magasin.etat('news')).curseur, {'depuis': '2026-11-29T07:30:00+00:00', 'apres_id': 3});
    });
  });
}
