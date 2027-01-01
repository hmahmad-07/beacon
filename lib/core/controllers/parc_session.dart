import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/constants.dart';
import '../network/parc_api.dart';
import '../services/push_service.dart';
import '../utils/json_x.dart';
import '../utils/session_guard.dart';

/// Sign-in to the unified backend, which decides who may use this app (the
/// Super Admin, and people with the "PARC app" tick on the dashboard), who the
/// person is and what they may open.
class ParcSession extends ChangeNotifier {
  ParcSession() {
    ParcApi.onLoginEnded = SessionGuard.handleExpired;
  }

  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'parc_token', _meKey = 'parc_me';

  J _me = const J({});

  bool get isSignedIn => ParcApi.token.isNotEmpty;
  J get user => _me.j('user');
  bool get isAdmin => user.b('is_admin');
  bool canOpen(String app) => user.j('apps').b(app);

  /// HR, Sales or Inventory: the modules answered by the old admin server.
  bool get hasModules => const ['hr', 'sales', 'inventory'].any(canOpen);

  /// Choices for the filters.
  List<J> get sites => _me.l('sites');
  List<J> people(String app) => _me.j(app).l('people');

  /// Null when it worked, otherwise what went wrong.
  Future<ParcError?> signIn(String login, String password) async {
    try {
      final data = await ParcApi.post('/auth/login', {'login': login, 'password': password});
      ParcApi.token = data.s('token') ?? '';
      _show(J({'user': data.j('user').raw}));
      await _storage.write(key: _tokenKey, value: ParcApi.token);
      await _save();
      notifyListeners();
      await refresh();
      return null;
    } on ParcError catch (e) {
      return e;
    }
  }

  /// Reads the saved login when the app opens.
  Future<void> restore() async {
    try {
      ParcApi.token = await _storage.read(key: _tokenKey) ?? '';
      final saved = await _storage.read(key: _meKey);
      if (saved != null) _show(J.of(jsonDecode(saved)));
      await _dropOldLogin();
    } catch (e) {
      log('Saved PARC login could not be read: $e');
    }
    notifyListeners();
    if (isSignedIn) unawaited(refresh());
  }

  /// Latest access rights and filter choices. Keeps the saved ones offline.
  Future<void> refresh() async {
    try {
      _show(await ParcApi.get('/me'));
      await _save();
      notifyListeners();
    } on ParcError catch (e) {
      log('PARC profile: $e');
    }
  }

  /// The person's own phone, email, address and photo. Throws a [ParcError]
  /// when the server does not accept something.
  Future<void> updateProfile(Map<String, String> values, {Uint8List? photo, bool removePhoto = false}) async {
    final data = await ParcApi.postForm(
      '/profile',
      FormData.fromMap({
        ...values,
        if (photo != null) 'photo': MultipartFile.fromBytes(photo, filename: 'photo.jpg'),
        if (removePhoto) 'remove_photo': '1',
      }),
    );
    _show(J({..._me.raw, 'user': data.j('user').raw}));
    await _save();
    notifyListeners();
  }

  Future<void> signOut() async {
    if (isSignedIn) {
      unawaited(PushService.stop());
      try {
        await ParcApi.post('/auth/logout').timeout(const Duration(seconds: 4));
      } catch (_) {
        // Offline: the login is still removed from this phone.
      }
    }
    await _clear();
    notifyListeners();
  }

  void _show(J me) {
    _me = me;
    // The profile page and the HR, Sales and Inventory screens read these.
    Constants.id = '${user.i('id')}';
    Constants.code = user.s('code') ?? '';
    Constants.name = user.s('name') ?? '';
    Constants.type = user.s('role_label') ?? '';
    if (user.isEmpty) Constants.id = '';
  }

  /// Earlier versions kept a second login, of the admin server.
  Future<void> _dropOldLogin() async {
    for (final key in ['token', 'name', 'id', 'empCode', 'userType']) {
      await _storage.delete(key: key);
    }
  }

  Future<void> _save() => _storage.write(key: _meKey, value: jsonEncode(_me.raw));

  Future<void> _clear() async {
    ParcApi.token = '';
    _show(const J({}));
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _meKey);
  }
}
