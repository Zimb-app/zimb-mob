// Jetons de design de Zimb : DESIGN.md commun aux sites et à l'application,
// « Le programme de la semaine ». Papier et encre (Flexoki), EB Garamond
// embarquée, mono pour les chiffres, angles droits, aucune ombre ; une couleur
// par catégorie, lue dans l'index, en petite surface.
//
// Le mode (clair ou sombre) suit le système ; les couleurs se résolvent dans
// le mode courant (voir `Teinte`), les écrans n'ont pas à le connaître.

import 'package:flutter/material.dart';

import '../donnees/modeles.dart';

/// Courbe « douce » (`cubic-bezier(0.23, 1, 0.32, 1)`, `--douce` du web).
const Curve courbeDouce = Cubic(0.23, 1, 0.32, 1);

abstract final class Durees {
  static const Duration rapide = Duration(milliseconds: 150);
  static const Duration accordeon = Duration(milliseconds: 220);
  static const Duration photo = Duration(milliseconds: 300);
}

/// Familles de police.
abstract final class Polices {
  /// Tout le texte (DESIGN.md : jamais Google Fonts, jamais une police d'interface).
  static const String serif = 'EB Garamond';

  /// Les chiffres qu'on compare (compteurs, horaires, notes) : la pile mono du
  /// système (`monospace` sur Android).
  static const String mono = 'monospace';
}

/// Couleurs de base, dans le mode courant. Les valeurs viennent de l'index
/// (`couleurs`, `couleurs.sombre`) ; à défaut, de DESIGN.md.
abstract final class Z {
  static CouleursBase get base => Teinte.base;
  static set base(CouleursBase c) => Teinte.base = c;

  static Palette get _p => Teinte.palette;

  static Color get papier => _p.papier;
  static Color get encre => _p.encre;
  static Color get gris => _p.gris;
  static Color get filet => _p.filet;
  static Color get vignette => _p.vignette;
  static Color get lagon => base.lagon;
  static Color get dispo => _p.dispo;
  static Color get absent => _p.absent;
  static Color get aVerifier => _p.aVerifier;

  // Anciens noms (écrans pas encore refaits) : tout revient au papier, à
  // l'encre, au gris note et au filet.
  static Color get sable => papier;
  static Color get surface => papier;
  static Color get piste => vignette;
  static Color get encreDouce => gris;
  static Color get encrePale => gris;
  static Color get trait8 => filet;
  static Color get trait10 => filet;
  static Color get trait12 => filet;
  static Color get neutre => encre;
  static Color get neutreDoux => vignette;
}

/// Mesures de DESIGN.md (« Layout », « Shapes »), en dp.
abstract final class Mesures {
  static const double gouttiere = 16;

  /// Cible tactile minimale (Material : 48 dp).
  static const double cible = 48;

  /// Vignette carrée d'un élément de liste ; affiche 52 × 78.
  static const double vignette = 52;
  static const double hauteurAffiche = 78;

  /// Trait de catégorie posé avant un titre de rubrique.
  static const Size trait = Size(18, 3);

  /// Filet d'encre qui ferme une rubrique ; filet sous un surtitre ou
  /// au-dessus de la barre de navigation.
  static const double filetRubrique = 2;
  static const double filet = 1;
}

/// Angles droits partout (DESIGN.md) ; les anciens noms valent 0.
abstract final class Rayons {
  static const double carte = 0;
  static const double tuile = 0;
  static const double champ = 0;
  static const double piste = 0;

  /// La seule exception : l'icône d'un jeu, arrondie comme son propre visuel (22 %).
  static double iconeJeu(double cote) => cote * 0.22;
}

/// Aucune ombre : la profondeur vient des filets. Les anciens noms sont vides.
abstract final class Ombres {
  static const List<BoxShadow> carte = [];
  static const List<BoxShadow> champ = [];
  static const List<BoxShadow> segment = [];
}

/// Ancien fond des cartes : du papier et un filet, sans dégradé ni ombre.
BoxDecoration decorationCarte({double rayon = Rayons.carte, bool ombre = true}) => BoxDecoration(
  color: Z.papier,
  border: Border.all(color: Z.filet),
);

