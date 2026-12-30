import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/utils/utils.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';

/// Sign-in: the PARC night header, then the form on cream.
class LoginView extends StatelessWidget implements EdgeToEdge {
  const LoginView({super.key});

  Future<void> _signIn(BuildContext context) async {
    final auth = context.read<AuthController>();
    if (auth.employeeCodeController.text.trim().isEmpty || auth.passwordController.text.trim().isEmpty) {
      Utils.showSnackBar(context, 'Enter your code and password.');
      return;
    }
    FocusScope.of(context).unfocus();
    await auth.login(context);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final height = MediaQuery.sizeOf(context).height;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: P.cream,
        body: CreamBackdrop(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              ClipPath(
                clipper: const _CurveClipper(),
                child: SizedBox(height: (height * .4).clamp(280, 380), child: const _NightTop()),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 147.44.r),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(7.05.w, 0.59.h, 7.05.w, 4.15.h),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Welcome back', style: P.h1.copyWith(fontSize: 8.97.sp)),
                          SizedBox(height: 0.59.h),
                          Text('Sign in to see every PARC unit in one place.', style: P.body),
                          SizedBox(height: 3.26.h),
                          LoginField(
                            controller: auth.employeeCodeController,
                            label: 'Employee code or email',
                            icon: Icons.badge_outlined,
                          ),
                          SizedBox(height: 2.07.h),
                          LoginField(
                            controller: auth.passwordController,
                            label: 'Password',
                            icon: Icons.lock_outline_rounded,
                            secret: true,
                            onDone: () => _signIn(context),
                          ),
                          SizedBox(height: 3.26.h),
                          PillButton(
                            auth.isLoading ? 'Signing in…' : 'Sign in',
                            wide: true,
                            busy: auth.isLoading,
                            trailing: auth.isLoading ? null : Icons.arrow_forward_rounded,
                            onTap: () => _signIn(context),
                          ),
                          SizedBox(height: 3.85.h),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (final key in ['cc', 'paani', 'aa', 'rth'])
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 1.6.w),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(3.53.r),
                                    child: Image.asset('assets/units/$key.png', width: 11.54.r, height: 11.54.r),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NightTop extends StatelessWidget {
  const _NightTop();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [P.night, P.night2], begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(.9, -1),
          radius: 0.35.r,
          colors: const [Color(0x66E5B952), Color(0x00E5B952)],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-1, .9),
            radius: 0.32.r,
            colors: const [Color(0x471C91B5), Color(0x001C91B5)],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: 5.92.h),
            child: Center(
              child: Image.asset('assets/parc-logo.png', width: 67.31.r, fit: BoxFit.contain, semanticLabel: 'PARC'),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CurveClipper extends CustomClipper<Path> {
  const _CurveClipper();

  @override
  Path getClip(Size s) => Path()
    ..lineTo(0, s.height - 26)
    ..cubicTo(s.width * .3, s.height + 22, s.width * .62, s.height - 74, s.width, s.height - 34)
    ..lineTo(s.width, 0)
    ..close();

  @override
  bool shouldReclip(_CurveClipper oldClipper) => false;
}

/// Rounded text field of the sign-in forms.
class LoginField extends StatefulWidget {
  const LoginField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.secret = false,
    this.onDone,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool secret;
  final VoidCallback? onDone;

  @override
  State<LoginField> createState() => _LoginFieldState();
}

class _LoginFieldState extends State<LoginField> {
  late final ValueNotifier<bool> _hidden = ValueNotifier(widget.secret);

  @override
  void dispose() {
    _hidden.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: _hidden,
    builder: (context, hidden, _) => TextField(
      controller: widget.controller,
      obscureText: hidden,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: widget.secret ? TextInputType.visiblePassword : TextInputType.emailAddress,
      autofillHints: [widget.secret ? AutofillHints.password : AutofillHints.username],
      textInputAction: widget.secret ? TextInputAction.done : TextInputAction.next,
      onSubmitted: (_) => widget.onDone?.call(),
      style: P.title.copyWith(fontSize: 4.81.sp),
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: P.body,
        prefixIcon: Icon(widget.icon, color: P.goldDeep, size: 6.73.r),
        suffixIcon: widget.secret
            ? IconButton(
                tooltip: hidden ? 'Show password' : 'Hide password',
                icon: Icon(
                  hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: P.muted,
                  size: 6.41.r,
                ),
                onPressed: () => _hidden.value = !hidden,
              )
            : null,
        filled: true,
        fillColor: const Color(0xFFFBF9F4),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5.13.r),
          borderSide: const BorderSide(color: P.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5.13.r),
          borderSide: const BorderSide(color: P.gold, width: 1.6),
        ),
      ),
    ),
  );
}
