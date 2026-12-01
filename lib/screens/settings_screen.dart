import 'package:flutter/material.dart';
import '../repo.dart';
import '../theme.dart';
import 'package:url_launcher/url_launcher.dart';
import '../stats.dart';
import '../update.dart';
import '../widgets.dart';
import 'premium_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.couple});
  final Couple couple;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late int _hour = widget.couple.reminderHour;
  late final Map<int, int> _hours = {
    for (var d = 1; d <= 7; d++) d: widget.couple.hourFor(d)
  };
  late int? _esc = widget.couple.escalateHour;

  Future<void> _saveSmart() =>
      Repo.setSmartReminder(widget.couple.id, _hours, _esc);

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
            if (c.premium)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionTitle('Pengingat pintar'),
                    const SizedBox(height: 4),
                    const Text('Jam pengingat tiap hari (menggantikan jam di atas).',
                        style:
                            TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    for (var d = 1; d <= 7; d++)
                      Row(
                        children: [
                          Expanded(
                              child: Text(weekdayNames[d - 1],
                                  style: const TextStyle(
                                      fontSize: 15, fontWeight: FontWeight.w700))),
                          DropdownButton<int>(
                            value: _hours[d],
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800, color: ink),
                            items: [
                              for (var h = 12; h <= 23; h++)
                                DropdownMenuItem(
                                    value: h,
                                    child: Text('${h.toString().padLeft(2, '0')}:00')),
                            ],
                            onChanged: (v) async {
                              if (v == null) return;
                              setState(() => _hours[d] = v);
                              await _saveSmart();
                            },
                          ),
                        ],
                      ),
                    const Divider(height: 24),
                    const Text('Pengingat susulan',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    const Text('Diingatkan lagi kalau sampai jam ini masih belum mencatat.',
                        style:
                            TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    DropdownButton<int?>(
                      value: _esc,
                      isExpanded: true,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800, color: ink),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('Mati')),
                        for (var h = 13; h <= 23; h++)
                          DropdownMenuItem<int?>(
                              value: h,
                              child: Text('${h.toString().padLeft(2, '0')}:00')),
                      ],
                      onChanged: (v) async {
                        setState(() => _esc = v);
                        await _saveSmart();
                      },
                    ),
                  ],
                ),
              )
            else
              PremiumLock(
                couple: c,
                title: 'Pengingat pintar',
                text:
                    'Jam pengingat berbeda tiap hari dan pengingat susulan kalau masih belum mencatat.',
              ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => PremiumScreen(couple: c))),
              child: AppCard(
                color: c.premium ? teal : cardBg,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(c.premium ? 'Premium aktif' : 'Lihat fitur Premium',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                    const Icon(Icons.chevron_right, color: ink),
                  ],
                ),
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
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Versi aplikasi'),
                  const SizedBox(height: 4),
                  Text(currentBuild == 0 ? 'Build lokal' : 'Build $currentBuild',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  OutlineBigButton(
                    label: 'Cek pembaruan',
                    icon: Icons.system_update,
                    onPressed: () async {
                      final u = await checkUpdate();
                      if (!context.mounted) return;
                      if (u == null) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                            content: Text('Sudah versi terbaru')));
                      } else {
                        launchUrl(Uri.parse(apkUrl),
                            mode: LaunchMode.externalApplication);
                      }
                    },
                  ),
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
