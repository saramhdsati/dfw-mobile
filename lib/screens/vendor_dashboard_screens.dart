import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/dfw_logo.dart';
import '../widgets/shared_widgets.dart';
import 'account_subscreens.dart';
import 'catalog_reader_screen.dart';
import 'vendor_subscreens.dart';

class VendorShell extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const VendorShell({
    super.key,
    required this.state,
    required this.api,
  });

  @override
  State<VendorShell> createState() => _VendorShellState();
}

class _VendorShellState extends State<VendorShell> {
  int _tab = 0;
  bool _openingSso = false;

  @override
  void initState() {
    super.initState();
    _syncNotifications();
  }

  Future<void> _syncNotifications() async {
    try {
      await widget.api.getNotifications();
    } catch (_) {}
  }

  Future<void> _openWebSso([String? fallbackUrl]) async {
    setState(() => _openingSso = true);
    try {
      final url = await widget.api.getVendorSsoUrl();
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (fallbackUrl != null) {
        await launchUrl(Uri.parse(fallbackUrl), mode: LaunchMode.externalApplication);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _openingSso = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final vendorMap = st.userVendor ?? const {};
    final vendorName = pickLocaleText(vendorMap['name'], st.lang);

    final titles = [
      st.tr('لوحة تحكم المصنع', 'Factory Dashboard'),
      st.tr('طلبات المصنع', 'Vendor Orders'),
      st.tr('منتجات المصنع', 'Factory Products'),
      st.tr('الاستفسارات والكتالوجات', 'RFQs & Lookbooks'),
      st.tr('إدارة المصنع', 'Factory Settings'),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const DfwMonogramBadge(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titles[_tab], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  Text(
                    vendorName.isNotEmpty ? vendorName : (st.user?['name']?.toString() ?? 'Factory'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: DfwColors.deepCherry, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: st.tr('فتح لوحة الويب (SSO)', 'Open Web Portal (SSO)'),
            icon: _openingSso
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.open_in_new_rounded),
            onPressed: _openingSso ? null : () => _openWebSso(st.vendorPortalUrl),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: st.tr('الإشعارات', 'Notifications'),
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => NotificationsScreen(state: st, api: widget.api)),
                ),
              ),
              if (st.unreadNotifications > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: DfwColors.deepCherry,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${st.unreadNotifications}',
                      style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          _VendorOverviewTab(state: st, api: widget.api, onOpenSso: _openWebSso, onNavigateTab: (i) => setState(() => _tab = i)),
          _VendorOrdersTab(state: st, api: widget.api),
          _VendorProductsTab(state: st, api: widget.api),
          _VendorRfqAndCatalogsTab(state: st, api: widget.api, onOpenSso: _openWebSso),
          _VendorMoreTab(state: st, api: widget.api, onOpenSso: _openWebSso),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard_rounded),
            label: st.tr('اللوحة', 'Dashboard'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: st.tr('الطلبات', 'Orders'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.checkroom_outlined),
            selectedIcon: const Icon(Icons.checkroom_rounded),
            label: st.tr('المنتجات', 'Products'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.auto_stories_outlined),
            selectedIcon: const Icon(Icons.auto_stories_rounded),
            label: st.tr('الكتالوجات', 'RFQs'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune_outlined),
            selectedIcon: const Icon(Icons.tune_rounded),
            label: st.tr('المصنع', 'Factory'),
          ),
        ],
      ),
    );
  }
}

class _VendorOverviewTab extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final Future<void> Function([String? fallback]) onOpenSso;
  final void Function(int) onNavigateTab;

  const _VendorOverviewTab({
    required this.state,
    required this.api,
    required this.onOpenSso,
    required this.onNavigateTab,
  });

  @override
  State<_VendorOverviewTab> createState() => _VendorOverviewTabState();
}

