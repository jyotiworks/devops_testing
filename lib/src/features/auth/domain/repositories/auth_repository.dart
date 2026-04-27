import '../entities/auth_models.dart';

class AuthException implements Exception {
  AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AuthRepository {
  Future<AuthSession?> restoreSession();

  Future<bool> isPhoneRegistered(String phone);

  Future<AuthSession> loginWithEmail({
    required String email,
    required String password,
  });

  Future<OtpChallenge> requestOtp({
    required String phone,
    required OtpFlow flow,
    AppRole? role,
  });

  Future<AuthSession> verifyPhoneLoginOtp({
    required String challengeId,
    required String code,
  });

  Future<void> verifyOtpChallenge({
    required String challengeId,
    required String code,
    required OtpFlow flow,
  });

  Future<OtpChallenge> requestPasswordReset({required String phone});

  Future<void> verifyPasswordResetOtp({
    required String challengeId,
    required String code,
  });

  Future<void> resetPassword({
    required String phone,
    required String newPassword,
  });

  Future<AuthSession> registerUser(RegistrationRequest request);

  Future<AuthSession> registerPhoneUser(UserRegistrationData request);

  Future<AuthSession> signInWithProvider(AuthProviderOption provider);

  Future<AuthTokens> refreshSession({required String refreshToken});

  Future<void> clearSession();
}
