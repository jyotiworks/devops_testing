import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/auth_models.dart';
import '../../domain/repositories/auth_repository.dart';

class MockAuthRepositoryImpl implements AuthRepository {
  MockAuthRepositoryImpl();

  static const _usersStorageKey = 'auth_users_v1';
  static const _sessionStorageKey = 'auth_session_v1';

  final Map<String, _StoredUser> _usersByEmail = <String, _StoredUser>{};
  final Map<String, _OtpRecord> _otpStore = <String, _OtpRecord>{};
  final Random _random = Random();
  final Future<SharedPreferences> _prefs = SharedPreferences.getInstance();
  bool _didLoadUsers = false;

  @override
  Future<AuthSession?> restoreSession() async {
    await _ensureLoaded();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final prefs = await _prefs;
    final rawSession = prefs.getString(_sessionStorageKey);
    if (rawSession == null || rawSession.isEmpty) {
      return null;
    }
    final session = _sessionFromMap(
      jsonDecode(rawSession) as Map<String, dynamic>,
    );
    final refreshedUser =
        _usersByEmail[session.user.email.toLowerCase()]?.user ?? session.user;
    return session.copyWith(user: refreshedUser);
  }

  @override
  Future<bool> isPhoneRegistered(String phone) async {
    await _ensureLoaded();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _usersByEmail.values.any((entry) => entry.user.phone == phone.trim());
  }

  @override
  Future<AuthSession> loginWithEmail({
    required String email,
    required String password,
  }) async {
    await _ensureLoaded();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final stored = _usersByEmail[email.trim().toLowerCase()];
    if (stored == null || stored.password != password) {
      throw AuthException('Incorrect email or password.');
    }
    final session = _sessionFor(stored.user);
    await _persistSession(session);
    return session;
  }

