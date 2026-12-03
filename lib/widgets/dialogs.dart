import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

Future<String?> showRenameTagDialog(
  BuildContext context, {
  required String initialName,
}) {
  return showDialog<String>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (_) => _RenameTagDialog(initialName: initialName),
  );
}

Future<bool> showDeleteTagDialog(
  BuildContext context, {
  required String tagName,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (_) => _DeleteTagDialog(tagName: tagName),
  );
  return result ?? false;
}

class _RenameTagDialog extends StatefulWidget {
  const _RenameTagDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameTagDialog> createState() => _RenameTagDialogState();
}

class _RenameTagDialogState extends State<_RenameTagDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  bool get _canSave => _controller.text.trim().isNotEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return _DialogShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Rename tag', style: AppText.tileTitle),
          const SizedBox(height: 6),
          Text(
            'The new name appears on the tag list and the map.',
            style: AppText.meta,
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Colors.white.withValues(alpha: 0.05),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: TextField(
              controller: _controller,
              autofocus: true,
              style: AppText.field,
              cursorColor: AppColors.accentEnd,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(),
              decoration: const InputDecoration.collapsed(
                hintText: 'Tag name',
                hintStyle: AppText.fieldHint,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _DialogButton(
                  label: 'Cancel',
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DialogButton(
                  label: 'Save',
                  primary: true,
                  onTap: _canSave ? _submit : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeleteTagDialog extends StatelessWidget {
  const _DeleteTagDialog({required this.tagName});

  final String tagName;

  @override
  Widget build(BuildContext context) {
    return _DialogShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.danger.withValues(alpha: 0.14),
            ),
            child: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.danger,
              size: 24,
            ),
          ),
          const SizedBox(height: 16),
          const Text('Delete tag?', style: AppText.tileTitle),
          const SizedBox(height: 6),
          Text(
            '$tagName will be removed from the dashboard. This cannot be undone.',
            style: AppText.meta,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _DialogButton(
                  label: 'Cancel',
                  onTap: () => Navigator.of(context).pop(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DialogButton(
                  label: 'Delete',
                  destructive: true,
                  onTap: () => Navigator.of(context).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DialogShell extends StatelessWidget {
  const _DialogShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          color: const Color(0xFF0D1828),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 44,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    this.onTap,
    this.primary = false,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool primary;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: primary
                ? const LinearGradient(
                    colors: [AppColors.accentStart, AppColors.accentEnd],
                  )
                : null,
            color: primary
                ? null
                : destructive
                ? AppColors.danger.withValues(alpha: 0.16)
                : Colors.white.withValues(alpha: 0.07),
            border: Border.all(
              color: primary
                  ? Colors.transparent
                  : destructive
                  ? AppColors.danger.withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.14),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: primary
                  ? AppColors.onAccent
                  : destructive
                  ? AppColors.danger
                  : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
