import 'dart:async';
import 'dart:developer';

import 'package:app_update_kit/app_update_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../ui/parc/cupertino.dart';
import '../extensions/routes.dart';

/// Brings a new version of the app to the phone by itself.
///
/// Android: Google Play downloads it in the background while the app is used;
/// then it is put in place when the app is restarted, or as soon as it is left.
/// iPhone: Apple lets no app update itself, so its page in the App Store opens
/// over the app, one tap from the update.
class UpdateService {
  UpdateService({AppUpdateKit? kit, TargetPlatform? platform})
    : _platform = platform ?? defaultTargetPlatform,
      kit =
          kit ??
          AppUpdateKit(
            // An update that waits this long has to be done before going on.
            config: const AppUpdateConfig(forceAfterStalenessDays: 30),
            onError: (e, _) => log('Update: $e'),
          );

  final AppUpdateKit kit;
  final TargetPlatform _platform;

  /// Switched off in tests and on the web.
  static bool enabled = !kIsWeb;

  static const _askedKey = 'update_asked_at';

  /// Someone who said "Later" is asked again the next day.
  static const _pause = Duration(hours: 20);

  bool _busy = false, _ready = false;
  DateTime? _checkedAt;

  /// When the app opens and when it comes back to the front.
  Future<void> check({DateTime? now}) async {
    final at = now ?? DateTime.now();
    final last = _checkedAt;
    if (!enabled || _busy || (last != null && at.difference(last).inMinutes < 30)) return;
    _busy = true;
    _checkedAt = at;
    try {
      final found = await kit.checkForUpdate();
      if (found.downloadedUpdatePending) {
        await _finish(must: found.isForce);
      } else if (found.updateAvailable) {
        final store = await SharedPreferences.getInstance();
        final asked = DateTime.fromMillisecondsSinceEpoch(store.getInt(_askedKey) ?? 0);
        if (!found.isForce && at.difference(asked) < _pause) return;
        await store.setInt(_askedKey, at.millisecondsSinceEpoch);
        await _start(found);
      }
    } catch (e) {
      // E.g. an app that was not installed from the store: it goes on as it is.
      log('Update: $e');
    } finally {
      _busy = false;
    }
  }

  Future<void> _start(UpdateCheckResult found) async {
    final context = AppRoutes.navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    // Google Play asks with its own sheet; on an iPhone the app has to ask.
    if (_platform == TargetPlatform.iOS) {
      final yes = await askYes(
        context,
        title: 'A new version is ready',
        message: 'Update PARC to get the latest features and fixes.',
        yes: 'Update',
        no: 'Later',
      );
      if (!yes) return;
    }
    final strategy = kit.strategyFor(found);
    final answer = await kit.startUpdate(found);
    if (answer == UpdateFlowResult.accepted && strategy == UpdateStrategy.flexibleInApp) {
      kit.progress.addListener(_onProgress);
    }
  }

  void _onProgress() {
    final status = kit.progress.value?.status;
    if (status == FlexibleUpdateStatus.downloaded) {
      kit.progress.removeListener(_onProgress);
      unawaited(_finish(must: false));
    } else if (status == FlexibleUpdateStatus.failed || status == FlexibleUpdateStatus.canceled) {
      kit.progress.removeListener(_onProgress);
    }
  }

  Future<void> _finish({required bool must}) async {
    _ready = true;
    final context = AppRoutes.navigatorKey.currentContext;
    if (must || context == null || !context.mounted) return _install();
    final yes = await askYes(
      context,
      title: 'The update is ready',
      message: 'PARC restarts for a moment. With "Later" it is done when you leave the app.',
      yes: 'Restart',
      no: 'Later',
    );
    if (yes) await _install();
  }

  /// The app was left: a downloaded update is put in place now, unseen.
  void left() {
    if (_ready) unawaited(_install());
  }

  Future<void> _install() async {
    _ready = false;
    try {
      await kit.completeFlexibleUpdate();
    } catch (e) {
      log('Update: $e');
    }
  }

  void dispose() => kit.progress.removeListener(_onProgress);
}
