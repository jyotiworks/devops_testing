import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/auth_models.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/auth_usecases.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthUseCases useCases})
      : _useCases = useCases,
        super(const AuthState()) {
    on<AuthAppStarted>(_onAppStarted);
    on<AuthNavigateRequested>(_onNavigateRequested);
    on<AuthOnboardingPageChanged>(_onOnboardingPageChanged);
    on<AuthOnboardingCompleted>(_onOnboardingCompleted);
    on<AuthPhoneNumberSubmitted>(_onPhoneNumberSubmitted);
    on<AuthOtpSubmitted>(_onOtpSubmitted);
    on<AuthOtpResendRequested>(_onOtpResendRequested);
    on<AuthOtpTimerTicked>(_onOtpTimerTicked);
    on<AuthRegistrationSubmitted>(_onRegistrationSubmitted);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthMessageCleared>(_onMessageCleared);
  }

  final AuthUseCases _useCases;
  Timer? _otpTimer;

  Future<void> _onAppStarted(
    AuthAppStarted event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(
      status: AuthStatus.loading,
      view: AuthView.splash,
      clearMessage: true,
    ));
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    final restoredSession = await _useCases.restoreSession();
    if (restoredSession != null) {
      emit(state.copyWith(
        status: AuthStatus.success,
        view: AuthView.home,
        session: restoredSession,
        message:
            'Welcome back, ${restoredSession.user.fullName.split(' ').first}.',
      ));
      return;
    }
    emit(state.copyWith(
      status: AuthStatus.idle,
      view: AuthView.onboarding,
      clearMessage: true,
    ));
  }

  void _onNavigateRequested(
    AuthNavigateRequested event,
    Emitter<AuthState> emit,
  ) {
    final clearOtpState =
        event.view == AuthView.onboarding || event.view == AuthView.login;
    emit(state.copyWith(
      view: event.view,
      status: AuthStatus.idle,
      clearMessage: true,
      clearOtpChallenge: clearOtpState,
      clearPhoneNumber: clearOtpState,
      clearCountryCode: clearOtpState,
      clearExistingUser: clearOtpState,
      otpSecondsRemaining: clearOtpState ? 0 : state.otpSecondsRemaining,
    ));
  }

  void _onOnboardingPageChanged(
    AuthOnboardingPageChanged event,
    Emitter<AuthState> emit,
  ) {
    emit(state.copyWith(onboardingPage: event.page));
  }

  void _onOnboardingCompleted(
    AuthOnboardingCompleted event,
    Emitter<AuthState> emit,
  ) {
    emit(state.copyWith(
      view: AuthView.login,
      status: AuthStatus.idle,
      clearMessage: true,
    ));
  }

  Future<void> _onPhoneNumberSubmitted(
    AuthPhoneNumberSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, clearMessage: true));
    final fullPhone = '${event.countryCode}${event.phoneNumber.trim()}';
    try {
      final isExisting = await _useCases.isPhoneRegistered(fullPhone);
      final challenge = await _useCases.requestOtp(
        phone: fullPhone,
        flow: OtpFlow.phoneLogin,
        role: AppRole.rider,
      );
      emit(state.copyWith(
        status: AuthStatus.success,
        view: AuthView.otpVerification,
        otpChallenge: challenge,
        phoneNumber: event.phoneNumber.trim(),
        countryCode: event.countryCode,
        isExistingUser: isExisting,
        otpSecondsRemaining: 30,
        message: 'OTP sent to $fullPhone. Use 2468 for this demo.',
      ));
      _startOtpTimer();
    } on AuthException catch (error) {
      emit(state.copyWith(status: AuthStatus.failure, message: error.message));
    } catch (_) {
      emit(state.copyWith(
        status: AuthStatus.failure,
        message: 'Unable to send OTP right now.',
      ));
    }
  }

  Future<void> _onOtpSubmitted(
    AuthOtpSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final challenge = state.otpChallenge;
    if (challenge == null) {
      emit(state.copyWith(
        status: AuthStatus.failure,
        message: 'Please request a new OTP.',
      ));
      return;
    }

    emit(state.copyWith(status: AuthStatus.loading, clearMessage: true));
    try {
      if (state.isExistingUser) {
        final session = await _useCases.verifyPhoneLoginOtp(
          challengeId: challenge.challengeId,
          code: event.code,
        );
        _stopOtpTimer();
        emit(state.copyWith(
          status: AuthStatus.success,
          view: AuthView.home,
          session: session,
          clearOtpChallenge: true,
          otpSecondsRemaining: 0,
          message: 'Welcome back, ${session.user.fullName.split(' ').first}.',
        ));
        return;
      }

      await _useCases.verifyOtpChallenge(
        challengeId: challenge.challengeId,
        code: event.code,
        flow: OtpFlow.phoneLogin,
      );
      _stopOtpTimer();
      emit(state.copyWith(
        status: AuthStatus.success,
        view: AuthView.register,
        clearOtpChallenge: true,
        otpSecondsRemaining: 0,
        message: 'Phone verified. Complete your profile to continue.',
      ));
    } on AuthException catch (error) {
      emit(state.copyWith(status: AuthStatus.failure, message: error.message));
    } catch (_) {
      emit(state.copyWith(
        status: AuthStatus.failure,
        message: 'OTP verification failed. Please try again.',
      ));
    }
  }

  Future<void> _onOtpResendRequested(
    AuthOtpResendRequested event,
    Emitter<AuthState> emit,
  ) async {
    final phoneNumber = state.phoneNumber;
    final countryCode = state.countryCode;
    if (phoneNumber == null || countryCode == null) {
      emit(state.copyWith(
        status: AuthStatus.failure,
        message: 'Phone number missing. Start again.',
      ));
      return;
    }

    add(AuthPhoneNumberSubmitted(
      countryCode: countryCode,
      phoneNumber: phoneNumber,
    ));
  }

  void _onOtpTimerTicked(
    AuthOtpTimerTicked event,
    Emitter<AuthState> emit,
  ) {
    final next = state.otpSecondsRemaining - 1;
    if (next <= 0) {
      _stopOtpTimer();
      emit(state.copyWith(otpSecondsRemaining: 0));
      return;
    }
    emit(state.copyWith(otpSecondsRemaining: next));
  }

  Future<void> _onRegistrationSubmitted(
    AuthRegistrationSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final phoneNumber = state.phoneNumber;
    final countryCode = state.countryCode;
    if (phoneNumber == null || countryCode == null) {
      emit(state.copyWith(
        status: AuthStatus.failure,
        message: 'Phone verification expired. Start again.',
      ));
      return;
    }

    emit(state.copyWith(status: AuthStatus.loading, clearMessage: true));
    try {
      final session = await _useCases.registerPhoneUser(
        UserRegistrationData(
          fullName: event.fullName,
          email: event.email,
          city: event.city,
          pincode: event.pincode,
          phone: '$countryCode$phoneNumber',
        ),
      );
      emit(state.copyWith(
        status: AuthStatus.success,
        session: session,
        view: AuthView.home,
        message: 'Registration complete. Welcome to Drivars.',
      ));
    } on AuthException catch (error) {
      emit(state.copyWith(status: AuthStatus.failure, message: error.message));
    } catch (_) {
      emit(state.copyWith(
        status: AuthStatus.failure,
        message: 'Unable to complete registration.',
      ));
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    _stopOtpTimer();
    await _useCases.clearSession();
    emit(state.copyWith(
      status: AuthStatus.idle,
      view: AuthView.login,
      clearSession: true,
      clearMessage: true,
      clearOtpChallenge: true,
      clearPhoneNumber: true,
      clearCountryCode: true,
      clearExistingUser: true,
      otpSecondsRemaining: 0,
    ));
  }

  void _onMessageCleared(
    AuthMessageCleared event,
    Emitter<AuthState> emit,
  ) {
    emit(state.copyWith(clearMessage: true));
  }

  void _startOtpTimer() {
    _stopOtpTimer();
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      add(const AuthOtpTimerTicked());
    });
  }

  void _stopOtpTimer() {
    _otpTimer?.cancel();
    _otpTimer = null;
  }

  @override
  Future<void> close() {
    _stopOtpTimer();
    return super.close();
  }
}
