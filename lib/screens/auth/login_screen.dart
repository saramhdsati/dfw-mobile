import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../widgets/dfw_logo.dart';
import 'auth_role_selector.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final VoidCallback onAuthenticated;
  final VoidCallback onContinueAsGuest;

  const LoginScreen({
    super.key,
    required this.state,
    required this.api,
    required this.onAuthenticated,
    required this.onContinueAsGuest,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _loginCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _passFocus = FocusNode();
  bool _obscure = true;
  bool _loading = false;
  String? _error;
  int _selectedRole = 0; // 0 = Buyer / Office, 1 = Factory / Vendor

  @override
  void initState() {
    super.initState();
    final saved = widget.state.savedAccounts;
    if (saved.isNotEmpty) {
      final last = saved.first;
      _loginCtrl.text = last.login;
      _selectedRole = last.isVendor ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _loginCtrl.dispose();
    _passCtrl.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  void _selectSavedAccount(SavedAccount acc) {
    setState(() {
      _selectedRole = acc.isVendor ? 1 : 0;
      _loginCtrl.text = acc.login;
      _error = null;
    });
    _passFocus.requestFocus();
  }

  Future<void> _submit() async {
    if (_loginCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      setState(() => _error = widget.state.tr('يرجى إدخال البريد/الجوال وكلمة المرور', 'Please enter login and password'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_selectedRole == 1) {
        await widget.api.vendorLogin(_loginCtrl.text.trim(), _passCtrl.text);
      } else {
        await widget.api.login(_loginCtrl.text.trim(), _passCtrl.text);
      }
      if (mounted) widget.onAuthenticated();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final isVendorTab = _selectedRole == 1;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: widget.onContinueAsGuest,
                  icon: const Icon(Icons.explore_outlined, size: 18),
                  label: Text(st.tr('تصفح كزائر', 'Browse as Guest')),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: () => st.setLang(st.isAr ? 'en' : 'ar'),
                      icon: const Icon(Icons.language, size: 20),
                    ),
                    const DfwMonogramBadge(size: 38),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              isVendorTab
                  ? st.tr('دخول لوحة المصنع والموردين', 'Factory & Vendor Sign In')
                  : st.tr('دخول المشترين التجاريين', 'Wholesale Buyer Sign In'),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              isVendorTab
                  ? st.tr(
                      'سجّل دخولك كمالك مصنع أو موظف فرع لإدارة الطلبات، المنتجات، والكتالوجات.',
                      'Sign in as factory owner or branch staff to manage orders, products, and lookbooks.',
                    )
                  : st.tr(
                      'سجّل دخولك للوصول إلى أسعار الجملة، صالات العرض الافتراضية، وطلبات التسعير.',
                      'Sign in to access wholesale pricing tiers, 3D showrooms, and direct RFQs.',
                    ),
              style: const TextStyle(color: DfwColors.muted, fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 20),
            Text(
              st.tr('نوع الحساب التجاري', 'Account Type'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: DfwColors.muted),
            ),
            const SizedBox(height: 8),
            AuthRoleSelector(
              leftLabel: st.tr('مشتري جملة / مكتب', 'Buyer / Office'),
              rightLabel: st.tr('مصنع / مورد (Vendor)', 'Factory / Vendor'),
              rightSelected: isVendorTab,
              onSelectLeft: () => setState(() {
                _selectedRole = 0;
                _error = null;
              }),
              onSelectRight: () => setState(() {
                _selectedRole = 1;
                _error = null;
              }),
            ),
            const SizedBox(height: 18),
            if (st.savedAccounts.isNotEmpty) ...[
              Text(
                st.tr('الحسابات المحفوظة على هذا الجهاز', 'Saved Accounts on Device'),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: DfwColors.muted),
              ),
              const SizedBox(height: 8),
              _SavedAccountsStrip(
                accounts: st.savedAccounts,
                selectedLogin: _loginCtrl.text.trim(),
                selectedIsVendor: isVendorTab,
                state: st,
                onSelect: _selectSavedAccount,
                onRemove: st.removeSavedAccount,
              ),
              const SizedBox(height: 14),
            ],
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
                        decoration: BoxDecoration(
                          color: DfwColors.dangerSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(_error!, style: const TextStyle(color: DfwColors.onDangerSoft, fontSize: 12.5)),
                      ),
                    TextField(
                      controller: _loginCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: st.tr('البريد الإلكتروني أو رقم الجوال', 'Email or Phone'),
                        prefixIcon: const Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      focusNode: _passFocus,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: st.tr('كلمة المرور', 'Password'),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ForgotPasswordScreen(
                              state: st,
                              api: widget.api,
                              initialEmail: _loginCtrl.text.trim(),
                              onSuccess: widget.onAuthenticated,
                            ),
                          ),
                        ),
                        child: Text(st.tr('نسيت كلمة المرور؟', 'Forgot password?')),
                      ),
                    ),
                    const SizedBox(height: 6),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: _loading ? null : _submit,
                      icon: Icon(isVendorTab ? Icons.dashboard_rounded : Icons.login_rounded, size: 18),
                      label: Text(
                        _loading
                            ? st.tr('جارٍ الدخول...', 'Signing in...')
                            : isVendorTab
                                ? st.tr('دخول إلى لوحة المصنع', 'Enter Factory Dashboard')
                                : st.tr('دخول إلى صالات العرض', 'Enter Showrooms'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    isVendorTab ? Icons.factory_outlined : Icons.verified_user,
                    color: DfwColors.deepCherry,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isVendorTab
                          ? st.tr(
                              'يدعم دخول المالك ومدير الفرع مع ضبط الصلاحيات تلقائياً',
                              'Supports both Factory Owners & Branch Staff with scoped permissions',
                            )
                          : st.tr(
                              'حسابات المكاتب والبوتيكات تدعم الشراء بالجملة وعروض الأسعار',
                              'Verified buyer accounts unlock cart checkout & RFQ requests',
                            ),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isVendorTab ? st.tr('مصنع جديد؟ ', 'New factory? ') : st.tr('متجر جديد؟ ', 'New boutique? '),
                  style: const TextStyle(color: DfwColors.muted),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RegisterScreen(
                        state: st,
                        api: widget.api,
                        initialFactoryTab: isVendorTab,
                        onAuthenticated: widget.onAuthenticated,
                      ),
                    ),
                  ),
                  child: Text(
                    isVendorTab
                        ? st.tr('تسجيل مصنع جديد', 'Register Factory')
                        : st.tr('إنشاء حساب تجاري جديد', 'Create Buyer Account'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedAccountsStrip extends StatelessWidget {
  final List<SavedAccount> accounts;
  final String selectedLogin;
  final bool selectedIsVendor;
  final AppState state;
  final ValueChanged<SavedAccount> onSelect;
  final ValueChanged<SavedAccount> onRemove;

  const _SavedAccountsStrip({
    required this.accounts,
    required this.selectedLogin,
    required this.selectedIsVendor,
    required this.state,
    required this.onSelect,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final st = state;
    return SizedBox(
      height: 68,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: accounts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final acc = accounts[i];
          final isActive =
              selectedLogin.toLowerCase() == acc.login.toLowerCase() && selectedIsVendor == acc.isVendor;
          return Material(
            color: isActive ? DfwColors.primarySoft : Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onSelect(acc),
              child: Container(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 6, 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isActive ? DfwColors.deepCherry : DfwColors.line,
                    width: isActive ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: isActive ? DfwColors.deepCherry : DfwColors.surfaceSoft,
                      child: Icon(
                        acc.isVendor ? Icons.factory_outlined : Icons.person_outline,
                        size: 16,
                        color: isActive ? Colors.white : DfwColors.deepCherry,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 130),
                              child: Text(
                                acc.factoryName ?? acc.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: acc.isVendor ? DfwColors.deepCherry.withValues(alpha: 0.12) : DfwColors.surfaceSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                acc.isVendor ? st.tr('مصنع', 'Factory') : st.tr('مشتري', 'Buyer'),
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: acc.isVendor ? DfwColors.deepCherry : DfwColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 180),
                          child: Text(
                            acc.login,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: DfwColors.muted),
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      padding: EdgeInsets.zero,
                      tooltip: st.tr('إزالة من الجهاز', 'Remove from device'),
                      icon: const Icon(Icons.close_rounded, size: 15, color: DfwColors.muted),
                      onPressed: () => onRemove(acc),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
