import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';
import 'vendor_branches_screen.dart';
import 'vendor_order_detail_screen.dart';
import 'vendor_plans_screen.dart';
import 'vendor_reports_screen.dart';
import 'vendor_shared.dart';
import 'vendor_withdrawals_screen.dart';

class VendorOverviewTab extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final Future<void> Function([String? fallback]) onOpenSso;
  final void Function(int) onNavigateTab;

  const VendorOverviewTab({
    super.key,
    required this.state,
    required this.api,
    required this.onOpenSso,
    required this.onNavigateTab,
  });

  @override
  State<VendorOverviewTab> createState() => _VendorOverviewTabState();
}

class _VendorOverviewTabState extends State<VendorOverviewTab> {
  late Future<VendorDashboardModel> _future;
  late String _lastLang;

  @override
  void initState() {
    super.initState();
    _lastLang = widget.state.lang;
    widget.state.addListener(_onStateChanged);
    _future = widget.api.getVendorDashboard();
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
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
      _future = widget.api.getVendorDashboard();
    });
  }

  String _subscriptionLabel(VendorDashboardModel d, AppState st) {
    if (d.isDemo) return st.tr('تجربة مجانية نشطة', 'Demo Trial');
    final planName = d.activePlan?.name(st.lang) ?? '';
    if (planName.isNotEmpty) return planName;
    switch (d.subscriptionStatus.toLowerCase()) {
      case 'active':
        return st.tr('اشتراك نشط', 'Active Plan');
      case 'demo':
        return st.tr('تجربة مجانية نشطة', 'Demo Trial');
      case 'expired':
        return st.tr('اشتراك منتهي', 'Expired');
      default:
        return st.tr('بدون باقة', 'No Active Plan');
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final vendorMap = st.userVendor ?? const {};
    final vendorName = pickLocaleText(vendorMap['name'], st.lang);

    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: FutureBuilder<VendorDashboardModel>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            if (isTrialExpiredError(snap.error!)) {
              return TrialExpiredBanner(state: st, api: widget.api, message: snap.error.toString(), onSubscribed: _reload);
            }
            return ListView(
              children: [
                const SizedBox(height: 60),
                DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload),
              ],
            );
          }

          final d = snap.data!;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(colors: [Color(0xFF3E1820), Color(0xFF171516)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: DfwNetworkImage(url: vendorMap['image']?.toString(), width: 54, height: 54, fallbackIcon: Icons.factory_outlined),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(vendorName.isNotEmpty ? vendorName : st.tr('صالة المصنع', 'Factory Showroom'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  DfwPillBadge(label: _subscriptionLabel(d, st), background: DfwColors.gold, foreground: DfwColors.ink),
                                  if (d.branch != null) DfwPillBadge(label: d.branch!.name(st.lang), background: Colors.white.withValues(alpha: 0.16), foreground: Colors.white),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _heroMetric(st.tr('الرصيد المتاح', 'Wallet Balance'), '${d.walletBalance.toStringAsFixed(0)} ${st.currencyLabel}'),
                        _heroMetric(st.tr('صافي الشهر', 'Month Net'), '${d.monthNetEarnings.toStringAsFixed(0)} ${st.currencyLabel}'),
                        _heroMetric(st.tr('إجمالي السنة', 'Year Net'), '${d.yearNetEarnings.toStringAsFixed(0)} ${st.currencyLabel}'),
                      ],
                    ),
                    if (d.demoActive && d.demoExpiresAt != null) ...[
                      const SizedBox(height: 12),
                      Text('${st.tr('تنتهي التجربة المجانية في:', 'Trial ends:')} ${formatDfwDateTime(d.demoExpiresAt, st.lang)}', style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
                children: [
                  _KpiCard(title: st.tr('طلبات قيد الانتظار', 'Pending Orders'), value: '${d.pendingOrders}', subtitle: '${st.tr('اليوم:', 'Today:')} ${d.todayOrders}', icon: Icons.pending_actions_outlined, onTap: () => widget.onNavigateTab(1)),
                  _KpiCard(title: st.tr('المنتجات النشطة', 'Active Products'), value: '${d.activeProducts}/${d.totalProducts}', subtitle: '${st.tr('بانتظار الاعتماد:', 'Pending:')} ${d.pendingProducts}', icon: Icons.checkroom_outlined, onTap: () => widget.onNavigateTab(2)),
                  _KpiCard(title: st.tr('رصيد AI Studio', 'AI Credits'), value: '${d.aiRemainingCredits}', subtitle: '${st.tr('من أصل', 'of')} ${d.aiTotalCredits} (${st.tr('مراجعة:', 'Review:')} ${d.aiPendingReviewProducts})', icon: Icons.auto_awesome_outlined, onTap: () => widget.onOpenSso('${st.webBaseUrl}/vendor/ai-studio')),
                  _KpiCard(title: st.tr('الكتالوجات المنشورة', 'Published Catalogs'), value: '${d.catalogsPublished}/${d.catalogsTotal}', subtitle: '${st.tr('مراجعة:', 'Pending:')} ${d.catalogsPending}', icon: Icons.auto_stories_outlined, onTap: () => widget.onNavigateTab(3)),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(avatar: const Icon(Icons.payments_outlined, size: 17, color: DfwColors.deepCherry), label: Text('${st.tr('السحوبات', 'Withdrawals')} (${d.pendingWithdrawals})'), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorWithdrawalsScreen(state: st, api: widget.api)))),
                  ActionChip(avatar: const Icon(Icons.bar_chart_rounded, size: 17, color: DfwColors.deepCherry), label: Text(st.tr('التقارير والأرباح', 'Reports')), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorReportsScreen(state: st, api: widget.api)))),
                  ActionChip(avatar: const Icon(Icons.store_mall_directory_outlined, size: 17, color: DfwColors.deepCherry), label: Text(st.tr('الفروع', 'Branches')), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorBranchesScreen(state: st, api: widget.api)))),
                  ActionChip(avatar: const Icon(Icons.workspace_premium_outlined, size: 17, color: DfwColors.deepCherry), label: Text(st.tr('الباقات', 'Plans')), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorPlansScreen(state: st, api: widget.api)))),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(st.tr('أحدث طلبات المصنع', 'Recent Factory Orders'), style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                  TextButton(onPressed: () => widget.onNavigateTab(1), child: Text(st.tr('عرض الكل', 'See All'))),
                ],
              ),
              const SizedBox(height: 8),
              if (d.recentOrders.isEmpty)
                Card(child: Padding(padding: const EdgeInsets.all(20), child: Center(child: Text(st.tr('لا توجد طلبات حديثة حتى الآن', 'No recent orders yet'), style: const TextStyle(color: DfwColors.muted)))))
              else
                ...d.recentOrders.map(
                  (o) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: dfwStatusVisual(o.status, st).bg, child: Icon(dfwStatusVisual(o.status, st).icon, size: 18, color: dfwStatusVisual(o.status, st).fg)),
                      title: Text('#${o.orderNumber ?? o.id} · ${o.customerName ?? st.tr('مشتري', 'Buyer')}', style: const TextStyle(fontWeight: FontWeight.w800)),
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
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorOrderDetailScreen(state: st, api: widget.api, vendorOrderId: o.id))),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _heroMetric(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        const SizedBox(height: 2),
        Text(val, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _KpiCard({required this.title, required this.value, required this.subtitle, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Icon(icon, color: DfwColors.deepCherry, size: 20), const Icon(Icons.arrow_outward_rounded, size: 14, color: DfwColors.muted)]),
              Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: DfwColors.muted)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
