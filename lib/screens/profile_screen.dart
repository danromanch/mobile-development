import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../widgets/app_button.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppTheme.primary,
        title: Text('Profile', style: Theme.of(context).textTheme.headlineMedium),
        leading: BackButton(onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const _ProfileHeader(),
              const SizedBox(height: 20),
              const _InfoCard(
                title: 'Personal Info',
                tiles: [
                  _InfoTile(icon: Icons.mail_outline, label: 'Email', value: 'john.doe@example.com'),
                  _InfoTile(icon: Icons.phone_outlined, label: 'Phone', value: '+380 99 123 45 67'),
                  _InfoTile(icon: Icons.home_outlined, label: 'Address', value: '123 Main St, Kyiv'),
                ],
              ),
              const SizedBox(height: 16),
              const _InfoCard(
                title: 'Mailbox',
                tiles: [
                  _InfoTile(icon: Icons.inbox_outlined, label: 'Mailbox ID', value: '#MB-00142'),
                  _InfoTile(icon: Icons.location_on_outlined, label: 'Location', value: 'Home · Floor 1'),
                  _InfoTile(icon: Icons.notifications_outlined, label: 'Notifications', value: 'Enabled'),
                ],
              ),
              const SizedBox(height: 32),
              AppButton(
                label: 'Sign Out',
                outlined: true,
                onTap: () => Navigator.pushReplacementNamed(context, '/login'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 44,
          backgroundColor: AppTheme.primary,
          child: const Text(
            'JD',
            style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 12),
        Text('John Doe', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text('john.doe@example.com', style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.tiles});

  final String title;
  final List<_InfoTile> tiles;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 16)),
          const SizedBox(height: 12),
          ...tiles,
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.subtle),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
                Text(value, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
