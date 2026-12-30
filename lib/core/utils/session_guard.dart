import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../extensions/routes.dart';

/// Handles the case where the server rejects the signed-in user's token.
/// It shows one "Session expired" dialog, then signs the user out, which
/// takes them to the login screen.
class SessionGuard {
  SessionGuard._();

  static bool _active = false;

  static Future<void> handleExpired() async {
    if (_active) return;

    final navigatorContext = AppRoutes.navigatorKey.currentContext;
    if (navigatorContext == null) return;

    _active = true;
    try {
      await showCupertinoDialog<void>(
        context: navigatorContext,
        builder: (_) => PopScope(
          canPop: false,
          child: CupertinoAlertDialog(
            title: const Text('Session expired'),
            content: const Text('Your login has ended. Please sign in again.'),
            actions: [
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () => AppRoutes.pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        ),
      );

      final context = AppRoutes.navigatorKey.currentContext;
      if (context != null && context.mounted) {
        await context.read<AuthController>().logout(context);
      }
    } finally {
      _active = false;
    }
  }
}
