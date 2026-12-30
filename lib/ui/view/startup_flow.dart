import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/controllers/parc_session.dart';
import '../../core/extensions/routes.dart';
import 'auth/login_view.dart';
import 'dashboard/home_view.dart';

Future<void> continueStartup(BuildContext context) async {
  final session = context.read<ParcSession>();
  await session.restore();
  AppRoutes.pushAndRemoveAll(
    session.isSignedIn ? const HomeView() : const LoginView(),
  );
}
