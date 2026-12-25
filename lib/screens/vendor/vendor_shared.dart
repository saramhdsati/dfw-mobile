import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';
import 'vendor_plans_screen.dart';

bool isTrialExpiredError(Object error) {
  if (error is ApiException && error.statusCode == 403) {
    final msg = error.message.toLowerCase();
    return msg.contains('trial') ||
        msg.contains('demo') ||
        msg.contains('تجريبية') ||
        msg.contains('subscribe') ||
        msg.contains('اشتراك');
  }
  return false;
}

class TrialExpiredBanner extends StatelessWidget {
  final AppState state;
  final DfwApiClient api;
  final String? message;
  final VoidCallback? onSubscribed;

  const TrialExpiredBanner({
    super.key,
    required this.state,
    required this.api,
    this.message,
    this.onSubscribed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.workspace_premium_outlined, size: 52, color: DfwColors.deepCherry),
                const SizedBox(height: 12),
                Text(
                  state.tr('انتهت الفترة التجريبية للمصنع', 'Factory Demo Trial Expired'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  message ??
                      state.tr(
                        'يرجى اختيار باقة اشتراك لاستمرار إدارة الطلبات والمنتجات والكتالوجات.',
                        'Please choose a subscription plan to continue managing orders, products & lookbooks.',
                      ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: DfwColors.muted, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.star_outline_rounded, size: 18),
                    label: Text(state.tr('عرض الباقات والاشتراك', 'Choose Subscription Plan')),
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => VendorPlansScreen(state: state, api: api)),
                      );
                      onSubscribed?.call();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
