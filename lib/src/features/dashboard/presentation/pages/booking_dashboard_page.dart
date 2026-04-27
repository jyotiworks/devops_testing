import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:http/http.dart' as http;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../../auth/domain/entities/auth_models.dart';
import '../../../../core/config/mapbox_config.dart';

class BookingDashboardPage extends StatefulWidget {
  const BookingDashboardPage({super.key, required this.session});

  final AuthSession session;

  @override
  State<BookingDashboardPage> createState() => _BookingDashboardPageState();
}

class _BookingDashboardPageState extends State<BookingDashboardPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _startController =
      TextEditingController(text: 'Koramangala, Bengaluru');
  final TextEditingController _endController =
      TextEditingController(text: 'Kempegowda International Airport');
  final TextEditingController _promoController = TextEditingController();

  final List<TextEditingController> _stopControllers = [];
  final List<MyTripRecord> _myTrips = [];

  int _currentStep = 0;
  RideDirection _rideDirection = RideDirection.oneWay;
  ReturnMode _returnMode = ReturnMode.sameDay;
  TripPurpose _tripPurpose = TripPurpose.airport;
  VehicleOption _selectedVehicle = vehicleOptions.first;
  PaymentMethodOption _paymentMethod = paymentMethods[2];
  DateTime _travelDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _pickupTime = _nextValidPickupTime();
  DateTime _returnDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _returnTime =
      TimeOfDay.fromDateTime(DateTime.now().add(const Duration(hours: 5)));
  String _savedPickup = 'Home';
  String _savedDrop = 'Work';
  String _promoCode = '';
  bool _driverSearchInProgress = false;
  String? _errorMessage;

  static const int _walletBalance = 1240;
  static const List<String> _savedLocations = ['Home', 'Work', 'Other'];
  static const List<String> _savedUpiIds = [
    'drivars@oksbi',
    'alex@okhdfcbank',
  ];
  static const List<String> _savedCards = ['Visa •••• 4242', 'RuPay •••• 1108'];

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    _promoController.dispose();
    for (final controller in _stopControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  static TimeOfDay _nextValidPickupTime() {
    final candidate = DateTime.now().add(const Duration(hours: 1));
    return TimeOfDay(hour: candidate.hour, minute: candidate.minute);
  }

  DateTime get _pickupDateTime => DateTime(
        _travelDate.year,
        _travelDate.month,
        _travelDate.day,
        _pickupTime.hour,
        _pickupTime.minute,
      );

  DateTime get _returnDateTime => DateTime(
        _returnDate.year,
        _returnDate.month,
        _returnDate.day,
        _returnTime.hour,
        _returnTime.minute,
      );

  int get _stepCount => 8;

  int get _stopCount => _stopControllers.length;

  double get _distanceKm {
    final base = switch (_tripPurpose) {
      TripPurpose.outstation => 168,
      TripPurpose.local => 18,
      TripPurpose.airport => 32,
      TripPurpose.hillStation => 124,
      TripPurpose.corporate => 26,
    };
    final stopFactor = _stopCount * 7;
    final roundTripFactor = _rideDirection == RideDirection.roundTrip ? 2 : 1;
    return (base + stopFactor).toDouble() * roundTripFactor;
  }

  int get _durationMinutes {
    final pace = switch (_tripPurpose) {
      TripPurpose.outstation => 180,
      TripPurpose.local => 55,
      TripPurpose.airport => 70,
      TripPurpose.hillStation => 220,
      TripPurpose.corporate => 65,
    };
    return pace + (_stopCount * 18);
  }

  int get _baseFare => _selectedVehicle.baseFare;
  int get _distanceCharge => (_selectedVehicle.pricePerKm * _distanceKm).round();
  int get _tollTax => _tripPurpose.tollEstimate + (_rideDirection == RideDirection.roundTrip ? 140 : 0);
  int get _promoDiscount => _promoCode.isEmpty ? 0 : min(180, (_distanceCharge * 0.08).round());
  int get _totalFare => _baseFare + _distanceCharge + _tollTax - _promoDiscount;

  String get _formattedPickup => '${_formatDate(_travelDate)} | ${_formatTime(_pickupTime)}';
  String get _formattedReturn => '${_formatDate(_returnDate)} | ${_formatTime(_returnTime)}';

  Future<void> _pickTravelDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _travelDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null) return;
    setState(() {
      _travelDate = selected;
      if (_returnDate.isBefore(selected)) {
        _returnDate = selected;
      }
    });
  }

  Future<void> _pickReturnDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _returnDate.isBefore(_travelDate) ? _travelDate : _returnDate,
      firstDate: _travelDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null) return;
    setState(() => _returnDate = selected);
  }

  Future<void> _pickPickupTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _pickupTime,
    );
    if (selected == null) return;
    setState(() => _pickupTime = selected);
  }

  Future<void> _pickReturnTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _returnTime,
    );
    if (selected == null) return;
    setState(() => _returnTime = selected);
  }

  void _useCurrentLocation() {
    setState(() => _startController.text = 'Current Location, MG Road Bengaluru');
  }

  Future<void> _pickLocationFromMap({required bool isPickup}) async {
    final picked = await Navigator.of(context).push<PickedMapLocation>(
      MaterialPageRoute(
        builder: (_) => _MapLocationPickerPage(
          title: isPickup ? 'Choose Pickup Location' : 'Choose Destination',
          initialLabel:
              isPickup ? _startController.text.trim() : _endController.text.trim(),
        ),
      ),
    );

    if (!mounted || picked == null) {
      return;
    }

    setState(() {
      if (isPickup) {
        _startController.text = picked.label;
      } else {
        _endController.text = picked.label;
      }
    });
  }

  void _swapLocations() {
    setState(() {
      final start = _startController.text;
      _startController.text = _endController.text;
      _endController.text = start;
    });
  }

  void _addStop() {
    setState(() {
      _stopControllers.add(
        TextEditingController(text: 'Stop ${_stopControllers.length + 1}'),
      );
    });
  }

  void _removeStop(int index) {
    setState(() {
      _stopControllers.removeAt(index).dispose();
    });
  }

  void _applyPromo() {
    setState(() => _promoCode = _promoController.text.trim().toUpperCase());
  }

  void _selectQuickTime(DateTime start, DateTime end) {
    final now = DateTime.now().add(const Duration(hours: 1));
    DateTime candidate = DateTime(
      _travelDate.year,
      _travelDate.month,
      _travelDate.day,
      start.hour,
      start.minute,
    );
    if (candidate.isBefore(now)) {
      candidate = now;
    }
    setState(() {
      _pickupTime = TimeOfDay.fromDateTime(candidate);
    });
  }

  bool _validateCurrentStep() {
    final start = _startController.text.trim();
    final end = _endController.text.trim();
    final nowPlusOneHour = DateTime.now().add(const Duration(hours: 1));

    String? error;
    if (_currentStep == 1) {
      if (start.isEmpty || end.isEmpty) {
        error = 'Enter both pickup and destination locations.';
      }
    } else if (_currentStep == 2) {
      if (_pickupDateTime.isBefore(nowPlusOneHour)) {
        error = 'Pickup time must be at least 1 hour from now.';
      } else if (_rideDirection == RideDirection.roundTrip &&
          _returnDateTime.isBefore(_pickupDateTime)) {
        error = 'Return date and time must be after the onward trip.';
      }
    }

    setState(() => _errorMessage = error);
    return error == null;
  }

  void _goNext() {
    if (!_validateCurrentStep()) return;
    if (_currentStep == _stepCount - 1) {
      _confirmBooking();
      return;
    }
    setState(() => _currentStep += 1);
  }

  void _goBack() {
    if (_currentStep == 0) return;
    setState(() {
      _errorMessage = null;
      _currentStep -= 1;
    });
  }

  Future<void> _confirmBooking() async {
    setState(() {
      _driverSearchInProgress = true;
      _errorMessage = null;
    });

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return const AlertDialog(
          content: SizedBox(
            height: 150,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 24),
                Text(
                  'Searching nearby drivers...',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 8),
                Text('Sending push and SMS confirmation.'),
              ],
            ),
          ),
        );
      },
    );

    await Future<void>.delayed(const Duration(seconds: 2));

    if (!mounted) return;
    Navigator.of(context).pop();

    final bookingId = 'DRV-${100000 + Random().nextInt(899999)}';
    setState(() {
      _driverSearchInProgress = false;
      _myTrips.insert(
        0,
        MyTripRecord(
          bookingId: bookingId,
          route: '${_startController.text} → ${_endController.text}',
          when: _formattedPickup,
          vehicle: _selectedVehicle.name,
          fare: _totalFare,
          status: 'Driver assigned',
        ),
      );
      _currentStep = 0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Booking confirmed. ID: $bookingId'),
      ),
    );
  }

  String _formatDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  String _formatTime(TimeOfDay value) {
    final now = DateTime.now();
    final date = DateTime(now.year, now.month, now.day, value.hour, value.minute);
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final suffix = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.session.user;
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF4F7FB),
      drawer: _DashboardDrawer(user: user),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DashboardTopBar(
                    user: user,
                    onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                  const SizedBox(height: 18),
                  _MapHeroPreview(
                    start: _startController.text,
                    end: _endController.text,
                    distanceKm: _distanceKm,
                    durationMinutes: _durationMinutes,
                  ),
                  const SizedBox(height: 18),
                  _QuickAccessRow(myTrips: _myTrips),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 960;
                      return isWide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 7, child: _buildFormPanel(context)),
                                const SizedBox(width: 18),
                                Expanded(flex: 4, child: _buildSidePanel()),
                              ],
                            )
                          : Column(
                              children: [
                                _buildFormPanel(context),
                                const SizedBox(height: 18),
                                _buildSidePanel(),
                              ],
                            );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormPanel(BuildContext context) {
    return Container(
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
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Book your next ride',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Smart multi-step booking with fare preview, vehicle selection, and payment options.',
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E8),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  'Step ${_currentStep + 1} of $_stepCount',
                  style: const TextStyle(
                    color: Color(0xFFEA580C),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _ProgressSteps(currentStep: _currentStep, totalSteps: _stepCount),
          const SizedBox(height: 22),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: _stepContent(),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            Text(
              _errorMessage!,
              style: const TextStyle(
                color: Color(0xFFDC2626),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              if (_currentStep > 0)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _goBack,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back'),
                  ),
                ),
              if (_currentStep > 0) const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _driverSearchInProgress ? null : _goNext,
                  icon: Icon(
                    _currentStep == _stepCount - 1
                        ? Icons.check_circle_outline
                        : Icons.arrow_forward,
                  ),
                  label: Text(
                    _currentStep == _stepCount - 1
                        ? 'Confirm & Book'
                        : 'Continue',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSidePanel() {
    final showFareCardInSidebar = _currentStep != 5;
    return Column(
      children: [
        if (showFareCardInSidebar) ...[
          _FareSummaryCard(
            start: _startController.text,
            end: _endController.text,
            dateTimeLabel: _formattedPickup,
            vehicleLabel: _selectedVehicle.name,
            distanceKm: _distanceKm,
            baseFare: _baseFare,
            distanceCharge: _distanceCharge,
            tollTax: _tollTax,
            promoDiscount: _promoDiscount,
            totalFare: _totalFare,
            promoController: _promoController,
            onApplyPromo: _applyPromo,
          ),
          const SizedBox(height: 18),
        ],
        _RecentTripsCard(myTrips: _myTrips),
      ],
    );
  }

  Widget _stepContent() {
    return KeyedSubtree(
      key: ValueKey(_currentStep),
      child: switch (_currentStep) {
        0 => _buildRideTypeStep(),
        1 => _buildLocationStep(),
        2 => _buildDateTimeStep(),
        3 => _buildTripPurposeStep(),
        4 => _buildVehicleStep(),
        5 => _buildFareStep(),
        6 => _buildPaymentStep(),
        _ => _buildConfirmationStep(),
      },
    );
  }

  Widget _buildRideTypeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepHeader(
          title: 'Step 1: Ride Type',
          subtitle: 'Choose a one way ride or a complete round trip.',
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: RideDirection.values.map((direction) {
              final selected = _rideDirection == direction;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _rideDirection = direction;
                      if (direction == RideDirection.roundTrip) {
                        _returnDate = _travelDate;
                      }
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFF0B3B8C) : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      direction.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: selected ? Colors.white : const Color(0xFF0F172A),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        if (_rideDirection == RideDirection.roundTrip) ...[
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: ReturnMode.values.map((mode) {
              final selected = _returnMode == mode;
              return ChoiceChip(
                selected: selected,
                label: Text(mode.label),
                onSelected: (_) => setState(() => _returnMode = mode),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _returnMode == ReturnMode.sameDay
                  ? 'Return date is linked to the onward journey. You can still adjust the return time in the next step.'
                  : 'A separate return date and time will appear in the scheduler.',
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLocationStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepHeader(
          title: 'Step 2: Locations',
          subtitle: 'Pickup, destination, saved places, GPS, and optional stops.',
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _startController,
          decoration: InputDecoration(
            labelText: 'Pickup location',
            prefixIcon: const Icon(Icons.my_location_outlined),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () => _pickLocationFromMap(isPickup: true),
                  icon: const Icon(Icons.map_outlined),
                ),
                IconButton(
                  onPressed: _useCurrentLocation,
                  icon: const Icon(Icons.gps_fixed),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          children: [
            ..._savedLocations.map(
              (label) => ChoiceChip(
                selected: _savedPickup == label,
                label: Text(label),
                onSelected: (_) {
                  setState(() {
                    _savedPickup = label;
                    _startController.text = '$label Address, Bengaluru';
                  });
                },
              ),
            ),
            ActionChip(
              label: const Text('Pin on map'),
              avatar: const Icon(Icons.location_pin, size: 18),
              onPressed: () => _pickLocationFromMap(isPickup: true),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _endController,
          decoration: InputDecoration(
            labelText: 'Drop destination',
            prefixIcon: const Icon(Icons.location_on_outlined),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () => _pickLocationFromMap(isPickup: false),
                  icon: const Icon(Icons.map_outlined),
                ),
                IconButton(
                  onPressed: _swapLocations,
                  icon: const Icon(Icons.swap_vert_circle_outlined),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          children: [
            ..._savedLocations.map(
              (label) => ChoiceChip(
                selected: _savedDrop == label,
                label: Text(label),
                onSelected: (_) {
                  setState(() {
                    _savedDrop = label;
                    _endController.text = '$label Address, Bengaluru';
                  });
                },
              ),
            ),
            ActionChip(
              label: const Text('+ Add Stop'),
              avatar: const Icon(Icons.add_road, size: 18),
              onPressed: _addStop,
            ),
          ],
        ),
        if (_stopControllers.isNotEmpty) ...[
          const SizedBox(height: 16),
          ..._stopControllers.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextFormField(
                    controller: entry.value,
                    decoration: InputDecoration(
                      labelText: 'Stop ${entry.key + 1}',
                      prefixIcon: const Icon(Icons.trip_origin),
                      suffixIcon: IconButton(
                        onPressed: () => _removeStop(entry.key),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ),
                ),
              ),
        ],
        if (_rideDirection == RideDirection.roundTrip) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Round Trip Auto Fill',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text('Return pickup: ${_endController.text}'),
                Text('Return destination: ${_startController.text}'),
                const SizedBox(height: 6),
                const Text('Both remain editable in the final booking flow.'),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDateTimeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepHeader(
          title: 'Step 3: Date & Time',
          subtitle: 'Choose future travel time and quick-select time slots.',
        ),
        const SizedBox(height: 14),
        _PickerTile(
          icon: Icons.calendar_month_outlined,
          label: 'Travel date',
          value: _formatDate(_travelDate),
          onTap: _pickTravelDate,
        ),
        const SizedBox(height: 12),
        _PickerTile(
          icon: Icons.access_time,
          label: 'Pickup time',
          value: _formatTime(_pickupTime),
          onTap: _pickPickupTime,
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _TimeSlotChip(
              label: 'Morning 6-9 AM',
              onTap: () => _selectQuickTime(
                DateTime(0, 1, 1, 6),
                DateTime(0, 1, 1, 9),
              ),
            ),
            _TimeSlotChip(
              label: 'Afternoon 12-3 PM',
              onTap: () => _selectQuickTime(
                DateTime(0, 1, 1, 12),
                DateTime(0, 1, 1, 15),
              ),
            ),
            _TimeSlotChip(
              label: 'Evening 5-8 PM',
              onTap: () => _selectQuickTime(
                DateTime(0, 1, 1, 17),
                DateTime(0, 1, 1, 20),
              ),
            ),
            _TimeSlotChip(
              label: 'Night 9 PM+',
              onTap: () => _selectQuickTime(
                DateTime(0, 1, 1, 21),
                DateTime(0, 1, 1, 23),
              ),
            ),
          ],
        ),
        if (_rideDirection == RideDirection.roundTrip) ...[
          const SizedBox(height: 18),
          _PickerTile(
            icon: Icons.event_repeat_outlined,
            label: 'Return date',
            value: _formatDate(_returnDate),
            onTap: _pickReturnDate,
          ),
          const SizedBox(height: 12),
          _PickerTile(
            icon: Icons.schedule,
            label: 'Return time',
            value: _formatTime(_returnTime),
            onTap: _pickReturnTime,
          ),
          const SizedBox(height: 12),
          if (_returnDateTime.isBefore(_pickupDateTime))
            const Text(
              'Return date and time cannot be before the travel schedule.',
              style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w600),
            ),
        ],
      ],
    );
  }

  Widget _buildTripPurposeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepHeader(
          title: 'Step 4: Trip Type',
          subtitle: 'Choose the ride class to adjust routing notes and pricing.',
        ),
        const SizedBox(height: 14),
        ...TripPurpose.values.map((purpose) {
          final selected = _tripPurpose == purpose;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => setState(() => _tripPurpose = purpose),
              borderRadius: BorderRadius.circular(22),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFFEAF2FF) : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: selected ? const Color(0xFF0B3B8C) : const Color(0xFFE2E8F0),
                    width: selected ? 1.6 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Text(purpose.emoji, style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            purpose.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_distanceKm.toStringAsFixed(0)} km • ${(_durationMinutes / 60).toStringAsFixed(1)} hrs',
                          ),
                          const SizedBox(height: 4),
                          Text(purpose.notes),
                        ],
                      ),
                    ),
                    if (selected)
                      const Icon(Icons.check_circle, color: Color(0xFF0B3B8C)),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildVehicleStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepHeader(
          title: 'Step 5: Vehicle Selection',
          subtitle: 'Select the best fit based on capacity, luggage, and price.',
        ),
        const SizedBox(height: 14),
        ...[
          ('Cars', vehicleOptions.where((vehicle) => vehicle.category == VehicleCategory.cars).toList()),
          ('Other Vehicles', vehicleOptions.where((vehicle) => vehicle.category == VehicleCategory.other).toList()),
        ].map(
          (section) => Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.$1,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                ...section.$2.map(
                  (vehicle) {
                    final selected = _selectedVehicle == vehicle;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () => setState(() => _selectedVehicle = vehicle),
                        borderRadius: BorderRadius.circular(22),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: selected ? const Color(0xFFEAF2FF) : Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF0B3B8C)
                                  : const Color(0xFFE2E8F0),
                              width: selected ? 1.6 : 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(vehicle.emoji, style: const TextStyle(fontSize: 30)),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            vehicle.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        if (vehicle.badge != null)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFFEDD5),
                                              borderRadius: BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              vehicle.badge!,
                                              style: const TextStyle(
                                                color: Color(0xFFEA580C),
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${vehicle.capacity} seats • ${vehicle.luggage} luggage • ₹${vehicle.pricePerKm}/km',
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Estimated total fare: ₹${(_baseFare + (vehicle.pricePerKm * _distanceKm).round() + _tollTax - _promoDiscount)}',
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFareStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepHeader(
          title: 'Step 6: Fare Summary',
          subtitle: 'Review live fare details and apply a promo code.',
        ),
        const SizedBox(height: 14),
        _FareSummaryCard(
          start: _startController.text,
          end: _endController.text,
          dateTimeLabel: _formattedPickup,
          vehicleLabel: _selectedVehicle.name,
          distanceKm: _distanceKm,
          baseFare: _baseFare,
          distanceCharge: _distanceCharge,
          tollTax: _tollTax,
          promoDiscount: _promoDiscount,
          totalFare: _totalFare,
          promoController: _promoController,
          onApplyPromo: _applyPromo,
          expanded: true,
        ),
      ],
    );
  }

  Widget _buildPaymentStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepHeader(
          title: 'Step 7: Payment Method',
          subtitle: 'Choose how you want to pay. Wallet, UPI, card, bank, or cash.',
        ),
        const SizedBox(height: 14),
        ...paymentMethods.map(
          (option) {
            final selected = _paymentMethod == option;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () => setState(() => _paymentMethod = option),
                borderRadius: BorderRadius.circular(22),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFEAF2FF) : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: selected ? const Color(0xFF0B3B8C) : const Color(0xFFE2E8F0),
                      width: selected ? 1.6 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(option.emoji, style: const TextStyle(fontSize: 26)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              option.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(_paymentDetails(option)),
                          ],
                        ),
                      ),
                      if (selected)
                        const Icon(Icons.check_circle, color: Color(0xFF0B3B8C)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildConfirmationStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepHeader(
          title: 'Step 8: Booking Confirmation',
          subtitle: 'Review every detail before you confirm the ride.',
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              const Text(
                'BOOKING SUMMARY',
                style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
              ),
              const SizedBox(height: 14),
              _SummaryRow(label: 'Ride Type', value: _rideDirection.label),
              _SummaryRow(label: 'From', value: _startController.text),
              _SummaryRow(label: 'To', value: _endController.text),
              _SummaryRow(label: 'Date & Time', value: _formattedPickup),
              if (_rideDirection == RideDirection.roundTrip)
                _SummaryRow(label: 'Return', value: _formattedReturn),
              _SummaryRow(label: 'Vehicle', value: _selectedVehicle.name),
              _SummaryRow(label: 'Trip Type', value: _tripPurpose.label),
              _SummaryRow(label: 'Payment', value: _paymentMethod.label),
              _SummaryRow(label: 'Total Fare', value: '₹$_totalFare'),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => setState(() => _currentStep = 1),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit Booking'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _paymentDetails(PaymentMethodOption option) {
    return switch (option.type) {
      PaymentType.cash => 'Pay driver directly at the end of the trip.',
      PaymentType.wallet => 'Available balance: ₹$_walletBalance',
      PaymentType.upi => 'Saved IDs: ${_savedUpiIds.join(', ')}',
      PaymentType.card => 'Saved cards: ${_savedCards.join(', ')}',
      PaymentType.netBanking => 'All major banks supported.',
      PaymentType.payLater => 'Postpaid ride settlement for eligible riders.',
    };
  }
}

class _DashboardTopBar extends StatelessWidget {
  const _DashboardTopBar({
    required this.user,
    required this.onMenuTap,
  });

  final AppUser user;
  final VoidCallback onMenuTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: IconButton(
            onPressed: onMenuTap,
            icon: const Icon(Icons.menu_rounded),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, ${user.fullName.split(' ').first}',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              const Text('Ready to plan your next driver booking?'),
            ],
          ),
        ),
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.notifications_none_rounded),
        ),
        const SizedBox(width: 8),
        CircleAvatar(
          radius: 24,
          backgroundColor: const Color(0xFFEAF2FF),
          child: Text(
            user.fullName.characters.first,
            style: const TextStyle(
              color: Color(0xFF0B3B8C),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardDrawer extends StatelessWidget {
  const _DashboardDrawer({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 320,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0B3B8C), Color(0xFF1E40AF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white24,
                    child: Text(
                      user.fullName.characters.first,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user.fullName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.phone,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const _DrawerSectionTitle('Account'),
                  _DrawerTile(
                    icon: Icons.person_outline,
                    title: 'Profile',
                    subtitle: 'Personal details and ride preferences',
                  ),
                  _DrawerTile(
                    icon: Icons.location_on_outlined,
                    title: 'Saved Locations',
                    subtitle: 'Home, Work, Airport',
                  ),
                  _DrawerTile(
                    icon: Icons.payment_outlined,
                    title: 'Payment Methods',
                    subtitle: 'UPI, cards, wallet, pay later',
                  ),
                  const SizedBox(height: 14),
                  const _DrawerSectionTitle('Trips'),
                  _DrawerTile(
                    icon: Icons.history,
                    title: 'My Trips',
                    subtitle: 'Recent, upcoming, and cancelled rides',
                  ),
                  _DrawerTile(
                    icon: Icons.local_offer_outlined,
                    title: 'Offers & Promo Codes',
                    subtitle: 'Discounts and seasonal ride deals',
                  ),
                  _DrawerTile(
                    icon: Icons.workspace_premium_outlined,
                    title: 'Membership',
                    subtitle: 'Loyalty benefits and ride rewards',
                  ),
                  const SizedBox(height: 14),
                  const _DrawerSectionTitle('Support'),
                  _DrawerTile(
                    icon: Icons.support_agent,
                    title: 'Help Center',
                    subtitle: 'FAQs, support chat, and issue reporting',
                  ),
                  _DrawerTile(
                    icon: Icons.settings_outlined,
                    title: 'Settings',
                    subtitle: 'Notifications, language, and privacy',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.logout),
                label: const Text('Close Drawer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerSectionTitle extends StatelessWidget {
  const _DrawerSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 6),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF64748B),
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(18),
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF2FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF0B3B8C)),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {},
      ),
    );
  }
}

