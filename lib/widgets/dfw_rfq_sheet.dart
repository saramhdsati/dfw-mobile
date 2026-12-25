import 'package:material_ui/material_ui.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/theme.dart';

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
