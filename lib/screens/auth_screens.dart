import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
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
  bool _obscure = true;
  bool _loading = false;
  String? _error;
  int _selectedRole = 0; // 0 = Buyer / Office, 1 = Factory / Vendor

  @override
  void dispose() {
    _loginCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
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
      await widget.api.login(_loginCtrl.text.trim(), _passCtrl.text);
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
                  ? st.tr('بوابة المصانع والمصممين', 'Factory & Manufacturer Portal')
                  : st.tr('دخول المشترين التجاريين', 'Wholesale Buyer Sign In'),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              isVendorTab
                  ? st.tr(
                      'إدارة صالة العرض، الكتالوجات، والموديلات من لوحة تحكم المصنع.',
                      'Manage your factory showroom, digital lookbooks & wholesale catalog.',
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
            if (!isVendorTab) ...[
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
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: Text(
                          _loading ? st.tr('جارٍ الدخول...', 'Signing in...') : st.tr('دخول إلى صالات العرض', 'Enter Showrooms'),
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
                    const Icon(Icons.verified_user, color: DfwColors.deepCherry, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        st.tr('حسابات المكاتب والبوتيكات تدعم الشراء بالجملة وعروض الأسعار', 'Verified buyer accounts unlock cart checkout & RFQ requests'),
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
                  Text(st.tr('متجر جديد؟ ', 'New boutique? '), style: const TextStyle(color: DfwColors.muted)),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => RegisterScreen(
                          state: st,
                          api: widget.api,
                          initialFactoryTab: false,
                          onAuthenticated: widget.onAuthenticated,
                        ),
                      ),
                    ),
                    child: Text(st.tr('إنشاء حساب تجاري جديد', 'Create Buyer Account')),
                  ),
                ],
              ),
            ] else ...[
              // Vendor (Factory) Entry Card respecting backend API limits
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.factory_outlined, color: DfwColors.deepCherry),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              st.tr('تشغيل حساب المصنع في التطبيق', 'Factory Access Options'),
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: DfwColors.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          st.tr(
                            'ملاحظة الباك إند: مسار POST /api/auth/login مخصص للمشترين ويرفض حسابات المصانع، كما لا توجد بعد مسارات /api/vendor/* للوحة التحكم. يمكنك بدء تجربة مصنع مجانية مباشرة عبر API أو فتح لوحة الويب.',
                            'Backend Note: POST /api/auth/login rejects vendor roles and /api/vendor/* dashboard endpoints are not yet exposed. You can launch a Factory Trial directly via API or sign in on the Web Dashboard.',
                          ),
                          style: const TextStyle(color: DfwColors.onPrimarySoft, fontSize: 12.5, height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (st.demoTrialEnabled)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                          icon: const Icon(Icons.rocket_launch_outlined, size: 18),
                          label: Text(st.tr('بدء تجربة مصنع مجانية (لوحة المصنع)', 'Start Free Factory Trial (Dashboard)')),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => RegisterScreen(
                                state: st,
                                api: widget.api,
                                initialFactoryTab: true,
                                onAuthenticated: widget.onAuthenticated,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: Text(st.tr('تسجيل دخول مصنع حالي (لوحة الويب)', 'Existing Factory Login (Web Portal)')),
                        onPressed: () => launchUrl(
                          Uri.parse('${st.webBaseUrl}/login'),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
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
        await widget.api.registerFactoryTrial(
          factoryName: _factoryNameCtrl.text.trim(),
          factoryNameAr: _factoryNameArCtrl.text.trim(),
          ownerName: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          password: _passCtrl.text,
          passwordConfirmation: _confirmCtrl.text,
          address: _addressCtrl.text.trim(),
        );
        if (mounted) {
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
                    label: st.tr('تسجيل مصنع (تجربة مجانية)', 'Factory Free Trial'),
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
                    decoration: InputDecoration(labelText: st.tr('رقم الجوال', 'Phone Number')),
                  ),
                  if (_isFactory) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _addressCtrl,
                      decoration: InputDecoration(labelText: st.tr('عنوان المصنع', 'Factory Address')),
                    ),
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
                              ? st.tr('إنشاء صالة المصنع والدخول', 'Launch Factory Trial')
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
  final VoidCallback onSuccess;

  const ForgotPasswordScreen({
    super.key,
    required this.state,
    required this.api,
    required this.onSuccess,
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  int _step = 0;
  String? _resetToken;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _next() async {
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
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('استعادة كلمة المرور', 'Reset Password'))),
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
                  _step == 0
                      ? st.tr('الخطوة 1: أدخل بريدك التجاري لإرسال رمز OTP', 'Step 1: Enter your email to receive an OTP')
                      : _step == 1
                          ? st.tr('الخطوة 2: أدخل الرمز المكون من 6 أرقام', 'Step 2: Enter the 6-digit OTP code')
                          : st.tr('الخطوة 3: تعيين كلمة مرور جديدة', 'Step 3: Set a new password'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(_error!, style: const TextStyle(color: DfwColors.danger, fontSize: 12.5)),
                  ),
                if (_step == 0)
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: st.tr('البريد الإلكتروني', 'Email')),
                  ),
                if (_step == 1)
                  TextField(
                    controller: _codeCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: st.tr('رمز التحقق (6 أرقام)', '6-digit Code')),
                  ),
                if (_step == 2) ...[
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(labelText: st.tr('كلمة المرور الجديدة', 'New Password')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _confirmCtrl,
                    obscureText: true,
                    decoration: InputDecoration(labelText: st.tr('تأكيد كلمة المرور', 'Confirm Password')),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loading ? null : _next,
                  child: Text(
                    _loading
                        ? st.tr('جارٍ التنفيذ...', 'Processing...')
                        : _step == 2
                            ? st.tr('حفظ ودخول', 'Save & Sign In')
                            : st.tr('متابعة', 'Continue'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
