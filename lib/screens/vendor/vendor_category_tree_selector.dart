import 'package:material_ui/material_ui.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';

class CategoryTreeSelector extends StatelessWidget {
  final AppState state;
  final List<CategoryModel> categoriesTree;
  final Set<int> selectedIds;
  final Set<int> collapsedIds;
  final bool loading;
  final VoidCallback onReload;
  final ValueChanged<int> onToggleSelect;
  final ValueChanged<int> onToggleCollapse;

  const CategoryTreeSelector({
    super.key,
    required this.state,
    required this.categoriesTree,
    required this.selectedIds,
    required this.collapsedIds,
    required this.loading,
    required this.onReload,
    required this.onToggleSelect,
    required this.onToggleCollapse,
  });

  bool _hasSelectedDescendant(CategoryModel cat) {
    for (final c in cat.children) {
      if (selectedIds.contains(c.id) || _hasSelectedDescendant(c)) return true;
    }
    return false;
  }

  List<Widget> _buildTreeNodes(BuildContext context, List<CategoryModel> nodes, {int depth = 0}) {
    final rows = <Widget>[];
    for (int i = 0; i < nodes.length; i++) {
      final cat = nodes[i];
      final hasChildren = cat.children.isNotEmpty;
      final isCollapsed = collapsedIds.contains(cat.id);
      final isSelected = selectedIds.contains(cat.id);
      final hasChildSelected = !isSelected && hasChildren && _hasSelectedDescendant(cat);
      final isLastSibling = i == nodes.length - 1;

      rows.add(
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onToggleSelect(cat.id),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: isSelected ? DfwColors.primarySoft.withValues(alpha: 0.55) : null,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                if (depth > 0) ...[
                  SizedBox(width: (depth - 1) * 18.0),
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CustomPaint(
                      painter: _TreeBranchPainter(
                        color: DfwColors.line,
                        isLast: isLastSibling,
                        isRtl: Directionality.of(context) == TextDirection.rtl,
                      ),
                    ),
                  ),
                ],
                if (hasChildren)
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onToggleCollapse(cat.id),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        isCollapsed ? Icons.chevron_right_rounded : Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: DfwColors.muted,
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 24),
                const SizedBox(width: 4),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: isSelected ? DfwColors.deepCherry : (hasChildSelected ? DfwColors.primarySoft : Colors.transparent),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: (isSelected || hasChildSelected) ? DfwColors.deepCherry : DfwColors.taupe,
                      width: 1.6,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: isSelected
                      ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                      : (hasChildSelected
                          ? Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(color: DfwColors.deepCherry, shape: BoxShape.circle),
                            )
                          : null),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    cat.name(state.lang),
                    style: TextStyle(
                      fontSize: depth == 0 ? 14.5 : 13.5,
                      fontWeight: isSelected || depth == 0 ? FontWeight.w800 : FontWeight.w500,
                      color: isSelected ? DfwColors.deepCherry : null,
                    ),
                  ),
                ),
                if (hasChildren)
                  Text('${cat.children.length}', style: const TextStyle(fontSize: 11.5, color: DfwColors.muted, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      );

      if (hasChildren && !isCollapsed) {
        rows.addAll(_buildTreeNodes(context, cat.children, depth: depth + 1));
      }
      if (depth == 0 && i < nodes.length - 1) {
        rows.add(const Divider(height: 12, thickness: 0.7));
      }
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final st = state;
    if (loading) {
      return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
    }
    if (categoriesTree.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(st.tr('لم يتم تحميل شجرة التصنيفات.', 'Categories tree not loaded.')),
              const SizedBox(height: 10),
              OutlinedButton.icon(onPressed: onReload, icon: const Icon(Icons.refresh), label: Text(st.tr('تحديث', 'Reload'))),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(st.tr('اختر التصنيفات المناسبة للموديل', 'Select Product Categories'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: selectedIds.isNotEmpty ? DfwColors.primarySoft : DfwColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${selectedIds.length} ${st.tr('مختار', 'selected')}',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: selectedIds.isNotEmpty ? DfwColors.deepCherry : DfwColors.muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._buildTreeNodes(context, categoriesTree),
          ],
        ),
      ),
    );
  }
}

class _TreeBranchPainter extends CustomPainter {
  final Color color;
  final bool isLast;
  final bool isRtl;

  const _TreeBranchPainter({required this.color, required this.isLast, required this.isRtl});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final stemX = isRtl ? size.width * 0.65 : size.width * 0.35;
    final midY = size.height * 0.5;
    final horizEnd = isRtl ? 2.0 : size.width - 2.0;

    canvas.drawLine(Offset(stemX, 0), Offset(stemX, isLast ? midY : size.height), paint);
    canvas.drawLine(Offset(stemX, midY), Offset(horizEnd, midY), paint);
  }

  @override
  bool shouldRepaint(covariant _TreeBranchPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.isLast != isLast || oldDelegate.isRtl != isRtl;
}
