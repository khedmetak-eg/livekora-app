import 'package:flutter/material.dart';

import '../core/brand.dart';
import '../core/models.dart';
import '../core/remote.dart';
import '../core/store.dart';
import 'admin_api.dart';
import 'sections/library_section.dart';
import 'sections/matches_section.dart';
import 'sections/news_section.dart';
import 'sections/settings_section.dart';

/// لوحة واحدة بأربع أقسام: المباريات، مكتبة الروابط، الأخبار، الإعدادات.
class AdminHome extends StatefulWidget {
  const AdminHome({super.key, required this.api, required this.onSignOut});

  final AdminApi api;
  final Future<void> Function() onSignOut;

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _tab = 0;
  AppData? _data;
  bool _loadingData = true;
  String? _dataError;

  final LocalStore _store = LocalStore();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loadingData = true;
      _dataError = null;
    });
    try {
      final raw = await Remote(widget.api.client).fetchDataRaw();
      if (!mounted) return;
      setState(() {
        _data = AppData.fromJson(raw);
        _loadingData = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _dataError = 'مش قادر أجيب قائمة المباريات: $e';
        _loadingData = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['المباريات', 'مكتبة الروابط', 'الأخبار', 'الإعدادات'];
    return Scaffold(
      appBar: AppBar(
        title: Text('لايف كورة — ${titles[_tab]}', style: Brand.t(16, weight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'تحديث المباريات',
            onPressed: _loadingData ? null : _loadData,
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'out') widget.onSignOut();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'out',
                child: Text('تسجيل الخروج (${widget.api.email})', style: Brand.t(13)),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loadingData) const LinearProgressIndicator(minHeight: 2),
          if (_dataError != null)
            Container(
              width: double.infinity,
              color: Brand.amber.withOpacity(0.1),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(_dataError!, style: Brand.t(12, color: Brand.amber)),
            ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                MatchesSection(api: widget.api, data: _data),
                LibrarySection(api: widget.api, data: _data, store: _store),
                NewsSection(api: widget.api, generated: _data?.news ?? const []),
                SettingsSection(api: widget.api),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.sports_soccer_outlined), selectedIcon: Icon(Icons.sports_soccer), label: 'المباريات'),
          NavigationDestination(icon: Icon(Icons.link), selectedIcon: Icon(Icons.link), label: 'الروابط'),
          NavigationDestination(icon: Icon(Icons.article_outlined), selectedIcon: Icon(Icons.article), label: 'الأخبار'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'الإعدادات'),
        ],
      ),
    );
  }
}
