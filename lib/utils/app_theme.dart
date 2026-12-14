import 'package:material_ui/material_ui.dart';

/// All colours and the app theme live here (PROJECT_PLAN.md section 7).
/// Screens use these values instead of hard-coding colours, so the look
/// can be changed in one place.
class AppTheme {
  // Brand colours
  static const Color primary = Color(0xFFBF0000);
  static const Color primaryDark = Color(0xFF8C0000);
  static const Color primaryLight = Color(0xFFFDECEC);

  // Backgrounds
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color pageBackground = Color(0xFFF7F7F7);

  // Text
  static const Color textMain = Color(0xFF1F1F1F);
  static const Color textSecondary = Color(0xFF6B6B6B);

  // Meaning colours. Always show these together with a sign, icon or label,
  // because the brand colour is already red.
  static const Color income = Color(0xFF2E7D32); // also Paid / success
  static const Color expense = Color(0xFFBF0000);
  static const Color pending = Color(0xFFF9A825); // also due soon
  static const Color accepted = Color(0xFF1565C0);
  static const Color rejected = Color(0xFF9E9E9E); // also cancelled

  // Shared corner sizes
  static const double cardRadius = 16;
  static const double buttonRadius = 12;

  /// The light Material 3 theme used by the whole app.
  static ThemeData get lightTheme {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
    ).copyWith(
      // fromSeed changes the colour a little, so set the exact brand colours.
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: primaryLight,
      onPrimaryContainer: primaryDark,
      surface: cardBackground,
      onSurface: textMain,
      onSurfaceVariant: textSecondary,
      error: primary,
    );

    final RoundedRectangleBorder buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(buttonRadius),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: pageBackground,

      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),

      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 2,
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: buttonShape,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: buttonShape,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary),
          shape: buttonShape,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
      ),

      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: rejected),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardBackground,
        indicatorColor: primaryLight,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? primary : textSecondary);
        }),
      ),

      // Tabs sit inside the red app bar, so they need white text (section 7).
      tabBarTheme: const TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        indicatorColor: Colors.white,
        dividerColor: Colors.transparent,
      ),

      chipTheme: const ChipThemeData(
        backgroundColor: primaryLight,
      ),

      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
