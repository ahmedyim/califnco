import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/theme_controller.dart';
import 'features/auth/auth_gate.dart';
import 'features/home/home_shell.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const CalifncoApp());
}

class CalifncoApp extends StatelessWidget {
  const CalifncoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) => MaterialApp(
        title: 'Califnco',
        debugShowCheckedModeBanner: false,
        theme: ThemeController.lightTheme,
        darkTheme: ThemeController.darkTheme,
        themeMode: ThemeController.instance.mode,
        // PopScope catches the device Back button on the root screen.
        // canPop: false stops Flutter from leaving the app or returning to login.
        home: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            _handleBack(context);
          },
          child: const AuthGate(),
        ),
      ),
    );
  }

  /// Back button rules:
  /// 1. On Shop, Cart, Orders or Profile, go back to Home.
  /// 2. On Home (or the login screen), ask Cancel or Exit.
  /// Only the Exit button closes the app. Nothing signs the user out here.
  static Future<void> _handleBack(BuildContext context) async {
    if (mainTabIndex.value != 0) {
      mainTabIndex.value = 0;
      return;
    }

    final exit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Exit Califnco?'),
        content: const Text('Do you want to close the app?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );

    if (exit == true) {
      SystemNavigator.pop();
    }
  }
}
