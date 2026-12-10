import 'package:flutter/material.dart';

import 'core/routes/app_router.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/alif_theme.dart';
import 'services/audio_service.dart';
import 'state/session_controller.dart';
import 'state/session_scope.dart';

/// The ALIF app: theme, session (parent, children, parent mode), audio
/// (with the mute switch) and the Module 1 navigation.
class AlifApp extends StatefulWidget {
  const AlifApp({
    super.key,
    required this.session,
    required this.audio,
    this.initialRoute = AppRoutes.splash,
  });

  final SessionController session;
  final AudioService audio;

  /// Tests may start elsewhere; the app always starts on the splash.
  final String initialRoute;

  @override
  State<AlifApp> createState() => _AlifAppState();
}

class _AlifAppState extends State<AlifApp> {
  late final AppRouter _router = AppRouter(widget.session);

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: widget.session,
      child: AudioScope(
        audio: widget.audio,
        child: MaterialApp(
          title: 'Alif',
          debugShowCheckedModeBanner: false,
          theme: AlifTheme.light,
          initialRoute: widget.initialRoute,
          onGenerateRoute: _router.onGenerateRoute,
          // Deep links / restoration never skip the splash's decisions.
          onGenerateInitialRoutes: (name) =>
              [_router.onGenerateRoute(RouteSettings(name: name))],
        ),
      ),
    );
  }
}