class _VendorOverviewTabState extends State<_VendorOverviewTab> {
  late Future<VendorDashboardModel> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getVendorDashboard();
  }

  void _reload() {
    setState(() {
      _future = widget.api.getVendorDashboard();
    });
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
              // Factory Hero Summary Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3E1820), Color(0xFF171516)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: DfwNetworkImage(
                            url: vendorMap['image']?.toString(),
                            width: 54,
                            height: 54,
                            fallbackIcon: Icons.factory_outlined,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                vendorName.isNotEmpty ? vendorName : st.tr('صالة المصنع', 'Factory Showroom'),
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  DfwPillBadge(
                                    label: d.isDemo
                                        ? st.tr('تجربة مجانية نشطة', 'Demo Trial')
                                        : (d.activePlan?.name(st.lang) ?? d.subscriptionStatus),
                                    background: DfwColors.gold,
                                    foreground: DfwColors.ink,
                                  ),
                                  if (d.branch != null)
                                    DfwPillBadge(
                                      label: d.branch!.name(st.lang),
                                      background: Colors.white.withValues(alpha: 0.16),
                                      foreground: Colors.white,
                                    ),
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
                      Text(
                        '${st.tr('تنتهي التجربة المجانية في:', 'Trial ends:')} ${d.demoExpiresAt!.split('T').first}',
                        style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // KPI Grid
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
                children: [
                  _KpiCard(
                    title: st.tr('طلبات قيد الانتظار', 'Pending Orders'),
                    value: '${d.pendingOrders}',
                    subtitle: '${st.tr('اليوم:', 'Today:')} ${d.todayOrders}',
                    icon: Icons.pending_actions_outlined,
                    onTap: () => widget.onNavigateTab(1),
                  ),
                  _KpiCard(
                    title: st.tr('المنتجات النشطة', 'Active Products'),
                    value: '${d.activeProducts}/${d.totalProducts}',
                    subtitle: '${st.tr('بانتظار الاعتماد:', 'Pending:')} ${d.pendingProducts}',
                    icon: Icons.checkroom_outlined,
                    onTap: () => widget.onNavigateTab(2),
                  ),
                  _KpiCard(
                    title: st.tr('رصيد AI Studio', 'AI Credits'),
                    value: '${d.aiRemainingCredits}',
                    subtitle: '${st.tr('من أصل', 'of')} ${d.aiTotalCredits} (${st.tr('مراجعة:', 'Review:')} ${d.aiPendingReviewProducts})',
                    icon: Icons.auto_awesome_outlined,
                    onTap: () => widget.onOpenSso('${st.webBaseUrl}/vendor/ai-studio'),
                  ),
                  _KpiCard(
                    title: st.tr('الكتالوجات المنشورة', 'Published Catalogs'),
                    value: '${d.catalogsPublished}/${d.catalogsTotal}',
                    subtitle: '${st.tr('مراجعة:', 'Pending:')} ${d.catalogsPending}',
                    icon: Icons.auto_stories_outlined,
                    onTap: () => widget.onNavigateTab(3),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Quick Actions
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.payments_outlined, size: 17, color: DfwColors.deepCherry),
                    label: Text('${st.tr('السحوبات', 'Withdrawals')} (${d.pendingWithdrawals})'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => VendorWithdrawalsScreen(state: st, api: widget.api)),
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.bar_chart_rounded, size: 17, color: DfwColors.deepCherry),
                    label: Text(st.tr('التقارير والأرباح', 'Reports')),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => VendorReportsScreen(state: st, api: widget.api)),
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.store_mall_directory_outlined, size: 17, color: DfwColors.deepCherry),
                    label: Text(st.tr('الفروع', 'Branches')),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => VendorBranchesScreen(state: st, api: widget.api)),
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.workspace_premium_outlined, size: 17, color: DfwColors.deepCherry),
                    label: Text(st.tr('الباقات', 'Plans')),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => VendorPlansScreen(state: st, api: widget.api)),
                    ),
                  ),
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
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(child: Text(st.tr('لا توجد طلبات حديثة حتى الآن', 'No recent orders yet'), style: const TextStyle(color: DfwColors.muted))),
                  ),
                )
              else
                ...d.recentOrders.map(
                  (o) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text('#${o.orderNumber ?? o.id} · ${o.customerName ?? st.tr('مشتري', 'Buyer')}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${o.itemsCount} ${st.tr('أصناف', 'items')} · ${o.paymentStatus ?? ''}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${o.total.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(color: DfwColors.deepCherry, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 3),
                          Text(o.status, style: const TextStyle(fontSize: 11, color: DfwColors.muted, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => VendorOrderDetailScreen(state: st, api: widget.api, vendorOrderId: o.id),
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

  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: DfwColors.deepCherry, size: 20),
                  const Icon(Icons.arrow_outward_rounded, size: 14, color: DfwColors.muted),
                ],
              ),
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

class _VendorOrdersTab extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const _VendorOrdersTab({required this.state, required this.api});

  @override
  State<_VendorOrdersTab> createState() => _VendorOrdersTabState();
}

