import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';
import 'vendor_order_detail_screen.dart';
import 'vendor_shared.dart';

class VendorOrdersTab extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const VendorOrdersTab({super.key, required this.state, required this.api});

  @override
  State<VendorOrdersTab> createState() => _VendorOrdersTabState();
}

class _VendorOrdersTabState extends State<VendorOrdersTab> {
  String _status = '';
  final _searchCtrl = TextEditingController();
  late Future<List<VendorOrderModel>> _future;
  late String _lastLang;

  @override
  void initState() {
    super.initState();
    _lastLang = widget.state.lang;
    widget.state.addListener(_onStateChanged);
    _future = widget.api.getVendorOrders();
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (widget.state.lang != _lastLang && mounted) {
      _lastLang = widget.state.lang;
      _reload();
    }
  }

  void _reload() {
    setState(() {
      _future = widget.api.getVendorOrders(search: _searchCtrl.text.trim(), status: _status);
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final statuses = [
      ('', st.tr('الكل', 'All')),
      ('pending', dfwStatusVisual('pending', st).label),
      ('processing', dfwStatusVisual('processing', st).label),
      ('ready_for_pickup', dfwStatusVisual('ready_for_pickup', st).label),
      ('shipped', dfwStatusVisual('shipped', st).label),
      ('delivered', dfwStatusVisual('delivered', st).label),
      ('cancelled', dfwStatusVisual('cancelled', st).label),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            controller: _searchCtrl,
            onSubmitted: (_) => _reload(),
            decoration: InputDecoration(hintText: st.tr('بحث برقم الطلب أو اسم المشتري...', 'Search orders...'), prefixIcon: const Icon(Icons.search), isDense: true),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            children: statuses.map((s) {
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(s.$2),
                  selected: _status == s.$1,
                  onSelected: (_) {
                    _status = s.$1;
                    _reload();
                  },
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: FutureBuilder<List<VendorOrderModel>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (snap.hasError) {
                  if (isTrialExpiredError(snap.error!)) {
                    return TrialExpiredBanner(state: st, api: widget.api, message: snap.error.toString(), onSubscribed: _reload);
                  }
                  return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
                }
                final list = snap.data ?? [];
                if (list.isEmpty) return Center(child: Text(st.tr('لا توجد طلبات مطابقة', 'No orders found')));
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final o = list[i];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: dfwStatusVisual(o.status, st).bg, child: Icon(dfwStatusVisual(o.status, st).icon, size: 18, color: dfwStatusVisual(o.status, st).fg)),
                        title: Text('#${o.orderNumber ?? o.id} · ${o.customerName ?? st.tr('عميل', 'Buyer')}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text([
                          '${o.itemsCount} ${st.tr('أصناف', 'items')}',
                          if (o.paymentStatus != null && o.paymentStatus!.isNotEmpty) dfwStatusVisual(o.paymentStatus!, st).label,
                          if (o.createdAt != null && o.createdAt!.isNotEmpty) formatDfwDateTime(o.createdAt, st.lang),
                        ].join(' · ')),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${o.total.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(color: DfwColors.deepCherry, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            DfwStatusBadge(status: o.status, state: st, showIcon: false),
                          ],
                        ),
                        onTap: () async {
                          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorOrderDetailScreen(state: st, api: widget.api, vendorOrderId: o.id)));
                          _reload();
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
