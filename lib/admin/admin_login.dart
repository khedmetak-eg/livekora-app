import 'package:flutter/material.dart';

import '../core/brand.dart';
import '../core/config.dart';
import 'admin_api.dart';

class AdminLogin extends StatefulWidget {
  const AdminLogin({super.key, required this.api, required this.onSignedIn});

  final AdminApi api;
  final VoidCallback onSignedIn;

  @override
  State<AdminLogin> createState() => _AdminLoginState();
}

class _AdminLoginState extends State<AdminLogin> {
  final _email = TextEditingController(text: AppConfig.ownerEmail);
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.signIn(_email.text, _password.text);
      if (!mounted) return;
      widget.onSignedIn();
    } catch (e) {
      if (!mounted) return;
      final t = e.toString().toLowerCase();
      setState(() {
        _error = t.contains('invalid') || t.contains('grant')
            ? 'الإيميل أو الباسورد غلط.'
            : t.contains('timeout') || t.contains('socket')
                ? 'مفيش اتصال بالنت.'
                : 'مش قادر أدخل: $e';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.shield_outlined, size: 44, color: Brand.green),
                const SizedBox(height: 12),
                Text('لوحة لايف كورة', textAlign: TextAlign.center, style: Brand.t(22, weight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(
                  'الدخول بحساب صاحب الموقع. الكتابة مسموحة للحساب ده بس على السيرفر.',
                  textAlign: TextAlign.center,
                  style: Brand.t(13, color: Brand.muted, height: 1.7),
                ),
                const SizedBox(height: 22),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(labelText: 'الإيميل'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'الباسورد'),
                  onSubmitted: (_) => _submit(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: Brand.t(13, color: Brand.live)),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('دخول'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