  @override
  Future<OtpChallenge> requestOtp({
    required String phone,
    required OtpFlow flow,
    AppRole? role,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final normalizedPhone = phone.trim();
    final challengeId = 'otp-${_random.nextInt(999999)}';
    _otpStore[challengeId] = _OtpRecord(
      challengeId: challengeId,
      destination: normalizedPhone,
      code: '2468',
      flow: flow,
      role: role,
    );
    return OtpChallenge(
      challengeId: challengeId,
      destination: normalizedPhone,
      flow: flow,
      role: role,
    );
  }

  @override
  Future<AuthSession> verifyPhoneLoginOtp({
    required String challengeId,
    required String code,
  }) async {
    await _ensureLoaded();
    await Future<void>.delayed(const Duration(milliseconds: 650));
    final record = _readOtp(challengeId, code, OtpFlow.phoneLogin);
    final normalizedPhone = record.destination;

    final existing = _usersByEmail.values
        .map((entry) => entry.user)
        .where((user) => user.phone == normalizedPhone)
        .toList();

    if (existing.isEmpty) {
      throw AuthException('No existing account found for this phone number.');
    }

    final user = existing.first.copyWith(isPhoneVerified: true);

    _usersByEmail[user.email.toLowerCase()] = _StoredUser(
      user: user,
      password: 'OtpOnlyUser',
    );
    await _persistUsers();
    final session = _sessionFor(user);
    await _persistSession(session);
    return session;
  }

  @override
  Future<void> verifyOtpChallenge({
    required String challengeId,
    required String code,
    required OtpFlow flow,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    _readOtp(challengeId, code, flow);
  }

  @override
  Future<OtpChallenge> requestPasswordReset({required String phone}) async {
    await _ensureLoaded();
    final hasAccount =
        _usersByEmail.values.any((entry) => entry.user.phone == phone.trim());
    if (!hasAccount) {
      throw AuthException('No account found for that phone number.');
    }
    return requestOtp(phone: phone, flow: OtpFlow.resetPassword);
  }

  @override
  Future<void> verifyPasswordResetOtp({
    required String challengeId,
    required String code,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _readOtp(challengeId, code, OtpFlow.resetPassword);
  }

  @override
  Future<void> resetPassword({
    required String phone,
    required String newPassword,
  }) async {
    await _ensureLoaded();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    MapEntry<String, _StoredUser>? match;
    for (final entry in _usersByEmail.entries) {
      if (entry.value.user.phone == phone.trim()) {
        match = entry;
        break;
      }
    }
    if (match == null) {
      throw AuthException('Unable to reset password for this account.');
    }
    _usersByEmail[match.key] = _StoredUser(
      user: match.value.user,
      password: newPassword,
    );
    await _persistUsers();
  }

  @override
  Future<AuthSession> registerUser(RegistrationRequest request) async {
    await _ensureLoaded();
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final email = request.email.trim().toLowerCase();
    if (_usersByEmail.containsKey(email)) {
      throw AuthException('An account already exists for ${request.email}.');
    }
    if (request.role == AppRole.driver &&
        request.documents.length < DriverDocumentType.values.length) {
      throw AuthException('Upload all driver documents to continue.');
    }

    final user = AppUser(
      id: '${request.role.name}-${_random.nextInt(99999)}',
      fullName: request.fullName.trim(),
      email: email,
      phone: request.phone.trim(),
      role: request.role,
      isPhoneVerified: true,
      vehicleModel: request.vehicleModel,
      vehicleNumber: request.vehicleNumber,
      driverDocuments: request.documents,
    );

    _usersByEmail[email] = _StoredUser(user: user, password: request.password);
    await _persistUsers();
    final session = _sessionFor(user);
    await _persistSession(session);
    return session;
  }

  @override
  Future<AuthSession> registerPhoneUser(UserRegistrationData request) async {
    await _ensureLoaded();
    await Future<void>.delayed(const Duration(milliseconds: 850));
    final phone = request.phone.trim();
    final existingPhone =
        _usersByEmail.values.any((entry) => entry.user.phone == phone);
    if (existingPhone) {
      throw AuthException('An account already exists for this phone number.');
    }
    final email = request.email.trim().toLowerCase();
    if (_usersByEmail.containsKey(email)) {
      throw AuthException('An account already exists for ${request.email}.');
    }

    final user = AppUser(
      id: 'rider-${_random.nextInt(99999)}',
      fullName: request.fullName.trim(),
      email: email,
      phone: phone,
      role: AppRole.rider,
      isPhoneVerified: true,
      city: request.city.trim(),
      pincode: request.pincode.trim(),
    );

    _usersByEmail[email] = _StoredUser(user: user, password: 'otp-only-user');
    await _persistUsers();
    final session = _sessionFor(user);
    await _persistSession(session);
    return session;
  }

  @override
  Future<AuthSession> signInWithProvider(AuthProviderOption provider) async {
    await _ensureLoaded();
    await Future<void>.delayed(const Duration(milliseconds: 800));
    final suffix = provider.name;
    final user = AppUser(
      id: '$suffix-${_random.nextInt(99999)}',
      fullName: provider == AuthProviderOption.apple
          ? 'Apple Driver'
          : 'Google Rider',
      email: '$suffix${_random.nextInt(999)}@drivars.app',
      phone: '+9190000${10000 + _random.nextInt(89999)}',
      role:
          provider == AuthProviderOption.apple ? AppRole.driver : AppRole.rider,
      isPhoneVerified: true,
      vehicleModel:
          provider == AuthProviderOption.apple ? 'Toyota Etios' : null,
      vehicleNumber: provider == AuthProviderOption.apple ? 'KA01AB4321' : null,
      driverDocuments: provider == AuthProviderOption.apple
          ? DriverDocumentType.values
              .map(
                (type) => DriverDocument(
                  type: type,
                  fileName: '${type.name}_verified.pdf',
                  uploadedAt: DateTime.now(),
                  verified: true,
                ),
              )
              .toList()
          : const <DriverDocument>[],
    );
    _usersByEmail[user.email.toLowerCase()] = _StoredUser(
      user: user,
      password: 'social-user',
    );
    await _persistUsers();
    final session = _sessionFor(user);
    await _persistSession(session);
    return session;
  }

  @override
  Future<AuthTokens> refreshSession({required String refreshToken}) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    return AuthTokens(
      accessToken: 'jwt_access_${_random.nextInt(999999)}',
      refreshToken: refreshToken,
      expiresAt: DateTime.now().add(const Duration(minutes: 2)),
    );
  }

  @override
  Future<void> clearSession() async {
    final prefs = await _prefs;
    await prefs.remove(_sessionStorageKey);
  }

  Future<void> _ensureLoaded() async {
    if (_didLoadUsers) {
      return;
    }

    final prefs = await _prefs;
    final rawUsers = prefs.getString(_usersStorageKey);
    if (rawUsers != null && rawUsers.isNotEmpty) {
      final decoded = jsonDecode(rawUsers) as List<dynamic>;
      for (final item in decoded) {
        final stored = _storedUserFromMap(item as Map<String, dynamic>);
        _usersByEmail[stored.user.email.toLowerCase()] = stored;
      }
    }

    if (_usersByEmail.isEmpty) {
      _seedInitialUsers();
      await _persistUsers();
    }

    _didLoadUsers = true;
  }

  void _seedInitialUsers() {
    _usersByEmail['admin@drivars.app'] = _StoredUser(
      user: const AppUser(
        id: 'admin-1',
        fullName: 'Operations Admin',
        email: 'admin@drivars.app',
        phone: '+919876543210',
        role: AppRole.admin,
        isPhoneVerified: true,
        city: 'Bengaluru',
        pincode: '560001',
      ),
      password: 'Admin@123',
    );
  }

  Future<void> _persistUsers() async {
    final prefs = await _prefs;
    final payload = _usersByEmail.values.map(_storedUserToMap).toList();
    await prefs.setString(_usersStorageKey, jsonEncode(payload));
  }

  Future<void> _persistSession(AuthSession session) async {
    final prefs = await _prefs;
    await prefs.setString(_sessionStorageKey, jsonEncode(_sessionToMap(session)));
  }

  Map<String, dynamic> _storedUserToMap(_StoredUser stored) {
    return {
      'user': _userToMap(stored.user),
      'password': stored.password,
    };
  }

  _StoredUser _storedUserFromMap(Map<String, dynamic> json) {
    return _StoredUser(
      user: _userFromMap(json['user'] as Map<String, dynamic>),
      password: json['password'] as String,
    );
  }

  Map<String, dynamic> _userToMap(AppUser user) {
    return {
      'id': user.id,
      'fullName': user.fullName,
      'email': user.email,
      'phone': user.phone,
      'role': user.role.name,
      'isPhoneVerified': user.isPhoneVerified,
      'vehicleModel': user.vehicleModel,
      'vehicleNumber': user.vehicleNumber,
      'city': user.city,
      'pincode': user.pincode,
      'driverDocuments': user.driverDocuments
          .map(
            (doc) => {
              'type': doc.type.name,
              'fileName': doc.fileName,
              'uploadedAt': doc.uploadedAt.toIso8601String(),
              'verified': doc.verified,
            },
          )
          .toList(),
    };
  }

  AppUser _userFromMap(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      role: AppRole.values.byName(json['role'] as String),
      isPhoneVerified: json['isPhoneVerified'] as bool? ?? false,
      vehicleModel: json['vehicleModel'] as String?,
      vehicleNumber: json['vehicleNumber'] as String?,
      city: json['city'] as String?,
      pincode: json['pincode'] as String?,
      driverDocuments: (json['driverDocuments'] as List<dynamic>? ?? const [])
          .map(
            (item) => DriverDocument(
              type: DriverDocumentType.values.byName(
                (item as Map<String, dynamic>)['type'] as String,
              ),
              fileName: item['fileName'] as String,
              uploadedAt: DateTime.parse(item['uploadedAt'] as String),
              verified: item['verified'] as bool? ?? false,
            ),
          )
          .toList(),
    );
  }

  Map<String, dynamic> _sessionToMap(AuthSession session) {
    return {
      'user': _userToMap(session.user),
      'tokens': {
        'accessToken': session.tokens.accessToken,
        'refreshToken': session.tokens.refreshToken,
        'expiresAt': session.tokens.expiresAt.toIso8601String(),
      },
    };
  }

  AuthSession _sessionFromMap(Map<String, dynamic> json) {
    final tokens = json['tokens'] as Map<String, dynamic>;
    return AuthSession(
      user: _userFromMap(json['user'] as Map<String, dynamic>),
      tokens: AuthTokens(
        accessToken: tokens['accessToken'] as String,
        refreshToken: tokens['refreshToken'] as String,
        expiresAt: DateTime.parse(tokens['expiresAt'] as String),
      ),
    );
  }

  AuthSession _sessionFor(AppUser user) {
    return AuthSession(
      user: user,
      tokens: AuthTokens(
        accessToken: 'jwt_access_${_random.nextInt(999999)}',
        refreshToken: 'jwt_refresh_${_random.nextInt(999999)}',
        expiresAt: DateTime.now().add(const Duration(minutes: 2)),
      ),
    );
  }

  _OtpRecord _readOtp(String challengeId, String code, OtpFlow expectedFlow) {
    final record = _otpStore[challengeId];
    if (record == null || record.flow != expectedFlow) {
      throw AuthException('OTP challenge expired. Please request a new code.');
    }
    if (record.code != code.trim()) {
      throw AuthException('Invalid OTP. Try 2468 for the demo flow.');
    }
    return record;
  }
}

class _StoredUser {
  const _StoredUser({
    required this.user,
    required this.password,
  });

  final AppUser user;
  final String password;
}

class _OtpRecord {
  const _OtpRecord({
    required this.challengeId,
    required this.destination,
    required this.code,
    required this.flow,
    this.role,
  });

  final String challengeId;
  final String destination;
  final String code;
  final OtpFlow flow;
  final AppRole? role;
}
