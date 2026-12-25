import 'json_helpers.dart';

class WalletTxModel {
  final int id;
  final String type;
  final String typeLabel;
  final double amount;
  final double balanceAfter;
  final String? notes;
  final String? createdAtFormatted;

  const WalletTxModel({
    required this.id,
    required this.type,
    required this.typeLabel,
    required this.amount,
    required this.balanceAfter,
    this.notes,
    this.createdAtFormatted,
  });

  factory WalletTxModel.fromJson(Map<String, dynamic> j) {
    return WalletTxModel(
      id: toIntValue(j['id']),
      type: (j['type'] ?? '').toString(),
      typeLabel: (j['type_label'] ?? j['type'] ?? '').toString(),
      amount: toDoubleOrNull(j['amount']) ?? 0,
      balanceAfter: toDoubleOrNull(j['balance_after']) ?? 0,
      notes: j['notes']?.toString(),
      createdAtFormatted: (j['created_at_formatted'] ?? j['created_at'])?.toString(),
    );
  }
}

class NotificationItemModel {
  final String id;
  final String title;
  final String body;
  final dynamic rawTitle;
  final dynamic rawBody;
  final String? notificationType;
  final int? orderId;
  final int? vendorOrderId;
  final int? ticketId;
  final int? productId;
  final int? catalogId;
  final int? withdrawalId;
  final int? inquiryId;
  final String? status;
  final String? decision;
  final double? amount;
  final String? targetUrl;
  final bool isRead;
  final String? createdAt;

  const NotificationItemModel({
    required this.id,
    required this.title,
    required this.body,
    this.rawTitle,
    this.rawBody,
    this.notificationType,
    this.orderId,
    this.vendorOrderId,
    this.ticketId,
    this.productId,
    this.catalogId,
    this.withdrawalId,
    this.inquiryId,
    this.status,
    this.decision,
    this.amount,
    this.targetUrl,
    required this.isRead,
    this.createdAt,
  });

  static String _statusLabel(String raw, String lang) {
    switch (raw.toLowerCase().trim()) {
      case 'pending':
        return lang == 'ar' ? 'قيد الانتظار' : 'Pending';
      case 'processing':
        return lang == 'ar' ? 'قيد التجهيز' : 'Processing';
      case 'ready_for_pickup':
        return lang == 'ar' ? 'جاهز للاستلام' : 'Ready for Pickup';
      case 'shipped':
        return lang == 'ar' ? 'تم الشحن' : 'Shipped';
      case 'delivered':
        return lang == 'ar' ? 'تم التسليم' : 'Delivered';
      case 'cancelled':
        return lang == 'ar' ? 'ملغي' : 'Cancelled';
      case 'approved':
        return lang == 'ar' ? 'تمت الموافقة' : 'Approved';
      case 'rejected':
        return lang == 'ar' ? 'مرفوض' : 'Rejected';
      case 'published':
        return lang == 'ar' ? 'منشور' : 'Published';
      default:
        return raw;
    }
  }

  String localizedTitle(String lang) {
    if (rawTitle is Map) {
      final picked = pickLocaleText(rawTitle, lang);
      if (picked.isNotEmpty) return picked;
    }
    final t = (notificationType ?? '').toLowerCase();
    if (ticketId != null || t.contains('ticket')) {
      return lang == 'ar' ? 'تحديث تذكرة الدعم الفني' : 'Support Ticket Update';
    }
    if (t.contains('newvendororder') || (vendorOrderId != null && status == 'pending' && title.toLowerCase().contains('new order'))) {
      return lang == 'ar' ? 'طلب مصنع جديد' : 'New Factory Order Received';
    }
    if (t.contains('orderplaced')) {
      return lang == 'ar' ? 'تم إنشاء الطلب بنجاح' : 'Order Placed Successfully';
    }
    if (t.contains('orderstatus') || (orderId != null && status != null)) {
      return lang == 'ar' ? 'تحديث حالة الطلب' : 'Order Status Updated';
    }
    if (t.contains('product_publication') || t.contains('productpublication')) {
      if (decision == 'approved') return lang == 'ar' ? 'تم اعتماد ونشر المنتج' : 'Product Publication Approved';
      if (decision == 'rejected') return lang == 'ar' ? 'تم رفض نشر المنتج' : 'Product Publication Rejected';
      return lang == 'ar' ? 'مطلوب تعديلات على المنتج' : 'Changes Requested on Product';
    }
    if (t.contains('catalog_publication') || t.contains('catalogpublication')) {
      if (decision == 'published') return lang == 'ar' ? 'تم اعتماد ونشر الكتالوج' : 'Catalog Approved & Published';
      if (decision == 'rejected') return lang == 'ar' ? 'تم رفض نشر الكتالوج' : 'Catalog Publication Rejected';
      return lang == 'ar' ? 'مطلوب تعديلات على الكتالوج' : 'Changes Requested on Catalog';
    }
    if (t.contains('ai_processing_completed') || t.contains('aiprocessingcompleted')) {
      return lang == 'ar' ? 'اكتملت معالجة الصور بالذكاء الاصطناعي' : 'AI Processing Completed';
    }
    if (t.contains('ai_processing_failed') || t.contains('aiprocessingfailed')) {
      return lang == 'ar' ? 'تعذرت معالجة الصور بالذكاء الاصطناعي' : 'AI Processing Failed';
    }
    if (t.contains('ai_credits') || t.contains('aicredits')) {
      return lang == 'ar' ? 'نفاد رصيد الذكاء الاصطناعي' : 'AI Credits Alert';
    }
    if (withdrawalId != null || t.contains('withdrawal')) {
      if (status == 'approved') return lang == 'ar' ? 'تمت الموافقة على طلب السحب' : 'Withdrawal Request Approved';
      if (status == 'rejected') return lang == 'ar' ? 'تم رفض طلب السحب' : 'Withdrawal Request Rejected';
      return lang == 'ar' ? 'تحديث طلب السحب' : 'Withdrawal Request Updated';
    }
    if (t.contains('inventoryalert') || t.contains('inventory_alert')) {
      return lang == 'ar' ? 'تنبيه مخزون المنتج' : 'Inventory Alert';
    }
    if (inquiryId != null || t.contains('inquiry')) {
      return lang == 'ar' ? 'طلب تسعير / استفسار جديد' : 'New RFQ / Inquiry';
    }
    return title;
  }

