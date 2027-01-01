import 'package:flutter/foundation.dart';

import '../network/api_paths.dart';
import '../network/parc_api.dart';
import '../utils/json_x.dart';

/// One chat: its messages, the newest first, page by page backwards.
class ChatController extends ChangeNotifier {
  ChatController(this.id);

  final int id;

  List<J> rows = const [];
  J? chat;
  J number = const J({});
  ParcError? error;
  int _page = 0, _pages = 1;
  bool busy = false, _gone = false;

  bool get hasMore => _page < _pages;

  /// The next older page; the first time, the newest one.
  Future<void> more() async {
    if (busy || !hasMore) return;
    busy = true;
    error = null;
    _tell();
    try {
      _take(await ParcApi.get(ApiPath.chat(id), {'page': '${_page + 1}'}), older: true);
    } on ParcError catch (e) {
      error = e;
    }
    busy = false;
    _tell();
  }

  /// New messages while the chat is open.
  Future<void> refresh() async {
    if (busy || _page == 0) return;
    try {
      _take(await ParcApi.get(ApiPath.chat(id), {'page': '1'}), older: false);
      _tell();
    } on ParcError {
      // The chat stays as it is until the next time.
    }
  }

  void _take(J d, {required bool older}) {
    final fresh = d.l('rows').reversed.toList(), known = {for (final m in fresh) m.i('id')};
    final others = [
      for (final m in rows)
        if (!known.contains(m.i('id'))) m,
    ];
    rows = older ? [...others, ...fresh] : [...fresh, ...others];
    chat = d.j('chat');
    number = d.j('number');
    _pages = d.i('pages');
    if (older) _page++;
  }

  void _tell() {
    if (!_gone) notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }
}
