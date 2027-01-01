import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_sizes.dart';
import 'app_text.dart';

/// How the app's widgets look when a screen says nothing about it.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    fontFamily: AppText.font,

    // Looks and moves like an iPhone app on every phone: iOS scrolling and
    // text editing, a soft grey instead of Material's ripple.
    platform: TargetPlatform.iOS,
    splashFactory: NoSplash.splashFactory,
    highlightColor: AppColor.pressed,
    cupertinoOverrideTheme: const NoDefaultCupertinoThemeData(
      brightness: Brightness.light,
      primaryColor: AppColor.goldDeep,
      textTheme: CupertinoTextThemeData(
        primaryColor: AppColor.goldDeep,
        textStyle: TextStyle(
          inherit: false,
          fontFamily: AppText.font,
          fontSize: 17,
          color: AppColor.ink,
          decoration: TextDecoration.none,
        ),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      },
    ),
    colorScheme: ColorScheme(
      brightness: Brightness.light,
      primary: AppColor.night,
      onPrimary: AppColor.white,
      secondary: AppColor.goldDeep,
      onSecondary: AppColor.white,
      error: AppColor.bad,
      onError: AppColor.white,
      surface: AppColor.white,
      onSurface: AppColor.black,
      surfaceContainerHighest: AppColor.line,
      outline: AppColor.muted,
      shadow: AppColor.black,
    ),
    scaffoldBackgroundColor: AppColor.cream,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColor.white,
      foregroundColor: AppColor.ink,
      surfaceTintColor: AppColor.transparent,
      shadowColor: AppColor.line,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColor.ink,
        fontFamily: AppText.font,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      iconTheme: IconThemeData(color: AppColor.ink),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColor.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColor.night,
        foregroundColor: AppColor.white,
        disabledBackgroundColor: AppColor.line,
        disabledForegroundColor: AppColor.muted,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColor.night,
        side: BorderSide(color: AppColor.night),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: AppColor.night)),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColor.night,
      foregroundColor: AppColor.white,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColor.white,
      hintStyle: TextStyle(color: AppColor.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.night, width: AppSize.stroke),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.bad),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColor.white,
      elevation: 2,
      shadowColor: AppColor.black.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(color: AppColor.line, thickness: 1),
    iconTheme: IconThemeData(color: AppColor.ink),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColor.white,
      selectedItemColor: AppColor.night,
      unselectedItemColor: AppColor.muted,
      elevation: 8,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: 0,
      backgroundColor: AppColor.white,
      surfaceTintColor: AppColor.transparent,
      shadowColor: AppColor.black.withValues(alpha: 0.06),
      indicatorColor: AppColor.night.withValues(alpha: 0.14),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? AppColor.night : AppColor.muted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(size: 24, color: selected ? AppColor.night : AppColor.muted);
      }),
    ),
    textTheme: TextTheme(
      displayLarge: TextStyle(color: AppColor.ink, fontWeight: FontWeight.w800),
      displayMedium: TextStyle(color: AppColor.ink, fontWeight: FontWeight.w700),
      headlineLarge: TextStyle(color: AppColor.ink, fontWeight: FontWeight.w700),
      headlineMedium: TextStyle(color: AppColor.ink, fontWeight: FontWeight.w600),
      titleLarge: TextStyle(color: AppColor.black, fontWeight: FontWeight.w600),
      titleMedium: TextStyle(color: AppColor.black, fontWeight: FontWeight.w500),
      bodyLarge: TextStyle(color: AppColor.black),
      bodyMedium: TextStyle(color: AppColor.ink2),
      bodySmall: TextStyle(color: AppColor.muted),
      labelLarge: TextStyle(color: AppColor.white, fontWeight: FontWeight.w600),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColor.line,
      selectedColor: AppColor.night,
      labelStyle: TextStyle(fontFamily: AppText.font, color: AppColor.black),
      side: BorderSide(color: AppColor.line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColor.ink,
      contentTextStyle: TextStyle(fontFamily: AppText.font, color: AppColor.white),
      actionTextColor: AppColor.goldDeep,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: AppColor.night),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColor.night : AppColor.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColor.night.withValues(alpha: 0.4) : AppColor.line,
      ),
    ),
  );
}
