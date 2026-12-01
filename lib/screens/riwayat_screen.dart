import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';

class RiwayatScreen extends StatelessWidget {
  const RiwayatScreen({super.key, required this.couple});
  final Couple couple;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Repo.logs(couple.id),
      builder: (context, snap) {
        final logs =
            (snap.data?.docs ?? []).map((d) => LogEntry.from(d.data())).toList();
        final now = DateTime.now();
        final days = List.generate(
            7, (i) => DateTime(now.year, now.month, now.day - i));
        final partner = couple.partnerUid;

        LogEntry? find(String? u, String day) {
          if (u == null) return null;
          for (final l in logs) {
            if (l.uid == u && l.day == day) return l;
          }
          return null;
        }

        final myCount =
            days.where((d) => find(Repo.uid, Repo.dayKey(d)) != null).length;
        final theirCount =
            days.where((d) => find(partner, Repo.dayKey(d)) != null).length;

        Widget stat(String label, int n, bool mine) => Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: mine ? null : teal,
                  borderRadius: BorderRadius.circular(20),
                  border: mine ? Border.all(color: ink, width: 2) : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                            color: mine ? inkSoft : ink)),
                    const SizedBox(height: 4),
                    Text.rich(TextSpan(
                      text: '$n',
                      style: const TextStyle(
                          fontSize: 30, fontWeight: FontWeight.w800),
                      children: const [
                        TextSpan(
                            text: ' / 7 hari',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                      ],
                    )),
                  ],
                ),
              ),
            );

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          children: [
            const Text('Riwayat',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('7 hari terakhir',
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: inkSoft)),
            const SizedBox(height: 16),
            Row(children: [
              stat('KAMU', myCount, true),
              const SizedBox(width: 12),
              stat('PASANGAN', theirCount, false),
            ]),
            const SizedBox(height: 20),
            const SectionTitle('Per hari'),
            const SizedBox(height: 10),
            for (final d in days) ...[
              Builder(builder: (context) {
                final key = Repo.dayKey(d);
                final mine = find(Repo.uid, key);
                final theirs = find(partner, key);
                final isToday = key == Repo.dayKey(now);
                return AppCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                            isToday
                                ? 'Hari ini'
                                : DateFormat('EEE d', 'id_ID').format(d),
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800)),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Tag(
                            mine == null
                                ? 'Kamu · belum'
                                : 'Kamu · ${fmtMinutes(mine.minutes)}',
                            mine: true,
                            dashed: mine == null,
                          ),
                          const SizedBox(height: 6),
                          Tag(
                            theirs == null
                                ? 'Pasangan · belum'
                                : 'Pasangan · ${fmtMinutes(theirs.minutes)}',
                            mine: false,
                            dashed: theirs == null,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}
