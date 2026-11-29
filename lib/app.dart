import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'donnees/depot.dart';
import 'donnees/modeles.dart';
import 'donnees/visites.dart';
import 'ecrans/accueil.dart';
import 'ecrans/catalogue.dart';
import 'ecrans/favoris.dart';
import 'ecrans/fiche.dart';
import 'ecrans/plus.dart';
import 'ecrans/recherche.dart';
import 'theme/jetons.dart';

final _racine = GlobalKey<NavigatorState>();

/// Accueil (avec les catalogues), Rechercher, Favoris, Plus ; la fiche
/// s'ouvre en plein écran, sans la barre d'onglets.
GoRouter creerRouteur() => GoRouter(
  navigatorKey: _racine,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => Coquille(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const AccueilEcran(),
              routes: [
                GoRoute(
                  path: 'c/:cat',
                  builder: (_, s) => CatalogueEcran(categorieId: s.pathParameters['cat']!),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/recherche', builder: (_, _) => const RechercheEcran())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/favoris', builder: (_, _) => const FavorisEcran())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/plus', builder: (_, _) => const PlusEcran())],
        ),
      ],
    ),
    GoRoute(
      path: '/f/:id',
      parentNavigatorKey: _racine,
      builder: (_, s) =>
          FicheEcran(id: s.pathParameters['id']!, apercu: s.extra is ZimbElement ? s.extra as ZimbElement : null),
    ),
  ],
);

class ZimbApp extends StatefulWidget {
  const ZimbApp({super.key, required this.depot, required this.visites});
  final Depot depot;
  final Visites visites;

  @override
  State<ZimbApp> createState() => _ZimbAppState();
}

class _ZimbAppState extends State<ZimbApp> with WidgetsBindingObserver {
  late final GoRouter _routeur = creerRouteur();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.depot.addListener(_couleurs);
  }

  /// Les couleurs de base viennent de l'index.
  void _couleurs() {
    final c = widget.depot.index?.couleurs;
    if (c != null) Z.base = c;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) widget.visites.enArrierePlan();
    if (state == AppLifecycleState.resumed) {
      widget.visites.auPremierPlan().then((nouvelle) {
        if (nouvelle) widget.depot.rafraichir();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.depot.removeListener(_couleurs);
    _routeur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: widget.depot),
      ChangeNotifierProvider.value(value: widget.visites),
    ],
    child: MaterialApp.router(
      title: 'Zimb',
      debugShowCheckedModeBanner: false,
      theme: themeZimb(),
      routerConfig: _routeur,
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    ),
  );
}

/// Ouvre la fiche d'un élément (la version courte s'affiche tout de suite).
void ouvrirFiche(BuildContext context, ZimbElement e) => context.push('/f/${Uri.encodeComponent(e.id)}', extra: e);

/// Barre d'onglets des maquettes : blanc 92 %, flou, trait encre 8 %.
class Coquille extends StatelessWidget {
  const Coquille({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _onglets = [
    (Icons.home_outlined, Icons.home_rounded, 'Accueil'),
    (Icons.search_rounded, Icons.search_rounded, 'Rechercher'),
    (Icons.favorite_border_rounded, Icons.favorite_rounded, 'Favoris'),
    (Icons.menu_rounded, Icons.menu_rounded, 'Plus'),
  ];

  @override
  Widget build(BuildContext context) {
    final bas = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: shell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.96),
          border: Border(top: BorderSide(color: Z.trait8)),
        ),
        padding: EdgeInsets.only(bottom: bas > 0 ? bas : 8, top: 6),
        child: Row(
          children: [
            for (final (i, o) in _onglets.indexed)
              Expanded(
                child: Semantics(
                  selected: shell.currentIndex == i,
                  button: true,
                  label: o.$3,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => shell.goBranch(i, initialLocation: i == shell.currentIndex),
                    child: SizedBox(
                      height: 56,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            shell.currentIndex == i ? o.$2 : o.$1,
                            size: 23,
                            color: shell.currentIndex == i ? Z.encre : Z.encreDouce,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            o.$3,
                            style: Textes.inter(
                              11,
                              shell.currentIndex == i ? FontWeight.w700 : FontWeight.w500,
                              couleur: shell.currentIndex == i ? Z.encre : Z.encreDouce,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
