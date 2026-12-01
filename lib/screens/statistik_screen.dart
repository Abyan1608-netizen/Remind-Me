import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../repo.dart';
import '../stats.dart';
import '../theme.dart';
import '../widgets.dart';
import 'premium_screen.dart';

class StatistikScreen extends StatelessWidget {
  const StatistikScreen({super.key, required this.couple});
  final Couple couple;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      children: [
        const Text('Statistik',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Perjalanan kalian berdua',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600, color: inkSoft)),
        const SizedBox(height: 16),
        if (!couple.premium)
          PremiumLock(
            couple: couple,
            title: 'Statistik, target, dan streak',
            text:
                'Grafik menit per bulan, perbandingan berdua, streak kompak, badge, target bersama, dan rekap mingguan dengan AI.',
          )
        else
          _Body(couple: couple),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.couple});
  final Couple couple;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Repo.logs(couple.id),
      builder: (context, snap) {
        final logs =
            (snap.data?.docs ?? []).map((d) => LogEntry.from(d.data())).toList();
        final partner = couple.partnerUid;
        final mine = daysOf(logs, Repo.uid);
        final theirs = daysOf(logs, partner);
        final shared = mine.intersection(theirs);
        final now = DateTime.now();
        final mPrefix = monthPrefix(now);
        final yPrefix = '${now.year}-';

        final myWeek = daysThisWeek(logs, Repo.uid);
        final theirWeek = daysThisWeek(logs, partner);
        final monthTotal = minutesIn(logs, Repo.uid, mPrefix) +
            minutesIn(logs, partner, mPrefix);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---- Target ----
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(child: SectionTitle('Target berdua')),
                      TextButton.icon(
                        onPressed: () => showDialog(
                            context: context,
                            builder: (_) => _GoalDialog(couple: couple)),
                        icon: const Icon(Icons.edit, size: 18, color: ink),
                        label: const Text('Ubah',
                            style: TextStyle(
                                color: ink, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('Pekan ini: ${couple.goalWeeklyDays} hari per orang',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600, color: inkSoft)),
                  const SizedBox(height: 10),
                  RaceBar(
                      label: 'Kamu',
                      done: myWeek.clamp(0, couple.goalWeeklyDays).toInt(),
                      total: couple.goalWeeklyDays,
                      color: ink),
                  const SizedBox(height: 8),
                  RaceBar(
                      label: 'Pasangan',
                      done: theirWeek.clamp(0, couple.goalWeeklyDays).toInt(),
                      total: couple.goalWeeklyDays,
                      color: teal),
                  const SizedBox(height: 16),
                  Text(
                      'Bulan ini: ${fmtMinutes(monthTotal)} dari ${fmtMinutes(couple.goalMonthlyMinutes)}',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600, color: inkSoft)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (monthTotal / couple.goalMonthlyMinutes).clamp(0.0, 1.0).toDouble(),
                      minHeight: 16,
                      backgroundColor: dotGrey,
                      valueColor: const AlwaysStoppedAnimation(orange),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ---- Streak ----
            Row(
              children: [
                Expanded(
                  child: _BigStat(
                      label: 'STREAK BERDUA',
                      value: '${streakOf(shared)}',
                      unit: 'hari',
                      dark: true),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BigStat(
                      label: 'TERBAIK',
                      value: '${bestStreakOf(shared)}',
                      unit: 'hari',
                      dark: false),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ---- Grafik ----
            _Chart(logs: logs, partner: partner),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Ringkasan'),
                  const SizedBox(height: 10),
                  _row('Bulan ini (kamu)', fmtMinutes(minutesIn(logs, Repo.uid, mPrefix))),
                  _row('Bulan ini (pasangan)', fmtMinutes(minutesIn(logs, partner, mPrefix))),
                  _row('Tahun ini (kamu)', fmtMinutes(minutesIn(logs, Repo.uid, yPrefix))),
                  _row('Tahun ini (pasangan)', fmtMinutes(minutesIn(logs, partner, yPrefix))),
                  _row('Hari paling rajin', busiestWeekday(logs) ?? '-'),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ---- Badge ----
            const SectionTitle('Badge'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final b in badgesFor(logs, Repo.uid, partner))
                  Container(
                    width: (MediaQuery.of(context).size.width - 50) / 2,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: b.earned ? teal : null,
                      borderRadius: BorderRadius.circular(18),
                      border: b.earned
                          ? null
                          : Border.all(color: lineGrey, width: 2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(b.earned ? b.icon : Icons.lock_outline,
                            color: ink, size: 28),
                        const SizedBox(height: 6),
                        Text(b.title,
                            style: const TextStyle(
                                fontSize: 14.5, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(b.desc,
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: b.earned ? ink : inkSoft,
                                height: 1.3)),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // ---- Rekap AI ----
            const SectionTitle('Rekap mingguan'),
            const SizedBox(height: 10),
            _Recaps(couple: couple),
          ],
        );
      },
    );
  }

  Widget _row(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(
                child: Text(a,
                    style: const TextStyle(
                        fontSize: 14.5, fontWeight: FontWeight.w600))),
            Text(b,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ],
        ),
      );
}

class _BigStat extends StatelessWidget {
  const _BigStat(
      {required this.label,
      required this.value,
      required this.unit,
      required this.dark});
  final String label;
  final String value;
  final String unit;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? ink : teal,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  color: dark ? cream : ink)),
          const SizedBox(height: 4),
          Text.rich(TextSpan(
            text: value,
            style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: dark ? orange : ink),
            children: [
              TextSpan(
                  text: ' $unit',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: dark ? cream : ink)),
            ],
          )),
        ],
      ),
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({required this.logs, required this.partner});
  final List<LogEntry> logs;
  final String? partner;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final months = List.generate(
        6, (i) => DateTime(now.year, now.month - (5 - i), 1));
    final mine = [for (final m in months) minutesIn(logs, Repo.uid, monthPrefix(m))];
    final theirs = [for (final m in months) minutesIn(logs, partner, monthPrefix(m))];
    var maxV = 60;
    for (var i = 0; i < 6; i++) {
      if (mine[i] > maxV) maxV = mine[i];
      if (theirs[i] > maxV) maxV = theirs[i];
    }
    const h = 120.0;
    double bar(int v) => v == 0 ? 3.0 : (v / maxV * h).clamp(3.0, h).toDouble();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Menit per bulan'),
          const SizedBox(height: 4),
          Row(children: [
            Container(width: 12, height: 12, color: ink),
            const SizedBox(width: 6),
            const Text('Kamu',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(width: 14),
            Container(width: 12, height: 12, color: teal),
            const SizedBox(width: 6),
            const Text('Pasangan',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 14),
          SizedBox(
            height: h + 44,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 6; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                                width: 14,
                                height: bar(mine[i]),
                                decoration: BoxDecoration(
                                    color: ink,
                                    borderRadius: BorderRadius.circular(4))),
                            const SizedBox(width: 3),
                            Container(
                                width: 14,
                                height: bar(theirs[i]),
                                decoration: BoxDecoration(
                                    color: teal,
                                    borderRadius: BorderRadius.circular(4))),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(DateFormat('MMM', 'id_ID').format(months[i]),
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w700)),
                        Text(fmtMinutes(mine[i] + theirs[i]),
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: inkSoft)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Recaps extends StatelessWidget {
  const _Recaps({required this.couple});
  final Couple couple;
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Repo.recaps(couple.id),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const AppCard(
            child: Text(
                'Rekap pertama datang Minggu malam. Isinya ringkasan pekan kalian dan satu pertanyaan renungan dari catatan faedah.',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600, height: 1.4)),
          );
        }
        return Column(
          children: [
            for (final d in docs) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pekan ${d.data()['week'] ?? ''}',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: inkSoft)),
                    const SizedBox(height: 6),
                    Text((d.data()['summary'] ?? '').toString(),
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600, height: 1.45)),
                    if ((d.data()['question'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            color: teal, borderRadius: BorderRadius.circular(14)),
                        child: Text(
                            'Renungan: ${d.data()['question']}',
                            style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                height: 1.4)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}

class _GoalDialog extends StatefulWidget {
  const _GoalDialog({required this.couple});
  final Couple couple;
  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  late int _days = widget.couple.goalWeeklyDays;
  late int _minutes = widget.couple.goalMonthlyMinutes;

  Widget _stepper(String label, String value, VoidCallback minus, VoidCallback plus) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700))),
            IconButton(onPressed: minus, icon: const Icon(Icons.remove_circle_outline)),
            SizedBox(
                width: 64,
                child: Text(value,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800))),
            IconButton(onPressed: plus, icon: const Icon(Icons.add_circle_outline)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: cardBg,
      title: const Text('Target berdua',
          style: TextStyle(fontWeight: FontWeight.w800)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _stepper('Hari per pekan\n(tiap orang)', '$_days hari',
              () => setState(() => _days = (_days - 1).clamp(1, 7).toInt()),
              () => setState(() => _days = (_days + 1).clamp(1, 7).toInt())),
          _stepper('Menit per bulan\n(berdua)', fmtMinutes(_minutes),
              () => setState(() => _minutes = (_minutes - 60).clamp(60, 6000).toInt()),
              () => setState(() => _minutes = (_minutes + 60).clamp(60, 6000).toInt())),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: ink))),
        FilledButton(
          onPressed: () async {
            await Repo.setGoal(widget.couple.id, _days, _minutes);
            if (context.mounted) Navigator.pop(context);
          },
          style: FilledButton.styleFrom(backgroundColor: orange, foregroundColor: ink),
          child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}
