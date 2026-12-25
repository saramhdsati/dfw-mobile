import 'package:material_ui/material_ui.dart';
import '../core/app_state.dart';
import '../core/theme.dart';

class DfwErrorState extends StatelessWidget {
  final AppState state;
  final String message;
  final VoidCallback onRetry;

  const DfwErrorState({
    super.key,
    required this.state,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 46, color: DfwColors.muted),
            const SizedBox(height: 12),
            Text(
              state.tr('تعذر تحميل البيانات', 'Unable to load data'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: DfwColors.muted, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(state.tr('إعادة المحاولة', 'Retry')),
            ),
          ],
        ),
      ),
    );
  }
}

class DfwKeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const DfwKeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: bold ? null : DfwColors.muted,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              fontSize: bold ? 15 : 13,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
                fontSize: bold ? 16 : 13,
                color: bold ? DfwColors.deepCherry : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
