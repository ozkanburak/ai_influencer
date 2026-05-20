import 'package:flutter/cupertino.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/prompts/prompt_catalog.dart';

/// Prompt Library bottom sheet — kategori sekmeli, prompt listeli.
class PromptLibrarySheet extends StatefulWidget {
  const PromptLibrarySheet({
    super.key,
    required this.templates,
    this.selectedId,
  });

  final List<PromptSceneTemplate> templates;
  final String? selectedId;

  /// Bottom sheet'i gösterip seçilen template'i döner.
  static Future<PromptSceneTemplate?> show(
    BuildContext context, {
    required List<PromptSceneTemplate> templates,
    String? selectedId,
  }) {
    return showCupertinoModalPopup<PromptSceneTemplate>(
      context: context,
      builder: (_) =>
          PromptLibrarySheet(templates: templates, selectedId: selectedId),
    );
  }

  @override
  State<PromptLibrarySheet> createState() => _PromptLibrarySheetState();
}

class _PromptLibrarySheetState extends State<PromptLibrarySheet> {
  late final Map<String, List<PromptSceneTemplate>> _grouped;
  late final List<String> _categories;
  late String _activeCategory;

  @override
  void initState() {
    super.initState();
    _grouped = _groupByCategory(widget.templates);
    _categories = _grouped.keys.toList();
    // Seçili prompt'un kategorisini aktif yap
    if (widget.selectedId != null) {
      final selectedTemplate = widget.templates
          .where((t) => t.id == widget.selectedId)
          .firstOrNull;
      _activeCategory = selectedTemplate?.category ?? _categories.first;
    } else {
      _activeCategory = _categories.first;
    }
  }

  Map<String, List<PromptSceneTemplate>> _groupByCategory(
    List<PromptSceneTemplate> templates,
  ) {
    final grouped = <String, List<PromptSceneTemplate>>{};
    for (final t in templates) {
      // Aynı başlıklı promptları tek grup olarak göster
      grouped.putIfAbsent(t.category, () => []).add(t);
    }
    return grouped;
  }

  /// Aynı title'a sahip promptları grupla, her title için tek kart göster
  /// ama tıklayınca rastgele bir varyasyonu seç.
  List<_PromptGroup> _groupedTemplates(List<PromptSceneTemplate> templates) {
    final map = <String, List<PromptSceneTemplate>>{};
    for (final t in templates) {
      map.putIfAbsent(t.title, () => []).add(t);
    }
    return map.entries
        .map((e) => _PromptGroup(title: e.key, variants: e.value))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final activeTemplates = _grouped[_activeCategory] ?? [];
    final groups = _groupedTemplates(activeTemplates);

    return Container(
      height: MediaQuery.of(context).size.height * 0.65,
      decoration: BoxDecoration(
        color: AppConstants.surface(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drag handle
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 6),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppConstants.border(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('prompt_library'),
                    style: TextStyle(
                      color: AppConstants.textPrimary(context),
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minSize: 30,
                  onPressed: () => Navigator.of(context).pop(),
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    color: AppConstants.textSecondary(context),
                    size: 26,
                  ),
                ),
              ],
            ),
          ),
          // Category tabs
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final isActive = cat == _activeCategory;
                final count = _grouped[cat]?.length ?? 0;
                return GestureDetector(
                  onTap: () => setState(() => _activeCategory = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppConstants.primaryColor.withValues(alpha: 0.18)
                          : AppConstants.elevatedSurface(context),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isActive
                            ? AppConstants.primaryColor
                            : AppConstants.border(context),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cat,
                          style: TextStyle(
                            color: isActive
                                ? AppConstants.primaryColor
                                : AppConstants.textSecondary(context),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$count',
                          style: TextStyle(
                            color: isActive
                                ? AppConstants.primaryColor.withValues(
                                    alpha: 0.7,
                                  )
                                : AppConstants.textTertiary(context),
                            fontWeight: FontWeight.w500,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          // Prompt list
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: groups.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final group = groups[index];
                final displayTemplate = group.variants.first;
                final isSelected = group.variants.any(
                  (t) => t.id == widget.selectedId,
                );
                final hasVariants = group.variants.length > 1;
                return _buildPromptCard(
                  context,
                  template: displayTemplate,
                  isSelected: isSelected,
                  variantCount: group.variants.length,
                  onTap: () {
                    // Birden fazla varyasyon varsa rastgele seç
                    final selected = hasVariants
                        ? (group.variants.toList()..shuffle()).first
                        : displayTemplate;
                    Navigator.of(context).pop(selected);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromptCard(
    BuildContext context, {
    required PromptSceneTemplate template,
    required bool isSelected,
    required int variantCount,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppConstants.primaryColor.withValues(alpha: 0.10)
              : AppConstants.elevatedSurface(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppConstants.primaryColor
                : AppConstants.border(context),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    template.title,
                    style: TextStyle(
                      color: AppConstants.textPrimary(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(
                    CupertinoIcons.checkmark_circle_fill,
                    color: AppConstants.primaryColor,
                    size: 20,
                  ),
                if (variantCount > 1 && !isSelected)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppConstants.primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$variantCount',
                      style: TextStyle(
                        color: AppConstants.primaryColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              template.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppConstants.textSecondary(context),
                fontSize: 13,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              template.subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppConstants.textTertiary(context),
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromptGroup {
  const _PromptGroup({required this.title, required this.variants});
  final String title;
  final List<PromptSceneTemplate> variants;
}
