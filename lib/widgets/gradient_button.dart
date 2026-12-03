import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Blue → teal call to action with the soft glow from the mockup.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    this.onPressed,
    this.busy = false,
    this.leading,
    this.height = 58,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? leading;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onPressed : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1 : 0.72,
        child: Container(
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [AppColors.accentStart, AppColors.accentEnd],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.accentEnd.withValues(alpha: 0.32),
                blurRadius: 26,
                spreadRadius: 1,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation(AppColors.onAccent),
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leading != null) ...[
                      Icon(leading, color: AppColors.onAccent, size: 22),
                      const SizedBox(width: 8),
                    ],
                    Text(label, style: AppText.button),
                  ],
                ),
        ),
      ),
    );
  }
}
