import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_routes.dart';
import '../core/di/app_dependencies.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/auth/presentation/pages/auth_page.dart';

class DriverBookingApp extends StatefulWidget {
  const DriverBookingApp({super.key});

  @override
  State<DriverBookingApp> createState() => _DriverBookingAppState();
}

class _DriverBookingAppState extends State<DriverBookingApp> {
  late final AppDependencies _dependencies;
  late final AuthBloc _authBloc;

  @override
  void initState() {
    super.initState();
    _dependencies = AppDependencies.bootstrap();
    _authBloc = AuthBloc(useCases: _dependencies.authUseCases)
      ..add(const AuthAppStarted());
  }

  @override
  void dispose() {
    _authBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Drivars Driver Booking',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      onGenerateRoute: AppRoutes.onGenerateRoute,
      home: BlocProvider.value(
        value: _authBloc,
        child: const AuthPage(),
      ),
    );
  }
}
