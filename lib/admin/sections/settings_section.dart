import 'package:flutter/material.dart';

import '../../core/brand.dart';
import '../admin_api.dart';

/// إعدادات الموقع: الاسم، الوصف، سطر التواصل، وفتح/قفل قسم الروابط.
class SettingsSection extends StatefulWidget {
  const SettingsSection({super.key, required this.api});

  final AdminApi api;

  @override
  State<SettingsSection> createState() => _SettingsSectionState();
}

class _SettingsSectionState extends State<SettingsSection> {
  final _name = TextEditingController();
  final _tagline = TextEditingController();
  final _contact = TextEditingController();
  bool _live = true;
  bool _loading = true;
  bool _saving = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _tagline.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final s = await widget.api.settings();
      if (!mounted) return;
      setState(() {
        _name.text = s.siteName;
        _tagline.text = s.tagline;
        _contact.text = s.contactLine;
        _live = s.liveEnabled;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'مش قادر أقرأ الإعدادات: $e';
      });
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await widget.api.saveSettings(
        siteName: _name.text.trim(),
        tagline: _tagline.text.trim(),
        contactLine: _contact.text.trim(),
        liveEnabled: _live,
      );
      if (!mounted) return;
      setState(() => _message = 'اتحفظت. الموقع والتطبيق هياخدوها في التحديث الجاي.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _message = 'مش قادر أحفظ: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'اسم الموقع')),
        const SizedBox(height: 12),
        TextField(
          controller: _tagline,
          decoration: const InputDecoration(labelText: 'سطر تعريفي تحت الاسم'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _contact,
          decoration: const InputDecoration(labelText: 'سطر التواصل/الدعم'),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _live,
          onChanged: (v) => setState(() => _live = v),
          title: Text('إظهار قسم الروابط (بث مباشر)', style: Brand.t(14, weight: FontWeight.w600)),
          subtitle: Text('لما يتقفل، القسم واختصاره بيختفوا من الموقع والتطبيق.',
              style: Brand.t(11.5, color: Brand.muted)),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('حفظ الإعدادات'),
        ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(_message!, style: Brand.t(12, color: Brand.green)),
          ),
        const SizedBox(height: 18),
        Text(
          'الحساب: ${widget.api.email}\nالكتابة مسموحة لحساب صاحب الموقع بس، والباقي بيقرأ فقط.',
          style: Brand.t(11.5, color: Brand.muted, height: 1.7),
        ),
      ],
    );
  }
}
