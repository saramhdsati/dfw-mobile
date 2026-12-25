import 'json_helpers.dart';
import 'product_models.dart';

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
  final String placement;
  final String? targetType;
  final int? targetId;
  final String? link;

  const SliderModel({
    required this.id,
    this.rawTitle,
    this.rawSubtitle,
    this.image,
    this.placement = 'home',
    this.targetType,
    this.targetId,
    this.link,
  });

  String title(String lang) => pickLocaleText(rawTitle, lang);
  String subtitle(String lang) => pickLocaleText(rawSubtitle, lang);

  factory SliderModel.fromJson(Map<String, dynamic> j) {
    return SliderModel(
      id: toIntValue(j['id']),
      rawTitle: j['title_translations'] ?? j['title'],
      rawSubtitle: j['subtitle_translations'] ?? j['subtitle'] ?? j['description'],
      image: (j['image'] ?? j['banner'])?.toString(),
      placement: (j['placement'] ?? 'home').toString(),
      targetType: j['target_type']?.toString(),
      targetId: toIntOrNull(j['target_id']),
      link: j['link']?.toString(),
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
      year: toIntOrNull(j['year']),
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
      year: toIntOrNull(j['year']),
      coverUrl: j['cover_url']?.toString(),
      vendorName: j['vendor_name'],
      shareUrl: share is Map ? share['public_url']?.toString() : null,
      pdfUrl: share is Map ? share['pdf_url']?.toString() : null,
      pages: pages,
    );
  }
}
