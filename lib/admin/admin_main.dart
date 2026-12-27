import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/brand.dart';
import '../core/config.dart';
import 'admin_api.dart';
import 'admin_home.dart';
import 'admin_login.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseKey,
  );
  runApp(const LiveKoraAdminApp());
}

class LiveKoraAdminApp extends StatelessWidget {
  const LiveKoraAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'لايف كورة — الإدارة',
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
      home: const AdminGate(),
    );
  }
}

class AdminGate extends StatefulWidget {
  const AdminGate({super.key});

  @override
  State<AdminGate> createState() => _AdminGateState();
}

class _AdminGateState extends State<AdminGate> {
  final AdminApi api = AdminApi(Supabase.instance.client);

  @override
  void initState() {
    super.initState();
    Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!api.signedIn) {
      return AdminLogin(
        api: api,
        onSignedIn: () => setState(() {}),
      );
    }
    return AdminHome(
      api: api,
      onSignOut: () async {
        await api.signOut();
        if (mounted) setState(() {});
      },
    );
  }
}
