// ignore_for_file: invalid_use_of_visible_for_testing_member

// Banc de captures : rend les écrans de l'appli en PNG, sans émulateur.
//
//   flutter test captures            (toutes les captures)
//   flutter test captures --name "^accueil"
//
// L'index (https://api.zimb.app/v1/index.json) est pris dans le fichier local
// [indexLocal] quand il existe (nouvel index pas encore publié) ; avec
// ZIMB_INDEX=en-ligne, l'index publié est lu et les captures prennent le
// suffixe « -index-en-ligne » (contrôle des replis). ZIMB_INDEX=<chemin>
// désigne un autre fichier.
//
// Les données sont lues en direct sur l'API publique et gardées en mémoire ;
// rien n'est écrit dans le dépôt, sauf les PNG de captures/png/ (ignorés par
// git : ils contiennent des affiches TMDB).

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:zimb/app.dart';
import 'package:zimb/donnees/api.dart';
import 'package:zimb/donnees/depot.dart';
import 'package:zimb/donnees/magasin.dart';
import 'package:zimb/donnees/visites.dart';
import 'package:zimb/widgets/images.dart';

/// Téléphone de référence : 1080 × 2400 à 420 ppp (Pixel « Medium Phone »).
const double ppp = 2.625;
const Size ecran = Size(1080, 2400);

/// Échelle des PNG (2 = 822 px de large).
const double echelle = 2;

/// Index local, servi à la place de l'index publié (sans le publier).
const String indexLocalParDefaut = 'D:/ZImb/apercu/zimb-api/v1/index.json';

String? get indexLocal {
  final v = Platform.environment['ZIMB_INDEX'];
  if (v == 'en-ligne') return null;
  final chemin = v ?? indexLocalParDefaut;
  return File(chemin).existsSync() ? chemin : null;
}

/// Suffixe des captures faites avec l'index publié.
String get suffixeIndex => indexLocal == null ? '-index-en-ligne' : '';

/// Client HTTP réel, sauf pour l'adresse de l'index, servie depuis [indexLocal].
class _ClientBanc extends http.BaseClient {
  _ClientBanc(this._reel);
  final http.Client _reel;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final local = indexLocal;
    if (local != null && request.url.toString() == adresseIndex) {
      final octets = await File(local).readAsBytes();
      return http.StreamedResponse(
        Stream.value(octets),
        200,
        contentLength: octets.length,
        request: request,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    return _reel.send(request);
  }
}

final _http = _ClientBanc(http.Client());
final Map<String, Uint8List?> _octets = {};
final Map<String, MemoryImage> _images = {};
final Set<String> _demandees = {};

Depot? _depot;
Visites? _visites;
bool _polices = false;

/// Racine de Flutter, déduite de l'exécutable `flutter_tester`.
String _racineFlutter() {
  final chemin = Platform.resolvedExecutable.replaceAll('\\', '/');
  final i = chemin.indexOf('/bin/cache/');
  return i < 0 ? (Platform.environment['FLUTTER_ROOT'] ?? '') : chemin.substring(0, i);
}

Future<void> _chargerPolice(String famille, List<String> fichiers) async {
  final loader = FontLoader(famille);
  for (final f in fichiers) {
    final octets = await File(f).readAsBytes();
    loader.addFont(Future.value(ByteData.sublistView(octets)));
  }
  await loader.load();
}

/// Polices : Material Icons et Roboto (livrées avec Flutter), et celles de
/// `assets/polices/` (une famille par dossier).
Future<void> _chargerPolices() async {
  if (_polices) return;
  _polices = true;
  final mf = '${_racineFlutter()}/bin/cache/artifacts/material_fonts';
  await _chargerPolice('MaterialIcons', ['$mf/materialicons-regular.otf']);
  // « monospace » : Droid Sans Mono sur Android ; le banc prend une mono du
  // système de développement (Consolas sous Windows), pour les chiffres.
  for (final mono in ['C:/Windows/Fonts/consola.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf']) {
    if (File(mono).existsSync()) {
      await _chargerPolice('monospace', [mono]);
      break;
    }
  }
  await _chargerPolice(
    'Roboto',
    Directory(mf).listSync().whereType<File>().map((f) => f.path).where((p) {
      final n = p.replaceAll('\\', '/').split('/').last;
      return n.startsWith('roboto-');
    }).toList(),
  );
  // Polices de google_fonts, sous leur nom de famille interne (`Inter_700`).
  final google = Directory('captures/polices/google');
  if (google.existsSync()) {
    for (final f in google.listSync().whereType<File>().where((f) => f.path.endsWith('.ttf'))) {
      final nom = f.uri.pathSegments.last.replaceAll('.ttf', '');
      await _chargerPolice(nom, [f.path]);
    }
  }
  final dossier = Directory('assets/polices');
  if (dossier.existsSync()) {
    for (final d in dossier.listSync().whereType<Directory>()) {
      final fichiers = d
          .listSync()
          .whereType<File>()
          .map((f) => f.path)
          .where((p) => p.endsWith('.ttf') || p.endsWith('.otf'))
          .toList();
      if (fichiers.isNotEmpty) await _chargerPolice(d.path.replaceAll('\\', '/').split('/').last, fichiers);
    }
  }
}

/// Charge l'index, les catalogues et les nouveautés (une fois pour tout le banc).
/// La visite précédente est placée à hier matin, comme un coup d'œil quotidien.
void etape(String m) {
  // ignore: avoid_print
  print('[banc ${DateTime.now().toIso8601String().substring(11, 19)}] $m');
}

Future<(Depot, Visites)> _donnees() async {
  if (_depot != null) return (_depot!, _visites!);
  etape('données : index et catalogues (${indexLocal ?? 'en ligne'})');
  await initializeDateFormatting('fr_FR');
  Intl.defaultLocale = 'fr_FR';
  final magasin = MagasinMemoire();
  final visites = Visites(magasin);
  await visites.ouvrir();
  visites.reference = DateTime.now().toUtc().subtract(const Duration(hours: 22));
  final depot = Depot(
    api: ZimbApi(client: _http),
    magasin: magasin,
    visites: visites,
  );
  await depot.demarrer();
  etape('données : synchronisation');
  await depot.rafraichir().timeout(const Duration(minutes: 3));
  etape(
    'données : ${depot.index?.categories.length} catégories, '
    '${['tv', 'play', 'cine', 'news'].map((c) => '$c=${depot.elements(c).length}').join(' ')}',
  );
  return (_depot = depot, _visites = visites);
}

Future<void> _telecharger(Iterable<String> urls) async {
  final liste = urls.where((u) => !_octets.containsKey(u)).toList();
  for (var i = 0; i < liste.length; i += 8) {
    await Future.wait(
      liste.skip(i).take(8).map((u) async {
        try {
          final r = await _http.get(Uri.parse(u)).timeout(const Duration(seconds: 20));
          _octets[u] = r.statusCode == 200 ? r.bodyBytes : null;
        } catch (_) {
          _octets[u] = null;
        }
        final o = _octets[u];
        if (o != null) _images[u] = MemoryImage(o);
      }),
    );
  }
}

/// Prépare le banc : réseau réel, polices, données, images en mémoire.
/// [sombre] : le système est en mode sombre ; [texte] : taille du texte du
/// système (1,3 = 130 %).
Future<(Depot, Visites)> preparer(
  WidgetTester tester, {
  Size taille = ecran,
  bool sombre = false,
  double texte = 1,
}) async {
  HttpOverrides.global = null;
  tester.view.devicePixelRatio = ppp;
  tester.view.physicalSize = taille;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.platformBrightnessTestValue = sombre ? Brightness.dark : Brightness.light;
  tester.platformDispatcher.textScaleFactorTestValue = texte;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  ImageReseau.fournisseurDeTest = (url) {
    _demandees.add(url);
    return _images[url];
  };
  addTearDown(() => ImageReseau.fournisseurDeTest = null);
  return (await tester.runAsync(() async {
    etape('polices');
    await _chargerPolices();
    return _donnees();
  }))!;
}

final _cadre = GlobalKey();

/// Monte l'application, va à [route], attend les polices et les images.
Future<void> monter(WidgetTester tester, Depot depot, Visites visites, {String route = '/'}) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: _cadre,
      child: ZimbApp(depot: depot, visites: visites),
    ),
  );
  await tester.pump();
  if (route != '/') {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }
  await stabiliser(tester);
}

