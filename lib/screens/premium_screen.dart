import 'package:flutter/material.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';

const premiumFeatures = <(IconData, String, String)>[
  (Icons.emoji_events_outlined, 'Challenge episode',
      'Kirim link playlist YouTube, lalu balapan menamatkan episodenya.'),
  (Icons.bar_chart, 'Statistik dan grafik',
      'Menit per bulan dan tahun, perbandingan berdua, hari paling rajin.'),
  (Icons.local_fire_department_outlined, 'Streak berdua dan badge',
      'Streak kompak dan 8 badge pencapaian.'),
  (Icons.flag_outlined, 'Target berdua',
      'Target hari per pekan dan menit per bulan dengan progres bersama.'),
  (Icons.alarm_on_outlined, 'Pengingat pintar',
      'Jam pengingat berbeda tiap hari dan pengingat susulan.'),
  (Icons.auto_awesome_outlined, 'Rekap mingguan dengan AI',
      'Ringkasan pekan dan satu pertanyaan renungan dari catatan kalian.'),
  (Icons.playlist_add_check, 'Antrean kajian',
      'Daftar kajian yang ingin didengar bersama, centang kalau sudah.'),
  (Icons.search, 'Catatan lengkap',
      'Pencarian, tag tema, dan ekspor ke PDF.'),
  (Icons.history, 'Riwayat tanpa batas', 'Gratis sampai 30 hari.'),
  (Icons.favorite_border, 'Kartu semangat',
      'Pilih pesan semangat saat mencolek pasangan.'),
];

/// Kartu kunci untuk fitur premium.
class PremiumLock extends StatelessWidget {
  const PremiumLock({
    super.key,
    required this.couple,
    required this.title,
    required this.text,
  });
  final Couple couple;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: ink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.lock_outline, color: orange),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      color: cream, fontSize: 17, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 8),
          Text(text,
              style: const TextStyle(
                  color: cream,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  height: 1.4)),
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => PremiumScreen(couple: couple))),
              style: FilledButton.styleFrom(
                backgroundColor: orange,
                foregroundColor: ink,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                textStyle:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              child: const Text('Lihat Premium'),
            ),
          ),
        ],
      ),
    );
  }
}

class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key, required this.couple});
  final Couple couple;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Premium',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AppCard(
              color: couple.premium ? teal : ink,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(couple.premium ? 'Premium aktif' : 'Remind Me Premium',
                      style: TextStyle(
                          color: couple.premium ? ink : cream,
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(
                      couple.premium
                          ? 'Semua fitur di bawah sudah terbuka untuk kalian berdua.'
                          : 'Satu langganan untuk berdua. Fitur inti (catat, lihat pasangan, colek, pengingat harian, riwayat 30 hari) tetap gratis.',
                      style: TextStyle(
                          color: couple.premium ? ink : cream,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          height: 1.4)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (final f in premiumFeatures) ...[
              AppCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                          color: teal, borderRadius: BorderRadius.circular(12)),
                      child: Icon(f.$1, color: ink),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(f.$2,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(f.$3,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: inkSoft,
                                  height: 1.35)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (!couple.premium) ...[
              const SizedBox(height: 6),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionTitle('Belum ada pembelian di aplikasi'),
                    const SizedBox(height: 6),
                    const Text(
                        'Untuk sementara Premium diaktifkan oleh pengembang. Berikan ID pasangan ini:',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600, height: 1.4)),
                    const SizedBox(height: 8),
                    SelectableText(couple.id,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
