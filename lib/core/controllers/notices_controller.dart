import 'dart:async';

import 'package:flutter/foundation.dart';

import '../network/parc_api.dart';
import '../services/push_service.dart';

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
      unread = (await ParcApi.get('/notifications/count')).i('unread');
      _onIcon();
    } on ParcError {
      // Keep the last number.
    }
    notifyListeners();
  }

  /// The number on the app icon; none while notifications are off for this phone.
  void _onIcon() => unawaited(PushService.badge(phone == PushState.off ? 0 : unread));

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
      setUnread((await ParcApi.post('/notifications/read', {'id': id})).i('unread'));
    } on ParcError {
      // It stays unread until the next time.
    }
  }

  /// Removes one notification from this person's list.
  Future<ParcError?> remove(int id) async {
    unawaited(PushService.clear(id));
    try {
      setUnread((await ParcApi.delete('/notifications/$id')).i('unread'));
      return null;
    } on ParcError catch (e) {
      return e;
    }
  }

  /// The one switch, and "Allow" when the phone does not let the app ring.
  Future<void> ring(bool on) async {
    phone = on ? await PushService.turnOn() : await PushService.turnOff();
    _onIcon();
    notifyListeners();
  }

  @override
  void dispose() {
    arrivals.dispose();
    super.dispose();
  }
}
