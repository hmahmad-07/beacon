// ignore_for_file: file_names

import 'package:flutter/material.dart';

import '../../ui/parc/widgets.dart';

class AppRoutes {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static Future<dynamic>? push(Widget page) {
    return navigatorKey.currentState?.push(
      ScalePageRoute(builder: (_) => page),
    );
  }

  static Future<dynamic>? pushReplacement(Widget page) {
    return navigatorKey.currentState?.pushReplacement(
      ScalePageRoute(builder: (_) => page),
    );
  }

  static Future<dynamic>? pushAndRemoveUntil(Widget page) {
    return navigatorKey.currentState?.pushAndRemoveUntil(
      ScalePageRoute(builder: (_) => page),
      (Route<dynamic> route) => route.isFirst,
    );
  }

  static Future<dynamic>? pushAndRemoveAll(Widget page) {
    return navigatorKey.currentState?.pushAndRemoveUntil(
      ScalePageRoute(builder: (_) => page),
      (Route<dynamic> route) => false,
    );
  }

  /// Closes the top page, sheet or dialog, handing [result] to its opener.
  static void pop<T extends Object?>([T? result]) {
    return navigatorKey.currentState?.pop<T>(result);
  }
}

extension NavigationExtension on BuildContext {
  Future<dynamic>? push(Widget page) => AppRoutes.push(page);

  Future<dynamic>? pushReplacement(Widget page) =>
      AppRoutes.pushReplacement(page);

  Future<dynamic>? pushAndRemoveUntil(Widget page) =>
      AppRoutes.pushAndRemoveUntil(page);

  Future<dynamic>? pushAndRemoveAll(Widget page) =>
      AppRoutes.pushAndRemoveAll(page);

  void pop() => AppRoutes.pop();
}

/// A page that draws behind the status and gesture bars (a dark header, the
/// bottom navigation) and puts its own content in a [SafeArea]. Every other
/// page is placed inside one by [ScalePageRoute].
abstract interface class EdgeToEdge {}

class ScalePageRoute<T> extends PageRouteBuilder<T> {
  final WidgetBuilder builder;

  ScalePageRoute({required this.builder})
    : super(
        // The app's cream curves behind every page, and SafeArea around it.
        pageBuilder: (context, animation, secondaryAnimation) {
          final page = builder(context);
          return CreamBackdrop(
            child: page is EdgeToEdge ? page : SafeArea(child: page),
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      );
}
