import 'package:flutter/material.dart';

/// Palette AfriStock : bleu vif et bleu nuit de la charte, complétés par des teintes sémantiques
/// (succès, attention, danger) et un fond légèrement bleuté pour faire ressortir les cartes blanches.
class Couleurs {
  static const bleu = Color(0xFF0073FF);
  static const bleuProfond = Color(0xFF0057C2);
  static const nuit = Color(0xFF051A36);
  static const bleuClair = Color(0xFFE8F1FF);

  static const fond = Color(0xFFF3F6FB);
  static const bordure = Color(0xFFE1E8F2);
  static const texte = Color(0xFF0B1F3A);
  static const texteSecondaire = Color(0xFF5A6B82);
  static const texteDiscret = Color(0xFF8A98AD);

  static const succes = Color(0xFF0E9F6E);
  static const succesClair = Color(0xFFE5F6EE);
  static const attention = Color(0xFFD97706);
  static const attentionClair = Color(0xFFFFF3E0);
  static const danger = Color(0xFFDC2626);
  static const dangerClair = Color(0xFFFDECEC);

  /// Dégradé des en-têtes (connexion, accueil).
  static const degrade = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [nuit, Color(0xFF0A3A7A), bleu],
    stops: [0.0, 0.55, 1.0],
  );
}

/// Espacements (multiples de 4) et rayons, pour garder des marges identiques partout.
class Espace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

class Rayon {
  static const petit = 10.0;
  static const moyen = 14.0;
  static const grand = 20.0;
}

/// Largeur maximale du contenu : sur grand écran (navigateur), on ne l'étire pas.
const double largeurContenuMax = 720;

const _police = 'Poppins';

ThemeData construireTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: Couleurs.bleu,
    onPrimary: Colors.white,
    primaryContainer: Couleurs.bleuClair,
    onPrimaryContainer: Couleurs.bleuProfond,
    secondary: Couleurs.nuit,
    onSecondary: Colors.white,
    // Boutons « tonals » (− / + de la caisse) : bleu clair de la charte plutôt que le bleu nuit, trop lourd.
    secondaryContainer: Couleurs.bleuClair,
    onSecondaryContainer: Couleurs.bleuProfond,
    error: Couleurs.danger,
    onError: Colors.white,
    errorContainer: Couleurs.dangerClair,
    onErrorContainer: Couleurs.danger,
    surface: Colors.white,
    onSurface: Couleurs.texte,
    onSurfaceVariant: Couleurs.texteSecondaire,
    outline: Couleurs.bordure,
    outlineVariant: Couleurs.bordure,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: Couleurs.fond,
    surfaceContainerHigh: Couleurs.fond,
    surfaceContainerHighest: Couleurs.fond,
  );

  OutlineInputBorder bordure(Color c, [double largeur = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(Rayon.moyen),
        borderSide: BorderSide(color: c, width: largeur),
      );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: _police);

  return base.copyWith(
    scaffoldBackgroundColor: Couleurs.fond,
    splashFactory: InkSparkle.splashFactory,
    // Les styles ci-dessous remplacent ceux de Flutter : `apply(fontFamily:)` final garantit que
    // CHAQUE style garde Poppins (sans lui, titres et corps retombaient sur la police par défaut).
    textTheme: base.textTheme
        .copyWith(
          headlineMedium: const TextStyle(fontWeight: FontWeight.w700, fontSize: 28, height: 1.2),
          headlineSmall: const TextStyle(fontWeight: FontWeight.w700, fontSize: 22, height: 1.25),
          titleLarge: const TextStyle(fontWeight: FontWeight.w600, fontSize: 19),
          titleMedium: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          titleSmall: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          bodyLarge: const TextStyle(fontSize: 15, height: 1.4),
          bodyMedium: const TextStyle(fontSize: 14, height: 1.4),
          bodySmall: const TextStyle(fontSize: 12.5, height: 1.35),
          labelLarge: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        )
        .apply(fontFamily: _police, bodyColor: Couleurs.texte, displayColor: Couleurs.texte),
    appBarTheme: const AppBarTheme(
      backgroundColor: Couleurs.fond,
      foregroundColor: Couleurs.texte,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: _police,
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: Couleurs.texte,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Rayon.grand),
        side: const BorderSide(color: Couleurs.bordure),
      ),
    ),
    dividerTheme: const DividerThemeData(color: Couleurs.bordure, thickness: 1, space: 1),
    listTileTheme: const ListTileThemeData(
      iconColor: Couleurs.texteSecondaire,
      contentPadding: EdgeInsets.symmetric(horizontal: Espace.l, vertical: Espace.xs),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: 15),
      border: bordure(Couleurs.bordure),
      enabledBorder: bordure(Couleurs.bordure),
      focusedBorder: bordure(Couleurs.bleu, 2),
      errorBorder: bordure(Couleurs.danger),
      focusedErrorBorder: bordure(Couleurs.danger, 2),
      labelStyle: const TextStyle(color: Couleurs.texteSecondaire),
      helperStyle: const TextStyle(color: Couleurs.texteDiscret, fontSize: 12),
      prefixIconColor: Couleurs.texteDiscret,
      suffixIconColor: Couleurs.texteDiscret,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(fontFamily: _police, fontWeight: FontWeight.w600, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rayon.moyen)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: Couleurs.bleu,
        side: const BorderSide(color: Couleurs.bordure, width: 1.5),
        textStyle: const TextStyle(fontFamily: _police, fontWeight: FontWeight.w600, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rayon.moyen)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(fontFamily: _police, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rayon.petit)),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: Couleurs.bleu,
      foregroundColor: Colors.white,
      elevation: 3,
      extendedTextStyle: const TextStyle(fontFamily: _police, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rayon.moyen + 2)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: Couleurs.bleuClair,
      side: const BorderSide(color: Couleurs.bordure),
      labelStyle: const TextStyle(fontFamily: _police, fontSize: 13, fontWeight: FontWeight.w500, color: Couleurs.texte),
      secondaryLabelStyle: const TextStyle(fontFamily: _police, fontSize: 13, fontWeight: FontWeight.w600, color: Couleurs.bleuProfond),
      checkmarkColor: Couleurs.bleuProfond,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: Couleurs.bleuClair,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontFamily: _police,
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? Couleurs.bleuProfond : Couleurs.texteSecondaire,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? Couleurs.bleuProfond : Couleurs.texteSecondaire,
          )),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Couleurs.bleuClair,
      selectedIconTheme: IconThemeData(color: Couleurs.bleuProfond),
      unselectedIconTheme: IconThemeData(color: Couleurs.texteSecondaire),
      selectedLabelTextStyle: TextStyle(fontFamily: _police, fontSize: 12, fontWeight: FontWeight.w600, color: Couleurs.bleuProfond),
      unselectedLabelTextStyle: TextStyle(fontFamily: _police, fontSize: 12, color: Couleurs.texteSecondaire),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rayon.grand + 4)),
      titleTextStyle: const TextStyle(fontFamily: _police, fontSize: 18, fontWeight: FontWeight.w600, color: Couleurs.texte),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Rayon.grand + 8))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Couleurs.nuit,
      contentTextStyle: const TextStyle(fontFamily: _police, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rayon.moyen)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        textStyle: const TextStyle(fontFamily: _police, fontWeight: FontWeight.w600, fontSize: 13),
        side: const BorderSide(color: Couleurs.bordure),
        selectedBackgroundColor: Couleurs.bleuClair,
        selectedForegroundColor: Couleurs.bleuProfond,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Couleurs.bleu),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Couleurs.bleu : const Color(0xFFC9D3E0)),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
  );
}
