import '../models.dart';
import 'api_base.dart';

mixin CatalogApiMixin on DfwApiBase {
  Future<Map<String, dynamic>> getPublicSettings() async {
    final res = await request('GET', '/settings/public');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    state.setPublicSettings(data);
    return data;
  }

  Future<Map<String, dynamic>> getPolicies() async {
    final res = await request('GET', '/policies');
    return res['policies'] is Map ? Map<String, dynamic>.from(res['policies'] as Map) : res;
  }

  Future<Map<String, dynamic>> getSupportInfo() async {
    final res = await request('GET', '/support-info');
    return res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
  }

  Future<List<CategoryModel>> getCategories() async {
    final res = await request('GET', '/categories', params: {'per_page': '50', 'status': 'active'});
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<SliderModel>> getSliders({String? placement}) async {
    final res = await request('GET', '/sliders', params: {
      if (placement != null && placement.isNotEmpty) 'placement': placement,
    });
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => SliderModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<PlanModel>> getPlans() async {
    final res = await request('GET', '/plans');
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => PlanModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<CategoryModel>> getCategoriesTree() async {
    final res = await request('GET', '/categories/tree');
    final list = res['data'];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<Map<String, dynamic>> getHeroShowroom() async {
    final res = await request('GET', '/hero-showroom');
    return res['showroom'] is Map ? Map<String, dynamic>.from(res['showroom'] as Map) : {};
  }

  Future<List<VendorModel>> getVendors({String search = '', int? categoryId, int page = 1}) async {
    final res = await request('GET', '/vendors', params: {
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
    final res = await request('GET', '/vendors/$id');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    return VendorModel.fromJson(data);
  }

  Future<List<ProductModel>> getProducts({
    int? vendorId,
    int? categoryId,
    String search = '',
    String sort = '',
  }) async {
    final res = await request('GET', '/products', params: {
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
    final res = await request('GET', '/products/$id');
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;
    return ProductModel.fromJson(data);
  }

  Future<List<CatalogSummaryModel>> getCatalogs({
    int? vendorId,
    String search = '',
    String season = '',
  }) async {
    final res = await request('GET', '/catalogs', params: {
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
    final res = await request('GET', '/catalogs/filters');
    final raw = res['seasons'];
    if (raw is! List) return [];
    return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
  }

  Future<CatalogDetailModel> getSharedCatalog(String shareToken) async {
    final res = await request('GET', '/catalogs/share/${Uri.encodeComponent(shareToken)}');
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
    await request('POST', '/inquiries', payload: {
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
}
