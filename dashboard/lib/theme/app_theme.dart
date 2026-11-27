import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';

/// -----------------------------------------------------------------------
/// EngiOS Design Tokens
/// -----------------------------------------------------------------------
/// A single, disciplined accent family is used across the entire system:
///   • Cyan    -> primary / interactive / focus
///   • Emerald -> success / active / "system healthy"
///   • Amber   -> warning / attention
/// No other hues are introduced. All "color" in the UI is expressed through
/// tone (surface elevation) and the three accents above, which keeps the
/// interface reading as a single coherent engineering console rather than
/// a colorful consumer app.
/// -----------------------------------------------------------------------
class AppColors {
  AppColors._();

  // ---- Dark palette (primary mode for EngiOS) --------------------------
  static const Color obsidian = Color(0xFF0F172A); // background
  static const Color slate = Color(0xFF1E293B); // surface / cards
  static const Color slateElevated = Color(0xFF243044); // raised surface
  static const Color slateBorder = Color(0xFF2D3B52); // hairline borders
  static const Color slateMuted = Color(0xFF334155); // disabled / dividers

  static const Color cyan = Color(0xFF06B6D4); // primary accent
  static const Color cyanDim = Color(0xFF0E7490); // pressed / dim cyan
  static const Color emerald = Color(0xFF10B981); // success accent
  static const Color emeraldDim = Color(0xFF047857);
  static const Color amber = Color(0xFFF59E0B); // warning accent
  static const Color amberDim = Color(0xFFB45309);

  static const Color textPrimaryDark = Color(0xFFE2E8F0);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color textDisabledDark = Color(0xFF64748B);

  // ---- Light palette (secondary mode, same accent family) --------------
  static const Color paperBg = Color(0xFFF4F6F9); // background
  static const Color paperSurface = Color(0xFFFFFFFF); // surface / cards
  static const Color paperElevated = Color(0xFFFFFFFF);
  static const Color paperBorder = Color(0xFFDCE3ED);
  static const Color paperMuted = Color(0xFFE5E9F0);

  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF475569);
  static const Color textDisabledLight = Color(0xFF94A3B8);

  static const Color danger = Color(0xFFEF4444); // reserved: destructive only
}

/// -----------------------------------------------------------------------
/// EngiOS Theme Palettes
/// -----------------------------------------------------------------------

enum EngiOSTheme { midnightCyan, forestEmerald, solarEmber, pearlGraphite }

class EngiOSPalette {
  final String name;
  final bool isLight;

  final Color background;
  final Color surface;
  final Color elevated;
  final Color border;
  final Color muted;

  final Color accent;
  final Color accentDim;
  final Color? accentGlow;

  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;

  const EngiOSPalette({
    required this.name,
    required this.isLight,
    required this.background,
    required this.surface,
    required this.elevated,
    required this.border,
    required this.muted,
    required this.accent,
    required this.accentDim,
    this.accentGlow,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
  });

  Color get resolvedAccentGlow => accentGlow ?? accent;

  static const Map<EngiOSTheme, EngiOSPalette> themes = {
    EngiOSTheme.midnightCyan: EngiOSPalette(
      name: 'AZURE NOIR',
      isLight: false,
      background: Color(0xFF0A1729),
      surface: Color(0xFF101F34),
      elevated: Color(0xFF172A45),
      border: Color(0xFF263B5A),
      muted: Color(0xFF1D314D),
      accent: Color(0xFF3354B2),
      accentDim: Color(0xFF4268E8),
      accentGlow: Color(0xFF4268E8),
      textPrimary: Color(0xFFE6ECF5),
      textSecondary: Color(0xFF91A4BE),
      textDisabled: Color(0xFF637894),
    ),

    EngiOSTheme.forestEmerald: EngiOSPalette(
      name: 'VERDANT',
      isLight: false,
      background: Color(0xFF0B1714),
      surface: Color(0xFF142720),
      elevated: Color(0xFF1C342A),
      border: Color(0xFF29483A),
      muted: Color(0xFF355747),
      accent: Color(0xFF10B981),
      accentDim: Color(0xFF047857),
      textPrimary: Color(0xFFE0F2E9),
      textSecondary: Color(0xFF9BB9A9),
      textDisabled: Color(0xFF668675),
    ),

    EngiOSTheme.solarEmber: EngiOSPalette(
      name: 'SOLSTICE',
      isLight: false,
      background: Color(0xFF1A1210),
      surface: Color(0xFF2A1C18),
      elevated: Color(0xFF38251E),
      border: Color(0xFF53372B),
      muted: Color(0xFF684535),
      // Muted bronze accent: darker and less saturated than the old amber.
      accent: Color(0xFFA96F32),
      accentDim: Color(0xFF805126),
      accentGlow: Color(0xFF65401F),
      textPrimary: Color(0xFFFFEBDD),
      textSecondary: Color(0xFFC6A58F),
      textDisabled: Color(0xFF8F705D),
    ),

    EngiOSTheme.pearlGraphite: EngiOSPalette(
      name: 'PHANTOM GRAPHITE',
      isLight: true,
      background: Color(0xFFF4F5F7),
      surface: Color(0xFFFFFFFF),
      elevated: Color(0xFFEAEDF1),
      border: Color(0xFFD2D8E0),
      muted: Color(0xFFE1E5EA),
      accent: Color(0xFF475569),
      accentDim: Color(0xFF334155),
      textPrimary: Color(0xFF17202D),
      textSecondary: Color(0xFF596579),
      textDisabled: Color(0xFF929BA8),
    ),
  };
}

