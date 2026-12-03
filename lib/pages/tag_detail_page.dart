import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/tag.dart';
import '../state/tag_store.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/time_ago.dart';
import '../widgets/app_background.dart';
import '../widgets/buzzer_button.dart';
import '../widgets/dialogs.dart';
import '../widgets/floor_plan_map.dart';
import '../widgets/glass_card.dart';
import '../widgets/glass_circle_button.dart';
import '../widgets/status_pill.dart';

class TagDetailPage extends StatefulWidget {
  const TagDetailPage({super.key, required this.store, required this.tagId});

  final TagStore store;
  final String tagId;

  @override
  State<TagDetailPage> createState() => _TagDetailPageState();
}

class _TagDetailPageState extends State<TagDetailPage> {
  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(milliseconds: 1500),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 88),
        ),
      );
  }

  Future<void> _ring(Tag tag) async {
    if (widget.store.isRinging(tag.id)) return;
    HapticFeedback.mediumImpact();
    try {
      await widget.store.ringBuzzer(tag.id);
      if (!mounted) return;
      _toast('Buzzer & LED on · auto-off in 10 seconds');
    } catch (_) {
      if (!mounted) return;
      _toast('Could not ring the tag. Check your connection.');
    }
  }

  Future<void> _rename(Tag tag) async {
    final name = await showRenameTagDialog(context, initialName: tag.name);
    if (name == null || !mounted) return;
    await widget.store.renameTag(tag.id, name);
    if (!mounted) return;
    _toast('Tag renamed');
  }

  Future<void> _delete(Tag tag) async {
    final confirmed = await showDeleteTagDialog(context, tagName: tag.name);
    if (!confirmed || !mounted) return;
    await widget.store.deleteTag(tag.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: widget.store,
            builder: (context, _) {
              final tag = widget.store.tagById(widget.tagId);
              if (tag == null) {
                return const SizedBox.shrink();
              }
              final ringing = widget.store.isRinging(tag.id);

              return Column(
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
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              tag.name,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.pageTitle,
                            ),
                          ),
                        ),
                        _menu(tag),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Column(
                        children: [
                          _mapCard(tag),
                          const SizedBox(height: 14),
                          _infoCard(tag, ringing),
                          if (ringing) ...[
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.graphic_eq_rounded,
                                  size: 15,
                                  color: AppColors.accentEnd,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Ringing · turns off automatically',
                                  style: AppText.meta.copyWith(fontSize: 12.5),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Center(
                      child: BuzzerButton(
                        active: ringing || tag.alert,
                        disabled: ringing,
                        onTap: () => _ring(tag),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _menu(Tag tag) {
    return PopupMenuButton<String>(
      tooltip: '',
      color: const Color(0xFF0E1A2C),
      surfaceTintColor: Colors.transparent,
      offset: const Offset(0, 50),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      onSelected: (value) {
        if (value == 'rename') {
          _rename(tag);
        } else {
          _delete(tag);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'rename',
          height: 46,
          child: _menuRow(Icons.edit_rounded, 'Rename', AppColors.textPrimary),
        ),
        PopupMenuItem<String>(
          value: 'delete',
          height: 46,
          child: _menuRow(
            Icons.delete_outline_rounded,
            'Delete tag',
            AppColors.danger,
          ),
        ),
      ],
      child: const GlassCircleButton(icon: Icons.more_horiz_rounded),
    );
  }

  Widget _menuRow(IconData icon, String label, Color color) {
    return Row(
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _mapCard(Tag tag) {
    return GlassCard(
      radius: 30,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('LAST KNOWN LOCATION', style: AppText.sectionLabel),
              ),
              StatusPill(status: tag.statusAt(DateTime.now())),
            ],
          ),
          const SizedBox(height: 14),
          FloorPlanMap(tag: tag),
          const SizedBox(height: 12),
          const _Legend(),
        ],
      ),
    );
  }

  Widget _infoCard(Tag tag, bool ringing) {
    final active = ringing || tag.alert;
    final rows = <Widget>[
      _InfoRow(label: 'Last tracked', value: timeAgo(tag.lastSeen)),
      _InfoRow(label: 'Zone', value: tag.zone),
      _InfoRow(label: 'Coordinates', value: tag.coordinateLabel),
      _InfoRow(label: 'Accuracy', value: tag.accuracyLabel),
      _InfoRow(
        label: 'Buzzer & LED',
        value: ringing ? 'Ringing' : (tag.alert ? 'On' : 'Off'),
        accent: active,
      ),
      _InfoRow(label: 'MAC address', value: tag.id),
    ];

    return GlassCard(
      radius: 30,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i != rows.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                color: Colors.white.withValues(alpha: 0.08),
              ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.accent = false,
  });

  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Row(
        children: [
          Text(label, style: AppText.body.copyWith(fontSize: 15.5)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppText.metaValue.copyWith(
                color: accent ? AppColors.accentEnd : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final labelStyle = AppText.meta.copyWith(fontSize: 13);
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: AppColors.receiver,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 7),
        Text('Receiver', style: labelStyle),
        const SizedBox(width: 20),
        const SizedBox(
          width: 12,
          height: 12,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.accentEnd,
                shape: BoxShape.circle,
              ),
              child: SizedBox(width: 10, height: 10),
            ),
          ),
        ),
        const SizedBox(width: 7),
        Text('Tag', style: labelStyle),
      ],
    );
  }
}
