import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/dfw_logo.dart';
import '../account_subscreens.dart';
import 'vendor_more_tab.dart';
import 'vendor_orders_tab.dart';
import 'vendor_overview_tab.dart';
import 'vendor_products_tab.dart';
import 'vendor_rfq_catalogs_tab.dart';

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
    return AnimatedBuilder(
      animation: st,
      builder: (context, _) {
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
                        decoration: BoxDecoration(color: DfwColors.deepCherry, borderRadius: BorderRadius.circular(999)),
                        child: Text('${st.unreadNotifications}', style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800)),
                      ),
                    ),
                ],
              ),
            ],
          ),
          body: IndexedStack(
            index: _tab,
            children: [
              VendorOverviewTab(state: st, api: widget.api, onOpenSso: _openWebSso, onNavigateTab: (i) => setState(() => _tab = i)),
              VendorOrdersTab(state: st, api: widget.api),
              VendorProductsTab(state: st, api: widget.api),
              VendorRfqAndCatalogsTab(state: st, api: widget.api, onOpenSso: _openWebSso),
              VendorMoreTab(state: st, api: widget.api, onOpenSso: _openWebSso),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(icon: const Icon(Icons.dashboard_outlined), selectedIcon: const Icon(Icons.dashboard_rounded), label: st.tr('اللوحة', 'Dashboard')),
              NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), selectedIcon: const Icon(Icons.receipt_long_rounded), label: st.tr('الطلبات', 'Orders')),
              NavigationDestination(icon: const Icon(Icons.checkroom_outlined), selectedIcon: const Icon(Icons.checkroom_rounded), label: st.tr('المنتجات', 'Products')),
              NavigationDestination(icon: const Icon(Icons.auto_stories_outlined), selectedIcon: const Icon(Icons.auto_stories_rounded), label: st.tr('الكتالوجات', 'RFQs')),
              NavigationDestination(icon: const Icon(Icons.tune_outlined), selectedIcon: const Icon(Icons.tune_rounded), label: st.tr('المصنع', 'Factory')),
            ],
          ),
        );
      },
    );
  }
}
