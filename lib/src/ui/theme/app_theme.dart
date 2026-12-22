import 'package:material_ui/material_ui.dart';

/// The app is always dark so nothing competes with the tiles.
abstract final class AppColors {
  static const background = Color(0xFF0F0F12);
  static const surface = Color(0xFF18181D);
  static const raised = Color(0xFF26262D);
  static const hairline = Color(0x14FFFFFF);
  static const text = Color(0xFFF3F1EC);
  static const muted = Color(0xFF9B98A3);
  static const star = Color(0xFFF5C451);
  static const emptyStar = Color(0x29FFFFFF);
}

/// Tabular figures keep counters from shifting as they change.
const numberFeatures = [FontFeature.tabularFigures()];

ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.text,
    onPrimary: AppColors.background,
    secondary: AppColors.text,
    onSecondary: AppColors.background,
    surface: AppColors.background,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerHighest: AppColors.raised,
    outline: AppColors.muted,
    outlineVariant: AppColors.hairline,
  );
  final base = ThemeData(colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: Color(0x40FFFFFF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.surface),
    popupMenuTheme: const PopupMenuThemeData(color: AppColors.raised),
  );
}
