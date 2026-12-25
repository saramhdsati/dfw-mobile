import 'account_models.dart';
import 'json_helpers.dart';
import 'order_models.dart';
import 'product_models.dart';

class VendorDashboardModel {
  final int totalProducts;
  final int activeProducts;
  final int pendingProducts;
  final int todayOrders;
  final double todayRevenue;
  final int monthOrders;
  final double monthRevenue;
  final double monthCommission;
  final double monthNetEarnings;
  final int monthDelivered;
  final double yearRevenue;
  final double yearNetEarnings;
  final int pendingOrders;
  final int pendingWithdrawals;
  final double pendingWithdrawalsTotal;
  final double walletBalance;
  final int aiRemainingCredits;
  final int aiTotalCredits;
  final int aiUsedCredits;
  final int aiPendingReviewProducts;
  final int catalogsTotal;
  final int catalogsPending;
  final int catalogsPublished;
  final int catalogsChangesRequested;
  final String subscriptionStatus;
  final String? subscriptionEndDate;
  final PlanModel? activePlan;
  final bool isDemo;
  final bool demoActive;
  final bool demoExpired;
  final String? demoExpiresAt;
  final BranchModel? branch;
  final List<VendorOrderModel> recentOrders;

  const VendorDashboardModel({
    required this.totalProducts,
    required this.activeProducts,
    required this.pendingProducts,
    required this.todayOrders,
    required this.todayRevenue,
    required this.monthOrders,
    required this.monthRevenue,
    required this.monthCommission,
    required this.monthNetEarnings,
    required this.monthDelivered,
    required this.yearRevenue,
    required this.yearNetEarnings,
    required this.pendingOrders,
    required this.pendingWithdrawals,
    required this.pendingWithdrawalsTotal,
    required this.walletBalance,
    required this.aiRemainingCredits,
    required this.aiTotalCredits,
    required this.aiUsedCredits,
    required this.aiPendingReviewProducts,
    required this.catalogsTotal,
    required this.catalogsPending,
    required this.catalogsPublished,
    required this.catalogsChangesRequested,
    required this.subscriptionStatus,
    this.subscriptionEndDate,
    this.activePlan,
    required this.isDemo,
    required this.demoActive,
    required this.demoExpired,
    this.demoExpiresAt,
    this.branch,
    this.recentOrders = const [],
  });

  factory VendorDashboardModel.fromJson(Map<String, dynamic> j) {
    final ai = j['ai_credits'] is Map ? j['ai_credits'] as Map : const {};
    final cats = j['catalogs'] is Map ? j['catalogs'] as Map : const {};
    final sub = j['subscription'] is Map ? j['subscription'] as Map : const {};
    final demo = j['demo_trial'] is Map ? j['demo_trial'] as Map : const {};
    final planMap = sub['plan'] is Map ? Map<String, dynamic>.from(sub['plan'] as Map) : null;
    final branchMap = j['branch'] is Map ? Map<String, dynamic>.from(j['branch'] as Map) : null;

    final orders = <VendorOrderModel>[];
    if (j['recent_orders'] is List) {
      for (final o in (j['recent_orders'] as List)) {
        if (o is Map) orders.add(VendorOrderModel.fromJson(Map<String, dynamic>.from(o)));
      }
    }

    return VendorDashboardModel(
      totalProducts: toIntValue(j['total_products']),
      activeProducts: toIntValue(j['active_products']),
      pendingProducts: toIntValue(j['pending_products']),
      todayOrders: toIntValue(j['today_orders']),
      todayRevenue: toDoubleOrNull(j['today_revenue']) ?? 0,
      monthOrders: toIntValue(j['month_orders']),
      monthRevenue: toDoubleOrNull(j['month_revenue']) ?? 0,
      monthCommission: toDoubleOrNull(j['month_commission']) ?? 0,
      monthNetEarnings: toDoubleOrNull(j['month_net_earnings']) ?? 0,
      monthDelivered: toIntValue(j['month_delivered']),
      yearRevenue: toDoubleOrNull(j['year_revenue']) ?? 0,
      yearNetEarnings: toDoubleOrNull(j['year_net_earnings']) ?? 0,
      pendingOrders: toIntValue(j['pending_orders']),
      pendingWithdrawals: toIntValue(j['pending_withdrawals']),
      pendingWithdrawalsTotal: toDoubleOrNull(j['pending_withdrawals_total']) ?? 0,
      walletBalance: toDoubleOrNull(j['wallet_balance']) ?? 0,
      aiRemainingCredits: toIntValue(ai['remaining_credits'] ?? ai['remaining']),
      aiTotalCredits: toIntValue(ai['total_credits'] ?? ai['total']),
      aiUsedCredits: toIntValue(ai['used_credits'] ?? ai['used']),
      aiPendingReviewProducts: toIntValue(j['ai_pending_review_products']),
      catalogsTotal: toIntValue(cats['total']),
      catalogsPending: toIntValue(cats['pending']),
      catalogsPublished: toIntValue(cats['published']),
      catalogsChangesRequested: toIntValue(cats['changes_requested']),
      subscriptionStatus: (sub['status'] ?? 'none').toString(),
      subscriptionEndDate: sub['end_date']?.toString(),
      activePlan: planMap != null ? PlanModel.fromJson(planMap) : null,
      isDemo: demo['is_demo'] == true,
      demoActive: demo['is_active'] == true,
      demoExpired: demo['is_expired'] == true,
      demoExpiresAt: demo['expires_at']?.toString(),
      branch: branchMap != null ? BranchModel.fromJson(branchMap) : null,
      recentOrders: orders,
    );
  }
}

