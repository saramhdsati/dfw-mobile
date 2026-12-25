import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';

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
                          child: Icon(Icons.lock_reset_rounded, size: 30, color: DfwColors.deepCherry),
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
                          onPressed: _loading
                              ? null
                              : () => setState(() {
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
