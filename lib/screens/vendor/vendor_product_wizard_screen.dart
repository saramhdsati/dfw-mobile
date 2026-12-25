import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';
import 'vendor_category_tree_selector.dart';

class _WizardTierRow {
  final TextEditingController minCtrl;
  final TextEditingController maxCtrl;
  final TextEditingController priceCtrl;
  final TextEditingController labelCtrl;

  _WizardTierRow({int? minQty, int? maxQty, double? price, String? label})
      : minCtrl = TextEditingController(text: minQty != null ? '$minQty' : ''),
        maxCtrl = TextEditingController(text: maxQty != null ? '$maxQty' : ''),
        priceCtrl = TextEditingController(text: price != null ? price.toStringAsFixed(0) : ''),
        labelCtrl = TextEditingController(text: label ?? '');

  void dispose() {
    minCtrl.dispose();
    maxCtrl.dispose();
    priceCtrl.dispose();
    labelCtrl.dispose();
  }
}

class VendorProductFormScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final ProductModel? existing;

  const VendorProductFormScreen({
    super.key,
    required this.state,
    required this.api,
    this.existing,
  });

  @override
  State<VendorProductFormScreen> createState() => _VendorProductFormScreenState();
}

class _VendorProductFormScreenState extends State<VendorProductFormScreen> {
  int _step = 0;
  final _picker = ImagePicker();

  String _type = 'simple';
  late final TextEditingController _nameEnCtrl;
  late final TextEditingController _nameArCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _slugCtrl;
  late final TextEditingController _descEnCtrl;
  late final TextEditingController _descArCtrl;

  late final TextEditingController _priceCtrl;
  late final TextEditingController _discountCtrl;
  String _discountType = 'fixed';
  late final TextEditingController _moqCtrl;
  late List<String> _sizes;
  final _customSizeCtrl = TextEditingController();
  final List<_WizardTierRow> _tierRows = [];
  List<BranchModel> _branches = [];
  final Map<int, TextEditingController> _branchStockCtrls = {};
  bool _isActive = true;
  bool _isFeatured = false;
  bool _isNew = true;
  bool _isBookable = false;

  List<CategoryModel> _categoriesTree = [];
  final Set<int> _selectedCategories = {};
  final Set<int> _collapsedCategoryIds = {};
  bool _loadingMeta = true;

  String? _thumbnailPath;
  final List<String> _imagePaths = [];
  String? _sourceFrontPath;
  String? _sourceBackPath;
  String? _sourceSidePath;
  final List<String> _sourceExtraPaths = [];

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _type = p?.type ?? 'simple';
    _nameEnCtrl = TextEditingController(text: p != null ? pickLocaleText(p.rawName, 'en') : '');
    _nameArCtrl = TextEditingController(text: p != null ? pickLocaleText(p.rawName, 'ar') : '');
    _skuCtrl = TextEditingController(text: p?.sku ?? '');
    _slugCtrl = TextEditingController(text: p?.slug ?? '');
    _descEnCtrl = TextEditingController(text: p != null ? pickLocaleText(p.rawDesc, 'en') : '');
    _descArCtrl = TextEditingController(text: p != null ? pickLocaleText(p.rawDesc, 'ar') : '');
    _priceCtrl = TextEditingController(text: p?.price?.toStringAsFixed(0) ?? '');
    _discountCtrl = TextEditingController(text: p?.discount?.toStringAsFixed(0) ?? '');
    _discountType = (p?.discountType?.isNotEmpty == true) ? p!.discountType! : 'fixed';
    _moqCtrl = TextEditingController(text: (p?.moq ?? 10).toString());
    _sizes = List<String>.from(p?.sizes ?? const ['M', 'L', 'XL']);
    _isActive = p?.isActive ?? true;
    _isFeatured = p?.isFeatured ?? false;
    _isNew = p?.isNew ?? true;
    _isBookable = p?.isBookable ?? false;

