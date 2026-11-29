import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:zimb/declinaisons/declinaison.dart';
import 'package:zimb/declinaisons/tv.dart';
import 'package:zimb/donnees/modeles.dart';
import 'package:zimb/donnees/series.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  final maintenant = DateTime.utc(2026, 11, 29);

  ZimbElement serie(Map<String, dynamic> recence, {String type = 'serie'}) => ZimbElement({
    'id': 'tv:tv-1',
    'type': type,
    'titre': 'Une série',
    'details': {'date_sortie': recence['date'], 'recence': recence},
  });

  // Telle que publiée par le relevé tv (details.recence)
  final avecSaisons = serie({
    'motif': 'saison',
    'date': '2022-03-08',
    'saison': 4,
    'episode': 8,
    'nb_saisons': 4,
    'dernier_episode': '2026-11-10',
    'saisons': [
      {'numero': 2, 'date': '2023-04-01', 'episodes': 8},
      {'numero': 1, 'date': '2022-03-08', 'episodes': 6},
      {'numero': 3, 'date': '2024-05-02', 'episodes': 8},
      {'numero': 4, 'date': '2026-10-20', 'episodes': 10},
    ],
    'prochain': {'date': '2026-12-01', 'saison': 4, 'episode': 9},
  });

  test('saisons : nombre, dates dans l’ordre, dernier et prochain épisode', () {
    final s = SaisonsSerie.de(avecSaisons)!;
    expect(s.libelleNombre, '4 saisons');
    expect(s.saisons.map((x) => x.numero), [1, 2, 3, 4]);
    expect(s.saisons.last.episodes, 10);
    expect(s.dernier!.libelle, 'saison 4, épisode 8');
    expect(s.prochain!.libelle, 'saison 4, épisode 9');
    expect(s.recente(maintenant), 'Nouvelle saison 4');
  });

  test('sortie récente : mêmes seuils que tv.zimb.app', () {
    // série lancée il y a moins d'un an
    expect(
      SaisonsSerie.de(serie({'date': '2026-11-25', 'saison': 1, 'nb_saisons': 1}))!.recente(maintenant),
      'Nouvelle série',
    );
    // saison 2 dont le dernier épisode a plus de 60 jours : plus récente
    final ancienne = serie({'date': '2020-01-01', 'saison': 2, 'nb_saisons': 2, 'dernier_episode': '2026-08-01'});
    expect(SaisonsSerie.de(ancienne)!.recente(maintenant), isNull);
    // saison 1 en cours d'une vieille série : pas une « nouvelle saison »
    final longue = serie({'date': '2024-02-16', 'saison': 1, 'nb_saisons': 1, 'dernier_episode': '2026-11-20'});
    expect(SaisonsSerie.de(longue)!.recente(maintenant), isNull);
    // nouvelle saison annoncée
    final annoncee = serie({
      'date': '2020-01-01',
      'saison': 2,
      'nb_saisons': 3,
      'dernier_episode': '2024-01-01',
      'prochain': {'date': '2026-12-12', 'saison': 3, 'episode': 1},
    });
    expect(SaisonsSerie.de(annoncee)!.recente(maintenant), 'Saison 3 le 12 déc.');
  });

  test('sans recence ou pour un film : rien', () {
    expect(SaisonsSerie.de(serie({'date': '2026-01-01'}, type: 'film')), isNull);
    expect(SaisonsSerie.de(ZimbElement({'id': 'tv:tv-2', 'type': 'serie', 'details': <String, dynamic>{}})), isNull);
    // ancienne forme (sans la liste des saisons) : le nombre suffit
    final ancienneForme = SaisonsSerie.de(serie({'date': '2022-03-08', 'nb_saisons': 1, 'saison': 1}))!;
    expect(ancienneForme.libelleNombre, '1 saison');
    expect(ancienneForme.saisons, isEmpty);
  });

  test('carte et fiche streaming : saisons et sortie récente', () {
    final index = ZimbIndex.fromJson({
      'categories': [
        {'id': 'tv', 'nom': 'Streaming'},
      ],
      'types': {
        'serie': {'nom': 'Série', 'pluriel': 'Séries'},
      },
    });
    final ctx = ContexteZimb(index: index, categorie: index.categorie('tv'), maintenant: maintenant);
    const d = DeclinaisonTv();
    expect(d.surtitreCarte(avecSaisons, ctx), 'Série · 2022 · 4 saisons');
    final infos = Map.fromEntries(d.infos(avecSaisons, ctx).map((l) => MapEntry(l.$1, l.$2)));
    expect(infos['Saisons'], '4 saisons');
    expect(infos.containsKey('Première diffusion'), isTrue);
  });
}
