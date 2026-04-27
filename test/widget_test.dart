import 'package:drivars/src/app/driver_booking_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows splash screen on startup', (tester) async {
    await tester.pumpWidget(const DriverBookingApp());

    expect(find.text('Drivars'), findsOneWidget);
    expect(find.text('Preparing secure access...'), findsOneWidget);
  });
}
