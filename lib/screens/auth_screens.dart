import 'package:material_ui/material_ui.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/dfw_logo.dart';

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
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _RolePill(
                      label: st.tr('مشتري جملة / مكتب', 'Buyer / Office'),
                      selected: _selectedRole == 0,
                      onTap: () => setState(() {
                        _selectedRole = 0;
                        _error = null;
                      }),
                    ),
                  ),
                  Expanded(
                    child: _RolePill(
                      label: st.tr('مصنع / مورد (Vendor)', 'Factory / Vendor'),
                      selected: _selectedRole == 1,
                      onTap: () => setState(() {
                        _selectedRole = 1;
                        _error = null;
                      }),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (st.savedAccounts.isNotEmpty) ...[
              Text(
                st.tr('الحسابات المحفوظة على هذا الجهاز', 'Saved Accounts on Device'),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: DfwColors.muted),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 68,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: st.savedAccounts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final acc = st.savedAccounts[i];
                    final isActive =
                        _loginCtrl.text.trim().toLowerCase() == acc.login.toLowerCase() &&
                            _selectedRole == (acc.isVendor ? 1 : 0);
                    return Material(
                      color: isActive ? DfwColors.primarySoft : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _selectSavedAccount(acc),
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
                                onPressed: () => st.removeSavedAccount(acc),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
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

class _RolePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RolePill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? DfwColors.deepCherry : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : DfwColors.muted,
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final bool initialFactoryTab;
  final VoidCallback onAuthenticated;

  const RegisterScreen({
    super.key,
    required this.state,
    required this.api,
    this.initialFactoryTab = false,
    required this.onAuthenticated,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late bool _isFactory;
  late bool _startTrial;
  final _nameCtrl = TextEditingController();
  final _factoryNameCtrl = TextEditingController();
  final _factoryNameArCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _isFactory = widget.initialFactoryTab;
    _startTrial = widget.state.demoTrialEnabled;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _factoryNameCtrl.dispose();
    _factoryNameArCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_isFactory) {
        final data = await widget.api.vendorRegister(
          ownerName: _nameCtrl.text.trim(),
          ownerEmail: _emailCtrl.text.trim(),
          ownerPhone: _phoneCtrl.text.trim(),
          ownerPassword: _passCtrl.text,
          ownerPasswordConfirmation: _confirmCtrl.text,
          nameEn: _factoryNameCtrl.text.trim(),
          nameAr: _factoryNameArCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          startTrial: _startTrial && widget.state.demoTrialEnabled,
        );
        if (!mounted) return;
        if (data['requires_verification'] == true) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => OtpVerifyScreen(
                state: widget.state,
                api: widget.api,
                email: _emailCtrl.text.trim(),
                onVerified: () {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  widget.onAuthenticated();
                },
              ),
            ),
          );
        } else {
          Navigator.of(context).popUntil((r) => r.isFirst);
          widget.onAuthenticated();
        }
      } else {
        await widget.api.registerBuyer(
          name: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          password: _passCtrl.text,
          passwordConfirmation: _confirmCtrl.text,
        );
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OtpVerifyScreen(
              state: widget.state,
              api: widget.api,
              email: _emailCtrl.text.trim(),
              onVerified: () {
                Navigator.of(context).popUntil((r) => r.isFirst);
                widget.onAuthenticated();
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    return Scaffold(
      appBar: AppBar(
        title: Text(st.tr('إنشاء حساب تجاري', 'Create Business Account')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _RolePill(
                    label: st.tr('حساب مشتري جملة', 'Wholesale Buyer'),
                    selected: !_isFactory,
                    onTap: () => setState(() {
                      _isFactory = false;
                      _error = null;
                    }),
                  ),
                ),
                Expanded(
                  child: _RolePill(
                    label: st.tr('تسجيل مصنع (Factory)', 'Factory / Vendor'),
                    selected: _isFactory,
                    onTap: () => setState(() {
                      _isFactory = true;
                      _error = null;
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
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
                  if (_isFactory) ...[
                    TextField(
                      controller: _factoryNameCtrl,
                      decoration: InputDecoration(labelText: st.tr('اسم المصنع (بالإنجليزية) *', 'Factory Name (English) *')),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _factoryNameArCtrl,
                      decoration: InputDecoration(labelText: st.tr('اسم المصنع (بالعربية)', 'Factory Name (Arabic)')),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: _isFactory
                          ? st.tr('اسم المالك / المدير *', 'Owner Name *')
                          : st.tr('اسم المشتري / المكتب *', 'Buyer / Office Name *'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: st.tr('البريد الإلكتروني التجاري *', 'Business Email *')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: _isFactory ? st.tr('رقم الجوال *', 'Phone Number *') : st.tr('رقم الجوال', 'Phone Number'),
                    ),
                  ),
                  if (_isFactory) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _addressCtrl,
                      decoration: InputDecoration(labelText: st.tr('عنوان المصنع', 'Factory Address')),
                    ),
                    if (st.demoTrialEnabled) ...[
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(st.tr('بدء فترة تجريبية مجانية فوراً', 'Start Free Trial Immediately'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                        subtitle: Text(st.tr('دخول فوري للوحة المصنع دون انتظار التفعيل', 'Instant entry to Factory Dashboard'), style: const TextStyle(fontSize: 12)),
                        value: _startTrial,
                        onChanged: (v) => setState(() => _startTrial = v),
                      ),
                    ],
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(labelText: st.tr('كلمة المرور *', 'Password *')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _confirmCtrl,
                    obscureText: true,
                    decoration: InputDecoration(labelText: st.tr('تأكيد كلمة المرور *', 'Confirm Password *')),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    onPressed: _loading ? null : _submit,
                    child: Text(
                      _loading
                          ? st.tr('جارٍ التسجيل...', 'Creating account...')
                          : _isFactory
                              ? (_startTrial && st.demoTrialEnabled
                                  ? st.tr('إنشاء صالة المصنع والدخول', 'Launch Factory Trial')
                                  : st.tr('تسجيل المصنع وتأكيد البريد', 'Register Factory & Verify'))
                              : st.tr('إنشاء الحساب وتأكيد البريد', 'Register & Verify Email'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OtpVerifyScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final String email;
  final VoidCallback onVerified;

  const OtpVerifyScreen({
    super.key,
    required this.state,
    required this.api,
    required this.email,
    required this.onVerified,
  });

  @override
  State<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen> {
  final _codeCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.api.verifyEmail(email: widget.email, code: _codeCtrl.text.trim());
      if (mounted) widget.onVerified();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('تأكيد البريد الإلكتروني', 'Verify Email'))),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  st.tr('أدخل رمز التحقق المرسل إلى:', 'Enter the verification code sent to:'),
                  style: const TextStyle(color: DfwColors.muted),
                ),
                const SizedBox(height: 4),
                Text(widget.email, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(_error!, style: const TextStyle(color: DfwColors.danger, fontSize: 12.5)),
                  ),
                TextField(
                  controller: _codeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: st.tr('رمز التحقق', 'Verification Code')),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _loading ? null : _verify,
                  child: Text(_loading ? st.tr('جارٍ التحقق...', 'Verifying...') : st.tr('تأكيد ودخول', 'Verify & Continue')),
                ),
                TextButton(
                  onPressed: () async {
                    try {
                      await widget.api.resendVerificationCode(email: widget.email);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(st.tr('تمت إعادة إرسال الرمز', 'Code resent'))),
                        );
                      }
                    } catch (e) {
                      if (mounted) setState(() => _error = e.toString());
                    }
                  },
                  child: Text(st.tr('إعادة إرسال الرمز', 'Resend Code')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final String? initialEmail;
  final VoidCallback onSuccess;

  const ForgotPasswordScreen({
    super.key,
    required this.state,
    required this.api,
    this.initialEmail,
    required this.onSuccess,
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final TextEditingController _emailCtrl;
  final _codeCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  int _step = 0;
  String? _resetToken;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialEmail?.trim().isNotEmpty == true
        ? widget.initialEmail!.trim()
        : (widget.state.savedAccounts.isNotEmpty ? widget.state.savedAccounts.first.login : '');
    _emailCtrl = TextEditingController(text: initial);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final st = widget.state;
    if (_step == 0 && _emailCtrl.text.trim().isEmpty) {
      setState(() => _error = st.tr('يرجى إدخال البريد الإلكتروني', 'Please enter your email address'));
      return;
    }
    if (_step == 1 && _codeCtrl.text.trim().isEmpty) {
      setState(() => _error = st.tr('يرجى إدخال رمز التحقق', 'Please enter the 6-digit code'));
      return;
    }
    if (_step == 2 && (_passCtrl.text.length < 6 || _passCtrl.text != _confirmCtrl.text)) {
      setState(
        () => _error = st.tr(
          'تأكد من تطابق كلمة المرور الجديدة (6 أحرف على الأقل)',
          'Passwords must match and be at least 6 characters',
        ),
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_step == 0) {
        await widget.api.resetPasswordSendCode(email: _emailCtrl.text.trim());
        setState(() => _step = 1);
      } else if (_step == 1) {
        _resetToken = await widget.api.resetPasswordVerifyCode(
          email: _emailCtrl.text.trim(),
          code: _codeCtrl.text.trim(),
        );
        setState(() => _step = 2);
      } else {
        await widget.api.resetPasswordSetNew(
          resetToken: _resetToken!,
          password: _passCtrl.text,
          passwordConfirmation: _confirmCtrl.text,
        );
        if (mounted) {
          Navigator.of(context).popUntil((r) => r.isFirst);
          widget.onSuccess();
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final stepTitles = [
      st.tr('إرسال رمز التحقق', 'Verify Your Email'),
      st.tr('تأكيد رمز OTP', 'Enter 6-Digit Code'),
      st.tr('كلمة مرور جديدة', 'New Password'),
    ];
    final stepSubtitles = [
      st.tr('أدخل بريدك الإلكتروني التجاري لإرسال رمز التحقق.', 'Enter your account email to receive a reset OTP code.'),
      st.tr('أدخل الرمز المرسل إلى ${_emailCtrl.text.trim()}', 'Enter the 6-digit code sent to ${_emailCtrl.text.trim()}'),
      st.tr('اختر كلمة مرور قوية جديدة لحسابك.', 'Choose a new password for your account.'),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(st.tr('استعادة كلمة المرور', 'Reset Password'))),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: DfwColors.primarySoft,
                          child: Icon(
                            Icons.lock_reset_rounded,
                            size: 30,
                            color: DfwColors.deepCherry,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        stepTitles[_step],
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        stepSubtitles[_step],
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: DfwColors.muted, fontSize: 13, height: 1.45),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: List.generate(3, (idx) {
                          final active = idx <= _step;
                          return Expanded(
                            child: Container(
                              height: 4,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: active ? DfwColors.deepCherry : DfwColors.surfaceSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 20),
                      if (_error != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: DfwColors.dangerSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: DfwColors.onDangerSoft, fontSize: 12.5),
                          ),
                        ),
                      if (_step == 0)
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: st.tr('البريد الإلكتروني', 'Email Address'),
                            prefixIcon: const Icon(Icons.mail_outline),
                          ),
                        ),
                      if (_step == 1)
                        TextField(
                          controller: _codeCtrl,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 6),
                          decoration: InputDecoration(
                            labelText: st.tr('رمز التحقق (6 أرقام)', '6-digit Code'),
                            prefixIcon: const Icon(Icons.pin_outlined),
                          ),
                        ),
                      if (_step == 2) ...[
                        TextField(
                          controller: _passCtrl,
                          obscureText: _obscureNew,
                          decoration: InputDecoration(
                            labelText: st.tr('كلمة المرور الجديدة', 'New Password'),
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => _obscureNew = !_obscureNew),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _confirmCtrl,
                          obscureText: _obscureConfirm,
                          decoration: InputDecoration(
                            labelText: st.tr('تأكيد كلمة المرور', 'Confirm Password'),
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                        onPressed: _loading ? null : _next,
                        child: Text(
                          _loading
                              ? st.tr('جارٍ التنفيذ...', 'Processing...')
                              : _step == 2
                                  ? st.tr('حفظ ودخول', 'Save & Sign In')
                                  : st.tr('متابعة', 'Continue'),
                        ),
                      ),
                      if (_step > 0) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _loading ? null : () => setState(() {
                            _error = null;
                            _step--;
                          }),
                          child: Text(st.tr('الرجوع للخطوة السابقة', 'Back to Previous Step')),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
