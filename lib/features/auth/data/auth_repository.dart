import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/constants/app_constants.dart';
import '../domain/auth_models.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const Duration _authTimeout = Duration(seconds: 20);

  Future<AuthResponse> login(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw Exception('Failed to authenticate user');
    }

    final userRef = _firestore.collection('users').doc(firebaseUser.uid);
    final userDoc = await userRef.get();
    if (!userDoc.exists) {
      final createdAt = DateTime.now();
      await userRef.set({
        'uid': firebaseUser.uid,
        'name': firebaseUser.displayName ?? '',
        'email': firebaseUser.email ?? email,
        'avatar': firebaseUser.photoURL,
        'role': 'user',
        'createdAt': createdAt,
      });
    }
    final refreshedDoc = await userRef.get();
    final docData = refreshedDoc.data() ?? <String, dynamic>{};

    final user = UserModel.fromJson({
      'id': firebaseUser.uid,
      'name': docData['name'] ?? '',
      'email': firebaseUser.email ?? email,
      'avatar': docData['avatar'],
      'role': docData['role'],
      'created_at': (docData['createdAt'] as Timestamp?)?.toDate().toIso8601String() ?? DateTime.now().toIso8601String(),
    });

    final token = (await firebaseUser.getIdToken()) ?? '';
    final auth = AuthResponse(token: token, user: user);
    await _saveSession(auth);
    return auth;
  }

  Future<AuthResponse> register(String name, String email, String password) async {
    try {
      final credential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password)
          .timeout(_authTimeout);
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('Failed to create user');
      }

      final createdAt = DateTime.now();
      final user = UserModel(
        id: firebaseUser.uid,
        uid: firebaseUser.uid,
        name: name,
        email: email,
        avatar: null,
        role: 'user',
        createdAt: createdAt,
      );

      await _firestore.collection('users').doc(firebaseUser.uid).set({
        'uid': firebaseUser.uid,
        'name': name,
        'email': email,
        'avatar': null,
        'role': 'user',
        'createdAt': createdAt,
      }).timeout(_authTimeout);

      await firebaseUser.updateDisplayName(name).timeout(_authTimeout);

      final token = (await firebaseUser.getIdToken()).orEmpty;
      final auth = AuthResponse(token: token, user: user);
      await _saveSession(auth);
      return auth;
    } on TimeoutException {
      throw FirebaseAuthException(
        code: 'network-request-failed',
        message: 'Request timed out. Please check your internet and try again.',
      );
    }
  }

  Future<AuthResponse> signInWithGoogle() async {
    try {
      UserCredential credential;
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.addScope('email');
        provider.setCustomParameters({'prompt': 'select_account'});
        credential = await _auth.signInWithPopup(provider).timeout(_authTimeout);
      } else {
        final googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) {
          throw FirebaseAuthException(
            code: 'sign_in_canceled',
            message: 'Google sign-in canceled by user.',
          );
        }
        final googleAuth = await googleUser.authentication;
        final authCredential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        credential = await _auth.signInWithCredential(authCredential).timeout(_authTimeout);
      }

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('Failed to authenticate with Google');
      }

      final createdAt = DateTime.now();
      final userDocRef = _firestore.collection('users').doc(firebaseUser.uid);
      final userDoc = await userDocRef.get().timeout(_authTimeout);

      if (!userDoc.exists) {
        await userDocRef.set({
          'uid': firebaseUser.uid,
          'name': firebaseUser.displayName ?? '',
          'email': firebaseUser.email ?? '',
          'avatar': firebaseUser.photoURL,
          'role': 'user',
          'createdAt': createdAt,
        }).timeout(_authTimeout);
      }

      final freshDoc = await userDocRef.get().timeout(_authTimeout);
      final data = freshDoc.data() ?? {};
      final user = UserModel(
        id: firebaseUser.uid,
        uid: firebaseUser.uid,
        name: (data['name'] as String?) ?? firebaseUser.displayName ?? '',
        email: (data['email'] as String?) ?? firebaseUser.email ?? '',
        avatar: data['avatar'] as String?,
        role: data['role'] as String?,
        createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? createdAt,
      );

      final token = (await firebaseUser.getIdToken()).orEmpty;
      final auth = AuthResponse(token: token, user: user);
      await _saveSession(auth);
      return auth;
    } on TimeoutException {
      throw FirebaseAuthException(
        code: 'network-request-failed',
        message: 'Request timed out. Please check your internet and try again.',
      );
    }
  }

  Future<UserModel?> getCurrentUser() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) {
      return await getCachedUser();
    }

    final userDoc = await _firestore.collection('users').doc(firebaseUser.uid).get();
    if (!userDoc.exists) {
      return await getCachedUser();
    }

    final data = userDoc.data();
    final user = UserModel(
      id: firebaseUser.uid,
      uid: firebaseUser.uid,
      name: data?['name'] ?? firebaseUser.displayName ?? '',
      email: firebaseUser.email ?? '',
      avatar: data?['avatar'],
      role: data?['role'],
      createdAt: (data?['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );

    final token = (await firebaseUser.getIdToken()) ?? '';
    await _saveSession(AuthResponse(token: token, user: user));
    return user;
  }

  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: AppConstants.tokenKey);
    return token != null || _auth.currentUser != null;
  }

  Future<void> logout() async {
    await GoogleSignIn().signOut();
    await _auth.signOut();
    await _storage.delete(key: AppConstants.tokenKey);
    await _storage.delete(key: AppConstants.userKey);
  }

  Future<void> _saveSession(AuthResponse auth) async {
    await _storage.write(key: AppConstants.tokenKey, value: auth.token);
    await _storage.write(key: AppConstants.userKey, value: jsonEncode(auth.user.toJson()));
  }

  Future<UserModel?> getCachedUser() async {
    final data = await _storage.read(key: AppConstants.userKey);
    if (data == null) return null;
    return UserModel.fromJson(jsonDecode(data));
  }
}

extension on String? {
  String get orEmpty => this ?? '';
}
