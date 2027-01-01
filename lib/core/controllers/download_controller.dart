import 'package:flutter/foundation.dart';

import '../network/parc_api.dart';
import '../services/file_service.dart';

/// Gets one file from the server and hands it to the phone's share sheet.
class DownloadController extends ChangeNotifier {
  bool _busy = false, _gone = false;

  bool get busy => _busy;

  /// Null when it worked, otherwise a sentence for the person.
  Future<String?> share(String path, {required String name, String? type, Map<String, String> query = const {}}) async {
    if (_busy) return null;
    _set(true);
    try {
      await FileService.share(await FileService.get(path, query), name: name, type: type);
      return null;
    } on ParcError catch (e) {
      return e.message;
    } catch (_) {
      return 'The file could not be opened.';
    } finally {
      _set(false);
    }
  }

  void _set(bool busy) {
    _busy = busy;
    if (!_gone) notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }
}
