import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/app_routes.dart';
import '../../../auth/domain/entities/auth_models.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class DashboardHomePage extends StatefulWidget {
  const DashboardHomePage({super.key, required this.session});

  final AuthSession? session;

  @override
  State<DashboardHomePage> createState() => _DashboardHomePageState();
}

class _DashboardHomePageState extends State<DashboardHomePage> {
  final TextEditingController _citySearchController = TextEditingController();
  int _currentTabIndex = 0;
  String _selectedAccountItem = 'Dashboard';

  static final List<HiringFormPageArgs> _personalOptions = [
    const HiringFormPageArgs(
      title: 'One Way Booking',
      subtitle: 'Hire a driver for one-time point-to-point travel.',
      category: 'Personal Use',
      accent: Color(0xFF0B3B8C),
      icon: Icons.trending_flat_rounded,
    ),
    const HiringFormPageArgs(
      title: 'Round Trip Booking',
      subtitle: 'Book a driver for onward and return travel in one flow.',
      category: 'Personal Use',
      accent: Color(0xFFF97316),
      icon: Icons.sync_alt_rounded,
    ),
    const HiringFormPageArgs(
      title: 'Permanent Driver Hiring',
      subtitle: 'Request a long-term dedicated driver for your vehicle.',
      category: 'Personal Use',
      accent: Color(0xFF0F766E),
      icon: Icons.badge_rounded,
    ),
  ];

  static final List<HiringFormPageArgs> _businessOptions = [
    const HiringFormPageArgs(
      title: 'Cab Driver Hiring',
      subtitle: 'Source trained cab drivers for daily commercial rides.',
      category: 'Business Hiring',
      accent: Color(0xFF1D4ED8),
      icon: Icons.local_taxi_rounded,
    ),
    const HiringFormPageArgs(
      title: 'School Driver Hiring',
      subtitle: 'Hire verified school-route drivers with child-safe experience.',
      category: 'Business Hiring',
      accent: Color(0xFFF59E0B),
      icon: Icons.school_rounded,
    ),
    const HiringFormPageArgs(
      title: 'Truck Driver Hiring',
      subtitle: 'Find heavy-vehicle drivers for logistics and cargo movement.',
      category: 'Business Hiring',
      accent: Color(0xFFDC2626),
      icon: Icons.local_shipping_rounded,
    ),
    const HiringFormPageArgs(
      title: 'Hotel Driver Hiring',
      subtitle: 'Add guest mobility support for hotels and hospitality teams.',
      category: 'Business Hiring',
      accent: Color(0xFF7C3AED),
      icon: Icons.hotel_rounded,
    ),
  ];

  static const List<DriverProfile> _drivers = [
    DriverProfile(
      name: 'Arjun Mehta',
      experience: '6 years',
      rating: 4.9,
      speciality: 'Sedan, airport pickups',
      city: 'Bengaluru',
      availability: 'Available in 12 min',
      about:
          'Professional city driver with strong airport and corporate route experience.',
    ),
    DriverProfile(
      name: 'Rakesh Yadav',
      experience: '8 years',
      rating: 4.8,
      speciality: 'SUV, outstation trips',
      city: 'Delhi',
      availability: 'Available tomorrow',
      about:
          'Experienced in family road trips, intercity travel, and premium clients.',
    ),
    DriverProfile(
      name: 'Karan Joshi',
      experience: '4 years',
      rating: 4.7,
      speciality: 'Permanent duty, personal chauffeurs',
      city: 'Mumbai',
      availability: 'Available today',
      about:
          'Best suited for recurring home-office routes and permanent driver requests.',
    ),
  ];

  static const List<CityEntry> _popularCities = [
    CityEntry(name: 'Ahmedabad', icon: Icons.mosque_outlined),
    CityEntry(name: 'Bengaluru', icon: Icons.apartment_rounded),
    CityEntry(name: 'Chandigarh', icon: Icons.park_outlined),
    CityEntry(name: 'Chennai', icon: Icons.account_balance_outlined),
    CityEntry(name: 'Delhi', icon: Icons.temple_buddhist_outlined),
    CityEntry(name: 'Hyderabad', icon: Icons.fort_outlined),
    CityEntry(name: 'Jaipur', icon: Icons.holiday_village_outlined),
    CityEntry(name: 'Lucknow', icon: Icons.location_city_outlined),
    CityEntry(name: 'Mumbai', icon: Icons.architecture_rounded),
    CityEntry(name: 'Pune', icon: Icons.account_balance_rounded),
  ];

