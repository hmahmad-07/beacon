import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/constants.dart';
import '../utils/json_x.dart';

/// A failed request, with a sentence that can be shown to the user.
class ParcError implements Exception {
  const ParcError(this.code, this.message, [this.fields = const {}]);

  final String code;
  final String message;

  /// What is wrong with each field of a form.
  final Map<String, String> fields;

  bool get loginEnded => code == 'login_required';

  @override
  String toString() => message;
}

/// The unified backend's mobile API: sign-in to the app, FieldFlo, Al Azeem,
/// WhatsApp, people and admin lists. [ApiClient] serves the HR, Sales and
/// Inventory modules from the admin server.
class ParcApi {
  ParcApi._();

  /// On the same address as the HR, Sales and Inventory APIs; the web server
  /// passes /api/v1 on to the unified backend.
  static const baseUrl = String.fromEnvironment('PARC_API', defaultValue: '${Constants.baseUrl}api/v1');

  static String token = '';

  /// Called when the server no longer accepts the token.
  static VoidCallback? onLoginEnded;

  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 45),
      headers: {'Accept': 'application/json'},
    ),
  );

  static Map<String, String> get authHeaders => {if (token.isNotEmpty) 'Authorization': 'Bearer $token'};

  static Future<J> get(String path, [Map<String, String> query = const {}]) => _send(
    () => dio.get<dynamic>(
      path,
      queryParameters: _clean(query),
      options: Options(headers: authHeaders),
    ),
  );

  static Future<J> post(String path, [Map<String, dynamic> body = const {}]) => _send(
    () => dio.post<dynamic>(
      path,
      data: body,
      options: Options(headers: authHeaders),
    ),
    retry: false,
  );

  /// A form, e.g. with a photo.
  static Future<J> postForm(String path, FormData form) => _send(
    () => dio.post<dynamic>(
      path,
      data: form,
      options: Options(headers: authHeaders, sendTimeout: const Duration(minutes: 2)),
    ),
    retry: false,
  );

  static Future<J> delete(String path) =>
      _send(() => dio.delete<dynamic>(path, options: Options(headers: authHeaders)), retry: false);

  /// An Excel or PDF file made by the server.
  static Future<Uint8List> file(String path, [Map<String, String> query = const {}]) async {
    try {
      final response = await dio.get<List<int>>(
        path,
        queryParameters: _clean(query),
        options: Options(
          headers: authHeaders,
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(minutes: 2),
        ),
      );
      return Uint8List.fromList(response.data ?? const []);
    } on DioException catch (e) {
      throw _error(e);
    }
  }

  static Map<String, String> _clean(Map<String, String> query) => {
    for (final e in query.entries)
      if (e.value.isNotEmpty) e.key: e.value,
  };

  static Future<J> _send(Future<Response<dynamic>> Function() request, {bool retry = true}) async {
    for (var attempt = 0; ; attempt++) {
      try {
        final response = await request();
        return J.of(J.of(response.data).raw['data']);
      } on DioException catch (e) {
        final dropped = e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.connectionError;
        if (retry && dropped && attempt < 2) {
          await Future<void>.delayed(Duration(milliseconds: 700 * (attempt + 1)));
          continue;
        }
        throw _error(e);
      }
    }
  }

  static ParcError _error(DioException e) {
    final status = e.response?.statusCode;
    final sent = J.of(e.response?.data).j('error');
    final ParcError error;
    if (sent.s('message') != null) {
      error = ParcError(sent.s('code') ?? 'error', sent.s('message')!, {
        for (final e in sent.j('fields').raw.entries) e.key: '${e.value}',
      });
    } else if (status == null) {
      error = const ParcError('offline', 'The server could not be reached. Check your internet and try again.');
    } else if (status == 401) {
      error = const ParcError('login_required', 'Please sign in again.');
    } else {
      error = ParcError(
        status == 404 ? 'not_found' : 'server_error',
        status == 404 ? 'This was not found on the server.' : 'The server has a problem right now. Please try again.',
      );
    }
    if (error.loginEnded && token.isNotEmpty) onLoginEnded?.call();
    return error;
  }
}
