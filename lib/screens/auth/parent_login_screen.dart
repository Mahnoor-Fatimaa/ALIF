import 'package:flutter/material.dart';

import '../../core/routes/app_router.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../services/auth_service.dart';
import '../../state/session_scope.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/toy_block.dart';
import 'widgets/auth_parts.dart';

/// Screen 4 — Parent Login.
///
/// Email + password, "Forgot Password?", and a "Remember me" switch (on by
/// default). Success opens Choose a Child (6) as the new root, in parent
/// mode. The "Sign up" tab switches to screen 5.
class ParentLoginScreen extends StatefulWidget {
  const ParentLoginScreen({super.key});

  @override
  State<ParentLoginScreen> createState() => _ParentLoginScreenState();
}

class _ParentLoginScreenState extends State<ParentLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _remember = SessionScope.read(context).prefs.rememberMe;
  bool _busy = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _show(String message, {bool error = false}) => setState(() {
    _message = message;
    _isError = error;
  });

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    if (!emailPattern.hasMatch(email)) {
      return _show('Please enter a valid parent email.', error: true);
    }
    if (_password.text.isEmpty) {
      return _show('Please enter your password.', error: true);
    }
    setState(() => _busy = true);
    try {
      await SessionScope.read(
        context,
      ).signIn(email: email, password: _password.text, rememberMe: _remember);
      if (!mounted) return;
      _show("Welcome back! Opening your child's Urdu space...");
      AppNav.toChooseChildRoot(context);
    } on AuthFailure catch (e) {
      _show(e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();
    if (!emailPattern.hasMatch(email)) {
      return _show(
        'Type your parent email above, then tap Forgot Password.',
        error: true,
      );
    }
    try {
      await SessionScope.read(context).sendPasswordReset(email);
      _show('Password reset link sent to your parent email!');
    } on AuthFailure catch (e) {
      _show(e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlifScaffold(
      darkStatusIcons: false,
      safeTop: true,
      body: SafeArea(
        top: false,
        child: FillScrollView(
          child: Column(
            children: [
              const AuthHeader(caption: 'Welcome back, Parent! Log in below.'),
              Expanded(
                child: AuthCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AlifSpacing.gutterLg,
                    vertical: AlifSpacing.gutterXl,
                  ),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AuthModeToggle(
                          loginActive: true,
                          onSwitch: () => Navigator.of(
                            context,
                          ).pushReplacementNamed(AppRoutes.signUp),
                        ),
                        const SizedBox(height: AlifSpacing.gutterLg),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              UnderlineField(
                                label: 'Parent Email',
                                hint: 'parent@family.com',
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                              ),
                              const SizedBox(height: AlifSpacing.gutterLg),
                              UnderlineField(
                                label: 'Password',
                                hint: 'Enter password',
                                controller: _password,
                                obscure: true,
                                showVisibilityToggle: true,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.password],
                                onSubmitted: (_) => _login(),
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _busy ? null : _forgotPassword,
                                  style: TextButton.styleFrom(
                                    foregroundColor: AlifColors.onSurface,
                                    textStyle: AlifText.labelMd(),
                                    padding: const EdgeInsets.only(
                                      top: AlifSpacing.gutterXs,
                                    ),
                                    minimumSize: const Size(0, 32),
                                  ),
                                  child: const Text('Forgot Password?'),
                                ),
                              ),
                              const SizedBox(height: AlifSpacing.gutterLg),
                              ToyBlockButton(
                                label: 'Login',
                                busy: _busy,
                                onPressed: _login,
                              ),
                              if (_message != null) ...[
                                const SizedBox(height: AlifSpacing.gutterLg),
                                AuthMessage(
                                  message: _message,
                                  isError: _isError,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AlifSpacing.gutterLg,
                  vertical: AlifSpacing.gutterMd,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: RememberMeSwitch(
                    value: _remember,
                    onChanged: (v) => setState(() => _remember = v),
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
