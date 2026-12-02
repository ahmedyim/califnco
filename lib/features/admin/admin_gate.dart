import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'admin_login_page.dart';
import 'admin_shell.dart';

/// Shows login if signed out, the admin panel if the user has role 'admin',
/// and a "no access" screen for any other account.
class AdminGate extends StatelessWidget {
  const AdminGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _Loading();
        }
        final user = snapshot.data;
        if (user == null) return const AdminLoginPage();
        return _RoleCheck(uid: user.uid);
      },
    );
  }
}

class _RoleCheck extends StatelessWidget {
  const _RoleCheck({required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _loadRole(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _Loading();
        }
        if (snapshot.hasError) {
          return _Denied(
            message: 'Could not check your access: ${snapshot.error}',
            onSignOut: () => FirebaseAuth.instance.signOut(),
          );
        }
        if (snapshot.data == 'admin') return const AdminShell();
        return _Denied(
          message: 'This account does not have admin access.',
          onSignOut: () => FirebaseAuth.instance.signOut(),
        );
      },
    );
  }

  /// Reads the raw role field. Any value other than 'admin' is denied.
  static Future<String?> _loadRole(String uid) async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    // Temporary debug line. Remove after the admin role works.
    print('role read for $uid: ${doc.data()}');
    return doc.data()?['role'] as String?;
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _Denied extends StatelessWidget {
  const _Denied({required this.message, required this.onSignOut});

  final String message;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 56, color: AppColors.danger),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.ink, fontSize: 16),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: onSignOut, child: const Text('Sign out')),
            ],
          ),
        ),
      ),
    );
  }
}
