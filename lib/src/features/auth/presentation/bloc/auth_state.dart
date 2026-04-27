part of 'auth_bloc.dart';

enum AuthStatus { idle, loading, success, failure }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.loading,
    this.view = AuthView.splash,
    this.session,
    this.otpChallenge,
    this.message,
    this.onboardingPage = 0,
    this.phoneNumber,
    this.countryCode = '+91',
    this.isExistingUser = false,
    this.otpSecondsRemaining = 0,
  });

  final AuthStatus status;
  final AuthView view;
  final AuthSession? session;
  final OtpChallenge? otpChallenge;
  final String? message;
  final int onboardingPage;
  final String? phoneNumber;
  final String? countryCode;
  final bool isExistingUser;
  final int otpSecondsRemaining;

  bool get isBusy => status == AuthStatus.loading;

  AuthState copyWith({
    AuthStatus? status,
    AuthView? view,
    AuthSession? session,
    OtpChallenge? otpChallenge,
    String? message,
    int? onboardingPage,
    String? phoneNumber,
    String? countryCode,
    bool? isExistingUser,
    int? otpSecondsRemaining,
    bool clearMessage = false,
    bool clearSession = false,
    bool clearOtpChallenge = false,
    bool clearPhoneNumber = false,
    bool clearCountryCode = false,
    bool clearExistingUser = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      view: view ?? this.view,
      session: clearSession ? null : (session ?? this.session),
      otpChallenge:
          clearOtpChallenge ? null : (otpChallenge ?? this.otpChallenge),
      message: clearMessage ? null : (message ?? this.message),
      onboardingPage: onboardingPage ?? this.onboardingPage,
      phoneNumber: clearPhoneNumber ? null : (phoneNumber ?? this.phoneNumber),
      countryCode:
          clearCountryCode ? '+91' : (countryCode ?? this.countryCode),
      isExistingUser:
          clearExistingUser ? false : (isExistingUser ?? this.isExistingUser),
      otpSecondsRemaining: otpSecondsRemaining ?? this.otpSecondsRemaining,
    );
  }

  @override
  List<Object?> get props => [
        status,
        view,
        session,
        otpChallenge,
        message,
        onboardingPage,
        phoneNumber,
        countryCode,
        isExistingUser,
        otpSecondsRemaining,
      ];
}
