import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/controllers/parc_session.dart';
import '../../core/extensions/routes.dart';
import '../../core/services/push_service.dart';
import 'auth/login_view.dart';
import 'dashboard/home_view.dart';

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
