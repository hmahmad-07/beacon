import 'package:dio/dio.dart';

import '../constants/constants.dart';
import 'api_client.dart';

/// What the ERP's API said went wrong, in words that can be shown.
class OfficeApiException implements Exception {
  const OfficeApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// One answer of the ERP's API, e.g. `hr_people.php`. Throws an
/// [OfficeApiException] for a failure of any kind.
Future<Map<String, dynamic>> officeGet(
  String file, [
  Map<String, dynamic> query = const {},
]) async {
  try {
    final response = await ApiClient.dio.get(
      '${Constants.baseUrl}$file',
      queryParameters: query,
      options: Options(
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${Constants.token}',
        },
      ),
    );
    final body = response.data;
    if (body is! Map) {
      throw const OfficeApiException('Unexpected response from the server.');
    }
    if ('${body['error'] ?? 0}' != '0') {
      throw OfficeApiException(_said(body) ?? 'Could not load this report.');
    }
    return Map<String, dynamic>.from(body);
  } on DioException catch (e) {
    throw OfficeApiException(
      _said(e.response?.data) ??
          switch (e.type) {
            DioExceptionType.connectionTimeout ||
            DioExceptionType.sendTimeout ||
            DioExceptionType.receiveTimeout ||
            DioExceptionType.connectionError =>
              'Could not reach the server. Check your connection and try again.',
            _ => 'Something went wrong while loading this report.',
          },
    );
  }
}

String? _said(Object? body) {
  final text = body is Map ? '${body['error_msg'] ?? ''}'.trim() : '';
  return text.isEmpty ? null : text;
}