class VendorInquiryModel {
  final int id;
  final String type;
  final String status;
  final String name;
  final String email;
  final String? phone;
  final String? company;
  final String subject;
  final String message;
  final String? adminNotes;
  final String? createdAt;

  const VendorInquiryModel({
    required this.id,
    required this.type,
    required this.status,
    required this.name,
    required this.email,
    this.phone,
    this.company,
    required this.subject,
    required this.message,
    this.adminNotes,
    this.createdAt,
  });

  factory VendorInquiryModel.fromJson(Map<String, dynamic> j) {
    return VendorInquiryModel(
      id: toIntValue(j['id']),
      type: (j['type'] ?? 'contact').toString(),
      status: (j['status'] ?? 'new').toString(),
      name: (j['name'] ?? '').toString(),
      email: (j['email'] ?? '').toString(),
      phone: j['phone']?.toString(),
      company: j['company']?.toString(),
      subject: (j['subject'] ?? '').toString(),
      message: (j['message'] ?? '').toString(),
      adminNotes: j['admin_notes']?.toString(),
      createdAt: j['created_at']?.toString(),
    );
  }
}

class VendorWithdrawalModel {
  final int id;
  final double amount;
  final String status;
  final String? method;
  final String? notes;
  final String? createdAt;

  const VendorWithdrawalModel({
    required this.id,
    required this.amount,
    required this.status,
    this.method,
    this.notes,
    this.createdAt,
  });

  factory VendorWithdrawalModel.fromJson(Map<String, dynamic> j) {
    return VendorWithdrawalModel(
      id: toIntValue(j['id']),
      amount: toDoubleOrNull(j['amount']) ?? 0,
      status: (j['status'] ?? 'pending').toString(),
      method: j['method']?.toString(),
      notes: j['notes']?.toString(),
      createdAt: j['created_at']?.toString(),
    );
  }
}

class VendorCatalogItemModel {
  final int id;
  final String title;
  final String? subtitle;
  final String status;
  final String? season;
  final int? year;
  final int pagesCount;
  final String? previewToken;
  final String? shareToken;
  final String? publicUrl;
  final String? previewUrl;
  final String? coverUrl;
  final String? adminNotes;
  final String? rejectionReason;

  const VendorCatalogItemModel({
    required this.id,
    required this.title,
    this.subtitle,
    required this.status,
    this.season,
    this.year,
    required this.pagesCount,
    this.previewToken,
    this.shareToken,
    this.publicUrl,
    this.previewUrl,
    this.coverUrl,
    this.adminNotes,
    this.rejectionReason,
  });

  factory VendorCatalogItemModel.fromJson(Map<String, dynamic> j) {
    return VendorCatalogItemModel(
      id: toIntValue(j['id']),
      title: (j['title'] ?? '').toString(),
      subtitle: j['subtitle']?.toString(),
      status: (j['status'] ?? 'draft').toString(),
      season: j['season']?.toString(),
      year: toIntOrNull(j['year']),
      pagesCount: toIntValue(j['pages_count']),
      previewToken: j['preview_token']?.toString(),
      shareToken: j['share_token']?.toString(),
      publicUrl: j['public_url']?.toString(),
      previewUrl: j['preview_url']?.toString(),
      coverUrl: (j['cover_url'] ?? j['cover_thumb_url'])?.toString(),
      adminNotes: j['admin_notes']?.toString(),
      rejectionReason: j['rejection_reason']?.toString(),
    );
  }
}
