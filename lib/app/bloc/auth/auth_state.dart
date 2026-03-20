import '../../../features/auth/domain/auth_models.dart';

class AuthState {
  static const Object _noValue = Object();

  final bool isLoading;
  final UserModel? user;
  final String? error;
  final String? message;

  const AuthState({
    required this.isLoading,
    required this.user,
    required this.error,
    required this.message,
  });

  factory AuthState.initial() => const AuthState(
        isLoading: false,
        user: null,
        error: null,
        message: null,
      );

  AuthState copyWith({
    bool? isLoading,
    Object? user = _noValue,
    String? error,
    String? message,
    bool clearError = false,
    bool clearMessage = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: identical(user, _noValue) ? this.user : user as UserModel?,
      error: clearError ? null : (error ?? this.error),
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  bool get isAuthenticated => user != null;
}
