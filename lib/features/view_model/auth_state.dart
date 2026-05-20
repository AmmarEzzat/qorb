abstract class AuthState {}

class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}

class AuthSuccess extends AuthState {
  final String role;
  AuthSuccess(this.role);
}

// ✅ State جديد خاص بحفظ الـ profile
class ProfileSaved extends AuthState {
  final String role;
  ProfileSaved(this.role);
}

class AuthError extends AuthState {
  final String message;
  AuthError(this.message);
}