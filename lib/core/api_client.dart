import 'dart:convert';
import 'package:http/http.dart' as http;
import 'app_state.dart';
import 'models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class DfwApiClient {
  final AppState state;

  DfwApiClient(this.state);

  Map<String, String> _headers() {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Accept-Language': state.lang,
    };
    if (state.token != null && state.token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${state.token}';
    }
    return headers;
  }

  Uri _buildUri(String path, [Map<String, String?>? params]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('${state.apiBaseUrl}$cleanPath');
    if (params == null || params.isEmpty) return uri;
    final filtered = <String, String>{};
    params.forEach((k, v) {
      if (v != null && v.isNotEmpty) filtered[k] = v;
    });
    return uri.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String?>? params,
    Map<String, dynamic>? payload,
  }) async {
    final uri = _buildUri(path, params);
    final headers = {
      ..._headers(),
      if (payload != null) 'Content-Type': 'application/json',
    };
    final encoded = payload != null ? jsonEncode(payload) : null;
    late http.Response res;
    switch (method) {
      case 'GET':
        res = await http.get(uri, headers: headers).timeout(const Duration(seconds: 15));
        break;
      case 'POST':
        res = await http.post(uri, headers: headers, body: encoded).timeout(const Duration(seconds: 15));
        break;
      case 'PUT':
        res = await http.put(uri, headers: headers, body: encoded).timeout(const Duration(seconds: 15));
        break;
      case 'PATCH':
        res = await http.patch(uri, headers: headers, body: encoded).timeout(const Duration(seconds: 15));
        break;
      case 'DELETE':
        res = await http.delete(uri, headers: headers, body: encoded).timeout(const Duration(seconds: 15));
        break;
      default:
        throw ApiException('Unsupported HTTP method $method');
    }

    final body = _decode(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      String msg = body['message']?.toString() ?? 'Request failed (${res.statusCode})';
      if (body['errors'] is Map && (body['errors'] as Map).isNotEmpty) {
        final first = (body['errors'] as Map).values.first;
        if (first is List && first.isNotEmpty) {
          msg = first.first.toString();
        }
      }
      throw ApiException(msg, res.statusCode);
    }
    return body;
  }

  Map<String, dynamic> _decode(String raw) {
    if (raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    } catch (_) {
      return {};
    }
  }

  // ==================== PUBLIC / DISCOVERY ====================

  Future<Map<String, dynamic>> getPublicSettings() async {
    final res = await _request('GET', '/settings/public');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    state.setPublicSettings(data);
    return data;
  }

  Future<Map<String, dynamic>> getPolicies() async {
    final res = await _request('GET', '/policies');
    return res['policies'] is Map ? Map<String, dynamic>.from(res['policies'] as Map) : res;
  }

  Future<Map<String, dynamic>> getSupportInfo() async {
    final res = await _request('GET', '/support-info');
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
  }

  Future<List<CategoryModel>> getCategories() async {
    final res = await _request('GET', '/categories', params: {'per_page': '50', 'status': 'active'});
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<SliderModel>> getSliders() async {
    final res = await _request('GET', '/sliders');
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => SliderModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<PlanModel>> getPlans() async {
    final res = await _request('GET', '/plans');
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => PlanModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<CategoryModel>> getCategoriesTree() async {
    final res = await _request('GET', '/categories/tree');
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<Map<String, dynamic>> getHeroShowroom() async {
    final res = await _request('GET', '/hero-showroom');
    return res['showroom'] is Map ? Map<String, dynamic>.from(res['showroom'] as Map) : {};
  }

  Future<List<VendorModel>> getVendors({String search = '', int? categoryId, int page = 1}) async {
    final res = await _request('GET', '/vendors', params: {
      'search': search,
      'category_id': categoryId?.toString(),
      'page': page.toString(),
      'per_page': '24',
    });
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => VendorModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<VendorModel> getVendor(int id) async {
    final res = await _request('GET', '/vendors/$id');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    return VendorModel.fromJson(data);
  }

  Future<List<ProductModel>> getProducts({
    int? vendorId,
    int? categoryId,
    String search = '',
    String sort = '',
  }) async {
    final res = await _request('GET', '/products', params: {
      'vendor_id': vendorId?.toString(),
      'category_id': categoryId?.toString(),
      'search': search,
      'sort': sort,
      'per_page': '30',
    });
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<ProductModel> getProduct(int id) async {
    final res = await _request('GET', '/products/$id');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    return ProductModel.fromJson(data);
  }

  Future<List<CatalogSummaryModel>> getCatalogs({
    int? vendorId,
    String search = '',
    String season = '',
  }) async {
    final res = await _request('GET', '/catalogs', params: {
      'vendor_id': vendorId?.toString(),
      'search': search,
      'season': season,
      'per_page': '24',
    });
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => CatalogSummaryModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<String>> getCatalogSeasons() async {
    final res = await _request('GET', '/catalogs/filters');
    final raw = res['seasons'];
    if (raw is! List) return [];
    return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
  }

  Future<CatalogDetailModel> getSharedCatalog(String shareToken) async {
    final res = await _request('GET', '/catalogs/share/${Uri.encodeComponent(shareToken)}');
    final cat = res['catalog'];
    if (cat is! Map) {
      throw ApiException('Catalog not found');
    }
    return CatalogDetailModel.fromJson(Map<String, dynamic>.from(cat));
  }

  Future<void> submitInquiry({
    int? vendorId,
    required String name,
    required String email,
    required String phone,
    String? company,
    required String subject,
    required String message,
    List<Map<String, dynamic>>? items,
    String? type,
  }) async {
    await _request('POST', '/inquiries', payload: {
      'type': ?type,
      'vendor_id': ?vendorId,
      'name': name,
      'email': email,
      'phone': phone,
      if (company != null && company.isNotEmpty) 'company': company,
      'subject': subject,
      'message': message.length >= 10 ? message : '$message — wholesale inquiry',
      if (items != null && items.isNotEmpty) 'items': items,
    });
  }

  // ==================== AUTH ====================

  Future<void> login(String emailOrPhone, String password) async {
    final res = await _request('POST', '/auth/login', payload: {
      'login': emailOrPhone,
      'password': password,
    });
    final Map<String, dynamic> data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final token = data['token']?.toString();
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (token == null || token.isEmpty) {
      throw ApiException('Login token missing');
    }
    await state.setAuth(token, user, loginHint: emailOrPhone);
  }

  Future<Map<String, dynamic>> registerBuyer({
    required String name,
    required String email,
    String? phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    return _request('POST', '/auth/register', payload: {
      'name': name,
      'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
  }

  Future<void> verifyEmail({required String email, required String code}) async {
    final res = await _request('POST', '/auth/verify-email', payload: {
      'email': email,
      'code': code,
    });
    final Map<String, dynamic> data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final token = data['token']?.toString();
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (token != null && token.isNotEmpty) {
      await state.setAuth(token, user, loginHint: email);
    }
  }

  Future<void> resendVerificationCode({String? email, String? phone}) async {
    await _request('POST', '/auth/resend-verification-code', payload: {
      if (email != null && email.isNotEmpty) 'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }

  Future<void> resetPasswordSendCode({String? email, String? phone}) async {
    await _request('POST', '/auth/reset-password/send-code', payload: {
      if (email != null && email.isNotEmpty) 'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }

  Future<String> resetPasswordVerifyCode({String? email, String? phone, required String code}) async {
    final res = await _request('POST', '/auth/reset-password/verify-code', payload: {
      if (email != null && email.isNotEmpty) 'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'code': code,
    });
    final data = res['data'] is Map ? res['data'] as Map : const {};
    final token = data['reset_token']?.toString();
    if (token == null || token.isEmpty) {
      throw ApiException('Reset token missing');
    }
    return token;
  }

  Future<void> resetPasswordSetNew({
    required String resetToken,
    required String password,
    required String passwordConfirmation,
  }) async {
    final res = await _request('POST', '/auth/reset-password/set-new-password', payload: {
      'reset_token': resetToken,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
    final Map<String, dynamic> data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final token = data['token']?.toString();
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (token != null && token.isNotEmpty) {
      await state.setAuth(token, user);
    }
  }

  /// Registers a Factory Free Trial showroom via POST /api/demo-requests and authenticates as vendor.
  Future<Map<String, dynamic>> registerFactoryTrial({
    required String factoryName,
    String? factoryNameAr,
    required String ownerName,
    required String email,
    String? phone,
    required String password,
    required String passwordConfirmation,
    String? address,
    String? notes,
  }) async {
    final res = await _request('POST', '/demo-requests', payload: {
      'factory_name': factoryName,
      if (factoryNameAr != null && factoryNameAr.isNotEmpty) 'factory_name_ar': factoryNameAr,
      'owner_name': ownerName,
      'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'password': password,
      'password_confirmation': passwordConfirmation,
      if (address != null && address.isNotEmpty) 'address': address,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    final Map<String, dynamic> data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final token = data['token']?.toString();
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (token != null && token.isNotEmpty) {
      await state.setAuth(token, user);
    }
    return data;
  }

  Future<String> getVendorSsoUrl() async {
    final res = await _request('POST', '/auth/vendor-sso', payload: {});
    final data = res['data'] is Map ? res['data'] as Map : const {};
    final url = data['redirect_url']?.toString();
    if (url == null || url.isEmpty) {
      throw ApiException('SSO URL unavailable');
    }
    return url;
  }

  Future<Map<String, dynamic>> refreshUser() async {
    final res = await _request('GET', '/user');
    final data = res['data'] is Map ? res['data'] as Map : const {};
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (user != null) {
      await state.setAuth(state.token, user);
    }
    return user ?? {};
  }

  Future<void> logout() async {
    try {
      await _request('POST', '/logout', payload: {});
    } catch (_) {}
    await state.setAuth(null, null);
  }

  // ==================== PROFILE & NOTIFICATIONS ====================

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String email,
    String? phone,
  }) async {
    final res = await _request('PUT', '/profile', payload: {
      'name': name,
      'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
    final data = res['data'] is Map ? res['data'] as Map : const {};
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (user != null) {
      await state.setAuth(state.token, user);
    }
    return user ?? {};
  }

  Future<void> updatePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _request('PUT', '/password', payload: {
      'current_password': currentPassword,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
  }

  Future<List<NotificationItemModel>> getNotifications() async {
    final res = await _request('GET', '/notifications');
    final list = res['data'];
    if (list is! List) return [];
    final items = list.whereType<Map>().map((e) => NotificationItemModel.fromJson(Map<String, dynamic>.from(e))).toList();
    state.setCounters(unreadNotifications: items.where((n) => !n.isRead).length);
    return items;
  }

  Future<void> markNotificationRead(String id) async {
    await _request('GET', '/notifications/$id/read');
  }

  Future<void> markAllNotificationsRead() async {
    await _request('GET', '/notifications/read-all');
    state.setCounters(unreadNotifications: 0);
  }

  // ==================== FAVORITES ====================

  Future<List<ProductModel>> getFavorites() async {
    final res = await _request('GET', '/favorite-list');
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<void> toggleFavorite(int productId) async {
    await _request('POST', '/products/$productId/toggle-favorite', payload: {});
  }

  // ==================== CART & CHECKOUT ====================

  Future<List<CartItemModel>> getCart() async {
    final res = await _request('GET', '/cart');
    final list = res['data'];
    if (list is! List) {
      state.setCounters(cartCount: 0);
      return [];
    }
    final items = list.whereType<Map>().map((e) => CartItemModel.fromJson(Map<String, dynamic>.from(e))).toList();
    state.setCounters(cartCount: items.length);
    return items;
  }

  Future<void> addToCart({
    required int productId,
    int quantity = 1,
    int? variantId,
    String? size,
    String? notes,
  }) async {
    await _request('POST', '/cart/$productId', payload: {
      'quantity': quantity,
      'variant_id': ?variantId,
      if (size != null && size.isNotEmpty) 'size': size,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    await getCart();
  }

  Future<void> updateCartQty({
    required int productId,
    required int quantity,
    int? variantId,
    String? notes,
  }) async {
    await _request('PUT', '/cart/$productId', payload: {
      'quantity': quantity,
      'variant_id': ?variantId,
      'notes': ?notes,
    });
    await getCart();
  }

  Future<void> removeFromCart({required int productId, int? variantId}) async {
    await _request('DELETE', '/cart/$productId', payload: {
      'variant_id': ?variantId,
    });
    await getCart();
  }

  Future<void> clearCart() async {
    await _request('DELETE', '/cart');
    state.setCounters(cartCount: 0);
  }

  Future<Map<String, dynamic>> applyCoupon(String code) async {
    final res = await _request('POST', '/cart/apply-coupon', payload: {'code': code});
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
  }

  // ==================== ADDRESSES ====================

  Future<List<AddressModel>> getAddresses() async {
    final res = await _request('GET', '/addresses');
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => AddressModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<void> createAddress({
    required String name,
    required String phone,
    required String address,
    String? city,
    String? stateName,
    bool isDefault = false,
  }) async {
    await _request('POST', '/addresses', payload: {
      'name': name,
      'phone': phone,
      'address': address,
      if (city != null && city.isNotEmpty) 'city': city,
      if (stateName != null && stateName.isNotEmpty) 'state': stateName,
      'is_default': isDefault,
    });
  }

  Future<void> deleteAddress(int id) async {
    await _request('DELETE', '/addresses/$id');
  }

  // ==================== ORDERS ====================

  Future<Map<String, dynamic>> calculateShipping(int addressId) async {
    final res = await _request('POST', '/orders/calculate-shipping', payload: {'address_id': addressId});
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : {};
  }

  Future<Map<String, dynamic>> createOrder({
    required int addressId,
    required String paymentMethod,
    String? couponCode,
    bool useWallet = false,
    bool usePoints = false,
    String? notes,
  }) async {
    final res = await _request('POST', '/orders', payload: {
      'address_id': addressId,
      'payment_method': paymentMethod,
      if (couponCode != null && couponCode.isNotEmpty) 'coupon_code': couponCode,
      'use_wallet': useWallet,
      'use_points': usePoints,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    await getCart();
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
  }

  Future<List<OrderModel>> getOrders({String status = ''}) async {
    final res = await _request('GET', '/orders', params: {
      'status': status,
      'per_page': '25',
    });
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => OrderModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<OrderModel> getOrder(int id) async {
    final res = await _request('GET', '/orders/$id');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    return OrderModel.fromJson(data);
  }

  Future<void> cancelOrder(int id) async {
    await _request('POST', '/orders/$id/cancel', payload: {});
  }

  Future<void> reorder(int id) async {
    await _request('POST', '/orders/$id/reorder', payload: {});
    await getCart();
  }

  Future<Map<String, dynamic>> payOrder(int id, String paymentMethod, {bool forceNew = false}) async {
    final res = await _request('POST', '/orders/$id/pay', payload: {
      'payment_method': paymentMethod,
      'force_new': forceNew,
    });
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
  }

  // ==================== WALLET, POINTS, TICKETS ====================

  Future<List<WalletTxModel>> getWalletHistory() async {
    final res = await _request('GET', '/wallet/history', params: {'per_page': '30'});
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => WalletTxModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<WalletTxModel>> getPointsHistory() async {
    final res = await _request('GET', '/points/history', params: {'per_page': '30'});
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => WalletTxModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<TicketModel>> getTickets() async {
    final res = await _request('GET', '/tickets', params: {'per_page': '25'});
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => TicketModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<void> createTicket({required String subject, required String description}) async {
    await _request('POST', '/tickets', payload: {
      'subject': subject,
      'description': description,
      'message': description,
    });
  }

  Future<TicketModel> getTicket(int id) async {
    final res = await _request('GET', '/tickets/$id');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    return TicketModel.fromJson(data);
  }

  Future<TicketMessageModel> addTicketMessage(int ticketId, String message) async {
    final res = await _request('POST', '/tickets/$ticketId/add-message', payload: {
      'message': message,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    return TicketMessageModel.fromJson(data);
  }

  // ==================== VENDOR (FACTORY) AUTH & DASHBOARD ====================

  Future<void> vendorLogin(String emailOrPhone, String password) async {
    final res = await _request('POST', '/vendor/auth/login', payload: {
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
    final res = await _request('POST', '/vendor/auth/register', payload: {
      'owner_name': ownerName,
      'owner_email': ownerEmail,
      'owner_phone': ownerPhone,
      'owner_password': ownerPassword,
      'owner_password_confirmation': ownerPasswordConfirmation,
      'name': {
        'en': nameEn,
        if (nameAr != null && nameAr.isNotEmpty) 'ar': nameAr,
      },
      if (address != null && address.isNotEmpty) 'address': address,
      'start_trial': startTrial,
    });
    final Map<String, dynamic> data =
        res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final token = data['token']?.toString();
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (token != null && token.isNotEmpty) {
      await state.setAuth(token, user, loginHint: ownerEmail);
    }
    return data;
  }

  Future<VendorDashboardModel> getVendorDashboard() async {
    final res = await _request('GET', '/vendor/dashboard');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return VendorDashboardModel.fromJson(data);
  }

  Future<Map<String, dynamic>> getVendorProfile() async {
    final res = await _request('GET', '/vendor/profile');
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
  }) async {
    final res = await _request('POST', '/vendor/profile', payload: {
      'name': {'en': nameEn, 'ar': nameAr.isNotEmpty ? nameAr : nameEn},
      'phone': ?phone,
      'address': ?address,
      if (shortDescEn != null || shortDescAr != null)
        'short_description': {
          'en': ?shortDescEn,
          'ar': ?shortDescAr,
        },
      if (descEn != null || descAr != null)
        'description': {
          'en': ?descEn,
          'ar': ?descAr,
        },
      'founded_year': ?foundedYear,
      'categories': ?categories,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return VendorModel.fromJson(data);
  }

  Future<List<VendorOrderModel>> getVendorOrders({
    String search = '',
    String status = '',
    int page = 1,
  }) async {
    final res = await _request('GET', '/vendor/orders', params: {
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
    final res = await _request('GET', '/vendor/orders/$vendorOrderId');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return VendorOrderModel.fromJson(data);
  }

  Future<VendorOrderModel> updateVendorOrderStatus(int vendorOrderId, String status) async {
    final res = await _request('POST', '/vendor/orders/$vendorOrderId/update-status', payload: {
      'status': status,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return VendorOrderModel.fromJson(data);
  }

  Future<List<ProductModel>> getVendorProducts({
    String search = '',
    String status = '',
    String approvalStatus = '',
    int page = 1,
  }) async {
    final res = await _request('GET', '/vendor/products', params: {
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
    final res = await _request('GET', '/vendor/products/$productId');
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
  }) async {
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
  }) async {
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
      final res = await _request('POST', path, payload: {
        'type': type,
        'name': {'en': nameEn, 'ar': (nameAr != null && nameAr.isNotEmpty) ? nameAr : nameEn},
        if (descriptionEn != null || descriptionAr != null)
          'description': {
            'en': ?descriptionEn,
            'ar': ?descriptionAr,
          },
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

    final req = http.MultipartRequest('POST', _buildUri(path));
    req.headers.addAll(_headers());
    req.fields['type'] = type;
    req.fields['name[en]'] = nameEn;
    req.fields['name[ar]'] = (nameAr != null && nameAr.isNotEmpty) ? nameAr : nameEn;
    if (descriptionEn != null && descriptionEn.isNotEmpty) req.fields['description[en]'] = descriptionEn;
    if (descriptionAr != null && descriptionAr.isNotEmpty) req.fields['description[ar]'] = descriptionAr;
    if (sku != null && sku.isNotEmpty) req.fields['sku'] = sku;
    if (slug != null && slug.isNotEmpty) req.fields['slug'] = slug;
    req.fields['price'] = price.toString();
    if (discount != null) req.fields['discount'] = discount.toString();
    if (discountType != null && discountType.isNotEmpty) req.fields['discount_type'] = discountType;
    req.fields['moq'] = moq.toString();
    req.fields['is_active'] = isActive ? '1' : '0';
    req.fields['is_featured'] = isFeatured ? '1' : '0';
    req.fields['is_new'] = isNew ? '1' : '0';
    req.fields['is_bookable'] = isBookable ? '1' : '0';

    if (categories != null) {
      for (int i = 0; i < categories.length; i++) {
        req.fields['categories[$i]'] = categories[i].toString();
      }
    }
    if (sizes != null) {
      for (int i = 0; i < sizes.length; i++) {
        req.fields['sizes[$i]'] = sizes[i];
      }
    }
    if (wholesaleTiers != null) {
      for (int i = 0; i < wholesaleTiers.length; i++) {
        final tier = wholesaleTiers[i];
        req.fields['wholesale_tiers[$i][min_qty]'] = '${tier['min_qty'] ?? 1}';
        if (tier['max_qty'] != null) {
          req.fields['wholesale_tiers[$i][max_qty]'] = '${tier['max_qty']}';
        }
        req.fields['wholesale_tiers[$i][price]'] = '${tier['price'] ?? 0}';
        if (tier['label'] != null && tier['label'].toString().isNotEmpty) {
          req.fields['wholesale_tiers[$i][label]'] = tier['label'].toString();
        }
      }
    }
    if (branchStocks != null) {
      branchStocks.forEach((branchId, qty) {
        req.fields['branch_stocks[$branchId]'] = qty.toString();
      });
    }

    if (thumbnailPath != null && thumbnailPath.isNotEmpty) {
      req.files.add(await http.MultipartFile.fromPath('thumbnail', thumbnailPath));
    }
    if (sourceFrontPath != null && sourceFrontPath.isNotEmpty) {
      req.files.add(await http.MultipartFile.fromPath('source_front', sourceFrontPath));
    }
    if (sourceBackPath != null && sourceBackPath.isNotEmpty) {
      req.files.add(await http.MultipartFile.fromPath('source_back', sourceBackPath));
    }
    if (sourceSidePath != null && sourceSidePath.isNotEmpty) {
      req.files.add(await http.MultipartFile.fromPath('source_side', sourceSidePath));
    }
    if (imagePaths != null) {
      for (final p in imagePaths) {
        if (p.isNotEmpty) {
          req.files.add(await http.MultipartFile.fromPath('images[]', p));
        }
      }
    }
    if (sourceExtraPaths != null) {
      for (final p in sourceExtraPaths) {
        if (p.isNotEmpty) {
          req.files.add(await http.MultipartFile.fromPath('source_extras[]', p));
        }
      }
    }

    final streamed = await req.send().timeout(const Duration(seconds: 45));
    final res = await http.Response.fromStream(streamed);
    final body = _decode(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      String msg = body['message']?.toString() ?? 'Upload failed (${res.statusCode})';
      if (body['errors'] is Map && (body['errors'] as Map).isNotEmpty) {
        final first = (body['errors'] as Map).values.first;
        if (first is List && first.isNotEmpty) msg = first.first.toString();
      }
      throw ApiException(msg, res.statusCode);
    }
    final data = body['data'] is Map ? Map<String, dynamic>.from(body['data'] as Map) : <String, dynamic>{};
    return ProductModel.fromJson(data);
  }

  Future<void> deleteVendorProduct(int productId) async {
    await _request('DELETE', '/vendor/products/$productId');
  }

  Future<ProductModel> toggleVendorProductActive(int productId) async {
    final res = await _request('POST', '/vendor/products/$productId/toggle-active', payload: {});
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return ProductModel.fromJson(data);
  }

  Future<void> updateVendorBranchStock({
    required int productId,
    required int branchId,
    required int quantity,
  }) async {
    await _request('POST', '/vendor/products/$productId/update-branch-stock', payload: {
      'branch_id': branchId,
      'type': 'simple',
      'quantity': quantity,
    });
  }

  Future<List<VendorInquiryModel>> getVendorInquiries({String status = '', String type = '', String search = ''}) async {
    final res = await _request('GET', '/vendor/inquiries', params: {
      'status': status,
      'type': type,
      'search': search,
      'per_page': '30',
    });
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => VendorInquiryModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<VendorInquiryModel> updateVendorInquiryStatus(int inquiryId, String status, {String? notes}) async {
    final res = await _request('POST', '/vendor/inquiries/$inquiryId/status', payload: {
      'status': status,
      'notes': ?notes,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return VendorInquiryModel.fromJson(data);
  }

  Future<List<BranchModel>> getVendorBranches() async {
    final res = await _request('GET', '/vendor/branches');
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
    final res = await _request('POST', '/vendor/branches', payload: {
      'name': {'en': nameEn, 'ar': (nameAr != null && nameAr.isNotEmpty) ? nameAr : nameEn},
      'address': address,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'is_active': isActive,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return BranchModel.fromJson(data);
  }

  Future<void> toggleVendorBranchActive(int branchId) async {
    await _request('POST', '/vendor/branches/$branchId/toggle-active', payload: {});
  }

  Future<void> deleteVendorBranch(int branchId) async {
    await _request('DELETE', '/vendor/branches/$branchId');
  }

  Future<({double availableBalance, List<VendorWithdrawalModel> withdrawals})> getVendorWithdrawals() async {
    final res = await _request('GET', '/vendor/withdrawals', params: {'per_page': '30'});
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final rawList = data['withdrawals'];
    final list = rawList is List
        ? rawList.whereType<Map>().map((e) => VendorWithdrawalModel.fromJson(Map<String, dynamic>.from(e))).toList()
        : <VendorWithdrawalModel>[];
    return (
      availableBalance: toDoubleOrNull(data['available_balance']) ?? 0,
      withdrawals: list,
    );
  }

  Future<double> createVendorWithdrawal({
    required double amount,
    String? method,
    String? notes,
  }) async {
    final res = await _request('POST', '/vendor/withdrawals', payload: {
      'amount': amount,
      if (method != null && method.isNotEmpty) 'method': method,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    return toDoubleOrNull(data['available_balance']) ?? 0;
  }

  Future<Map<String, dynamic>> getVendorSubscriptions() async {
    final res = await _request('GET', '/vendor/subscriptions');
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
  }

  Future<void> subscribeVendorPlan(int planId, {bool immediate = true}) async {
    await _request('POST', '/vendor/plans/subscribe', payload: {
      'plan_id': planId,
      'immediate': immediate,
    });
  }

  Future<Map<String, dynamic>> getVendorReportSummary({String preset = '30d'}) async {
    final res = await _request('GET', '/vendor/reports/summary', params: {'preset': preset});
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
  }

  Future<List<VendorCatalogItemModel>> getVendorCatalogs({String status = ''}) async {
    final res = await _request('GET', '/vendor/catalogs', params: {
      'status': status,
      'per_page': '30',
    });
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => VendorCatalogItemModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<void> publishVendorCatalog(int catalogId) async {
    await _request('POST', '/vendor/catalogs/$catalogId/publish', payload: {});
  }

  Future<void> unpublishVendorCatalog(int catalogId) async {
    await _request('POST', '/vendor/catalogs/$catalogId/unpublish', payload: {});
  }
}
