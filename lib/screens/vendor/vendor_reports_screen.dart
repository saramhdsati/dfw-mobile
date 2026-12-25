import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';

class VendorReportsScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const VendorReportsScreen({super.key, required this.state, required this.api});

  @override
  State<VendorReportsScreen> createState() => _VendorReportsScreenState();
}

class _VendorReportsScreenState extends State<VendorReportsScreen> {
  String _preset = '30d';
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getVendorReportSummary(preset: _preset);
  }

  void _reload() {
    setState(() {
      _future = widget.api.getVendorReportSummary(preset: _preset);
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('التقارير المالية والأداء', 'Reports & Earnings'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(value: '7d', label: Text(st.tr('7 أيام', '7D'))),
                ButtonSegment(value: '30d', label: Text(st.tr('30 يوم', '30D'))),
                ButtonSegment(value: '90d', label: Text(st.tr('90 يوم', '90D'))),
              ],
              selected: {_preset},
              onSelectionChanged: (s) {
                _preset = s.first;
                _reload();
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<Map<String, dynamic>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (snap.hasError) return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
                final data = snap.data ?? {};
                final earnings = data['earnings'] is Map ? data['earnings'] as Map : const {};
                final topProducts = data['top_products'] is List ? data['top_products'] as List : const [];

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(st.tr('ملخص الأرباح', 'Earnings Breakdown'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            const Divider(height: 18),
                            ...earnings.entries.map(
                              (e) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(e.key, style: const TextStyle(color: DfwColors.muted)),
                                    Text(e.value.toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(st.tr('أعلى المنتجات مبيعاً', 'Top Performing Products'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    if (topProducts.isEmpty)
                      Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(st.tr('لا توجد بيانات كافية', 'No product data in this range'))))
                    else
                      ...topProducts.whereType<Map>().map(
                            (p) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                title: Text(pickLocaleText(p['name'] ?? p['product_name'], st.lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                                trailing: Text('${p['total_revenue'] ?? p['revenue'] ?? p['qty'] ?? ''}'),
                              ),
                            ),
                          ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
