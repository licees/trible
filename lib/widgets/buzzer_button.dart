import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class BuzzerButton extends StatelessWidget {
  const BuzzerButton({
    super.key,
    required this.active,
    required this.onTap,
    this.busy = false,
    this.disabled = false,
    this.size = 58,
  });

  final bool active;
  final bool busy;

  /// Greys the button out and ignores taps while the tag is already ringing.
  final bool disabled;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final enabled = !busy && !disabled;
    final highlight = active && !disabled;

    return Tooltip(
      message: disabled
          ? 'Buzzer & LED is on'
          : (active
                ? 'Ring buzzer & LED again'
                : 'Ring buzzer & LED for 10 seconds'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: highlight
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.accentStart, AppColors.accentEnd],
                  )
                : null,
            color: highlight
                ? null
                : Colors.white.withValues(alpha: disabled ? 0.03 : 0.07),
            border: Border.all(
              color: highlight
                  ? Colors.transparent
                  : Colors.white.withValues(alpha: disabled ? 0.08 : 0.18),
            ),
            boxShadow: highlight
                ? [
                    BoxShadow(
                      color: AppColors.accentEnd.withValues(alpha: 0.45),
                      blurRadius: 24,
                      spreadRadius: 1,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: busy
              ? Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation(
                        active ? AppColors.onAccent : AppColors.textPrimary,
                      ),
                    ),
                  ),
                )
              : Icon(
                  active
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  size: 25,
                  color: highlight
                      ? AppColors.onAccent
                      : (disabled
                            ? AppColors.textMuted
                            : AppColors.textPrimary),
                ),
        ),
      ),
    );
  }
}
