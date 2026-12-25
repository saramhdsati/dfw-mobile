import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../widgets/shared_widgets.dart';

class VendorProfileEditScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const VendorProfileEditScreen({super.key, required this.state, required this.api});

  @override
  State<VendorProfileEditScreen> createState() => _VendorProfileEditScreenState();
}

class _VendorProfileEditScreenState extends State<VendorProfileEditScreen> {
  final _nameEnCtrl = TextEditingController();
  final _nameArCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _picker = ImagePicker();
  String? _existingLogoUrl;
  String? _imagePath;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await widget.api.getVendorProfile();
      final v = data['vendor'] is Map ? data['vendor'] as Map : const {};
      _nameEnCtrl.text = pickLocaleText(v['name'], 'en');
      _nameArCtrl.text = pickLocaleText(v['name'], 'ar');
      _phoneCtrl.text = (v['phone'] ?? '').toString();
      _addrCtrl.text = (v['address'] ?? '').toString();
      _descCtrl.text = pickLocaleText(v['description'], widget.state.lang);
      _existingLogoUrl = v['image']?.toString();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickLogo() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (file != null && mounted) {
        setState(() => _imagePath = file.path);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  void dispose() {
    _nameEnCtrl.dispose();
    _nameArCtrl.dispose();
    _phoneCtrl.dispose();
    _addrCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('ملف المصنع', 'Factory Profile'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DfwAvatarPicker(
                          localPath: _imagePath,
                          remoteUrl: _existingLogoUrl,
                          buttonLabel: st.tr('تغيير شعار المصنع', 'Change Factory Logo'),
                          onPick: _pickLogo,
                          fallbackIcon: Icons.factory_outlined,
                          isCircle: false,
                        ),
                        const SizedBox(height: 12),
                        TextField(controller: _nameEnCtrl, decoration: InputDecoration(labelText: st.tr('اسم المصنع (EN) *', 'Factory Name (EN) *'))),
                        const SizedBox(height: 10),
                        TextField(controller: _nameArCtrl, decoration: InputDecoration(labelText: st.tr('اسم المصنع (AR)', 'Factory Name (AR)'))),
                        const SizedBox(height: 10),
                        TextField(controller: _phoneCtrl, decoration: InputDecoration(labelText: st.tr('هاتف المصنع', 'Phone'))),
                        const SizedBox(height: 10),
                        TextField(controller: _addrCtrl, decoration: InputDecoration(labelText: st.tr('العنوان', 'Address'))),
                        const SizedBox(height: 10),
                        TextField(controller: _descCtrl, maxLines: 3, decoration: InputDecoration(labelText: st.tr('نبذة عن المصنع', 'Description'))),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _saving
                              ? null
                              : () async {
                                  setState(() => _saving = true);
                                  try {
                                    await widget.api.updateVendorProfile(
                                      nameEn: _nameEnCtrl.text.trim(),
                                      nameAr: _nameArCtrl.text.trim(),
                                      phone: _phoneCtrl.text.trim(),
                                      address: _addrCtrl.text.trim(),
                                      descEn: _descCtrl.text.trim(),
                                      descAr: _descCtrl.text.trim(),
                                      imagePath: _imagePath,
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(st.tr('تم تحديث ملف المصنع', 'Factory profile updated'))));
                                      Navigator.of(context).pop();
                                    }
                                  } catch (e) {
                                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                                  } finally {
                                    if (mounted) setState(() => _saving = false);
                                  }
                                },
                          child: Text(_saving ? st.tr('جارٍ الحفظ...', 'Saving...') : st.tr('حفظ التغييرات', 'Save Profile')),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