/// Styles de texte, dans le mode courant. Tailles en sp (elles suivent la
/// taille du texte du système) ; aucun texte sous 12 sp.
abstract final class Textes {
  static TextStyle _serif(
    double taille,
    FontWeight graisse, {
    double? interligne,
    double? lettres,
    Color? couleur,
    bool italique = false,
  }) => TextStyle(
    fontFamily: Polices.serif,
    fontSize: taille < 12 ? 12 : taille,
    // EB Garamond est embarquée en 400, 500 et 600.
    fontWeight: graisse.value > 600 ? FontWeight.w600 : graisse,
    fontStyle: italique ? FontStyle.italic : FontStyle.normal,
    height: interligne,
    letterSpacing: lettres,
    color: couleur ?? Z.encre,
  );

  /// Serif à une taille donnée (pour les écrans pas encore refaits).
  static TextStyle serif(double taille, FontWeight graisse, {Color? couleur, double? interligne, double? lettres}) =>
      _serif(taille, graisse, couleur: couleur, interligne: interligne, lettres: lettres);

  /// Ancien nom de [serif] (l'appli était en Inter) : même rendu, en EB Garamond.
  static TextStyle inter(double taille, FontWeight graisse, {Color? couleur, double? interligne, double? lettres}) =>
      _serif(taille, graisse, couleur: couleur, interligne: interligne, lettres: lettres);

  // ——— Échelle de DESIGN.md ———

  /// Headline en capitales : le titre d'une rubrique (« STREAMING »). 22 sp au
  /// téléphone (1,6 rem sur le web) pour que « CE SOIR AU CINÉ », son compteur
  /// et « Tout voir » tiennent sur une ligne de 360 dp.
  static TextStyle get rubrique => _serif(22, FontWeight.w400, interligne: 1.05, lettres: -0.24);

  /// Headline en casse normale : la une des actus.
  static TextStyle get une => _serif(24, FontWeight.w400, interligne: 1.1, lettres: -0.24);

  /// Title : le titre d'une œuvre dans une liste.
  static TextStyle get titre => _serif(18, FontWeight.w500, interligne: 1.15);

  /// Body : texte courant, résumés.
  static TextStyle get corps => _serif(17, FontWeight.w400, interligne: 1.4);

  /// Meta : plateforme, cinéma, genre, date ; italique, gris note.
  static TextStyle get meta => _serif(14.5, FontWeight.w400, couleur: Z.gris, interligne: 1.3, italique: true);

  /// Label : surtitres, onglets, filtres, boutons, puces NC. Le texte se
  /// passe en capitales à l'appel (`.toUpperCase()`).
  static TextStyle label([Color? couleur]) =>
      _serif(12.5, FontWeight.w500, interligne: 1.2, lettres: 1, couleur: couleur ?? Z.encre);

  /// Chiffres : compteurs, horaires, notes ; mono à chiffres tabulaires.
  static TextStyle chiffres([Color? couleur, double taille = 13.5]) => TextStyle(
    fontFamily: Polices.mono,
    fontSize: taille,
    height: 1.2,
    letterSpacing: 0,
    fontFeatures: const [FontFeature.tabularFigures()],
    color: couleur ?? Z.gris,
  );

  // ——— Anciens noms ———
  static TextStyle get titreEcran => _serif(32, FontWeight.w400, interligne: 0.95, lettres: -0.64);
  static TextStyle get titreFiche => _serif(28, FontWeight.w400, interligne: 1.05, lettres: -0.28);
  static TextStyle get titreCarte => titre;
  static TextStyle get titreSection => _serif(17, FontWeight.w500);
  static TextStyle get petit => _serif(12.5, FontWeight.w400, couleur: Z.gris);
  static TextStyle get puce => label();
  static TextStyle get bouton => label(Z.papier);

  static TextStyle surtitre(Color c) => label(c);
  static TextStyle surtitreCarte(Color c) => label(c);
}

/// Icônes Material des catégories (`icone` de l'index, nom Material Symbols).
IconData iconeCategorie(String nom) => switch (nom) {
  'live_tv' => Icons.live_tv_outlined,
  'sports_esports' => Icons.sports_esports_outlined,
  'movie' => Icons.movie_outlined,
  'newspaper' => Icons.newspaper_outlined,
  'theaters' => Icons.theaters_outlined,
  'music_note' => Icons.music_note_outlined,
  'menu_book' => Icons.menu_book_outlined,
  _ => Icons.category_outlined,
};

