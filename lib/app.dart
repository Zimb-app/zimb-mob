import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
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
    _couleurs();
  }

  /// Les couleurs de base viennent de l'index (clair et sombre).
  void _couleurs() {
    final c = widget.depot.index?.couleurs;
    if (c == null || identical(c, Z.base)) return;
    Z.base = c;
    // Le thème lit ces couleurs : on le reconstruit (après une synchronisation).
    if (!mounted) return;
    if (WidgetsBinding.instance.schedulerPhase == SchedulerPhase.idle) {
      setState(() {});
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  /// Le mode du système a changé (clair ou sombre) : les couleurs se résolvent
  /// dans le mode courant, il faut donc tout reconstruire, y compris les
  /// widgets qui ne dépendent pas du thème.
  void _mode(BuildContext context) {
    final sombre = Theme.of(context).brightness == Brightness.dark;
    if (Teinte.sombre == sombre) return;
    Teinte.sombre = sombre;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void reconstruire(Element e) {
        e.markNeedsBuild();
        e.visitChildren(reconstruire);
      }

      if (mounted) (context as Element).visitChildren(reconstruire);
    });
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
      darkTheme: themeZimb(sombre: true),
      themeMode: ThemeMode.system,
      // Le mode est posé avant que les écrans ne lisent leurs couleurs.
      builder: (context, enfant) {
        _mode(context);
        return enfant ?? const SizedBox.shrink();
      },
      routerConfig: _routeur,
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    ),
  );
}

/// Ouvre la fiche d'un élément (la version courte s'affiche tout de suite).
void ouvrirFiche(BuildContext context, ZimbElement e) => context.push('/f/${Uri.encodeComponent(e.id)}', extra: e);

/// Barre de navigation Material (Accueil, Rechercher, Favoris, Plus) : sur
/// le papier, filet d'encre de 1 px au-dessus ; l'onglet actif est en encre,
/// avec un trait de 2 px à la place de la pastille (DESIGN.md, « Navigation »).
class Coquille extends StatelessWidget {
  const Coquille({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const double echelleLibelles = 1.15;

  static const _onglets = [
    (Icons.home_outlined, Icons.home, 'Accueil'),
    (Icons.search, Icons.search, 'Rechercher'),
    (Icons.favorite_border, Icons.favorite, 'Favoris'),
    (Icons.menu, Icons.menu, 'Plus'),
  ];

  @override
  Widget build(BuildContext context) {
    // Les libellés suivent la taille du texte du système jusqu'à 115 % :
    // au-delà, « RECHERCHER » en capitales ne tient plus dans un quart de
    // téléphone et se couperait au milieu du mot. La barre grandit avec eux.
    final echelle = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: echelleLibelles);
    final libelle = Theme.of(context).navigationBarTheme.labelTextStyle!.resolve(const {})!;
    final hauteur = 64 + echelle.scale(libelle.fontSize!) * libelle.height!;
    return Scaffold(
      body: shell,
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: echelleLibelles,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: Z.encre, width: Mesures.filet),
            ),
          ),
          child: NavigationBar(
            height: hauteur,
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
            destinations: [
              for (final (icone, active, nom) in _onglets)
                NavigationDestination(
                  icon: Icon(icone),
                  selectedIcon: Icon(active),
                  label: nom.toUpperCase(),
                  tooltip: '',
                ),
            ],
          ),
        ),
      ),
    );
  }
}
