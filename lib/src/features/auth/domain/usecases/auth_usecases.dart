import '../entities/auth_models.dart';
import '../repositories/auth_repository.dart';

class AuthUseCases {
  const AuthUseCases({
    required this.restoreSession,
    required this.isPhoneRegistered,
    required this.loginWithEmail,
    required this.requestOtp,
    required this.verifyPhoneLoginOtp,
    required this.verifyOtpChallenge,
    required this.requestPasswordReset,
    required this.verifyPasswordResetOtp,
    required this.resetPassword,
    required this.registerUser,
    required this.registerPhoneUser,
    required this.signInWithProvider,
    required this.refreshSession,
    required this.clearSession,
  });

  factory AuthUseCases.fromRepository(AuthRepository repository) {
    return AuthUseCases(
      restoreSession: RestoreSession(repository),
      isPhoneRegistered: IsPhoneRegistered(repository),
      loginWithEmail: LoginWithEmail(repository),
      requestOtp: RequestOtp(repository),
      verifyPhoneLoginOtp: VerifyPhoneLoginOtp(repository),
      verifyOtpChallenge: VerifyOtpChallenge(repository),
      requestPasswordReset: RequestPasswordReset(repository),
      verifyPasswordResetOtp: VerifyPasswordResetOtp(repository),
      resetPassword: ResetPassword(repository),
      registerUser: RegisterUser(repository),
      registerPhoneUser: RegisterPhoneUser(repository),
      signInWithProvider: SignInWithProvider(repository),
      refreshSession: RefreshSession(repository),
      clearSession: ClearSession(repository),
    );
  }

  final RestoreSession restoreSession;
  final IsPhoneRegistered isPhoneRegistered;
  final LoginWithEmail loginWithEmail;
  final RequestOtp requestOtp;
  final VerifyPhoneLoginOtp verifyPhoneLoginOtp;
  final VerifyOtpChallenge verifyOtpChallenge;
  final RequestPasswordReset requestPasswordReset;
  final VerifyPasswordResetOtp verifyPasswordResetOtp;
  final ResetPassword resetPassword;
  final RegisterUser registerUser;
  final RegisterPhoneUser registerPhoneUser;
  final SignInWithProvider signInWithProvider;
  final RefreshSession refreshSession;
  final ClearSession clearSession;
}

class RestoreSession {
  const RestoreSession(this._repository);

  final AuthRepository _repository;

  Future<AuthSession?> call() => _repository.restoreSession();
}

class LoginWithEmail {
  const LoginWithEmail(this._repository);

  final AuthRepository _repository;

  Future<AuthSession> call({
    required String email,
    required String password,
  }) {
    return _repository.loginWithEmail(email: email, password: password);
  }
}

class IsPhoneRegistered {
  const IsPhoneRegistered(this._repository);

  final AuthRepository _repository;

  Future<bool> call(String phone) => _repository.isPhoneRegistered(phone);
}

class RequestOtp {
  const RequestOtp(this._repository);

  final AuthRepository _repository;

  Future<OtpChallenge> call({
    required String phone,
    required OtpFlow flow,
    AppRole? role,
  }) {
    return _repository.requestOtp(phone: phone, flow: flow, role: role);
  }
}

class VerifyPhoneLoginOtp {
  const VerifyPhoneLoginOtp(this._repository);

  final AuthRepository _repository;

  Future<AuthSession> call({
    required String challengeId,
    required String code,
  }) {
    return _repository.verifyPhoneLoginOtp(
      challengeId: challengeId,
      code: code,
    );
  }
}

class VerifyOtpChallenge {
  const VerifyOtpChallenge(this._repository);

  final AuthRepository _repository;

  Future<void> call({
    required String challengeId,
    required String code,
    required OtpFlow flow,
  }) {
    return _repository.verifyOtpChallenge(
      challengeId: challengeId,
      code: code,
      flow: flow,
    );
  }
}

class RequestPasswordReset {
  const RequestPasswordReset(this._repository);

  final AuthRepository _repository;

  Future<OtpChallenge> call({required String phone}) {
    return _repository.requestPasswordReset(phone: phone);
  }
}

class VerifyPasswordResetOtp {
  const VerifyPasswordResetOtp(this._repository);

  final AuthRepository _repository;

  Future<void> call({
    required String challengeId,
    required String code,
  }) {
    return _repository.verifyPasswordResetOtp(
      challengeId: challengeId,
      code: code,
    );
  }
}

class ResetPassword {
  const ResetPassword(this._repository);

  final AuthRepository _repository;

  Future<void> call({
    required String phone,
    required String newPassword,
  }) {
    return _repository.resetPassword(phone: phone, newPassword: newPassword);
  }
}

class RegisterUser {
  const RegisterUser(this._repository);

  final AuthRepository _repository;

  Future<AuthSession> call(RegistrationRequest request) {
    return _repository.registerUser(request);
  }
}

class RegisterPhoneUser {
  const RegisterPhoneUser(this._repository);

  final AuthRepository _repository;

  Future<AuthSession> call(UserRegistrationData request) {
    return _repository.registerPhoneUser(request);
  }
}

class SignInWithProvider {
  const SignInWithProvider(this._repository);

  final AuthRepository _repository;

  Future<AuthSession> call(AuthProviderOption provider) {
    return _repository.signInWithProvider(provider);
  }
}

class RefreshSession {
  const RefreshSession(this._repository);

  final AuthRepository _repository;

  Future<AuthTokens> call({required String refreshToken}) {
    return _repository.refreshSession(refreshToken: refreshToken);
  }
}

class ClearSession {
  const ClearSession(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.clearSession();
}
