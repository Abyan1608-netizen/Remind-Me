import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';
import '../stats.dart';
import 'catat_screen.dart';
import 'premium_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.couple});
  final Couple couple;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Repo.logs(couple.id),
      builder: (context, snap) {
        final logs =
            (snap.data?.docs ?? []).map((d) => LogEntry.from(d.data())).toList();
        final now = DateTime.now();
        final today = Repo.dayKey(now);
        final partner = couple.partnerUid;

        LogEntry? find(String? u, String day) {
          if (u == null) return null;
          for (final l in logs) {
            if (l.uid == u && l.day == day) return l;
          }
          return null;
        }

        final mine = find(Repo.uid, today);
        final theirs = find(partner, today);

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                      color: orange, borderRadius: BorderRadius.circular(14)),
                  child: const Center(child: Logo(size: 28, color: ink)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(DateFormat('EEEE, d MMMM', 'id_ID').format(now),
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: inkSoft)),
                      const Text('Remind Me',
                          style: TextStyle(
                              fontSize: 28, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Pengaturan',
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => SettingsScreen(couple: couple))),
                  style: IconButton.styleFrom(
                    side: const BorderSide(color: ink, width: 2),
                    fixedSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.tune, color: ink),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (partner == null) ...[
              AppCard(
                color: ink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Menunggu pasangan',
                        style: TextStyle(
                            color: cream,
                            fontSize: 17,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    const Text('Kirim kode ini ke pasanganmu:',
                        style: TextStyle(
                            color: cream,
                            fontSize: 15,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    SelectableText(couple.code,
                        style: const TextStyle(
                            color: orange,
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 6)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ] else if (mine == null) ...[
              AppCard(
                color: ink,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                          color: orange,
                          borderRadius: BorderRadius.circular(14)),
                      child: const Icon(Icons.headphones, color: ink),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              theirs != null
                                  ? '${couple.partnerName} sudah mendengar'
                                  : 'Sudah dengar kajian hari ini?',
                              style: const TextStyle(
                                  color: cream,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text(
                              theirs != null
                                  ? 'Giliran kamu, sebentar saja, yuk.'
                                  : 'Sebentar saja, yuk.',
                              style: const TextStyle(
                                  color: cream,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            Row(
              children: [
                Expanded(
                  child: _StatusCard(
                    label: 'KAMU',
                    done: mine != null,
                    time: mine?.at,
                    mine: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatusCard(
                    label: 'PASANGAN',
                    done: theirs != null,
                    time: theirs?.at,
                    mine: false,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            BigButton(
              label: mine == null ? 'Catat kajian hari ini' : 'Ubah catatan hari ini',
              icon: mine == null ? Icons.add : Icons.edit,
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => CatatScreen(couple: couple))),
            ),
            if (mine != null) ...[
              const SizedBox(height: 12),
              OutlineBigButton(
                label: 'Hapus catatan hari ini',
                icon: Icons.delete_outline,
                onPressed: () async {
                  final ok = await confirmDialog(context,
                      title: 'Hapus catatan hari ini?',
                      body:
                          'Status hari ini kembali menjadi belum, dan hilang juga di HP pasangan. Cocok kalau tadi salah input.');
                  if (ok) await Repo.deleteLog(couple.id, today);
                },
              ),
            ],
            if (partner != null && theirs == null) ...[
              const SizedBox(height: 12),
              OutlineBigButton(
                label: 'Colek ${couple.partnerName}',
                icon: Icons.notifications_active_outlined,
                onPressed: () async {
                  String? card;
                  if (couple.premium) {
                    card = await _pickCard(context);
                    if (card == null) return;
                  }
                  await Repo.poke(couple.id, card: card);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Pengingat terkirim')),
                    );
                  }
                },
              ),
            ],
            const SizedBox(height: 16),
            _WeekCard(logs: logs, partner: partner),
            const SizedBox(height: 16),
            if (couple.premium)
              AppCard(
                color: ink,
                child: Row(
                  children: [
                    const Icon(Icons.local_fire_department, color: orange, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                          'Streak berdua: ${streakOf(daysOf(logs, Repo.uid).intersection(daysOf(logs, partner)))} hari',
                          style: const TextStyle(
                              color: cream,
                              fontSize: 17,
                              fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              )
            else
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => PremiumScreen(couple: couple))),
                child: AppCard(
                  color: teal,
                  child: Row(
                    children: [
                      const Icon(Icons.workspace_premium_outlined, color: ink),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                            'Challenge episode, statistik, dan streak ada di Premium',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800)),
                      ),
                      const Icon(Icons.chevron_right, color: ink),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Pengingat otomatis',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(
                            'Kabari yang belum mencatat, pukul ${couple.reminderHour.toString().padLeft(2, '0')}:00',
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: inkSoft)),
                      ],
                    ),
                  ),
                  const Icon(Icons.alarm, color: ink),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

const _cards = [
  'Semoga Allah mudahkan kamu hari ini.',
  'Dengerin bareng yuk, aku tunggu ceritanya.',
  'Satu kajian kecil, pahalanya besar.',
  'Aku kangen. Dengerin kajian dulu ya.',
  'Semangat, sebentar saja kok.',
];

Future<String?> _pickCard(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: cream,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle('Pilih kartu semangat'),
            const SizedBox(height: 12),
            for (final c in _cards) ...[
              GestureDetector(
                onTap: () => Navigator.pop(ctx, c),
                child: AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Text(c,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    ),
  );
}

class _StatusCard extends StatelessWidget {
  const _StatusCard(
      {required this.label,
      required this.done,
      required this.time,
      required this.mine});
  final String label;
  final bool done;
  final DateTime? time;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final sub = done
        ? (time == null ? 'Baru saja' : 'Pukul ${DateFormat('HH:mm').format(time!)}')
        : (mine ? 'Ayo dengar hari ini' : 'Belum mendengar');
    return Container(
      constraints: const BoxConstraints(minHeight: 132),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: done ? teal : null,
        borderRadius: BorderRadius.circular(20),
        border: done ? null : Border.all(color: lineGrey, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  color: done ? ink : inkSoft)),
          const SizedBox(height: 6),
          Row(
            children: [
              if (done) ...[
                Container(
                  width: 28,
                  height: 28,
                  decoration:
                      const BoxDecoration(color: ink, shape: BoxShape.circle),
                  child: const Icon(Icons.check, size: 18, color: cream),
                ),
                const SizedBox(width: 8),
              ],
              Text(done ? 'Sudah' : 'Belum',
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w800, height: 1.1)),
            ],
          ),
          const SizedBox(height: 6),
          Text(sub,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: done ? ink : inkSoft)),
        ],
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.logs, required this.partner});
  final List<LogEntry> logs;
  final String? partner;

  bool _done(String? u, String day) =>
      u != null && logs.any((l) => l.uid == u && l.day == day);

  Widget _dot(String? u, DateTime d, bool isMine) {
    final key = Repo.dayKey(d);
    final today = Repo.dayKey(DateTime.now());
    final done = _done(u, key);
    if (done) {
      return Container(
        width: 28,
        height: 28,
        decoration:
            BoxDecoration(color: isMine ? ink : teal, shape: BoxShape.circle),
        child: Icon(Icons.check, size: 16, color: isMine ? cream : ink),
      );
    }
    final isToday = key == today;
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: isToday && isMine ? ink : dotGrey, width: 2),
      ),
      child: isToday && isMine
          ? Center(
              child: Container(
                  width: 8,
                  height: 8,
                  decoration:
                      const BoxDecoration(color: orange, shape: BoxShape.circle)))
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final days = List.generate(7, (i) => monday.add(Duration(days: i)));
    final todayKey = Repo.dayKey(now);
    const names = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    TableRow row(String label, String? u, bool isMine) => TableRow(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700)),
            ),
            for (final d in days)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Center(child: _dot(u, d, isMine)),
              ),
          ],
        );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Minggu ini'),
          const SizedBox(height: 8),
          Table(
            columnWidths: const {0: FixedColumnWidth(76)},
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(children: [
                const SizedBox(),
                for (var i = 0; i < 7; i++)
                  Center(
                    child: Text(names[i],
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: inkSoft,
                            decoration: Repo.dayKey(days[i]) == todayKey
                                ? TextDecoration.underline
                                : null,
                            decorationThickness: 2)),
                  ),
              ]),
              row('Kamu', Repo.uid, true),
              row('Pasangan', partner, false),
            ],
          ),
        ],
      ),
    );
  }
}
