import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';
import 'account_subscreens.dart';

class CartScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final VoidCallback onRequireAuth;

  const CartScreen({
    super.key,
    required this.state,
    required this.api,
    required this.onRequireAuth,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late Future<List<CartItemModel>> _future;
  final _couponCtrl = TextEditingController();
  String? _appliedCoupon;
  double _couponDiscount = 0;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<List<CartItemModel>> _load() async {
    if (!widget.state.isLoggedIn) return [];
    return widget.api.getCart();
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _applyCoupon() async {
    final code = _couponCtrl.text.trim();
    if (code.isEmpty) return;
    try {
      final res = await widget.api.applyCoupon(code);
      setState(() {
        _appliedCoupon = code;
        _couponDiscount = toDoubleOrNull(res['discount']) ?? 0;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.state.tr('تم تطبيق كود الخصم بنجاح', 'Coupon applied'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _openCheckoutSheet(List<CartItemModel> items) async {
    final st = widget.state;
    List<AddressModel> addresses = [];
    try {
      addresses = await widget.api.getAddresses();
    } catch (_) {}

    if (!mounted) return;

    int? selectedAddressId = addresses.isNotEmpty
        ? (addresses.where((a) => a.isDefault).firstOrNull?.id ?? addresses.first.id)
        : null;
    String paymentMethod = 'cash';
    double? shippingCost;
    final notesCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      st.tr('إتمام طلب الجملة', 'Complete Wholesale Order'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 14),
                    if (addresses.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: DfwColors.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                st.tr('لا يوجد عنوان شحن محفوظ. أضف عنواناً للمتابعة.', 'No saved address found. Add one to continue.'),
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ),
                            TextButton(
                              onPressed: () async {
                                Navigator.of(ctx).pop();
                                await Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => AddressesScreen(state: st, api: widget.api)),
                                );
                              },
                              child: Text(st.tr('إضافة', 'Add')),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      Text(st.tr('عنوان التسليم', 'Shipping Address'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 8),
                      ...addresses.map((a) {
                        final selected = a.id == selectedAddressId;
                        return ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: selected ? DfwColors.deepCherry : DfwColors.line),
                          ),
                          leading: Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: DfwColors.deepCherry),
                          title: Text('${a.name} · ${a.city ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(a.address, maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () async {
                            setModalState(() => selectedAddressId = a.id);
                            try {
                              final ship = await widget.api.calculateShipping(a.id);
                              setModalState(() {
                                shippingCost = toDoubleOrNull(ship['total_shipping'] ?? ship['shipping_cost']);
                              });
                            } catch (_) {}
                          },
                        );
                      }),
                    ],
                    if (shippingCost != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        '${st.tr('تكلفة الشحن التقديرية:', 'Estimated Shipping:')} ${shippingCost!.toStringAsFixed(0)} ${st.currencyLabel}',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: DfwColors.success),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(st.tr('طريقة الدفع', 'Payment Method'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: [
                        ButtonSegment(value: 'cash', label: Text(st.tr('دفع عند الاستلام', 'Cash / COD'))),
                        ButtonSegment(value: 'paymob', label: Text(st.tr('بطاقة / Paymob', 'Paymob Online'))),
                      ],
                      selected: {paymentMethod},
                      onSelectionChanged: (s) => setModalState(() => paymentMethod = s.first),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      decoration: InputDecoration(labelText: st.tr('ملاحظات للمصنع', 'Order Notes')),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: (selectedAddressId == null || _submitting)
                          ? null
                          : () async {
                              setState(() => _submitting = true);
                              try {
                                final result = await widget.api.createOrder(
                                  addressId: selectedAddressId!,
                                  paymentMethod: paymentMethod,
                                  couponCode: _appliedCoupon,
                                  notes: notesCtrl.text.trim(),
                                );
                                if (ctx.mounted) Navigator.of(ctx).pop();
                                _reload();
                                final checkoutUrl = result['checkout_url']?.toString();
                                if (checkoutUrl != null && checkoutUrl.isNotEmpty) {
                                  await launchUrl(Uri.parse(checkoutUrl), mode: LaunchMode.externalApplication);
                                }
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(st.tr('تم إنشاء طلب الجملة بنجاح', 'Wholesale order placed!'))),
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                                }
                              } finally {
                                if (mounted) setState(() => _submitting = false);
                              }
                            },
                      child: Text(
                        _submitting ? st.tr('جارٍ تأكيد الطلب...', 'Placing Order...') : st.tr('تأكيد الطلب', 'Confirm Order'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    if (!st.isLoggedIn) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shopping_bag_outlined, size: 54, color: DfwColors.muted),
              const SizedBox(height: 12),
              Text(
                st.tr('سجل الدخول لإدارة سلة الجملة وطلبات RFQ', 'Sign in to manage your wholesale cart'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: widget.onRequireAuth,
                child: Text(st.tr('تسجيل الدخول', 'Sign In')),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: FutureBuilder<List<CartItemModel>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
          }
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 80),
                const Icon(Icons.inventory_2_outlined, size: 54, color: DfwColors.muted),
                const SizedBox(height: 12),
                Text(
                  st.tr('سلة الجملة فارغة حالياً', 'Your wholesale cart is empty'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  st.tr('تصفح المصانع أو الكتالوجات وأضف الموديلات المطلوبة.', 'Explore factories or lookbooks to add pieces.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: DfwColors.muted, fontSize: 13),
                ),
              ],
            );
          }

          final totalPieces = items.fold<int>(0, (sum, e) => sum + e.quantity);
          final subtotal = items.fold<double>(0, (sum, e) => sum + e.subtotal);
          final finalTotal = (subtotal - _couponDiscount).clamp(0, double.infinity);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ...items.map((item) {
                final moqOk = item.meetsMoq;
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            DfwPillBadge(
                              label: moqOk
                                  ? '${st.tr('MOQ مكتمل', 'MOQ Met')} ${item.quantity}/${item.product.moq}'
                                  : '${st.tr('ينقص', 'Short')} ${item.product.moq - item.quantity} (${item.quantity}/${item.product.moq})',
                              background: moqOk ? DfwColors.successSoft : DfwColors.dangerSoft,
                              foreground: moqOk ? DfwColors.onSuccessSoft : DfwColors.onDangerSoft,
                            ),
                            IconButton(
                              onPressed: () async {
                                await widget.api.removeFromCart(
                                  productId: item.product.id,
                                  variantId: item.variant?.id,
                                );
                                _reload();
                              },
                              icon: const Icon(Icons.delete_outline, color: DfwColors.muted, size: 20),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: DfwNetworkImage(url: item.product.bestImage, width: 64, height: 74, fit: BoxFit.contain),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.product.name(st.lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                                  if (item.variant != null)
                                    Text(item.variant!.label(st.lang), style: const TextStyle(fontSize: 12, color: DfwColors.muted)),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${item.subtotal.toStringAsFixed(0)} ${st.currencyLabel}',
                                    style: const TextStyle(color: DfwColors.deepCherry, fontWeight: FontWeight.w800, fontSize: 16),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                IconButton.outlined(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: item.quantity > 1
                                      ? () async {
                                          await widget.api.updateCartQty(
                                            productId: item.product.id,
                                            quantity: item.quantity - 1,
                                            variantId: item.variant?.id,
                                          );
                                          _reload();
                                        }
                                      : null,
                                  icon: const Icon(Icons.remove, size: 16),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                ),
                                IconButton.outlined(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () async {
                                    await widget.api.updateCartQty(
                                      productId: item.product.id,
                                      quantity: item.quantity + 1,
                                      variantId: item.variant?.id,
                                    );
                                    _reload();
                                  },
                                  icon: const Icon(Icons.add, size: 16),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _couponCtrl,
                          decoration: InputDecoration(
                            labelText: st.tr('كود الخصم التجاري', 'Promo / Coupon Code'),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: _applyCoupon,
                        child: Text(st.tr('تطبيق', 'Apply')),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(st.tr('إجمالي القطع', 'Total Pieces'), style: const TextStyle(color: DfwColors.muted)),
                          Text('$totalPieces ${st.tr('قطعة', 'pcs')}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                      if (_couponDiscount > 0) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(st.tr('خصم الكوبون', 'Coupon Discount'), style: const TextStyle(color: DfwColors.success)),
                            Text('-${_couponDiscount.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(color: DfwColors.success, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ],
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(st.tr('الإجمالي التقديري', 'Estimated Total'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          Text(
                            '${finalTotal.toStringAsFixed(0)} ${st.currencyLabel}',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: DfwColors.deepCherry),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: Text(st.tr('إتمام الطلب والدفع', 'Proceed to Checkout')),
                        onPressed: () => _openCheckoutSheet(items),
                      ),
                    ],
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
