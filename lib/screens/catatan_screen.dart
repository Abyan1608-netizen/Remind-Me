import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';

class CatatanScreen extends StatelessWidget {
  const CatatanScreen({super.key, required this.couple});
  final Couple couple;

  String _dayLabel(String day) {
    final d = DateTime.tryParse(day);
    if (d == null) return day;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return DateFormat('EEE, d MMM', 'id_ID').format(d);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Repo.logs(couple.id),
      builder: (context, snap) {
        final notes = (snap.data?.docs ?? [])
            .map((d) => LogEntry.from(d.data()))
            .where((l) => (l.note ?? '').isNotEmpty)
            .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          children: [
            const Text('Catatan Faedah',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Catatan dari kalian berdua, terurut terbaru',
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: inkSoft)),
            const SizedBox(height: 16),
            if (notes.isEmpty)
              const AppCard(
                child: Text(
                    'Belum ada catatan. Isi kolom catatan faedah saat mencatat kajian.',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            for (final n in notes) ...[
              AppCard(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Tag(
                          n.uid == Repo.uid
                              ? 'Ditulis oleh Kamu'
                              : 'Ditulis oleh Pasangan Anda',
                          mine: n.uid == Repo.uid,
                        ),
                        Text(_dayLabel(n.day),
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: inkSoft)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                        [
                          if ((n.title ?? '').isNotEmpty) n.title!,
                          if ((n.speaker ?? '').isNotEmpty) n.speaker!,
                        ].isEmpty
                            ? 'Kajian'
                            : [
                                if ((n.title ?? '').isNotEmpty) n.title!,
                                if ((n.speaker ?? '').isNotEmpty) n.speaker!,
                              ].join(' · '),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(n.note!,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w500, height: 1.45)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}
