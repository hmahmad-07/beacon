// ignore_for_file: constant_identifier_names

import '../network/parc_api.dart';

class Constants {
  static const String GOOGLE_MAPS_API_KEY =
      'AIzaSyBycdPklsim__dMFGExJ8ZdzFwFZ6X-8lE';
  static const String baseUrl = 'https://admin.paani76.com/';
  static String id = '';

  /// The one login of the app, also for HR, Sales and Inventory: the admin
  /// server checks it with the unified backend.
  static String get token => ParcApi.token;

  static String code = '';
  static String name = '';
  static String type = '';
}
