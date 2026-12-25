import '../models.dart';
import 'api_base.dart';
import 'auth_account_api.dart';

mixin VendorApiMixin on DfwApiBase, AuthAccountApiMixin {
  Future<void> vendorLogin(String emailOrPhone, String password) async {
    final res = await request('POST', '/vendor/auth/login', payload: {
      'login': emailOrPhone,
      'password': password,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final token = data['token']?.toString();
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (token == null || token.isEmpty) {
      throw ApiException('Login token missing');
    }
    await state.setAuth(token, user, loginHint: emailOrPhone);
  }

  Future<Map<String, dynamic>> vendorRegister({
    required String ownerName,
    required String ownerEmail,
    required String ownerPhone,
    required String ownerPassword,
    required String ownerPasswordConfirmation,
    required String nameEn,
    String? nameAr,
    String? address,
    bool startTrial = true,
  }) async {
    final res = await request('POST', '/vendor/auth/register', payload: {
      'owner_name': ownerName,
      'owner_email': ownerEmail,
      'owner_phone': ownerPhone,
      'owner_password': ownerPassword,
      'owner_password_confirmation': ownerPasswordConfirmation,
      'name': {'en': nameEn, if (nameAr != null && nameAr.isNotEmpty) 'ar': nameAr},
      if (address != null && address.isNotEmpty) 'address': address,
      'start_trial': startTrial,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final token = data['token']?.toString();
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (token != null && token.isNotEmpty) {
      await state.setAuth(token, user, loginHint: ownerEmail);
    }
    return data;
  }

  Future<VendorDashboardModel> getVendorDashboard() async {
    final res = await request('GET', '/vendor/dashboard');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return VendorDashboardModel.fromJson(data);
  }

  Future<Map<String, dynamic>> getVendorProfile() async {
    final res = await request('GET', '/vendor/profile');
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
  }

  Future<VendorModel> updateVendorProfile({
    required String nameEn,
    required String nameAr,
    String? phone,
    String? address,
    String? shortDescEn,
    String? shortDescAr,
    String? descEn,
    String? descAr,
    int? foundedYear,
    List<int>? categories,
    String? imagePath,
  }) async {
    final Map<String, dynamic> res;
    if (imagePath != null && imagePath.isNotEmpty) {
      final fields = <String, String>{
        'name[en]': nameEn,
        'name[ar]': nameAr.isNotEmpty ? nameAr : nameEn,
        'phone': ?phone,
        'address': ?address,
        'short_description[en]': ?shortDescEn,
        'short_description[ar]': ?shortDescAr,
        'description[en]': ?descEn,
        'description[ar]': ?descAr,
        if (foundedYear != null) 'founded_year': '$foundedYear',
      };
      if (categories != null) {
        for (int i = 0; i < categories.length; i++) {
          fields['categories[$i]'] = '${categories[i]}';
        }
      }
      res = await sendMultipart('/vendor/profile', fields: fields, singleFiles: {'image': imagePath});
    } else {
      res = await request('POST', '/vendor/profile', payload: {
        'name': {'en': nameEn, 'ar': nameAr.isNotEmpty ? nameAr : nameEn},
        'phone': ?phone,
        'address': ?address,
        if (shortDescEn != null || shortDescAr != null)
          'short_description': {'en': ?shortDescEn, 'ar': ?shortDescAr},
        if (descEn != null || descAr != null)
          'description': {'en': ?descEn, 'ar': ?descAr},
        'founded_year': ?foundedYear,
        'categories': ?categories,
      });
    }
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    await refreshUser().catchError((_) => <String, dynamic>{});
    return VendorModel.fromJson(data);
  }

  Future<List<VendorOrderModel>> getVendorOrders({
    String search = '',
    String status = '',
    int page = 1,
  }) async {
    final res = await request('GET', '/vendor/orders', params: {
      'search': search,
      'status': status,
      'page': page.toString(),
      'per_page': '25',
    });
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => VendorOrderModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<VendorOrderModel> getVendorOrder(int vendorOrderId) async {
    final res = await request('GET', '/vendor/orders/$vendorOrderId');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return VendorOrderModel.fromJson(data);
  }

  Future<VendorOrderModel> updateVendorOrderStatus(int vendorOrderId, String status) async {
    final res = await request('POST', '/vendor/orders/$vendorOrderId/update-status', payload: {'status': status});
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return VendorOrderModel.fromJson(data);
  }

  Future<List<ProductModel>> getVendorProducts({
    String search = '',
    String status = '',
    String approvalStatus = '',
    int page = 1,
  }) async {
    final res = await request('GET', '/vendor/products', params: {
      'search': search,
      'status': status,
      'approval_status': approvalStatus,
      'page': page.toString(),
      'per_page': '30',
    });
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<Map<String, dynamic>> getVendorProductDetail(int productId) async {
    final res = await request('GET', '/vendor/products/$productId');
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
  }

  Future<ProductModel> createVendorProduct({
    String type = 'simple',
    required String nameEn,
    String? nameAr,
    String? descriptionEn,
    String? descriptionAr,
    String? sku,
    String? slug,
    required double price,
    double? discount,
    String? discountType,
    int moq = 1,
    List<int>? categories,
    List<String>? sizes,
    List<Map<String, dynamic>>? wholesaleTiers,
    Map<int, int>? branchStocks,
    bool isActive = true,
    bool isFeatured = false,
    bool isNew = false,
    bool isBookable = false,
    String? thumbnailPath,
    List<String>? imagePaths,
    String? sourceFrontPath,
    String? sourceBackPath,
    String? sourceSidePath,
    List<String>? sourceExtraPaths,
  }) {
    return _submitVendorProduct(
      '/vendor/products',
      type: type,
      nameEn: nameEn,
      nameAr: nameAr,
      descriptionEn: descriptionEn,
      descriptionAr: descriptionAr,
      sku: sku,
      slug: slug,
      price: price,
      discount: discount,
      discountType: discountType,
      moq: moq,
      categories: categories,
      sizes: sizes,
      wholesaleTiers: wholesaleTiers,
      branchStocks: branchStocks,
      isActive: isActive,
      isFeatured: isFeatured,
      isNew: isNew,
      isBookable: isBookable,
      thumbnailPath: thumbnailPath,
      imagePaths: imagePaths,
      sourceFrontPath: sourceFrontPath,
      sourceBackPath: sourceBackPath,
      sourceSidePath: sourceSidePath,
      sourceExtraPaths: sourceExtraPaths,
    );
  }

  Future<ProductModel> updateVendorProduct(
    int productId, {
    String type = 'simple',
    required String nameEn,
    String? nameAr,
    String? descriptionEn,
    String? descriptionAr,
    String? sku,
    String? slug,
    required double price,
    double? discount,
    String? discountType,
    int moq = 1,
    List<int>? categories,
    List<String>? sizes,
    List<Map<String, dynamic>>? wholesaleTiers,
    Map<int, int>? branchStocks,
    bool isActive = true,
    bool isFeatured = false,
    bool isNew = false,
    bool isBookable = false,
    String? thumbnailPath,
    List<String>? imagePaths,
    String? sourceFrontPath,
    String? sourceBackPath,
    String? sourceSidePath,
    List<String>? sourceExtraPaths,
  }) {
    return _submitVendorProduct(
      '/vendor/products/$productId',
      type: type,
      nameEn: nameEn,
      nameAr: nameAr,
      descriptionEn: descriptionEn,
      descriptionAr: descriptionAr,
      sku: sku,
      slug: slug,
      price: price,
      discount: discount,
      discountType: discountType,
      moq: moq,
      categories: categories,
      sizes: sizes,
      wholesaleTiers: wholesaleTiers,
      branchStocks: branchStocks,
      isActive: isActive,
      isFeatured: isFeatured,
      isNew: isNew,
      isBookable: isBookable,
      thumbnailPath: thumbnailPath,
      imagePaths: imagePaths,
      sourceFrontPath: sourceFrontPath,
      sourceBackPath: sourceBackPath,
      sourceSidePath: sourceSidePath,
      sourceExtraPaths: sourceExtraPaths,
    );
  }

  Future<ProductModel> _submitVendorProduct(
    String path, {
    required String type,
    required String nameEn,
    String? nameAr,
    String? descriptionEn,
    String? descriptionAr,
    String? sku,
    String? slug,
    required double price,
    double? discount,
    String? discountType,
    int moq = 1,
    List<int>? categories,
    List<String>? sizes,
    List<Map<String, dynamic>>? wholesaleTiers,
    Map<int, int>? branchStocks,
    bool isActive = true,
    bool isFeatured = false,
    bool isNew = false,
    bool isBookable = false,
    String? thumbnailPath,
    List<String>? imagePaths,
    String? sourceFrontPath,
    String? sourceBackPath,
    String? sourceSidePath,
    List<String>? sourceExtraPaths,
  }) async {
    final hasFiles = (thumbnailPath != null && thumbnailPath.isNotEmpty) ||
        (sourceFrontPath != null && sourceFrontPath.isNotEmpty) ||
        (sourceBackPath != null && sourceBackPath.isNotEmpty) ||
        (sourceSidePath != null && sourceSidePath.isNotEmpty) ||
        (imagePaths != null && imagePaths.isNotEmpty) ||
        (sourceExtraPaths != null && sourceExtraPaths.isNotEmpty);

    if (!hasFiles) {
      final res = await request('POST', path, payload: {
        'type': type,
        'name': {'en': nameEn, 'ar': (nameAr != null && nameAr.isNotEmpty) ? nameAr : nameEn},
        if (descriptionEn != null || descriptionAr != null)
          'description': {'en': ?descriptionEn, 'ar': ?descriptionAr},
        if (sku != null && sku.isNotEmpty) 'sku': sku,
        if (slug != null && slug.isNotEmpty) 'slug': slug,
        'price': price,
        'discount': ?discount,
        if (discountType != null && discountType.isNotEmpty) 'discount_type': discountType,
        'moq': moq,
        if (categories != null && categories.isNotEmpty) 'categories': categories,
        if (sizes != null && sizes.isNotEmpty) 'sizes': sizes,
        if (wholesaleTiers != null && wholesaleTiers.isNotEmpty) 'wholesale_tiers': wholesaleTiers,
        if (branchStocks != null && branchStocks.isNotEmpty)
          'branch_stocks': {for (final e in branchStocks.entries) '${e.key}': e.value},
        'is_active': isActive,
        'is_featured': isFeatured,
        'is_new': isNew,
        'is_bookable': isBookable,
      });
      final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
      return ProductModel.fromJson(data);
    }

    final fields = <String, String>{
      'type': type,
      'name[en]': nameEn,
      'name[ar]': (nameAr != null && nameAr.isNotEmpty) ? nameAr : nameEn,
      if (descriptionEn != null && descriptionEn.isNotEmpty) 'description[en]': descriptionEn,
      if (descriptionAr != null && descriptionAr.isNotEmpty) 'description[ar]': descriptionAr,
      if (sku != null && sku.isNotEmpty) 'sku': sku,
      if (slug != null && slug.isNotEmpty) 'slug': slug,
      'price': '$price',
      if (discount != null) 'discount': '$discount',
      if (discountType != null && discountType.isNotEmpty) 'discount_type': discountType,
      'moq': '$moq',
      'is_active': isActive ? '1' : '0',
      'is_featured': isFeatured ? '1' : '0',
      'is_new': isNew ? '1' : '0',
      'is_bookable': isBookable ? '1' : '0',
    };
    if (categories != null) {
      for (int i = 0; i < categories.length; i++) {
        fields['categories[$i]'] = '${categories[i]}';
      }
    }
    if (sizes != null) {
      for (int i = 0; i < sizes.length; i++) {
        fields['sizes[$i]'] = sizes[i];
      }
    }
    if (wholesaleTiers != null) {
      for (int i = 0; i < wholesaleTiers.length; i++) {
        final tier = wholesaleTiers[i];
        fields['wholesale_tiers[$i][min_qty]'] = '${tier['min_qty'] ?? 1}';
        if (tier['max_qty'] != null) fields['wholesale_tiers[$i][max_qty]'] = '${tier['max_qty']}';
        fields['wholesale_tiers[$i][price]'] = '${tier['price'] ?? 0}';
        if (tier['label'] != null && tier['label'].toString().isNotEmpty) {
          fields['wholesale_tiers[$i][label]'] = tier['label'].toString();
        }
      }
    }
    if (branchStocks != null) {
      branchStocks.forEach((branchId, qty) => fields['branch_stocks[$branchId]'] = '$qty');
    }

    final body = await sendMultipart(
      path,
      fields: fields,
      singleFiles: {
        'thumbnail': ?thumbnailPath,
        'source_front': ?sourceFrontPath,
        'source_back': ?sourceBackPath,
        'source_side': ?sourceSidePath,
      },
      multiFiles: {
        'images[]': ?imagePaths,
        'source_extras[]': ?sourceExtraPaths,
      },
      timeout: const Duration(seconds: 45),
    );
    final data = body['data'] is Map ? Map<String, dynamic>.from(body['data'] as Map) : <String, dynamic>{};
    return ProductModel.fromJson(data);
  }

  Future<void> deleteVendorProduct(int productId) async {
    await request('DELETE', '/vendor/products/$productId');
  }

  Future<ProductModel> toggleVendorProductActive(int productId) async {
    final res = await request('POST', '/vendor/products/$productId/toggle-active', payload: {});
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return ProductModel.fromJson(data);
  }

  Future<void> updateVendorBranchStock({
    required int productId,
    required int branchId,
    required int quantity,
  }) async {
    await request('POST', '/vendor/products/$productId/update-branch-stock', payload: {
      'branch_id': branchId,
      'type': 'simple',
      'quantity': quantity,
    });
  }

  Future<List<VendorInquiryModel>> getVendorInquiries({String status = '', String type = '', String search = ''}) async {
    final res = await request('GET', '/vendor/inquiries', params: {'status': status, 'type': type, 'search': search, 'per_page': '30'});
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => VendorInquiryModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<VendorInquiryModel> updateVendorInquiryStatus(int inquiryId, String status, {String? notes}) async {
    final res = await request('POST', '/vendor/inquiries/$inquiryId/status', payload: {'status': status, 'notes': ?notes});
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return VendorInquiryModel.fromJson(data);
  }

  Future<List<BranchModel>> getVendorBranches() async {
    final res = await request('GET', '/vendor/branches');
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => BranchModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<BranchModel> createVendorBranch({
    required String nameEn,
    String? nameAr,
    required String address,
    String? phone,
    bool isActive = true,
  }) async {
    final res = await request('POST', '/vendor/branches', payload: {
      'name': {'en': nameEn, 'ar': (nameAr != null && nameAr.isNotEmpty) ? nameAr : nameEn},
      'address': address,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'is_active': isActive,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return BranchModel.fromJson(data);
  }

  Future<void> toggleVendorBranchActive(int branchId) async {
    await request('POST', '/vendor/branches/$branchId/toggle-active', payload: {});
  }

  Future<void> deleteVendorBranch(int branchId) async {
    await request('DELETE', '/vendor/branches/$branchId');
  }

  Future<({double availableBalance, List<VendorWithdrawalModel> withdrawals})> getVendorWithdrawals() async {
    final res = await request('GET', '/vendor/withdrawals', params: {'per_page': '30'});
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final rawList = data['withdrawals'];
    final list = rawList is List
        ? rawList.whereType<Map>().map((e) => VendorWithdrawalModel.fromJson(Map<String, dynamic>.from(e))).toList()
        : <VendorWithdrawalModel>[];
    return (availableBalance: toDoubleOrNull(data['available_balance']) ?? 0, withdrawals: list);
  }

  Future<double> createVendorWithdrawal({required double amount, String? method, String? notes}) async {
    final res = await request('POST', '/vendor/withdrawals', payload: {
      'amount': amount,
      if (method != null && method.isNotEmpty) 'method': method,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return toDoubleOrNull(data['available_balance']) ?? 0;
  }

  Future<Map<String, dynamic>> getVendorSubscriptions() async {
    final res = await request('GET', '/vendor/subscriptions');
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
  }

  Future<void> subscribeVendorPlan(int planId, {bool immediate = true}) async {
    await request('POST', '/vendor/plans/subscribe', payload: {'plan_id': planId, 'immediate': immediate});
  }

  Future<Map<String, dynamic>> getVendorReportSummary({String preset = '30d'}) async {
    final res = await request('GET', '/vendor/reports/summary', params: {'preset': preset});
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
  }

  Future<List<VendorCatalogItemModel>> getVendorCatalogs({String status = ''}) async {
    final res = await request('GET', '/vendor/catalogs', params: {'status': status, 'per_page': '30'});
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => VendorCatalogItemModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<void> publishVendorCatalog(int catalogId) async {
    await request('POST', '/vendor/catalogs/$catalogId/publish', payload: {});
  }

  Future<void> unpublishVendorCatalog(int catalogId) async {
    await request('POST', '/vendor/catalogs/$catalogId/unpublish', payload: {});
  }
}