class _MapHeroPreview extends StatelessWidget {
  const _MapHeroPreview({
    required this.start,
    required this.end,
    required this.distanceKm,
    required this.durationMinutes,
  });

  final String start;
  final String end;
  final double distanceKm;
  final int durationMinutes;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 260,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          colors: [Color(0xFFDCEAFD), Color(0xFFF3F7FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: Stack(
                children: [
                  MapWidget(
                    cameraOptions: CameraOptions(
                      center: Point(
                        coordinates: Position(77.5946, 12.9716),
                      ),
                      zoom: 10.8,
                      bearing: 0,
                      pitch: 20,
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF0B3B8C).withValues(alpha: 0.12),
                            const Color(0xFFFFFFFF).withValues(alpha: 0.18),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 24,
            child: Row(
              children: [
                Expanded(
                  child: _MapTag(
                    icon: Icons.my_location,
                    color: const Color(0xFFEA580C),
                    text: start,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MapTag(
                    icon: Icons.location_on,
                    color: const Color(0xFF0B3B8C),
                    text: end,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 20,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xEFFFFFFF),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _HeroMetric(
                      label: 'Estimated distance',
                      value: '${distanceKm.toStringAsFixed(0)} km',
                    ),
                  ),
                  Expanded(
                    child: _HeroMetric(
                      label: 'Estimated duration',
                      value: '${(durationMinutes / 60).toStringAsFixed(1)} hrs',
                    ),
                  ),
                  Expanded(
                    child: _HeroMetric(
                      label: 'Map preview',
                      value: 'Live location ready',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAccessRow extends StatelessWidget {
  const _QuickAccessRow({required this.myTrips});

  final List<MyTripRecord> myTrips;

  @override
  Widget build(BuildContext context) {
    final cards = [
      ('Recent Trips', Icons.history, myTrips.isEmpty ? 'No recent trips yet' : '${myTrips.length} booking(s) saved'),
      ('Saved Locations', Icons.bookmark_border, 'Home, Work, and custom pins'),
      ('Offers', Icons.local_offer_outlined, 'SAVE80, AIRPORT10, BUSINESS'),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 840;
        return isWide
            ? Row(
                children: cards
                    .map(
                      (card) => Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: card == cards.last ? 0 : 12,
                          ),
                          child: _QuickAccessCard(
                            title: card.$1,
                            icon: card.$2,
                            subtitle: card.$3,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              )
            : Column(
                children: cards
                    .map(
                      (card) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _QuickAccessCard(
                          title: card.$1,
                          icon: card.$2,
                          subtitle: card.$3,
                        ),
                      ),
                    )
                    .toList(),
              );
      },
    );
  }
}

class _QuickAccessCard extends StatelessWidget {
  const _QuickAccessCard({
    required this.title,
    required this.icon,
    required this.subtitle,
  });

  final String title;
  final IconData icon;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: const Color(0xFF0B3B8C)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(subtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(subtitle),
      ],
    );
  }
}

class _ProgressSteps extends StatelessWidget {
  const _ProgressSteps({
    required this.currentStep,
    required this.totalSteps,
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            minHeight: 10,
            value: (currentStep + 1) / totalSteps,
            backgroundColor: const Color(0xFFE2E8F0),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0B3B8C)),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(totalSteps, (index) {
            final active = index <= currentStep;
            return Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? const Color(0xFF0B3B8C) : const Color(0xFFE2E8F0),
                shape: BoxShape.circle,
              ),
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  color: active ? Colors.white : const Color(0xFF475569),
                  fontWeight: FontWeight.w700,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF0B3B8C)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(value),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class _TimeSlotChip extends StatelessWidget {
  const _TimeSlotChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      onPressed: onTap,
      label: Text(label),
      backgroundColor: const Color(0xFFEAF2FF),
      labelStyle: const TextStyle(
        color: Color(0xFF0B3B8C),
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _FareSummaryCard extends StatelessWidget {
  const _FareSummaryCard({
    required this.start,
    required this.end,
    required this.dateTimeLabel,
    required this.vehicleLabel,
    required this.distanceKm,
    required this.baseFare,
    required this.distanceCharge,
    required this.tollTax,
    required this.promoDiscount,
    required this.totalFare,
    required this.promoController,
    required this.onApplyPromo,
    this.expanded = false,
  });

  final String start;
  final String end;
  final String dateTimeLabel;
  final String vehicleLabel;
  final double distanceKm;
  final int baseFare;
  final int distanceCharge;
  final int tollTax;
  final int promoDiscount;
  final int totalFare;
  final TextEditingController promoController;
  final VoidCallback onApplyPromo;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: expanded
            ? const [
                BoxShadow(
                  color: Color(0x120B1F44),
                  blurRadius: 24,
                  offset: Offset(0, 12),
                ),
              ]
            : null,
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Live Fare Estimate',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          _SummaryRow(label: 'From', value: start),
          _SummaryRow(label: 'To', value: end),
          _SummaryRow(label: 'Date', value: dateTimeLabel),
          _SummaryRow(label: 'Vehicle', value: vehicleLabel),
          _SummaryRow(label: 'Distance', value: '${distanceKm.toStringAsFixed(0)} km'),
          const Divider(height: 28),
          _SummaryRow(label: 'Base Fare', value: '₹$baseFare'),
          _SummaryRow(label: 'Per KM Charge', value: '₹$distanceCharge'),
          _SummaryRow(label: 'Toll / Tax', value: '₹$tollTax'),
          _SummaryRow(label: 'Promo Discount', value: '- ₹$promoDiscount'),
          const Divider(height: 28),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'TOTAL FARE',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
              ),
              Text(
                '₹$totalFare',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                  color: Color(0xFF0B3B8C),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.verified, color: Color(0xFF16A34A)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: promoController,
                  decoration: const InputDecoration(
                    labelText: 'Promo code',
                    prefixIcon: Icon(Icons.discount_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 96,
                child: ElevatedButton(
                  onPressed: onApplyPromo,
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentTripsCard extends StatelessWidget {
  const _RecentTripsCard({required this.myTrips});

  final List<MyTripRecord> myTrips;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Trips',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (myTrips.isEmpty)
            const Text('Confirmed bookings will appear here after checkout.')
          else
            ...myTrips.take(3).map(
              (trip) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trip.bookingId,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(trip.route),
                      const SizedBox(height: 6),
                      Text('${trip.when} • ${trip.vehicle} • ₹${trip.fare}'),
                      const SizedBox(height: 6),
                      Text(
                        trip.status,
                        style: const TextStyle(
                          color: Color(0xFF16A34A),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MapTag extends StatelessWidget {
  const _MapTag({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xEFFFFFFF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF475569))),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

enum RideDirection { oneWay, roundTrip }

extension RideDirectionX on RideDirection {
  String get label => this == RideDirection.oneWay ? 'ONE WAY' : 'ROUND TRIP';
}

enum ReturnMode { sameDay, differentDay }

extension ReturnModeX on ReturnMode {
  String get label => this == ReturnMode.sameDay ? 'Same return date' : 'Different return date';
}

enum TripPurpose { outstation, local, airport, hillStation, corporate }

extension TripPurposeX on TripPurpose {
  String get label => switch (this) {
        TripPurpose.outstation => 'Outstation',
        TripPurpose.local => 'Local',
        TripPurpose.airport => 'Airport',
        TripPurpose.hillStation => 'Hill Station',
        TripPurpose.corporate => 'Corporate',
      };

  String get emoji => switch (this) {
        TripPurpose.outstation => '🧳',
        TripPurpose.local => '🏙️',
        TripPurpose.airport => '✈️',
        TripPurpose.hillStation => '🏔️',
        TripPurpose.corporate => '💼',
      };

  String get notes => switch (this) {
        TripPurpose.outstation => 'Toll charges and driver allowance may apply.',
        TripPurpose.local => 'Best for within city rides and short transfers.',
        TripPurpose.airport => 'Flight tracking and terminal pickup support ready.',
        TripPurpose.hillStation => 'Includes route safety and terrain-aware planning.',
        TripPurpose.corporate => 'Preferred for business travel and scheduled billing.',
      };

  int get tollEstimate => switch (this) {
        TripPurpose.outstation => 210,
        TripPurpose.local => 20,
        TripPurpose.airport => 90,
        TripPurpose.hillStation => 180,
        TripPurpose.corporate => 55,
      };
}

enum VehicleCategory { cars, other }

class VehicleOption {
  const VehicleOption({
    required this.name,
    required this.category,
    required this.emoji,
    required this.capacity,
    required this.luggage,
    required this.pricePerKm,
    required this.baseFare,
    this.badge,
  });

  final String name;
  final VehicleCategory category;
  final String emoji;
  final String capacity;
  final String luggage;
  final int pricePerKm;
  final int baseFare;
  final String? badge;
}

const List<VehicleOption> vehicleOptions = [
  VehicleOption(
    name: 'Sedan',
    category: VehicleCategory.cars,
    emoji: '🚗',
    capacity: '4',
    luggage: '2 bags',
    pricePerKm: 18,
    baseFare: 220,
    badge: 'Most Popular',
  ),
  VehicleOption(
    name: 'SUV',
    category: VehicleCategory.cars,
    emoji: '🚙',
    capacity: '6',
    luggage: '4 bags',
    pricePerKm: 24,
    baseFare: 320,
  ),
  VehicleOption(
    name: 'Hatchback',
    category: VehicleCategory.cars,
    emoji: '🚕',
    capacity: '4',
    luggage: '2 bags',
    pricePerKm: 15,
    baseFare: 180,
    badge: 'Best Value',
  ),
  VehicleOption(
    name: 'Innova / MUV',
    category: VehicleCategory.cars,
    emoji: '🚐',
    capacity: '7',
    luggage: '5 bags',
    pricePerKm: 27,
    baseFare: 360,
  ),
  VehicleOption(
    name: 'Luxury Car',
    category: VehicleCategory.cars,
    emoji: '💎',
    capacity: '4',
    luggage: '3 bags',
    pricePerKm: 42,
    baseFare: 680,
  ),
  VehicleOption(
    name: 'Auto Rickshaw',
    category: VehicleCategory.other,
    emoji: '🛺',
    capacity: '3',
    luggage: '1 bag',
    pricePerKm: 10,
    baseFare: 90,
  ),
  VehicleOption(
    name: 'Bike Taxi',
    category: VehicleCategory.other,
    emoji: '🏍️',
    capacity: '1',
    luggage: 'Backpack',
    pricePerKm: 8,
    baseFare: 60,
  ),
  VehicleOption(
    name: 'Mini Bus',
    category: VehicleCategory.other,
    emoji: '🚐',
    capacity: '12',
    luggage: '8 bags',
    pricePerKm: 36,
    baseFare: 720,
  ),
  VehicleOption(
    name: 'Bus / Tempo',
    category: VehicleCategory.other,
    emoji: '🚌',
    capacity: '20',
    luggage: '10 bags',
    pricePerKm: 52,
    baseFare: 1180,
  ),
  VehicleOption(
    name: 'Goods Vehicle',
    category: VehicleCategory.other,
    emoji: '🚛',
    capacity: 'Cargo',
    luggage: 'Heavy load',
    pricePerKm: 28,
    baseFare: 540,
  ),
];

enum PaymentType { cash, wallet, upi, card, netBanking, payLater }

class PaymentMethodOption {
  const PaymentMethodOption({
    required this.type,
    required this.label,
    required this.emoji,
  });

  final PaymentType type;
  final String label;
  final String emoji;
}

const List<PaymentMethodOption> paymentMethods = [
  PaymentMethodOption(type: PaymentType.cash, label: 'Cash', emoji: '💵'),
  PaymentMethodOption(type: PaymentType.wallet, label: 'Wallet', emoji: '👛'),
  PaymentMethodOption(type: PaymentType.upi, label: 'UPI', emoji: '📱'),
  PaymentMethodOption(type: PaymentType.card, label: 'Credit / Debit Card', emoji: '💳'),
  PaymentMethodOption(type: PaymentType.netBanking, label: 'Net Banking', emoji: '🏦'),
  PaymentMethodOption(type: PaymentType.payLater, label: 'Pay Later', emoji: '🔖'),
];

class MyTripRecord {
  const MyTripRecord({
    required this.bookingId,
    required this.route,
    required this.when,
    required this.vehicle,
    required this.fare,
    required this.status,
  });

  final String bookingId;
  final String route;
  final String when;
  final String vehicle;
  final int fare;
  final String status;
}

class PickedMapLocation {
  const PickedMapLocation({
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  final String label;
  final double latitude;
  final double longitude;
}

class _MapLocationPickerPage extends StatefulWidget {
  const _MapLocationPickerPage({
    required this.title,
    required this.initialLabel,
  });

  final String title;
  final String initialLabel;

  @override
  State<_MapLocationPickerPage> createState() => _MapLocationPickerPageState();
}

class _MapLocationPickerPageState extends State<_MapLocationPickerPage> {
  Position? _selectedPosition;
  PickedMapLocation? _selectedLocation;
  final TextEditingController _searchController = TextEditingController();
  final List<PickedMapLocation> _searchResults = [];
  MapboxMap? _mapboxMap;
  bool _searching = false;
  bool _resolving = false;

  String get _selectedLabel {
    final selected = _selectedLocation;
    if (selected != null) {
      return selected.label;
    }
    final point = _selectedPosition;
    if (point == null) {
      return widget.initialLabel.isEmpty
          ? 'Tap on the map to choose a location'
          : widget.initialLabel;
    }
    return 'Lat ${point.lat.toStringAsFixed(5)}, Lng ${point.lng.toStringAsFixed(5)}';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onMapTap(MapContentGestureContext context) async {
    setState(() {
      _selectedPosition = context.point.coordinates;
      _selectedLocation = null;
      _resolving = true;
    });
    await _reverseGeocode(
      latitude: context.point.coordinates.lat.toDouble(),
      longitude: context.point.coordinates.lng.toDouble(),
    );
  }

  void _confirmSelection() {
    final selected = _selectedLocation;
    if (selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose a location from the map, search, or my location.'),
        ),
      );
      return;
    }

    Navigator.of(context).pop(selected);
  }

  Future<void> _searchPlaces() async {
    final query = _searchController.text.trim();
    if (query.length < 2) {
      setState(() => _searchResults.clear());
      return;
    }

    setState(() => _searching = true);
    try {
      final encoded = Uri.encodeQueryComponent(query);
      final response =
          await http.get(Uri.parse(MapboxConfig.forwardGeocodingUrl(encoded)));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final features = (data['features'] as List<dynamic>? ?? <dynamic>[]);

      final results = features
          .map(_featureToLocation)
          .whereType<PickedMapLocation>()
          .toList();

      setState(() {
        _searchResults
          ..clear()
          ..addAll(results);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to search locations right now.')),
      );
    } finally {
      if (mounted) {
        setState(() => _searching = false);
      }
    }
  }

  Future<void> _reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
          MapboxConfig.reverseGeocodingUrl(
            latitude: latitude,
            longitude: longitude,
          ),
        ),
      );
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final features = (data['features'] as List<dynamic>? ?? <dynamic>[]);
      final picked = features.isEmpty
          ? PickedMapLocation(
              label:
                  'Lat ${latitude.toStringAsFixed(5)}, Lng ${longitude.toStringAsFixed(5)}',
              latitude: latitude,
              longitude: longitude,
            )
          : _featureToLocation(features.first) ??
              PickedMapLocation(
                label:
                    'Lat ${latitude.toStringAsFixed(5)}, Lng ${longitude.toStringAsFixed(5)}',
                latitude: latitude,
                longitude: longitude,
              );

      if (!mounted) return;
      setState(() {
        _selectedLocation = picked;
        _resolving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _selectedLocation = PickedMapLocation(
          label:
              'Lat ${latitude.toStringAsFixed(5)}, Lng ${longitude.toStringAsFixed(5)}',
          latitude: latitude,
          longitude: longitude,
        );
        _resolving = false;
      });
    }
  }

  PickedMapLocation? _featureToLocation(dynamic raw) {
    if (raw is! Map<String, dynamic>) return null;
    final geometry = raw['geometry'] as Map<String, dynamic>?;
    final coordinates = geometry?['coordinates'];
    if (coordinates is! List || coordinates.length < 2) return null;

    final longitude = (coordinates[0] as num).toDouble();
    final latitude = (coordinates[1] as num).toDouble();
    final properties = raw['properties'] as Map<String, dynamic>?;
    final label =
        (properties?['full_address'] ??
                raw['place_name'] ??
                raw['name'] ??
                properties?['name'] ??
                'Lat ${latitude.toStringAsFixed(5)}, Lng ${longitude.toStringAsFixed(5)}')
            .toString();

    return PickedMapLocation(
      label: label,
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<void> _useMyLocation() async {
    try {
      final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Location services are disabled.';
      }

      var permission = await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
      }
      if (permission == geo.LocationPermission.denied ||
          permission == geo.LocationPermission.deniedForever) {
        throw 'Location permission not granted.';
      }

      final position = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.high,
        ),
      );

      final mapPosition = Position(position.longitude, position.latitude);
      _mapboxMap?.setCamera(
        CameraOptions(
          center: Point(coordinates: mapPosition),
          zoom: 15,
        ),
      );
      setState(() {
        _selectedPosition = mapPosition;
        _selectedLocation = null;
        _resolving = true;
      });
      await _reverseGeocode(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  void _selectSearchResult(PickedMapLocation location) {
    final position = Position(location.longitude, location.latitude);
    _mapboxMap?.setCamera(
      CameraOptions(
        center: Point(coordinates: position),
        zoom: 15,
      ),
    );
    setState(() {
      _selectedPosition = position;
      _selectedLocation = location;
      _searchResults.clear();
      _searchController.text = location.label;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: MapWidget(
              cameraOptions: CameraOptions(
                center: Point(coordinates: Position(77.5946, 12.9716)),
                zoom: 11.5,
                bearing: 0,
                pitch: 0,
              ),
              onMapCreated: (mapboxMap) {
                _mapboxMap = mapboxMap;
              },
              onTapListener: (context) {
                unawaited(_onMapTap(context));
              },
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.white,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xEFFFFFFF),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _searchController,
                                        textInputAction: TextInputAction.search,
                                        onSubmitted: (_) => _searchPlaces(),
                                        decoration: const InputDecoration(
                                          hintText: 'Search place or address',
                                          prefixIcon: Icon(Icons.search),
                                          isDense: true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    IconButton.filled(
                                      onPressed: _searching ? null : _searchPlaces,
                                      icon: _searching
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Icon(Icons.search),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      onPressed: _useMyLocation,
                                      icon: const Icon(Icons.my_location),
                                    ),
                                  ],
                                ),
                                if (_searchResults.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxHeight: 180),
                                    child: ListView.separated(
                                      shrinkWrap: true,
                                      itemCount: _searchResults.length,
                                      separatorBuilder: (_, _) =>
                                          const Divider(height: 1),
                                      itemBuilder: (context, index) {
                                        final item = _searchResults[index];
                                        return ListTile(
                                          dense: true,
                                          leading: const Icon(Icons.place_outlined),
                                          title: Text(
                                            item.label,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          onTap: () => _selectSearchResult(item),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Center(
            child: IgnorePointer(
              child: Icon(
                Icons.location_pin,
                size: 44,
                color: Color(0xFFEA580C),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xF8FFFFFF),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Selected location',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(_resolving ? 'Fetching address...' : _selectedLabel),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: _confirmSelection,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Use this location'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
