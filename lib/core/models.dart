String pickLocaleText(dynamic value, String lang) {
  if (value == null) return '';
  if (value is String) return value.trim();
  if (value is Map) {
    final primary = value[lang]?.toString().trim() ?? '';
    if (primary.isNotEmpty) return primary;
    final ar = value['ar']?.toString().trim() ?? '';
    if (ar.isNotEmpty) return ar;
    final en = value['en']?.toString().trim() ?? '';
    if (en.isNotEmpty) return en;
  }
  return value.toString().trim();
}

double? toDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

int toIntValue(dynamic v, [int fallback = 0]) {
  if (v == null) return fallback;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? fallback;
}

class CategoryModel {
  final int id;
  final dynamic rawName;
  final String? slug;
  final String? image;

  const CategoryModel({
    required this.id,
    required this.rawName,
    this.slug,
    this.image,
  });

  String name(String lang) => pickLocaleText(rawName, lang);

  factory CategoryModel.fromJson(Map<String, dynamic> j) {
    return CategoryModel(
      id: toIntValue(j['id']),
      rawName: j['name'],
      slug: j['slug']?.toString(),
      image: j['image']?.toString(),
    );
  }
}

class SliderModel {
  final int id;
  final dynamic rawTitle;
  final dynamic rawSubtitle;
  final String? image;
  final String? link;

  const SliderModel({
    required this.id,
    this.rawTitle,
    this.rawSubtitle,
    this.image,
    this.link,
  });

  String title(String lang) => pickLocaleText(rawTitle, lang);
  String subtitle(String lang) => pickLocaleText(rawSubtitle, lang);

  factory SliderModel.fromJson(Map<String, dynamic> j) {
    return SliderModel(
      id: toIntValue(j['id']),
      rawTitle: j['title'],
      rawSubtitle: j['subtitle'] ?? j['description'],
      image: (j['image'] ?? j['banner'])?.toString(),
      link: j['link']?.toString(),
    );
  }
}

class VendorModel {
  final int id;
  final String slug;
  final dynamic rawName;
  final String? image;
  final String? accent;
  final String showroomSize;
  final String? phone;
  final String? address;
  final dynamic rawShortDesc;
  final dynamic rawDesc;
  final double ratingAvg;
  final int ratingCount;
  final int productsCount;
  final bool isDemo;
  final String? demoExpiresAt;

  const VendorModel({
    required this.id,
    required this.slug,
    required this.rawName,
    this.image,
    this.accent,
    required this.showroomSize,
    this.phone,
    this.address,
    this.rawShortDesc,
    this.rawDesc,
    required this.ratingAvg,
    required this.ratingCount,
    required this.productsCount,
    this.isDemo = false,
    this.demoExpiresAt,
  });

  String name(String lang) => pickLocaleText(rawName, lang);
  String shortDesc(String lang) => pickLocaleText(rawShortDesc, lang);
  String description(String lang) => pickLocaleText(rawDesc, lang);

  factory VendorModel.fromJson(Map<String, dynamic> j) {
    final rating = (j['rating'] is Map) ? j['rating'] as Map : const {};
    return VendorModel(
      id: toIntValue(j['id']),
      slug: (j['slug'] ?? '').toString(),
      rawName: j['name'],
      image: j['image']?.toString(),
      accent: j['accent']?.toString(),
      showroomSize: (j['showroom_size'] ?? 'standard').toString(),
      phone: j['phone']?.toString(),
      address: j['address']?.toString(),
      rawShortDesc: j['short_description'],
      rawDesc: j['description'],
      ratingAvg: toDoubleOrNull(rating['average']) ?? 0,
      ratingCount: toIntValue(rating['count']),
      productsCount: toIntValue(j['products_count']),
      isDemo: j['is_demo'] == true,
      demoExpiresAt: j['demo_expires_at']?.toString(),
    );
  }
}

class WholesaleTier {
  final int minQty;
  final int? maxQty;
  final double price;
  final String? label;

  const WholesaleTier({
    required this.minQty,
    this.maxQty,
    required this.price,
    this.label,
  });

  factory WholesaleTier.fromJson(Map<String, dynamic> j) {
    return WholesaleTier(
      minQty: toIntValue(j['min_qty'] ?? j['min'] ?? j['from'], 1),
      maxQty: j['max_qty'] != null || j['max'] != null || j['to'] != null
          ? toIntValue(j['max_qty'] ?? j['max'] ?? j['to'])
          : null,
      price: toDoubleOrNull(j['price'] ?? j['unit_price']) ?? 0,
      label: j['label']?.toString(),
    );
  }
}

