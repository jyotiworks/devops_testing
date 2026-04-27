import 'package:flutter/material.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  static const List<_NotificationItem> _items = [
    _NotificationItem(
      title: 'Driver request accepted',
      description: 'Your recent personal vehicle request has been reviewed.',
      time: '2 min ago',
      icon: Icons.check_circle_outline_rounded,
      accent: Color(0xFF0F766E),
    ),
    _NotificationItem(
      title: 'New verified driver added',
      description: 'A premium city driver is now available in your area.',
      time: '24 min ago',
      icon: Icons.person_add_alt_1_rounded,
      accent: Color(0xFF0B3B8C),
    ),
    _NotificationItem(
      title: 'Business hiring reminder',
      description: 'Complete your cab driver hiring form to receive quotes.',
      time: '1 hr ago',
      icon: Icons.business_center_outlined,
      accent: Color(0xFFF97316),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Notifications'),
        centerTitle: true,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = _items[index];
          return Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: item.accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(item.icon, color: item.accent),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(item.description),
                      const SizedBox(height: 8),
                      Text(
                        item.time,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NotificationItem {
  const _NotificationItem({
    required this.title,
    required this.description,
    required this.time,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String description;
  final String time;
  final IconData icon;
  final Color accent;
}
