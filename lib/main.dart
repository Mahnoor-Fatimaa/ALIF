import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/app_prefs.dart';
import 'services/audio_service.dart';
import 'services/demo/demo_backend.dart';
import 'services/stories/stories_scope.dart';
import 'state/session_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final prefs = await AppPrefs.load();

  // Stage 2: an in-memory demo backend (kept on the device between
  // launches). Stage 4 replaces it with Firebase Auth and Firestore.
  final demo = DemoBackend(persist: await SharedPreferences.getInstance());

  final session = SessionController(
    prefs: prefs,
    auth: demo.auth,
    children: demo.children,
  );
  await session.start();

  // Module 6: story catalog and per-child story data kept on the device.
  final stories = StoriesServices.local(await SharedPreferences.getInstance());

  runApp(
    AlifApp(session: session, audio: AudioService(prefs), stories: stories),
  );
}