class _VendorOrdersTabState extends State<_VendorOrdersTab> {
  String _status = '';
  final _searchCtrl = TextEditingController();
  late Future<List<VendorOrderModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getVendorOrders();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = widget.api.getVendorOrders(search: _searchCtrl.text.trim(), status: _status);
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final statuses = [
      ('', st.tr('الكل', 'All')),
      ('pending', dfwStatusVisual('pending', st).label),
      ('processing', dfwStatusVisual('processing', st).label),
      ('ready_for_pickup', dfwStatusVisual('ready_for_pickup', st).label),
      ('shipped', dfwStatusVisual('shipped', st).label),
      ('delivered', dfwStatusVisual('delivered', st).label),
      ('cancelled', dfwStatusVisual('cancelled', st).label),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            controller: _searchCtrl,
            onSubmitted: (_) => _reload(),
            decoration: InputDecoration(
              hintText: st.tr('بحث برقم الطلب أو اسم المشتري...', 'Search orders...'),
              prefixIcon: const Icon(Icons.search),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            children: statuses
                .map(
                  (s) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(s.$2),
                      selected: _status == s.$1,
                      onSelected: (_) {
                        _status = s.$1;
                        _reload();
                      },
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: FutureBuilder<List<VendorOrderModel>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (snap.hasError) {
                  if (isTrialExpiredError(snap.error!)) {
                    return TrialExpiredBanner(state: st, api: widget.api, message: snap.error.toString(), onSubscribed: _reload);
                  }
                  return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
                }
                final list = snap.data ?? [];
                if (list.isEmpty) return Center(child: Text(st.tr('لا توجد طلبات مطابقة', 'No orders found')));
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final o = list[i];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: dfwStatusVisual(o.status, st).bg,
                          child: Icon(dfwStatusVisual(o.status, st).icon, size: 18, color: dfwStatusVisual(o.status, st).fg),
                        ),
                        title: Text('#${o.orderNumber ?? o.id} · ${o.customerName ?? st.tr('عميل', 'Buyer')}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(
                          [
                            '${o.itemsCount} ${st.tr('أصناف', 'items')}',
                            if (o.paymentStatus != null && o.paymentStatus!.isNotEmpty)
                              dfwStatusVisual(o.paymentStatus!, st).label,
                            if (o.createdAt != null && o.createdAt!.isNotEmpty)
                              formatDfwDateTime(o.createdAt, st.lang),
                          ].join(' · '),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${o.total.toStringAsFixed(0)} ${st.currencyLabel}', style: const TextStyle(color: DfwColors.deepCherry, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            DfwStatusBadge(status: o.status, state: st, showIcon: false),
                          ],
                        ),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => VendorOrderDetailScreen(state: st, api: widget.api, vendorOrderId: o.id)),
                          );
                          _reload();
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _VendorProductsTab extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const _VendorProductsTab({required this.state, required this.api});

  @override
  State<_VendorProductsTab> createState() => _VendorProductsTabState();
}

