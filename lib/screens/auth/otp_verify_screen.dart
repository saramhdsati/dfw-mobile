import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';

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