class ProductVariantModel {
  final int id;
  final dynamic rawName;
  final String? sku;
  final double? price;
  final int stock;
  final bool isActive;
  final List<String> optionNames;

  const ProductVariantModel({
    required this.id,
    this.rawName,
    this.sku,
    this.price,
    required this.stock,
    required this.isActive,
    required this.optionNames,
  });

  String label(String lang) {
    final direct = pickLocaleText(rawName, lang);
    if (direct.isNotEmpty) return direct;
    if (optionNames.isNotEmpty) return optionNames.join(' · ');
    return sku ?? '#$id';
  }

  factory ProductVariantModel.fromJson(Map<String, dynamic> j) {
    final opts = <String>[];
    if (j['values'] is List) {
      for (final v in (j['values'] as List)) {
        if (v is Map) {
          final opt = v['variant_option'];
          if (opt is Map && opt['name'] != null) {
            opts.add(pickLocaleText(opt['name'], 'en'));
          } else if (v['value'] != null) {
            opts.add(v['value'].toString());
          }
        }
      }
    }
    return ProductVariantModel(
      id: toIntValue(j['id']),
      rawName: j['name'],
      sku: j['sku']?.toString(),
      price: toDoubleOrNull(j['price']),
      stock: toIntValue(j['stock']),
      isActive: j['is_active'] != false,
      optionNames: opts,
    );
  }
}

class ProductModel {
  final int id;
  final int vendorId;
  final dynamic rawName;
  final String slug;
  final String? sku;
  final String? frontImage;
  final String? sideImage;
  final String? backImage;
  final String? thumbImage;
  final dynamic rawDesc;
  final double? price;
  final double? discount;
  final String? discountType;
  final int moq;
  final int stock;
  final String type;
  final bool isFavorite;
  final bool isFeatured;
  final bool isNew;
  final double ratingAvg;
  final int ratingCount;
  final List<String> sizes;
  final List<WholesaleTier> wholesaleTiers;
  final List<ProductVariantModel> variants;
  final VendorModel? vendor;

  const ProductModel({
    required this.id,
    required this.vendorId,
    required this.rawName,
    required this.slug,
    this.sku,
    this.frontImage,
    this.sideImage,
    this.backImage,
    this.thumbImage,
    this.rawDesc,
    this.price,
    this.discount,
    this.discountType,
    required this.moq,
    this.stock = 0,
    this.type = 'simple',
    this.isFavorite = false,
    this.isFeatured = false,
    this.isNew = false,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    required this.sizes,
    this.wholesaleTiers = const [],
    this.variants = const [],
    this.vendor,
  });

  String name(String lang) => pickLocaleText(rawName, lang);
  String description(String lang) => pickLocaleText(rawDesc, lang);
  String? get bestImage => frontImage ?? thumbImage ?? backImage ?? sideImage;

  List<String> get galleryImages {
    final list = <String>[];
    for (final img in [frontImage, backImage, sideImage, thumbImage]) {
      if (img != null && img.isNotEmpty && !list.contains(img)) {
        list.add(img);
      }
    }
    return list;
  }

