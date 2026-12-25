import 'package:material_ui/material_ui.dart';
import '../../core/theme.dart';

class AuthRoleSelector extends StatelessWidget {
  final String leftLabel;
  final String rightLabel;
  final bool rightSelected;
  final VoidCallback onSelectLeft;
  final VoidCallback onSelectRight;

  const AuthRoleSelector({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    required this.rightSelected,
    required this.onSelectLeft,
    required this.onSelectRight,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Expanded(
            child: _RolePill(label: leftLabel, selected: !rightSelected, onTap: onSelectLeft),
          ),
          Expanded(
            child: _RolePill(label: rightLabel, selected: rightSelected, onTap: onSelectRight),
          ),
        ],
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RolePill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? DfwColors.deepCherry : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : DfwColors.muted,
          ),
        ),
      ),
    );
  }
}
