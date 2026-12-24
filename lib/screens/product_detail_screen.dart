import 'package:material_ui/material_ui.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';

class ProductDetailScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final ProductModel product;
  final String? vendorName;

  const ProductDetailScreen({
    super.key,
    required this.state,
    required this.api,
    required this.product,
    this.vendorName,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late ProductModel _product;
  int _imgIndex = 0;
  late int _qty;
  int? _selectedVariantId;
  String? _selectedSize;
  bool _addingToCart = false;
  bool _togglingFav = false;
  late bool _isFav;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _qty = _product.moq > 0 ? _product.moq : 1;
    _isFav = _product.isFavorite;
    if (_product.variants.isNotEmpty) {
      _selectedVariantId = _product.variants.first.id;
    }
    if (_product.sizes.isNotEmpty) {
      _selectedSize = _product.sizes.first;
    }
    _fetchFresh();
  }

  Future<void> _fetchFresh() async {
    try {
      final fresh = await widget.api.getProduct(_product.id);
      if (!mounted) return;
      setState(() {
        _product = fresh;
        _isFav = fresh.isFavorite;
        if (_selectedVariantId == null && fresh.variants.isNotEmpty) {
          _selectedVariantId = fresh.variants.first.id;
        }
        if (_selectedSize == null && fresh.sizes.isNotEmpty) {
          _selectedSize = fresh.sizes.first;
        }
      });
    } catch (_) {}
  }

  double? get _activeUnitPrice {
    if (_selectedVariantId != null) {
      for (final v in _product.variants) {
        if (v.id == _selectedVariantId && v.price != null) {
          return v.price;
        }
      }
    }
    for (final tier in _product.wholesaleTiers) {
      final withinMax = tier.maxQty == null || _qty <= tier.maxQty!;
      if (_qty >= tier.minQty && withinMax && tier.price > 0) {
        return tier.price;
      }
    }
    return _product.price;
  }

  Future<void> _toggleFavorite() async {
    if (!widget.state.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.state.tr('سجّل الدخول لحفظ المفضلة', 'Sign in to save favorites'))),
      );
      return;
    }
    setState(() => _togglingFav = true);
    try {
      await widget.api.toggleFavorite(_product.id);
      if (mounted) setState(() => _isFav = !_isFav);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _togglingFav = false);
    }
  }

  Future<void> _addToCart() async {
    if (!widget.state.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.state.tr('يرجى تسجيل الدخول كمشتري لإضافة القطع للسلة', 'Sign in as a buyer to add items to cart'))),
      );
      return;
    }
    setState(() => _addingToCart = true);
    try {
      await widget.api.addToCart(
        productId: _product.id,
        quantity: _qty,
        variantId: _selectedVariantId,
        size: _selectedSize,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.state.tr('تمت إضافة الكمية إلى سلة الجملة', 'Added to wholesale cart'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _addingToCart = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _product;
    final st = widget.state;
    final gallery = p.galleryImages;
    final title = p.name(st.lang);
    final desc = p.description(st.lang);
    final vendorTitle = widget.vendorName ?? p.vendor?.name(st.lang) ?? st.tr('المصنع', 'Factory');
    final unitPrice = _activeUnitPrice;

    return Scaffold(
      appBar: AppBar(
        title: Text(title.isNotEmpty ? title : (p.sku ?? 'Product')),
        actions: [
          IconButton(
            onPressed: _togglingFav ? null : _toggleFavorite,
            icon: Icon(
              _isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _isFav ? DfwColors.deepCherry : null,
            ),
          ),
        ],
      ),
      body: ListView(
        children: [
          AspectRatio(
            aspectRatio: 0.92,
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
                Row(
                  children: [
                    if (p.sku != null && p.sku!.isNotEmpty)
                      DfwPillBadge(label: 'SKU: ${p.sku}', background: DfwColors.surfaceSoft, foreground: DfwColors.ink),
                    const SizedBox(width: 8),
                    DfwPillBadge(
                      label: 'MOQ ${p.moq} ${st.tr('قطعة', 'pcs')}',
                      background: DfwColors.successSoft,
                      foreground: DfwColors.onSuccessSoft,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  vendorTitle,
                  style: const TextStyle(color: DfwColors.deepCherry, fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                if (unitPrice != null)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${unitPrice.toStringAsFixed(0)} ${st.currencyLabel}',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: DfwColors.deepCherry),
                      ),
                      const SizedBox(width: 6),
                      Text(st.tr('/ للقطعة بالجملة', '/ pc wholesale'), style: const TextStyle(color: DfwColors.muted, fontSize: 13)),
                    ],
                  ),

                // Wholesale Pricing Tiers (if provided by backend)
                if (p.wholesaleTiers.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    st.tr('شرائح أسعار الجملة', 'Wholesale Pricing Tiers'),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: p.wholesaleTiers.take(3).map((tier) {
                      final active = _qty >= tier.minQty && (tier.maxQty == null || _qty <= tier.maxQty!);
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _qty = tier.minQty),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                            decoration: BoxDecoration(
                              color: active ? DfwColors.primarySoft : Theme.of(context).cardTheme.color,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: active ? DfwColors.deepCherry : Theme.of(context).colorScheme.outline,
                                width: active ? 1.8 : 1,
                              ),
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
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: active ? DfwColors.deepCherry : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],

                // Variants
                if (p.variants.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(st.tr('الخيارات / الموديلات المتوفرة', 'Available Variants'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: p.variants.map((v) {
                      final selected = v.id == _selectedVariantId;
                      return ChoiceChip(
                        label: Text(v.label(st.lang)),
                        selected: selected,
                        onSelected: (_) => setState(() => _selectedVariantId = v.id),
                      );
                    }).toList(),
                  ),
                ] else if (p.sizes.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(st.tr('المقاسات المتوفرة', 'Available Sizes'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: p.sizes.map((s) {
                      return ChoiceChip(
                        label: Text(s),
                        selected: _selectedSize == s,
                        onSelected: (_) => setState(() => _selectedSize = s),
                      );
                    }).toList(),
                  ),
                ],

                // Quantity Stepper
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(st.tr('الكمية المطلوبة', 'Order Quantity'), style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text(
                              _qty >= p.moq
                                  ? st.tr('مستوفٍ للحد الأدنى (MOQ)', 'Meets factory MOQ')
                                  : st.tr('أقل من الحد الأدنى (${p.moq})', 'Below MOQ (${p.moq})'),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: _qty >= p.moq ? DfwColors.success : DfwColors.danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton.outlined(
                              onPressed: _qty > 1 ? () => setState(() => _qty = (_qty - 5).clamp(1, 99999)) : null,
                              icon: const Icon(Icons.remove, size: 18),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text('$_qty', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                            ),
                            IconButton.outlined(
                              onPressed: () => setState(() => _qty += 5),
                              icon: const Icon(Icons.add, size: 18),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                if (desc.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(st.tr('مواصفات الخامة والتفاصيل', 'Fabric & Specifications'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 6),
                  Text(desc, style: const TextStyle(color: DfwColors.muted, height: 1.6)),
                ],

                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                        icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                        label: Text(
                          _addingToCart
                              ? st.tr('جارٍ الإضافة...', 'Adding...')
                              : st.tr('أضف لسلة الجملة ($_qty)', 'Add to Cart ($_qty)'),
                        ),
                        onPressed: _addingToCart ? null : _addToCart,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                        icon: const Icon(Icons.request_quote_outlined, size: 18),
                        label: Text(st.tr('طلب RFQ', 'RFQ')),
                        onPressed: () => showWholesaleInquirySheet(
                          context: context,
                          state: st,
                          api: widget.api,
                          vendorId: p.vendorId,
                          vendorName: vendorTitle,
                          productId: p.id,
                          productName: title,
                          quantity: _qty,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
