import 'package:flutter/material.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_email.text.trim().isEmpty || _pass.text.isEmpty) {
      setState(() => _error = 'Isi email dan kata sandi.');
      return;
    }
    if (_register && _name.text.trim().isEmpty) {
      setState(() => _error = 'Isi nama panggilanmu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_register) {
        await Repo.register(_name.text, _email.text, _pass.text);
      } else {
        await Repo.login(_email.text, _pass.text);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                  color: orange, borderRadius: BorderRadius.circular(20)),
              child: const Center(child: Logo(size: 40, color: ink)),
            ),
            const SizedBox(height: 20),
            const Text('Remind Me',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Saling mengingatkan untuk mendengarkan kajian.',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: inkSoft)),
            const SizedBox(height: 32),
            if (_register) ...[
              const Text('Nama panggilan',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
            ],
            const Text('Email',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            const Text('Kata sandi',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            TextField(
              controller: _pass,
              obscureText: true,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(_error!,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700, color: ink)),
            ],
            const SizedBox(height: 24),
            BigButton(
              label: _register ? 'Daftar' : 'Masuk',
              onPressed: _submit,
              loading: _busy,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => setState(() {
                _register = !_register;
                _error = null;
              }),
              style: TextButton.styleFrom(foregroundColor: ink),
              child: Text(
                _register ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
