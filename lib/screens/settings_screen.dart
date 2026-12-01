import 'package:flutter/material.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.couple});
  final Couple couple;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late int _hour = widget.couple.reminderHour;

  @override
  Widget build(BuildContext context) {
    final c = widget.couple;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Pengaturan',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Akun'),
                  const SizedBox(height: 8),
                  Text(Repo.myName,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  Text(Repo.email,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: inkSoft)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Pengingat otomatis'),
                  const SizedBox(height: 4),
                  const Text(
                      'Yang belum mencatat kajian akan dikabari pada jam ini (WIB).',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  DropdownButton<int>(
                    value: _hour,
                    isExpanded: true,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800, color: ink),
                    items: [
                      for (var h = 12; h <= 23; h++)
                        DropdownMenuItem(
                            value: h,
                            child: Text('${h.toString().padLeft(2, '0')}:00')),
                    ],
                    onChanged: (v) async {
                      if (v == null) return;
                      setState(() => _hour = v);
                      await Repo.setReminderHour(c.id, v);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Kode undangan'),
                  const SizedBox(height: 6),
                  SelectableText(c.code,
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 5)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            OutlineBigButton(
              label: 'Keluar akun',
              icon: Icons.logout,
              onPressed: () async {
                Navigator.of(context).popUntil((r) => r.isFirst);
                await Repo.logout();
              },
            ),
          ],
        ),
      ),
    );
  }
}
