import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';
import 'vendor_product_wizard_screen.dart';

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
      final prodMap = raw['product'] is Map ? Map<String, dynamic>.from(raw['product'] as Map) : raw;
      final srcs = raw['source_images'] is Map ? Map<String, dynamic>.from(raw['source_images'] as Map) : <String, dynamic>{};
      final stocks = raw['branch_stocks'] is List
          ? (raw['branch_stocks'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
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
          IconButton(tooltip: st.tr('تحديث', 'Reload'), onPressed: _reload, icon: const Icon(Icons.refresh_rounded)),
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
                      DfwPillBadge(label: 'MOQ ${p.moq} ${st.tr('قطعة', 'pcs')}', background: DfwColors.primarySoft, foreground: DfwColors.deepCherry),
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
                      Text('${p.price?.toStringAsFixed(0) ?? '—'} ${st.currencyLabel}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: DfwColors.deepCherry)),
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
                                Text(tier.maxQty != null ? '${tier.minQty} - ${tier.maxQty}' : '${tier.minQty}+', style: const TextStyle(fontSize: 11.5, color: DfwColors.muted, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Text('${tier.price.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: DfwColors.deepCherry)),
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
                    Wrap(spacing: 8, runSpacing: 6, children: p.categories.map((c) => DfwPillBadge(label: c.name(st.lang))).toList()),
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
                          trailing: OutlinedButton(onPressed: () => _showUpdateStockDialog(branchId, bName, qty), child: Text(st.tr('تحديث', 'Update'))),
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
