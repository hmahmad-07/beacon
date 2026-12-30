// ignore_for_file: file_names

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The colours of the unified backend's dashboard (dashboard/static/app.css), so
/// every screen, old and new, looks like the dashboard.
class AppColor {
  static Color red = const Color(0xFFBE123C);
  static Color green = const Color(0xFF047857);
  static Color appLightColor = const Color(0xFFE7E4DC);
  static Color grey = const Color(0xFF64748B);
  static Color darkGrey = const Color(0xFF475569);
  static Color scaffold = const Color(0xFFF5F3EE);
  static Color appColor1 = const Color(0xFF141A28);
  static Color appColor2 = const Color(0xFFC8942A);
  static Color appDarkColor = const Color(0xFF0F172A);
  static Color black = const Color(0xFF111111);
  static Color white = const Color(0xFFFFFFFF);
  static Color transparent = Colors.transparent;

  static Color cc = const Color(0xFFD9541E);
  static Color paani = const Color(0xFF1C91B5);
  static Color rth = const Color(0xFFE0115F);
  static Color aa = const Color(0xFFB9732F);
  static Color ss = const Color(0xffF88416);
  static Color opd = const Color.fromARGB(255, 39, 111, 219);
  static Color amtax = const Color(0xff1E2A3A);
  static Color inventory = const Color(0xff164FA3);

  static void swapColors() {
    final tempWhite = white;
    white = black;
    black = tempWhite;

    final tempLight = appLightColor;
    appLightColor = darkGrey;
    darkGrey = tempLight;
  }
}

class ThemeManager with ChangeNotifier {
  bool _isSwapped = false;

  bool get isSwapped => _isSwapped;

  void toggleTheme() {
    _isSwapped = !_isSwapped;
    AppColor.swapColors();
    notifyListeners();
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    fontFamily: 'PlusJakartaSans',

    // Looks and moves like an iPhone app on every phone: iOS scrolling and
    // text editing, a soft grey instead of Material's ripple.
    platform: TargetPlatform.iOS,
    splashFactory: NoSplash.splashFactory,
    highlightColor: const Color(0x0F0F172A),
    cupertinoOverrideTheme: const NoDefaultCupertinoThemeData(
      brightness: Brightness.light,
      primaryColor: Color(0xFFC8942A),
      textTheme: CupertinoTextThemeData(
        primaryColor: Color(0xFFC8942A),
        textStyle: TextStyle(
          inherit: false,
          fontFamily: 'PlusJakartaSans',
          fontSize: 17,
          color: Color(0xFF0F172A),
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
      primary: AppColor.appColor1,
      onPrimary: AppColor.white,
      secondary: AppColor.appColor2,
      onSecondary: AppColor.white,
      error: AppColor.red,
      onError: AppColor.white,
      surface: AppColor.white,
      onSurface: AppColor.black,
      surfaceContainerHighest: AppColor.appLightColor,
      outline: AppColor.grey,
      shadow: AppColor.black,
    ),
    scaffoldBackgroundColor: AppColor.scaffold,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColor.white,
      foregroundColor: AppColor.appDarkColor,
      surfaceTintColor: AppColor.transparent,
      shadowColor: AppColor.appLightColor,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColor.appDarkColor,
        fontFamily: 'PlusJakartaSans',
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      iconTheme: IconThemeData(color: AppColor.appDarkColor),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColor.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColor.appColor1,
        foregroundColor: AppColor.white,
        disabledBackgroundColor: AppColor.appLightColor,
        disabledForegroundColor: AppColor.grey,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColor.appColor1,
        side: BorderSide(color: AppColor.appColor1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColor.appColor1),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColor.appColor1,
      foregroundColor: AppColor.white,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColor.white,
      hintStyle: TextStyle(color: AppColor.grey),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.appLightColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.appColor1, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.red),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColor.white,
      elevation: 2,
      shadowColor: AppColor.black.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(color: AppColor.appLightColor, thickness: 1),
    iconTheme: IconThemeData(color: AppColor.appDarkColor),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColor.white,
      selectedItemColor: AppColor.appColor1,
      unselectedItemColor: AppColor.grey,
      elevation: 8,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: 0,
      backgroundColor: AppColor.white,
      surfaceTintColor: Colors.transparent,
      shadowColor: AppColor.black.withValues(alpha: 0.06),
      indicatorColor: AppColor.appColor1.withValues(alpha: 0.14),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? AppColor.appColor1 : AppColor.grey,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 24,
          color: selected ? AppColor.appColor1 : AppColor.grey,
        );
      }),
    ),
    textTheme: TextTheme(
      displayLarge: TextStyle(
        color: AppColor.appDarkColor,
        fontWeight: FontWeight.w800,
      ),
      displayMedium: TextStyle(
        color: AppColor.appDarkColor,
        fontWeight: FontWeight.w700,
      ),
      headlineLarge: TextStyle(
        color: AppColor.appDarkColor,
        fontWeight: FontWeight.w700,
      ),
      headlineMedium: TextStyle(
        color: AppColor.appDarkColor,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: TextStyle(color: AppColor.black, fontWeight: FontWeight.w600),
      titleMedium: TextStyle(
        color: AppColor.black,
        fontWeight: FontWeight.w500,
      ),
      bodyLarge: TextStyle(color: AppColor.black),
      bodyMedium: TextStyle(color: AppColor.darkGrey),
      bodySmall: TextStyle(color: AppColor.grey),
      labelLarge: TextStyle(color: AppColor.white, fontWeight: FontWeight.w600),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColor.appLightColor,
      selectedColor: AppColor.appColor1,
      labelStyle: TextStyle(
        fontFamily: 'PlusJakartaSans',
        color: AppColor.black,
      ),
      side: BorderSide(color: AppColor.appLightColor),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColor.appDarkColor,
      contentTextStyle: TextStyle(
        fontFamily: 'PlusJakartaSans',
        color: AppColor.white,
      ),
      actionTextColor: AppColor.appColor2,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppColor.appColor1,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColor.appColor1
            : AppColor.grey,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColor.appColor1.withValues(alpha: 0.4)
            : AppColor.appLightColor,
      ),
    ),
  );
}
