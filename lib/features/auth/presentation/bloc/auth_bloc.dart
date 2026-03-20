import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/auth_repository.dart';
import '../../domain/auth_models.dart';

// Events
abstract class AuthEvent extends Equatable {
  @override
  List<Object?> get props => [];
}
class AuthCheckRequested extends AuthEvent {}
class AuthLoginRequested extends AuthEvent {
  final String email, password;
  AuthLoginRequested(this.email, this.password);
  @override List<Object?> get props => [email, password];
}
class AuthRegisterRequested extends AuthEvent {
  final String name, email, password;
  AuthRegisterRequested(this.name, this.email, this.password);
  @override List<Object?> get props => [name, email, password];
}
class AuthGoogleSignInRequested extends AuthEvent {}
class AuthLogoutRequested extends AuthEvent {}

// States
abstract class AuthState extends Equatable {
  @override List<Object?> get props => [];
}
class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}
class AuthAuthenticated extends AuthState {
  final UserModel user;
  AuthAuthenticated(this.user);
  @override List<Object?> get props => [user];
}
class AuthUnauthenticated extends AuthState {}
class AuthFailure extends AuthState {
  final String message;
  AuthFailure(this.message);
  @override List<Object?> get props => [message];
}

// Bloc
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repository;

  AuthBloc(this._repository) : super(AuthInitial()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthLoginRequested>(_onLogin);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthGoogleSignInRequested>(_onGoogleSignIn);
    on<AuthLogoutRequested>(_onLogout);
  }

  Future<void> _onCheck(AuthCheckRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final user = await _repository.getCurrentUser() ?? await _repository.getCachedUser();
      if (user != null) {
        emit(AuthAuthenticated(user));
      } else {
        emit(AuthUnauthenticated());
      }
    } catch (_) {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onLogin(AuthLoginRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final auth = await _repository.login(event.email, event.password);
      emit(AuthAuthenticated(auth.user));
    } catch (e) {
      emit(AuthFailure(_parseError(e)));
    }
  }

  Future<void> _onRegister(AuthRegisterRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final auth = await _repository.register(event.name, event.email, event.password);
      emit(AuthAuthenticated(auth.user));
    } catch (e) {
      emit(AuthFailure(_parseError(e)));
    }
  }

  Future<void> _onGoogleSignIn(AuthGoogleSignInRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final auth = await _repository.signInWithGoogle();
      emit(AuthAuthenticated(auth.user));
    } catch (e) {
      emit(AuthFailure(_parseError(e)));
    }
  }

  Future<void> _onLogout(AuthLogoutRequested event, Emitter<AuthState> emit) async {
    await _repository.logout();
    emit(AuthUnauthenticated());
  }

  String _parseError(dynamic e) {
    if (e is FirebaseAuthException) {
      final code = e.code.toLowerCase();
      final rawMessage = (e.message ?? '').toLowerCase();
      if (code == 'configuration-not-found' || rawMessage.contains('configuration_not_found')) {
        return 'Firebase Auth is not configured for this app yet. Enable Email/Password sign-in in Firebase Console.';
      }
      switch (code) {
        case 'user-not-found':
        case 'wrong-password':
          return 'Invalid email or password';
        case 'email-already-in-use':
          return 'Email already registered';
        case 'network-request-failed':
          return 'No internet connection. Please check your network.';
        case 'too-many-requests':
          return 'Too many attempts. Try again later.';
        case 'invalid-api-key':
          return 'Firebase API key is invalid for this app configuration.';
        case 'sign_in_canceled':
          return 'Google sign-in canceled.';
        case 'popup-closed-by-user':
          return 'Google sign-in popup closed before completion.';
        case 'account-exists-with-different-credential':
          return 'This email is already registered with another sign-in method.';
        default:
          return e.message ?? 'Authentication failed. Please try again.';
      }
    }
    if (e is FirebaseException) {
      final code = e.code.toLowerCase();
      if (code == 'permission-denied') {
        return 'Firestore permission denied. Update Firebase rules for users collection.';
      }
      if (code == 'unavailable') {
        return 'Firebase service is temporarily unavailable. Please try again.';
      }
    }
    if (e.toString().contains('SocketException') || e.toString().contains('ConnectTimeout')) {
      return 'No internet connection. Please check your network.';
    }
    if (e.toString().contains('403') || e.toString().contains('401')) {
      return 'Invalid email or password';
    }
    return 'Something went wrong. Please try again.';
  }
}
