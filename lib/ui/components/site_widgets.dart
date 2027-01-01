import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../parc/cupertino.dart';
import '../view/startup_flow.dart';

export '../parc/loading.dart'
    show AppLoadingView, AppSpinner, FirstLoading, LoadingLine, PullRefresh;

Future<void> confirmLogout(BuildContext context) async {
  final confirmed = await askYes(
    context,
    title: 'Sign out?',
    message: 'You will need to sign in again to open your modules.',
    yes: 'Sign out',
    danger: true,
  );

  if (!confirmed || !context.mounted) return;
  await leaveApp(context);
}