/// Laisse les polices et les images arriver (plusieurs passes : une image
/// chargée peut en faire apparaître d'autres).
Future<void> stabiliser(WidgetTester tester) async {
  for (var passe = 0; passe < 4; passe++) {
    etape('passe $passe : ${_demandees.length} images demandées, ${_images.length} chargées');
    await tester.pump(const Duration(milliseconds: 400));
    final manquantes = _demandees.where((u) => !_octets.containsKey(u)).toList();
    await tester.runAsync(() async {
      await _telecharger(manquantes).timeout(const Duration(seconds: 60), onTimeout: () {});
    });
    // Reconstruit les images réseau maintenant que leurs octets sont là.
    for (final e in find.byType(ImageReseau, skipOffstage: false).evaluate()) {
      e.markNeedsBuild();
    }
    await tester.pump();
    // Décode les images affichées (travail réel, hors de l'horloge factice).
    final contexte = tester.element(find.byKey(_cadre));
    final images = tester.widgetList<Image>(find.byType(Image)).map((i) => i.image).toList();
    await tester.runAsync(() async {
      for (final img in images) {
        await precacheImage(img, contexte, onError: (_, _) {}).timeout(const Duration(seconds: 5), onTimeout: () {});
      }
    });
    await tester.pump(const Duration(milliseconds: 400));
    etape('  ${images.length} widgets Image');
    if (manquantes.isEmpty && passe > 0) break;
  }
}

/// Enregistre l'écran dans `captures/png/<nom>.png`.
/// Avec [tranches], la capture est aussi découpée en morceaux de la hauteur
/// d'un écran (`<nom>-1.png`, `<nom>-2.png`…), lisibles à l'œil.
Future<void> capturer(WidgetTester tester, String nom, {bool tranches = false}) async {
  await tester.runAsync(() async {
    final rendu = _cadre.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image = await rendu.toImage(pixelRatio: echelle);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final f = File('captures/png/$nom$suffixeIndex.png');
    await f.parent.create(recursive: true);
    await f.writeAsBytes(png!.buffer.asUint8List());
    // ignore: avoid_print
    print('capture : ${f.path} (${image.width} × ${image.height})');
    if (!tranches) return;
    final haut = (ecran.height / ppp * echelle).round();
    for (var i = 0; i * haut < image.height; i++) {
      final h = (image.height - i * haut).clamp(0, haut);
      final enregistreur = ui.PictureRecorder();
      Canvas(enregistreur).drawImageRect(
        image,
        Rect.fromLTWH(0, (i * haut).toDouble(), image.width.toDouble(), h.toDouble()),
        Rect.fromLTWH(0, 0, image.width.toDouble(), h.toDouble()),
        Paint(),
      );
      final morceau = await enregistreur.endRecording().toImage(image.width, h);
      final octets = await morceau.toByteData(format: ui.ImageByteFormat.png);
      final t = File('captures/png/$nom$suffixeIndex-${i + 1}.png');
      await t.writeAsBytes(octets!.buffer.asUint8List());
    }
  });
}
