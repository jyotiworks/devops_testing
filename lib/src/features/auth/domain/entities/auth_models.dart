import 'package:equatable/equatable.dart';

enum AppRole { rider, driver, admin }

extension AppRoleX on AppRole {
  String get label => switch (this) {
        AppRole.rider => 'Rider',
        AppRole.driver => 'Driver',
        AppRole.admin => 'Admin',
      };

  String get description => switch (this) {
        AppRole.rider => 'Book rides and manage trip requests.',
        AppRole.driver => 'Accept jobs and complete driver verification.',
        AppRole.admin => 'Supervise onboarding and marketplace operations.',
      };
}

enum AuthView {
  splash,
  onboarding,
  login,
  otpVerification,
  register,
  home,
}

enum OtpFlow { phoneLogin, resetPassword }

enum AuthProviderOption { email, phoneOtp, google, apple }

extension AuthProviderOptionX on AuthProviderOption {
  String get label => switch (this) {
        AuthProviderOption.email => 'Email',
        AuthProviderOption.phoneOtp => 'Phone OTP',
        AuthProviderOption.google => 'Google',
        AuthProviderOption.apple => 'Apple',
      };
}

enum DriverDocumentType {
  license,
  governmentId,
  vehicleRegistration,
  insurance,
}

extension DriverDocumentTypeX on DriverDocumentType {
  String get title => switch (this) {
        DriverDocumentType.license => 'Driving License',
        DriverDocumentType.governmentId => 'Government ID',
        DriverDocumentType.vehicleRegistration => 'Vehicle Papers',
        DriverDocumentType.insurance => 'Insurance Proof',
      };

  String get helper => switch (this) {
        DriverDocumentType.license => 'Front and back of a valid commercial license',
        DriverDocumentType.governmentId => 'Passport, Aadhaar, or government-issued identity',
        DriverDocumentType.vehicleRegistration => 'RC book or registration certificate',
        DriverDocumentType.insurance => 'An active policy for the vehicle',
      };
}

class DriverDocument extends Equatable {
  const DriverDocument({
    required this.type,
    required this.fileName,
    required this.uploadedAt,
    this.verified = false,
  });

  final DriverDocumentType type;
  final String fileName;
  final DateTime uploadedAt;
  final bool verified;

  @override
  List<Object?> get props => [type, fileName, uploadedAt, verified];
}

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    required this.isPhoneVerified,
    this.driverDocuments = const <DriverDocument>[],
    this.vehicleModel,
    this.vehicleNumber,
    this.city,
    this.pincode,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final AppRole role;
  final bool isPhoneVerified;
  final List<DriverDocument> driverDocuments;
  final String? vehicleModel;
  final String? vehicleNumber;
  final String? city;
  final String? pincode;

  AppUser copyWith({
    String? fullName,
    String? email,
    String? phone,
    AppRole? role,
    bool? isPhoneVerified,
    List<DriverDocument>? driverDocuments,
    String? vehicleModel,
    String? vehicleNumber,
    String? city,
    String? pincode,
  }) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
      driverDocuments: driverDocuments ?? this.driverDocuments,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      city: city ?? this.city,
      pincode: pincode ?? this.pincode,
    );
  }

  @override
  List<Object?> get props => [
        id,
        fullName,
        email,
        phone,
        role,
        isPhoneVerified,
        driverDocuments,
        vehicleModel,
        vehicleNumber,
        city,
        pincode,
      ];
}

class AuthTokens extends Equatable {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  Duration get remaining => expiresAt.difference(DateTime.now());

  @override
  List<Object?> get props => [accessToken, refreshToken, expiresAt];
}

class AuthSession extends Equatable {
  const AuthSession({
    required this.user,
    required this.tokens,
  });

  final AppUser user;
  final AuthTokens tokens;

  AuthSession copyWith({
    AppUser? user,
    AuthTokens? tokens,
  }) {
    return AuthSession(
      user: user ?? this.user,
      tokens: tokens ?? this.tokens,
    );
  }

  @override
  List<Object?> get props => [user, tokens];
}

class RegistrationRequest extends Equatable {
  const RegistrationRequest({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    required this.role,
    this.vehicleModel,
    this.vehicleNumber,
    this.documents = const <DriverDocument>[],
  });

  final String fullName;
  final String email;
  final String phone;
  final String password;
  final AppRole role;
  final String? vehicleModel;
  final String? vehicleNumber;
  final List<DriverDocument> documents;

  @override
  List<Object?> get props => [
        fullName,
        email,
        phone,
        password,
        role,
        vehicleModel,
        vehicleNumber,
        documents,
      ];
}

class OtpChallenge extends Equatable {
  const OtpChallenge({
    required this.challengeId,
    required this.destination,
    required this.flow,
    this.role,
  });

  final String challengeId;
  final String destination;
  final OtpFlow flow;
  final AppRole? role;

  @override
  List<Object?> get props => [challengeId, destination, flow, role];
}

class UserRegistrationData extends Equatable {
  const UserRegistrationData({
    required this.fullName,
    required this.email,
    required this.city,
    required this.pincode,
    required this.phone,
  });

  final String fullName;
  final String email;
  final String city;
  final String pincode;
  final String phone;

  @override
  List<Object?> get props => [fullName, email, city, pincode, phone];
}
