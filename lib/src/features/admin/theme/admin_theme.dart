import 'package:flutter/material.dart';
import '../../../theme/app_design_system.dart';

abstract final class AdminColors {
  static const surface = Color(0xFF171B24);
  static const panelMuted = Color(0xFF0F131A);
  static const borderSoft = Color(0xFF242C38);
  static const textMuted = Color(0xFFB8C0CF);
  static const textPrimary = Color(0xFFF3F6FB);
  static const textAccent = Color(0xFFFFD166);
  static const inputFill = Color(0xFF131922);
  static const inputBorder = Color(0xFF303949);
}

ThemeData buildAdminTheme(ThemeData base) => base.copyWith(
  scaffoldBackgroundColor: AdminColors.panelMuted,
  textTheme: base.textTheme.apply(
    bodyColor: AdminColors.textPrimary,
    displayColor: AdminColors.textPrimary,
  ),
  appBarTheme: base.appBarTheme.copyWith(
    backgroundColor: AdminColors.panelMuted,
    foregroundColor: AdminColors.textPrimary,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AdminColors.inputFill,
    labelStyle: const TextStyle(
      color: AdminColors.textMuted,
      fontWeight: FontWeight.w600,
    ),
    hintStyle: const TextStyle(color: Color(0xFF8D98AA)),
    floatingLabelStyle: const TextStyle(
      color: AppDesignSystem.primary,
      fontWeight: FontWeight.w700,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AdminColors.inputBorder, width: 0.7),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xFF7DA2FF), width: 0.9),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Colors.redAccent, width: 0.8),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Colors.redAccent, width: 0.9),
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AdminColors.inputBorder, width: 0.7),
    ),
  ),
  listTileTheme: const ListTileThemeData(
    textColor: AdminColors.textPrimary,
    iconColor: AppDesignSystem.primary,
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: AdminColors.textPrimary,
      side: const BorderSide(color: AdminColors.inputBorder, width: 0.7),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: Color(0xFFF2C14E),
      foregroundColor: const Color(0xFF151515),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AdminColors.textAccent,
    ),
  ),
  popupMenuTheme: const PopupMenuThemeData(
    color: AdminColors.inputFill,
    textStyle: TextStyle(
      color: AdminColors.textPrimary,
      fontWeight: FontWeight.w600,
    ),
  ),
  iconTheme: const IconThemeData(color: AppDesignSystem.primary),
  checkboxTheme: CheckboxThemeData(
    fillColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return AppDesignSystem.primary;
      return Colors.transparent;
    }),
    checkColor: WidgetStateProperty.all(const Color(0xFF151515)),
    side: const BorderSide(color: AdminColors.inputBorder, width: 0.9),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
  ),
  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return AppDesignSystem.primary;
      return AdminColors.textMuted;
    }),
    trackColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
          return const Color(0xFF7DA2FF).withValues(alpha: 0.3);
      }
      return AdminColors.inputBorder.withValues(alpha: 0.4);
    }),
  ),
  dividerTheme: const DividerThemeData(
    color: AdminColors.inputBorder,
    thickness: 0.25,
  ),
  chipTheme: ChipThemeData(
    backgroundColor: AdminColors.inputFill,
    labelStyle: const TextStyle(color: AdminColors.textPrimary),
    side: const BorderSide(color: AdminColors.inputBorder, width: 0.6),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  ),
  snackBarTheme: const SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
  ),
  tooltipTheme: TooltipThemeData(
    decoration: BoxDecoration(
      color: AdminColors.inputFill,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AdminColors.inputBorder, width: 0.6),
    ),
    textStyle: const TextStyle(color: AdminColors.textPrimary, fontSize: 12),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: AdminColors.panelMuted,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    titleTextStyle: const TextStyle(
      color: AdminColors.textPrimary,
      fontSize: 18,
      fontWeight: FontWeight.w700,
    ),
    contentTextStyle: const TextStyle(
      color: AdminColors.textMuted,
      fontSize: 14,
    ),
  ),
  segmentedButtonTheme: SegmentedButtonThemeData(
    style: ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppDesignSystem.primary.withValues(alpha: 0.15);
        }
        return Colors.transparent;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppDesignSystem.primary;
        return AdminColors.textMuted;
      }),
      side: WidgetStateProperty.all(
        const BorderSide(color: AdminColors.inputBorder, width: 0.6),
      ),
    ),
  ),
  dropdownMenuTheme: DropdownMenuThemeData(
    menuStyle: MenuStyle(
      backgroundColor: WidgetStateProperty.all(AdminColors.inputFill),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AdminColors.inputBorder, width: 0.6),
        ),
      ),
    ),
  ),
);