    if (p != null) {
      for (final c in p.categories) {
        _selectedCategories.add(c.id);
      }
      for (final t in p.wholesaleTiers) {
        _tierRows.add(_WizardTierRow(minQty: t.minQty, maxQty: t.maxQty, price: t.price, label: t.label));
      }
    }
    _loadMetadata();
  }

  Future<void> _loadMetadata() async {
    setState(() => _loadingMeta = true);
    try {
      final results = await Future.wait([
        widget.api.getCategoriesTree().catchError((_) => <CategoryModel>[]),
        widget.api.getVendorBranches().catchError((_) => <BranchModel>[]),
      ]);
      if (!mounted) return;
      final cats = results[0] as List<CategoryModel>;
      final branches = results[1] as List<BranchModel>;
      setState(() {
        _categoriesTree = cats;
        _branches = branches;
        for (final b in branches) {
          _branchStockCtrls.putIfAbsent(b.id, () => TextEditingController(text: '20'));
        }
        _loadingMeta = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMeta = false);
    }
  }

  @override
  void dispose() {
    _nameEnCtrl.dispose();
    _nameArCtrl.dispose();
    _skuCtrl.dispose();
    _slugCtrl.dispose();
    _descEnCtrl.dispose();
    _descArCtrl.dispose();
    _priceCtrl.dispose();
    _discountCtrl.dispose();
    _moqCtrl.dispose();
    _customSizeCtrl.dispose();
    for (final r in _tierRows) {
      r.dispose();
    }
    for (final c in _branchStockCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validateStep(int stepIdx) {
    final st = widget.state;
    if (stepIdx == 0 && _nameEnCtrl.text.trim().isEmpty) {
      setState(() => _error = st.tr('يرجى إدخال اسم الموديل بالإنجليزية (Name EN).', 'Please enter English product name.'));
      return false;
    }
    if (stepIdx == 1 && (double.tryParse(_priceCtrl.text.trim()) ?? 0) <= 0) {
      setState(() => _error = st.tr('يرجى إدخال سعر جملة أكبر من صفر.', 'Please enter a wholesale price greater than 0.'));
      return false;
    }
    setState(() => _error = null);
    return true;
  }

  void _nextStep() {
    if (_validateStep(_step) && _step < 4) setState(() => _step++);
  }

  void _prevStep() {
    setState(() {
      _error = null;
      if (_step > 0) _step--;
    });
  }

  Future<void> _pickSingleImage(ValueChanged<String> onPicked) async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (file != null && mounted) setState(() => onPicked(file.path));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _pickMultiImages(List<String> target, {int limit = 10}) async {
    try {
      final files = await _picker.pickMultiImage(imageQuality: 85);
      if (files.isNotEmpty && mounted) {
        setState(() {
          for (final f in files) {
            if (target.length < limit && !target.contains(f.path)) target.add(f.path);
          }
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _save() async {
    if (!_validateStep(0) || !_validateStep(1)) return;
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    final discount = double.tryParse(_discountCtrl.text.trim());
    final moq = int.tryParse(_moqCtrl.text.trim()) ?? 1;

    final tiers = <Map<String, dynamic>>[];
    for (final row in _tierRows) {
      final minQty = int.tryParse(row.minCtrl.text.trim());
      final tierPrice = double.tryParse(row.priceCtrl.text.trim());
      if (minQty != null && minQty > 0 && tierPrice != null && tierPrice > 0) {
        final maxQty = int.tryParse(row.maxCtrl.text.trim());
        tiers.add({
          'min_qty': minQty,
          'max_qty': ?maxQty,
          'price': tierPrice,
          if (row.labelCtrl.text.trim().isNotEmpty) 'label': row.labelCtrl.text.trim(),
        });
      }
    }

    final stocks = <int, int>{};
    _branchStockCtrls.forEach((branchId, ctrl) {
      final q = int.tryParse(ctrl.text.trim());
      if (q != null && q >= 0) stocks[branchId] = q;
    });

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.existing == null) {
        await widget.api.createVendorProduct(
          type: _type,
          nameEn: _nameEnCtrl.text.trim(),
          nameAr: _nameArCtrl.text.trim(),
          descriptionEn: _descEnCtrl.text.trim(),
          descriptionAr: _descArCtrl.text.trim(),
          sku: _skuCtrl.text.trim(),
          slug: _slugCtrl.text.trim(),
          price: price,
          discount: discount,
          discountType: _discountType,
          moq: moq,
          categories: _selectedCategories.toList(),
          sizes: _sizes,
          wholesaleTiers: tiers,
          branchStocks: stocks,
          isActive: _isActive,
          isFeatured: _isFeatured,
          isNew: _isNew,
          isBookable: _isBookable,
          thumbnailPath: _thumbnailPath,
          imagePaths: _imagePaths,
          sourceFrontPath: _sourceFrontPath,
          sourceBackPath: _sourceBackPath,
          sourceSidePath: _sourceSidePath,
          sourceExtraPaths: _sourceExtraPaths,
        );
      } else {
        await widget.api.updateVendorProduct(
          widget.existing!.id,
          type: _type,
          nameEn: _nameEnCtrl.text.trim(),
          nameAr: _nameArCtrl.text.trim(),
          descriptionEn: _descEnCtrl.text.trim(),
          descriptionAr: _descArCtrl.text.trim(),
          sku: _skuCtrl.text.trim(),
          slug: _slugCtrl.text.trim(),
          price: price,
          discount: discount,
          discountType: _discountType,
          moq: moq,
          categories: _selectedCategories.toList(),
          sizes: _sizes,
          wholesaleTiers: tiers,
          branchStocks: stocks,
          isActive: _isActive,
          isFeatured: _isFeatured,
          isNew: _isNew,
          isBookable: _isBookable,
          thumbnailPath: _thumbnailPath,
          imagePaths: _imagePaths,
          sourceFrontPath: _sourceFrontPath,
          sourceBackPath: _sourceBackPath,
          sourceSidePath: _sourceSidePath,
          sourceExtraPaths: _sourceExtraPaths,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final stepsMeta = [
      (st.tr('البيانات الأساسية', 'Basic Info'), Icons.info_outline_rounded),
      (st.tr('التسعير والمخزون', 'Pricing & Stock'), Icons.sell_outlined),
      (st.tr('التصنيفات', 'Categories'), Icons.category_outlined),
      (st.tr('الصور الأصلية والمعرض', 'Photos & Source'), Icons.photo_library_outlined),
      (st.tr('المراجعة والحفظ', 'Review & Publish'), Icons.fact_check_outlined),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? st.tr('معالج إضافة موديل', 'Add Product Wizard') : st.tr('تعديل الموديل', 'Edit Product Wizard')),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: Text('${_step + 1} / ${stepsMeta.length}', style: const TextStyle(fontWeight: FontWeight.w800, color: DfwColors.deepCherry)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, border: const Border(bottom: BorderSide(color: DfwColors.line))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: (_step + 1) / stepsMeta.length,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(999),
                  color: DfwColors.deepCherry,
                  backgroundColor: DfwColors.surfaceSoft,
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(stepsMeta.length, (i) {
                      final active = i == _step;
                      final done = i < _step;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            if (i < _step || _validateStep(_step)) setState(() => _step = i);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: active ? DfwColors.deepCherry : (done ? DfwColors.successSoft : DfwColors.surfaceSoft),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              children: [
                                Icon(done ? Icons.check_rounded : stepsMeta[i].$2, size: 14, color: active ? Colors.white : (done ? DfwColors.success : DfwColors.muted)),
                                const SizedBox(width: 6),
                                Text('${i + 1}. ${stepsMeta[i].$1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : (done ? DfwColors.success : DfwColors.muted))),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: DfwColors.dangerSoft, borderRadius: BorderRadius.circular(12)),
              child: Text(_error!, style: const TextStyle(color: DfwColors.onDangerSoft, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_step == 0) _buildStepBasicInfo(st),
                if (_step == 1) _buildStepPricingAndStock(st),
                if (_step == 2)
                  CategoryTreeSelector(
                    state: st,
                    categoriesTree: _categoriesTree,
                    selectedIds: _selectedCategories,
                    collapsedIds: _collapsedCategoryIds,
                    loading: _loadingMeta,
                    onReload: _loadMetadata,
                    onToggleSelect: (id) {
                      setState(() {
                        if (!_selectedCategories.remove(id)) _selectedCategories.add(id);
                      });
                    },
                    onToggleCollapse: (id) {
                      setState(() {
                        if (!_collapsedCategoryIds.remove(id)) _collapsedCategoryIds.add(id);
                      });
                    },
                  ),
                if (_step == 3) _buildStepImages(st),
                if (_step == 4) _buildStepReview(st),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(color: Theme.of(context).cardColor, border: const Border(top: BorderSide(color: DfwColors.line))),
          child: Row(
            children: [
              if (_step > 0)
                Expanded(
                  child: OutlinedButton.icon(onPressed: _saving ? null : _prevStep, icon: const Icon(Icons.arrow_back_rounded, size: 18), label: Text(st.tr('السابق', 'Previous'))),
                ),
              if (_step > 0) const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _step < 4
                    ? FilledButton.icon(onPressed: _nextStep, icon: const Icon(Icons.arrow_forward_rounded, size: 18), label: Text(st.tr('التالي', 'Next')))
                    : FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.check_circle_outline_rounded, size: 18),
                        label: Text(_saving ? st.tr('جارٍ الحفظ...', 'Saving...') : st.tr('حفظ ونشر الموديل', 'Save Product')),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepBasicInfo(AppState st) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(st.tr('نوع الموديل', 'Product Type'), style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'simple', label: Text(st.tr('بسيط (Simple)', 'Simple'))),
                ButtonSegment(value: 'variable', label: Text(st.tr('متغير (Variable)', 'Variable'))),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            if (_type == 'variable') ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: DfwColors.primarySoft, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  st.tr(
                    'ملاحظة: مصفوفة المتغيرات المتقدمة (Variant Options IDs) غير متاحة بعد في API الموبايل، ويمكنك إضافة المقاسات والشرائح والصور هنا وتعديل خيارات الألوان عبر لوحة الويب.',
                    'Note: Variant attribute option lookup (/api/variants) is not yet exposed in mobile API. Sizes, wholesale tiers, and source images are saved directly.',
                  ),
                  style: const TextStyle(fontSize: 11.5, color: DfwColors.onPrimarySoft),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(controller: _nameEnCtrl, decoration: InputDecoration(labelText: st.tr('اسم الموديل (EN) *', 'Product Name (EN) *'))),
            const SizedBox(height: 10),
            TextField(controller: _nameArCtrl, decoration: InputDecoration(labelText: st.tr('اسم الموديل (AR)', 'Product Name (AR)'))),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: _skuCtrl, decoration: const InputDecoration(labelText: 'SKU'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: _slugCtrl, decoration: InputDecoration(labelText: st.tr('الرابط (Slug)', 'Slug (optional)')))),
              ],
            ),
            const SizedBox(height: 10),
            TextField(controller: _descEnCtrl, maxLines: 3, decoration: InputDecoration(labelText: st.tr('المواصفات (EN)', 'Description (EN)'))),
            const SizedBox(height: 10),
            TextField(controller: _descArCtrl, maxLines: 3, decoration: InputDecoration(labelText: st.tr('المواصفات (AR)', 'Description (AR)'))),
          ],
        ),
      ),
    );
  }

  Widget _buildStepPricingAndStock(AppState st) {
    const presetSizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL', '3XL'];
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(st.tr('التسعير والحد الأدنى', 'Pricing & MOQ'), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: '${st.tr('سعر الجملة', 'Wholesale Price')} *'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _moqCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'MOQ *'))),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _discountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: st.tr('الخصم (اختياري)', 'Discount')))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _discountType,
                        decoration: InputDecoration(labelText: st.tr('نوع الخصم', 'Discount Type')),
                        items: [
                          DropdownMenuItem(value: 'fixed', child: Text(st.tr('مبلغ ثابت', 'Fixed'))),
                          DropdownMenuItem(value: 'percentage', child: Text(st.tr('نسبة %', 'Percent %'))),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _discountType = v);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(st.tr('شرائح أسعار الجملة', 'Wholesale Tiers (B2B)'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    TextButton.icon(icon: const Icon(Icons.add_circle_outline, size: 18), label: Text(st.tr('إضافة شريحة', 'Add Tier')), onPressed: () => setState(() => _tierRows.add(_WizardTierRow()))),
                  ],
                ),
                if (_tierRows.isEmpty) Text(st.tr('لا توجد شرائح مضافة بعد.', 'No wholesale tiers added yet.'), style: const TextStyle(color: DfwColors.muted, fontSize: 12)),
                ...List.generate(_tierRows.length, (i) {
                  final r = _tierRows[i];
                  return Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Expanded(child: TextField(controller: r.minCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: st.tr('من كمية', 'Min Qty')))),
                        const SizedBox(width: 6),
                        Expanded(child: TextField(controller: r.maxCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: st.tr('إلى كمية', 'Max Qty')))),
                        const SizedBox(width: 6),
                        Expanded(child: TextField(controller: r.priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: st.tr('السعر', 'Price')))),
                        IconButton(icon: const Icon(Icons.delete_outline, color: DfwColors.danger), onPressed: () => setState(() => _tierRows.removeAt(i).dispose())),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(st.tr('المقاسات المتوفرة', 'Sizes'), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: presetSizes.map((sz) {
                    return FilterChip(
                      label: Text(sz),
                      selected: _sizes.contains(sz),
                      onSelected: (v) {
                        setState(() {
                          if (v) {
                            if (!_sizes.contains(sz)) _sizes.add(sz);
                          } else {
                            _sizes.remove(sz);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _customSizeCtrl, decoration: InputDecoration(hintText: st.tr('أضف مقاساً مخصصاً (مثل 42)', 'Add custom size...'), isDense: true))),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () {
                        final v = _customSizeCtrl.text.trim();
                        if (v.isNotEmpty && !_sizes.contains(v)) {
                          setState(() {
                            _sizes.add(v);
                            _customSizeCtrl.clear();
                          });
                        }
                      },
                      child: Text(st.tr('إضافة', 'Add')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_branches.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(st.tr('مخزون الفروع الابتدائي', 'Initial Branch Stocks'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  ..._branches.map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TextField(controller: _branchStockCtrls[b.id], keyboardType: TextInputType.number, decoration: InputDecoration(labelText: '${b.name(st.lang)} (${st.tr('الكمية', 'Qty')})')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              SwitchListTile(title: Text(st.tr('الموديل نشط (Active)', 'Active')), value: _isActive, onChanged: (v) => setState(() => _isActive = v)),
              const Divider(height: 1),
              SwitchListTile(title: Text(st.tr('موديل مميز (Featured)', 'Featured Product')), value: _isFeatured, onChanged: (v) => setState(() => _isFeatured = v)),
              const Divider(height: 1),
              SwitchListTile(title: Text(st.tr('وصول جديد (New Arrival)', 'New Arrival')), value: _isNew, onChanged: (v) => setState(() => _isNew = v)),
              const Divider(height: 1),
              SwitchListTile(title: Text(st.tr('قابل للحجز المسبق (Bookable)', 'Bookable Sample')), value: _isBookable, onChanged: (v) => setState(() => _isBookable = v)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepImages(AppState st) {
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(st.tr('الصورة الرئيسية ومعرض العرض', 'Display Thumbnail & Gallery'), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                _SingleImageTile(st: st, label: st.tr('الصورة المصغرة (Thumbnail)', 'Thumbnail Image'), localPath: _thumbnailPath, existingUrl: widget.existing?.thumbImage, onPick: () => _pickSingleImage((p) => _thumbnailPath = p), onClear: _thumbnailPath != null ? () => setState(() => _thumbnailPath = null) : null),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${st.tr('صور المعرض', 'Gallery Images')} (${_imagePaths.length}/10)', style: const TextStyle(fontWeight: FontWeight.w700)),
                    OutlinedButton.icon(icon: const Icon(Icons.add_photo_alternate_outlined, size: 18), label: Text(st.tr('اختيار صور', 'Add Photos')), onPressed: () => _pickMultiImages(_imagePaths, limit: 10)),
                  ],
                ),
                if (_imagePaths.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _LocalPhotoStrip(paths: _imagePaths, onRemove: (idx) => setState(() => _imagePaths.removeAt(idx))),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(st.tr('صور المصدر الأصلية (للمراجعة والـ AI)', 'Original Source Photos (Front / Back / Side / Extras)'), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                _SingleImageTile(st: st, label: st.tr('الصورة الأمامية (Source Front)', 'Source Front'), localPath: _sourceFrontPath, existingUrl: widget.existing?.frontImage, onPick: () => _pickSingleImage((p) => _sourceFrontPath = p), onClear: _sourceFrontPath != null ? () => setState(() => _sourceFrontPath = null) : null),
                const SizedBox(height: 10),
                _SingleImageTile(st: st, label: st.tr('الصورة الخلفية (Source Back)', 'Source Back'), localPath: _sourceBackPath, existingUrl: widget.existing?.backImage, onPick: () => _pickSingleImage((p) => _sourceBackPath = p), onClear: _sourceBackPath != null ? () => setState(() => _sourceBackPath = null) : null),
                const SizedBox(height: 10),
                _SingleImageTile(st: st, label: st.tr('الصورة الجانبية (Source Side)', 'Source Side'), localPath: _sourceSidePath, existingUrl: widget.existing?.sideImage, onPick: () => _pickSingleImage((p) => _sourceSidePath = p), onClear: _sourceSidePath != null ? () => setState(() => _sourceSidePath = null) : null),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${st.tr('زوايا إضافية', 'Extra Source Angles')} (${_sourceExtraPaths.length}/10)', style: const TextStyle(fontWeight: FontWeight.w700)),
                    OutlinedButton.icon(icon: const Icon(Icons.collections_outlined, size: 18), label: Text(st.tr('إضافة زوايا', 'Add Extras')), onPressed: () => _pickMultiImages(_sourceExtraPaths, limit: 10)),
                  ],
                ),
                if (_sourceExtraPaths.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _LocalPhotoStrip(paths: _sourceExtraPaths, onRemove: (idx) => setState(() => _sourceExtraPaths.removeAt(idx))),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepReview(AppState st) {
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(st.tr('ملخص الموديل قبل الإرسال', 'Product Submission Summary'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const Divider(height: 18),
                DfwKeyValueRow(label: st.tr('النوع', 'Type'), value: _type.toUpperCase()),
                DfwKeyValueRow(label: st.tr('الاسم (EN)', 'Name (EN)'), value: _nameEnCtrl.text.trim()),
                if (_nameArCtrl.text.trim().isNotEmpty) DfwKeyValueRow(label: st.tr('الاسم (AR)', 'Name (AR)'), value: _nameArCtrl.text.trim()),
                if (_skuCtrl.text.trim().isNotEmpty) DfwKeyValueRow(label: 'SKU', value: _skuCtrl.text.trim()),
                DfwKeyValueRow(label: st.tr('السعر الأساسي', 'Price'), value: '${_priceCtrl.text.trim()} ${st.currencyLabel}'),
                DfwKeyValueRow(label: 'MOQ', value: _moqCtrl.text.trim()),
                DfwKeyValueRow(label: st.tr('التصنيفات المختارة', 'Categories'), value: '${_selectedCategories.length}'),
                DfwKeyValueRow(label: st.tr('شرائح الجملة', 'Wholesale Tiers'), value: '${_tierRows.length}'),
                DfwKeyValueRow(label: st.tr('المقاسات', 'Sizes'), value: _sizes.join(', ')),
                DfwKeyValueRow(
                  label: st.tr('الصور المرفقة', 'Attached Images'),
                  value: 'Thumb: ${_thumbnailPath != null ? 1 : 0}, Gallery: ${_imagePaths.length}, Front: ${_sourceFrontPath != null ? 1 : 0}, Back: ${_sourceBackPath != null ? 1 : 0}, Side: ${_sourceSidePath != null ? 1 : 0}, Extras: ${_sourceExtraPaths.length}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: DfwColors.surfaceSoft,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: DfwColors.deepCherry, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    st.tr(
                      'خطوة المنتجات المرتبطة (Related Products) غير مفعلة حالياً في نقطة نهاية /api/vendor/products بالباك إند. جميع البيانات والصور الأخرى سترفع مباشرة.',
                      'Note: Related/Cross-sell/Upsell products are currently web-only and not validated by /api/vendor/products. All other fields and multi-images upload directly.',
                    ),
                    style: const TextStyle(fontSize: 12, color: DfwColors.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SingleImageTile extends StatelessWidget {
  final AppState st;
  final String label;
  final String? localPath;
  final String? existingUrl;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  const _SingleImageTile({required this.st, required this.label, required this.localPath, required this.existingUrl, required this.onPick, this.onClear});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(border: Border.all(color: DfwColors.line), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(width: 56, height: 56, child: localPath != null ? Image.file(File(localPath!), fit: BoxFit.cover) : DfwNetworkImage(url: existingUrl, fit: BoxFit.contain)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
          if (onClear != null) IconButton(onPressed: onClear, icon: const Icon(Icons.close, size: 18, color: DfwColors.danger)),
          OutlinedButton(onPressed: onPick, child: Text(localPath != null ? st.tr('تغيير', 'Change') : st.tr('اختيار', 'Pick'))),
        ],
      ),
    );
  }
}

class _LocalPhotoStrip extends StatelessWidget {
  final List<String> paths;
  final ValueChanged<int> onRemove;

  const _LocalPhotoStrip({required this.paths, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: paths.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          return Stack(
            children: [
              ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(paths[i]), width: 84, height: 84, fit: BoxFit.cover)),
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: () => onRemove(i),
                  child: Container(padding: const EdgeInsets.all(3), decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.close, size: 14, color: Colors.white)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