class _VendorProductsTabState extends State<_VendorProductsTab> {
  final _searchCtrl = TextEditingController();
  String _approval = '';
  late Future<List<ProductModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getVendorProducts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = widget.api.getVendorProducts(search: _searchCtrl.text.trim(), approvalStatus: _approval);
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => VendorProductFormScreen(state: st, api: widget.api)),
          );
          if (created == true) _reload();
        },
        icon: const Icon(Icons.add),
        label: Text(st.tr('إضافة موديل', 'Add Product')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _reload(),
              decoration: InputDecoration(
                hintText: st.tr('بحث بالاسم أو SKU...', 'Search products or SKU...'),
                prefixIcon: const Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                ('', st.tr('الكل', 'All')),
                ('approved', st.tr('معتمد', 'Approved')),
                ('pending', st.tr('قيد المراجعة / مسودة', 'Pending / Draft')),
              ]
                  .map(
                    (f) => Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(f.$2),
                        selected: _approval == f.$1,
                        onSelected: (_) {
                          _approval = f.$1;
                          _reload();
                        },
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _reload(),
              child: FutureBuilder<List<ProductModel>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (snap.hasError) {
                    if (isTrialExpiredError(snap.error!)) {
                      return TrialExpiredBanner(state: st, api: widget.api, message: snap.error.toString(), onSubscribed: _reload);
                    }
                    return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
                  }
                  final list = snap.data ?? [];
                  if (list.isEmpty) return Center(child: Text(st.tr('لا توجد منتجات حتى الآن', 'No products yet')));
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.64,
                    ),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final p = list[i];
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => VendorProductDetailScreen(
                                  state: st,
                                  api: widget.api,
                                  product: p,
                                ),
                              ),
                            );
                            _reload();
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Stack(
                                  children: [
                                    Container(
                                      width: double.infinity,
                                      color: Colors.white,
                                      padding: const EdgeInsets.all(10),
                                      child: DfwNetworkImage(url: p.bestImage, fit: BoxFit.contain),
                                    ),
                                    PositionedDirectional(
                                      top: 8,
                                      start: 8,
                                      child: DfwStatusBadge(
                                        status: p.isActive ? 'approved' : 'closed',
                                        state: st,
                                        showIcon: false,
                                      ),
                                    ),
                                    PositionedDirectional(
                                      top: 4,
                                      end: 4,
                                      child: Material(
                                        color: Colors.white.withValues(alpha: 0.9),
                                        shape: const CircleBorder(),
                                        child: IconButton(
                                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                          padding: EdgeInsets.zero,
                                          tooltip: st.tr('تعديل', 'Edit'),
                                          icon: const Icon(Icons.edit_outlined, size: 17, color: DfwColors.ink),
                                          onPressed: () async {
                                            final saved = await Navigator.of(context).push<bool>(
                                              MaterialPageRoute(
                                                builder: (_) => VendorProductFormScreen(
                                                  state: st,
                                                  api: widget.api,
                                                  existing: p,
                                                ),
                                              ),
                                            );
                                            if (saved == true) _reload();
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name(st.lang),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        DfwPillBadge(
                                          label: 'MOQ ${p.moq}',
                                          background: DfwColors.surfaceSoft,
                                          foreground: DfwColors.ink,
                                        ),
                                        if (p.sku != null && p.sku!.isNotEmpty) ...[
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              p.sku!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontSize: 10, color: DfwColors.muted),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${p.price?.toStringAsFixed(0) ?? '—'} ${st.currencyLabel}',
                                          style: const TextStyle(
                                            color: DfwColors.deepCherry,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 14,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () async {
                                            try {
                                              await widget.api.toggleVendorProductActive(p.id);
                                              _reload();
                                            } catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text(e.toString())),
                                                );
                                              }
                                            }
                                          },
                                          child: Icon(
                                            Icons.power_settings_new_rounded,
                                            size: 18,
                                            color: p.isActive ? DfwColors.success : DfwColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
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

class _VendorRfqAndCatalogsTab extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final Future<void> Function([String? fallback]) onOpenSso;

  const _VendorRfqAndCatalogsTab({required this.state, required this.api, required this.onOpenSso});

  @override
  State<_VendorRfqAndCatalogsTab> createState() => _VendorRfqAndCatalogsTabState();
}

class _VendorRfqAndCatalogsTabState extends State<_VendorRfqAndCatalogsTab> {
  int _section = 0; // 0 = RFQs, 1 = Catalogs
  Future<List<VendorInquiryModel>>? _rfqFuture;
  Future<List<VendorCatalogItemModel>>? _catFuture;

  @override
  void initState() {
    super.initState();
    _rfqFuture = widget.api.getVendorInquiries();
  }

  void _reloadRfqs() {
    setState(() {
      _rfqFuture = widget.api.getVendorInquiries();
    });
  }

  void _reloadCats() {
    setState(() {
      _catFuture = widget.api.getVendorCatalogs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 0, label: Text(st.tr('صندوق عروض الأسعار (RFQ)', 'RFQ Inbox'))),
              ButtonSegment(value: 1, label: Text(st.tr('الكتالوجات', 'Catalogs'))),
            ],
            selected: {_section},
            onSelectionChanged: (s) {
              setState(() {
                _section = s.first;
                if (_section == 1 && _catFuture == null) {
                  _catFuture = widget.api.getVendorCatalogs();
                }
              });
            },
          ),
        ),
        Expanded(
          child: _section == 0 ? _buildRfqs(st) : _buildCatalogs(st),
        ),
      ],
    );
  }

  Widget _buildRfqs(AppState st) {
    return RefreshIndicator(
      onRefresh: () async => _reloadRfqs(),
      child: FutureBuilder<List<VendorInquiryModel>>(
        future: _rfqFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) {
            if (isTrialExpiredError(snap.error!)) {
              return TrialExpiredBanner(state: st, api: widget.api, message: snap.error.toString(), onSubscribed: _reloadRfqs);
            }
            return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reloadRfqs);
          }
          final list = snap.data ?? [];
          if (list.isEmpty) return Center(child: Text(st.tr('لا توجد استفسارات أو طلبات RFQ', 'No inquiries yet')));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final inq = list[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(inq.subject, style: const TextStyle(fontWeight: FontWeight.w800))),
                          DfwStatusBadge(status: inq.status, state: st),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('${inq.name} · ${inq.company ?? inq.email}', style: const TextStyle(fontSize: 12, color: DfwColors.muted)),
                      const SizedBox(height: 6),
                      Text(inq.message, style: const TextStyle(fontSize: 13)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: ['contacted', 'quoted', 'closed'].map((s) {
                          return ActionChip(
                            label: Text(dfwStatusVisual(s, st).label),
                            onPressed: () async {
                              try {
                                await widget.api.updateVendorInquiryStatus(inq.id, s);
                                _reloadRfqs();
                              } catch (e) {
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                              }
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildCatalogs(AppState st) {
    return RefreshIndicator(
      onRefresh: () async => _reloadCats(),
      child: FutureBuilder<List<VendorCatalogItemModel>>(
        future: _catFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) {
            if (isTrialExpiredError(snap.error!)) {
              return TrialExpiredBanner(state: st, api: widget.api, message: snap.error.toString(), onSubscribed: _reloadCats);
            }
            return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reloadCats);
          }
          final list = snap.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.auto_stories_outlined, size: 18),
                label: Text(st.tr('فتح استوديو الكتالوجات الكامل (SSO)', 'Open Catalog Studio (SSO)')),
                onPressed: () => widget.onOpenSso('${st.webBaseUrl}/vendor/catalog-studio'),
              ),
              const SizedBox(height: 14),
              if (list.isEmpty)
                Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(st.tr('لا توجد كتالوجات مصممة بعد', 'No catalogs yet'))))
              else
                ...list.map(
                  (c) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: DfwNetworkImage(url: c.coverUrl, width: 52, height: 60, fallbackIcon: Icons.book_outlined),
                      ),
                      title: Text(c.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            Text('${c.pagesCount} ${st.tr('صفحة', 'pages')}'),
                            const SizedBox(width: 8),
                            DfwStatusBadge(status: c.status, state: st, showIcon: false),
                          ],
                        ),
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          try {
                            if (c.status == 'published' || c.status == 'pending_approval') {
                              await widget.api.unpublishVendorCatalog(c.id);
                            } else {
                              await widget.api.publishVendorCatalog(c.id);
                            }
                            _reloadCats();
                          } catch (e) {
                            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                        child: Text(
                          c.status == 'published' || c.status == 'pending_approval'
                              ? st.tr('سحب', 'Unpublish')
                              : st.tr('نشر', 'Publish'),
                        ),
                      ),
                      onTap: c.shareToken != null && c.shareToken!.isNotEmpty
                          ? () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CatalogReaderScreen(
                                    state: st,
                                    api: widget.api,
                                    summary: CatalogSummaryModel(
                                      id: c.id,
                                      title: c.title,
                                      shareToken: c.shareToken!,
                                      pagesCount: c.pagesCount,
                                      coverUrl: c.coverUrl,
                                      vendorId: st.userVendorId ?? 0,
                                    ),
                                  ),
                                ),
                              )
                          : null,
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

