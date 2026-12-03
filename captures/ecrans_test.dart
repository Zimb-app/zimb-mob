// Captures des écrans (voir banc.dart). Les PNG vont dans captures/png/.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'banc.dart';

/// Hauteur d'une capture « longue » : toute la page défilée, d'un coup.
const longue = Size(1080, 2400 * 5.5);

void main() {
  testWidgets('accueil', (tester) async {
    final (depot, visites) = await preparer(tester);
    await monter(tester, depot, visites);
    await capturer(tester, 'accueil');
  });

  testWidgets('accueil long', (tester) async {
    final (depot, visites) = await preparer(tester, taille: longue);
    await monter(tester, depot, visites);
    await capturer(tester, 'accueil-long', tranches: true);
  });

  testWidgets('accueil sombre', (tester) async {
    final (depot, visites) = await preparer(tester, sombre: true);
    await monter(tester, depot, visites);
    await capturer(tester, 'accueil-sombre');
  });

  testWidgets('accueil long sombre', (tester) async {
    final (depot, visites) = await preparer(tester, taille: longue, sombre: true);
    await monter(tester, depot, visites);
    await capturer(tester, 'accueil-long-sombre', tranches: true);
  });

  testWidgets('accueil grand texte', (tester) async {
    final (depot, visites) = await preparer(tester, texte: 1.3);
    await monter(tester, depot, visites);
    await capturer(tester, 'accueil-texte-130');
  });

  for (final cat in ['tv', 'play', 'cine', 'news']) {
    testWidgets('catalogue $cat', (tester) async {
      final (depot, visites) = await preparer(tester);
      await monter(tester, depot, visites, route: '/c/$cat');
      await capturer(tester, 'catalogue-$cat');
    });
  }

  testWidgets('fiche', (tester) async {
    final (depot, visites) = await preparer(tester);
    final e = depot.elements('cine').first;
    await monter(tester, depot, visites, route: '/f/${Uri.encodeComponent(e.id)}');
    await capturer(tester, 'fiche-cine');
  });
}
