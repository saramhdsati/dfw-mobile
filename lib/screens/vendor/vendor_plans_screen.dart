import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';

class VendorPlansScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const VendorPlansScreen({super.key, required this.state, required this.api});

  @override
  State<VendorPlansScreen> createState() => _VendorPlansScreenState();
}

class _VendorPlansScreenState extends State<VendorPlansScreen> {
  late Future<(Map<String, dynamic>, List<PlanModel>)> _future;
  bool _subscribing = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(Map<String, dynamic>, List<PlanModel>)> _load() async {
    final res = await Future.wait([
      widget.api.getVendorSubscriptions(),
      widget.api.getPlans(),
    ]);
    return (res[0] as Map<String, dynamic>, res[1] as List<PlanModel>);
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('باقات واشتراكات المصنع', 'Subscriptions & Plans'))),
      body: FutureBuilder<(Map<String, dynamic>, List<PlanModel>)>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
          final (subData, plans) = snap.data!;
          final activeSub = subData['active_subscription'] is Map ? subData['active_subscription'] as Map : null;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (activeSub != null)
                Card(
                  color: DfwColors.primarySoft,
                  child: ListTile(
                    leading: const Icon(Icons.verified_outlined, color: DfwColors.deepCherry),
                    title: Text(st.tr('الاشتراك الحالي نشط', 'Active Subscription'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('${activeSub['status']} · ${activeSub['end_date'] ?? ''}'),
                  ),
                ),
              const SizedBox(height: 14),
              Text(st.tr('الباقات المتاحة', 'Available Plans'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              ...plans.map((pl) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(pl.name(st.lang), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            if (pl.isFeatured) DfwPillBadge(label: st.tr('الأكثر طلباً', 'Featured')),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('${pl.amount.toStringAsFixed(0)} ${pl.currency} / ${pl.durationDays} ${st.tr('يوم', 'days')}', style: const TextStyle(color: DfwColors.deepCherry, fontSize: 18, fontWeight: FontWeight.w800)),
                        if (pl.description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(pl.description, style: const TextStyle(color: DfwColors.muted, fontSize: 12.5)),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _subscribing
                                ? null
                                : () async {
                                    setState(() => _subscribing = true);
                                    try {
                                      await widget.api.subscribeVendorPlan(pl.id);
                                      await widget.api.refreshUser();
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(st.tr('تم الاشتراك في الباقة بنجاح', 'Subscribed successfully!'))));
                                        _reload();
                                      }
                                    } catch (e) {
                                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                                    } finally {
                                      if (mounted) setState(() => _subscribing = false);
                                    }
                                  },
                            child: Text(st.tr('اشترك الآن', 'Subscribe Now')),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
