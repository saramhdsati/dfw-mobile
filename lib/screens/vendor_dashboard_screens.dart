import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/dfw_logo.dart';
import '../widgets/shared_widgets.dart';
import 'account_subscreens.dart';
import 'catalog_reader_screen.dart';
import 'product_detail_screen.dart';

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
      st.tr('منتجات المصنع', 'Factory Products'),
      st.tr('كتالوجات المصنع', 'Factory Lookbooks'),
      st.tr('العمليات والخطط', 'Operations & Plans'),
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
            tooltip: st.tr('فتح لوحة الويب (SSO)', 'Open Web Dashboard (SSO)'),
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
          _VendorProductsTab(state: st, api: widget.api, onOpenSso: _openWebSso),
          _VendorCatalogsTab(state: st, api: widget.api, onOpenSso: _openWebSso),
          _VendorOperationsTab(state: st, api: widget.api, onOpenSso: _openWebSso),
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
            icon: const Icon(Icons.checkroom_outlined),
            selectedIcon: const Icon(Icons.checkroom_rounded),
            label: st.tr('المنتجات', 'Products'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.auto_stories_outlined),
            selectedIcon: const Icon(Icons.auto_stories_rounded),
            label: st.tr('الكتالوجات', 'Lookbooks'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune_outlined),
            selectedIcon: const Icon(Icons.tune_rounded),
            label: st.tr('العمليات', 'Operations'),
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
  late Future<({VendorModel? vendor, List<ProductModel> products, List<CatalogSummaryModel> catalogs, List<NotificationItemModel> notifications})> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<({VendorModel? vendor, List<ProductModel> products, List<CatalogSummaryModel> catalogs, List<NotificationItemModel> notifications})> _load() async {
    final vid = widget.state.userVendorId;
    VendorModel? vendor;
    List<ProductModel> products = [];
    List<CatalogSummaryModel> catalogs = [];
    List<NotificationItemModel> notifications = [];

    if (vid != null && vid > 0) {
      try {
        vendor = await widget.api.getVendor(vid);
      } catch (_) {}
      try {
        products = await widget.api.getProducts(vendorId: vid);
      } catch (_) {}
      try {
        catalogs = await widget.api.getCatalogs(vendorId: vid);
      } catch (_) {}
    }
    try {
      notifications = await widget.api.getNotifications();
    } catch (_) {}

    return (
      vendor: vendor,
      products: products,
      catalogs: catalogs,
      notifications: notifications,
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final vendorMap = st.userVendor ?? const {};
    final isDemo = vendorMap['is_demo'] == true;
    final demoExpires = vendorMap['demo_expires_at']?.toString();

    return RefreshIndicator(
      onRefresh: () async => setState(() => _future = _load()),
      child: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data;
          final vendor = data?.vendor;
          final products = data?.products ?? [];
          final catalogs = data?.catalogs ?? [];
          final notifications = data?.notifications ?? [];
          final displayName = vendor?.name(st.lang).isNotEmpty == true
              ? vendor!.name(st.lang)
              : pickLocaleText(vendorMap['name'], st.lang);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Factory Header Card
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
                            url: vendor?.image ?? vendorMap['image']?.toString(),
                            width: 56,
                            height: 56,
                            fallbackIcon: Icons.factory_outlined,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName.isNotEmpty ? displayName : st.tr('صالة المصنع', 'Factory Showroom'),
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  DfwPillBadge(
                                    label: isDemo ? st.tr('نسخة تجريبية للمصنع', 'Demo Trial') : st.tr('مصنع نشط', 'Active Factory'),
                                    background: DfwColors.gold,
                                    foreground: DfwColors.ink,
                                  ),
                                  if (vendor != null)
                                    DfwPillBadge(
                                      label: '★ ${vendor.ratingAvg.toStringAsFixed(1)} (${vendor.ratingCount})',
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
                    if (isDemo && demoExpires != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        '${st.tr('تنتهي الفترة التجريبية في:', 'Trial expires:')} $demoExpires',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: DfwColors.deepCherry),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: Text(st.tr('فتح لوحة تحكم الويب الكاملة (SSO)', 'Open Full Web Dashboard (SSO)')),
                        onPressed: () => widget.onOpenSso(st.vendorPortalUrl),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Live KPI Cards (backed by existing public & auth APIs)
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  _KpiCard(
                    title: st.tr('الموديلات المعتمدة', 'Approved Products'),
                    value: '${products.length}',
                    icon: Icons.checkroom_outlined,
                    onTap: () => widget.onNavigateTab(1),
                  ),
                  _KpiCard(
                    title: st.tr('الكتالوجات المنشورة', 'Published Lookbooks'),
                    value: '${catalogs.length}',
                    icon: Icons.auto_stories_outlined,
                    onTap: () => widget.onNavigateTab(2),
                  ),
                  _KpiCard(
                    title: st.tr('الإشعارات غير المقروءة', 'Unread Alerts'),
                    value: '${notifications.where((n) => !n.isRead).length}',
                    icon: Icons.notifications_active_outlined,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => NotificationsScreen(state: st, api: widget.api)),
                    ),
                  ),
                  _KpiCard(
                    title: st.tr('حجم صالة 3D', '3D Showroom'),
                    value: (vendor?.showroomSize ?? 'standard').toUpperCase(),
                    icon: Icons.view_in_ar_outlined,
                    onTap: () => widget.onOpenSso(st.vendorPortalUrl),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Explicit API Gap Notice (so user sees what is live vs Web SSO)
              Card(
                color: DfwColors.primarySoft,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline, color: DfwColors.deepCherry),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          st.tr(
                            'الأرقام أعلاه محملة مباشرة من APIs الحالية. عمليات المصنع الداخلية (الطلبات، الأرباح والسحوبات، إضافة/تعديل المنتجات، AI Studio، الفروع) تعمل حالياً عبر الويب فقط ولا توجد لها نقاط /api/vendor/*، لذا تم ربطها مباشرة بـ SSO أدناه.',
                            'Live cards above use existing APIs. Internal vendor operations (vendor orders, earnings/withdrawals, product CRUD, AI Studio, branches) currently exist only as Web routes without /api/vendor/* endpoints, so quick actions below launch via signed Web SSO.',
                          ),
                          style: const TextStyle(color: DfwColors.onPrimarySoft, fontSize: 12, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),
              Text(
                st.tr('وحدات لوحة المصنع (Web SSO)', 'Factory Management Modules (SSO)'),
                style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _ModuleChip(icon: Icons.receipt_long_outlined, label: st.tr('طلبات المصنع', 'Vendor Orders'), onTap: () => widget.onOpenSso('${st.webBaseUrl}/vendor/orders')),
                  _ModuleChip(icon: Icons.add_box_outlined, label: st.tr('إدارة المنتجات', 'Manage Products'), onTap: () => widget.onOpenSso('${st.webBaseUrl}/vendor/products')),
                  _ModuleChip(icon: Icons.auto_awesome_outlined, label: 'AI Studio', onTap: () => widget.onOpenSso('${st.webBaseUrl}/vendor/ai-studio')),
                  _ModuleChip(icon: Icons.menu_book_outlined, label: 'Catalog Studio', onTap: () => widget.onOpenSso('${st.webBaseUrl}/vendor/catalog-studio')),
                  _ModuleChip(icon: Icons.payments_outlined, label: st.tr('الأرباح والسحوبات', 'Withdrawals'), onTap: () => widget.onOpenSso('${st.webBaseUrl}/vendor/withdrawals')),
                  _ModuleChip(icon: Icons.store_mall_directory_outlined, label: st.tr('الفروع والموظفين', 'Branches & Team'), onTap: () => widget.onOpenSso('${st.webBaseUrl}/vendor/branches')),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const _KpiCard({
    required this.title,
    required this.value,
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
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: DfwColors.deepCherry, size: 22),
                  const Icon(Icons.arrow_outward_rounded, size: 15, color: DfwColors.muted),
                ],
              ),
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: DfwColors.muted, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModuleChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ModuleChip({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18, color: DfwColors.deepCherry),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      onPressed: onTap,
    );
  }
}

class _VendorProductsTab extends StatelessWidget {
  final AppState state;
  final DfwApiClient api;
  final Future<void> Function([String? fallback]) onOpenSso;

  const _VendorProductsTab({required this.state, required this.api, required this.onOpenSso});

  @override
  Widget build(BuildContext context) {
    final vid = state.userVendorId;
    if (vid == null || vid <= 0) {
      return Center(child: Text(state.tr('لم يتم العثور على معرف المصنع', 'Factory ID unavailable')));
    }

    return FutureBuilder<List<ProductModel>>(
      future: api.getProducts(vendorId: vid),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) return DfwErrorState(state: state, message: snap.error.toString(), onRetry: () {});
        final list = snap.data ?? [];

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.icon(
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: Text(state.tr('إضافة أو تعديل المنتجات في لوحة الويب (SSO)', 'Add / Edit Products in Web Portal (SSO)')),
              onPressed: () => onOpenSso('${state.webBaseUrl}/vendor/products'),
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    state.tr('لا توجد منتجات منشورة ومعتمدة لهذا المصنع بعد.', 'No approved public products for this factory yet.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: DfwColors.muted),
                  ),
                ),
              )
            else
              ...list.map(
                (p) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: DfwNetworkImage(url: p.bestImage, width: 52, height: 52, fit: BoxFit.contain),
                    ),
                    title: Text(p.name(state.lang), style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('MOQ ${p.moq} · ${p.price?.toStringAsFixed(0) ?? '—'} ${state.currencyLabel}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ProductDetailScreen(state: state, api: api, product: p)),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _VendorCatalogsTab extends StatelessWidget {
  final AppState state;
  final DfwApiClient api;
  final Future<void> Function([String? fallback]) onOpenSso;

  const _VendorCatalogsTab({required this.state, required this.api, required this.onOpenSso});

  @override
  Widget build(BuildContext context) {
    final vid = state.userVendorId;
    if (vid == null || vid <= 0) {
      return Center(child: Text(state.tr('لم يتم العثور على معرف المصنع', 'Factory ID unavailable')));
    }

    return FutureBuilder<List<CatalogSummaryModel>>(
      future: api.getCatalogs(vendorId: vid),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) return DfwErrorState(state: state, message: snap.error.toString(), onRetry: () {});
        final list = snap.data ?? [];

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.icon(
              icon: const Icon(Icons.auto_stories_outlined, size: 18),
              label: Text(state.tr('فتح استوديو الكتالوجات (SSO)', 'Open Catalog Studio (SSO)')),
              onPressed: () => onOpenSso('${state.webBaseUrl}/vendor/catalog-studio'),
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    state.tr('لا توجد كتالوجات منشورة لهذا المصنع بعد.', 'No published lookbooks for this factory yet.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: DfwColors.muted),
                  ),
                ),
              )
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
                    subtitle: Text('${c.pagesCount} ${state.tr('صفحة', 'pages')} · ${c.season ?? ''}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => CatalogReaderScreen(state: state, api: api, summary: c)),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _VendorOperationsTab extends StatelessWidget {
  final AppState state;
  final DfwApiClient api;
  final Future<void> Function([String? fallback]) onOpenSso;

  const _VendorOperationsTab({required this.state, required this.api, required this.onOpenSso});

  @override
  Widget build(BuildContext context) {
    final st = state;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(st.tr('باقات اشتراك المصانع (من API)', 'Factory Subscription Plans (Live API)'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        FutureBuilder<List<PlanModel>>(
          future: api.getPlans(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
            final plans = snap.data ?? [];
            if (plans.isEmpty) return Text(st.tr('لا توجد باقات متاحة حالياً', 'No plans available'));
            return Column(
              children: plans.map((pl) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Row(
                      children: [
                        Expanded(child: Text(pl.name(st.lang), style: const TextStyle(fontWeight: FontWeight.w800))),
                        if (pl.isFeatured)
                          DfwPillBadge(label: st.tr('الأكثر طلباً', 'Popular')),
                      ],
                    ),
                    subtitle: Text('${pl.amount.toStringAsFixed(0)} ${pl.currency} / ${pl.durationDays} ${st.tr('يوم', 'days')} · ${st.tr('حد المنتجات:', 'Max products:')} ${pl.maxProductsCount}'),
                    trailing: TextButton(
                      onPressed: () => onOpenSso('${st.webBaseUrl}/vendor/plans'),
                      child: Text(st.tr('اشتراك', 'Subscribe')),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: DfwColors.deepCherry),
                title: Text(st.tr('تعديل بيانات الحساب', 'Edit Account Profile')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EditProfileScreen(state: st, api: api))),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.support_agent_outlined, color: DfwColors.deepCherry),
                title: Text(st.tr('تذاكر الدعم الفني', 'Support Tickets')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TicketsScreen(state: st, api: api))),
              ),
              const Divider(height: 1),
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
}
