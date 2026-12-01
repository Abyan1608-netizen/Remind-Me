import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';

class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key, required this.couple});
  final Couple couple;
  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  int _range = 7; // 7, 30, atau 0 = semua (premium)

  Widget _chip(String label, int v, {bool locked = false}) => GestureDetector(
        onTap: () {
          if (locked) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Riwayat tanpa batas ada di Premium')));
            return;
          }
          setState(() => _range = v);
        },
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _range == v ? teal : null,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _range == v ? ink : lineGrey, width: 2),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (locked) ...[
              const Icon(Icons.lock_outline, size: 16, color: ink),
              const SizedBox(width: 4),
            ],
            Text(label,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: _range == v ? FontWeight.w800 : FontWeight.w700)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final couple = widget.couple;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Repo.logs(couple.id),
      builder: (context, snap) {
        final logs =
            (snap.data?.docs ?? []).map((d) => LogEntry.from(d.data())).toList();
        final now = DateTime.now();
        final List<DateTime> days;
        if (_range == 0) {
          final keys = {for (final l in logs) l.day}.toList()
            ..sort((a, b) => b.compareTo(a));
          days = keys
              .map((k) => DateTime.tryParse(k))
              .whereType<DateTime>()
              .toList();
        } else {
          days = List.generate(
              _range, (i) => DateTime(now.year, now.month, now.day - i));
        }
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
                      children: [
                        TextSpan(
                            text: _range == 0
                                ? ' hari'
                                : ' / $_range hari',
                            style: const TextStyle(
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
            Text(
                _range == 0
                    ? 'Semua riwayat'
                    : '$_range hari terakhir',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: inkSoft)),
            const SizedBox(height: 12),
            Row(children: [
              _chip('7 hari', 7),
              const SizedBox(width: 8),
              _chip('30 hari', 30),
              const SizedBox(width: 8),
              _chip('Semua', 0, locked: !couple.premium),
            ]),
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
