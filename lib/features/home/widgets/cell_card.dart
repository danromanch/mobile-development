import 'package:flutter/material.dart';

import '../../../app_theme.dart';
import '../../../core/models/delivery_model.dart';

String formatDeliveryDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);
  if (target == today) return 'Today';
  if (target == today.subtract(const Duration(days: 1))) return 'Yesterday';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}';
}

class CellCard extends StatelessWidget {
  const CellCard({super.key, required this.cell, this.delivery, this.onRemove});

  final int cell;
  final DeliveryModel? delivery;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final isEmpty = delivery == null;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isEmpty ? AppTheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isEmpty ? AppTheme.border : AppTheme.accent,
          width: isEmpty ? 1 : 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isEmpty ? AppTheme.border : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isEmpty ? Icons.inbox_outlined : Icons.mark_email_unread_outlined,
              size: 20,
              color: isEmpty ? AppTheme.subtle : AppTheme.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: isEmpty
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cell $cell',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.subtle,
                        ),
                      ),
                      const Text(
                        'Empty',
                        style: TextStyle(fontSize: 12, color: AppTheme.subtle),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cell $cell  ·  ${delivery!.senderName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              delivery!.itemDescription,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.subtle,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            formatDeliveryDate(delivery!.addedAt),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.subtle,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          if (!isEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
              onPressed: onRemove,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }
}
