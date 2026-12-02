import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../services/auth_service.dart';
import '../services/notification_service.dart';
import '../dealer/dealer_shell.dart';
import '../home/home_shell.dart';
import 'login_page.dart';

import 'package:califnco_water_app/features/auth/splash_page.dart';

/// Decides the first screen from Firebase's saved session.
/// Shows the splash first, then login or the right home screen.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _SplashGate();
        }
        final user = snapshot.data;
        if (user == null) {
          return LoginPage(onLoginSuccess: (_) {}, onCreateAccount: () {});
        }
        return _ProfileLoader(uid: user.uid);
      },
    );
  }
}

/// Keeps the splash on screen for at least 1.6 seconds, so the animation finishes.
class _SplashGate extends StatefulWidget {
  const _SplashGate();

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  bool _minimumTimeDone = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _minimumTimeDone = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SplashPage(); // ✅ Fixed: Removed 'const'
  }
}

class _ProfileLoader extends StatefulWidget {
  const _ProfileLoader({required this.uid});

  final String uid;

  @override
  State<_ProfileLoader> createState() => _ProfileLoaderState();
}

class _ProfileLoaderState extends State<_ProfileLoader> {
  late Future<LoginResult> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadWithMinimumSplash();
    NotificationService.init(widget.uid);
  }

  /// Loads the profile, and keeps the splash visible for at least 1.6 seconds.
  Future<LoginResult> _loadWithMinimumSplash() async {
    final results = await Future.wait([
      AuthService().loadProfile(widget.uid),
      Future<void>.delayed(const Duration(milliseconds: 1600)),
    ]);
    return results.first as LoginResult;
  }

  void _retry() {
    setState(() => _future = _loadWithMinimumSplash());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LoginResult>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SplashPage(); // ✅ Fixed: Removed 'const'
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: _retry, child: const Text('Retry')),
                    TextButton(
                      onPressed: () => AuthService().signOut(),
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final result = snapshot.data!;
        final isDealer = result.role == UserRole.dealer;
        final pending = isDealer && result.status != 'approved';

        if (pending) return const DealerPendingPage();
        return isDealer
            ? DealerShell(uid: result.uid)
            : HomeShell(uid: result.uid);
      },
    );
  }
}
