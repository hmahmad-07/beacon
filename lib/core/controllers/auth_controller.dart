// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_phoenix/flutter_phoenix.dart';
import 'package:provider/provider.dart';
import '../../ui/view/dashboard/home_view.dart';
import '../../ui/view/splash_view.dart';
import '../extensions/routes.dart';
import '../utils/utils.dart';
import 'parc_session.dart';

class AuthController extends ChangeNotifier {
  var isLoading = false;

  bool isObscured = true;
  void setObscure(bool value) {
    isObscured = value;
    notifyListeners();
  }

  bool isAcceptedTerms = false;
  void acceptTerms(bool value) {
    isAcceptedTerms = value;
    notifyListeners();
  }

  // ================================================================= Login =================================================================

  final employeeCodeController = TextEditingController();
  final passwordController = TextEditingController();

  /// One login for the whole app: the dashboard account decides who gets in and
  /// what they may open, HR, Sales and Inventory included.
  Future<bool> login(BuildContext context) async {
    final code = employeeCodeController.text.trim();
    final password = passwordController.text.trim();
    final session = context.read<ParcSession>();
    isLoading = true;
    notifyListeners();
    try {
      final problem = await session.signIn(code, password);
      if (problem != null) {
        if (context.mounted) Utils.showSnackBar(context, problem.message);
        return false;
      }

      employeeCodeController.clear();
      passwordController.clear();
      AppRoutes.pushAndRemoveAll(const HomeView());
      return true;
    } catch (e) {
      log('Unexpected error: $e');
      if (context.mounted) Utils.showSnackBar(context, 'Something went wrong');
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    employeeCodeController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // =========================================================== Logout ===========================================================

  Future<void> logout(BuildContext context) async {
    try {
      isLoading = true;
      notifyListeners();

      await context.read<ParcSession>().signOut();
      await Phoenix.rebirth(context);

      if (!context.mounted) return;
      AppRoutes.pushAndRemoveAll(const SplashView());
    } catch (e) {
      log('Logout error: $e');

      if (context.mounted) {
        Utils.showSnackBar(context, "Logout failed");
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
