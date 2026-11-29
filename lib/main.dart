import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app.dart';
import 'donnees/api.dart';
import 'donnees/depot.dart';
import 'donnees/magasin_sqlite.dart';
import 'donnees/visites.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  Intl.defaultLocale = 'fr_FR';

  final magasin = await MagasinSqlite.ouvrir();
  final visites = Visites(magasin);
  await visites.ouvrir();
  final depot = Depot(api: ZimbApi(), magasin: magasin, visites: visites);

  runApp(ZimbApp(depot: depot, visites: visites));
  await depot.demarrer();
}