  static const List<String> _otherCities = [
    'Bhopal',
    'Bhubaneswar',
    'Dehradun',
    'Goa',
    'Gurugram',
    'Guwahati',
    'Haridwar',
    'Indore',
    'Kanpur',
    'Mysuru',
    'Nagpur',
    'Nashik',
    'Noida',
    'Patna',
    'Ranchi',
    'Shimla',
    'Siliguri',
    'Surat',
    'Udaipur',
    'Vadodara',
    'Varanasi',
    'Visakhapatnam',
  ];

  @override
  void dispose() {
    _citySearchController.dispose();
    super.dispose();
  }

  void _openCity(BuildContext context, String city) {
    Navigator.of(context).pushNamed(
      AppRoutes.destinationDetail,
      arguments: DestinationSpot(
        title: city,
        description: 'Open city rides, driver booking, and destination details.',
        eta: 'City booking available',
        city: city,
        accent: const Color(0xFF0B3B8C),
        icon: Icons.location_city_rounded,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.session?.user;
    final firstName = user?.fullName.split(' ').first ?? 'Guest';
    final city = user?.city ?? 'Bengaluru';
    final query = _citySearchController.text.trim().toLowerCase();
    final filteredPopularCities = _popularCities
        .where((item) => item.name.toLowerCase().contains(query))
        .toList();
    final filteredOtherCities = _otherCities
        .where((item) => item.toLowerCase().contains(query))
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF8FAFF), Color(0xFFF5F7FB), Color(0xFFFFF7ED)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: IndexedStack(
            index: _currentTabIndex,
            children: [
              _DashboardScrollView(
                header: _DashboardHeader(
                  firstName: firstName,
                  city: city,
                ),
                sections: [
                  _buildHeroCard(),
                  _buildPersonalSection(city),
                  _buildBusinessSection(city),
                ],
              ),
              _DashboardScrollView(
                header: _DashboardHeader(
                  firstName: firstName,
                  city: city,
                ),
                sections: [
                  _buildPersonalSection(city),
                  _buildBusinessSection(city),
                ],
              ),
              _DashboardScrollView(
                header: _DashboardHeader(
                  firstName: firstName,
                  city: city,
                ),
                sections: [
                  _buildDriversSection(),
                  _buildCitiesSection(
                    filteredPopularCities: filteredPopularCities,
                    filteredOtherCities: filteredOtherCities,
                  ),
                ],
              ),
              _DashboardScrollView(
                header: _DashboardHeader(
                  firstName: firstName,
                  city: city,
                ),
                sections: [
                  _buildAccountSection(user),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTabIndex,
        onDestinationSelected: (index) {
          setState(() => _currentTabIndex = index);
        },
        height: 76,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE8F0FF),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.miscellaneous_services_outlined),
            selectedIcon: Icon(Icons.miscellaneous_services_rounded),
            label: 'Service',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_activity_outlined),
            selectedIcon: Icon(Icons.local_activity_rounded),
            label: 'Activity',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Account',
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
            colors: [Color(0xFF0B3B8C), Color(0xFF111827)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x240B1F44),
              blurRadius: 28,
              offset: Offset(0, 18),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Home Dashboard',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Book the right driver in minutes.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                height: 1.15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Choose from personal bookings, business driver hiring, trusted driver profiles, and popular city destinations.',
              style: TextStyle(
                color: Color(0xFFDCE7FF),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalSection(String city) {
    return _DashboardSection(
      title: 'Hire a Driver for your Personal Vehicle',
      subtitle:
          'Choose the best hiring mode for your own vehicle and trip duration.',
      child: Row(
        children: _personalOptions
            .map(
              (option) => Expanded(
                child: Padding(
                  padding:
                      EdgeInsets.only(right: option == _personalOptions.last ? 0 : 12),
                  child: _CompactActionCard(
                    title: option.title
                        .replaceAll(' Booking', '')
                        .replaceAll(' Driver Hiring', ''),
                    accent: option.accent,
                    icon: option.icon,
                    onTap: () => Navigator.of(context).pushNamed(
                      AppRoutes.hiringForm,
                      arguments: option.copyWith(city: city),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildBusinessSection(String city) {
    return _DashboardSection(
      title: 'Drivers for Business',
      subtitle:
          'Staff up with role-specific professional drivers for business operations.',
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
        ),
        itemCount: _businessOptions.length,
        itemBuilder: (context, index) {
          final option = _businessOptions[index];
          return _BusinessCard(
            option: option,
            onTap: () => Navigator.of(context).pushNamed(
              AppRoutes.hiringForm,
              arguments: option.copyWith(city: city),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDriversSection() {
    return _DashboardSection(
      title: 'Drivers Directory',
      subtitle:
          'Browse top-rated drivers and open a full profile before booking.',
      child: Column(
        children: _drivers
            .map(
              (driver) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _DriverTile(
                  driver: driver,
                  onView: () => Navigator.of(context).pushNamed(
                    AppRoutes.driverDetail,
                    arguments: driver,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildCitiesSection({
    required List<CityEntry> filteredPopularCities,
    required List<String> filteredOtherCities,
  }) {
    return _DashboardSection(
      title: 'City Section',
      subtitle: 'Browse supported cities with icons and quick access.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _citySearchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search City',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Popular Cities',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth < 360 ? 2 : 3;
              final childAspectRatio = crossAxisCount == 2 ? 1.15 : 0.92;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredPopularCities.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: childAspectRatio,
                ),
                itemBuilder: (context, index) {
                  final item = filteredPopularCities[index];
                  return _CityCard(
                    city: item,
                    onTap: () => _openCity(context, item.name),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 22),
          const Text(
            'Other Cities',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: filteredOtherCities
                .map(
                  (item) => _CityChip(
                    label: item,
                    onTap: () => _openCity(context, item),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSection(AppUser? user) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: _AccountPanel(
        user: user,
        selectedItem: _selectedAccountItem,
        onItemSelected: (label) {
          if (label == 'Logout') {
            context.read<AuthBloc>().add(const AuthLogoutRequested());
            return;
          }
          setState(() => _selectedAccountItem = label);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text('$label page can be connected next.')),
            );
        },
      ),
    );
  }
}

class HiringFormPageArgs {
  const HiringFormPageArgs({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.accent,
    required this.icon,
    this.city,
  });

  final String title;
  final String subtitle;
  final String category;
  final Color accent;
  final IconData icon;
  final String? city;

  HiringFormPageArgs copyWith({
    String? title,
    String? subtitle,
    String? category,
    Color? accent,
    IconData? icon,
    String? city,
  }) {
    return HiringFormPageArgs(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      category: category ?? this.category,
      accent: accent ?? this.accent,
      icon: icon ?? this.icon,
      city: city ?? this.city,
    );
  }
}

class DriverProfile {
  const DriverProfile({
    required this.name,
    required this.experience,
    required this.rating,
    required this.speciality,
    required this.city,
    required this.availability,
    required this.about,
  });

  final String name;
  final String experience;
  final double rating;
  final String speciality;
  final String city;
  final String availability;
  final String about;
}

class DestinationSpot {
  const DestinationSpot({
    required this.title,
    required this.description,
    required this.eta,
    required this.city,
    required this.accent,
    required this.icon,
  });

  final String title;
  final String description;
  final String eta;
  final String city;
  final Color accent;
  final IconData icon;

  DestinationSpot copyWith({
    String? title,
    String? description,
    String? eta,
    String? city,
    Color? accent,
    IconData? icon,
  }) {
    return DestinationSpot(
      title: title ?? this.title,
      description: description ?? this.description,
      eta: eta ?? this.eta,
      city: city ?? this.city,
      accent: accent ?? this.accent,
      icon: icon ?? this.icon,
    );
  }
}

class CityEntry {
  const CityEntry({
    required this.name,
    required this.icon,
  });

  final String name;
  final IconData icon;
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.firstName,
    required this.city,
  });

  final String firstName;
  final String city;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 5),
      child: Row(
        children: [
          // Container(
          //   width: 52,
          //   height: 52,
          //   decoration: BoxDecoration(
          //     color: Colors.white,
          //     borderRadius: BorderRadius.circular(18),
          //     boxShadow: const [
          //       BoxShadow(
          //         color: Color(0x120B1F44),
          //         blurRadius: 16,
          //         offset: Offset(0, 10),
          //       ),
          //     ],
          //   ),
          //   child: const Icon(
          //     Icons.menu_rounded,
          //     color: Color(0xFF0B3B8C),
          //   ),
          // ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome back',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  firstName,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              InkWell(
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.notifications),
                borderRadius: BorderRadius.circular(18),
                child: Ink(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x120B1F44),
                        blurRadius: 16,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: Color(0xFF0B3B8C),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B3B8C),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x220B3B8C),
                      blurRadius: 12,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      city,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardScrollView extends StatelessWidget {
  const _DashboardScrollView({
    required this.header,
    required this.sections,
  });

  final Widget header;
  final List<Widget> sections;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: header),
        ...sections.map((section) => SliverToBoxAdapter(child: section)),
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ],
    );
  }
}

class _AccountPanel extends StatelessWidget {
  const _AccountPanel({
    required this.user,
    required this.selectedItem,
    required this.onItemSelected,
  });

  final AppUser? user;
  final String selectedItem;
  final ValueChanged<String> onItemSelected;

  static const _menuItems = [
    _DrawerItemData('Dashboard', Icons.dashboard_outlined),
    _DrawerItemData('Profile', Icons.person_outline_rounded),
    _DrawerItemData('My Bookings', Icons.book_online_outlined),
    _DrawerItemData('Driver Directory', Icons.groups_2_outlined),
    _DrawerItemData('Payments', Icons.account_balance_wallet_outlined),
    _DrawerItemData('Subscription', Icons.auto_awesome_outlined),
    _DrawerItemData('Support', Icons.info_outline_rounded),
    _DrawerItemData('Settings', Icons.settings_outlined),
    _DrawerItemData('Logout', Icons.logout_rounded, isDestructive: true),
  ];

  @override
  Widget build(BuildContext context) {
    final name = user?.fullName ?? 'Kuku';
    final email = user?.email ?? 'kuku2201@gmail.com';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: const Color(0xFFFDFDFF),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120B1F44),
            blurRadius: 20,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Spacer(),
              InkWell(
                onTap: () {},
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFD8E0EB)),
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          CircleAvatar(
            radius: 38,
            backgroundColor: const Color(0xFFF3E8FF),
            child: Text(
              name.characters.first.toUpperCase(),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Color(0xFF7C3AED),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            email,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFFE2E8F0)),
          const SizedBox(height: 10),
          ListView.separated(
            itemCount: _menuItems.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            separatorBuilder: (_, __) => const SizedBox(height: 4),
            itemBuilder: (context, index) {
              final item = _menuItems[index];
              final isSelected = item.label == selectedItem;
              return _DrawerMenuTile(
                item: item,
                isSelected: isSelected,
                onTap: () => onItemSelected(item.label),
              );
            },
          ),
        ]),
      );
  }
}

class _DrawerMenuTile extends StatelessWidget {
  const _DrawerMenuTile({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final _DrawerItemData item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconColor = item.isDestructive
        ? const Color(0xFFB45309)
        : isSelected
            ? const Color(0xFF0B3B8C)
            : const Color(0xFF64748B);
    final textColor = item.isDestructive
        ? const Color(0xFF92400E)
        : const Color(0xFF334155);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF1F5FF) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFFD8E6FF) : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(item.icon, size: 20, color: iconColor),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(
                  color: textColor,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItemData {
  const _DrawerItemData(
    this.label,
    this.icon, {
    this.isDestructive = false,
  });

  final String label;
  final IconData icon;
  final bool isDestructive;
}

class _DashboardSection extends StatelessWidget {
  const _DashboardSection({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x120B1F44),
              blurRadius: 20,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(subtitle),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(26),
      child: Ink(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [
            BoxShadow(
              color: Color(0x120B1F44),
              blurRadius: 18,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(subtitle),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 18,
              color: Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactActionCard extends StatelessWidget {
  const _CompactActionCard({
    required this.title,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x120B1F44),
              blurRadius: 14,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: accent),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BusinessCard extends StatelessWidget {
  const _BusinessCard({
    required this.option,
    required this.onTap,
  });

  final HiringFormPageArgs option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(26),
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: option.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(option.icon, color: option.accent),
              ),
              const SizedBox(height: 14),
              Text(
                option.title.replaceAll(' Hiring', ''),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DriverTile extends StatelessWidget {
  const _DriverTile({
    required this.driver,
    required this.onView,
  });

  final DriverProfile driver;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0B3B8C), Color(0xFFF97316)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: Text(
                    driver.name.characters.first,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      driver.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${driver.experience} experience • ${driver.city}'),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: Color(0xFFF97316),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      driver.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: Color(0xFF9A3412),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  driver.speciality,
                  style: const TextStyle(
                    color: Color(0xFF334155),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                driver.availability,
                style: const TextStyle(
                  color: Color(0xFF0F766E),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onView,
              child: const Text('View Driver'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CityCard extends StatelessWidget {
  const _CityCard({
    required this.city,
    required this.onTap,
  });

  final CityEntry city;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: Ink(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(city.icon, color: const Color(0xFF38BDF8)),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: Text(
                city.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  color: Color(0xFF475569),
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CityChip extends StatelessWidget {
  const _CityChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFFD8E0EB)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF475569),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
