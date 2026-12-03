import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'glass_card.dart';

class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: SizedBox(
        height: 54,
        child: Row(
          children: [
            const Icon(Icons.search_rounded, size: 24, color: AppColors.textMuted),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                style: AppText.field,
                cursorColor: AppColors.accentEnd,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration.collapsed(
                  hintText: 'Search tags',
                  hintStyle: AppText.fieldHint,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
