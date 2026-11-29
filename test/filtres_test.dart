import 'package:flutter_test/flutter_test.dart';
import 'package:zimb/declinaisons/declinaison.dart';
import 'package:zimb/donnees/modeles.dart';
import 'package:zimb/ecrans/filtres.dart';

void main() {
  final index = ZimbIndex.fromJson({
    'categories': [
      {
        'id': 'tv',
        'nom': 'Streaming',
        'facettes': [
          {
            'id': 'liste',
            'nom': 'Liste',
            'champ': 'details.listes',
            'valeurs': {'aujourdhui': "Aujourd'hui", 'a_laffiche': "À l'affiche"},
          },
          {'id': 'plateforme', 'nom': 'Plateforme', 'champ': 'details.plateformes[].nom'},
          {'id': 'dispo_nc', 'nom': 'En NC', 'champ': 'dispo_nc'},
        ],
        'tris': [
          {'id': 'date', 'nom': 'Date', 'champ': 'date', 'ordre': 'desc'},
          {'id': 'note', 'nom': 'Note', 'champ': 'note', 'ordre': 'desc'},
        ],
      },
    ],
    'types': {
      'film': {'nom': 'Film', 'pluriel': 'Films'},
    },
  });
  final c = index.categorie('tv')!;
  final d = declinaisonDe('tv');
  final ctx = ContexteZimb(index: index, categorie: c, maintenant: DateTime.utc(2026, 11, 29));

  ZimbElement el(
    String id, {
    List<String> listes = const [],
    List<String> plateformes = const [],
    bool? nc,
    String? date,
    double? note,
  }) => ZimbElement({
    'id': 'tv:$id',
    'type': 'film',
    'titre': 'Titre $id',
    'dispo_nc': nc,
    'date': date,
    'note': note,
    'details': {
      'listes': listes,
      'plateformes': [
        for (final p in plateformes) {'nom': p},
      ],
    },
  });

  final elements = [
    el('a', listes: ['aujourdhui'], plateformes: ['Netflix'], nc: true, date: '2026-11-29', note: 7),
    el('b', listes: ['a_laffiche'], plateformes: ['Max', 'Netflix'], nc: null, date: '2026-11-20', note: 9),
    el('c', listes: ['a_laffiche', 'aujourdhui'], plateformes: ['Disney+'], nc: false, date: '2026-11-25'),
  ];

  test('le sélecteur du streaming suit les listes de l’index, « À l’affiche » par défaut', () {
    final options = d.optionsSelecteur(ctx, elements);
    expect(options.map((o) => o.id), ['aujourdhui', 'a_laffiche']);
    expect(d.optionParDefaut(options), 'a_laffiche');
    final f = filtrer(elements, c, d, ctx, const EtatFiltres(option: 'a_laffiche'));
    expect(f.map((e) => e.id), ['tv:b', 'tv:c']);
  });

  test('facettes : liste parcourue et puce booléenne « En NC »', () {
    expect(facetteBooleenne(c.facette('dispo_nc')!), isTrue);
    final netflix = filtrer(elements, c, d, ctx, const EtatFiltres(facettes: {'plateforme': 'Netflix'}));
    expect(netflix.map((e) => e.id), ['tv:a', 'tv:b']);
    final nc = filtrer(elements, c, d, ctx, const EtatFiltres(facettes: {'dispo_nc': 'true'}));
    expect(nc.map((e) => e.id), ['tv:a']);
    expect(valeursFacette(elements, c.facette('plateforme')!).first, ('Netflix', 2));
  });

  test('texte sans accents et tris de l’index (absents à la fin)', () {
    expect(filtrer(elements, c, d, ctx, const EtatFiltres(texte: 'TITRE b')).map((e) => e.id), ['tv:b']);
    expect(trier(elements, triDe(c, 'date')).map((e) => e.id), ['tv:a', 'tv:c', 'tv:b']);
    expect(trier(elements, triDe(c, 'note')).map((e) => e.id), ['tv:b', 'tv:a', 'tv:c']);
    expect(triDe(c, null)?.id, 'date');
  });
}
