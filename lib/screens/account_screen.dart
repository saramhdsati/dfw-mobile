import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';
import 'account_subscreens.dart';
import 'auth_screens.dart';
import 'orders_screen.dart';

class AccountScreen extends StatelessWidget {
  final AppState state;
  final DfwApiClient api;
  final VoidCallback onRequireAuth;

  const AccountScreen({
    super.key,
    required this.state,
    required this.api,
    required this.onRequireAuth,
  });

  @override
  Widget build(BuildContext context) {
    final st = state;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!st.isLoggedIn)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    st.tr('مرحباً بك في DFW', 'Welcome to DFW'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    st.tr(
                      'سجّل الدخول بحساب مشتري الجملة لمتابعة الطلبات والمحفظة والمفضلة، أو ابدأ تجربة مصنع مجانية.',
                      'Sign in as a wholesale buyer to track orders, wallet & favorites, or launch a factory trial.',
                    ),
                    style: const TextStyle(color: DfwColors.muted, fontSize: 13, height: 1.5),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: onRequireAuth,
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: Text(st.tr('تسجيل الدخول / إنشاء حساب', 'Sign In / Register')),
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: DfwColors.primarySoft,
                child: Text(
                  (st.user?['name']?.toString() ?? 'D').characters.first.toUpperCase(),
                  style: const TextStyle(color: DfwColors.deepCherry, fontWeight: FontWeight.w800, fontSize: 18),
                ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      st.user?['name']?.toString() ?? st.tr('حساب المكتب', 'Buyer Account'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  DfwPillBadge(
                    label: st.tr('موثق', 'Verified'),
                    background: DfwColors.successSoft,
                    foreground: DfwColors.onSuccessSoft,
                  ),
                ],
              ),
              subtitle: Text(st.user?['email']?.toString() ?? ''),
              trailing: IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => EditProfileScreen(state: st, api: api)),
                ),
              ),
            ),
          ),

        const SizedBox(height: 14),

        if (st.isLoggedIn) ...[
          Card(
            child: Column(
              children: [
                _menuTile(
                  icon: Icons.receipt_long_outlined,
                  title: st.tr('طلباتي بالجملة', 'My Wholesale Orders'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => OrdersScreen(state: st, api: api)),
                  ),
                ),
                const Divider(height: 1),
                _menuTile(
                  icon: Icons.account_balance_wallet_outlined,
                  title: st.tr('المحفظة التجارية والنقاط', 'Wallet & Loyalty Points'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => WalletScreen(state: st, api: api)),
                  ),
                ),
                const Divider(height: 1),
                _menuTile(
                  icon: Icons.favorite_border_rounded,
                  title: st.tr('الموديلات المحفوظة', 'Saved Favorites'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => FavoritesScreen(state: st, api: api)),
                  ),
                ),
                const Divider(height: 1),
                _menuTile(
                  icon: Icons.location_on_outlined,
                  title: st.tr('العناوين المحفوظة', 'Saved Addresses'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => AddressesScreen(state: st, api: api)),
                  ),
                ),
                const Divider(height: 1),
                _menuTile(
                  icon: Icons.support_agent_outlined,
                  title: st.tr('تذاكر الدعم الفني', 'Support Tickets'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => TicketsScreen(state: st, api: api)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // App Preferences (Language & Theme)
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(st.tr('لغة التطبيق', 'App Language')),
                subtitle: Text(st.isAr ? 'العربية (RTL)' : 'English (LTR)'),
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
              _menuTile(
                icon: Icons.info_outline,
                title: st.tr('عن منصة DFW والدعم', 'About DFW & Support'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => InfoPagesScreen(state: st, api: api, showPolicies: false)),
                ),
              ),
              const Divider(height: 1),
              _menuTile(
                icon: Icons.privacy_tip_outlined,
                title: st.tr('سياسة الخصوصية والشروط', 'Privacy & Policies'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => InfoPagesScreen(state: st, api: api, showPolicies: true)),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Factory / Vendor Dashboard Card
        Card(
          color: DfwColors.slateDark,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.factory_outlined, color: DfwColors.gold),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        st.tr('بوابة أصحاب المصانع (Vendor Dashboard)', 'Factory Owner Dashboard'),
                        style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  st.tr(
                    'يمكنك فتح صالة مصنع تجريبية مباشرة داخل التطبيق عبر API، أو فتح لوحة الويب لإدارة المصنع الحالي.',
                    'Launch a free factory trial directly inside the app via API, or open the Web Dashboard for an existing factory.',
                  ),
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.5),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (st.demoTrialEnabled)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: DfwColors.gold, foregroundColor: DfwColors.ink),
                        icon: const Icon(Icons.rocket_launch_outlined, size: 17),
                        label: Text(st.tr('فتح لوحة مصنع تجريبية', 'Launch Factory Trial')),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => RegisterScreen(
                              state: st,
                              api: api,
                              initialFactoryTab: true,
                              onAuthenticated: () {},
                            ),
                          ),
                        ),
                      ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white38)),
                      icon: const Icon(Icons.open_in_new, size: 17),
                      label: Text(st.tr('لوحة المصنع (الويب)', 'Web Dashboard')),
                      onPressed: () => launchUrl(Uri.parse(st.vendorPortalUrl), mode: LaunchMode.externalApplication),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        if (st.isLoggedIn) ...[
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
      ],
    );
  }

  Widget _menuTile({required IconData icon, required String title, required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, color: DfwColors.deepCherry),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      trailing: const Icon(Icons.chevron_right_rounded, color: DfwColors.muted),
      onTap: onTap,
    );
  }
}
