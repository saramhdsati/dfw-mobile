import '../models.dart';
import 'api_base.dart';

mixin OrdersApiMixin on DfwApiBase {
  Future<List<ProductModel>> getFavorites() async {
    final res = await request('GET', '/favorite-list');
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<void> toggleFavorite(int productId) async {
    await request('POST', '/products/$productId/toggle-favorite', payload: {});
  }

  Future<List<CartItemModel>> getCart() async {
    final res = await request('GET', '/cart');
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
    await request('POST', '/cart/$productId', payload: {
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
    await request('PUT', '/cart/$productId', payload: {
      'quantity': quantity,
      'variant_id': ?variantId,
      'notes': ?notes,
    });
    await getCart();
  }

  Future<void> removeFromCart({required int productId, int? variantId}) async {
    await request('DELETE', '/cart/$productId', payload: {
      'variant_id': ?variantId,
    });
    await getCart();
  }

  Future<void> clearCart() async {
    await request('DELETE', '/cart');
    state.setCounters(cartCount: 0);
  }

  Future<Map<String, dynamic>> applyCoupon(String code) async {
    final res = await request('POST', '/cart/apply-coupon', payload: {'code': code});
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
  }

  Future<List<AddressModel>> getAddresses() async {
    final res = await request('GET', '/addresses');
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
    await request('POST', '/addresses', payload: {
      'name': name,
      'phone': phone,
      'address': address,
      if (city != null && city.isNotEmpty) 'city': city,
      if (stateName != null && stateName.isNotEmpty) 'state': stateName,
      'is_default': isDefault,
    });
  }

  Future<void> deleteAddress(int id) async {
    await request('DELETE', '/addresses/$id');
  }

  Future<Map<String, dynamic>> calculateShipping(int addressId) async {
    final res = await request('POST', '/orders/calculate-shipping', payload: {'address_id': addressId});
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
    final res = await request('POST', '/orders', payload: {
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
    final res = await request('GET', '/orders', params: {'status': status, 'per_page': '25'});
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => OrderModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<OrderModel> getOrder(int id) async {
    final res = await request('GET', '/orders/$id');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    return OrderModel.fromJson(data);
  }

  Future<void> cancelOrder(int id) async {
    await request('POST', '/orders/$id/cancel', payload: {});
  }

  Future<void> reorder(int id) async {
    await request('POST', '/orders/$id/reorder', payload: {});
    await getCart();
  }

  Future<Map<String, dynamic>> payOrder(int id, String paymentMethod, {bool forceNew = false}) async {
    final res = await request('POST', '/orders/$id/pay', payload: {
      'payment_method': paymentMethod,
      'force_new': forceNew,
    });
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
  }

  Future<List<WalletTxModel>> getWalletHistory() async {
    final res = await request('GET', '/wallet/history', params: {'per_page': '30'});
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => WalletTxModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<WalletTxModel>> getPointsHistory() async {
    final res = await request('GET', '/points/history', params: {'per_page': '30'});
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => WalletTxModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<TicketModel>> getTickets() async {
    final res = await request('GET', '/tickets', params: {'per_page': '25'});
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => TicketModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<void> createTicket({required String subject, required String description}) async {
    await request('POST', '/tickets', payload: {
      'subject': subject,
      'description': description,
      'message': description,
    });
  }

  Future<TicketModel> getTicket(int id) async {
    final res = await request('GET', '/tickets/$id');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    return TicketModel.fromJson(data);
  }

  Future<TicketMessageModel> addTicketMessage(int ticketId, String message) async {
    final res = await request('POST', '/tickets/$ticketId/add-message', payload: {'message': message});
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    return TicketMessageModel.fromJson(data);
  }
}
