import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// 8dp spacing scale from DESIGN.md.
abstract final class AppSpacing {
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

/// Corner radii from DESIGN.md.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double pill = 999;
}

/// Foreground/background pair for one semantic status.
class StatusColors {
  const StatusColors({required this.foreground, required this.background});

  final Color foreground;
  final Color background;

  static StatusColors lerp(StatusColors a, StatusColors b, double t) {
    return StatusColors(
      foreground: Color.lerp(a.foreground, b.foreground, t)!,
      background: Color.lerp(a.background, b.background, t)!,
    );
  }
}

/// Status tokens that adapt to light and dark mode.
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors({
    required this.available,
    required this.booked,
    required this.confirmed,
    required this.cancelled,
    required this.checkedIn,
    required this.completed,
    required this.noShow,
  });

  final StatusColors available;
  final StatusColors booked;
  final StatusColors confirmed;
  final StatusColors cancelled;
  final StatusColors checkedIn;
  final StatusColors completed;
  final StatusColors noShow;

  static AppStatusColors of(BuildContext context) =>
      Theme.of(context).extension<AppStatusColors>()!;

  @override
  AppStatusColors copyWith({
    StatusColors? available,
    StatusColors? booked,
    StatusColors? confirmed,
    StatusColors? cancelled,
    StatusColors? checkedIn,
    StatusColors? completed,
    StatusColors? noShow,
  }) {
    return AppStatusColors(
      available: available ?? this.available,
      booked: booked ?? this.booked,
      confirmed: confirmed ?? this.confirmed,
      cancelled: cancelled ?? this.cancelled,
      checkedIn: checkedIn ?? this.checkedIn,
      completed: completed ?? this.completed,
      noShow: noShow ?? this.noShow,
    );
  }

  @override
  AppStatusColors lerp(ThemeExtension<AppStatusColors>? other, double t) {
    if (other is! AppStatusColors) return this;
    return AppStatusColors(
      available: StatusColors.lerp(available, other.available, t),
      booked: StatusColors.lerp(booked, other.booked, t),
      confirmed: StatusColors.lerp(confirmed, other.confirmed, t),
      cancelled: StatusColors.lerp(cancelled, other.cancelled, t),
      checkedIn: StatusColors.lerp(checkedIn, other.checkedIn, t),
      completed: StatusColors.lerp(completed, other.completed, t),
      noShow: StatusColors.lerp(noShow, other.noShow, t),
    );
  }
}

