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

String formatDfwDateTime(String? raw, String lang, {DateTime? now}) {
  if (raw == null) return '';
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final parsed = DateTime.tryParse(trimmed);
  if (parsed == null) return trimmed;

  final dt = parsed.toLocal();
  final current = now ?? DateTime.now();
  final diff = current.difference(dt);

  if (!diff.isNegative) {
    if (diff.inSeconds < 60) {
      return lang == 'ar' ? 'الآن' : 'Just now';
    }
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      if (lang == 'ar') {
        if (m == 1) return 'منذ دقيقة';
        if (m == 2) return 'منذ دقيقتين';
        if (m <= 10) return 'منذ $m دقائق';
        return 'منذ $m دقيقة';
      }
      return m == 1 ? '1 min ago' : '$m mins ago';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      if (lang == 'ar') {
        if (h == 1) return 'منذ ساعة';
        if (h == 2) return 'منذ ساعتين';
        if (h <= 10) return 'منذ $h ساعات';
        return 'منذ $h ساعة';
      }
      return h == 1 ? '1 hr ago' : '$h hrs ago';
    }
    if (diff.inDays < 7) {
      final d = diff.inDays;
      if (lang == 'ar') {
        if (d == 1) return 'منذ يوم';
        if (d == 2) return 'منذ يومين';
        return 'منذ $d أيام';
      }
      return d == 1 ? '1 day ago' : '$d days ago';
    }
  }

  // >= 7 days (or future date): show exact date + 12h AM/PM time
  const monthsEn = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minStr = dt.minute.toString().padLeft(2, '0');
  final isPm = dt.hour >= 12;
  final period = lang == 'ar' ? (isPm ? 'م' : 'ص') : (isPm ? 'PM' : 'AM');
  final timeStr = '$hour12:$minStr $period';

  if (lang == 'ar') {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} · $timeStr';
  }
  return '${dt.day} ${monthsEn[dt.month - 1]} ${dt.year} · $timeStr';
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
  final List<CategoryModel> children;

  const CategoryModel({
    required this.id,
    required this.rawName,
    this.slug,
    this.image,
    this.children = const [],
  });

  String name(String lang) => pickLocaleText(rawName, lang);

  factory CategoryModel.fromJson(Map<String, dynamic> j) {
    final kids = <CategoryModel>[];
    if (j['children'] is List) {
      for (final c in (j['children'] as List)) {
        if (c is Map) {
          kids.add(CategoryModel.fromJson(Map<String, dynamic>.from(c)));
        }
      }
    }
    return CategoryModel(
      id: toIntValue(j['id']),
      rawName: j['name'],
      slug: j['slug']?.toString(),
      image: j['image']?.toString(),
      children: kids,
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
  final bool isActive;
  final bool isBookable;
  final String? lifecycleStatus;
  final double ratingAvg;
  final int ratingCount;
  final List<String> sizes;
  final List<String> images;
  final List<String> sourceExtras;
  final List<CategoryModel> categories;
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
    this.isActive = true,
    this.isBookable = false,
    this.lifecycleStatus,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    required this.sizes,
    this.images = const [],
    this.sourceExtras = const [],
    this.categories = const [],
    this.wholesaleTiers = const [],
    this.variants = const [],
    this.vendor,
  });

  String name(String lang) => pickLocaleText(rawName, lang);
  String description(String lang) => pickLocaleText(rawDesc, lang);
  String? get bestImage =>
      frontImage ?? thumbImage ?? (images.isNotEmpty ? images.first : null) ?? backImage ?? sideImage;

  List<String> get galleryImages {
    final list = <String>[];
    for (final img in [frontImage, backImage, sideImage, thumbImage, ...images, ...sourceExtras]) {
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

    final imgsList = <String>[];
    if (j['images'] is List) {
      for (final img in (j['images'] as List)) {
        final s = img?.toString().trim() ?? '';
        if (s.isNotEmpty) imgsList.add(s);
      }
    }

    final srcExtras = <String>[];
    if (j['source_extras'] is List) {
      for (final img in (j['source_extras'] as List)) {
        final s = img?.toString().trim() ?? '';
        if (s.isNotEmpty) srcExtras.add(s);
      }
    }

    final catsList = <CategoryModel>[];
    if (j['categories'] is List) {
      for (final c in (j['categories'] as List)) {
        if (c is Map) {
          catsList.add(CategoryModel.fromJson(Map<String, dynamic>.from(c)));
        }
      }
    }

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
      frontImage: (j['front_image'] ?? j['source_front'] ?? j['piece_image_url'])?.toString(),
      sideImage: (j['side_image'] ?? j['source_side'])?.toString(),
      backImage: (j['back_image'] ?? j['source_back'])?.toString(),
      thumbImage: (j['thumb_image'] ?? j['thumbnail'] ?? j['piece_image_url'])?.toString(),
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
      isActive: j['is_active'] != false && j['is_active'] != 0,
      isBookable: j['is_bookable'] == true || j['is_bookable'] == 1,
      lifecycleStatus: (j['lifecycle_status'] ?? j['approval_status'])?.toString(),
      ratingAvg: toDoubleOrNull(rating['average']) ?? 0,
      ratingCount: toIntValue(rating['count']),
      sizes: sizesList,
      images: imgsList,
      sourceExtras: srcExtras,
      categories: catsList,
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

class BranchModel {
  final int id;
  final int vendorId;
  final dynamic rawName;
  final String address;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final bool isActive;

  const BranchModel({
    required this.id,
    required this.vendorId,
    required this.rawName,
    required this.address,
    this.phone,
    this.latitude,
    this.longitude,
    this.isActive = true,
  });

  String name(String lang) => pickLocaleText(rawName, lang);

  factory BranchModel.fromJson(Map<String, dynamic> j) {
    return BranchModel(
      id: toIntValue(j['id']),
      vendorId: toIntValue(j['vendor_id']),
      rawName: j['name'],
      address: (j['address'] ?? '').toString(),
      phone: j['phone']?.toString(),
      latitude: toDoubleOrNull(j['latitude']),
      longitude: toDoubleOrNull(j['longitude']),
      isActive: j['is_active'] != false,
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
        if (item is Map) {
          itemsList.add(VendorOrderItemModel.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return VendorOrderModel(
      id: toIntValue(j['id']),
      orderId: toIntValue(j['order_id']),
      vendorId: toIntValue(j['vendor_id']),
      branchId: j['branch_id'] != null ? toIntValue(j['branch_id']) : null,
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
    final rawAttach = j['attachments'];
    final attachList = <String>[];
    if (rawAttach is List) {
      for (final a in rawAttach) {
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
        if (m is Map) {
          msgs.add(TicketMessageModel.fromJson(Map<String, dynamic>.from(m)));
        }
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
      userId: j['user_id'] != null ? toIntValue(j['user_id']) : null,
      vendorId: j['vendor_id'] != null ? toIntValue(j['vendor_id']) : null,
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
      year: j['year'] != null ? toIntValue(j['year']) : null,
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
