import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../services/offline_cache_service.dart';
import '../../../features/auth/domain/auth_models.dart';

class AppAuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final OfflineCacheService _cache;
  final GoogleSignIn _googleSignIn;

  AppAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    OfflineCacheService? cache,
    GoogleSignIn? googleSignIn,
  })
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _cache = cache ?? OfflineCacheService(),
        _googleSignIn = googleSignIn ?? GoogleSignIn();

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<UserModel?> getCurrentUserProfile() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return null;

    try {
      final profile = await _syncAndReadUserProfile(currentUser);
      await _cache.write(_profileCacheKey(currentUser.uid), jsonEncode(profile.toJson()));
      return profile;
    } catch (_) {
      final cachedRaw = await _cache.read(_profileCacheKey(currentUser.uid));
      if (cachedRaw != null) {
        try {
          final cached = UserModel.fromJson(Map<String, dynamic>.from(jsonDecode(cachedRaw) as Map));
          return UserModel(
            id: currentUser.uid,
            uid: currentUser.uid,
            name: cached.name,
            email: currentUser.email ?? cached.email,
            avatar: cached.avatar ?? currentUser.photoURL,
            phoneNumber: cached.phoneNumber ?? currentUser.phoneNumber,
            emailVerified: currentUser.emailVerified,
            additionalData: cached.additionalData,
            role: cached.role,
            createdAt: cached.createdAt,
          );
        } catch (_) {
          await _cache.remove(_profileCacheKey(currentUser.uid));
        }
      }
      return _fallbackUserModel(currentUser);
    }
  }

  Future<UserModel> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(code: 'user-not-found', message: 'Unable to resolve authenticated user.');
    }

    final profile = await _syncAndReadUserProfile(user);
    await _cache.write(_profileCacheKey(user.uid), jsonEncode(profile.toJson()));
    return profile;
  }

  Future<UserModel> signInWithGoogle() async {
    UserCredential credential;

    if (kIsWeb) {
      final provider = GoogleAuthProvider()..addScope('email');
      credential = await _auth.signInWithPopup(provider);
    } else {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw FirebaseAuthException(code: 'sign_in_canceled', message: 'Google sign-in cancelled.');
      }
      final googleAuth = await googleUser.authentication;
      final authCredential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      credential = await _auth.signInWithCredential(authCredential);
    }

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(code: 'user-not-found', message: 'Unable to resolve Google account.');
    }

    final profile = await _syncAndReadUserProfile(user);
    await _cache.write(_profileCacheKey(user.uid), jsonEncode(profile.toJson()));
    return profile;
  }

  Future<UserModel> signUp({required String name, required String email, required String password}) async {
    final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(code: 'operation-not-allowed', message: 'Failed to create user account.');
    }

    await user.updateDisplayName(name);
    try {
      await user.sendEmailVerification();
    } catch (_) {
      // Do not block account creation when verification dispatch fails.
    }
    try {
      await user.reload();
    } catch (_) {
      // Continue with current user snapshot when reload is unavailable.
    }
    final refreshed = _auth.currentUser ?? user;
    final profile = await _syncAndReadUserProfile(
      refreshed,
      forceName: name,
      forceEmail: email,
    );
    await _cache.write(_profileCacheKey(refreshed.uid), jsonEncode(profile.toJson()));
    return profile;
  }

  Future<UserModel> updateProfile({
    String? email,
    String? password,
    String? currentPassword,
    String? phoneNumber,
    String? name,
    String? avatar,
    Map<String, dynamic>? additionalData,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(code: 'user-not-found', message: 'No logged in user');
    }

    final wantsSensitiveChange = (email != null && email.isNotEmpty && email != user.email) || (password != null && password.isNotEmpty);
    final hasPasswordProvider = user.providerData.any((provider) => provider.providerId == 'password');
    if (wantsSensitiveChange && hasPasswordProvider && (currentPassword == null || currentPassword.isEmpty) && (user.email ?? '').isNotEmpty) {
      throw FirebaseAuthException(
        code: 'requires-recent-login',
        message: 'Current password is required to change email or password.',
      );
    }
    if (wantsSensitiveChange && hasPasswordProvider && (user.email ?? '').isNotEmpty && (currentPassword ?? '').isNotEmpty) {
      final credential = EmailAuthProvider.credential(email: user.email!, password: currentPassword!);
      await user.reauthenticateWithCredential(credential);
    }

    if (email != null && email.isNotEmpty && email != user.email) {
      await user.verifyBeforeUpdateEmail(email);
    }
    if (password != null && password.isNotEmpty) {
      await user.updatePassword(password);
    }
    if (name != null && name.isNotEmpty && name != user.displayName) {
      await user.updateDisplayName(name);
    }

    final resolvedAvatar = await _resolveAvatar(user.uid, avatar);

    Map<String, dynamic> mergedAdditionalData = const <String, dynamic>{};
    try {
      final existingDoc = await _firestore.collection('users').doc(user.uid).get();
      final existingAdditional = Map<String, dynamic>.from(
        (existingDoc.data()?['additional_data'] as Map?) ?? const <String, dynamic>{},
      );
      mergedAdditionalData = <String, dynamic>{
        ...existingAdditional,
        ...?additionalData,
      };
    } catch (_) {
      mergedAdditionalData = additionalData ?? const <String, dynamic>{};
    }

    await _firestore.collection('users').doc(user.uid).set({
      if (name != null && name.isNotEmpty) 'name': name,
      if (email != null && email.isNotEmpty) 'email': email,
      if (phoneNumber != null && phoneNumber.isNotEmpty) 'phone': phoneNumber,
      if (resolvedAvatar != null) 'avatar': resolvedAvatar,
      if (additionalData != null) 'additional_data': mergedAdditionalData,
      'email_verified': user.emailVerified,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final profile = await _syncAndReadUserProfile(
      user,
      forceEmail: email,
      forceName: name,
      forcePhone: phoneNumber,
      forceAvatar: resolvedAvatar,
      forceAdditionalData: mergedAdditionalData,
    );
    await _cache.write(_profileCacheKey(user.uid), jsonEncode(profile.toJson()));
    return profile;
  }

  Future<void> signOut() async {
    final uid = _auth.currentUser?.uid;
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
    if (uid != null) {
      await _cache.remove(_profileCacheKey(uid));
    }
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(code: 'user-not-found', message: 'No logged in user');
    }
    if (!user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  Future<UserModel?> refreshCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    await user.reload();
    final refreshed = _auth.currentUser ?? user;
    final profile = await getCurrentUserProfile();
    return profile ?? _fallbackUserModel(refreshed);
  }

  String _profileCacheKey(String uid) => 'cached_profile_$uid';

  Future<UserModel> _syncAndReadUserProfile(
    User user, {
    String? forceName,
    String? forceEmail,
    String? forcePhone,
    String? forceAvatar,
    Map<String, dynamic>? forceAdditionalData,
  }) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final existing = await docRef.get();
    final existingData = existing.data();
    final fallbackName = user.displayName ?? user.email?.split('@').first ?? 'User';

    final createdAt = existingData?['created_at'] ?? Timestamp.now();
    await docRef.set({
      'uid': user.uid,
      'name': forceName ?? existingData?['name'] ?? fallbackName,
      'email': forceEmail ?? existingData?['email'] ?? user.email,
      'phone': forcePhone ?? existingData?['phone'] ?? user.phoneNumber,
      'avatar': forceAvatar ?? existingData?['avatar'] ?? user.photoURL,
      'email_verified': user.emailVerified,
      'additional_data': forceAdditionalData ?? existingData?['additional_data'] ?? <String, dynamic>{},
      'role': existingData?['role'] ?? 'dispatcher',
      'created_at': createdAt,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final updated = await docRef.get();
    final json = updated.data() ?? <String, dynamic>{};

    return UserModel(
      id: user.uid,
      uid: user.uid,
      name: (json['name'] as String?) ?? fallbackName,
      email: (json['email'] as String?) ?? user.email ?? '',
      avatar: json['avatar'] as String?,
      phoneNumber: json['phone']?.toString() ?? user.phoneNumber,
      emailVerified: user.emailVerified || json['email_verified'] == true,
      additionalData: Map<String, dynamic>.from((json['additional_data'] as Map?) ?? const <String, dynamic>{}),
      role: json['role'] as String?,
      createdAt: _parseCreatedAt(json['created_at']),
    );
  }

  DateTime _parseCreatedAt(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  UserModel _fallbackUserModel(
    User user, {
    String? name,
    String? email,
    String? phone,
    String? avatar,
    Map<String, dynamic>? additionalData,
  }) {
    return UserModel(
      id: user.uid,
      uid: user.uid,
      name: name ?? user.displayName ?? user.email?.split('@').first ?? 'User',
      email: email ?? user.email ?? '',
      avatar: avatar ?? user.photoURL,
      phoneNumber: phone ?? user.phoneNumber,
      emailVerified: user.emailVerified,
      additionalData: additionalData ?? const {},
      role: 'dispatcher',
      createdAt: DateTime.now(),
    );
  }

  Future<String?> _resolveAvatar(String uid, String? avatar) async {
    if (avatar == null || avatar.isEmpty) return null;
    if (avatar.startsWith('http')) return avatar;
    if (kIsWeb) return avatar;

    final file = File(avatar);
    if (!await file.exists()) {
      throw FirebaseException(plugin: 'firebase_storage', message: 'Selected avatar file was not found.');
    }

    final dot = avatar.lastIndexOf('.');
    final ext = dot >= 0 ? avatar.substring(dot + 1).toLowerCase() : 'jpg';
    final ref = _storage.ref().child('users/$uid/profile/avatar_${DateTime.now().millisecondsSinceEpoch}.$ext');
    final task = await ref.putFile(file);
    return task.ref.getDownloadURL();
  }
}
