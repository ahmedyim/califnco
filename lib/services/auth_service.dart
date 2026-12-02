import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum UserRole { customer, dealer }

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class LoginResult {
  LoginResult({required this.uid, required this.role, required this.status});

  final String uid;
  final UserRole role;

  /// For dealers: 'pending', 'approved', or 'rejected'.
  /// For customers: always 'active'.
  final String status;
}

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Future<LoginResult> signUp({
    required String fullName,
    required String phone,
    required String email,
    required String password,
    required UserRole selectedRole,
  }) async {
    final normalizedEmail = email.trim();
    final UserCredential credential;

    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e.code));
    }

    final uid = credential.user!.uid;
    final roleValue = selectedRole == UserRole.dealer ? 'dealer' : 'customer';
    final status = selectedRole == UserRole.dealer ? 'pending' : 'active';

    try {
      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'fullName': fullName.trim(),
        'phone': phone.trim(),
        'email': normalizedEmail,
        'role': roleValue,
        'status': status,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (_) {
      await credential.user?.delete();
      throw AuthException('Could not save your profile. Please try again.');
    }

    return LoginResult(uid: uid, role: selectedRole, status: status);
  }

  Future<LoginResult> signIn({
    required String email,
    required String password,
    required UserRole selectedRole,
  }) async {
    final UserCredential credential;
    try {
      credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e.code));
    }

    final uid = credential.user!.uid;
    final snapshot = await _db.collection('users').doc(uid).get();

    if (!snapshot.exists) {
      await _auth.signOut();
      throw AuthException('No profile found for this account.');
    }

    final data = snapshot.data()!;
    final storedRole = data['role'] == 'dealer'
        ? UserRole.dealer
        : UserRole.customer;

    // Stop a customer account from logging in through the Dealer option, and vice versa.
    if (storedRole != selectedRole) {
      await _auth.signOut();
      throw AuthException(
        selectedRole == UserRole.dealer
            ? 'This account is not a dealer account.'
            : 'This is a dealer account. Select Dealer to log in.',
      );
    }

    final status = storedRole == UserRole.dealer
        ? (data['status'] as String? ?? 'pending')
        : 'active';

    return LoginResult(uid: uid, role: storedRole, status: status);
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e.code));
    }
  }

  Future<void> signOut() => _auth.signOut();

  String _mapError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  /// Reads the user's profile once. Used on app start and by the gate.
  Future<LoginResult> loadProfile(String uid) async {
    final snapshot = await _db.collection('users').doc(uid).get();
    if (!snapshot.exists) {
      throw AuthException('No profile found for this account.');
    }
    final data = snapshot.data()!;
    final role = data['role'] == 'dealer' ? UserRole.dealer : UserRole.customer;
    final status = role == UserRole.dealer
        ? (data['status'] as String? ?? 'pending')
        : 'active';
    return LoginResult(uid: uid, role: role, status: status);
  }
}
