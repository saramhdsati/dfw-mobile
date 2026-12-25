import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';

class VendorOrderDetailScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final int vendorOrderId;

  const VendorOrderDetailScreen({
    super.key,
    required this.state,
    required this.api,
    required this.vendorOrderId,
  });

  @override
  State<VendorOrderDetailScreen> createState() => _VendorOrderDetailScreenState();
}

class _VendorOrderDetailScreenState extends State<VendorOrderDetailScreen> {
  late Future<VendorOrderModel> _future;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getVendorOrder(widget.vendorOrderId);
  }

  void _reload() {
    setState(() {
      _future = widget.api.getVendorOrder(widget.vendorOrderId);
    });
  }

  List<String> _allowedNextStatuses(String current) {
    switch (current) {
      case 'pending':
        return ['processing', 'cancelled'];
      case 'processing':
        return ['ready_for_pickup', 'shipped', 'cancelled'];
      case 'ready_for_pickup':
        return ['shipped', 'delivered', 'cancelled'];
      case 'shipped':
        return ['delivered', 'cancelled'];
      default:
        return [];
    }
  }

  Future<void> _updateStatus(String nextStatus) async {
    setState(() => _updating = true);
    try {
      await widget.api.updateVendorOrderStatus(widget.vendorOrderId, nextStatus);
      _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.state.tr('تم تحديث حالة الطلب', 'Order status updated'))),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(
        title: Text('${st.tr('تفاصيل طلب المصنع', 'Vendor Order')} #${widget.vendorOrderId}'),
        actions: [
          IconButton(
            tooltip: st.tr('تحديث', 'Reload'),
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<VendorOrderModel>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError || !snap.hasData) {
            return DfwErrorState(state: st, message: snap.error?.toString() ?? 'Error', onRetry: _reload);
          }
          final o = snap.data!;
          final nextStatuses = _allowedNextStatuses(o.status);

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DfwOrderProgressTracker(status: o.status, state: st, createdAt: o.createdAt),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('#${o.orderNumber ?? o.id}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                                  Text('Order ID: ${o.orderId} · VendorOrder: ${o.id}', style: const TextStyle(color: DfwColors.muted, fontSize: 11.5)),
                                ],
                              ),
                            ),
                            if (o.paymentStatus != null) DfwStatusBadge(status: o.paymentStatus!, state: st),
                          ],
                        ),
                        const Divider(height: 18),
                        DfwKeyValueRow(label: st.tr('طريقة الدفع', 'Payment Method'), value: o.paymentMethod ?? '—'),
                        DfwKeyValueRow(label: st.tr('عدد الأصناف', 'Items Count'), value: '${o.itemsCount}'),
                        if (o.branch != null) DfwKeyValueRow(label: st.tr('الفرع المنفذ', 'Fulfillment Branch'), value: o.branch!.name(st.lang)),
                        if (o.createdAt != null && o.createdAt!.isNotEmpty)
                          DfwKeyValueRow(label: st.tr('تاريخ الطلب', 'Created At'), value: formatDfwDateTime(o.createdAt, st.lang)),
                        if (o.notes != null && o.notes!.isNotEmpty)
                          DfwKeyValueRow(label: st.tr('ملاحظات الطلب', 'Order Notes'), value: o.notes!),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (o.customerName != null || o.customerPhone != null || o.customerEmail != null || o.address != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.local_shipping_outlined, size: 18, color: DfwColors.deepCherry),
                              const SizedBox(width: 8),
                              Text(st.tr('بيانات المشتري والتوصيل', 'Buyer & Shipping Details'), style: const TextStyle(fontWeight: FontWeight.w800)),
                            ],
                          ),
                          const Divider(height: 18),
                          if (o.customerName != null) DfwKeyValueRow(label: st.tr('المشتري', 'Buyer'), value: o.customerName!),
                          if (o.customerPhone != null) DfwKeyValueRow(label: st.tr('الجوال', 'Phone'), value: o.customerPhone!),
                          if (o.customerEmail != null) DfwKeyValueRow(label: st.tr('البريد', 'Email'), value: o.customerEmail!),
                          if (o.address != null) ...[
                            DfwKeyValueRow(label: st.tr('المستلم', 'Recipient'), value: o.address!.name),
                            DfwKeyValueRow(
                              label: st.tr('العنوان', 'Address'),
                              value: [o.address!.address, o.address!.city, o.address!.state].where((e) => e != null && e.isNotEmpty).join(' · '),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${st.tr('الأصناف المطلوبة', 'Order Items')} (${o.items.length})', style: const TextStyle(fontWeight: FontWeight.w800)),
                        const Divider(height: 18),
                        ...o.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: DfwNetworkImage(url: item.product?.bestImage, width: 54, height: 54, fit: BoxFit.contain),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(item.product?.name(st.lang) ?? 'Product #${item.productId}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                      if (item.product?.sku != null && item.product!.sku!.isNotEmpty)
                                        Text('SKU: ${item.product!.sku}', style: const TextStyle(fontSize: 11, color: DfwColors.muted)),
                                      Text('${item.quantity} ${st.tr('قطعة', 'pcs')} × ${item.price.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(fontSize: 12, color: DfwColors.muted)),
                                      if (item.notes != null && item.notes!.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 3),
                                          child: Text('${st.tr('ملاحظة:', 'Note:')} ${item.notes}', style: const TextStyle(fontSize: 11.5, color: DfwColors.deepCherry)),
                                        ),
                                    ],
                                  ),
                                ),
                                Text('${item.total.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(fontWeight: FontWeight.w800)),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 18),
                        DfwKeyValueRow(label: st.tr('المجموع الفرعي', 'Subtotal'), value: '${o.subtotal.toStringAsFixed(0)} ${st.currencyLabel}'),
                        if (o.discount > 0) DfwKeyValueRow(label: st.tr('الخصم', 'Discount'), value: '-${o.discount.toStringAsFixed(0)} ${st.currencyLabel}'),
                        DfwKeyValueRow(label: st.tr('تكلفة الشحن', 'Shipping'), value: '${o.shippingCost.toStringAsFixed(0)} ${st.currencyLabel}'),
                        if (o.commission > 0) DfwKeyValueRow(label: st.tr('عمولة المنصة', 'Platform Commission'), value: '-${o.commission.toStringAsFixed(0)} ${st.currencyLabel}'),
                        const Divider(height: 14),
                        DfwKeyValueRow(label: st.tr('صافي / إجمالي الطلب', 'Order Total'), value: '${o.total.toStringAsFixed(0)} ${st.currencyLabel}', bold: true),
                      ],
                    ),
                  ),
                ),
                if (nextStatuses.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(st.tr('تحديث حالة الطلب', 'Update Order Status'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: nextStatuses.map((s) {
                      final vis = dfwStatusVisual(s, st);
                      final isCancel = s == 'cancelled';
                      return isCancel
                          ? OutlinedButton.icon(
                              icon: Icon(vis.icon, size: 16),
                              style: OutlinedButton.styleFrom(foregroundColor: vis.fg, side: BorderSide(color: vis.fg)),
                              onPressed: _updating ? null : () => _updateStatus(s),
                              label: Text(vis.label),
                            )
                          : FilledButton.icon(
                              icon: Icon(vis.icon, size: 16),
                              style: FilledButton.styleFrom(backgroundColor: vis.fg, foregroundColor: Colors.white),
                              onPressed: _updating ? null : () => _updateStatus(s),
                              label: Text(vis.label),
                            );
                    }).toList(),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