/// -----------------------------------------------------------------------
/// EngiOSThemeProvider
/// -----------------------------------------------------------------------

class EngiOSThemeProvider extends ChangeNotifier {
  EngiOSTheme _selectedTheme = EngiOSTheme.midnightCyan;

  EngiOSTheme get selectedTheme => _selectedTheme;

  EngiOSPalette get palette => EngiOSPalette.themes[_selectedTheme]!;

  void setTheme(EngiOSTheme theme) {
    if (_selectedTheme == theme) return;

    _selectedTheme = theme;
    notifyListeners();
  }
}

/// -----------------------------------------------------------------------
/// AppTheme
/// -----------------------------------------------------------------------
class AppTheme {
  AppTheme._();

  // Technical / monospace type — code, telemetry, logs, metrics, IDs.
  static TextStyle _mono({
    required double size,
    FontWeight weight = FontWeight.w500,
    required Color color,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing ?? 0.1,
      height: height,
    );
  }

  // UI / chrome type — labels, nav, buttons, headings.
  static TextStyle _ui({
    required double size,
    FontWeight weight = FontWeight.w500,
    required Color color,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextTheme _buildTextTheme({
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return TextTheme(
      displayLarge: _ui(
        size: 44,
        weight: FontWeight.w700,
        color: textPrimary,
        letterSpacing: -1.0,
      ),
      displayMedium: _ui(
        size: 34,
        weight: FontWeight.w700,
        color: textPrimary,
        letterSpacing: -0.6,
      ),
      displaySmall: _ui(
        size: 28,
        weight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: -0.4,
      ),
      headlineLarge: _ui(size: 24, weight: FontWeight.w600, color: textPrimary),
      headlineMedium: _ui(
        size: 20,
        weight: FontWeight.w600,
        color: textPrimary,
      ),
      headlineSmall: _ui(size: 17, weight: FontWeight.w600, color: textPrimary),
      titleLarge: _ui(size: 16, weight: FontWeight.w600, color: textPrimary),
      titleMedium: _ui(
        size: 14,
        weight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: 0.1,
      ),
      titleSmall: _ui(
        size: 12,
        weight: FontWeight.w600,
        color: textSecondary,
        letterSpacing: 0.6,
      ),
      bodyLarge: _ui(
        size: 15,
        weight: FontWeight.w400,
        color: textPrimary,
        height: 1.5,
      ),
      bodyMedium: _ui(
        size: 13.5,
        weight: FontWeight.w400,
        color: textSecondary,
        height: 1.45,
      ),
      bodySmall: _ui(
        size: 12,
        weight: FontWeight.w400,
        color: textSecondary,
        height: 1.4,
      ),
      labelLarge: _ui(
        size: 13,
        weight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: 0.2,
      ),
      labelMedium: _mono(
        size: 12,
        weight: FontWeight.w500,
        color: textSecondary,
        letterSpacing: 0.3,
      ),
      labelSmall: _mono(
        size: 10.5,
        weight: FontWeight.w500,
        color: textSecondary,
        letterSpacing: 0.8,
      ),
    );
  }

  /// Exposed separately so widgets can grab pure monospace styles for
  /// terminal panes, log viewers, register dumps, code blocks, etc.
  static TextStyle monoStyle(
    Color color, {
    double size = 13,
    FontWeight weight = FontWeight.w500,
  }) {
    return _mono(size: size, weight: weight, color: color);
  }

  // -----------------------------------------------------------------
  // DYNAMIC THEME BUILDER
  // -----------------------------------------------------------------
  static ThemeData themeFor(EngiOSPalette palette) {
    final base = palette.isLight ? lightTheme : darkTheme;

    final brightness = palette.isLight ? Brightness.light : Brightness.dark;

    final onAccent = palette.isLight ? Colors.white : palette.background;

    final textTheme = _buildTextTheme(
      textPrimary: palette.textPrimary,
      textSecondary: palette.textSecondary,
    );

    final colorScheme = base.colorScheme.copyWith(
      brightness: brightness,
      primary: palette.accent,
      onPrimary: onAccent,
      secondary: palette.accentDim,
      onSecondary: onAccent,
      tertiary: palette.accent,
      onTertiary: onAccent,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      surfaceContainerHighest: palette.elevated,
      outline: palette.border,
      outlineVariant: palette.muted,
    );

    return base.copyWith(
      brightness: brightness,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      colorScheme: colorScheme,
      textTheme: textTheme,

      dividerColor: palette.border,
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),

      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: palette.background,
        titleTextStyle: _ui(
          size: 16,
          weight: FontWeight.w600,
          color: palette.textPrimary,
        ),
        iconTheme: IconThemeData(color: palette.textSecondary, size: 20),
        actionsIconTheme: IconThemeData(color: palette.textSecondary, size: 20),
      ),

      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: palette.border),
        ),
        clipBehavior: Clip.antiAlias,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.accent,
          foregroundColor: onAccent,
          disabledBackgroundColor: palette.muted,
          disabledForegroundColor: palette.textDisabled,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.accent,
          side: BorderSide(color: palette.accent, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: palette.accent),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: palette.textSecondary,
          highlightColor: palette.accent.withValues(alpha: 0.10),
          hoverColor: palette.elevated,
        ),
      ),

      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: palette.elevated,
        hintStyle: _mono(size: 13, color: palette.textDisabled),
        labelStyle: _ui(size: 13, color: palette.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: palette.accent, width: 1.4),
        ),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.accent,
        linearTrackColor: palette.muted,
        circularTrackColor: palette.muted,
      ),

      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border),
        ),
        titleTextStyle: _ui(
          size: 17,
          weight: FontWeight.w600,
          color: palette.textPrimary,
        ),
        contentTextStyle: _ui(
          size: 13.5,
          color: palette.textSecondary,
          height: 1.5,
        ),
      ),

      popupMenuTheme: PopupMenuThemeData(
        color: palette.elevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: palette.border),
        ),
        textStyle: _ui(size: 13, color: palette.textPrimary),
      ),
    );
  }

  // -----------------------------------------------------------------
  // DARK THEME (default for EngiOS)
  // -----------------------------------------------------------------
  static ThemeData get darkTheme {
    final textTheme = _buildTextTheme(
      textPrimary: AppColors.textPrimaryDark,
      textSecondary: AppColors.textSecondaryDark,
    );

    final colorScheme = const ColorScheme.dark(
      brightness: Brightness.dark,
      primary: AppColors.cyan,
      onPrimary: AppColors.obsidian,
      secondary: AppColors.emerald,
      onSecondary: AppColors.obsidian,
      tertiary: AppColors.amber,
      onTertiary: AppColors.obsidian,
      error: AppColors.danger,
      onError: Colors.white,
      surface: AppColors.slate,
      onSurface: AppColors.textPrimaryDark,
      surfaceContainerHighest: AppColors.slateElevated,
      outline: AppColors.slateBorder,
      outlineVariant: AppColors.slateMuted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.obsidian,
      canvasColor: AppColors.obsidian,
      colorScheme: colorScheme,
      textTheme: textTheme,
      fontFamily: GoogleFonts.inter().fontFamily,
      splashFactory: InkSparkle.splashFactory,
      dividerColor: AppColors.slateBorder,
      dividerTheme: const DividerThemeData(
        color: AppColors.slateBorder,
        thickness: 1,
        space: 1,
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.obsidian,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: _ui(
          size: 16,
          weight: FontWeight.w600,
          color: AppColors.textPrimaryDark,
        ),
        iconTheme: const IconThemeData(
          color: AppColors.textSecondaryDark,
          size: 20,
        ),
        actionsIconTheme: const IconThemeData(
          color: AppColors.textSecondaryDark,
          size: 20,
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.slate,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.slateBorder, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style:
            ElevatedButton.styleFrom(
              backgroundColor: AppColors.cyan,
              foregroundColor: AppColors.obsidian,
              disabledBackgroundColor: AppColors.slateMuted,
              disabledForegroundColor: AppColors.textDisabledDark,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              textStyle: _ui(
                size: 13.5,
                weight: FontWeight.w600,
                color: AppColors.obsidian,
                letterSpacing: 0.2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ).copyWith(
              overlayColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.pressed)
                    ? AppColors.obsidian.withValues(alpha: 0.12)
                    : AppColors.obsidian.withValues(alpha: 0.06),
              ),
            ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.cyan,
          disabledForegroundColor: AppColors.textDisabledDark,
          side: const BorderSide(color: AppColors.cyan, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: _ui(
            size: 13.5,
            weight: FontWeight.w600,
            color: AppColors.cyan,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.cyan,
          disabledForegroundColor: AppColors.textDisabledDark,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          textStyle: _ui(
            size: 13.5,
            weight: FontWeight.w600,
            color: AppColors.cyan,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.textSecondaryDark,
          highlightColor: AppColors.cyan.withValues(alpha: 0.10),
          hoverColor: AppColors.slateElevated,
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.slateElevated,
        hintStyle: _mono(
          size: 13,
          weight: FontWeight.w400,
          color: AppColors.textDisabledDark,
        ),
        labelStyle: _ui(
          size: 13,
          weight: FontWeight.w500,
          color: AppColors.textSecondaryDark,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.slateBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.slateBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cyan, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.2),
        ),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.cyan
              : AppColors.textDisabledDark,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.cyan.withValues(alpha: 0.35)
              : AppColors.slateMuted,
        ),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.cyan
              : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(AppColors.obsidian),
        side: const BorderSide(color: AppColors.slateBorder, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.cyan,
        linearTrackColor: AppColors.slateMuted,
        circularTrackColor: AppColors.slateMuted,
      ),

      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.slateElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.slateBorder),
        ),
        textStyle: _mono(size: 11.5, color: AppColors.textPrimaryDark),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.slateElevated,
        contentTextStyle: _ui(size: 13, color: AppColors.textPrimaryDark),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.slateBorder),
        ),
      ),

      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.cyan,
        unselectedLabelColor: AppColors.textSecondaryDark,
        labelStyle: _ui(
          size: 13,
          weight: FontWeight.w600,
          color: AppColors.cyan,
        ),
        unselectedLabelStyle: _ui(
          size: 13,
          weight: FontWeight.w500,
          color: AppColors.textSecondaryDark,
        ),
        indicatorColor: AppColors.cyan,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.slateBorder,
      ),

      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(AppColors.slateMuted),
        radius: const Radius.circular(8),
        thickness: const WidgetStatePropertyAll(6),
      ),

      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.slateElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.slateBorder),
        ),
        textStyle: _ui(size: 13, color: AppColors.textPrimaryDark),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.slate,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.slateBorder),
        ),
        titleTextStyle: _ui(
          size: 17,
          weight: FontWeight.w600,
          color: AppColors.textPrimaryDark,
        ),
        contentTextStyle: _ui(
          size: 13.5,
          color: AppColors.textSecondaryDark,
          height: 1.5,
        ),
      ),

      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.obsidian,
        selectedIconTheme: const IconThemeData(color: AppColors.cyan, size: 22),
        unselectedIconTheme: const IconThemeData(
          color: AppColors.textSecondaryDark,
          size: 22,
        ),
        selectedLabelTextStyle: _ui(
          size: 11.5,
          weight: FontWeight.w600,
          color: AppColors.cyan,
        ),
        unselectedLabelTextStyle: _ui(
          size: 11.5,
          weight: FontWeight.w500,
          color: AppColors.textSecondaryDark,
        ),
        indicatorColor: AppColors.cyan.withValues(alpha: 0.14),
      ),
    );
  }

  // -----------------------------------------------------------------
  // LIGHT THEME (same accent family, inverted tonal base)
  // -----------------------------------------------------------------
  static ThemeData get lightTheme {
    final textTheme = _buildTextTheme(
      textPrimary: AppColors.textPrimaryLight,
      textSecondary: AppColors.textSecondaryLight,
    );

    final colorScheme = const ColorScheme.light(
      brightness: Brightness.light,
      primary: AppColors.cyanDim,
      onPrimary: Colors.white,
      secondary: AppColors.emeraldDim,
      onSecondary: Colors.white,
      tertiary: AppColors.amberDim,
      onTertiary: Colors.white,
      error: AppColors.danger,
      onError: Colors.white,
      surface: AppColors.paperSurface,
      onSurface: AppColors.textPrimaryLight,
      surfaceContainerHighest: AppColors.paperMuted,
      outline: AppColors.paperBorder,
      outlineVariant: AppColors.paperMuted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.paperBg,
      canvasColor: AppColors.paperBg,
      colorScheme: colorScheme,
      textTheme: textTheme,
      fontFamily: GoogleFonts.inter().fontFamily,
      dividerColor: AppColors.paperBorder,
      dividerTheme: const DividerThemeData(
        color: AppColors.paperBorder,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.paperBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: _ui(
          size: 16,
          weight: FontWeight.w600,
          color: AppColors.textPrimaryLight,
        ),
        iconTheme: const IconThemeData(
          color: AppColors.textSecondaryLight,
          size: 20,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.paperSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.paperBorder, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.cyanDim,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.paperMuted,
          disabledForegroundColor: AppColors.textDisabledLight,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: _ui(
            size: 13.5,
            weight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.cyanDim,
          side: const BorderSide(color: AppColors.cyanDim, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: _ui(
            size: 13.5,
            weight: FontWeight.w600,
            color: AppColors.cyanDim,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.cyanDim,
          textStyle: _ui(
            size: 13.5,
            weight: FontWeight.w600,
            color: AppColors.cyanDim,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.paperMuted,
        hintStyle: _mono(size: 13, color: AppColors.textDisabledLight),
        labelStyle: _ui(
          size: 13,
          weight: FontWeight.w500,
          color: AppColors.textSecondaryLight,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.paperBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.paperBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cyanDim, width: 1.4),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.cyanDim,
        linearTrackColor: AppColors.paperMuted,
        circularTrackColor: AppColors.paperMuted,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.paperSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.paperBorder),
        ),
        titleTextStyle: _ui(
          size: 17,
          weight: FontWeight.w600,
          color: AppColors.textPrimaryLight,
        ),
        contentTextStyle: _ui(
          size: 13.5,
          color: AppColors.textSecondaryLight,
          height: 1.5,
        ),
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// AppDecorations
/// -----------------------------------------------------------------------
/// Reusable "glowing border" decorations used throughout EngiOS to signal
/// active processes, focused panels, and system status — without ever
/// introducing a color outside the cyan / emerald / amber accent family.
/// -----------------------------------------------------------------------
class AppDecorations {
  AppDecorations._();

  static BoxDecoration glowCard({
    Color glowColor = AppColors.cyan,
    Color background = AppColors.slate,
    double radius = 14,
    double glowOpacity = 0.35,
    double glowBlur = 18,
    double borderOpacity = 0.55,
  }) {
    return BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: glowColor.withValues(alpha: borderOpacity),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: glowColor.withValues(alpha: glowOpacity),
          blurRadius: glowBlur,
          spreadRadius: -2,
        ),
      ],
    );
  }

  /// Subtle static border with no glow — default resting panel state.
  static BoxDecoration flatPanel({
    Color background = AppColors.slate,
    Color border = AppColors.slateBorder,
    double radius = 12,
  }) {
    return BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border, width: 1),
    );
  }

  /// Status pill background, e.g. for "RUNNING" / "OK" / "WARN" chips.
  static BoxDecoration statusPill(Color accent, {double radius = 999}) {
    return BoxDecoration(
      color: accent.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: accent.withValues(alpha: 0.4), width: 1),
    );
  }

  /// Animated-friendly pulsing glow ring, intended to be wrapped in an
  /// AnimatedContainer / custom AnimationController driving [t] 0..1.
  static BoxDecoration pulsingRing(
    Color accent,
    double t, {
    double radius = 14,
  }) {
    final blur = 12 + (t * 10);
    final opacity = 0.20 + (t * 0.25);
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: accent.withValues(alpha: 0.6), width: 1.4),
      boxShadow: [
        BoxShadow(
          color: accent.withValues(alpha: opacity),
          blurRadius: blur,
          spreadRadius: -1,
        ),
      ],
    );
  }

  /// Gradient used for hero/header surfaces — obsidian-to-slate, kept
  /// monochrome so it never competes with the accent colors.
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.obsidian, AppColors.slate],
  );
}
