import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';

class InfoPagesScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final bool showPolicies;

  const InfoPagesScreen({
    super.key,
    required this.state,
    required this.api,
    this.showPolicies = false,
  });

  @override
  State<InfoPagesScreen> createState() => _InfoPagesScreenState();
}

class _InfoPagesScreenState extends State<InfoPagesScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.showPolicies ? widget.api.getPolicies() : widget.api.getSupportInfo();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.showPolicies ? st.tr('الخصوصية والسياسات', 'Privacy & Policies') : st.tr('عن منصة DFW والدعم', 'About DFW & Support')),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) {
            return DfwErrorState(
              state: st,
              message: snap.error.toString(),
              onRetry: () {
                setState(() {
                  _future = widget.showPolicies ? widget.api.getPolicies() : widget.api.getSupportInfo();
                });
              },
            );
          }
          final data = snap.data ?? {};
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: data.entries.map((e) {
                      final text = pickLocaleText(e.value, st.lang).replaceAll(RegExp(r'<[^>]*>'), '').trim();
                      if (text.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.key.toUpperCase(), style: const TextStyle(color: DfwColors.deepCherry, fontSize: 12, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text(text, style: const TextStyle(height: 1.55)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
