import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class SyncPalette extends ThemeExtension<SyncPalette> {
  const SyncPalette({
    required this.background,
    required this.card,
    required this.nested,
    required this.ink,
    required this.subtle,
    required this.accent,
    required this.button,
    required this.buttonText,
    required this.warmTint,
    required this.line,
  });

  final Color background;
  final Color card;
  final Color nested;
  final Color ink;
  final Color subtle;
  final Color accent;
  final Color button;
  final Color buttonText;
  final Color warmTint;
  final Color line;

  @override
  SyncPalette copyWith({
    Color? background,
    Color? card,
    Color? nested,
    Color? ink,
    Color? subtle,
    Color? accent,
    Color? button,
    Color? buttonText,
    Color? warmTint,
    Color? line,
  }) {
    return SyncPalette(
      background: background ?? this.background,
      card: card ?? this.card,
      nested: nested ?? this.nested,
      ink: ink ?? this.ink,
      subtle: subtle ?? this.subtle,
      accent: accent ?? this.accent,
      button: button ?? this.button,
      buttonText: buttonText ?? this.buttonText,
      warmTint: warmTint ?? this.warmTint,
      line: line ?? this.line,
    );
  }

  @override
  SyncPalette lerp(ThemeExtension<SyncPalette>? other, double t) {
    if (other is! SyncPalette) return this;

    return SyncPalette(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      nested: Color.lerp(nested, other.nested, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      button: Color.lerp(button, other.button, t)!,
      buttonText: Color.lerp(buttonText, other.buttonText, t)!,
      warmTint: Color.lerp(warmTint, other.warmTint, t)!,
      line: Color.lerp(line, other.line, t)!,
    );
  }
}

class SyncTheme {
  SyncTheme._();

  static List<SyncPalette> _pair(
    int lightAccent,
    int darkAccent,
    int lightBackground,
    int darkBackground,
  ) {
    final lightBg = Color(lightBackground);
    final darkBg = Color(darkBackground);
    final lightColor = Color(lightAccent);
    final darkColor = Color(darkAccent);

    return [
      SyncPalette(
        background: lightBg,
        card: const Color(0xFFFFFEFF),
        nested: Color.lerp(lightBg, lightColor, 0.09)!,
        ink: const Color(0xFF252A33),
        subtle: const Color(0xFF626B78),
        accent: lightColor,
        button: lightColor,
        buttonText: Colors.white,
        warmTint: Color.lerp(lightBg, lightColor, 0.15)!,
        line: lightColor.withValues(alpha: 0.22),
      ),
      SyncPalette(
        background: darkBg,
        card: Color.lerp(darkBg, Colors.white, 0.065)!,
        nested: Color.lerp(darkBg, Colors.white, 0.12)!,
        ink: const Color(0xFFF0F2F5),
        subtle: const Color(0xFFADB7C3),
        accent: darkColor,
        button: darkColor,
        buttonText: darkBg,
        warmTint: Color.lerp(darkBg, darkColor, 0.25)!,
        line: darkColor.withValues(alpha: 0.25),
      ),
    ];
  }

  static final Map<String, List<SyncPalette>> palettes = {
    'midnightMagic': _pair(0xFF806A98, 0xFFB9A4D0, 0xFFF5F0F7, 0xFF211D2B),
    'cosmicBlue': _pair(0xFF456FA8, 0xFF8DBBFA, 0xFFEEF3FA, 0xFF151F31),
    'emeraldNight': _pair(0xFF347B61, 0xFF79C9A3, 0xFFEDF5F0, 0xFF14251F),
    'deepForest': [
      const SyncPalette(
        background: Color(0xFFF3F7F4),
        card: Color(0xFFFFFFFF),
        nested: Color(0xFFE3F1EA),
        ink: Color(0xFF1F2A25),
        subtle: Color(0xFF55635B),
        accent: Color(0xFF347B61),
        button: Color(0xFF347B61),
        buttonText: Colors.white,
        warmTint: Color(0xFFE3F1EA),
        line: Color(0x33347B61),
      ),
      const SyncPalette(
        background: Color(0xFF121A16),
        card: Color(0xFF1C2822),
        nested: Color(0xFF26362F),
        ink: Color(0xFFEDF3EF),
        subtle: Color(0xFF9FB1A7),
        accent: Color(0xFF5DBB96),
        button: Color(0xFF5DBB96),
        buttonText: Color(0xFF121A16),
        warmTint: Color(0xFF26362F),
        line: Color(0x405DBB96),
      ),
    ],
    'royalPlum': _pair(0xFF79518E, 0xFFC29ADB, 0xFFF4EFF7, 0xFF261B30),
    'oceanDepths': _pair(0xFF287D88, 0xFF78CBD0, 0xFFEDF6F6, 0xFF14272C),
    'cherryNoir': _pair(0xFF9A455B, 0xFFE49AAA, 0xFFF8EFF1, 0xFF2B1B23),
    'obsidian': _pair(0xFF596574, 0xFFB0BECF, 0xFFF0F2F4, 0xFF191D23),
    'arcticDusk': _pair(0xFF557E9D, 0xFF9BC6E5, 0xFFEEF4F8, 0xFF192631),
    'emberGlow': _pair(0xFFAD623D, 0xFFE8A47C, 0xFFF8F0EA, 0xFF2D201B),
    'mysticTeal': _pair(0xFF287F79, 0xFF75C9BE, 0xFFEDF6F3, 0xFF142725),
    'sapphireDream': _pair(0xFF405FA5, 0xFF91A9F0, 0xFFEEF1FA, 0xFF19203A),
    'amethyst': _pair(0xFF7656A6, 0xFFB9A0E8, 0xFFF2EFF8, 0xFF251D35),
    'crimsonVelvet': _pair(0xFF963F4C, 0xFFE68C99, 0xFFF8EFF0, 0xFF2C1A20),
    'mochaNight': _pair(0xFF806047, 0xFFC8A783, 0xFFF5F0E9, 0xFF29221B),
    'cyberLime': _pair(0xFF68852E, 0xFFB4D96B, 0xFFF2F5E9, 0xFF202719),
    'galaxyRose': _pair(0xFF965A79, 0xFFDDA0BC, 0xFFF7EFF3, 0xFF2B1D27),
  };

  static SyncPalette _getPalette(String themeId, Brightness brightness) {
    final selected = palettes[themeId] ?? palettes['midnightMagic']!;
    return selected[brightness == Brightness.dark ? 1 : 0];
  }

  static ThemeData light({String themeId = 'midnightMagic'}) {
    final p = _getPalette(themeId, Brightness.light);
    return _buildTheme(
      brightness: Brightness.light,
      palette: p,
      background: p.background,
      card: p.card,
      nested: p.nested,
      ink: p.ink,
      subtle: p.subtle,
      accent: p.accent,
      button: p.button,
      buttonText: p.buttonText,
      warmTint: p.warmTint,
      line: p.line,
    );
  }

  static ThemeData dark({String themeId = 'midnightMagic'}) {
    final p = _getPalette(themeId, Brightness.dark);
    return _buildTheme(
      brightness: Brightness.dark,
      palette: p,
      background: p.background,
      card: p.card,
      nested: p.nested,
      ink: p.ink,
      subtle: p.subtle,
      accent: p.accent,
      button: p.button,
      buttonText: p.buttonText,
      warmTint: p.warmTint,
      line: p.line,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required SyncPalette palette,
    required Color background,
    required Color card,
    required Color nested,
    required Color ink,
    required Color subtle,
    required Color accent,
    required Color button,
    required Color buttonText,
    required Color warmTint,
    required Color line,
  }) {
    final isDark = brightness == Brightness.dark;
    final accentText = isDark ? background : Colors.white;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: button,
      onPrimary: buttonText,
      secondary: accent,
      onSecondary: accentText,
      error: button,
      onError: buttonText,
      surface: card,
      onSurface: ink,
      surfaceContainerHighest: nested,
      onSurfaceVariant: subtle,
      outline: line,
      outlineVariant: line,
      inverseSurface: background,
      onInverseSurface: ink,
      inversePrimary: accent,
      shadow: Colors.black,
      scrim: Colors.black54,
    );

    final baseTextTheme = ThemeData(
      brightness: brightness,
      useMaterial3: true,
    ).textTheme.apply(
          fontFamily: GoogleFonts.dmSans().fontFamily,
        );

    final textTheme = baseTextTheme.copyWith(
      displayLarge: baseTextTheme.displayLarge?.copyWith(
        color: ink,
        fontWeight: FontWeight.w800,
      ),
      displayMedium: baseTextTheme.displayMedium?.copyWith(
        color: ink,
        fontWeight: FontWeight.w800,
      ),
      displaySmall: baseTextTheme.displaySmall?.copyWith(
        color: ink,
        fontWeight: FontWeight.w800,
      ),
      headlineLarge: baseTextTheme.headlineLarge?.copyWith(
        color: ink,
        fontWeight: FontWeight.w800,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        color: ink,
        fontWeight: FontWeight.w800,
      ),
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        color: ink,
        fontWeight: FontWeight.w800,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        color: ink,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        color: ink,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        color: ink,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        color: ink,
        fontWeight: FontWeight.w400,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        color: ink,
        fontWeight: FontWeight.w400,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        color: subtle,
        fontWeight: FontWeight.w500,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        color: ink,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        color: subtle,
        fontWeight: FontWeight.w500,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        color: subtle,
        fontWeight: FontWeight.w500,
      ),
    );

    final roundedShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: isDark ? BorderSide.none : BorderSide(color: line),
    );

    return ThemeData(
      extensions: <ThemeExtension<dynamic>>[palette],
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      primaryColor: button,

      // APP BAR
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: ink),
        iconTheme: IconThemeData(color: ink),
      ),

      // CARDS
      cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        elevation: isDark ? 0 : 1,
        shadowColor: isDark ? Colors.transparent : Colors.black12,
        margin: EdgeInsets.zero,
        shape: cardShape,
      ),

      // FILLED BUTTONS
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: button,
          foregroundColor: buttonText,
          disabledBackgroundColor: subtle.withValues(alpha: 0.25),
          disabledForegroundColor: subtle,
          textStyle: textTheme.labelLarge,
          shape: roundedShape,
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
        ),
      ),

      // OUTLINED BUTTONS
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          side: BorderSide(color: line),
          textStyle: textTheme.labelLarge,
          shape: roundedShape,
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 13,
          ),
        ),
      ),

      // TEXT BUTTONS
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: textTheme.labelLarge,
        ),
      ),

      // TEXT FIELDS
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: nested,
        hintStyle: textTheme.bodyMedium?.copyWith(color: subtle),
        labelStyle: textTheme.bodyMedium?.copyWith(color: subtle),
        prefixIconColor: subtle,
        suffixIconColor: subtle,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: roundedShape.borderRadius as BorderRadius,
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: roundedShape.borderRadius as BorderRadius,
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: roundedShape.borderRadius as BorderRadius,
          borderSide: BorderSide(color: accent, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: roundedShape.borderRadius as BorderRadius,
          borderSide: BorderSide(color: button),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: roundedShape.borderRadius as BorderRadius,
          borderSide: BorderSide(color: button, width: 1.6),
        ),
      ),

      // SWITCHES
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return button;
          return subtle;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return accent.withValues(alpha: 0.30);
          }
          return nested;
        }),
        trackOutlineColor: WidgetStateProperty.all(line),
      ),

      // CHECKBOXES
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(accentText),
        side: BorderSide(color: subtle),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
        ),
      ),

      // GENERAL CHIPS
      chipTheme: ChipThemeData(
        backgroundColor: nested,
        selectedColor: nested,
        disabledColor: nested.withValues(alpha: 0.5),
        secondarySelectedColor: nested,
        labelStyle: textTheme.labelMedium?.copyWith(color: ink),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(color: accent),
        side: BorderSide(color: line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        checkmarkColor: accent,
      ),

      // SEGMENTED BUTTONS
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return accent.withValues(alpha: 0.20);
            }
            return nested;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return accent;
            return subtle;
          }),
          side: WidgetStateProperty.all(BorderSide(color: line)),
          textStyle: WidgetStateProperty.resolveWith((states) {
            return textTheme.labelMedium?.copyWith(
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
            );
          }),
        ),
      ),

      // BOTTOM NAVIGATION
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        indicatorColor: nested,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return textTheme.labelSmall?.copyWith(
            color: states.contains(WidgetState.selected) ? accent : subtle,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected) ? accent : subtle,
          );
        }),
      ),

      // DIALOGS
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        elevation: isDark ? 0 : 4,
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: isDark ? BorderSide.none : BorderSide(color: line),
        ),
      ),

      // BOTTOM SHEETS
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: card,
        modalBarrierColor: Colors.black54,
        elevation: isDark ? 0 : 4,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
      ),

      // SNACKBARS
      snackBarTheme: SnackBarThemeData(
        backgroundColor: nested,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: ink),
        actionTextColor: accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),

      // SLIDERS
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: nested,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.15),
        valueIndicatorColor: button,
        valueIndicatorTextStyle: textTheme.labelMedium?.copyWith(
          color: buttonText,
        ),
      ),

      // PROGRESS INDICATORS
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: nested,
        circularTrackColor: nested,
      ),

      // DIVIDERS
      dividerTheme: DividerThemeData(
        color: line,
        thickness: 1,
        space: 1,
      ),

      // POPUP MENUS
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        textStyle: textTheme.bodyMedium,
        elevation: isDark ? 0 : 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: isDark ? BorderSide.none : BorderSide(color: line),
        ),
      ),

      // ICONS AND LIST TILES
      iconTheme: IconThemeData(color: subtle),
      listTileTheme: ListTileThemeData(
        iconColor: subtle,
        textColor: ink,
      ),
    );
  }
}
