import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';
import 'vendor_shared.dart';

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
                          if (w.createdAt != null && w.createdAt!.isNotEmpty) formatDfwDateTime(w.createdAt, st.lang),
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