/// Échelle typographique Material en EB Garamond (DESIGN.md, « Typography »).
/// Les labels sont espacés ; leur texte est passé en capitales par l'appelant.
TextTheme _echelle(Palette p) {
  TextStyle s(double taille, FontWeight graisse, double interligne, {double lettres = 0, Color? couleur}) => TextStyle(
    fontFamily: Polices.serif,
    fontSize: taille,
    fontWeight: graisse,
    height: interligne,
    letterSpacing: lettres,
    color: couleur ?? p.encre,
  );
  return TextTheme(
    displayLarge: s(48, FontWeight.w400, 0.95, lettres: -0.96),
    displayMedium: s(40, FontWeight.w400, 0.95, lettres: -0.8),
    displaySmall: s(36, FontWeight.w400, 0.95, lettres: -0.72),
    headlineLarge: s(28, FontWeight.w400, 1.05, lettres: -0.28),
    headlineMedium: s(24, FontWeight.w400, 1.05, lettres: -0.24),
    headlineSmall: s(22, FontWeight.w400, 1.1, lettres: -0.22),
    titleLarge: s(20, FontWeight.w500, 1.15),
    titleMedium: s(18, FontWeight.w500, 1.15),
    titleSmall: s(16, FontWeight.w500, 1.2),
    bodyLarge: s(17, FontWeight.w400, 1.4),
    bodyMedium: s(16, FontWeight.w400, 1.4),
    bodySmall: s(14.5, FontWeight.w400, 1.3, couleur: p.gris),
    labelLarge: s(14, FontWeight.w500, 1.2, lettres: 1.1),
    labelMedium: s(13, FontWeight.w500, 1.2, lettres: 1.04),
    labelSmall: s(12.5, FontWeight.w500, 1.2, lettres: 1),
  );
}

/// Forme de l'indicateur actif de la barre de navigation : au lieu de la
/// pastille Material, un trait d'encre de 2 px sous l'icône (DESIGN.md,
/// « Navigation »).
class TraitIndicateur extends ShapeBorder {
  const TraitIndicateur({this.epaisseur = Mesures.filetRubrique, this.largeur = 28});
  final double epaisseur;
  final double largeur;

  Rect _trait(Rect r) => Rect.fromLTWH(r.center.dx - largeur / 2, r.bottom - epaisseur, largeur, epaisseur);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path()..addRect(_trait(rect));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()..addRect(_trait(rect));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => TraitIndicateur(epaisseur: epaisseur * t, largeur: largeur * t);
}

