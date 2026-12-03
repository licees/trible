import 'package:flutter/material.dart';

import '../models/tag.dart';
import '../state/tag_store.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/dialogs.dart';
import '../widgets/filter_chips.dart';
import '../widgets/glass_circle_button.dart';
import '../widgets/search_field.dart';
import '../widgets/tag_tile.dart';
import '../widgets/zone_filter_sheet.dart';
import 'add_tag_page.dart';
import 'tag_detail_page.dart';

class TagsPage extends StatefulWidget {
  const TagsPage({super.key, required this.store});

  final TagStore store;

  @override
  State<TagsPage> createState() => _TagsPageState();
}

class _TagsPageState extends State<TagsPage> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openAdd() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddTagPage(store: widget.store),
      ),
    );
  }

  void _openTag(Tag tag) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            TagDetailPage(store: widget.store, tagId: tag.id),
      ),
    );
  }

  Future<void> _rename(Tag tag) async {
    final name = await showRenameTagDialog(
      context,
      initialName: tag.name,
    );
    if (name == null || !mounted) return;
    await widget.store.renameTag(tag.id, name);
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => ZoneFilterSheet(store: widget.store),
    );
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
              final tags = widget.store.visibleTags;
              return Stack(
                children: [
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 14, 18, 0),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text('Tags', style: AppText.display),
                            ),
                            GlassCircleButton(
                              icon: Icons.tune_rounded,
                              onTap: _openFilterSheet,
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        child: SearchField(
                          controller: _search,
                          onChanged: widget.store.setQuery,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: FilterChipsRow(
                          selected: widget.store.filter,
                          onSelected: widget.store.setFilter,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(child: _buildList(tags)),
                    ],
                  ),
                  Positioned(
                    right: 20,
                    bottom: 26,
                    child: _AddButton(onTap: _openAdd),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildList(List<Tag> tags) {
    if (widget.store.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          valueColor: AlwaysStoppedAnimation(AppColors.accentEnd),
        ),
      );
    }

    if (tags.isEmpty) {
      return _EmptyState(
        hasFilters: widget.store.hasActiveFilters,
        onReset: () {
          _search.clear();
          widget.store.clearFilters();
        },
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 132),
      physics: const BouncingScrollPhysics(),
      itemCount: tags.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final tag = tags[index];
        return TagTile(
          tag: tag,
          onTap: () => _openTag(tag),
          onLongPress: () => _rename(tag),
        );
      },
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.accentStart, AppColors.accentEnd],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.accentEnd.withValues(alpha: 0.4),
              blurRadius: 28,
              spreadRadius: 2,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: const Icon(
          Icons.add_rounded,
          size: 34,
          color: AppColors.onAccent,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasFilters, required this.onReset});

  final bool hasFilters;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 90),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 32,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              hasFilters ? 'No tags match' : 'No tags yet',
              style: AppText.tileTitle.copyWith(fontSize: 19),
            ),
            const SizedBox(height: 6),
            Text(
              hasFilters
                  ? 'Try a different name, zone or status filter.'
                  : 'Tap the + button to add your first bluetooth tag.',
              textAlign: TextAlign.center,
              style: AppText.body,
            ),
            if (hasFilters) ...[
              const SizedBox(height: 18),
              GestureDetector(
                onTap: onReset,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.white.withValues(alpha: 0.07),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: const Text(
                    'Reset filters',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
