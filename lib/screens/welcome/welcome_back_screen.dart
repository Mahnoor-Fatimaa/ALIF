import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/routes/app_router.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../state/session_scope.dart';
import '../../widgets/parrot_mascot.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/screen_shake.dart';

/// Screen 3 — Parrot Welcome for returning users: the same roaming parrot,
/// no text and no buttons.
///
/// It moves on by itself after [duration] (or when the background is
/// tapped): to Choose a Child (6) if a parent is signed in, otherwise to
/// Login (4). Tapping the parrot still gives a kiss and gives the kiss
/// time to finish. It navigates at most once.
class WelcomeBackScreen extends StatefulWidget {
  const WelcomeBackScreen({
    super.key,
    this.duration = const Duration(milliseconds: 2500),
  });

  final Duration duration;

  @override
  State<WelcomeBackScreen> createState() => _WelcomeBackScreenState();
}

class _WelcomeBackScreenState extends State<WelcomeBackScreen> {
  Timer? _timer;
  bool _left = false;
  late DateTime _deadline;

  @override
  void initState() {
    super.initState();
    _deadline = DateTime.now().add(widget.duration);
    _timer = Timer(widget.duration, _continue);
  }

  /// After a kiss, make sure the 950ms kiss animation can finish.
  void _onKiss() {
    const minimum = Duration(milliseconds: 1200);
    final remaining = _deadline.difference(DateTime.now());
    if (remaining < minimum) {
      _timer?.cancel();
      _deadline = DateTime.now().add(minimum);
      _timer = Timer(minimum, _continue);
    }
  }

  void _continue() {
    if (_left || !mounted) return;
    _left = true;
    _timer?.cancel();
    final session = SessionScope.read(context);
    if (session.isSignedIn) {
      AppNav.toChooseChildRoot(context);
    } else {
      AppNav.toLoginRoot(context);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlifScaffold(
      background: AlifColors.sunnyYellow,
      body: ScreenShake(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _continue,
          child: Padding(
            padding: const EdgeInsets.all(AlifSpacing.pageMargin),
            child: Center(child: ParrotMascot(onKiss: _onKiss)),
          ),
        ),
      ),
    );
  }
}
