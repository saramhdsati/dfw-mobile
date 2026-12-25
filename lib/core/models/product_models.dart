import 'catalog_models.dart';
import 'json_helpers.dart';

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
      maxQty: toIntOrNull(j['max_qty'] ?? j['max'] ?? j['to']),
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

  static List<String> _stringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e?.toString().trim() ?? '').where((e) => e.isNotEmpty).toList();
  }

  factory ProductModel.fromJson(Map<String, dynamic> j) {
    final catsList = <CategoryModel>[];
    if (j['categories'] is List) {
      for (final c in (j['categories'] as List)) {
        if (c is Map) catsList.add(CategoryModel.fromJson(Map<String, dynamic>.from(c)));
      }
    }
    final tiers = <WholesaleTier>[];
    if (j['wholesale_tiers'] is List) {
      for (final t in (j['wholesale_tiers'] as List)) {
        if (t is Map) tiers.add(WholesaleTier.fromJson(Map<String, dynamic>.from(t)));
      }
    }
    final variantsList = <ProductVariantModel>[];
    if (j['variants'] is List) {
      for (final v in (j['variants'] as List)) {
        if (v is Map) variantsList.add(ProductVariantModel.fromJson(Map<String, dynamic>.from(v)));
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
      sizes: _stringList(j['sizes']),
      images: _stringList(j['images']),
      sourceExtras: _stringList(j['source_extras']),
      categories: catsList,
      wholesaleTiers: tiers,
      variants: variantsList,
      vendor: vendorMap != null ? VendorModel.fromJson(vendorMap) : null,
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
