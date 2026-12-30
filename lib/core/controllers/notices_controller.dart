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

  Future<void> refresh() async {
    phone = await PushService.state();
    try {
      unread = (await ParcApi.get('/notifications/count')).i('unread');
    } on ParcError {
      // Keep the last number.
    }
    notifyListeners();
  }

  void arrived() {
    unread++;
    arrivals.value++;
    notifyListeners();
  }

  void setUnread(int value) {
    unread = value;
    notifyListeners();
  }

  Future<void> read([int? id]) async {
    try {
      setUnread((await ParcApi.post('/notifications/read', id == null ? {} : {'id': id})).i('unread'));
    } on ParcError {
      // It stays unread until the next time.
    }
  }

  /// Removes one notification from this person's list, or every one.
  Future<ParcError?> remove([int? id]) async {
    try {
      setUnread((await ParcApi.delete(id == null ? '/notifications' : '/notifications/$id')).i('unread'));
      return null;
    } on ParcError catch (e) {
      return e;
    }
  }

  /// The one switch, and "Allow" when the phone does not let the app ring.
  Future<void> ring(bool on) async {
    phone = on ? await PushService.turnOn() : await PushService.turnOff();
    notifyListeners();
  }

  @override
  void dispose() {
    arrivals.dispose();
    super.dispose();
  }
}
