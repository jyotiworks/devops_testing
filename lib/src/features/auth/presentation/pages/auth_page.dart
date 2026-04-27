import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/brand_splash_screen.dart';
import '../../../../core/utils/validators.dart';
import '../../../dashboard/presentation/pages/dashboard_home_page.dart';
import '../../domain/entities/auth_models.dart';
import '../bloc/auth_bloc.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          previous.message != current.message && current.message != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.message!)));
        context.read<AuthBloc>().add(const AuthMessageCleared());
      },
      builder: (context, state) {
        final child = switch (state.view) {
          AuthView.splash => const BrandSplashScreen(),
          AuthView.onboarding => _OnboardingView(state: state),
          AuthView.login => const _LoginView(),
          AuthView.otpVerification => _OtpVerificationView(state: state),
          AuthView.register => _RegistrationView(state: state),
          AuthView.home => DashboardHomePage(session: state.session),
        };
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: KeyedSubtree(
            key: ValueKey(state.view),
            child: child,
          ),
        );
      },
    );
  }
}

class _OnboardingView extends StatefulWidget {
  const _OnboardingView({required this.state});

  final AuthState state;

  @override
  State<_OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<_OnboardingView> {
  late final PageController _pageController;

  final List<_OnboardingSlide> _slides = const [
    _OnboardingSlide(
      icon: Icons.location_on_rounded,
      title: 'Book Trusted Drivers',
      description:
          'Schedule city rides, airport drops, and daily travel with a polished booking experience.',
      accent: Color(0xFF0B3B8C),
    ),
    _OnboardingSlide(
      icon: Icons.sms_rounded,
      title: 'Fast OTP Access',
      description:
          'Login securely using your phone number with a clean and simple OTP flow.',
      accent: Color(0xFFEA580C),
    ),
    _OnboardingSlide(
      icon: Icons.verified_user_rounded,
      title: 'Set Up In Seconds',
      description:
          'New users can create a verified account and jump straight into the home screen.',
      accent: Color(0xFF0F766E),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.state.onboardingPage);
  }

  @override
  void didUpdateWidget(covariant _OnboardingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.onboardingPage != widget.state.onboardingPage &&
        _pageController.hasClients) {
      _pageController.animateToPage(
        widget.state.onboardingPage,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AuthBloc>();
    final isLast = widget.state.onboardingPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    'Drivars',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: const Color(0xFF0B3B8C),
                        ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => bloc.add(const AuthOnboardingCompleted()),
                    child: const Text('Skip'),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (page) =>
                      bloc.add(AuthOnboardingPageChanged(page)),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: double.infinity,
                          height: 320,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(36),
                            gradient: LinearGradient(
                              colors: [
                                slide.accent.withOpacity(0.92),
                                const Color(0xFF0F172A),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                top: 28,
                                right: 24,
                                child: Container(
                                  width: 110,
                                  height: 110,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.08),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 22,
                                left: 22,
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.05),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              Center(
                                child: Container(
                                  width: 180,
                                  height: 180,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(40),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.18),
                                    ),
                                  ),
                                  child: Icon(
                                    slide.icon,
                                    size: 96,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 24,
                                top: 24,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.14),
                                    ),
                                  ),
                                  child: const Text(
                                    'Driver Booking',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 34),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          slide.description,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _slides.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: widget.state.onboardingPage == index ? 28 : 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: widget.state.onboardingPage == index
                          ? const Color(0xFF0B3B8C)
                          : const Color(0xFFD9E2EC),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  if (isLast) {
                    bloc.add(const AuthOnboardingCompleted());
                    return;
                  }
                  final nextPage = widget.state.onboardingPage + 1;
                  _pageController.animateToPage(
                    nextPage,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOut,
                  );
                  bloc.add(AuthOnboardingPageChanged(nextPage));
                },
                child: Text(isLast ? 'Get Started' : 'Next'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  String _countryCode = '+91';

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AuthBloc>();
    final busy = context.select<AuthBloc, bool>((bloc) => bloc.state.isBusy);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _AuthBrandHeader(
                    title: 'Login with phone',
                    subtitle:
                        'Enter your mobile number to receive a one-time password.',
                  ),
                  const SizedBox(height: 26),
                  Text(
                    'Quick access',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  const Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _InfoChip(icon: Icons.shield_outlined, label: 'Secure OTP'),
                      _InfoChip(icon: Icons.flash_on_outlined, label: 'Fast login'),
                      _InfoChip(icon: Icons.person_add_alt_1, label: 'New user setup'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x120B1F44),
                          blurRadius: 30,
                          offset: Offset(0, 18),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                width: 120,
                                child: DropdownButtonFormField<String>(
                                  initialValue: _countryCode,
                                  decoration: const InputDecoration(
                                    labelText: 'Code',
                                  ),
                                  items: const ['+91', '+1', '+44', '+971']
                                      .map(
                                        (code) => DropdownMenuItem(
                                          value: code,
                                          child: Text(code),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _countryCode = value);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    labelText: 'Phone number',
                                    prefixIcon: Icon(Icons.phone_iphone_rounded),
                                  ),
                                  validator: Validators.phone,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: Color(0xFF0B3B8C),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Demo OTP for testing: 2468',
                                    style: TextStyle(
                                      color: Color(0xFF334155),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          ElevatedButton(
                            onPressed: busy
                                ? null
                                : () {
                                    if (_formKey.currentState!.validate()) {
                                      bloc.add(
                                        AuthPhoneNumberSubmitted(
                                          countryCode: _countryCode,
                                          phoneNumber: _phoneController.text,
                                        ),
                                      );
                                    }
                                  },
                            child: Text(
                              busy ? 'Sending...' : 'Send OTP',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: TextButton(
                      onPressed: () => bloc.add(
                        const AuthNavigateRequested(AuthView.onboarding),
                      ),
                      child: const Text('View getting started screens'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OtpVerificationView extends StatefulWidget {
  const _OtpVerificationView({required this.state});

  final AuthState state;

  @override
  State<_OtpVerificationView> createState() => _OtpVerificationViewState();
}

class _OtpVerificationViewState extends State<_OtpVerificationView> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController(text: '2468');

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AuthBloc>();
    final busy = context.select<AuthBloc, bool>((bloc) => bloc.state.isBusy);
    final fullPhone =
        '${widget.state.countryCode ?? '+91'} ${widget.state.phoneNumber ?? ''}';

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    onPressed: busy
                        ? null
                        : () => bloc.add(
                              const AuthNavigateRequested(AuthView.login),
                            ),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(height: 10),
                  const _AuthSectionTitle(
                    title: 'Verify OTP',
                    subtitle:
                        'Enter the code we sent to continue with your account.',
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullPhone,
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontSize: 18,
                                  ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.state.isExistingUser
                              ? 'Existing account detected. Verifying will take you home.'
                              : 'New number detected. After verification, we will collect your profile details.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _otpController,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration: const InputDecoration(
                              labelText: 'OTP code',
                              prefixIcon: Icon(Icons.password_rounded),
                            ),
                            validator: (value) {
                              final requiredMessage =
                                  Validators.required(value, 'OTP');
                              if (requiredMessage != null) {
                                return requiredMessage;
                              }
                              final digits = value!.trim();
                              if (digits.length < 4) {
                                return 'Enter a valid 4 or 6 digit OTP';
                              }
                              return null;
                            },
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              widget.state.otpSecondsRemaining > 0
                                  ? 'Resend available in ${widget.state.otpSecondsRemaining}s'
                                  : 'Didn\'t receive it?',
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: widget.state.otpSecondsRemaining > 0
                                      ? null
                                      : () => bloc.add(
                                            const AuthOtpResendRequested(),
                                          ),
                                  child: const Text('Resend OTP'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: busy
                                      ? null
                                      : () {
                                    if (_formKey.currentState!.validate()) {
                                      bloc.add(
                                        AuthOtpSubmitted(_otpController.text),
                                      );
                                    }
                                  },
                                  child: Text(
                                    busy ? 'Verifying...' : 'Verify OTP',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegistrationView extends StatefulWidget {
  const _RegistrationView({required this.state});

  final AuthState state;

  @override
  State<_RegistrationView> createState() => _RegistrationViewState();
}

class _RegistrationViewState extends State<_RegistrationView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AuthBloc>();
    final busy = context.select<AuthBloc, bool>((bloc) => bloc.state.isBusy);
    final fullPhone =
        '${widget.state.countryCode ?? '+91'} ${widget.state.phoneNumber ?? ''}';

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    onPressed: busy
                        ? null
                        : () => bloc.add(
                              const AuthNavigateRequested(
                                AuthView.otpVerification,
                              ),
                            ),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(height: 8),
                  const _AuthSectionTitle(
                    title: 'Complete your profile',
                    subtitle:
                        'Tell us a little about you so we can finish creating your rider account.',
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0B3B8C).withOpacity(0.08),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.verified_rounded,
                            color: Color(0xFF0B3B8C),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Verified number: $fullPhone',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Full Name',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (value) =>
                                Validators.required(value, 'Full Name'),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _emailController,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: Validators.email,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _cityController,
                            decoration: const InputDecoration(
                              labelText: 'City',
                              prefixIcon: Icon(Icons.location_city_outlined),
                            ),
                            validator: (value) =>
                                Validators.required(value, 'City'),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _pincodeController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Pincode',
                              prefixIcon: Icon(Icons.pin_drop_outlined),
                            ),
                            validator: (value) {
                              final requiredMessage =
                                  Validators.required(value, 'Pincode');
                              if (requiredMessage != null) {
                                return requiredMessage;
                              }
                              if (!RegExp(r'^\d+$').hasMatch(value!.trim())) {
                                return 'Pincode must be numeric';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 22),
                          ElevatedButton(
                            onPressed: busy
                                ? null
                                : () {
                              if (_formKey.currentState!.validate()) {
                                bloc.add(
                                  AuthRegistrationSubmitted(
                                    fullName: _nameController.text,
                                    email: _emailController.text,
                                    city: _cityController.text,
                                    pincode: _pincodeController.text,
                                  ),
                                );
                              }
                            },
                            child: Text(
                              busy ? 'Creating account...' : 'Submit',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView({required this.session});

  final AuthSession? session;

  @override
  Widget build(BuildContext context) {
    final user = session?.user;
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Home',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        context.read<AuthBloc>().add(const AuthLogoutRequested()),
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0B3B8C), Color(0xFF0F172A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome ${user?.fullName.split(' ').first ?? 'User'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Your login flow is ready. Once you approve the dashboard direction, we can plug the booking experience in here next.',
                      style: TextStyle(
                        color: Color(0xFFDCE7FF),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _HomeStat(
                          label: 'Phone',
                          value: user?.phone ?? '-',
                        ),
                        _HomeStat(
                          label: 'City',
                          value: user?.city ?? '-',
                        ),
                        _HomeStat(
                          label: 'Pincode',
                          value: user?.pincode ?? '-',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x120B1F44),
                      blurRadius: 24,
                      offset: Offset(0, 14),
                    ),
                  ],
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Next up',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Your splash, onboarding, OTP verification, and rider registration flow is complete. The next screen can now become the full booking dashboard.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthBrandHeader extends StatelessWidget {
  const _AuthBrandHeader({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                colors: [Color(0xFF0B3B8C), Color(0xFF0F172A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(
              Icons.local_taxi_rounded,
              color: Colors.white,
              size: 54,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Drivars',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: const Color(0xFF0B3B8C),
              ),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          subtitle,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _AuthSectionTitle extends StatelessWidget {
  const _AuthSectionTitle({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        Text(subtitle),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF0B3B8C)),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF334155),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeStat extends StatelessWidget {
  const _HomeStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFDCE7FF),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.icon,
    required this.title,
    required this.description,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color accent;
}