abstract final class AppTheme {
  static final ColorScheme _lightScheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF2F43B8),
        brightness: Brightness.light,
      ).copyWith(
        primary: const Color(0xFF2F43B8),
        onPrimary: const Color(0xFFFFFFFF),
        primaryContainer: const Color(0xFFDDE1FF),
        onPrimaryContainer: const Color(0xFF11144D),
        secondary: const Color(0xFF7C3AED),
        onSecondary: const Color(0xFFFFFFFF),
        secondaryContainer: const Color(0xFFEADDFF),
        onSecondaryContainer: const Color(0xFF26005B),
        tertiary: const Color(0xFF0E7490),
        onTertiary: const Color(0xFFFFFFFF),
        tertiaryContainer: const Color(0xFFCFFAFE),
        onTertiaryContainer: const Color(0xFF083344),
        surface: const Color(0xFFF6F7FB),
        onSurface: const Color(0xFF191A22),
        onSurfaceVariant: const Color(0xFF4A4B57),
        surfaceContainerLowest: const Color(0xFFFBFBFE),
        surfaceContainerLow: const Color(0xFFFCFCFF),
        surfaceContainer: const Color(0xFFEFF1F8),
        surfaceContainerHigh: const Color(0xFFE7E9F3),
        surfaceContainerHighest: const Color(0xFFDFE2EE),
        outline: const Color(0xFF747683),
        outlineVariant: const Color(0xFFC9CBD7),
        error: const Color(0xFFB3261E),
        onError: const Color(0xFFFFFFFF),
        errorContainer: const Color(0xFFFFDAD6),
        onErrorContainer: const Color(0xFF410002),
      );

  static final ColorScheme _darkScheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF2F43B8),
        brightness: Brightness.dark,
      ).copyWith(
        primary: const Color(0xFFB4BAFF),
        onPrimary: const Color(0xFF171A4A),
        primaryContainer: const Color(0xFF343B9E),
        onPrimaryContainer: const Color(0xFFE2E3FF),
        secondary: const Color(0xFFD0BCFF),
        onSecondary: const Color(0xFF2A0A66),
        secondaryContainer: const Color(0xFF4B2A8C),
        onSecondaryContainer: const Color(0xFFEDE0FF),
        tertiary: const Color(0xFF67E8F9),
        onTertiary: const Color(0xFF00363D),
        tertiaryContainer: const Color(0xFF0E4E5B),
        onTertiaryContainer: const Color(0xFFCFFAFE),
        surface: const Color(0xFF101118),
        onSurface: const Color(0xFFF3F4FA),
        onSurfaceVariant: const Color(0xFFC4C6D4),
        surfaceContainerLowest: const Color(0xFF0B0C11),
        surfaceContainerLow: const Color(0xFF191B24),
        surfaceContainer: const Color(0xFF20222D),
        surfaceContainerHigh: const Color(0xFF282B38),
        surfaceContainerHighest: const Color(0xFF303443),
        outline: const Color(0xFF8E90A0),
        outlineVariant: const Color(0xFF3C3F4E),
        error: const Color(0xFFFFB4AB),
        onError: const Color(0xFF690005),
        errorContainer: const Color(0xFF93000A),
        onErrorContainer: const Color(0xFFFFDAD6),
      );

  static const AppStatusColors _lightStatus = AppStatusColors(
    available: StatusColors(
      foreground: Color(0xFF146C43),
      background: Color(0xFFD5F5E3),
    ),
    booked: StatusColors(
      foreground: Color(0xFF8A5300),
      background: Color(0xFFFFE3B8),
    ),
    confirmed: StatusColors(
      foreground: Color(0xFF8A5300),
      background: Color(0xFFFFE3B8),
    ),
    cancelled: StatusColors(
      foreground: Color(0xFFB3261E),
      background: Color(0xFFFFDAD6),
    ),
    checkedIn: StatusColors(
      foreground: Color(0xFF0E5C6B),
      background: Color(0xFFCFFAFE),
    ),
    completed: StatusColors(
      foreground: Color(0xFF1F5C3A),
      background: Color(0xFFD7F0E1),
    ),
    noShow: StatusColors(
      foreground: Color(0xFF4B4D5C),
      background: Color(0xFFE4E5EC),
    ),
  );

  static const AppStatusColors _darkStatus = AppStatusColors(
    available: StatusColors(
      foreground: Color(0xFF7EE2B8),
      background: Color(0xFF123C2A),
    ),
    booked: StatusColors(
      foreground: Color(0xFFFFD48A),
      background: Color(0xFF4A3210),
    ),
    confirmed: StatusColors(
      foreground: Color(0xFFFFD48A),
      background: Color(0xFF4A3210),
    ),
    cancelled: StatusColors(
      foreground: Color(0xFFFFB4AB),
      background: Color(0xFF5C1A17),
    ),
    checkedIn: StatusColors(
      foreground: Color(0xFF7FE3F2),
      background: Color(0xFF0D3B44),
    ),
    completed: StatusColors(
      foreground: Color(0xFF9FE8C4),
      background: Color(0xFF123D2A),
    ),
    noShow: StatusColors(
      foreground: Color(0xFFD0D2DE),
      background: Color(0xFF333543),
    ),
  );

  static final ThemeData light = _build(_lightScheme, _lightStatus);
  static final ThemeData dark = _build(_darkScheme, _darkStatus);

  static ThemeData _build(ColorScheme scheme, AppStatusColors status) {
    final textTheme = _textTheme().apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: scheme.outline),
    );
    final focusedInputBorder = inputBorder.copyWith(
      borderSide: BorderSide(color: scheme.primary, width: 2),
    );
    final errorInputBorder = inputBorder.copyWith(
      borderSide: BorderSide(color: scheme.error, width: 2),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      extensions: [status],
      appBarTheme: AppBarThemeData(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.md)),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainer,
        contentPadding: const EdgeInsets.all(AppSpacing.md),
        hintStyle: textTheme.bodyLarge?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        errorStyle: textTheme.bodyMedium?.copyWith(color: scheme.error),
        errorMaxLines: 2,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: focusedInputBorder,
        errorBorder: errorInputBorder,
        focusedErrorBorder: errorInputBorder,
        disabledBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.surfaceContainerHigh,
          disabledForegroundColor: scheme.onSurfaceVariant,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: scheme.primary,
              disabledForegroundColor: scheme.onSurfaceVariant,
              backgroundColor: scheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              textStyle: textTheme.labelLarge,
            ).copyWith(
              side: WidgetStateProperty.resolveWith<BorderSide?>(
                (states) => BorderSide(
                  color: states.contains(WidgetState.disabled)
                      ? scheme.outlineVariant
                      : scheme.primary,
                  width: 1.5,
                ),
              ),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: scheme.primary,
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
          minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }

  static TextTheme _textTheme() {
    TextStyle manrope({
      required double size,
      required FontWeight weight,
      double height = 1.25,
      double? letterSpacing,
    }) {
      return GoogleFonts.manrope(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
      );
    }

    TextStyle inter({
      required double size,
      required FontWeight weight,
      double height = 1.5,
      double? letterSpacing,
    }) {
      return GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
      );
    }

    return TextTheme(
      displaySmall: manrope(
        size: 36,
        weight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.5,
      ),
      headlineMedium: manrope(
        size: 28,
        weight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.25,
      ),
      titleLarge: manrope(size: 22, weight: FontWeight.w600, height: 1.3),
      titleMedium: inter(size: 16, weight: FontWeight.w600, height: 1.4),
      bodyLarge: inter(size: 16, weight: FontWeight.w400),
      bodyMedium: inter(size: 14, weight: FontWeight.w400),
      labelLarge: inter(
        size: 15,
        weight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.1,
      ),
      labelSmall: inter(
        size: 12,
        weight: FontWeight.w700,
        height: 1.2,
        letterSpacing: 0.4,
      ),
    );
  }
}
