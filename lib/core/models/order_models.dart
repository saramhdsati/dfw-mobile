import 'json_helpers.dart';
import 'product_models.dart';

class CartItemModel {
  final int id;
  final ProductModel product;
  final ProductVariantModel? variant;
  final int quantity;
  final String? notes;
  final double subtotal;

  const CartItemModel({
    required this.id,
    required this.product,
    this.variant,
    required this.quantity,
    this.notes,
    required this.subtotal,
  });

  bool get meetsMoq => quantity >= product.moq;

  factory CartItemModel.fromJson(Map<String, dynamic> j) {
    final prodMap = j['product'] is Map ? Map<String, dynamic>.from(j['product'] as Map) : <String, dynamic>{};
    final varMap = j['variant'] is Map ? Map<String, dynamic>.from(j['variant'] as Map) : null;
    return CartItemModel(
      id: toIntValue(j['id']),
      product: ProductModel.fromJson(prodMap),
      variant: varMap != null ? ProductVariantModel.fromJson(varMap) : null,
      quantity: toIntValue(j['quantity'], 1),
      notes: j['notes']?.toString(),
      subtotal: toDoubleOrNull(j['subtotal']) ?? 0,
    );
  }
}

class AddressModel {
  final int id;
  final String name;
  final String phone;
  final String address;
  final String? city;
  final String? state;
  final bool isDefault;

