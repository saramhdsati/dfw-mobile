import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../account_subscreens.dart';
import 'vendor_branches_screen.dart';
import 'vendor_plans_screen.dart';
import 'vendor_profile_edit_screen.dart';
import 'vendor_reports_screen.dart';
import 'vendor_withdrawals_screen.dart';

class VendorMoreTab extends StatelessWidget {
  final AppState state;
  final DfwApiClient api;
  final Future<void> Function([String? fallback]) onOpenSso;

  const VendorMoreTab({super.key, required this.state, required this.api, required this.onOpenSso});

  @override
  Widget build(BuildContext context) {
    final st = state;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              _tile(icon: Icons.factory_outlined, title: st.tr('ملف المصنع والوصف', 'Factory Profile'), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorProfileEditScreen(state: st, api: api)))),
              const Divider(height: 1),
              _tile(icon: Icons.payments_outlined, title: st.tr('الأرباح وطلبات السحب', 'Withdrawals & Balance'), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorWithdrawalsScreen(state: st, api: api)))),
              const Divider(height: 1),
              _tile(icon: Icons.bar_chart_rounded, title: st.tr('التقارير المالية والأداء', 'Reports & Analytics'), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorReportsScreen(state: st, api: api)))),
              const Divider(height: 1),
              _tile(icon: Icons.store_mall_directory_outlined, title: st.tr('فروع المصنع', 'Factory Branches'), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorBranchesScreen(state: st, api: api)))),
              const Divider(height: 1),
              _tile(icon: Icons.workspace_premium_outlined, title: st.tr('باقات الاشتراك', 'Subscriptions & Plans'), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorPlansScreen(state: st, api: api)))),
              const Divider(height: 1),
              _tile(icon: Icons.support_agent_outlined, title: st.tr('تذاكر الدعم الفني', 'Support Tickets'), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TicketsScreen(state: st, api: api)))),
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
              SwitchListTile(secondary: const Icon(Icons.dark_mode_outlined), title: Text(st.tr('الوضع الداكن', 'Dark Mode')), value: st.isDark, onChanged: st.setDarkMode),
              const Divider(height: 1),
              _tile(icon: Icons.info_outline, title: st.tr('عن منصة DFW والدعم', 'About DFW & Support'), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => InfoPagesScreen(state: st, api: api, showPolicies: false)))),
              const Divider(height: 1),
              _tile(icon: Icons.privacy_tip_outlined, title: st.tr('سياسة الخصوصية والشروط', 'Privacy & Policies'), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => InfoPagesScreen(state: st, api: api, showPolicies: true)))),
              const Divider(height: 1),
              _tile(icon: Icons.open_in_new, title: st.tr('فتح لوحة الويب (AI Studio / 3D)', 'Open Web Portal (SSO)'), onTap: () => onOpenSso(st.vendorPortalUrl)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: DfwColors.danger, side: const BorderSide(color: DfwColors.danger), padding: const EdgeInsets.symmetric(vertical: 14)),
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
