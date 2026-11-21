import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The condensed face for levels, amounts and verdict words. Everything else is the platform's Roboto.
const condensed = 'BarlowCondensed';

/// "Bulletin de risque": a slate shell, a cold white ground, and a 1–5 danger scale that keeps its colours
/// in both themes. Violet is reserved for the one action that changes something: Revoke.
@immutable
class GuardColors extends ThemeExtension<GuardColors> {
  const GuardColors({
    required this.ground,
    required this.shell,
    required this.onShell,
    required this.onShellMuted,
    required this.card,
    required this.ink,
    required this.inkMuted,
    required this.line,
    required this.action,
    required this.actionInk,
    required this.error,
    required this.scaleInk,
    required this.shadow,
  });

  final Color ground;
  final Color shell;
  final Color onShell;
  final Color onShellMuted;
  final Color card;
  final Color ink;
  final Color inkMuted;
  final Color line;

  /// Fill of the Revoke button.
  final Color action;

  /// Violet that reads as text or outline on the card.
  final Color actionInk;
  final Color error;

  /// Text colour of each step's numeral and word on the card (index 0 is step 1).
  final List<Color> scaleInk;

  /// Shadow under the level card; transparent in the dark theme, where a border does the work.
  final Color shadow;

  /// Fills of steps 1–4; step 5 is red hatched with slate. Same in both themes.
  static const scale = [Color(0xFFCCF26B), Color(0xFFFFE14D), Color(0xFFFF9A1F), Color(0xFFE5322D), Color(0xFFE5322D)];
  static const hatch = Color(0xFF14263A);

  static Color fill(int level) => scale[level.clamp(1, 5) - 1];
  static Color onFill(int level) => level >= 4 ? const Color(0xFFFFFFFF) : const Color(0xFF14263A);
  Color levelInk(int level) => scaleInk[level.clamp(1, 5) - 1];

  static const light = GuardColors(
    ground: Color(0xFFF4F7FA),
    shell: Color(0xFF1D3550),
    onShell: Color(0xFFFFFFFF),
    onShellMuted: Color(0xFFAFC3D8),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF14263A),
    inkMuted: Color(0xFF4F6378),
    line: Color(0xFFDCE4EC),
    action: Color(0xFF5B2BD6),
    actionInk: Color(0xFF5B2BD6),
    error: Color(0xFFB3261E),
    scaleInk: [Color(0xFF4D7C0F), Color(0xFF8A6500), Color(0xFFB45309), Color(0xFFC81E1A), Color(0xFFA3121A)],
    shadow: Color(0x2414263A),
  );

  static const dark = GuardColors(
    ground: Color(0xFF0B1726),
    shell: Color(0xFF12263C),
    onShell: Color(0xFFFFFFFF),
    onShellMuted: Color(0xFFA9BED3),
    card: Color(0xFF162B43),
    ink: Color(0xFFE7EEF6),
    inkMuted: Color(0xFFA9BBCD),
    line: Color(0xFF27405B),
    action: Color(0xFF6D3FE8),
    actionInk: Color(0xFFBBA6FF),
    error: Color(0xFFFFB4AB),
    scaleInk: [Color(0xFFCCF26B), Color(0xFFFFE14D), Color(0xFFFF9A1F), Color(0xFFFF6B5E), Color(0xFFFF6B5E)],
    shadow: Color(0x00000000),
  );

  static GuardColors of(BuildContext context) => Theme.of(context).extension<GuardColors>()!;

  @override
  GuardColors copyWith() => this;

  @override
  GuardColors lerp(GuardColors? other, double t) => t < 0.5 || other == null ? this : other;
}

ThemeData guardTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final c = light ? GuardColors.light : GuardColors.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: light ? c.shell : const Color(0xFFAFC3D8),
    onPrimary: light ? c.onShell : const Color(0xFF0B1726),
    secondary: c.action,
    onSecondary: const Color(0xFFFFFFFF),
    secondaryContainer: light ? const Color(0xFFDCE6F0) : const Color(0xFF27405B),
    onSecondaryContainer: c.ink,
    error: c.error,
    onError: light ? const Color(0xFFFFFFFF) : const Color(0xFF690005),
    surface: c.card,
    onSurface: c.ink,
    onSurfaceVariant: c.inkMuted,
    surfaceContainerHighest: light ? const Color(0xFFE8EEF4) : const Color(0xFF1E3550),
    outline: c.inkMuted,
    outlineVariant: c.line,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: brightness);
  return base.copyWith(
    scaffoldBackgroundColor: c.ground,
    extensions: [c],
    dividerColor: c.line,
    appBarTheme: AppBarTheme(
      backgroundColor: c.shell,
      foregroundColor: c.onShell,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: c.onShell),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.card,
      surfaceTintColor: const Color(0x00000000),
      indicatorColor: scheme.secondaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: states.contains(WidgetState.selected) ? c.ink : c.inkMuted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(color: states.contains(WidgetState.selected) ? c.ink : c.inkMuted),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: light ? const Color(0xFFF8FAFC) : const Color(0xFF10233A),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.line)),
      focusedBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.ink, width: 2)),
      hintStyle: TextStyle(color: c.inkMuted),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(foregroundColor: c.ink, side: BorderSide(color: c.inkMuted)),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: light ? c.shell : c.ink)),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.ink,
      selectionColor: c.actionInk.withValues(alpha: 0.3),
      selectionHandleColor: c.actionInk,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.actionInk, linearTrackColor: c.line),
  );
}