  String localizedBody(String lang) {
    if (rawBody is Map) {
      final picked = pickLocaleText(rawBody, lang);
      if (picked.isNotEmpty) return picked;
    }
    final t = (notificationType ?? '').toLowerCase();
    if (ticketId != null || t.contains('ticket')) {
      return lang == 'ar'
          ? 'تحديث جديد على التذكرة رقم #$ticketId — اضغط لفتح المحادثة.'
          : 'New activity on support ticket #$ticketId — tap to open chat.';
    }
    if (t.contains('newvendororder') || (vendorOrderId != null && status == 'pending' && title.toLowerCase().contains('new order'))) {
      return lang == 'ar'
          ? 'تم استلام طلب جملة جديد رقم #${vendorOrderId ?? orderId}.'
          : 'A new wholesale order #${vendorOrderId ?? orderId} has been placed.';
    }
    if (t.contains('orderplaced') && orderId != null) {
      return lang == 'ar'
          ? 'تم تسجيل طلبك رقم #$orderId بنجاح.'
          : 'Your order #$orderId has been created successfully.';
    }
    if ((t.contains('orderstatus') || status != null) && orderId != null) {
      final stText = _statusLabel(status ?? '', lang);
      return lang == 'ar'
          ? 'تم تغيير حالة الطلب #$orderId${vendorOrderId != null ? ' (طلب المصنع #$vendorOrderId)' : ''} إلى $stText.'
          : 'Order #$orderId${vendorOrderId != null ? ' (Vendor order #$vendorOrderId)' : ''} status changed to $stText.';
    }
    if ((t.contains('withdrawal') || withdrawalId != null) && withdrawalId != null) {
      final stText = status != null ? _statusLabel(status!, lang) : '';
      final amt = amount != null ? ' (${amount!.toStringAsFixed(0)})' : '';
      return lang == 'ar'
          ? 'حالة طلب السحب #$withdrawalId$amt: $stText'
          : 'Withdrawal request #$withdrawalId$amt status: $stText';
    }
    return body;
  }

  factory NotificationItemModel.fromJson(Map<String, dynamic> j) {
    final data = j['data'] is Map ? Map<String, dynamic>.from(j['data'] as Map) : const <String, dynamic>{};
    final rawType = (j['type'] ?? data['type'] ?? '').toString();
    final rawTitle = j['title_translations'] ??
        (data['title'] is Map ? data['title'] : null) ??
        j['title'] ??
        data['title'] ??
        data['subject'];
    final rawBody = j['message_translations'] ??
        (data['message'] is Map ? data['message'] : null) ??
        j['message'] ??
        data['message'] ??
        data['body'] ??
        j['body'];
    final enTitle = pickLocaleText(rawTitle, 'en');
    return NotificationItemModel(
      id: (j['id'] ?? '').toString(),
      title: enTitle.isNotEmpty ? enTitle : 'DFW',
      body: pickLocaleText(rawBody, 'en'),
      rawTitle: rawTitle,
      rawBody: rawBody,
      notificationType: rawType.isEmpty ? null : rawType,
      orderId: toIntOrNull(data['order_id']),
      vendorOrderId: toIntOrNull(data['vendor_order_id']),
      ticketId: toIntOrNull(data['ticket_id']),
      productId: toIntOrNull(data['product_id']),
      catalogId: toIntOrNull(data['catalog_id']),
      withdrawalId: toIntOrNull(data['withdrawal_id']),
      inquiryId: toIntOrNull(data['inquiry_id']),
      status: data['status']?.toString(),
      decision: data['decision']?.toString(),
      amount: toDoubleOrNull(data['amount']),
      targetUrl: data['url']?.toString(),
      isRead: j['is_read'] == true || j['read_at'] != null,
      createdAt: j['created_at']?.toString(),
    );
  }
}

class PlanModel {
  final int id;
  final String slug;
  final dynamic rawName;
  final String description;
  final double amount;
  final String currency;
  final int durationDays;
  final int maxProductsCount;
  final bool canFeatureProducts;
  final bool isFeatured;

  const PlanModel({
    required this.id,
    required this.slug,
    required this.rawName,
    required this.description,
    required this.amount,
    required this.currency,
    required this.durationDays,
    required this.maxProductsCount,
    required this.canFeatureProducts,
    required this.isFeatured,
  });

  String name(String lang) => pickLocaleText(rawName, lang);

  factory PlanModel.fromJson(Map<String, dynamic> j) {
    return PlanModel(
      id: toIntValue(j['id']),
      slug: (j['slug'] ?? '').toString(),
      rawName: j['name'],
      description: (j['description'] ?? '').toString(),
      amount: toDoubleOrNull(j['amount']) ?? 0,
      currency: (j['currency'] ?? 'EGP').toString(),
      durationDays: toIntValue(j['duration_days']),
      maxProductsCount: toIntValue(j['max_products_count']),
      canFeatureProducts: j['can_feature_products'] == true,
      isFeatured: j['is_featured'] == true,
    );
  }
}

class TicketMessageModel {
  final int id;
  final int ticketId;
  final String senderType; // 'user' | 'admin'
  final String senderName;
  final String? senderEmail;
  final String? senderRole;
  final String message;
  final List<String> attachments;
  final String? createdAt;
  final String? updatedAt;

  const TicketMessageModel({
    required this.id,
    this.ticketId = 0,
    required this.senderType,
    required this.senderName,
    this.senderEmail,
    this.senderRole,
    required this.message,
    this.attachments = const [],
    this.createdAt,
    this.updatedAt,
  });

  bool get isAdmin => senderType.toLowerCase() == 'admin';

  factory TicketMessageModel.fromJson(Map<String, dynamic> j) {
    final senderMap = j['sender'] is Map ? Map<String, dynamic>.from(j['sender'] as Map) : null;
    final attachList = <String>[];
    if (j['attachments'] is List) {
      for (final a in (j['attachments'] as List)) {
        final s = a?.toString().trim() ?? '';
        if (s.isNotEmpty) attachList.add(s);
      }
    }
    String role = '';
    if (senderMap?['roles'] is List && (senderMap!['roles'] as List).isNotEmpty) {
      role = (senderMap['roles'] as List).first.toString();
    }
    final sType = (j['sender_type'] ?? (role.contains('admin') ? 'admin' : 'user')).toString();
    return TicketMessageModel(
      id: toIntValue(j['id']),
      ticketId: toIntValue(j['ticket_id']),
      senderType: sType,
      senderName: (senderMap?['name'] ?? j['sender_name'] ?? (sType == 'admin' ? 'Admin' : 'You')).toString(),
      senderEmail: senderMap?['email']?.toString(),
      senderRole: role.isEmpty ? null : role,
      message: (j['message'] ?? j['body'] ?? '').toString(),
      attachments: attachList,
      createdAt: j['created_at']?.toString(),
      updatedAt: j['updated_at']?.toString(),
    );
  }
}

class TicketModel {
  final int id;
  final int? userId;
  final int? vendorId;
  final String subject;
  final String status;
  final String? ticketFrom;
  final String? description;
  final List<String> attachments;
  final String? createdAt;
  final String? updatedAt;
  final int messagesCount;
  final List<TicketMessageModel> messages;

  const TicketModel({
    required this.id,
    this.userId,
    this.vendorId,
    required this.subject,
    required this.status,
    this.ticketFrom,
    this.description,
    this.attachments = const [],
    this.createdAt,
    this.updatedAt,
    this.messagesCount = 0,
    this.messages = const [],
  });

  bool get isPending => status.toLowerCase().trim() == 'pending';

  factory TicketModel.fromJson(Map<String, dynamic> j) {
    final msgs = <TicketMessageModel>[];
    if (j['messages'] is List) {
      for (final m in (j['messages'] as List)) {
        if (m is Map) msgs.add(TicketMessageModel.fromJson(Map<String, dynamic>.from(m)));
      }
    }
    final attach = <String>[];
    if (j['attachments'] is List) {
      for (final a in (j['attachments'] as List)) {
        final s = a?.toString().trim() ?? '';
        if (s.isNotEmpty) attach.add(s);
      }
    }
    return TicketModel(
      id: toIntValue(j['id']),
      userId: toIntOrNull(j['user_id']),
      vendorId: toIntOrNull(j['vendor_id']),
      subject: (j['subject'] ?? j['title'] ?? '').toString(),
      status: (j['status'] ?? 'pending').toString(),
      ticketFrom: j['ticket_from']?.toString(),
      description: (j['description'] ?? j['message'])?.toString(),
      attachments: attach,
      createdAt: j['created_at']?.toString(),
      updatedAt: j['updated_at']?.toString(),
      messagesCount: toIntValue(j['messages_count'], msgs.length),
      messages: msgs,
    );
  }
}
