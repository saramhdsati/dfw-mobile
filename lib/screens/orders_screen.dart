import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';

class OrdersScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const OrdersScreen({super.key, required this.state, required this.api});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  String _status = '';
  late Future<List<OrderModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getOrders(status: _status);
  }

  void _reload() {
    setState(() {
      _future = widget.api.getOrders(status: _status);
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    final filters = [
      ('', st.tr('الكل', 'All')),
      ('pending', st.tr('قيد المراجعة', 'Pending')),
      ('processing', st.tr('قيد التصنيع', 'Processing')),
      ('shipped', st.tr('تم الشحن', 'Shipped')),
      ('delivered', st.tr('مكتمل', 'Delivered')),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(st.tr('طلبات الجملة', 'Wholesale Orders'))),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              scrollDirection: Axis.horizontal,
              children: filters.map((f) {
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(f.$2),
                    selected: _status == f.$1,
                    onSelected: (_) {
                      _status = f.$1;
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
              child: FutureBuilder<List<OrderModel>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
                  }
                  final orders = snap.data ?? [];
                  if (orders.isEmpty) {
                    return Center(child: Text(st.tr('لا توجد طلبات حالياً', 'No orders found')));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final o = orders[i];
                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => OrderDetailScreen(state: st, api: widget.api, orderId: o.id),
                              ),
                            );
                            _reload();
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('#DFW-${o.id}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                    _OrderStatusBadge(status: o.status, state: st),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${o.vendorOrdersCount} ${st.tr('مصانع', 'factories')} · ${o.paymentStatus}',
                                      style: const TextStyle(color: DfwColors.muted, fontSize: 12.5),
                                    ),
                                    Text(
                                      '${o.total.toStringAsFixed(0)} ${st.currencyLabel}',
                                      style: const TextStyle(color: DfwColors.deepCherry, fontWeight: FontWeight.w800, fontSize: 16),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OrderDetailScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final int orderId;

  const OrderDetailScreen({super.key, required this.state, required this.api, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Future<OrderModel> _future;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getOrder(widget.orderId);
  }

  void _reload() {
    setState(() {
      _future = widget.api.getOrder(widget.orderId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    return Scaffold(
      appBar: AppBar(title: Text('${st.tr('تفاصيل الطلب', 'Order Details')} #DFW-${widget.orderId}')),
      body: FutureBuilder<OrderModel>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || !snap.hasData) {
            return DfwErrorState(state: st, message: snap.error?.toString() ?? 'Error', onRetry: _reload);
          }
          final o = snap.data!;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('#DFW-${o.id}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          _OrderStatusBadge(status: o.status, state: st),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${st.tr('حالة الدفع:', 'Payment:')} ${o.paymentStatus} (${o.paymentMethod ?? '—'})',
                        style: const TextStyle(color: DfwColors.muted),
                      ),
                      if (o.address != null) ...[
                        const SizedBox(height: 6),
                        Text('${st.tr('العنوان:', 'Address:')} ${o.address!.address}'),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ...o.vendorOrders.map((vo) {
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
                            Text(
                              vo.vendor?.name(st.lang) ?? '${st.tr('مصنع', 'Factory')} #${vo.vendorId}',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            _OrderStatusBadge(status: vo.status, state: st),
                          ],
                        ),
                        const Divider(height: 18),
                        ...vo.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.product?.name(st.lang) ?? 'SKU #${item.productId}'} × ${item.quantity}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  '${item.total.toStringAsFixed(0)} ${st.currencyLabel}',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _row(st.tr('المجموع الفرعي', 'Subtotal'), '${o.subTotal.toStringAsFixed(0)} ${st.currencyLabel}'),
                      _row(st.tr('الشحن', 'Shipping'), '${o.totalShipping.toStringAsFixed(0)} ${st.currencyLabel}'),
                      const Divider(),
                      _row(st.tr('الإجمالي', 'Total'), '${o.total.toStringAsFixed(0)} ${st.currencyLabel}', bold: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (o.paymentStatus != 'paid' && o.status != 'cancelled')
                    FilledButton.icon(
                      icon: const Icon(Icons.payment, size: 18),
                      label: Text(st.tr('إتمام الدفع', 'Pay Now')),
                      onPressed: _busy
                          ? null
                          : () async {
                              setState(() => _busy = true);
                              try {
                                final res = await widget.api.payOrder(o.id, 'paymob', forceNew: true);
                                final url = res['checkout_url']?.toString();
                                if (url != null && url.isNotEmpty) {
                                  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                                }
                                _reload();
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                                }
                              } finally {
                                if (mounted) setState(() => _busy = false);
                              }
                            },
                    ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.replay, size: 18),
                    label: Text(st.tr('إعادة الطلب', 'Reorder')),
                    onPressed: _busy
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            try {
                              await widget.api.reorder(o.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(st.tr('تمت إضافة المنتجات للسلة', 'Items added to cart'))),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                              }
                            } finally {
                              if (mounted) setState(() => _busy = false);
                            }
                          },
                  ),
                  if (o.status == 'pending')
                    TextButton.icon(
                      icon: const Icon(Icons.cancel_outlined, color: DfwColors.danger, size: 18),
                      label: Text(st.tr('إلغاء الطلب', 'Cancel Order'), style: const TextStyle(color: DfwColors.danger)),
                      onPressed: _busy
                          ? null
                          : () async {
                              setState(() => _busy = true);
                              try {
                                await widget.api.cancelOrder(o.id);
                                _reload();
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                                }
                              } finally {
                                if (mounted) setState(() => _busy = false);
                              }
                            },
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _row(String k, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
          Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w700, color: bold ? DfwColors.deepCherry : null)),
        ],
      ),
    );
  }
}

class _OrderStatusBadge extends StatelessWidget {
  final String status;
  final AppState state;

  const _OrderStatusBadge({required this.status, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase();
    final isGood = s == 'delivered' || s == 'shipped' || s == 'completed';
    final isBad = s == 'cancelled' || s == 'rejected';
    return DfwPillBadge(
      label: status,
      background: isGood ? DfwColors.successSoft : (isBad ? DfwColors.dangerSoft : DfwColors.primarySoft),
      foreground: isGood ? DfwColors.onSuccessSoft : (isBad ? DfwColors.onDangerSoft : DfwColors.onPrimarySoft),
    );
  }
}
