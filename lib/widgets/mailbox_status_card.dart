import 'package:flutter/material.dart';

import '../app_theme.dart';

class MailboxStatusCard extends StatelessWidget {
  const MailboxStatusCard({
    super.key,
    required this.hasNewMail,
    required this.mailCount,
  });

  final bool hasNewMail;
  final int mailCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                hasNewMail ? 'New mail!' : 'No new mail',
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
              ),
              _CountBadge(count: mailCount, active: hasNewMail),
            ],
          ),
          const SizedBox(height: 16),
          const Icon(Icons.mark_email_unread_outlined, color: Colors.white60, size: 48),
          const SizedBox(height: 12),
          const Text('Mailbox #1 · Home', style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 4),
          const Text('Last checked: 5 min ago', style: TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count, required this.active});

  final int count;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: active ? AppTheme.accent : Colors.white24,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$count items',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }
}
