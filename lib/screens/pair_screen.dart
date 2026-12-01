import 'package:flutter/material.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';

class PairScreen extends StatefulWidget {
  const PairScreen({super.key});
  @override
  State<PairScreen> createState() => _PairScreenState();
}

class _PairScreenState extends State<PairScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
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
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          children: [
            Text('Halo, ${Repo.myName}',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Hubungkan akunmu dengan pasangan.',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: inkSoft)),
            const SizedBox(height: 28),
            AppCard(
              borderColor: ink,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Aku yang mengundang'),
                  const SizedBox(height: 6),
                  const Text(
                      'Buat kode undangan, lalu kirim kodenya ke pasanganmu.',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 14),
                  BigButton(
                    label: 'Buat kode undangan',
                    icon: Icons.link,
                    loading: _busy,
                    onPressed: () => _run(Repo.createCouple),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              color: teal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Aku punya kode'),
                  const SizedBox(height: 6),
                  const Text('Masukkan kode dari pasanganmu.',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 4),
                    decoration: const InputDecoration(counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  BigButton(
                    label: 'Hubungkan',
                    icon: Icons.check,
                    color: cream,
                    loading: _busy,
                    onPressed: () => _run(() => Repo.joinCouple(_code.text)),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(_error!,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 20),
            TextButton(
              onPressed: Repo.logout,
              style: TextButton.styleFrom(foregroundColor: ink),
              child: const Text('Keluar akun',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}
