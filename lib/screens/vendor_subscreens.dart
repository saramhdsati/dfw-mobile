import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';

bool isTrialExpiredError(Object error) {
  if (error is ApiException && error.statusCode == 403) {
    final msg = error.message.toLowerCase();
    return msg.contains('trial') || msg.contains('demo') || msg.contains('تجريبية') || msg.contains('subscribe') || msg.contains('اشتراك');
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
                DfwOrderProgressTracker(
                  status: o.status,
                  state: st,
                  createdAt: o.createdAt,
                ),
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
                                  Text(
                                    '#${o.orderNumber ?? o.id}',
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    'Order ID: ${o.orderId} · VendorOrder: ${o.id}',
                                    style: const TextStyle(color: DfwColors.muted, fontSize: 11.5),
                                  ),
                                ],
                              ),
                            ),
                            if (o.paymentStatus != null)
                              DfwStatusBadge(status: o.paymentStatus!, state: st),
                          ],
                        ),
                        const Divider(height: 18),
                        _detailRow(st.tr('طريقة الدفع', 'Payment Method'), o.paymentMethod ?? '—'),
                        _detailRow(st.tr('عدد الأصناف', 'Items Count'), '${o.itemsCount}'),
                        if (o.branch != null)
                          _detailRow(st.tr('الفرع المنفذ', 'Fulfillment Branch'), o.branch!.name(st.lang)),
                        if (o.createdAt != null && o.createdAt!.isNotEmpty)
                          _detailRow(st.tr('تاريخ الطلب', 'Created At'), formatDfwDateTime(o.createdAt, st.lang)),
                        if (o.notes != null && o.notes!.isNotEmpty)
                          _detailRow(st.tr('ملاحظات الطلب', 'Order Notes'), o.notes!),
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
                          if (o.customerName != null) _detailRow(st.tr('المشتري', 'Buyer'), o.customerName!),
                          if (o.customerPhone != null) _detailRow(st.tr('الجوال', 'Phone'), o.customerPhone!),
                          if (o.customerEmail != null) _detailRow(st.tr('البريد', 'Email'), o.customerEmail!),
                          if (o.address != null) ...[
                            _detailRow(st.tr('المستلم', 'Recipient'), o.address!.name),
                            _detailRow(
                              st.tr('العنوان', 'Address'),
                              [o.address!.address, o.address!.city, o.address!.state]
                                  .where((e) => e != null && e.isNotEmpty)
                                  .join(' · '),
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
                                      Text(
                                        '${item.quantity} ${st.tr('قطعة', 'pcs')} × ${item.price.toStringAsFixed(0)} ${st.currencyLabel}',
                                        style: const TextStyle(fontSize: 12, color: DfwColors.muted),
                                      ),
                                      if (item.notes != null && item.notes!.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 3),
                                          child: Text(
                                            '${st.tr('ملاحظة:', 'Note:')} ${item.notes}',
                                            style: const TextStyle(fontSize: 11.5, color: DfwColors.deepCherry),
                                          ),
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
                        _detailRow(st.tr('المجموع الفرعي', 'Subtotal'), '${o.subtotal.toStringAsFixed(0)} ${st.currencyLabel}'),
                        if (o.discount > 0)
                          _detailRow(st.tr('الخصم', 'Discount'), '-${o.discount.toStringAsFixed(0)} ${st.currencyLabel}'),
                        _detailRow(st.tr('تكلفة الشحن', 'Shipping'), '${o.shippingCost.toStringAsFixed(0)} ${st.currencyLabel}'),
                        if (o.commission > 0)
                          _detailRow(st.tr('عمولة المنصة', 'Platform Commission'), '-${o.commission.toStringAsFixed(0)} ${st.currencyLabel}'),
                        const Divider(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(st.tr('صافي / إجمالي الطلب', 'Order Total'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                            Text('${o.total.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 19, color: DfwColors.deepCherry)),
                          ],
                        ),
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

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: DfwColors.muted, fontSize: 13)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class VendorProductDetailScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final ProductModel product;

  const VendorProductDetailScreen({
    super.key,
    required this.state,
    required this.api,
    required this.product,
  });

  @override
  State<VendorProductDetailScreen> createState() => _VendorProductDetailScreenState();
}

class _VendorProductDetailScreenState extends State<VendorProductDetailScreen> {
  late ProductModel _product;
  Map<String, dynamic> _sourceImages = {};
  List<Map<String, dynamic>> _branchStocks = [];
  bool _loading = true;
  bool _busy = false;
  int _imgIndex = 0;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    try {
      final raw = await widget.api.getVendorProductDetail(_product.id);
      if (!mounted) return;
      final prodMap = raw['product'] is Map
          ? Map<String, dynamic>.from(raw['product'] as Map)
          : raw;
      final srcs = raw['source_images'] is Map
          ? Map<String, dynamic>.from(raw['source_images'] as Map)
          : <String, dynamic>{};
      final stocks = raw['branch_stocks'] is List
          ? (raw['branch_stocks'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : <Map<String, dynamic>>[];

      setState(() {
        if (prodMap.containsKey('id')) {
          _product = ProductModel.fromJson(prodMap);
        }
        _sourceImages = srcs;
        _branchStocks = stocks;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleActive() async {
    setState(() => _busy = true);
    try {
      final updated = await widget.api.toggleVendorProductActive(_product.id);
      if (mounted) {
        setState(() => _product = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.state.tr('تم تحديث حالة التفعيل', 'Product active state updated'))),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showUpdateStockDialog(int branchId, String branchName, int currentQty) async {
    final st = widget.state;
    final ctrl = TextEditingController(text: '$currentQty');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${st.tr('تحديث مخزون:', 'Update Stock:')} $branchName', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: st.tr('الكمية المتوفرة', 'Available Quantity')),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                final qty = int.tryParse(ctrl.text.trim()) ?? 0;
                try {
                  await widget.api.updateVendorBranchStock(productId: _product.id, branchId: branchId, quantity: qty);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _reload();
                } catch (e) {
                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: Text(st.tr('حفظ المخزون', 'Save Stock')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final p = _product;
    final title = p.name(st.lang);
    final descEn = pickLocaleText(p.rawDesc, 'en');
    final descAr = pickLocaleText(p.rawDesc, 'ar');

    final gallery = <String>[...p.galleryImages];
    for (final k in ['front', 'back', 'side']) {
      final v = _sourceImages[k]?.toString() ?? '';
      if (v.isNotEmpty && !gallery.contains(v)) gallery.add(v);
    }
    if (_sourceImages['extras'] is List) {
      for (final x in (_sourceImages['extras'] as List)) {
        final v = x?.toString() ?? '';
        if (v.isNotEmpty && !gallery.contains(v)) gallery.add(v);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title.isNotEmpty ? title : (p.sku ?? 'Product')),
        actions: [
          IconButton(
            tooltip: st.tr('تحديث', 'Reload'),
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: st.tr('تعديل الموديل', 'Edit Product'),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final saved = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => VendorProductFormScreen(state: st, api: widget.api, existing: _product)),
              );
              if (saved == true) _reload();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          children: [
            if (_loading) const LinearProgressIndicator(minHeight: 2),
            AspectRatio(
              aspectRatio: 0.94,
              child: Container(
                color: Colors.white,
                child: gallery.isEmpty
                    ? DfwNetworkImage(url: p.bestImage, fit: BoxFit.contain)
                    : Stack(
                        children: [
                          PageView.builder(
                            itemCount: gallery.length,
                            onPageChanged: (i) => setState(() => _imgIndex = i),
                            itemBuilder: (_, i) => Padding(
                              padding: const EdgeInsets.all(16),
                              child: DfwNetworkImage(url: gallery[i], fit: BoxFit.contain),
                            ),
                          ),
                          if (gallery.length > 1)
                            Positioned(
                              bottom: 12,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  gallery.length,
                                  (i) => Container(
                                    width: i == _imgIndex ? 20 : 7,
                                    height: 7,
                                    margin: const EdgeInsets.symmetric(horizontal: 3),
                                    decoration: BoxDecoration(
                                      color: i == _imgIndex ? DfwColors.deepCherry : DfwColors.line,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (p.sku != null && p.sku!.isNotEmpty)
                        DfwPillBadge(label: 'SKU: ${p.sku}', background: DfwColors.surfaceSoft, foreground: DfwColors.ink),
                      DfwPillBadge(
                        label: 'MOQ ${p.moq} ${st.tr('قطعة', 'pcs')}',
                        background: DfwColors.primarySoft,
                        foreground: DfwColors.deepCherry,
                      ),
                      DfwStatusBadge(status: p.isActive ? 'approved' : 'closed', state: st),
                      if (p.lifecycleStatus != null && p.lifecycleStatus!.isNotEmpty)
                        DfwStatusBadge(status: p.lifecycleStatus!, state: st),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${p.price?.toStringAsFixed(0) ?? '—'} ${st.currencyLabel}',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: DfwColors.deepCherry),
                      ),
                      const SizedBox(width: 6),
                      Text(st.tr('/ سعر الجملة الأساسي', '/ base wholesale'), style: const TextStyle(color: DfwColors.muted, fontSize: 13)),
                    ],
                  ),
                  if (p.wholesaleTiers.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(st.tr('شرائح أسعار الجملة', 'Wholesale Pricing Tiers'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 8),
                    Row(
                      children: p.wholesaleTiers.take(3).map((tier) {
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                            decoration: BoxDecoration(
                              color: DfwColors.primarySoft.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: DfwColors.line),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  tier.maxQty != null ? '${tier.minQty} - ${tier.maxQty}' : '${tier.minQty}+',
                                  style: const TextStyle(fontSize: 11.5, color: DfwColors.muted, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${tier.price.toStringAsFixed(0)} ${st.currencyLabel}',
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: DfwColors.deepCherry),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  if (p.sizes.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(st.tr('المقاسات المتوفرة', 'Sizes'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: p.sizes.map((s) => DfwPillBadge(label: s, background: DfwColors.surfaceSoft, foreground: DfwColors.ink)).toList(),
                    ),
                  ],
                  if (p.categories.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(st.tr('التصنيفات', 'Categories'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: p.categories.map((c) => DfwPillBadge(label: c.name(st.lang))).toList(),
                    ),
                  ],
                  if (descEn.isNotEmpty || descAr.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(st.tr('المواصفات والتفاصيل', 'Specifications & Description'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (descAr.isNotEmpty) Text(descAr, style: const TextStyle(height: 1.5)),
                            if (descEn.isNotEmpty && descEn != descAr) ...[
                              if (descAr.isNotEmpty) const Divider(height: 16),
                              Text(descEn, style: const TextStyle(height: 1.5, color: DfwColors.muted)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (_branchStocks.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(st.tr('مخزون الفروع', 'Branch Stock Levels'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 8),
                    ..._branchStocks.map((bs) {
                      final branchId = toIntValue(bs['branch_id'] ?? bs['id']);
                      final bName = pickLocaleText(bs['branch_name'] ?? bs['name'] ?? '#$branchId', st.lang);
                      final qty = toIntValue(bs['stock'] ?? bs['quantity']);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.storefront_outlined, color: DfwColors.deepCherry),
                          title: Text(bName, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${st.tr('المتوفر:', 'Stock:')} $qty'),
                          trailing: OutlinedButton(
                            onPressed: () => _showUpdateStockDialog(branchId, bName, qty),
                            child: Text(st.tr('تحديث', 'Update')),
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: Icon(_product.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline),
                  label: Text(_product.isActive ? st.tr('إيقاف مؤقت', 'Deactivate') : st.tr('تفعيل', 'Activate')),
                  onPressed: _busy ? null : _toggleActive,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  icon: const Icon(Icons.edit_note_rounded),
                  label: Text(st.tr('تعديل بيانات الموديل', 'Edit Product Wizard')),
                  onPressed: () async {
                    final saved = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => VendorProductFormScreen(state: st, api: widget.api, existing: _product)),
                    );
                    if (saved == true) _reload();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WizardTierRow {
  final TextEditingController minCtrl;
  final TextEditingController maxCtrl;
  final TextEditingController priceCtrl;
  final TextEditingController labelCtrl;

  _WizardTierRow({int? minQty, int? maxQty, double? price, String? label})
      : minCtrl = TextEditingController(text: minQty != null ? '$minQty' : ''),
        maxCtrl = TextEditingController(text: maxQty != null ? '$maxQty' : ''),
        priceCtrl = TextEditingController(text: price != null ? price.toStringAsFixed(0) : ''),
        labelCtrl = TextEditingController(text: label ?? '');

  void dispose() {
    minCtrl.dispose();
    maxCtrl.dispose();
    priceCtrl.dispose();
    labelCtrl.dispose();
  }
}

class VendorProductFormScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final ProductModel? existing;

  const VendorProductFormScreen({
    super.key,
    required this.state,
    required this.api,
    this.existing,
  });

  @override
  State<VendorProductFormScreen> createState() => _VendorProductFormScreenState();
}

class _VendorProductFormScreenState extends State<VendorProductFormScreen> {
  int _step = 0; // 0..4 (5 steps matching Dashboard Wizard)
  final _picker = ImagePicker();

  // Step 1: Basic info
  String _type = 'simple';
  late final TextEditingController _nameEnCtrl;
  late final TextEditingController _nameArCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _slugCtrl;
  late final TextEditingController _descEnCtrl;
  late final TextEditingController _descArCtrl;

  // Step 2: Pricing, wholesale tiers, stock & toggles
  late final TextEditingController _priceCtrl;
  late final TextEditingController _discountCtrl;
  String _discountType = 'fixed';
  late final TextEditingController _moqCtrl;
  late List<String> _sizes;
  final _customSizeCtrl = TextEditingController();
  final List<_WizardTierRow> _tierRows = [];
  List<BranchModel> _branches = [];
  final Map<int, TextEditingController> _branchStockCtrls = {};
  bool _isActive = true;
  bool _isFeatured = false;
  bool _isNew = true;
  bool _isBookable = false;

  // Step 3: Categories
  List<CategoryModel> _categoriesTree = [];
  final Set<int> _selectedCategories = {};
  final Set<int> _collapsedCategoryIds = {};
  bool _loadingMeta = true;

  // Step 4: Images & Original Source Photos
  String? _thumbnailPath;
  final List<String> _imagePaths = [];
  String? _sourceFrontPath;
  String? _sourceBackPath;
  String? _sourceSidePath;
  final List<String> _sourceExtraPaths = [];

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _type = p?.type ?? 'simple';
    _nameEnCtrl = TextEditingController(text: p != null ? pickLocaleText(p.rawName, 'en') : '');
    _nameArCtrl = TextEditingController(text: p != null ? pickLocaleText(p.rawName, 'ar') : '');
    _skuCtrl = TextEditingController(text: p?.sku ?? '');
    _slugCtrl = TextEditingController(text: p?.slug ?? '');
    _descEnCtrl = TextEditingController(text: p != null ? pickLocaleText(p.rawDesc, 'en') : '');
    _descArCtrl = TextEditingController(text: p != null ? pickLocaleText(p.rawDesc, 'ar') : '');
    _priceCtrl = TextEditingController(text: p?.price?.toStringAsFixed(0) ?? '');
    _discountCtrl = TextEditingController(text: p?.discount?.toStringAsFixed(0) ?? '');
    _discountType = (p?.discountType?.isNotEmpty == true) ? p!.discountType! : 'fixed';
    _moqCtrl = TextEditingController(text: (p?.moq ?? 10).toString());
    _sizes = List<String>.from(p?.sizes ?? const ['M', 'L', 'XL']);
    _isActive = p?.isActive ?? true;
    _isFeatured = p?.isFeatured ?? false;
    _isNew = p?.isNew ?? true;
    _isBookable = p?.isBookable ?? false;

    if (p != null) {
      for (final c in p.categories) {
        _selectedCategories.add(c.id);
      }
      for (final t in p.wholesaleTiers) {
        _tierRows.add(_WizardTierRow(minQty: t.minQty, maxQty: t.maxQty, price: t.price, label: t.label));
      }
    }
    _loadMetadata();
  }

  Future<void> _loadMetadata() async {
    setState(() => _loadingMeta = true);
    try {
      final results = await Future.wait([
        widget.api.getCategoriesTree().catchError((_) => <CategoryModel>[]),
        widget.api.getVendorBranches().catchError((_) => <BranchModel>[]),
      ]);
      if (!mounted) return;
      final cats = results[0] as List<CategoryModel>;
      final branches = results[1] as List<BranchModel>;
      setState(() {
        _categoriesTree = cats;
        _branches = branches;
        for (final b in branches) {
          _branchStockCtrls.putIfAbsent(b.id, () => TextEditingController(text: '20'));
        }
        _loadingMeta = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMeta = false);
    }
  }

  @override
  void dispose() {
    _nameEnCtrl.dispose();
    _nameArCtrl.dispose();
    _skuCtrl.dispose();
    _slugCtrl.dispose();
    _descEnCtrl.dispose();
    _descArCtrl.dispose();
    _priceCtrl.dispose();
    _discountCtrl.dispose();
    _moqCtrl.dispose();
    _customSizeCtrl.dispose();
    for (final r in _tierRows) {
      r.dispose();
    }
    for (final c in _branchStockCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validateStep(int stepIdx) {
    final st = widget.state;
    if (stepIdx == 0) {
      if (_nameEnCtrl.text.trim().isEmpty) {
        setState(() => _error = st.tr('يرجى إدخال اسم الموديل بالإنجليزية (Name EN).', 'Please enter English product name.'));
        return false;
      }
    } else if (stepIdx == 1) {
      final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
      if (price <= 0) {
        setState(() => _error = st.tr('يرجى إدخال سعر جملة أكبر من صفر.', 'Please enter a wholesale price greater than 0.'));
        return false;
      }
    }
    setState(() => _error = null);
    return true;
  }

  void _nextStep() {
    if (!_validateStep(_step)) return;
    if (_step < 4) {
      setState(() => _step++);
    }
  }

  void _prevStep() {
    setState(() => _error = null);
    if (_step > 0) {
      setState(() => _step--);
    }
  }

  Future<void> _pickSingleImage(ValueChanged<String> onPicked) async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (file != null && mounted) {
        setState(() => onPicked(file.path));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _pickMultiImages(List<String> target, {int limit = 10}) async {
    try {
      final files = await _picker.pickMultiImage(imageQuality: 85);
      if (files.isNotEmpty && mounted) {
        setState(() {
          for (final f in files) {
            if (target.length < limit && !target.contains(f.path)) {
              target.add(f.path);
            }
          }
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _save() async {
    if (!_validateStep(0) || !_validateStep(1)) return;
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    final discount = double.tryParse(_discountCtrl.text.trim());
    final moq = int.tryParse(_moqCtrl.text.trim()) ?? 1;

    final tiers = <Map<String, dynamic>>[];
    for (final row in _tierRows) {
      final minQty = int.tryParse(row.minCtrl.text.trim());
      final tierPrice = double.tryParse(row.priceCtrl.text.trim());
      if (minQty != null && minQty > 0 && tierPrice != null && tierPrice > 0) {
        final maxQty = int.tryParse(row.maxCtrl.text.trim());
        tiers.add({
          'min_qty': minQty,
          'max_qty': ?maxQty,
          'price': tierPrice,
          if (row.labelCtrl.text.trim().isNotEmpty) 'label': row.labelCtrl.text.trim(),
        });
      }
    }

    final stocks = <int, int>{};
    _branchStockCtrls.forEach((branchId, ctrl) {
      final q = int.tryParse(ctrl.text.trim());
      if (q != null && q >= 0) stocks[branchId] = q;
    });

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.existing == null) {
        await widget.api.createVendorProduct(
          type: _type,
          nameEn: _nameEnCtrl.text.trim(),
          nameAr: _nameArCtrl.text.trim(),
          descriptionEn: _descEnCtrl.text.trim(),
          descriptionAr: _descArCtrl.text.trim(),
          sku: _skuCtrl.text.trim(),
          slug: _slugCtrl.text.trim(),
          price: price,
          discount: discount,
          discountType: _discountType,
          moq: moq,
          categories: _selectedCategories.toList(),
          sizes: _sizes,
          wholesaleTiers: tiers,
          branchStocks: stocks,
          isActive: _isActive,
          isFeatured: _isFeatured,
          isNew: _isNew,
          isBookable: _isBookable,
          thumbnailPath: _thumbnailPath,
          imagePaths: _imagePaths,
          sourceFrontPath: _sourceFrontPath,
          sourceBackPath: _sourceBackPath,
          sourceSidePath: _sourceSidePath,
          sourceExtraPaths: _sourceExtraPaths,
        );
      } else {
        await widget.api.updateVendorProduct(
          widget.existing!.id,
          type: _type,
          nameEn: _nameEnCtrl.text.trim(),
          nameAr: _nameArCtrl.text.trim(),
          descriptionEn: _descEnCtrl.text.trim(),
          descriptionAr: _descArCtrl.text.trim(),
          sku: _skuCtrl.text.trim(),
          slug: _slugCtrl.text.trim(),
          price: price,
          discount: discount,
          discountType: _discountType,
          moq: moq,
          categories: _selectedCategories.toList(),
          sizes: _sizes,
          wholesaleTiers: tiers,
          branchStocks: stocks,
          isActive: _isActive,
          isFeatured: _isFeatured,
          isNew: _isNew,
          isBookable: _isBookable,
          thumbnailPath: _thumbnailPath,
          imagePaths: _imagePaths,
          sourceFrontPath: _sourceFrontPath,
          sourceBackPath: _sourceBackPath,
          sourceSidePath: _sourceSidePath,
          sourceExtraPaths: _sourceExtraPaths,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final stepsMeta = [
      (st.tr('البيانات الأساسية', 'Basic Info'), Icons.info_outline_rounded),
      (st.tr('التسعير والمخزون', 'Pricing & Stock'), Icons.sell_outlined),
      (st.tr('التصنيفات', 'Categories'), Icons.category_outlined),
      (st.tr('الصور الأصلية والمعرض', 'Photos & Source'), Icons.photo_library_outlined),
      (st.tr('المراجعة والحفظ', 'Review & Publish'), Icons.fact_check_outlined),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? st.tr('معالج إضافة موديل', 'Add Product Wizard')
              : st.tr('تعديل الموديل', 'Edit Product Wizard'),
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: Text(
                '${_step + 1} / ${stepsMeta.length}',
                style: const TextStyle(fontWeight: FontWeight.w800, color: DfwColors.deepCherry),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Stepper Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: const Border(bottom: BorderSide(color: DfwColors.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: (_step + 1) / stepsMeta.length,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(999),
                  color: DfwColors.deepCherry,
                  backgroundColor: DfwColors.surfaceSoft,
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(stepsMeta.length, (i) {
                      final active = i == _step;
                      final done = i < _step;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            if (i < _step || _validateStep(_step)) {
                              setState(() => _step = i);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: active
                                  ? DfwColors.deepCherry
                                  : (done ? DfwColors.successSoft : DfwColors.surfaceSoft),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  done ? Icons.check_rounded : stepsMeta[i].$2,
                                  size: 14,
                                  color: active
                                      ? Colors.white
                                      : (done ? DfwColors.success : DfwColors.muted),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${i + 1}. ${stepsMeta[i].$1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: active
                                        ? Colors.white
                                        : (done ? DfwColors.success : DfwColors.muted),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: DfwColors.dangerSoft, borderRadius: BorderRadius.circular(12)),
              child: Text(_error!, style: const TextStyle(color: DfwColors.onDangerSoft, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_step == 0) _buildStepBasicInfo(st),
                if (_step == 1) _buildStepPricingAndStock(st),
                if (_step == 2) _buildStepCategories(st),
                if (_step == 3) _buildStepImages(st),
                if (_step == 4) _buildStepReview(st),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: const Border(top: BorderSide(color: DfwColors.line)),
          ),
          child: Row(
            children: [
              if (_step > 0)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : _prevStep,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: Text(st.tr('السابق', 'Previous')),
                  ),
                ),
              if (_step > 0) const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _step < 4
                    ? FilledButton.icon(
                        onPressed: _nextStep,
                        icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                        label: Text(st.tr('التالي', 'Next')),
                      )
                    : FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.check_circle_outline_rounded, size: 18),
                        label: Text(_saving ? st.tr('جارٍ الحفظ...', 'Saving...') : st.tr('حفظ ونشر الموديل', 'Save Product')),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepBasicInfo(AppState st) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(st.tr('نوع الموديل', 'Product Type'), style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'simple', label: Text(st.tr('بسيط (Simple)', 'Simple'))),
                ButtonSegment(value: 'variable', label: Text(st.tr('متغير (Variable)', 'Variable'))),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            if (_type == 'variable') ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: DfwColors.primarySoft, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  st.tr(
                    'ملاحظة: مصفوفة المتغيرات المتقدمة (Variant Options IDs) غير متاحة بعد في API الموبايل، ويمكنك إضافة المقاسات والشرائح والصور هنا وتعديل خيارات الألوان عبر لوحة الويب.',
                    'Note: Variant attribute option lookup (/api/variants) is not yet exposed in mobile API. Sizes, wholesale tiers, and source images are saved directly.',
                  ),
                  style: const TextStyle(fontSize: 11.5, color: DfwColors.onPrimarySoft),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(controller: _nameEnCtrl, decoration: InputDecoration(labelText: st.tr('اسم الموديل (EN) *', 'Product Name (EN) *'))),
            const SizedBox(height: 10),
            TextField(controller: _nameArCtrl, decoration: InputDecoration(labelText: st.tr('اسم الموديل (AR)', 'Product Name (AR)'))),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: _skuCtrl, decoration: const InputDecoration(labelText: 'SKU'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: _slugCtrl, decoration: InputDecoration(labelText: st.tr('الرابط (Slug)', 'Slug (optional)')))),
              ],
            ),
            const SizedBox(height: 10),
            TextField(controller: _descEnCtrl, maxLines: 3, decoration: InputDecoration(labelText: st.tr('المواصفات (EN)', 'Description (EN)'))),
            const SizedBox(height: 10),
            TextField(controller: _descArCtrl, maxLines: 3, decoration: InputDecoration(labelText: st.tr('المواصفات (AR)', 'Description (AR)'))),
          ],
        ),
      ),
    );
  }

  Widget _buildStepPricingAndStock(AppState st) {
    const presetSizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL', '3XL'];
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(st.tr('التسعير والحد الأدنى', 'Pricing & MOQ'), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: '${st.tr('سعر الجملة', 'Wholesale Price')} *'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _moqCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'MOQ *'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _discountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: st.tr('الخصم (اختياري)', 'Discount')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _discountType,
                        decoration: InputDecoration(labelText: st.tr('نوع الخصم', 'Discount Type')),
                        items: [
                          DropdownMenuItem(value: 'fixed', child: Text(st.tr('مبلغ ثابت', 'Fixed'))),
                          DropdownMenuItem(value: 'percentage', child: Text(st.tr('نسبة %', 'Percent %'))),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _discountType = v);
                        },
                      ),
                    ),
                  ],
                ),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(st.tr('شرائح أسعار الجملة', 'Wholesale Tiers (B2B)'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    TextButton.icon(
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: Text(st.tr('إضافة شريحة', 'Add Tier')),
                      onPressed: () => setState(() => _tierRows.add(_WizardTierRow())),
                    ),
                  ],
                ),
                if (_tierRows.isEmpty)
                  Text(st.tr('لا توجد شرائح مضافة بعد.', 'No wholesale tiers added yet.'), style: const TextStyle(color: DfwColors.muted, fontSize: 12)),
                ...List.generate(_tierRows.length, (i) {
                  final r = _tierRows[i];
                  return Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Expanded(child: TextField(controller: r.minCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: st.tr('من كمية', 'Min Qty')))),
                        const SizedBox(width: 6),
                        Expanded(child: TextField(controller: r.maxCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: st.tr('إلى كمية', 'Max Qty')))),
                        const SizedBox(width: 6),
                        Expanded(child: TextField(controller: r.priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: st.tr('السعر', 'Price')))),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: DfwColors.danger),
                          onPressed: () {
                            setState(() {
                              _tierRows.removeAt(i).dispose();
                            });
                          },
                        ),
                      ],
                    ),
                  );
                }),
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
                Text(st.tr('المقاسات المتوفرة', 'Sizes'), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: presetSizes.map((sz) {
                    final selected = _sizes.contains(sz);
                    return FilterChip(
                      label: Text(sz),
                      selected: selected,
                      onSelected: (v) {
                        setState(() {
                          if (v) {
                            if (!_sizes.contains(sz)) _sizes.add(sz);
                          } else {
                            _sizes.remove(sz);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customSizeCtrl,
                        decoration: InputDecoration(hintText: st.tr('أضف مقاساً مخصصاً (مثل 42)', 'Add custom size...'), isDense: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () {
                        final v = _customSizeCtrl.text.trim();
                        if (v.isNotEmpty && !_sizes.contains(v)) {
                          setState(() {
                            _sizes.add(v);
                            _customSizeCtrl.clear();
                          });
                        }
                      },
                      child: Text(st.tr('إضافة', 'Add')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_branches.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(st.tr('مخزون الفروع الابتدائي', 'Initial Branch Stocks'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  ..._branches.map((b) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TextField(
                        controller: _branchStockCtrls[b.id],
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: '${b.name(st.lang)} (${st.tr('الكمية', 'Qty')})'),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              SwitchListTile(title: Text(st.tr('الموديل نشط (Active)', 'Active')), value: _isActive, onChanged: (v) => setState(() => _isActive = v)),
              const Divider(height: 1),
              SwitchListTile(title: Text(st.tr('موديل مميز (Featured)', 'Featured Product')), value: _isFeatured, onChanged: (v) => setState(() => _isFeatured = v)),
              const Divider(height: 1),
              SwitchListTile(title: Text(st.tr('وصول جديد (New Arrival)', 'New Arrival')), value: _isNew, onChanged: (v) => setState(() => _isNew = v)),
              const Divider(height: 1),
              SwitchListTile(title: Text(st.tr('قابل للحجز المسبق (Bookable)', 'Bookable Sample')), value: _isBookable, onChanged: (v) => setState(() => _isBookable = v)),
            ],
          ),
        ),
      ],
    );
  }

  bool _hasSelectedDescendant(CategoryModel cat) {
    for (final c in cat.children) {
      if (_selectedCategories.contains(c.id) || _hasSelectedDescendant(c)) {
        return true;
      }
    }
    return false;
  }

  void _toggleCategorySelection(int id) {
    setState(() {
      if (_selectedCategories.contains(id)) {
        _selectedCategories.remove(id);
      } else {
        _selectedCategories.add(id);
      }
    });
  }

  List<Widget> _buildCategoryTreeNodes(
    AppState st,
    List<CategoryModel> nodes, {
    int depth = 0,
  }) {
    final rows = <Widget>[];
    for (int i = 0; i < nodes.length; i++) {
      final cat = nodes[i];
      final hasChildren = cat.children.isNotEmpty;
      final isCollapsed = _collapsedCategoryIds.contains(cat.id);
      final isSelected = _selectedCategories.contains(cat.id);
      final hasChildSelected = !isSelected && hasChildren && _hasSelectedDescendant(cat);
      final isLastSibling = i == nodes.length - 1;

      rows.add(
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _toggleCategorySelection(cat.id),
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
                    onTap: () {
                      setState(() {
                        if (isCollapsed) {
                          _collapsedCategoryIds.remove(cat.id);
                        } else {
                          _collapsedCategoryIds.add(cat.id);
                        }
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        isCollapsed
                            ? Icons.chevron_right_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: DfwColors.muted,
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 24),
                const SizedBox(width: 4),
                // Selection / branch indication box
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? DfwColors.deepCherry
                        : (hasChildSelected
                            ? DfwColors.primarySoft
                            : Colors.transparent),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: (isSelected || hasChildSelected)
                          ? DfwColors.deepCherry
                          : DfwColors.taupe,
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
                              decoration: const BoxDecoration(
                                color: DfwColors.deepCherry,
                                shape: BoxShape.circle,
                              ),
                            )
                          : null),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    cat.name(st.lang),
                    style: TextStyle(
                      fontSize: depth == 0 ? 14.5 : 13.5,
                      fontWeight: isSelected || depth == 0
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: isSelected ? DfwColors.deepCherry : null,
                    ),
                  ),
                ),
                if (hasChildren)
                  Text(
                    '${cat.children.length}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: DfwColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );

      if (hasChildren && !isCollapsed) {
        rows.addAll(
          _buildCategoryTreeNodes(st, cat.children, depth: depth + 1),
        );
      }

      if (depth == 0 && i < nodes.length - 1) {
        rows.add(const Divider(height: 12, thickness: 0.7));
      }
    }
    return rows;
  }

  Widget _buildStepCategories(AppState st) {
    if (_loadingMeta) {
      return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
    }
    if (_categoriesTree.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(st.tr('لم يتم تحميل شجرة التصنيفات.', 'Categories tree not loaded.')),
              const SizedBox(height: 10),
              OutlinedButton.icon(onPressed: _loadMetadata, icon: const Icon(Icons.refresh), label: Text(st.tr('تحديث', 'Reload'))),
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
                  child: Text(
                    st.tr('اختر التصنيفات المناسبة للموديل', 'Select Product Categories'),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _selectedCategories.isNotEmpty
                        ? DfwColors.primarySoft
                        : DfwColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_selectedCategories.length} ${st.tr('مختار', 'selected')}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: _selectedCategories.isNotEmpty
                          ? DfwColors.deepCherry
                          : DfwColors.muted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._buildCategoryTreeNodes(st, _categoriesTree),
          ],
        ),
      ),
    );
  }

  Widget _buildStepImages(AppState st) {
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(st.tr('الصورة الرئيسية ومعرض العرض', 'Display Thumbnail & Gallery'), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                _SingleImageTile(
                  st: st,
                  label: st.tr('الصورة المصغرة (Thumbnail)', 'Thumbnail Image'),
                  localPath: _thumbnailPath,
                  existingUrl: widget.existing?.thumbImage,
                  onPick: () => _pickSingleImage((p) => _thumbnailPath = p),
                  onClear: _thumbnailPath != null ? () => setState(() => _thumbnailPath = null) : null,
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${st.tr('صور المعرض', 'Gallery Images')} (${_imagePaths.length}/10)', style: const TextStyle(fontWeight: FontWeight.w700)),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                      label: Text(st.tr('اختيار صور', 'Add Photos')),
                      onPressed: () => _pickMultiImages(_imagePaths, limit: 10),
                    ),
                  ],
                ),
                if (_imagePaths.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _LocalPhotoStrip(
                    paths: _imagePaths,
                    onRemove: (idx) => setState(() => _imagePaths.removeAt(idx)),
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
                Text(st.tr('صور المصدر الأصلية (للمراجعة والـ AI)', 'Original Source Photos (Front / Back / Side / Extras)'), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                _SingleImageTile(
                  st: st,
                  label: st.tr('الصورة الأمامية (Source Front)', 'Source Front'),
                  localPath: _sourceFrontPath,
                  existingUrl: widget.existing?.frontImage,
                  onPick: () => _pickSingleImage((p) => _sourceFrontPath = p),
                  onClear: _sourceFrontPath != null ? () => setState(() => _sourceFrontPath = null) : null,
                ),
                const SizedBox(height: 10),
                _SingleImageTile(
                  st: st,
                  label: st.tr('الصورة الخلفية (Source Back)', 'Source Back'),
                  localPath: _sourceBackPath,
                  existingUrl: widget.existing?.backImage,
                  onPick: () => _pickSingleImage((p) => _sourceBackPath = p),
                  onClear: _sourceBackPath != null ? () => setState(() => _sourceBackPath = null) : null,
                ),
                const SizedBox(height: 10),
                _SingleImageTile(
                  st: st,
                  label: st.tr('الصورة الجانبية (Source Side)', 'Source Side'),
                  localPath: _sourceSidePath,
                  existingUrl: widget.existing?.sideImage,
                  onPick: () => _pickSingleImage((p) => _sourceSidePath = p),
                  onClear: _sourceSidePath != null ? () => setState(() => _sourceSidePath = null) : null,
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${st.tr('زوايا إضافية', 'Extra Source Angles')} (${_sourceExtraPaths.length}/10)', style: const TextStyle(fontWeight: FontWeight.w700)),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.collections_outlined, size: 18),
                      label: Text(st.tr('إضافة زوايا', 'Add Extras')),
                      onPressed: () => _pickMultiImages(_sourceExtraPaths, limit: 10),
                    ),
                  ],
                ),
                if (_sourceExtraPaths.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _LocalPhotoStrip(
                    paths: _sourceExtraPaths,
                    onRemove: (idx) => setState(() => _sourceExtraPaths.removeAt(idx)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepReview(AppState st) {
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(st.tr('ملخص الموديل قبل الإرسال', 'Product Submission Summary'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const Divider(height: 18),
                _sumRow(st.tr('النوع', 'Type'), _type.toUpperCase()),
                _sumRow(st.tr('الاسم (EN)', 'Name (EN)'), _nameEnCtrl.text.trim()),
                if (_nameArCtrl.text.trim().isNotEmpty) _sumRow(st.tr('الاسم (AR)', 'Name (AR)'), _nameArCtrl.text.trim()),
                if (_skuCtrl.text.trim().isNotEmpty) _sumRow('SKU', _skuCtrl.text.trim()),
                _sumRow(st.tr('السعر الأساسي', 'Price'), '${_priceCtrl.text.trim()} ${st.currencyLabel}'),
                _sumRow('MOQ', _moqCtrl.text.trim()),
                _sumRow(st.tr('التصنيفات المختارة', 'Categories'), '${_selectedCategories.length}'),
                _sumRow(st.tr('شرائح الجملة', 'Wholesale Tiers'), '${_tierRows.length}'),
                _sumRow(st.tr('المقاسات', 'Sizes'), _sizes.join(', ')),
                _sumRow(
                  st.tr('الصور المرفقة', 'Attached Images'),
                  'Thumb: ${_thumbnailPath != null ? 1 : 0}, Gallery: ${_imagePaths.length}, Front: ${_sourceFrontPath != null ? 1 : 0}, Back: ${_sourceBackPath != null ? 1 : 0}, Side: ${_sourceSidePath != null ? 1 : 0}, Extras: ${_sourceExtraPaths.length}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: DfwColors.surfaceSoft,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: DfwColors.deepCherry, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    st.tr(
                      'خطوة المنتجات المرتبطة (Related Products) غير مفعلة حالياً في نقطة نهاية /api/vendor/products بالباك إند. جميع البيانات والصور الأخرى سترفع مباشرة.',
                      'Note: Related/Cross-sell/Upsell products are currently web-only and not validated by /api/vendor/products. All other fields and multi-images upload directly.',
                    ),
                    style: const TextStyle(fontSize: 12, color: DfwColors.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sumRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: DfwColors.muted, fontSize: 13)),
          const SizedBox(width: 12),
          Flexible(child: Text(v, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
        ],
      ),
    );
  }
}

class _SingleImageTile extends StatelessWidget {
  final AppState st;
  final String label;
  final String? localPath;
  final String? existingUrl;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  const _SingleImageTile({
    required this.st,
    required this.label,
    required this.localPath,
    required this.existingUrl,
    required this.onPick,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: DfwColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 56,
              height: 56,
              child: localPath != null
                  ? Image.file(File(localPath!), fit: BoxFit.cover)
                  : DfwNetworkImage(url: existingUrl, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ),
          if (onClear != null)
            IconButton(
              onPressed: onClear,
              icon: const Icon(Icons.close, size: 18, color: DfwColors.danger),
            ),
          OutlinedButton(
            onPressed: onPick,
            child: Text(localPath != null ? st.tr('تغيير', 'Change') : st.tr('اختيار', 'Pick')),
          ),
        ],
      ),
    );
  }
}

class _LocalPhotoStrip extends StatelessWidget {
  final List<String> paths;
  final ValueChanged<int> onRemove;

  const _LocalPhotoStrip({required this.paths, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: paths.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          return Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(File(paths[i]), width: 84, height: 84, fit: BoxFit.cover),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: () => onRemove(i),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                    child: const Icon(Icons.close, size: 14, color: Colors.white),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class VendorWithdrawalsScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const VendorWithdrawalsScreen({super.key, required this.state, required this.api});

  @override
  State<VendorWithdrawalsScreen> createState() => _VendorWithdrawalsScreenState();
}

class _VendorWithdrawalsScreenState extends State<VendorWithdrawalsScreen> {
  late Future<({double availableBalance, List<VendorWithdrawalModel> withdrawals})> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getVendorWithdrawals();
  }

  void _reload() {
    setState(() {
      _future = widget.api.getVendorWithdrawals();
    });
  }

  Future<void> _openRequestSheet(double balance) async {
    final st = widget.state;
    final amountCtrl = TextEditingController();
    final methodCtrl = TextEditingController(text: 'bank_transfer');
    final notesCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(st.tr('طلب سحب أرباح', 'Request Payout'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('${st.tr('الرصيد المتاح:', 'Available:')} ${balance.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(color: DfwColors.muted)),
            const SizedBox(height: 12),
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: st.tr('المبلغ *', 'Amount *'))),
            const SizedBox(height: 10),
            TextField(controller: methodCtrl, decoration: InputDecoration(labelText: st.tr('طريقة التحويل', 'Method'))),
            const SizedBox(height: 10),
            TextField(controller: notesCtrl, decoration: InputDecoration(labelText: st.tr('ملاحظات الحساب البنكي', 'Bank / Account Notes'))),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                try {
                  await widget.api.createVendorWithdrawal(
                    amount: amount,
                    method: methodCtrl.text.trim(),
                    notes: notesCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _reload();
                } catch (e) {
                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: Text(st.tr('إرسال الطلب', 'Submit Request')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('الأرباح وطلبات السحب', 'Withdrawals & Balance'))),
      body: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) {
            if (isTrialExpiredError(snap.error!)) {
              return TrialExpiredBanner(state: st, api: widget.api, message: snap.error.toString(), onSubscribed: _reload);
            }
            return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
          }
          final data = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(colors: [DfwColors.deepCherry, Color(0xFF421821)]),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(st.tr('الرصيد المتاح للسحب', 'Available Balance'), style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 6),
                    Text('${data.availableBalance.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: DfwColors.deepCherry),
                      icon: const Icon(Icons.payments_outlined, size: 18),
                      label: Text(st.tr('طلب سحب جديد', 'Request Withdrawal')),
                      onPressed: () => _openRequestSheet(data.availableBalance),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(st.tr('سجل طلبات السحب', 'Withdrawal History'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              if (data.withdrawals.isEmpty)
                Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(st.tr('لا توجد طلبات سحب بعد', 'No withdrawal requests yet'))))
              else
                ...data.withdrawals.map(
                  (w) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text('${w.amount.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(
                        [
                          w.method ?? '—',
                          if (w.notes != null && w.notes!.isNotEmpty) w.notes!,
                          if (w.createdAt != null && w.createdAt!.isNotEmpty)
                            formatDfwDateTime(w.createdAt, st.lang),
                        ].join(' · '),
                      ),
                      trailing: DfwStatusBadge(status: w.status, state: st),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class VendorBranchesScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const VendorBranchesScreen({super.key, required this.state, required this.api});

  @override
  State<VendorBranchesScreen> createState() => _VendorBranchesScreenState();
}

class _VendorBranchesScreenState extends State<VendorBranchesScreen> {
  late Future<List<BranchModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getVendorBranches();
  }

  void _reload() {
    setState(() {
      _future = widget.api.getVendorBranches();
    });
  }

  Future<void> _openCreate() async {
    final st = widget.state;
    final nameEnCtrl = TextEditingController();
    final nameArCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(st.tr('إضافة فرع جديد', 'Add Factory Branch'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(controller: nameEnCtrl, decoration: InputDecoration(labelText: st.tr('اسم الفرع (EN) *', 'Branch Name (EN) *'))),
            const SizedBox(height: 10),
            TextField(controller: nameArCtrl, decoration: InputDecoration(labelText: st.tr('اسم الفرع (AR)', 'Branch Name (AR)'))),
            const SizedBox(height: 10),
            TextField(controller: addrCtrl, decoration: InputDecoration(labelText: st.tr('العنوان *', 'Address *'))),
            const SizedBox(height: 10),
            TextField(controller: phoneCtrl, decoration: InputDecoration(labelText: st.tr('رقم الهاتف', 'Phone'))),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                try {
                  await widget.api.createVendorBranch(
                    nameEn: nameEnCtrl.text.trim(),
                    nameAr: nameArCtrl.text.trim(),
                    address: addrCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _reload();
                } catch (e) {
                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: Text(st.tr('حفظ الفرع', 'Save Branch')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('فروع المصنع', 'Factory Branches'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add_business_outlined),
        label: Text(st.tr('إضافة فرع', 'Add Branch')),
      ),
      body: FutureBuilder<List<BranchModel>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
          final list = snap.data ?? [];
          if (list.isEmpty) return Center(child: Text(st.tr('لا توجد فروع مسجلة', 'No branches yet')));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final b = list[i];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.store_mall_directory_outlined, color: DfwColors.deepCherry),
                  title: Text(b.name(st.lang), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${b.address}${b.phone != null ? '\n${b.phone}' : ''}'),
                  trailing: Switch(
                    value: b.isActive,
                    onChanged: (_) async {
                      try {
                        await widget.api.toggleVendorBranchActive(b.id);
                        _reload();
                      } catch (e) {
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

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

class VendorProfileEditScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const VendorProfileEditScreen({super.key, required this.state, required this.api});

  @override
  State<VendorProfileEditScreen> createState() => _VendorProfileEditScreenState();
}

class _VendorProfileEditScreenState extends State<VendorProfileEditScreen> {
  final _nameEnCtrl = TextEditingController();
  final _nameArCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await widget.api.getVendorProfile();
      final v = data['vendor'] is Map ? data['vendor'] as Map : const {};
      _nameEnCtrl.text = pickLocaleText(v['name'], 'en');
      _nameArCtrl.text = pickLocaleText(v['name'], 'ar');
      _phoneCtrl.text = (v['phone'] ?? '').toString();
      _addrCtrl.text = (v['address'] ?? '').toString();
      _descCtrl.text = pickLocaleText(v['description'], widget.state.lang);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _nameEnCtrl.dispose();
    _nameArCtrl.dispose();
    _phoneCtrl.dispose();
    _addrCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('ملف المصنع', 'Factory Profile'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(controller: _nameEnCtrl, decoration: InputDecoration(labelText: st.tr('اسم المصنع (EN) *', 'Factory Name (EN) *'))),
                        const SizedBox(height: 10),
                        TextField(controller: _nameArCtrl, decoration: InputDecoration(labelText: st.tr('اسم المصنع (AR)', 'Factory Name (AR)'))),
                        const SizedBox(height: 10),
                        TextField(controller: _phoneCtrl, decoration: InputDecoration(labelText: st.tr('هاتف المصنع', 'Phone'))),
                        const SizedBox(height: 10),
                        TextField(controller: _addrCtrl, decoration: InputDecoration(labelText: st.tr('العنوان', 'Address'))),
                        const SizedBox(height: 10),
                        TextField(controller: _descCtrl, maxLines: 3, decoration: InputDecoration(labelText: st.tr('نبذة عن المصنع', 'Description'))),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _saving
                              ? null
                              : () async {
                                  setState(() => _saving = true);
                                  try {
                                    await widget.api.updateVendorProfile(
                                      nameEn: _nameEnCtrl.text.trim(),
                                      nameAr: _nameArCtrl.text.trim(),
                                      phone: _phoneCtrl.text.trim(),
                                      address: _addrCtrl.text.trim(),
                                      descEn: _descCtrl.text.trim(),
                                      descAr: _descCtrl.text.trim(),
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(st.tr('تم تحديث ملف المصنع', 'Factory profile updated'))));
                                      Navigator.of(context).pop();
                                    }
                                  } catch (e) {
                                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                                  } finally {
                                    if (mounted) setState(() => _saving = false);
                                  }
                                },
                          child: Text(_saving ? st.tr('جارٍ الحفظ...', 'Saving...') : st.tr('حفظ التغييرات', 'Save Profile')),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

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
                        Text(
                          '${pl.amount.toStringAsFixed(0)} ${pl.currency} / ${pl.durationDays} ${st.tr('يوم', 'days')}',
                          style: const TextStyle(color: DfwColors.deepCherry, fontSize: 18, fontWeight: FontWeight.w800),
                        ),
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
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text(st.tr('تم الاشتراك في الباقة بنجاح', 'Subscribed successfully!'))),
                                        );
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

class _TreeBranchPainter extends CustomPainter {
  final Color color;
  final bool isLast;
  final bool isRtl;

  const _TreeBranchPainter({
    required this.color,
    required this.isLast,
    required this.isRtl,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final stemX = isRtl ? size.width * 0.65 : size.width * 0.35;
    final midY = size.height * 0.5;
    final horizEnd = isRtl ? 2.0 : size.width - 2.0;

    // Vertical stem (full height unless last sibling, then down to midY)
    canvas.drawLine(
      Offset(stemX, 0),
      Offset(stemX, isLast ? midY : size.height),
      paint,
    );
    // Horizontal connector to child row
    canvas.drawLine(
      Offset(stemX, midY),
      Offset(horizEnd, midY),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _TreeBranchPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.isLast != isLast ||
      oldDelegate.isRtl != isRtl;
}
