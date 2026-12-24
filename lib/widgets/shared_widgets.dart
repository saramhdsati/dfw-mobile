import 'package:material_ui/material_ui.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/env_config.dart';
import '../core/theme.dart';

class DfwNetworkImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final IconData fallbackIcon;

  const DfwNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.fallbackIcon = Icons.checkroom_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final clean = EnvConfig.resolveMediaUrl(url);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final placeholderColor = isDark ? DfwColors.darkLinen : DfwColors.surfaceSoft;

    if (clean == null || clean.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: placeholderColor,
        alignment: Alignment.center,
        child: Icon(fallbackIcon, color: DfwColors.muted, size: 28),
      );
    }

    return Image.network(
      clean,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => Container(
        width: width,
        height: height,
        color: placeholderColor,
        alignment: Alignment.center,
        child: Icon(fallbackIcon, color: DfwColors.muted, size: 28),
      ),
      loadingBuilder: (_, child, progress) {
        if (progress == null) return child;
        return Container(
          width: width,
          height: height,
          color: placeholderColor,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
    );
  }
}

class DfwPillBadge extends StatelessWidget {
  final String label;
  final Color? background;
  final Color? foreground;
  final IconData? icon;

  const DfwPillBadge({
    super.key,
    required this.label,
    this.background,
    this.foreground,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final bg = background ?? DfwColors.primarySoft;
    final fg = foreground ?? DfwColors.deepCherry;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class DfwErrorState extends StatelessWidget {
  final AppState state;
  final String message;
  final VoidCallback onRetry;

  const DfwErrorState({
    super.key,
    required this.state,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 46, color: DfwColors.muted),
            const SizedBox(height: 12),
            Text(
              state.tr('تعذر تحميل البيانات', 'Unable to load data'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: DfwColors.muted, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(state.tr('إعادة المحاولة', 'Retry')),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showWholesaleInquirySheet({
  required BuildContext context,
  required AppState state,
  required DfwApiClient api,
  required int vendorId,
  required String vendorName,
  int? productId,
  String? productName,
  int? quantity,
}) async {
  final nameCtrl = TextEditingController(text: state.user?['name']?.toString() ?? '');
  final emailCtrl = TextEditingController(text: state.user?['email']?.toString() ?? '');
  final phoneCtrl = TextEditingController(text: state.user?['phone']?.toString() ?? '');
  final companyCtrl = TextEditingController();
  final subjectCtrl = TextEditingController(
    text: productName != null
        ? state.tr('طلب تسعير جملة: $productName', 'Wholesale RFQ: $productName')
        : state.tr('طلب كتالوج وعرض أسعار جملة', 'Wholesale Catalog & Quote Request'),
  );
  final msgCtrl = TextEditingController(
    text: productName != null
        ? state.tr(
            'أرغب في عرض سعر جملة لموديل "$productName"${quantity != null ? ' بكمية $quantity قطعة' : ''} مع تفاصيل المقاسات والألوان المتاحة.',
            'Requesting wholesale quote for "$productName"${quantity != null ? ' ($quantity pcs)' : ''} with available sizes and colors.',
          )
        : state.tr(
            'أرغب في التواصل بخصوص طلبات الجملة والكتالوجات المتاحة لديكم.',
            'Interested in wholesale orders and your available seasonal catalogs.',
          ),
  );

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      bool sending = false;
      String? errorText;

      return StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.request_quote_outlined, color: DfwColors.deepCherry),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          state.tr('طلب عرض سعر (RFQ) — $vendorName', 'Wholesale RFQ — $vendorName'),
                          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (errorText != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: DfwColors.dangerSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(errorText!, style: const TextStyle(color: DfwColors.onDangerSoft, fontSize: 12.5)),
                    ),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(labelText: state.tr('الاسم بالكامل *', 'Full Name *')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: state.tr('البريد التجاري *', 'Business Email *')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(labelText: state.tr('رقم الجوال / واتساب', 'Phone / WhatsApp')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: companyCtrl,
                    decoration: InputDecoration(labelText: state.tr('اسم البوتيك أو المكتب', 'Boutique / Office Name')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: subjectCtrl,
                    decoration: InputDecoration(labelText: state.tr('الموضوع *', 'Subject *')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: msgCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(labelText: state.tr('تفاصيل الكمية والمقاسات *', 'Quantity & Specs *')),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    onPressed: sending
                        ? null
                        : () async {
                            if (nameCtrl.text.trim().isEmpty ||
                                emailCtrl.text.trim().isEmpty ||
                                subjectCtrl.text.trim().isEmpty ||
                                msgCtrl.text.trim().length < 10) {
                              setModalState(() {
                                errorText = state.tr(
                                  'يرجى إدخال الاسم والبريد والموضوع ورسالة لا تقل عن 10 أحرف.',
                                  'Please enter name, valid email, subject, and at least 10 characters.',
                                );
                              });
                              return;
                            }
                            setModalState(() {
                              sending = true;
                              errorText = null;
                            });
                            try {
                              await api.submitInquiry(
                                type: productId != null ? 'quote' : 'contact',
                                vendorId: vendorId,
                                name: nameCtrl.text.trim(),
                                email: emailCtrl.text.trim(),
                                phone: phoneCtrl.text.trim(),
                                company: companyCtrl.text.trim(),
                                subject: subjectCtrl.text.trim(),
                                message: msgCtrl.text.trim(),
                                items: productId != null
                                    ? [
                                        {
                                          'product_id': productId,
                                          'name': productName ?? '',
                                          'quantity': ?quantity,
                                          'showroom_id': vendorId,
                                        }
                                      ]
                                    : null,
                              );
                              if (ctx.mounted) Navigator.of(ctx).pop();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(state.tr('تم إرسال طلب عرض السعر للمصنع بنجاح', 'RFQ sent to factory!'))),
                                );
                              }
                            } catch (e) {
                              setModalState(() {
                                sending = false;
                                errorText = e.toString();
                              });
                            }
                          },
                    child: Text(
                      sending
                          ? state.tr('جارٍ الإرسال...', 'Sending...')
                          : state.tr('إرسال الطلب للمصنع', 'Send RFQ to Factory'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
