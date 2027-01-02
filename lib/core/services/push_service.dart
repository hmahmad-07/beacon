import 'dart:async';
import 'dart:developer';

import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../network/parc_api.dart';
import '../network/api_paths.dart';

/// Whether this phone may ring for the app.
enum PushState { on, notAllowed }

/// Notifications on the phone, through Firebase. The phone shows them itself
/// while the app is in the background or closed; while it is open, [start]'s
/// onArrived gets them. Android and iPhone only.
class PushService {
  PushService._();

  /// The web build runs without Firebase messaging.
  static bool enabled = !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || _isIPhone);

  /// Set by tests, which have no phone.
  @visibleForTesting
  static PushState? testState;

  /// What the user answers to [ask] in a test.
  @visibleForTesting
  static PushState testAnswer = PushState.on;

  static const _phone = MethodChannel('parc/notices'); // MainActivity.kt
  static final List<StreamSubscription<Object?>> _listening = [];

  static bool get _isIPhone => defaultTargetPlatform == TargetPlatform.iOS;

  /// The number on the app icon. Android: AppBadge.kt, which also takes it from
  /// a notification that arrives while the app is closed.
  static Future<void> badge(int unread) async {
    if (!enabled) return;
    try {
      _isIPhone ? await AppBadgePlus.updateBadge(unread) : await _phone.invokeMethod<void>('badge', unread);
      if (unread == 0) await clear();
    } catch (e) {
      log('App icon number: $e');
    }
  }

  /// Takes one notification, or all, out of the phone's own list once it was seen in the app.
  static Future<void> clear([int? id]) async {
    if (!enabled || _isIPhone) return;
    try {
      await _phone.invokeMethod<void>('clear', id);
    } catch (e) {
      log('Phone notifications: $e');
    }
  }

  /// The phone's permission question when the app is opened for the first time,
  /// before signing in. [start] asks it again each time the app opens without it.
  static Future<void> askAtFirst() async {
    if (!enabled) return;
    try {
      if (!await _allowed()) await _request();
    } catch (e) {
      log('Phone notifications: $e');
    }
  }

  /// After signing in and when the app opens. Asks for the permission when it
  /// is missing; a phone that was refused for good no longer shows the question.
  static Future<void> start({
    required void Function(Map<String, dynamic> data, String title, String body) onArrived,
    required void Function(Map<String, dynamic> data) onOpened,
  }) async {
    if (!enabled) return;
    try {
      _stopListening();
      final messaging = FirebaseMessaging.instance;
      _listening
        ..add(
          FirebaseMessaging.onMessage.listen(
            (m) => onArrived(m.data, m.notification?.title ?? '', m.notification?.body ?? ''),
          ),
        )
        ..add(FirebaseMessaging.onMessageOpenedApp.listen((m) => onOpened(m.data)))
        ..add(messaging.onTokenRefresh.listen(_register));

      // The app was closed and a tap on a notification opened it.
      final opener = await messaging.getInitialMessage();
      if (opener != null) onOpened(opener.data);

      if (!await _allowed()) await _request();
      await _connect();
    } catch (e) {
      // E.g. a phone without Google Play services: the list in the app still works.
      log('Phone notifications: $e');
    }
  }

  /// The phone's own permission question. False when it was not allowed.
  static Future<bool> _request() async {
    if (_isIPhone) await FirebaseMessaging.instance.requestPermission();
    if (!_isIPhone) await Permission.notification.request();
    return _allowed();
  }

  static Future<bool> _allowed() async {
    if (!_isIPhone) return Permission.notification.isGranted;
    final status = (await FirebaseMessaging.instance.getNotificationSettings()).authorizationStatus;
    return status == AuthorizationStatus.authorized || status == AuthorizationStatus.provisional;
  }

  /// The phone's model and whether its home screen takes the number, for the server's
  /// test ("parcfield push_test"). Never shown in the app.
  static Future<String?> _about() async {
    if (_isIPhone) return null;
    try {
      return await _phone.invokeMethod<String>('about');
    } catch (e) {
      log('About this phone: $e');
      return null;
    }
  }

  /// Gives this phone's address to the server.
  static Future<void> _connect() async {
    final messaging = FirebaseMessaging.instance;
    if (_isIPhone && await messaging.getAPNSToken() == null) return;
    final token = await messaging.getToken();
    if (token != null) await _register(token);
  }

  static Future<void> _register(String token) async {
    if (ParcApi.token.isEmpty) return;
    try {
      await ParcApi.post(ApiPath.phone, {
        'token': token,
        'platform': _isIPhone ? 'ios' : 'android',
        'about': ?await _about(),
      });
    } on ParcError catch (e) {
      log('Phone notifications: $e');
    }
  }

  static Future<PushState> state() async {
    if (testState != null) return testState!;
    if (!enabled) return PushState.on;
    try {
      return await _allowed() ? PushState.on : PushState.notAllowed;
    } catch (_) {
      return PushState.on;
    }
  }

  /// The phone's question again, when the notifications page opens without the
  /// permission. Nothing else happens when the phone no longer asks.
  static Future<PushState> ask() async {
    if (testState != null) return testState = testAnswer;
    if (!enabled) return PushState.on;
    try {
      if (await _request()) await _connect();
    } catch (e) {
      log('Phone notifications: $e');
    }
    return state();
  }

  /// Asks for the permission when it is missing. After repeated "Don't allow"
  /// the phone no longer shows its question, so its settings page opens.
  static Future<PushState> allow() async {
    if (testState != null) return testState = PushState.on;
    if (!enabled) return PushState.on;
    try {
      if (!await _allowed()) {
        final waited = Stopwatch()..start();
        final allowed = await _request();
        // An answer without a question on screen comes back at once.
        if (!allowed && waited.elapsedMilliseconds < 500) await openAppSettings();
      }
      await _connect();
    } catch (e) {
      log('Phone notifications: $e');
    }
    return state();
  }

  /// On sign-out: this phone gets no more notifications, even when the server
  /// could not be told. The next person is asked again.
  static Future<void> stop() async {
    if (!enabled) return;
    _stopListening();
    unawaited(badge(0));
    try {
      await FirebaseMessaging.instance.deleteToken().timeout(const Duration(seconds: 4));
    } catch (e) {
      log('Phone notifications: $e');
    }
  }

  static void _stopListening() {
    for (final l in _listening) {
      unawaited(l.cancel());
    }
    _listening.clear();
  }
}
