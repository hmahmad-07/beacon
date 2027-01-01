import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_phoenix/flutter_phoenix.dart';
import 'package:provider/provider.dart';

import '../../core/controllers/auth_controller.dart';
import '../../core/controllers/parc_session.dart';
import '../../core/extensions/routes.dart';
import '../../core/services/push_service.dart';
import 'auth/login_view.dart';
import 'dashboard/home_view.dart';
import 'splash_view.dart';

/// Where the app goes once the splash (and, on first run, onboarding) is
/// done: straight into the home screen when a login is saved, otherwise to
/// sign-in.
Future<void> continueStartup(BuildContext context) async {
  final session = context.read<ParcSession>();
  await session.restore();
  // Home asks by itself; someone who still has to sign in is asked here.
  if (!session.isSignedIn) unawaited(PushService.askAtFirst());
  AppRoutes.pushAndRemoveAll(session.isSignedIn ? const HomeView() : const LoginView());
}

/// Signs out and starts the app afresh, without anything of the person.
Future<void> leaveApp(BuildContext context) async {
  await context.read<AuthController>().logout(context.read<ParcSession>());
  if (!context.mounted) return;
  await Phoenix.rebirth(context);
  if (context.mounted) AppRoutes.pushAndRemoveAll(const SplashView());
}
