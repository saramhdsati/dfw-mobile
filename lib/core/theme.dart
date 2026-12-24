import 'package:material_ui/material_ui.dart';

class DfwColors {
  // Brand accents
  static const deepCherry = Color(0xFF762F3B);
  static const cherryPop = Color(0xFFA94455);
  static const roseCherry = Color(0xFFD88795);
  static const primarySoft = Color(0xFFFFECED);
  static const onPrimarySoft = Color(0xFF3D0312);

  // Semantic
  static const success = Color(0xFF2F6B4F);
  static const successSoft = Color(0xFFE6F2EC);
  static const onSuccessSoft = Color(0xFF0F3824);
  static const danger = Color(0xFF9B2C3E);
  static const dangerSoft = Color(0xFFFDECEF);
  static const onDangerSoft = Color(0xFF5A1220);

  // Light Mode Surfaces & Ink
  static const bg = Color(0xFFF7F5F2);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSoft = Color(0xFFEFECE7);
  static const ink = Color(0xFF171516);
  static const muted = Color(0xFF6C5F59);
  static const taupe = Color(0xFFA9927D);
  static const line = Color(0xFFE0D7CE);

  // Dark Mode Surfaces & Ink
  static const darkBg = Color(0xFF171516);
  static const darkLinen = Color(0xFF221F20);
  static const darkCard = Color(0xFF343032);
  static const darkInk = Color(0xFFF7F5F2);
  static const darkMuted = Color(0xFFB6A392);
  static const darkBorder = Color(0xFF534344);

  // Editorial Luxury Accents
  static const crimson = deepCherry;
  static const crimsonSoft = Color(0x1A762F3B);
  static const sand = taupe;
  static const gold = Color(0xFFC9B79A);
  static const slateDark = Color(0xFF1D1A1C);
}

ThemeData buildDfwTheme({Brightness brightness = Brightness.light}) {
  final isDark = brightness == Brightness.dark;
  final primary = isDark ? DfwColors.roseCherry : DfwColors.deepCherry;
  final onPrimary = isDark ? DfwColors.darkBg : Colors.white;
  final bg = isDark ? DfwColors.darkBg : DfwColors.bg;
  final card = isDark ? DfwColors.darkCard : DfwColors.surface;
  final linen = isDark ? DfwColors.darkLinen : DfwColors.surfaceSoft;
  final ink = isDark ? DfwColors.darkInk : DfwColors.ink;
  final muted = isDark ? DfwColors.darkMuted : DfwColors.muted;
  final border = isDark ? DfwColors.darkBorder : DfwColors.line;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: primary,
    onPrimary: onPrimary,
    secondary: isDark ? DfwColors.gold : DfwColors.cherryPop,
    onSecondary: isDark ? DfwColors.darkBg : Colors.white,
    error: DfwColors.danger,
    onError: Colors.white,
    surface: card,
    onSurface: ink,
    surfaceContainerHighest: linen,
    outline: border,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? DfwColors.darkLinen : DfwColors.surface,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: ink,
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: border, width: 0.9),
      ),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 0.8),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? DfwColors.darkLinen : DfwColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: TextStyle(color: muted, fontSize: 13.5),
      hintStyle: TextStyle(color: muted.withValues(alpha: 0.75), fontSize: 13.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        side: BorderSide(color: border),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isDark ? DfwColors.darkLinen : DfwColors.surface,
      indicatorColor: primary.withValues(alpha: 0.14),
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
          color: selected ? primary : muted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(color: selected ? primary : muted, size: 22);
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark ? DfwColors.darkCard : DfwColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
