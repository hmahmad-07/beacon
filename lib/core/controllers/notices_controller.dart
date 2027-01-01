import 'dart:async';

import 'package:flutter/foundation.dart';

import '../network/parc_api.dart';
import '../services/push_service.dart';
import '../network/api_paths.dart';

/// How many notifications are unread (the bell), and whether this phone
/// rings. The list itself is loaded by the notifications page.
class NoticesController extends ChangeNotifier {
  int unread = 0;
  PushState phone = PushState.on;

  /// Goes up when a notification arrives while the app is open.
  final ValueNotifier<int> arrivals = ValueNotifier(0);

  /// [ask]: when the phone does not allow notifications, its question comes again.
  Future<void> refresh({bool ask = false}) async {
    phone = await PushService.state();
    if (ask && phone == PushState.notAllowed) phone = await PushService.ask();
    try {
      unread = (await ParcApi.get(ApiPath.unread)).i('unread');
      _onIcon();
    } on ParcError {
      // Keep the last number.
    }
    notifyListeners();
  }

  /// The number on the app icon.
  void _onIcon() => unawaited(PushService.badge(unread));

  void arrived() {
    unread++;
    _onIcon();
    arrivals.value++;
    notifyListeners();
  }

  void setUnread(int value) {
    unread = value;
    _onIcon();
    notifyListeners();
  }

  Future<void> read(int id) async {
    unawaited(PushService.clear(id));
    try {
      setUnread((await ParcApi.post(ApiPath.markRead, {'id': id})).i('unread'));
    } on ParcError {
      // It stays unread until the next time.
    }
  }

  /// Every notification of this person, not only those on screen.
  Future<ParcError?> readAll() async {
    try {
      setUnread((await ParcApi.post(ApiPath.markRead, {})).i('unread'));
      return null;
    } on ParcError catch (e) {
      return e;
    }
  }

  /// Removes one notification from this person's list.
  Future<ParcError?> remove(int id) async {
    unawaited(PushService.clear(id));
    try {
      setUnread((await ParcApi.delete(ApiPath.notification(id))).i('unread'));
      return null;
    } on ParcError catch (e) {
      return e;
    }
  }

  /// "Allow" on the notifications page.
  Future<void> allow() async {
    phone = await PushService.allow();
    _onIcon();
    notifyListeners();
  }

  @override
  void dispose() {
    arrivals.dispose();
    super.dispose();
  }
}
