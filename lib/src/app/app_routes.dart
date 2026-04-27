import 'package:flutter/material.dart';

import '../features/dashboard/presentation/pages/dashboard_home_page.dart';
import '../features/dashboard/presentation/pages/destination_detail_page.dart';
import '../features/dashboard/presentation/pages/driver_detail_page.dart';
import '../features/dashboard/presentation/pages/hiring_form_page.dart';
import '../features/dashboard/presentation/pages/notifications_page.dart';

class AppRoutes {
  static const notifications = '/notifications';
  static const hiringForm = '/hiring-form';
  static const driverDetail = '/driver-detail';
  static const destinationDetail = '/destination-detail';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case notifications:
        return MaterialPageRoute<void>(
          builder: (_) => const NotificationsPage(),
          settings: settings,
        );
      case hiringForm:
        final args = settings.arguments;
        if (args is HiringFormPageArgs) {
          return MaterialPageRoute<void>(
            builder: (_) => HiringFormPage(args: args),
            settings: settings,
          );
        }
        break;
      case driverDetail:
        final args = settings.arguments;
        if (args is DriverProfile) {
          return MaterialPageRoute<void>(
            builder: (_) => DriverDetailPage(driver: args),
            settings: settings,
          );
        }
        break;
      case destinationDetail:
        final args = settings.arguments;
        if (args is DestinationSpot) {
          return MaterialPageRoute<void>(
            builder: (_) => DestinationDetailPage(destination: args),
            settings: settings,
          );
        }
        break;
    }

    return MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Page not found')),
        body: const Center(
          child: Text('The requested page could not be opened.'),
        ),
      ),
      settings: settings,
    );
  }
}
