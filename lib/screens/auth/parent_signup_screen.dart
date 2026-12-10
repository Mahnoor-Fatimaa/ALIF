import 'package:flutter/material.dart';

import '../../core/routes/app_router.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../services/auth_service.dart';
import '../../state/session_scope.dart';
import '../../widgets/google_logo.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/toy_block.dart';
import 'widgets/auth_parts.dart';

/// Screen 5 — Parent Sign Up.
///
/// Name, email, password and confirmation, or "Sign up with Google".
/// Success opens Choose a Child (6) as the new root, in parent mode; a new
/// parent sees the empty state with Add Child.
class ParentSignUpScreen extends StatefulWidget {
  const ParentSignUpScreen({super.key});

  @override
  State<ParentSignUpScreen> createState() => _ParentSignUpScreenState();
}

class _ParentSignUpScreenState extends State<ParentSignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _googleBusy = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _show(String message, {bool error = false}) => setState(() {
    _message = message;
    _isError = error;
  });

  String? _validate() {
    if (_name.text.trim().isEmpty) return "Please enter the parent's name.";
    if (!emailPattern.hasMatch(_email.text.trim())) {
      return 'Please enter a valid parent email.';
    }
    if (_password.text.length < 6) {
      return 'Please use at least 6 characters for the password.';
    }
    if (_confirm.text != _password.text) {
      return "The passwords don't match. Please re-enter.";
    }
    return null;
  }

  Future<void> _signUp() async {
    FocusScope.of(context).unfocus();
    final problem = _validate();
    if (problem != null) return _show(problem, error: true);
    setState(() => _busy = true);
    try {
      await SessionScope.read(
        context,
      ).signUp(name: _name.text, email: _email.text, password: _password.text);
      if (!mounted) return;
      _show("Account created! Opening your child's Urdu map...");
      AppNav.toChooseChildRoot(context);
    } on AuthFailure catch (e) {
      _show(e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    setState(() => _googleBusy = true);
    try {
      await SessionScope.read(context).signInWithGoogle();
      if (!mounted) return;
      _show("Continuing with Google... Opening your child's Urdu map!");
      AppNav.toChooseChildRoot(context);
    } on AuthFailure catch (e) {
      if (e.code != AuthFailure.cancelled.code) _show(e.message, error: true);
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _busy || _googleBusy;
    return AlifScaffold(
      darkStatusIcons: false,
      safeTop: true,
      body: SafeArea(
        top: false,
        child: FillScrollView(
          child: Column(
            children: [
              const AuthHeader(
                caption: 'Join Alif, Parent! Sign up below.',
                signUp: true,
              ),
              Expanded(
                child: AuthCard(
                  padding: const EdgeInsets.all(AlifSpacing.gutterLg),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AuthModeToggle(
                          loginActive: false,
                          onSwitch: () => Navigator.of(
                            context,
                          ).pushReplacementNamed(AppRoutes.login),
                        ),
                        const SizedBox(height: AlifSpacing.gutterMd),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              UnderlineField(
                                label: 'Parent Name',
                                hint: 'Ayesha Khan',
                                controller: _name,
                                dense: true,
                                textCapitalization: TextCapitalization.words,
                                autofillHints: const [AutofillHints.name],
                              ),
                              const SizedBox(height: AlifSpacing.gutterSm),
                              UnderlineField(
                                label: 'Parent Email',
                                hint: 'parent@family.com',
                                controller: _email,
                                dense: true,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                              ),
                              const SizedBox(height: AlifSpacing.gutterSm),
                              UnderlineField(
                                label: 'Password',
                                hint: 'At least 6 characters',
                                controller: _password,
                                dense: true,
                                obscure: true,
                                autofillHints: const [
                                  AutofillHints.newPassword,
                                ],
                              ),
                              const SizedBox(height: AlifSpacing.gutterSm),
                              UnderlineField(
                                label: 'Confirm password',
                                hint: 'Re-enter password',
                                controller: _confirm,
                                dense: true,
                                obscure: true,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [
                                  AutofillHints.newPassword,
                                ],
                                onSubmitted: (_) => _signUp(),
                              ),
                              const SizedBox(height: AlifSpacing.gutterMd),
                              ToyBlockButton(
                                label: 'Sign up',
                                busy: _busy,
                                onPressed: busy ? null : _signUp,
                              ),
                              const SizedBox(height: AlifSpacing.gutterSm),
                              const _OrDivider(),
                              const SizedBox(height: AlifSpacing.gutterSm),
                              ToyBlockButton(
                                label: 'Sign up with Google',
                                style: ToyBlockStyle.white,
                                leading: const GoogleLogo(size: 20),
                                busy: _googleBusy,
                                onPressed: busy ? null : _google,
                              ),
                              if (_message != null) ...[
                                const SizedBox(height: AlifSpacing.gutterMd),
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
                child: Text(
                  'Parents only — safe Urdu learning for kids.',
                  style: AlifText.labelSm(color: AlifColors.onPrimary),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(
        height: 1,
        color: AlifColors.onSurface.withValues(alpha: 0.25),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AlifSpacing.gutterXs),
      child: Row(
        children: [
          line,
          const SizedBox(width: AlifSpacing.gutterSm),
          Text('or', style: AlifText.labelSm()),
          const SizedBox(width: AlifSpacing.gutterSm),
          line,
        ],
      ),
    );
  }
}
