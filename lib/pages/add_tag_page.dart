import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/tag_repository.dart';
import '../state/tag_store.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/glass_card.dart';
import '../widgets/glass_circle_button.dart';
import '../widgets/gradient_button.dart';

class AddTagPage extends StatefulWidget {
  const AddTagPage({super.key, required this.store});

  final TagStore store;

  @override
  State<AddTagPage> createState() => _AddTagPageState();
}

class _AddTagPageState extends State<AddTagPage> {
  static final RegExp _macPattern = RegExp(
    r'^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$',
  );

  final TextEditingController _name = TextEditingController();
  final TextEditingController _mac = TextEditingController();

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _mac.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final mac = _mac.text.trim().toUpperCase();

    if (name.isEmpty) {
      setState(() => _error = 'Give this tag a name before saving.');
      return;
    }
    if (!_macPattern.hasMatch(mac)) {
      setState(
        () => _error = 'Enter a valid MAC address, e.g. A4:C1:38:9F:2B:01.',
      );
      return;
    }
    if (widget.store.tagById(mac) != null) {
      setState(() => _error = 'A tag with this MAC address already exists.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    // X/Y come from the tag's latest Firebase reading, not from this form.
    // The repository checks that the MAC already exists in the database.
    try {
      await widget.store.addTag(name: name, mac: mac);
    } on TagNotFoundException {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error =
            'No tag with this MAC address was found in the database. '
            'Make sure the tag is powered on and reporting.';
      });
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not add the tag. Check your connection and try again.';
      });
      return;
    }

    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                child: Row(
                  children: [
                    GlassCircleButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      iconSize: 18,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'Add New Tag',
                          textAlign: TextAlign.center,
                          style: AppText.pageTitle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 46),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _detailsCard(),
                      const SizedBox(height: 14),
                      _positionNote(),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: AppColors.danger,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 22),
                      GradientButton(
                        label: 'Add Tag',
                        leading: Icons.add_rounded,
                        busy: _saving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailsCard() {
    return GlassCard(
      radius: 28,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FieldLabel('Tag name'),
          const SizedBox(height: 8),
          _input(
            controller: _name,
            hint: 'e.g. Toolbox Tag',
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 16),
          const _FieldLabel('MAC address'),
          const SizedBox(height: 8),
          _input(
            controller: _mac,
            hint: 'A4:C1:38:9F:2B:01',
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
          ),
          const SizedBox(height: 10),
          Text(
            'The MAC address is the tag ID, so it must match the device.',
            style: AppText.meta.copyWith(fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  Widget _positionNote() {
    return GlassCard(
      radius: 24,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: AppColors.accentEnd.withValues(alpha: 0.14),
            ),
            child: const Icon(
              Icons.my_location_rounded,
              size: 19,
              color: AppColors.accentEnd,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Position comes from Firebase',
                  style: AppText.metaValue.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 3),
                Text(
                  'X and Y are read from the tag\'s latest reading when you save, so there is nothing to type here.',
                  style: AppText.meta.copyWith(fontSize: 12.5, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String hint,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool autocorrect = true,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.05),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: TextField(
        controller: controller,
        autocorrect: autocorrect,
        enableSuggestions: autocorrect,
        textCapitalization: textCapitalization,
        onChanged: (_) => setState(() => _error = null),
        style: AppText.field,
        cursorColor: AppColors.accentEnd,
        decoration: InputDecoration.collapsed(
          hintText: hint,
          hintStyle: AppText.fieldHint,
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppText.sectionLabel.copyWith(fontSize: 11, letterSpacing: 1),
    );
  }
}
