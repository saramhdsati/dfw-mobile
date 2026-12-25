import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../widgets/shared_widgets.dart';

class EditProfileScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const EditProfileScreen({super.key, required this.state, required this.api});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  final _picker = ImagePicker();
  String? _imagePath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.state.user?['name']?.toString() ?? '');
    _emailCtrl = TextEditingController(text: widget.state.user?['email']?.toString() ?? '');
    _phoneCtrl = TextEditingController(text: widget.state.user?['phone']?.toString() ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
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
  Widget build(BuildContext context) {
    final st = widget.state;
    final currentAvatar = st.user?['image']?.toString();
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('تعديل الملف الشخصي', 'Edit Profile'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DfwAvatarPicker(
                    localPath: _imagePath,
                    remoteUrl: currentAvatar,
                    buttonLabel: st.tr('تغيير الصورة الشخصية', 'Change Profile Photo'),
                    onPick: _pickPhoto,
                    isCircle: true,
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: st.tr('الاسم *', 'Name *'))),
                  const SizedBox(height: 12),
                  TextField(controller: _emailCtrl, decoration: InputDecoration(labelText: st.tr('البريد الإلكتروني *', 'Email *'))),
                  const SizedBox(height: 12),
                  TextField(controller: _phoneCtrl, decoration: InputDecoration(labelText: st.tr('رقم الهاتف', 'Phone'))),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            setState(() => _saving = true);
                            try {
                              await widget.api.updateProfile(
                                name: _nameCtrl.text.trim(),
                                email: _emailCtrl.text.trim(),
                                phone: _phoneCtrl.text.trim(),
                                imagePath: _imagePath,
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(st.tr('تم تحديث البيانات', 'Profile updated'))),
                                );
                                Navigator.of(context).pop();
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                              }
                            } finally {
                              if (mounted) setState(() => _saving = false);
                            }
                          },
                    child: Text(_saving ? st.tr('جارٍ الحفظ...', 'Saving...') : st.tr('حفظ التعديلات', 'Save Changes')),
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
