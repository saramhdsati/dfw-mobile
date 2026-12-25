import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';
import 'auth_role_selector.dart';
import 'otp_verify_screen.dart';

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
      appBar: AppBar(title: Text(st.tr('إنشاء حساب تجاري', 'Create Business Account'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AuthRoleSelector(
            leftLabel: st.tr('حساب مشتري جملة', 'Wholesale Buyer'),
            rightLabel: st.tr('تسجيل مصنع (Factory)', 'Factory / Vendor'),
            rightSelected: _isFactory,
            onSelectLeft: () => setState(() {
              _isFactory = false;
              _error = null;
            }),
            onSelectRight: () => setState(() {
              _isFactory = true;
              _error = null;
            }),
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
