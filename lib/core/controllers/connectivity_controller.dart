import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

class ConnectivityController extends ChangeNotifier {
  ConnectivityController() {
    _init();
  }

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  Future<void> _init() async {
    try {
      final initial = await _connectivity.checkConnectivity();
      _applyResults(initial, notify: false);
      notifyListeners();
    } catch (_) {
      _isOnline = true;
      notifyListeners();
    }

    _subscription = _connectivity.onConnectivityChanged.listen(
      _applyResults,
      onError: (_) {
        _isOnline = true;
        notifyListeners();
      },
    );
  }

  bool _checking = false;
  bool get checking => _checking;

  /// "Try again" on the page without internet.
  Future<void> check() async {
    if (_checking) return;
    _checking = true;
    notifyListeners();
    // Long enough to be seen; the phone answers at once.
    final wait = Future<void>.delayed(const Duration(milliseconds: 600));
    try {
      _applyResults(await _connectivity.checkConnectivity(), notify: false);
    } catch (_) {
      _isOnline = true;
    }
    await wait;
    _checking = false;
    notifyListeners();
  }

  void _applyResults(List<ConnectivityResult> results, {bool notify = true}) {
    final next = _resultsIndicateConnection(results);
    if (next == _isOnline) {
      if (notify) notifyListeners();
      return;
    }
    _isOnline = next;
    if (notify) notifyListeners();
  }

  static bool _resultsIndicateConnection(List<ConnectivityResult> results) {
    if (results.isEmpty) return true;
    return results.any((r) => r != ConnectivityResult.none);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
