part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthAppStarted extends AuthEvent {
  const AuthAppStarted();
}

class AuthNavigateRequested extends AuthEvent {
  const AuthNavigateRequested(this.view);

  final AuthView view;

  @override
  List<Object?> get props => [view];
}

class AuthOnboardingPageChanged extends AuthEvent {
  const AuthOnboardingPageChanged(this.page);

  final int page;

  @override
  List<Object?> get props => [page];
}

class AuthOnboardingCompleted extends AuthEvent {
  const AuthOnboardingCompleted();
}

class AuthPhoneNumberSubmitted extends AuthEvent {
  const AuthPhoneNumberSubmitted({
    required this.countryCode,
    required this.phoneNumber,
  });

  final String countryCode;
  final String phoneNumber;

  @override
  List<Object?> get props => [countryCode, phoneNumber];
}

class AuthOtpSubmitted extends AuthEvent {
  const AuthOtpSubmitted(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}

class AuthOtpResendRequested extends AuthEvent {
  const AuthOtpResendRequested();
}

class AuthOtpTimerTicked extends AuthEvent {
  const AuthOtpTimerTicked();
}

class AuthRegistrationSubmitted extends AuthEvent {
  const AuthRegistrationSubmitted({
    required this.fullName,
    required this.email,
    required this.city,
    required this.pincode,
  });

  final String fullName;
  final String email;
  final String city;
  final String pincode;

  @override
  List<Object?> get props => [fullName, email, city, pincode];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthMessageCleared extends AuthEvent {
  const AuthMessageCleared();
}
