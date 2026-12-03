import 'package:flutter/material.dart';

import '../models/tag.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/time_ago.dart';
import 'glass_card.dart';
import 'status_pill.dart';

class TagTile extends StatelessWidget {
  const TagTile({
    super.key,
    required this.tag,
    required this.onTap,
    this.onLongPress,
  });

  final Tag tag;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final status = tag.statusAt(DateTime.now());

    return GlassCard(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      onTap: onTap,
      onLongPress: onLongPress,
      child: Row(
        children: [
          TagOrb(status: status),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tag.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.tileTitle,
                ),
                const SizedBox(height: 6),
                Text(
                  tag.zone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body,
                ),
                const SizedBox(height: 2),
                Text(
                  '(${tag.coordinateLabel})',
                  style: AppText.meta.copyWith(fontSize: 13.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(timeAgo(tag.lastSeen), style: AppText.meta),
              const SizedBox(height: 10),
              StatusPill(status: status),
            ],
          ),
        ],
      ),
    );
  }
}

class TagOrb extends StatelessWidget {
  const TagOrb({super.key, required this.status, this.size = 56});

  final TagStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final active = status == TagStatus.active;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: active
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF3FA9FF), Color(0xFF25D9C0)],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2B3648), Color(0xFF161E2B)],
              ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: AppColors.accentEnd.withValues(alpha: 0.3),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Center(
        child: Container(
          width: size * 0.46,
          height: size * 0.46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: active ? 0.95 : 0.5),
              width: 2.6,
            ),
          ),
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: active ? 0.95 : 0.55),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
