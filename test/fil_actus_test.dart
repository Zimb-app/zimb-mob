import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zimb/declinaisons/declinaison.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:zimb/declinaisons/fil_actus.dart';
import 'package:zimb/donnees/depot.dart';
import 'package:zimb/donnees/modeles.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  // 29/11/2026 10:00 UTC = 21:00 à Nouméa
  final maintenant = DateTime.utc(2026, 11, 29, 10);

  ZimbElement histoire(
    int id, {
    required DateTime premiere,
    required DateTime derniere,
    DateTime? maj,
    List<Map<String, Object>>? evo,
  }) => ZimbElement({
    'id': 'news:$id',
    'type': 'histoire',
    'titre': 'Histoire $id',
    'date': derniere.toIso8601String(),
    'details': {
      'premiere_vue': premiere.toIso8601String(),
      'derniere_vue': derniere.toIso8601String(),
      'maj': (maj ?? premiere).toIso8601String(),
      'evolutions': evo ?? [],
    },
  });

  test('badges « Nouveau » et « Mis à jour » comme sur le site (45 min)', () {
    final nouvelle = histoire(1, premiere: maintenant.subtract(const Duration(minutes: 20)), derniere: maintenant);
    final majRecente = histoire(
      2,
      premiere: maintenant.subtract(const Duration(hours: 5)),
      derniere: maintenant,
      maj: maintenant.subtract(const Duration(minutes: 10)),
    );
    final ancienne = histoire(3, premiere: maintenant.subtract(const Duration(hours: 5)), derniere: maintenant);
    expect(badgeHistoire(nouvelle, maintenant), 'Nouveau');
    expect(badgeHistoire(majRecente, maintenant), 'Mis à jour il y a 10 min');
    expect(badgeHistoire(ancienne, maintenant), isNull);
  });

  test('« Autres histoires » : par jour de Nouméa, plus récentes d\'abord, sans le classement', () {
    final a = histoire(1, premiere: maintenant, derniere: maintenant.subtract(const Duration(hours: 1)));
    final b = histoire(2, premiere: maintenant, derniere: maintenant.subtract(const Duration(hours: 2)));
    // 28/11 à 12:00 UTC = 28/11 23:00 à Nouméa : hier
    final c = histoire(3, premiere: maintenant, derniere: DateTime.utc(2026, 11, 28, 12));
    // 27/11 à 14:00 UTC = 28/11 01:00 à Nouméa : hier aussi
    final d = histoire(4, premiere: maintenant, derniere: DateTime.utc(2026, 11, 27, 14));
    final e = histoire(5, premiere: maintenant, derniere: DateTime.utc(2026, 11, 26, 1));
    final groupes = parJour([e, c, a, d, b], {'news:2'}, maintenant);
    expect([for (final g in groupes) g.$1], ["Aujourd'hui", 'Hier', 'Jeudi 26 novembre']);
    expect([for (final x in groupes[0].$2) x.id], ['news:1']);
    expect([for (final x in groupes[1].$2) x.id], ['news:3', 'news:4']);
  });

  test('évolutions : la plus récente d\'abord, entrées incomplètes ignorées', () {
    final h = histoire(
      1,
      premiere: maintenant,
      derniere: maintenant,
      evo: [
        {'texte': 'Fait nouveau', 'le': '2026-11-29T09:30:00Z'},
        {'texte': '', 'le': '2026-11-29T09:00:00Z'},
        {'texte': 'Plus ancien', 'le': '2026-11-29T08:00:00Z'},
      ],
    );
    expect([for (final x in evolutions(h)) x.$2], ['Fait nouveau', 'Plus ancien']);
  });

  test('lecture de api_v1_a_la_une et des sujets de la semaine', () {
    final une = lireALaUne('{"elements":[{"id":"news:9","titre":"T","details":{"rang":1,"nb_sources_fenetre":5}}]}');
    expect(une.single.id, 'news:9');
    expect(une.single.details['rang'], 1);
    expect(lireALaUne('pas du json'), isEmpty);
    final s = lireSujets('[{"tag":"sénégal","n_threads":83,"n_days":5},{"n_threads":1}]');
    expect(s.single.tag, 'sénégal');
    expect(s.single.histoires, 83);
    expect(s.single.jours, 5);
  });

  test('durée de suivi comme sur le site', () {
    expect(dureeSuivie(maintenant.subtract(const Duration(minutes: 35)), maintenant), '35 min');
    expect(dureeSuivie(maintenant.subtract(const Duration(hours: 5)), maintenant), '5 h');
    expect(dureeSuivie(maintenant.subtract(const Duration(days: 3)), maintenant), '3 jours');
  });

  testWidgets('le fil se construit sur un écran de téléphone, textes longs compris', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final ctx = ContexteZimb(
      index: ZimbIndex.fromJson(const {'categories': []}),
      categorie: null,
      maintenant: maintenant,
    );
    ZimbElement longue(int id, {int? rang}) => ZimbElement({
      'id': 'news:$id',
      'type': 'histoire',
      'titre': "Un très long titre d'histoire qui occupe plusieurs lignes sur un petit écran de téléphone $id",
      'description': 'Résumé neutre de deux à trois phrases. ' * 4,
      'date': maintenant.toIso8601String(),
      'details': {
        'categorie': 'international',
        'premiere_vue': maintenant.subtract(const Duration(minutes: 20)).toIso8601String(),
        'derniere_vue': maintenant.toIso8601String(),
        'maj': maintenant.toIso8601String(),
        'nb_sources': 12,
        'nb_articles': 20,
        'nb_sources_fenetre': 5,
        'rang': ?rang,
        'tags': ['guerre au moyen-orient', 'diplomatie', 'israël'],
        'evolutions': [
          {
            'texte': 'Les pourparlers ont débuté dimanche matin à Tel-Aviv, au ministère de la Défense.',
            'le': maintenant.toIso8601String(),
          },
        ],
      },
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => CustomScrollView(
              slivers: filActus(
                context,
                ctx: ctx,
                aLaUne: [longue(1, rang: 1), longue(2, rang: 2)],
                visibles: [longue(1), longue(2), longue(3), longue(4)],
                sujets: const [SujetSemaine(tag: 'sénégal', histoires: 83, jours: 5)],
                sujetActif: null,
                onSujet: (_) {},
                heures: 3,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining(RegExp('En ce moment', caseSensitive: false)), findsOneWidget);
    expect(find.textContaining(RegExp('Sujets de la semaine', caseSensitive: false)), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining(RegExp('Autres histoires', caseSensitive: false)),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    // Le titre du jour suit « Autres histoires », parfois juste sous le bord
    // de l'écran (l'échelle typographique de DESIGN.md est plus grande).
    await tester.ensureVisible(find.text("Aujourd'hui", skipOffstage: false));
    await tester.pump();
    expect(find.text("Aujourd'hui"), findsOneWidget);
    expect(find.textContaining('Dernière évolution'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
