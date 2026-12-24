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

  void _reload() => setState(() => _future = widget.api.getVendorOrder(widget.vendorOrderId));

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
      appBar: AppBar(title: Text('${st.tr('تفاصيل طلب المصنع', 'Vendor Order')} #${widget.vendorOrderId}')),
      body: FutureBuilder<VendorOrderModel>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError || !snap.hasData) {
            return DfwErrorState(state: st, message: snap.error?.toString() ?? 'Error', onRetry: _reload);
          }
          final o = snap.data!;
          final nextStatuses = _allowedNextStatuses(o.status);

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
                          Text(
                            '#${o.orderNumber ?? o.id}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          DfwPillBadge(label: o.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${st.tr('الدفع:', 'Payment:')} ${o.paymentStatus ?? '—'} (${o.paymentMethod ?? '—'})',
                        style: const TextStyle(color: DfwColors.muted),
                      ),
                      if (o.branch != null) ...[
                        const SizedBox(height: 4),
                        Text('${st.tr('الفرع:', 'Branch:')} ${o.branch!.name(st.lang)}'),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (o.customerName != null || o.address != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(st.tr('بيانات المشتري والتوصيل', 'Buyer & Shipping'), style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        if (o.customerName != null) Text('${st.tr('المشتري:', 'Buyer:')} ${o.customerName}'),
                        if (o.customerPhone != null) Text('${st.tr('الجوال:', 'Phone:')} ${o.customerPhone}'),
                        if (o.customerEmail != null) Text('${st.tr('البريد:', 'Email:')} ${o.customerEmail}'),
                        if (o.address != null) Text('${st.tr('العنوان:', 'Address:')} ${o.address!.address}'),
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
                      Text('${st.tr('الأصناف', 'Items')} (${o.items.length})', style: const TextStyle(fontWeight: FontWeight.w800)),
                      const Divider(height: 18),
                      ...o.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: DfwNetworkImage(url: item.product?.bestImage, width: 44, height: 44, fit: BoxFit.contain),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.product?.name(st.lang) ?? 'Product #${item.productId}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                    Text('${item.quantity} × ${item.price.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(fontSize: 12, color: DfwColors.muted)),
                                  ],
                                ),
                              ),
                              Text('${item.total.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(st.tr('الإجمالي', 'Total'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          Text('${o.total.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: DfwColors.deepCherry)),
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
                    final isCancel = s == 'cancelled';
                    return isCancel
                        ? OutlinedButton(
                            style: OutlinedButton.styleFrom(foregroundColor: DfwColors.danger, side: const BorderSide(color: DfwColors.danger)),
                            onPressed: _updating ? null : () => _updateStatus(s),
                            child: Text(s),
                          )
                        : FilledButton(
                            onPressed: _updating ? null : () => _updateStatus(s),
                            child: Text(s),
                          );
                  }).toList(),
                ),
              ],
            ],
          );
        },
      ),
    );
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
  late final TextEditingController _nameEnCtrl;
  late final TextEditingController _nameArCtrl;
  late final TextEditingController _descEnCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _moqCtrl;
  bool _isActive = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _nameEnCtrl = TextEditingController(text: p != null ? pickLocaleText(p.rawName, 'en') : '');
    _nameArCtrl = TextEditingController(text: p != null ? pickLocaleText(p.rawName, 'ar') : '');
    _descEnCtrl = TextEditingController(text: p != null ? pickLocaleText(p.rawDesc, 'en') : '');
    _skuCtrl = TextEditingController(text: p?.sku ?? '');
    _priceCtrl = TextEditingController(text: p?.price?.toStringAsFixed(0) ?? '');
    _moqCtrl = TextEditingController(text: (p?.moq ?? 10).toString());
  }

  @override
  void dispose() {
    _nameEnCtrl.dispose();
    _nameArCtrl.dispose();
    _descEnCtrl.dispose();
    _skuCtrl.dispose();
    _priceCtrl.dispose();
    _moqCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    final moq = int.tryParse(_moqCtrl.text.trim()) ?? 1;
    if (_nameEnCtrl.text.trim().isEmpty || price <= 0) {
      setState(() => _error = widget.state.tr('يرجى إدخال الاسم وسعر صحيح', 'Please enter product name and valid price'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.existing == null) {
        await widget.api.createVendorProduct(
          nameEn: _nameEnCtrl.text.trim(),
          nameAr: _nameArCtrl.text.trim(),
          descriptionEn: _descEnCtrl.text.trim(),
          sku: _skuCtrl.text.trim(),
          price: price,
          moq: moq,
          isActive: _isActive,
        );
      } else {
        await widget.api.updateVendorProduct(
          widget.existing!.id,
          nameEn: _nameEnCtrl.text.trim(),
          nameAr: _nameArCtrl.text.trim(),
          descriptionEn: _descEnCtrl.text.trim(),
          sku: _skuCtrl.text.trim(),
          price: price,
          moq: moq,
          isActive: _isActive,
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
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? st.tr('إضافة موديل جديد', 'Add Product') : st.tr('تعديل الموديل', 'Edit Product')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: DfwColors.dangerSoft, borderRadius: BorderRadius.circular(10)),
                      child: Text(_error!, style: const TextStyle(color: DfwColors.onDangerSoft, fontSize: 12.5)),
                    ),
                  TextField(controller: _nameEnCtrl, decoration: InputDecoration(labelText: st.tr('اسم الموديل (EN) *', 'Product Name (EN) *'))),
                  const SizedBox(height: 10),
                  TextField(controller: _nameArCtrl, decoration: InputDecoration(labelText: st.tr('اسم الموديل (AR)', 'Product Name (AR)'))),
                  const SizedBox(height: 10),
                  TextField(controller: _skuCtrl, decoration: InputDecoration(labelText: 'SKU')),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: '${st.tr('سعر الجملة', 'Price')} *'),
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
                  TextField(controller: _descEnCtrl, maxLines: 3, decoration: InputDecoration(labelText: st.tr('المواصفات', 'Description'))),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(st.tr('نشط', 'Active')),
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? st.tr('جارٍ الحفظ...', 'Saving...') : st.tr('حفظ الموديل', 'Save Product')),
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

  void _reload() => setState(() => _future = widget.api.getVendorWithdrawals());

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
                      subtitle: Text('${w.method ?? '—'} · ${w.notes ?? ''}'),
                      trailing: DfwPillBadge(label: w.status),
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

  void _reload() => setState(() => _future = widget.api.getVendorBranches());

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

  void _reload() => setState(() => _future = widget.api.getVendorReportSummary(preset: _preset));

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

  void _reload() => setState(() => _future = _load());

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