  const AddressModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
    this.city,
    this.state,
    this.isDefault = false,
  });

  factory AddressModel.fromJson(Map<String, dynamic> j) {
    return AddressModel(
      id: toIntValue(j['id']),
      name: (j['name'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      address: (j['address'] ?? '').toString(),
      city: j['city']?.toString(),
      state: j['state']?.toString(),
      isDefault: j['is_default'] == true || j['is_default'] == 1,
    );
  }
}

class VendorOrderItemModel {
  final int id;
  final int productId;
  final double price;
  final int quantity;
  final double total;
  final String? notes;
  final ProductModel? product;

  const VendorOrderItemModel({
    required this.id,
    required this.productId,
    required this.price,
    required this.quantity,
    required this.total,
    this.notes,
    this.product,
  });

  factory VendorOrderItemModel.fromJson(Map<String, dynamic> j) {
    final prodMap = j['product'] is Map ? Map<String, dynamic>.from(j['product'] as Map) : null;
    return VendorOrderItemModel(
      id: toIntValue(j['id']),
      productId: toIntValue(j['product_id']),
      price: toDoubleOrNull(j['price']) ?? 0,
      quantity: toIntValue(j['quantity']),
      total: toDoubleOrNull(j['total']) ?? 0,
      notes: j['notes']?.toString(),
      product: prodMap != null ? ProductModel.fromJson(prodMap) : null,
    );
  }
}

class VendorOrderModel {
  final int id;
  final int orderId;
  final int vendorId;
  final int? branchId;
  final String status;
  final double subtotal;
  final double discount;
  final double shippingCost;
  final double total;
  final double commission;
  final String? notes;
  final int itemsCount;
  final String? orderNumber;
  final String? paymentStatus;
  final String? paymentMethod;
  final String? customerName;
  final String? customerEmail;
  final String? customerPhone;
  final AddressModel? address;
  final BranchModel? branch;
  final VendorModel? vendor;
  final List<VendorOrderItemModel> items;
  final String? createdAt;

  const VendorOrderModel({
    required this.id,
    this.orderId = 0,
    required this.vendorId,
    this.branchId,
    required this.status,
    required this.subtotal,
    this.discount = 0,
    required this.shippingCost,
    required this.total,
    this.commission = 0,
    this.notes,
    required this.itemsCount,
    this.orderNumber,
    this.paymentStatus,
    this.paymentMethod,
    this.customerName,
    this.customerEmail,
    this.customerPhone,
    this.address,
    this.branch,
    this.vendor,
    this.items = const [],
    this.createdAt,
  });

  factory VendorOrderModel.fromJson(Map<String, dynamic> j) {
    final vMap = j['vendor'] is Map ? Map<String, dynamic>.from(j['vendor'] as Map) : null;
    final bMap = j['branch'] is Map ? Map<String, dynamic>.from(j['branch'] as Map) : null;
    final orderMap = j['order'] is Map ? Map<String, dynamic>.from(j['order'] as Map) : null;
    final custMap = orderMap?['customer'] is Map ? Map<String, dynamic>.from(orderMap!['customer'] as Map) : null;
    final addrMap = orderMap?['address'] is Map ? Map<String, dynamic>.from(orderMap!['address'] as Map) : null;

    final itemsList = <VendorOrderItemModel>[];
    if (j['items'] is List) {
      for (final item in (j['items'] as List)) {
        if (item is Map) itemsList.add(VendorOrderItemModel.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return VendorOrderModel(
      id: toIntValue(j['id']),
      orderId: toIntValue(j['order_id']),
      vendorId: toIntValue(j['vendor_id']),
      branchId: toIntOrNull(j['branch_id']),
      status: (j['status'] ?? 'pending').toString(),
      subtotal: toDoubleOrNull(j['subtotal']) ?? 0,
      discount: toDoubleOrNull(j['discount']) ?? 0,
      shippingCost: toDoubleOrNull(j['shipping_cost']) ?? 0,
      total: toDoubleOrNull(j['total']) ?? 0,
      commission: toDoubleOrNull(j['commission']) ?? 0,
      notes: j['notes']?.toString(),
      itemsCount: toIntValue(j['items_count'], itemsList.length),
      orderNumber: orderMap?['order_number']?.toString(),
      paymentStatus: orderMap?['payment_status']?.toString(),
      paymentMethod: orderMap?['payment_method']?.toString(),
      customerName: custMap?['name']?.toString(),
      customerEmail: custMap?['email']?.toString(),
      customerPhone: custMap?['phone']?.toString(),
      address: addrMap != null ? AddressModel.fromJson(addrMap) : null,
      branch: bMap != null ? BranchModel.fromJson(bMap) : null,
      vendor: vMap != null ? VendorModel.fromJson(vMap) : null,
      items: itemsList,
      createdAt: (j['created_at'] ?? orderMap?['created_at'])?.toString(),
    );
  }
}

class OrderModel {
  final int id;
  final String status;
  final String paymentStatus;
  final String? paymentMethod;
  final double subTotal;
  final double orderDiscount;
  final double couponDiscount;
  final double totalShipping;
  final double total;
  final String? notes;
  final String? createdAt;
  final AddressModel? address;
  final List<VendorOrderModel> vendorOrders;
  final int vendorOrdersCount;

  const OrderModel({
    required this.id,
    required this.status,
    required this.paymentStatus,
    this.paymentMethod,
    required this.subTotal,
    required this.orderDiscount,
    required this.couponDiscount,
    required this.totalShipping,
    required this.total,
    this.notes,
    this.createdAt,
    this.address,
    this.vendorOrders = const [],
    this.vendorOrdersCount = 0,
  });

  factory OrderModel.fromJson(Map<String, dynamic> j) {
    final addrMap = j['address'] is Map ? Map<String, dynamic>.from(j['address'] as Map) : null;
    final voList = <VendorOrderModel>[];
    if (j['vendor_orders'] is List) {
      for (final vo in (j['vendor_orders'] as List)) {
        if (vo is Map) voList.add(VendorOrderModel.fromJson(Map<String, dynamic>.from(vo)));
      }
    }
    return OrderModel(
      id: toIntValue(j['id']),
      status: (j['status'] ?? 'pending').toString(),
      paymentStatus: (j['payment_status'] ?? 'unpaid').toString(),
      paymentMethod: j['payment_method']?.toString(),
      subTotal: toDoubleOrNull(j['sub_total']) ?? 0,
      orderDiscount: toDoubleOrNull(j['order_discount']) ?? 0,
      couponDiscount: toDoubleOrNull(j['coupon_discount']) ?? 0,
      totalShipping: toDoubleOrNull(j['total_shipping']) ?? 0,
      total: toDoubleOrNull(j['total']) ?? 0,
      notes: j['notes']?.toString(),
      createdAt: j['created_at']?.toString(),
      address: addrMap != null ? AddressModel.fromJson(addrMap) : null,
      vendorOrders: voList,
      vendorOrdersCount: toIntValue(j['vendor_orders_count'], voList.length),
    );
  }
}
