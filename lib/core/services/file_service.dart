import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import '../network/api_paths.dart';
import '../network/parc_api.dart';

/// Files of the unified backend: PDFs, Excel lists, photos and the files of
/// chats. Screens ask here and never talk to the server themselves.
abstract final class FileService {
  static const excel = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  /// Sent with a photo, film or voice note that only a signed-in person may see.
  static Map<String, String> get headers => ParcApi.authHeaders;

  static Future<Uint8List> get(String path, [Map<String, String> query = const {}]) => ParcApi.file(path, query);

  static Future<Uint8List> quotation(int id) => get(ApiPath.quotationPdf(id));

  /// A person's month, with the same filters as the page.
  static Future<Uint8List> personMonth(Object id, Map<String, String> query) => get(ApiPath.personReport(id), query);

  /// The address of a chat's file; [play] gives voice notes in a form iPhones know.
  static String chatFile(int id, {bool play = false}) =>
      '${ParcApi.baseUrl}${ApiPath.chatFile(id)}${play ? '?play=1' : ''}';

  /// What the server said went wrong, or null.
  static String? problem(Object? error) => error is ParcError ? error.message : null;

  /// Opens the phone's own sheet, where the file can be saved or sent on.
  static Future<void> share(Uint8List data, {required String name, String? type}) => SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(data, name: name, mimeType: type)],
      fileNameOverrides: [name],
    ),
  );
}
