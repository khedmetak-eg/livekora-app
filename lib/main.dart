import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_scope.dart';
import 'core/brand.dart';
import 'core/config.dart';
import 'core/push.dart';
import 'core/remote.dart';
import 'core/store.dart';
import 'state/app_state.dart';
import 'user/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseKey,
  );
  // إشعارات المباريات: فايربيز بيبدأ هنا، ولو مش مضبوط (نسخة الإدارة)
  // التطبيق بيكمل عادي من غير إشعارات.
  await PushService.instance.init();
  final store = LocalStore();
  final state = AppState(remote: Remote(Supabase.instance.client), store: store);
  runApp(LiveKoraApp(state: state));
}

class LiveKoraApp extends StatefulWidget {
  const LiveKoraApp({super.key, required this.state});

  final AppState state;

  @override
  State<LiveKoraApp> createState() => _LiveKoraAppState();
}

class _LiveKoraAppState extends State<LiveKoraApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// رجع للتطبيق بعد ما كان في الخلفية: الحالة الحية تتقرا على طول، عشان
  /// مباراة بدأت وهو بعيد تبان مباشرة.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.state.refreshLive();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'لايف كورة',
        debugShowCheckedModeBanner: false,
        theme: Brand.light(),
        darkTheme: Brand.dark(),
        themeMode: ThemeMode.system,
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const BootGate(),
      ),
    );
  }
}

class BootGate extends StatefulWidget {
  const BootGate({super.key});

  @override
  State<BootGate> createState() => _BootGateState();
}

class _BootGateState extends State<BootGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppScope.of(context).init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return const ShellScreen();
  }
}
