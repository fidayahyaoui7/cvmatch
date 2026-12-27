import 'package:flutter/material.dart';

const brandStart = Color(0xFF5B21E6); // violet profond
const brandEnd = Color(0xFF9B6BFF); // lavande
const brandGradient = LinearGradient(
  colors: [brandStart, brandEnd],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(
    seedColor: brandStart,
    brightness: brightness,
  );
  final scheme = dark
      ? base
      : base.copyWith(primary: brandStart, onPrimary: Colors.white);
  final background = dark ? const Color(0xFF12101C) : const Color(0xFFF8F6FF);
  final surface = dark ? const Color(0xFF1D1A2B) : Colors.white;
  final radius = BorderRadius.circular(14);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: dark ? 0 : 3,
      shadowColor: brandStart.withValues(alpha: 0.12),
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.only(bottom: 14),
      color: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    tabBarTheme: TabBarThemeData(
      indicatorSize: TabBarIndicatorSize.label,
      indicatorColor: scheme.primary,
      labelColor: scheme.primary,
      unselectedLabelColor: scheme.onSurfaceVariant,
      labelStyle: const TextStyle(fontWeight: FontWeight.w700),
      dividerColor: Colors.transparent,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.primary.withValues(alpha: 0.07),
      selectedColor: scheme.primary.withValues(alpha: 0.18),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: surface),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.45)),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.primary.withValues(alpha: 0.06),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
  );
}

/// Couleurs de statut, toujours accompagnees d'un texte ou d'une icone.
Color goodColor(BuildContext c) => Theme.of(c).brightness == Brightness.dark
    ? const Color(0xFF4ADE9E)
    : const Color(0xFF0F8A5F);
Color warnColor(BuildContext c) => Theme.of(c).brightness == Brightness.dark
    ? const Color(0xFFFBBF5A)
    : const Color(0xFFB45309);
Color badColor(BuildContext c) => Theme.of(c).brightness == Brightness.dark
    ? const Color(0xFFFF8095)
    : const Color(0xFFC2334D);

Color scoreColor(BuildContext c, double s) =>
    s >= 75 ? goodColor(c) : (s >= 50 ? warnColor(c) : badColor(c));

String scoreLabel(double s) => s >= 75
    ? 'Excellente correspondance'
    : (s >= 50 ? 'Bonne base, à renforcer' : 'Écart important');

String capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// Date du serveur (UTC) -> "26/12/2026" en heure locale.
String formatDay(String iso) {
  final hasZone = iso.endsWith('Z') || iso.contains('+');
  final d = DateTime.tryParse(hasZone ? iso : '${iso}Z')?.toLocal();
  if (d == null) return iso;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year}';
}
