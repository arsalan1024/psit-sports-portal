// lib/core/services/auth_service.dart

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // ── Register ──────────────────────────────────────────────────────────────
  Future<UserModel> registerWithEmail({
    required String name,
    required String email,
    required String password,
    required String rollNumber,
    required String department,
    required String phoneNumber,
  }) async {
    // Validate PSIT email domain
    if (!email.endsWith('@psit.ac.in')) {
      throw Exception('Only @psit.ac.in email addresses are allowed.');
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    await credential.user!.updateDisplayName(name);
    await credential.user!.sendEmailVerification();

    final user = UserModel(
      uid: credential.user!.uid,
      name: name,
      email: email,
      rollNumber: rollNumber,
      department: department,
      phoneNumber: phoneNumber,
      role: UserRole.student,
      createdAt: DateTime.now(),
    );

    await _db
        .collection('users')
        .doc(credential.user!.uid)
        .set(user.toFirestore());

    return user;
  }

  // ── Login ─────────────────────────────────────────────────────────────────
  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final doc =
        await _db.collection('users').doc(credential.user!.uid).get();

    if (!doc.exists) throw Exception('User profile not found.');

    final user = UserModel.fromFirestore(doc);
    if (!user.isActive) {
      await _auth.signOut();
      throw Exception('Your account has been deactivated. Contact admin.');
    }

    return user;
  }

  // ── Forgot Password ───────────────────────────────────────────────────────
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // ── Sign Out ──────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // ── Get User Profile ──────────────────────────────────────────────────────
  Future<UserModel?> getUserProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  // ── Update Profile ────────────────────────────────────────────────────────
  Future<void> updateProfile(UserModel user) async {
    await _db
        .collection('users')
        .doc(user.uid)
        .update({'name': user.name, 'phoneNumber': user.phoneNumber});
    await _auth.currentUser?.updateDisplayName(user.name);
  }

  // ── Change Password ───────────────────────────────────────────────────────
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser!;
    final cred = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPassword);
  }
}
