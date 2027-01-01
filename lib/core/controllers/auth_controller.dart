import 'dart:developer';

import 'package:flutter/widgets.dart';

import 'parc_session.dart';

/// The sign-in form and signing out. What comes after it is the screen's part.
class AuthController extends ChangeNotifier {
  bool isLoading = false;

  final employeeCodeController = TextEditingController();
  final passwordController = TextEditingController();

  /// One login for the whole app: the dashboard account decides who gets in and
  /// what they may open, HR, Sales and Inventory included. Null when it worked,
  /// otherwise a sentence for the person.
  Future<String?> login(ParcSession session) async {
    final code = employeeCodeController.text.trim(), password = passwordController.text.trim();
    if (code.isEmpty || password.isEmpty) return 'Enter your code and password.';
    _busy(true);
    try {
      final problem = await session.signIn(code, password);
      if (problem != null) return problem.message;
      employeeCodeController.clear();
      passwordController.clear();
      return null;
    } catch (e) {
      log('Unexpected error: $e');
      return 'Something went wrong';
    } finally {
      _busy(false);
    }
  }

  Future<void> logout(ParcSession session) async {
    _busy(true);
    try {
      await session.signOut();
    } finally {
      _busy(false);
    }
  }

  void _busy(bool busy) {
    isLoading = busy;
    notifyListeners();
  }

  @override
  void dispose() {
    employeeCodeController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}
