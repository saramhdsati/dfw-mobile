import 'package:material_ui/material_ui.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/dfw_logo.dart';
import 'account_screen.dart';
import 'account_subscreens.dart';
import 'cart_screen.dart';
import 'catalogs_screen.dart';
import 'factories_screen.dart';
import 'home_screen.dart';

class BuyerShell extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final VoidCallback onRequireAuth;

  const BuyerShell({
    super.key,
    required this.state,
    required this.api,
    required this.onRequireAuth,
  });

  @override
  State<BuyerShell> createState() => _BuyerShellState();
}

class _BuyerShellState extends State<BuyerShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _syncCounters();
  }

  Future<void> _syncCounters() async {
    if (!widget.state.isLoggedIn) return;
    try {
      await Future.wait([
        widget.api.getCart(),
        widget.api.getNotifications(),
      ]);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    final titles = [
      st.tr('عالم الأزياء الرقمي', 'Digital Fashion World'),
      st.tr('المصانع المعتمدة', 'Verified Factories'),
      st.tr('الكتالوجات الرقمية', 'Digital Lookbooks'),
      st.tr('سلة الجملة (RFQ)', 'Wholesale Cart'),
      st.tr('الحساب والإعدادات', 'Account & Settings'),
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
                    st.isLoggedIn
                        ? (st.user?['name']?.toString() ?? st.tr('بوابة المشتري التجاري', 'Wholesale Buyer'))
                        : st.tr('وضع التصفح الحر', 'Guest Preview'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: DfwColors.muted, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: st.tr('بحث المصانع', 'Search'),
            icon: const Icon(Icons.search_rounded),
            onPressed: () => setState(() => _tab = 1),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: st.tr('الإشعارات', 'Notifications'),
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: () {
                  if (!st.isLoggedIn) {
                    widget.onRequireAuth();
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => NotificationsScreen(state: st, api: widget.api),
                    ),
                  );
                },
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
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(
            state: st,
            api: widget.api,
            onNavigateTab: (idx) => setState(() => _tab = idx),
          ),
          FactoriesScreen(state: st, api: widget.api),
          CatalogsScreen(state: st, api: widget.api),
          CartScreen(
            state: st,
            api: widget.api,
            onRequireAuth: widget.onRequireAuth,
          ),
          AccountScreen(
            state: st,
            api: widget.api,
            onRequireAuth: widget.onRequireAuth,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (idx) => setState(() => _tab = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: st.tr('الرئيسية', 'Home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.factory_outlined),
            selectedIcon: const Icon(Icons.factory_rounded),
            label: st.tr('المصانع', 'Factories'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.auto_stories_outlined),
            selectedIcon: const Icon(Icons.auto_stories_rounded),
            label: st.tr('الكتالوجات', 'Lookbooks'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: st.cartCount > 0,
              label: Text('${st.cartCount}'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: st.cartCount > 0,
              label: Text('${st.cartCount}'),
              child: const Icon(Icons.shopping_bag_rounded),
            ),
            label: st.tr('السلة', 'Cart'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: st.tr('الحساب', 'Account'),
          ),
        ],
      ),
    );
  }
}
