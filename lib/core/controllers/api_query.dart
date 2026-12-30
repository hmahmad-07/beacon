import 'dart:async';

import 'package:flutter/foundation.dart';

import '../network/parc_api.dart';
import '../utils/json_x.dart';

/// One screen's data from the unified backend: loading, error, filters and
/// "next page" of long lists.
class ApiQuery extends ChangeNotifier {
  ApiQuery(this.path, [Map<String, String> params = const {}]) : _params = {...params}, _first = {...params};

  final String path;
  final Map<String, String> _params;
  final Map<String, String> _first;

  J? data;
  List<J> rows = const [];
  ParcError? error;
  bool loading = false;
  bool loadingMore = false;
  int _page = 1;
  int _run = 0;
  DateTime? _loadedAt;
  Timer? _typing;
  bool _disposed = false;
  String? _shown;
  int _seen = 0, _batch = 0;
  DateTime _last = DateTime(0);

  /// Loading after a pull, which shows its own indicator.
  bool quiet = false;

  /// Changes when the list on screen is for other filters than before.
  int version = 0;

  /// Row [i]'s place among the rows that come on screen together, or null
  /// when it was there before.
  int? arrival(int i) {
    if (i < _seen) return null;
    final now = DateTime.now();
    if (now.difference(_last).inMilliseconds > 120) _batch = i;
    _last = now;
    _seen = i + 1;
    return i - _batch;
  }

  Map<String, String> get params => Map.unmodifiable(_params);
  String param(String key) => _params[key] ?? '';
  bool get hasMore => _page < (data?.i('pages') ?? 1);

  /// How many of [keys] differ from what the screen opened with.
  int changed(Iterable<String> keys) => keys.where((k) => param(k) != (_first[k] ?? '')).length;

  Future<void> load({bool quiet = false}) async {
    final run = ++_run;
    this.quiet = quiet;
    _typing?.cancel();
    loading = true;
    error = null;
    _tell();
    try {
      final result = await ParcApi.get(path, _params);
      if (run != _run) return; // a newer filter was chosen meanwhile
      data = result;
      final shown = '$_params';
      if (_shown != shown) {
        _shown = shown;
        _seen = 0;
        version++;
      }
      rows = result.l('rows');
      _page = 1;
      _loadedAt = DateTime.now();
    } on ParcError catch (e) {
      if (run != _run) return;
      error = e;
    }
    loading = false;
    loadingMore = false;
    _tell();
  }

  /// Changes filters and loads again.
  void set(Map<String, String> changes) {
    var different = false;
    changes.forEach((key, value) {
      if (param(key) != value) different = true;
      value.isEmpty ? _params.remove(key) : _params[key] = value;
    });
    if (different) load();
  }

  /// Changes one row on screen, or takes it away, without loading again.
  void change(int id, Map<String, Object?> values) {
    rows = [
      for (final r in rows) r.i('id') == id ? J({...r.raw, ...values}) : r,
    ];
    _tell();
  }

  void remove(int id) {
    rows = [
      for (final r in rows)
        if (r.i('id') != id) r,
    ];
    _tell();
  }

  /// Search box: waits until typing stops.
  void search(String text) {
    _typing?.cancel();
    _typing = Timer(const Duration(milliseconds: 450), () => set({'q': text.trim()}));
  }

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    final run = _run;
    loadingMore = true;
    _tell();
    try {
      final next = await ParcApi.get(path, {..._params, 'page': '${_page + 1}'});
      if (run != _run) return;
      rows = [...rows, ...next.l('rows')];
      _page++;
    } on ParcError catch (e) {
      if (run != _run) return;
      error = e;
    }
    loadingMore = false;
    _tell();
  }

  /// When a tab is opened again or the app comes back to the front.
  void refreshIfOld() {
    final at = _loadedAt;
    if (loading) return;
    if (at == null || DateTime.now().difference(at).inSeconds > 90) load();
  }

  void _tell() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _typing?.cancel();
    super.dispose();
  }
}
