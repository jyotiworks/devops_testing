import 'package:flutter/material.dart';

import '../../domain/entities/auth_models.dart';

class SocialSignInSection extends StatelessWidget {
  const SocialSignInSection({
    super.key,
    required this.onProviderTap,
  });

  final ValueChanged<AuthProviderOption> onProviderTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Row(
          children: [
            Expanded(child: Divider()),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('or continue with'),
            ),
            Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onProviderTap(AuthProviderOption.google),
                icon: const Icon(Icons.g_mobiledata, size: 28),
                label: const Text('Google'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onProviderTap(AuthProviderOption.apple),
                icon: const Icon(Icons.apple),
                label: const Text('Apple'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
