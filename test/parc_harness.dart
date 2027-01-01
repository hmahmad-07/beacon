import 'dart:convert';
import 'dart:io';

import 'package:beacon/core/constants/constants.dart';
import 'package:beacon/core/controllers/auth_controller.dart';
import 'package:beacon/core/controllers/employes_controller.dart';
import 'package:beacon/core/controllers/notices_controller.dart';
import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/core/controllers/sales_period_controller.dart';
import 'package:beacon/core/controllers/ui_controller.dart';
import 'package:beacon/core/extensions/routes.dart';
import 'package:beacon/core/extensions/sizer.dart';
import 'package:beacon/core/network/api_client.dart';
import 'package:beacon/core/network/parc_api.dart';
import 'package:beacon/core/resources/app_colors.dart';
import 'package:beacon/core/services/push_service.dart';
import 'package:beacon/core/services/update_service.dart';
import 'package:beacon/ui/view/people/day_view.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Answers of the unified backend with made-up people (test/fixtures).
final Map<String, dynamic> fixtures =
    jsonDecode(File('test/fixtures/parc_api.json').readAsStringSync()) as Map<String, dynamic>;

/// Answers of the old admin server (HR, Sales, Inventory), also made up.
final Map<String, dynamic> officeFixtures =
    jsonDecode(File('test/fixtures/office_api.json').readAsStringSync()) as Map<String, dynamic>;

/// Plays both servers: the unified backend and the old admin server.
class FakeServers implements HttpClientAdapter {
  final List<Uri> asked = [];

  /// Answers wait for this.
  Future<void>? wait;

  /// What the admin server was sent as the login.
  final Set<String> tokens = {};

  /// Notifications read, deleted or set.
  final List<String> changes = [];
  bool salesOnly = false;
  bool parcAccepts = true,
      parcAllowed = true,
      officeRefuses = false,
      parcEnded = false,
      noSections = false,
      offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    asked.add(options.uri);
    if (wait != null) await wait;
    final path = options.uri.path;
    if (offline) {
      throw DioException(requestOptions: options, type: DioExceptionType.connectionError);
    }
    if (path.endsWith('.php')) {
      tokens.add('${options.headers['Authorization']}');
      if (officeRefuses || parcEnded) {
        return _json({'error': 1, 'error_msg': 'Please sign in again.', 'error_code': 401}, 401);
      }
      final name = path.split('/').last;
      final one = options.uri.queryParameters.keys.any((k) => k == 'id' || k == 'item_id');
      final day = options.uri.queryParameters.containsKey('date');
      final kind =
          options.uri.queryParameters['kind'] ??
          options.uri.queryParameters['flow'] ??
          options.uri.queryParameters['span'];
      final no = options.uri.queryParameters.containsKey('no');
      final q = options.uri.queryParameters;
      final of = q.containsKey('vehicle')
          ? 'vehicle'
          : q.containsKey('party')
          ? 'party'
          : (q['view'] ?? (q.containsKey('client_id') ? 'client_id' : null));
      return _json(
        (of != null ? officeFixtures['$name?$of'] : null) ??
            (no ? officeFixtures['$name?no'] : null) ??
            (kind != null ? officeFixtures['$name?$kind'] : null) ??
            (one ? officeFixtures['$name?id'] : null) ??
            (day ? officeFixtures['$name?date'] : null) ??
            officeFixtures[name] ??
            {'error': 1, 'error_msg': 'No sample for $name'},
      );
    }
    final key = path.replaceFirst('/api/v1', '');
    if (key == '/auth/logout') {
      return _json({
        'data': {'ok': true},
      });
    }
    if (key == '/auth/login' && !parcAccepts) {
      return _json({
        'error': {'code': 'wrong_login', 'message': 'Code or password is incorrect.'},
      }, 400);
    }
    if (key == '/auth/login' && !parcAllowed) {
      return _json({
        'error': {
          'code': 'app_not_allowed',
          'message': 'This account is not allowed to use the PARC app. Ask the Super Admin to turn it on.',
        },
      }, 403);
    }
    if (parcEnded) {
      return _json({
        'error': {'code': 'login_required', 'message': 'Please sign in again.'},
      }, 401);
    }
    if (key.startsWith('/notifications') && options.method != 'GET') {
      changes.add('${options.method} $key ${jsonEncode(options.data)}');
      return _json({
        'data': {'unread': key.endsWith('/read') && (options.data as Map)['id'] == null ? 0 : 2},
      });
    }
    if (key == '/profile') {
      final form = options.data as FormData;
      changes.add('profile ${Map.fromEntries(form.fields)} ${form.files.map((f) => f.key).join()}');
      final email = {for (final f in form.fields) f.key: f.value}['email'];
      if (email == 'taken@example.com') {
        return _json({
          'error': {
            'code': 'invalid',
            'message': 'Another user already has this email.',
            'fields': {'email': 'Another user already has this email.'},
          },
        }, 422);
      }
      final user = (fixtures['/me'] as Map)['data']['user'] as Map;
      return _json({
        'data': {
          'changed': <String>[],
          'user': {...user, ...Map.fromEntries(form.fields)},
        },
      });
    }
    if (key == '/auth/check') return _json({'data': <String, Object>{}});
    if ((noSections || salesOnly) && const ['/auth/login', '/me', '/home'].contains(key)) {
      final user = {
        'id': 9,
        'name': 'Sana',
        'is_admin': false,
        'apps': {'sales': salesOnly},
      };
      return _json({
        'data': key == '/home'
            ? {'day': '2026-12-30', 'counts': <String, int>{}}
            : {'token': 'test-token', 'user': user},
      });
    }
    final body = fixtures[key];
    return body == null
        ? _json({
            'error': {'code': 'not_found', 'message': 'Not found.'},
          }, 404)
        : _json(body);
  }

  ResponseBody _json(Object? body, [int status = 200]) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

FakeServers useFakeServers() {
  final servers = FakeServers();
  ApiClient.dio.httpClientAdapter = servers;
  ParcApi.dio.httpClientAdapter = servers;
  ParcApi.token = '';
  Constants.name = '';
  DayMap.enabled = false;
  PushService.enabled = false;
  UpdateService.enabled = false;
  PushService.testState = PushState.on;
  FlutterSecureStorage.setMockInitialValues({});
  return servers;
}

Future<void> loadFonts() async {
  final loader = FontLoader('PlusJakartaSans');
  for (final w in ['400', '600', '700', '800']) {
    loader.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$w.ttf'));
  }
  await loader.load();
}

void setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> pumpApp(WidgetTester tester, Widget home, ParcSession session, {double textScale = 1}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: session),
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => NoticesController()),
        ChangeNotifierProvider(create: (_) => EmployesController()),
        ChangeNotifierProvider(create: (_) => SalesPeriodController()),
        ChangeNotifierProvider(create: (_) => UiController()),
      ],
      child: MaterialApp(
        navigatorKey: AppRoutes.navigatorKey,
        theme: AppTheme.lightTheme,
        builder: (context, child) {
          SizeConfig.init(context);
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          );
        },
        home: home,
      ),
    ),
  );
  await settle(tester);
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
