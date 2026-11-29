// Jetons de design des maquettes Zimb (planche « Système ») : Inter,
// surfaces de GDL, une couleur par catégorie (lue dans l'index).

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../donnees/modeles.dart';

/// Courbe « douce » de GDL (`cubic-bezier(0.23, 1, 0.32, 1)`).
const Curve courbeDouce = Cubic(0.23, 1, 0.32, 1);

abstract final class Durees {
  static const Duration rapide = Duration(milliseconds: 150);
  static const Duration accordeon = Duration(milliseconds: 220);
  static const Duration photo = Duration(milliseconds: 300);
}

/// Couleurs de base. Les valeurs viennent de l'index (`couleurs`) ; à défaut
/// (premier lancement hors ligne), celles des maquettes.
abstract final class Z {
  static CouleursBase base = const CouleursBase();

  static Color get sable => base.fond;
  static Color get surface => base.surface;
  static Color get piste => base.piste;
  static Color get encre => base.encre;
  static Color get encreDouce => base.encreDouce;
  static Color get lagon => base.lagon;
  static const Color encrePale = Color(0xFF86959C);

  /// Trait encre 8 % et 10 % (bords des cartes et des champs).
  static Color get trait8 => encre.withValues(alpha: 0.08);
  static Color get trait10 => encre.withValues(alpha: 0.10);
  static Color get trait12 => encre.withValues(alpha: 0.12);

  /// Couleur neutre d'une catégorie inconnue.
  static const Color neutre = Color(0xFF12313F);
  static const Color neutreDoux = Color(0xFFE6ECEF);
}

abstract final class Rayons {
  static const double carte = 18;
  static const double tuile = 22;
  static const double champ = 16;
  static const double piste = 14;
}

abstract final class Ombres {
  /// Relief des cartes : ombre teintée océan.
  static const List<BoxShadow> carte = [
    BoxShadow(color: Color(0x0D0B4F6C), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x590B4F6C), offset: Offset(0, 12), blurRadius: 24, spreadRadius: -18),
  ];
  static const List<BoxShadow> champ = [
    BoxShadow(color: Color(0x590B4F6C), offset: Offset(0, 8), blurRadius: 20, spreadRadius: -16),
  ];
  static const List<BoxShadow> segment = [BoxShadow(color: Color(0x260B4F6C), offset: Offset(0, 1), blurRadius: 3)];
}

/// Fond des cartes : dégradé #FFFFFF → #F7FAFC, trait encre 8 %, ombre océan.
BoxDecoration decorationCarte({double rayon = Rayons.carte, bool ombre = true}) => BoxDecoration(
  gradient: const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFF7FAFC)],
  ),
  borderRadius: BorderRadius.circular(rayon),
  border: Border.all(color: Z.trait8),
  boxShadow: ombre ? Ombres.carte : null,
);

abstract final class Textes {
  static TextStyle _inter(double taille, FontWeight graisse, {double? interligne, double? lettres, Color? couleur}) =>
      GoogleFonts.inter(
        fontSize: taille,
        fontWeight: graisse,
        height: interligne,
        letterSpacing: lettres,
        color: couleur ?? Z.encre,
      );

  static TextStyle get titreEcran => _inter(28, FontWeight.w800, interligne: 1.05, lettres: -0.84);
  static TextStyle get titreFiche => _inter(26, FontWeight.w800, interligne: 1.08, lettres: -0.78);
  static TextStyle get titreCarte => _inter(16, FontWeight.w700, interligne: 1.2);
  static TextStyle get titreSection => _inter(15, FontWeight.w700);
  static TextStyle get corps => _inter(14.5, FontWeight.w400, interligne: 1.45);
  static TextStyle get meta => _inter(13, FontWeight.w400, couleur: Z.encreDouce, interligne: 1.3);
  static TextStyle get petit => _inter(12, FontWeight.w400, couleur: Z.encreDouce);
  static TextStyle get puce => _inter(12, FontWeight.w600);
  static TextStyle get bouton => _inter(15.5, FontWeight.w700, couleur: Colors.white);
  static TextStyle get logo => _inter(30, FontWeight.w800, interligne: 1, lettres: -1.2);

  /// Surtitre à trait court : 12 · 700 · capitales +8 %.
  static TextStyle surtitre(Color c) => _inter(12, FontWeight.w700, lettres: 0.96, couleur: c);

  /// Surtitre des cartes : 11 · 700 · capitales +6 %.
  static TextStyle surtitreCarte(Color c) => _inter(11, FontWeight.w700, lettres: 0.66, couleur: c);

  static TextStyle inter(double taille, FontWeight graisse, {Color? couleur, double? interligne, double? lettres}) =>
      _inter(taille, graisse, couleur: couleur, interligne: interligne, lettres: lettres);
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

/// [base] en Inter, style par style. Depuis google_fonts 9,
/// `GoogleFonts.interTextTheme` rend le TextTheme de material_ui, distinct de
/// celui de flutter/material (même contournement que GDL).
TextTheme _inter(TextTheme base) => TextTheme(
  displayLarge: GoogleFonts.inter(textStyle: base.displayLarge),
  displayMedium: GoogleFonts.inter(textStyle: base.displayMedium),
  displaySmall: GoogleFonts.inter(textStyle: base.displaySmall),
  headlineLarge: GoogleFonts.inter(textStyle: base.headlineLarge),
  headlineMedium: GoogleFonts.inter(textStyle: base.headlineMedium),
  headlineSmall: GoogleFonts.inter(textStyle: base.headlineSmall),
  titleLarge: GoogleFonts.inter(textStyle: base.titleLarge),
  titleMedium: GoogleFonts.inter(textStyle: base.titleMedium),
  titleSmall: GoogleFonts.inter(textStyle: base.titleSmall),
  bodyLarge: GoogleFonts.inter(textStyle: base.bodyLarge),
  bodyMedium: GoogleFonts.inter(textStyle: base.bodyMedium),
  bodySmall: GoogleFonts.inter(textStyle: base.bodySmall),
  labelLarge: GoogleFonts.inter(textStyle: base.labelLarge),
  labelMedium: GoogleFonts.inter(textStyle: base.labelMedium),
  labelSmall: GoogleFonts.inter(textStyle: base.labelSmall),
);

ThemeData themeZimb() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: Z.lagon, surface: Z.sable),
    scaffoldBackgroundColor: Z.sable,
    splashFactory: InkSparkle.splashFactory,
  );
  return base.copyWith(
    textTheme: _inter(base.textTheme).apply(bodyColor: Z.encre, displayColor: Z.encre),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Z.sable,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
  );
}
