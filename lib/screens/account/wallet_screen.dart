import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';

class WalletScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const WalletScreen({super.key, required this.state, required this.api});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  late Future<(List<WalletTxModel>, List<WalletTxModel>)> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(List<WalletTxModel>, List<WalletTxModel>)> _load() async {
    final res = await Future.wait([
      widget.api.getWalletHistory(),
      widget.api.getPointsHistory(),
    ]);
    return (res[0], res[1]);
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('المحفظة التجارية والنقاط', 'Wallet & Points'))),
      body: FutureBuilder<(List<WalletTxModel>, List<WalletTxModel>)>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) {
            return DfwErrorState(
              state: st,
              message: snap.error.toString(),
              onRetry: () {
                setState(() {
                  _future = _load();
                });
              },
            );
          }
          final (walletTx, pointsTx) = snap.data!;
          final balance = walletTx.isNotEmpty ? walletTx.first.balanceAfter : 0.0;
          final points = pointsTx.isNotEmpty ? pointsTx.first.balanceAfter.toInt() : 0;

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
                    Text(st.tr('الرصيد المتاح', 'Available Balance'), style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 6),
                    Text(
                      '${balance.toStringAsFixed(0)} ${st.currencyLabel}',
                      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    DfwPillBadge(
                      label: '${st.tr('نقاط الولاء:', 'Loyalty Points:')} $points',
                      background: Colors.white.withValues(alpha: 0.16),
                      foreground: Colors.white,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(st.tr('سجل معاملات المحفظة', 'Wallet Transactions'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              if (walletTx.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text(st.tr('لا توجد معاملات بعد', 'No wallet transactions yet'))),
                )
              else
                ...walletTx.map(
                  (tx) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: Icon(
                        tx.type == 'addition' ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                        color: tx.type == 'addition' ? DfwColors.success : DfwColors.danger,
                      ),
                      title: Text(tx.notes?.isNotEmpty == true ? tx.notes! : tx.typeLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(formatDfwDateTime(tx.createdAtFormatted, st.lang)),
                      trailing: Text(
                        '${tx.type == 'addition' ? '+' : '-'}${tx.amount.toStringAsFixed(0)} ${st.currencyLabel}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: tx.type == 'addition' ? DfwColors.success : DfwColors.danger,
                        ),
                      ),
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
