import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../export.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';
import 'catat_screen.dart';

class CatatanScreen extends StatefulWidget {
  const CatatanScreen({super.key, required this.couple});
  final Couple couple;
  @override
  State<CatatanScreen> createState() => _CatatanScreenState();
}

class _CatatanScreenState extends State<CatatanScreen> {
  String _q = '';
  String? _tag;
  bool _exporting = false;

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

  bool _match(LogEntry n) {
    if (_tag != null && !n.tags.contains(_tag)) return false;
    if (_q.trim().isEmpty) return true;
    final q = _q.trim().toLowerCase();
    return [n.title, n.speaker, n.note]
        .any((s) => (s ?? '').toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final couple = widget.couple;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Repo.logs(couple.id),
      builder: (context, snap) {
        final all = (snap.data?.docs ?? [])
            .map((d) => LogEntry.from(d.data()))
            .where((l) => (l.note ?? '').isNotEmpty)
            .toList();
        final notes = couple.premium ? all.where(_match).toList() : all;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Catatan Faedah',
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                ),
                if (couple.premium)
                  IconButton(
                    tooltip: 'Ekspor PDF',
                    onPressed: _exporting || notes.isEmpty
                        ? null
                        : () async {
                            setState(() => _exporting = true);
                            try {
                              await exportNotesPdf(notes, couple);
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Gagal membuat PDF')));
                              }
                            }
                            if (mounted) setState(() => _exporting = false);
                          },
                    style: IconButton.styleFrom(
                      side: const BorderSide(color: ink, width: 2),
                      fixedSize: const Size(48, 48),
                    ),
                    icon: _exporting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: ink))
                        : const Icon(Icons.picture_as_pdf_outlined, color: ink),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            const Text('Catatan dari kalian berdua, terurut terbaru',
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: inkSoft)),
            const SizedBox(height: 16),
            if (couple.premium) ...[
              TextField(
                onChanged: (v) => setState(() => _q = v),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                decoration: const InputDecoration(
                  hintText: 'Cari judul, ustaz, atau isi catatan',
                  prefixIcon: Icon(Icons.search, color: ink),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final t in [
                      null,
                      ...CatatScreenTags.options,
                      ...{for (final n in all) ...n.tags}
                          .where((x) => !CatatScreenTags.options.contains(x)),
                    ]) ...[
                      GestureDetector(
                        onTap: () => setState(() => _tag = t),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: _tag == t ? teal : null,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: _tag == t ? ink : lineGrey, width: 2),
                          ),
                          child: Text(t ?? 'Semua',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: _tag == t
                                      ? FontWeight.w800
                                      : FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (notes.isEmpty)
              AppCard(
                child: Text(
                    all.isEmpty
                        ? 'Belum ada catatan. Isi kolom catatan faedah saat mencatat kajian.'
                        : 'Tidak ada catatan yang cocok.',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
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
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_dayLabel(n.day),
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: inkSoft)),
                            if (n.uid == Repo.uid)
                              IconButton(
                                tooltip: 'Hapus catatan',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.delete_outline, color: ink),
                                onPressed: () async {
                                  final ok = await confirmDialog(context,
                                      title: 'Hapus catatan ini?',
                                      body:
                                          'Catatan ${_dayLabel(n.day).toLowerCase()} beserta statusnya akan dihapus dan hilang juga di HP pasangan.');
                                  if (ok) await Repo.deleteLog(couple.id, n.day);
                                },
                              ),
                          ],
                        ),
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
                    if (n.tags.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(n.tags.join(' · '),
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: inkSoft)),
                    ],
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