/// Thème Material 3 de Zimb, clair ou sombre. Surfaces plates (élévation
/// tonale neutralisée, aucune ombre), angles droits, cibles de 48 dp ;
/// la marque passe par les rôles de couleur, l'échelle typographique et les
/// formes.
ThemeData themeZimb({bool sombre = false}) {
  final b = Teinte.base;
  final p = sombre ? b.sombre : b.clair;
  final luminosite = sombre ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme(
    brightness: luminosite,
    primary: p.encre,
    onPrimary: p.papier,
    primaryContainer: p.vignette,
    onPrimaryContainer: p.encre,
    secondary: p.gris,
    onSecondary: p.papier,
    secondaryContainer: p.vignette,
    onSecondaryContainer: p.encre,
    tertiary: p.encre,
    onTertiary: p.papier,
    error: p.absent,
    onError: p.papier,
    errorContainer: p.vignette,
    onErrorContainer: p.absent,
    surface: p.papier,
    onSurface: p.encre,
    onSurfaceVariant: p.gris,
    surfaceDim: p.papier,
    surfaceBright: p.papier,
    surfaceContainerLowest: p.papier,
    surfaceContainerLow: p.papier,
    surfaceContainer: p.papier,
    surfaceContainerHigh: p.papier,
    surfaceContainerHighest: p.vignette,
    outline: p.encre,
    outlineVariant: p.filet,
    shadow: Colors.transparent,
    scrim: p.encre.withValues(alpha: 0.32),
    inverseSurface: p.encre,
    onInverseSurface: p.papier,
    inversePrimary: p.papier,
    surfaceTint: Colors.transparent,
  );
  final texte = _echelle(p);
  const carre = RoundedRectangleBorder();
  final cible = const Size(Mesures.cible, Mesures.cible);

  // Bouton : cadre d'encre de 1 px qui s'inverse à l'appui (DESIGN.md, « Buttons »).
  final boutonCadre = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(cible),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
    shape: const WidgetStatePropertyAll(carre),
    elevation: const WidgetStatePropertyAll(0),
    textStyle: WidgetStatePropertyAll(texte.labelMedium),
    side: WidgetStateProperty.resolveWith(
      (s) => BorderSide(color: s.contains(WidgetState.disabled) ? p.filet : p.encre),
    ),
    backgroundColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.pressed) ? p.encre : Colors.transparent,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.disabled)
          ? p.gris
          : s.contains(WidgetState.pressed)
          ? p.papier
          : p.encre,
    ),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: luminosite,
    colorScheme: scheme,
    fontFamily: Polices.serif,
    textTheme: texte,
    primaryTextTheme: texte,
    scaffoldBackgroundColor: p.papier,
    canvasColor: p.papier,
    dividerColor: p.filet,
    splashFactory: InkRipple.splashFactory,
    highlightColor: p.filet.withValues(alpha: 0.6),
    splashColor: p.filet,
    hoverColor: p.vignette,
    focusColor: p.filet,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    applyElevationOverlayColor: false,
    iconTheme: IconThemeData(color: p.encre, size: 24),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.papier,
      foregroundColor: p.encre,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      shadowColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: p.encre)),
      titleTextStyle: texte.titleLarge,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.papier,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      indicatorColor: p.encre,
      indicatorShape: const TraitIndicateur(),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      overlayColor: WidgetStatePropertyAll(p.filet.withValues(alpha: 0.5)),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(size: 24, color: s.contains(WidgetState.selected) ? p.encre : p.gris),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => texte.labelSmall!.copyWith(
          fontSize: 12,
          letterSpacing: 0.6,
          color: s.contains(WidgetState.selected) ? p.encre : p.gris,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(style: boutonCadre),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(cible),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
        shape: const WidgetStatePropertyAll(carre),
        textStyle: WidgetStatePropertyAll(texte.labelMedium),
        foregroundColor: WidgetStatePropertyAll(p.encre),
        overlayColor: WidgetStatePropertyAll(p.filet.withValues(alpha: 0.6)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(cible),
        shape: const WidgetStatePropertyAll(carre),
        elevation: const WidgetStatePropertyAll(0),
        textStyle: WidgetStatePropertyAll(texte.labelMedium),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? p.filet : p.encre),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? p.gris : p.papier),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(style: boutonCadre),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(cible),
        shape: const WidgetStatePropertyAll(carre),
        foregroundColor: WidgetStatePropertyAll(p.encre),
        overlayColor: WidgetStatePropertyAll(p.filet.withValues(alpha: 0.6)),
      ),
    ),
    cardTheme: CardThemeData(
      color: p.papier,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(side: BorderSide(color: p.filet)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.transparent,
      selectedColor: p.encre,
      disabledColor: Colors.transparent,
      labelStyle: texte.labelMedium,
      secondaryLabelStyle: texte.labelMedium!.copyWith(color: p.papier),
      side: BorderSide(color: p.encre),
      shape: carre,
      elevation: 0,
      pressElevation: 0,
      showCheckmark: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: false,
      hintStyle: texte.bodyLarge!.copyWith(color: p.gris, fontStyle: FontStyle.italic),
      border: UnderlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: p.encre),
      ),
      enabledBorder: UnderlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: p.encre),
      ),
      focusedBorder: UnderlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: p.encre, width: 2),
      ),
    ),
    dividerTheme: DividerThemeData(color: p.filet, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.encre,
      linearTrackColor: p.filet,
      circularTrackColor: Colors.transparent,
      refreshBackgroundColor: p.papier,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.papier,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: p.papier,
      elevation: 0,
      modalElevation: 0,
      shadowColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: p.gris,
      shape: Border(top: BorderSide(color: p.encre)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.papier,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(side: BorderSide(color: p.encre)),
      titleTextStyle: texte.headlineSmall,
      contentTextStyle: texte.bodyLarge,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.papier,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(side: BorderSide(color: p.encre)),
      textStyle: texte.bodyLarge,
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(p.papier),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(side: BorderSide(color: p.encre))),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.encre,
      contentTextStyle: texte.bodyMedium!.copyWith(color: p.papier),
      actionTextColor: p.papier,
      elevation: 0,
      shape: carre,
      behavior: SnackBarBehavior.fixed,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: p.encre),
      textStyle: texte.labelSmall!.copyWith(color: p.papier),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.papier : p.gris),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.encre : p.papier),
      trackOutlineColor: WidgetStatePropertyAll(p.encre),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: p.encre,
      textColor: p.encre,
      minVerticalPadding: 10,
      shape: carre,
      titleTextStyle: texte.titleMedium,
      subtitleTextStyle: texte.bodySmall!.copyWith(fontStyle: FontStyle.italic),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.encre,
      selectionColor: p.encre.withValues(alpha: 0.25),
      selectionHandleColor: p.encre,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(p.gris),
      radius: Radius.zero,
      thickness: const WidgetStatePropertyAll(3),
    ),
  );
}
