import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/auth_repository.dart';
import '../../../features/auth/domain/auth_models.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AppAuthRepository _repo;
  StreamSubscription<User?>? _subscription;

  AuthCubit(this._repo) : super(AuthState.initial()) {
    _subscription = _repo.authStateChanges().listen((_) async {
      await hydrate();
    });
  }

  Future<void> hydrate() async {
    emit(state.copyWith(isLoading: true, clearError: true, clearMessage: true));
    try {
      final user = await _repo.getCurrentUserProfile();
      emit(state.copyWith(isLoading: false, user: user, clearError: true, clearMessage: true));
    } catch (e) {
      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser != null) {
        emit(
          state.copyWith(
            isLoading: false,
            user: _fallbackUserModel(firebaseUser),
            clearError: true,
            clearMessage: true,
          ),
        );
      } else {
        emit(state.copyWith(isLoading: false, error: _mapError(e), user: null, clearMessage: true));
      }
    }
  }

  Future<bool> signIn(String email, String password) async {
    emit(state.copyWith(isLoading: true, clearError: true, clearMessage: true));
    try {
      final user = await _repo.signIn(email, password);
      emit(
        state.copyWith(
          isLoading: false,
          user: user,
          clearError: true,
          message: user.emailVerified ? null : 'Please verify your email address to secure your account.',
        ),
      );
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: _mapError(e), clearMessage: true));
      return false;
    }
  }

  Future<bool> signUp({required String name, required String email, required String password}) async {
    emit(state.copyWith(isLoading: true, clearError: true, clearMessage: true));
    try {
      final user = await _repo.signUp(name: name, email: email, password: password);
      emit(
        state.copyWith(
          isLoading: false,
          user: user,
          clearError: true,
          message: 'Account created. Verification email has been sent.',
        ),
      );
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: _mapError(e), clearMessage: true));
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    emit(state.copyWith(isLoading: true, clearError: true, clearMessage: true));
    try {
      final user = await _repo.signInWithGoogle();
      emit(state.copyWith(isLoading: false, user: user, clearError: true, clearMessage: true));
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: _mapError(e), clearMessage: true));
      return false;
    }
  }

  Future<bool> updateProfile({
    String? email,
    String? password,
    String? currentPassword,
    String? phoneNumber,
    String? name,
    String? avatar,
    Map<String, dynamic>? additionalData,
  }) async {
    emit(state.copyWith(isLoading: true, clearError: true, clearMessage: true));
    try {
      final user = await _repo.updateProfile(
        email: email,
        password: password,
        currentPassword: currentPassword,
        phoneNumber: phoneNumber,
        name: name,
        avatar: avatar,
        additionalData: additionalData,
      );
      emit(state.copyWith(isLoading: false, user: user, clearError: true, message: 'Profile updated.'));
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: _mapError(e), clearMessage: true));
      return false;
    }
  }

  Future<bool> sendVerificationEmail() async {
    emit(state.copyWith(isLoading: true, clearError: true, clearMessage: true));
    try {
      await _repo.sendEmailVerification();
      final refreshed = await _repo.refreshCurrentUserProfile();
      emit(state.copyWith(
        isLoading: false,
        user: refreshed,
        clearError: true,
        message: 'Verification email sent. Please check your inbox.',
      ));
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: _mapError(e), clearMessage: true));
      return false;
    }
  }

  Future<bool> refreshProfile() async {
    emit(state.copyWith(isLoading: true, clearError: true, clearMessage: true));
    try {
      final refreshed = await _repo.refreshCurrentUserProfile();
      emit(state.copyWith(isLoading: false, user: refreshed, clearError: true, message: 'Profile refreshed.'));
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: _mapError(e), clearMessage: true));
      return false;
    }
  }

  Future<bool> signOut() async {
    emit(state.copyWith(isLoading: true, clearError: true, clearMessage: true));
    try {
      await _repo.signOut();
      emit(AuthState.initial());
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: _mapError(e), clearMessage: true));
      return false;
    }
  }

  String _mapError(dynamic e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-credential':
        case 'invalid-login-credentials':
        case 'wrong-password':
        case 'user-not-found':
          return 'Invalid email or password.';
        case 'channel-error':
          return 'Login failed. Check Firebase setup and try again.';
        case 'operation-not-allowed':
          return 'Email/Password sign-in is disabled in Firebase. Enable it in Authentication settings.';
        case 'configuration-not-found':
          return 'Firebase Auth configuration is missing for this app.';
        case 'email-already-in-use':
          return 'Email is already registered.';
        case 'network-request-failed':
          return 'Network error. Please check internet connection.';
        case 'permission-denied':
          return 'Firebase permissions denied. Check Firestore rules.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait and try again.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'invalid-email':
          return 'Email format is invalid.';
        case 'weak-password':
          return 'Password is too weak.';
        case 'requires-recent-login':
          return 'Please sign in again to perform this action.';
        case 'sign_in_canceled':
        case 'popup-closed-by-user':
          return 'Google sign-in cancelled.';
        default:
          return e.message ?? 'Authentication error.';
      }
    }
    return e.toString();
  }

  UserModel _fallbackUserModel(User user) {
    final email = user.email ?? '';
    final fallbackName = user.displayName ?? (email.isNotEmpty ? email.split('@').first : 'User');
    return UserModel(
      id: user.uid,
      uid: user.uid,
      name: fallbackName,
      email: email,
      avatar: user.photoURL,
      phoneNumber: user.phoneNumber,
      emailVerified: user.emailVerified,
      additionalData: const <String, dynamic>{},
      role: 'dispatcher',
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
