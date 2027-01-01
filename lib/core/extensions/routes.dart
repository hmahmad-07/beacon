// ignore_for_file: file_names

import 'package:flutter/cupertino.dart';

import '../../ui/parc/motion.dart';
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
      FadePageRoute(builder: (_) => page),
    );
  }

  static Future<dynamic>? pushAndRemoveUntil(Widget page) {
    return navigatorKey.currentState?.pushAndRemoveUntil(
      FadePageRoute(builder: (_) => page),
      (Route<dynamic> route) => route.isFirst,
    );
  }

  static Future<dynamic>? pushAndRemoveAll(Widget page) {
    return navigatorKey.currentState?.pushAndRemoveUntil(
      FadePageRoute(builder: (_) => page),
      (Route<dynamic> route) => false,
    );
  }

  /// Goes back as the phone's own gesture does: a page may ask first.
  static void back() => navigatorKey.currentState?.maybePop();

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

/// A page that draws behind the status and gesture bars and puts its own
/// content in a [SafeArea]. Every other page has the app bar (`CustomAppBar`),
/// which covers the status bar, and [ScalePageRoute] keeps it off the bottom.
abstract interface class EdgeToEdge {}

/// The app's cream curves behind every page, and the SafeArea around it.
Widget _placed(Widget page) => CreamBackdrop(
  child: page is EdgeToEdge ? page : SafeArea(top: false, child: page),
);

/// Every page comes in as on an iPhone: from the right, and a swipe from the
/// left edge goes back.
class ScalePageRoute<T> extends CupertinoPageRoute<T> {
  ScalePageRoute({required WidgetBuilder builder})
    : super(builder: (context) => _placed(builder(context)));
}

/// For pages that take the place of the last one (splash, sign-in, Home).
class FadePageRoute<T> extends PageRouteBuilder<T> {
  FadePageRoute({required WidgetBuilder builder})
    : super(
        pageBuilder: (context, _, _) => _placed(builder(context)),
        transitionDuration: Motion.page,
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      );
}
