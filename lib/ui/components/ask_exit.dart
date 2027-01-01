import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../parc/cupertino.dart';

/// Around the first page of the app: going back from it asks before PARC
/// closes. iPhones have no such way back, so nothing changes there.
class AskExit extends StatefulWidget {
  const AskExit({super.key, required this.child, this.onBack});

  final Widget child;

  /// Something on the page that closes first, e.g. the open drawer. True when it did.
  final bool Function()? onBack;

  @override
  State<AskExit> createState() => _AskExitState();
}

class _AskExitState extends State<AskExit> {
  bool _asking = false;

  Future<void> _back() async {
    if (_asking || (widget.onBack?.call() ?? false)) return;
    _asking = true;
    final yes = await askYes(
      context,
      title: 'Close PARC?',
      message: 'You stay signed in, and notifications still reach you.',
      yes: 'Close',
      danger: true,
    );
    _asking = false;
    if (yes) unawaited(SystemNavigator.pop());
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (gone, _) {
      if (!gone) unawaited(_back());
    },
    child: widget.child,
  );
}