  factory ProductModel.fromJson(Map<String, dynamic> j) {
    final rawSizes = j['sizes'];
    final sizesList = rawSizes is List
        ? rawSizes.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    final tiers = <WholesaleTier>[];
    if (j['wholesale_tiers'] is List) {
      for (final t in (j['wholesale_tiers'] as List)) {
        if (t is Map<String, dynamic>) {
          tiers.add(WholesaleTier.fromJson(t));
        } else if (t is Map) {
          tiers.add(WholesaleTier.fromJson(Map<String, dynamic>.from(t)));
        }
      }
    }

    final variantsList = <ProductVariantModel>[];
    if (j['variants'] is List) {
      for (final v in (j['variants'] as List)) {
        if (v is Map<String, dynamic>) {
          variantsList.add(ProductVariantModel.fromJson(v));
        } else if (v is Map) {
          variantsList.add(ProductVariantModel.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }

    final rating = (j['rating'] is Map) ? j['rating'] as Map : const {};
    final vendorMap = j['vendor'] is Map ? Map<String, dynamic>.from(j['vendor'] as Map) : null;

    return ProductModel(
      id: toIntValue(j['id']),
      vendorId: toIntValue(j['vendor_id']),
      rawName: j['name'],
      slug: (j['slug'] ?? '').toString(),
      sku: j['sku']?.toString(),
      frontImage: (j['front_image'] ?? j['piece_image_url'])?.toString(),
      sideImage: j['side_image']?.toString(),
      backImage: j['back_image']?.toString(),
      thumbImage: (j['thumb_image'] ?? j['piece_image_url'])?.toString(),
      rawDesc: j['description'],
      price: toDoubleOrNull(j['price']),
      discount: toDoubleOrNull(j['discount']),
      discountType: j['discount_type']?.toString(),
      moq: toIntValue(j['moq'], 1),
      stock: toIntValue(j['stock']),
      type: (j['type'] ?? 'simple').toString(),
      isFavorite: j['is_favorite'] == true,
      isFeatured: j['is_featured'] == true,
      isNew: j['is_new'] == true,
      ratingAvg: toDoubleOrNull(rating['average']) ?? 0,
      ratingCount: toIntValue(rating['count']),
      sizes: sizesList,
      wholesaleTiers: tiers,
      variants: variantsList,
      vendor: vendorMap != null ? VendorModel.fromJson(vendorMap) : null,
    );
  }
}

class CatalogSummaryModel {
  final int id;
  final String title;
  final String? subtitle;
  final String shareToken;
  final String? season;
  final int? year;
  final int pagesCount;
  final String? coverUrl;
  final dynamic vendorName;
  final int vendorId;

  const CatalogSummaryModel({
    required this.id,
    required this.title,
    this.subtitle,
    required this.shareToken,
    this.season,
    this.year,
    required this.pagesCount,
    this.coverUrl,
    this.vendorName,
    required this.vendorId,
  });

  String brand(String lang) => pickLocaleText(vendorName, lang);

  factory CatalogSummaryModel.fromJson(Map<String, dynamic> j) {
    final v = j['vendor'];
    return CatalogSummaryModel(
      id: toIntValue(j['id']),
      title: (j['title'] ?? '').toString(),
      subtitle: j['subtitle']?.toString(),
      shareToken: (j['share_token'] ?? j['share']?['token'] ?? '').toString(),
      season: j['season']?.toString(),
      year: j['year'] != null ? toIntValue(j['year']) : null,
      pagesCount: toIntValue(j['pages_count']),
      coverUrl: j['cover_url']?.toString(),
      vendorName: j['vendor_name'] ?? (v is Map ? v['name'] : null),
      vendorId: toIntValue(j['vendor_id'] ?? (v is Map ? v['id'] : 0)),
    );
  }
}

class CatalogPageItemModel {
  final String? imageUrl;
  final bool isReadyDesigned;
  final ProductModel? product;

  const CatalogPageItemModel({
    this.imageUrl,
    required this.isReadyDesigned,
    this.product,
  });

  factory CatalogPageItemModel.fromJson(Map<String, dynamic> j) {
    final prodJson = j['product'];
    return CatalogPageItemModel(
      imageUrl: j['image_url']?.toString(),
      isReadyDesigned: j['is_ready_designed'] == true || j['asset_type'] == 'ready_designed',
      product: prodJson is Map<String, dynamic> ? ProductModel.fromJson(prodJson) : null,
    );
  }
}

class CatalogPageModel {
  final String pageType;
  final String layoutVariant;
  final String? title;
  final String? subtitle;
  final String? bodyText;
  final List<CatalogPageItemModel> items;

  const CatalogPageModel({
    required this.pageType,
    required this.layoutVariant,
    this.title,
    this.subtitle,
    this.bodyText,
    required this.items,
  });

  factory CatalogPageModel.fromJson(Map<String, dynamic> j) {
    final rawItems = j['items'];
    final items = rawItems is List
        ? rawItems.whereType<Map<String, dynamic>>().map(CatalogPageItemModel.fromJson).toList()
        : <CatalogPageItemModel>[];

    return CatalogPageModel(
      pageType: (j['page_type'] ?? 'single_showcase').toString(),
      layoutVariant: (j['layout_variant'] ?? 'photoshoot_full').toString(),
      title: j['title']?.toString(),
      subtitle: j['subtitle']?.toString(),
      bodyText: j['body_text']?.toString(),
      items: items,
    );
  }
}

class CatalogDetailModel {
  final int id;
  final String title;
  final String? season;
  final int? year;
  final String? coverUrl;
  final dynamic vendorName;
  final String? shareUrl;
  final String? pdfUrl;
  final List<CatalogPageModel> pages;

  const CatalogDetailModel({
    required this.id,
    required this.title,
    this.season,
    this.year,
    this.coverUrl,
    this.vendorName,
    this.shareUrl,
    this.pdfUrl,
    required this.pages,
  });

  factory CatalogDetailModel.fromJson(Map<String, dynamic> j) {
    final rawPages = j['pages'];
    final pages = rawPages is List
        ? rawPages.whereType<Map<String, dynamic>>().map(CatalogPageModel.fromJson).toList()
        : <CatalogPageModel>[];
    final share = j['share'];
    return CatalogDetailModel(
      id: toIntValue(j['id']),
      title: (j['title'] ?? '').toString(),
      season: j['season']?.toString(),
      year: j['year'] != null ? toIntValue(j['year']) : null,
      coverUrl: j['cover_url']?.toString(),
      vendorName: j['vendor_name'],
      shareUrl: share is Map ? share['public_url']?.toString() : null,
      pdfUrl: share is Map ? share['pdf_url']?.toString() : null,
      pages: pages,
    );
  }
}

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
  final int vendorId;
  final String status;
  final double subtotal;
  final double shippingCost;
  final double total;
  final int itemsCount;
  final VendorModel? vendor;
  final List<VendorOrderItemModel> items;

  const VendorOrderModel({
    required this.id,
    required this.vendorId,
    required this.status,
    required this.subtotal,
    required this.shippingCost,
    required this.total,
    required this.itemsCount,
    this.vendor,
    this.items = const [],
  });

  factory VendorOrderModel.fromJson(Map<String, dynamic> j) {
    final vMap = j['vendor'] is Map ? Map<String, dynamic>.from(j['vendor'] as Map) : null;
    final itemsList = <VendorOrderItemModel>[];
    if (j['items'] is List) {
      for (final item in (j['items'] as List)) {
        if (item is Map) {
          itemsList.add(VendorOrderItemModel.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return VendorOrderModel(
      id: toIntValue(j['id']),
      vendorId: toIntValue(j['vendor_id']),
      status: (j['status'] ?? 'pending').toString(),
      subtotal: toDoubleOrNull(j['subtotal']) ?? 0,
      shippingCost: toDoubleOrNull(j['shipping_cost']) ?? 0,
      total: toDoubleOrNull(j['total']) ?? 0,
      itemsCount: toIntValue(j['items_count'], itemsList.length),
      vendor: vMap != null ? VendorModel.fromJson(vMap) : null,
      items: itemsList,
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
        if (vo is Map) {
          voList.add(VendorOrderModel.fromJson(Map<String, dynamic>.from(vo)));
        }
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
  final bool isRead;
  final String? createdAt;

  const NotificationItemModel({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    this.createdAt,
  });

  factory NotificationItemModel.fromJson(Map<String, dynamic> j) {
    final data = j['data'] is Map ? j['data'] as Map : const {};
    return NotificationItemModel(
      id: (j['id'] ?? '').toString(),
      title: (data['title'] ?? j['title'] ?? data['subject'] ?? 'DFW').toString(),
      body: (data['message'] ?? data['body'] ?? j['body'] ?? '').toString(),
      isRead: j['read_at'] != null,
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

class TicketModel {
  final int id;
  final String subject;
  final String status;
  final String? description;
  final String? createdAt;
  final List<Map<String, dynamic>> messages;

  const TicketModel({
    required this.id,
    required this.subject,
    required this.status,
    this.description,
    this.createdAt,
    this.messages = const [],
  });

  factory TicketModel.fromJson(Map<String, dynamic> j) {
    final msgs = <Map<String, dynamic>>[];
    if (j['messages'] is List) {
      for (final m in (j['messages'] as List)) {
        if (m is Map) msgs.add(Map<String, dynamic>.from(m));
      }
    }
    return TicketModel(
      id: toIntValue(j['id']),
      subject: (j['subject'] ?? j['title'] ?? '').toString(),
      status: (j['status'] ?? 'pending').toString(),
      description: (j['description'] ?? j['message'])?.toString(),
      createdAt: j['created_at']?.toString(),
      messages: msgs,
    );
  }
}