class _VendorMoreTab extends StatelessWidget {
  final AppState state;
  final DfwApiClient api;
  final Future<void> Function([String? fallback]) onOpenSso;

  const _VendorMoreTab({required this.state, required this.api, required this.onOpenSso});

  @override
  Widget build(BuildContext context) {
    final st = state;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              _tile(
                icon: Icons.factory_outlined,
                title: st.tr('ملف المصنع والوصف', 'Factory Profile'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorProfileEditScreen(state: st, api: api))),
              ),
              const Divider(height: 1),
              _tile(
                icon: Icons.payments_outlined,
                title: st.tr('الأرباح وطلبات السحب', 'Withdrawals & Balance'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorWithdrawalsScreen(state: st, api: api))),
              ),
              const Divider(height: 1),
              _tile(
                icon: Icons.bar_chart_rounded,
                title: st.tr('التقارير المالية والأداء', 'Reports & Analytics'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorReportsScreen(state: st, api: api))),
              ),
              const Divider(height: 1),
              _tile(
                icon: Icons.store_mall_directory_outlined,
                title: st.tr('فروع المصنع', 'Factory Branches'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorBranchesScreen(state: st, api: api))),
              ),
              const Divider(height: 1),
              _tile(
                icon: Icons.workspace_premium_outlined,
                title: st.tr('باقات الاشتراك', 'Subscriptions & Plans'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorPlansScreen(state: st, api: api))),
              ),
              const Divider(height: 1),
              _tile(
                icon: Icons.support_agent_outlined,
                title: st.tr('تذاكر الدعم الفني', 'Support Tickets'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TicketsScreen(state: st, api: api))),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(st.tr('اللغة', 'Language')),
                trailing: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'ar', label: Text('عربي')),
                    ButtonSegment(value: 'en', label: Text('EN')),
                  ],
                  selected: {st.lang},
                  onSelectionChanged: (s) => st.setLang(s.first),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: Text(st.tr('الوضع الداكن', 'Dark Mode')),
                value: st.isDark,
                onChanged: st.setDarkMode,
              ),
              const Divider(height: 1),
              _tile(
                icon: Icons.info_outline,
                title: st.tr('عن منصة DFW والدعم', 'About DFW & Support'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => InfoPagesScreen(state: st, api: api, showPolicies: false)),
                ),
              ),
              const Divider(height: 1),
              _tile(
                icon: Icons.privacy_tip_outlined,
                title: st.tr('سياسة الخصوصية والشروط', 'Privacy & Policies'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => InfoPagesScreen(state: st, api: api, showPolicies: true)),
                ),
              ),
              const Divider(height: 1),
              _tile(
                icon: Icons.open_in_new,
                title: st.tr('فتح لوحة الويب (AI Studio / 3D)', 'Open Web Portal (SSO)'),
                onTap: () => onOpenSso(st.vendorPortalUrl),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: DfwColors.danger,
            side: const BorderSide(color: DfwColors.danger),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          icon: const Icon(Icons.logout_rounded),
          label: Text(st.tr('تسجيل الخروج', 'Sign Out')),
          onPressed: api.logout,
        ),
      ],
    );
  }

  Widget _tile({required IconData icon, required String title, required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, color: DfwColors.deepCherry),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      trailing: const Icon(Icons.chevron_right_rounded, color: DfwColors.muted),
      onTap: onTap,
    );
  }
}
