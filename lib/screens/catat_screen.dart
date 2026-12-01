import 'package:flutter/material.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';

class CatatScreenTags {
  static const options = ['Akidah', 'Fikih', 'Akhlak', 'Tafsir', 'Hadis', 'Sirah'];
}

class CatatScreen extends StatefulWidget {
  const CatatScreen({super.key, required this.couple});
  final Couple couple;
  @override
  State<CatatScreen> createState() => _CatatScreenState();
}

class _CatatScreenState extends State<CatatScreen> {
  final _title = TextEditingController();
  final _speaker = TextEditingController();
  final _note = TextEditingController();
  int _minutes = 30;
  final Set<String> _tags = {};
  final List<String> _custom = [];
  bool _busy = false;
  String? _error;

  static const _options = [15, 30, 60, 90];
  static const tagOptions = CatatScreenTags.options;

  Future<void> _addCustom() async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardBg,
        title: const Text('Nama tema', style: TextStyle(fontWeight: FontWeight.w800)),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 20,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          decoration: const InputDecoration(hintText: 'Contoh: Doa harian'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: ink))),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            style: FilledButton.styleFrom(
                backgroundColor: orange, foregroundColor: ink),
            child: const Text('Tambah',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    final t = (name ?? '').trim();
    if (t.isEmpty || !mounted) return;
    final all = [...tagOptions, ..._custom];
    final existing = all.where((e) => e.toLowerCase() == t.toLowerCase());
    setState(() {
      if (existing.isEmpty) {
        _custom.add(t);
        _tags.add(t);
      } else {
        _tags.add(existing.first);
      }
    });
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Repo.saveLog(
        widget.couple.id,
        minutes: _minutes,
        title: _title.text,
        speaker: _speaker.text,
        note: _note.text,
        tags: widget.couple.premium ? _tags.toList() : const [],
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal menyimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _label(String main, {bool optional = true}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text.rich(TextSpan(
          text: main,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          children: [
            if (optional)
              const TextSpan(
                  text: ' (opsional)',
                  style: TextStyle(fontWeight: FontWeight.w600, color: inkSoft)),
          ],
        )),
      );

  @override
  Widget build(BuildContext context) {
    const field = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 72,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Catat Kajian',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            Text('Pasangan langsung melihatnya',
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: inkSoft)),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _label('Judul kajian'),
            TextField(
                controller: _title,
                style: field,
                decoration: const InputDecoration(hintText: 'Contoh: Kajian subuh')),
            const SizedBox(height: 16),
            _label('Pembicara'),
            TextField(
                controller: _speaker,
                style: field,
                decoration: const InputDecoration(hintText: 'Nama ustaz')),
            const SizedBox(height: 16),
            _label('Durasi', optional: false),
            Row(
              children: [
                for (final m in _options) ...[
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _minutes = m),
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _minutes == m ? teal : null,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: _minutes == m ? ink : lineGrey, width: 2),
                        ),
                        child: Text(fmtMinutes(m),
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: _minutes == m
                                    ? FontWeight.w800
                                    : FontWeight.w700)),
                      ),
                    ),
                  ),
                  if (m != _options.last) const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 16),
            if (widget.couple.premium) ...[
              _label('Tema'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in [...tagOptions, ..._custom])
                    GestureDetector(
                      onTap: () => setState(() =>
                          _tags.contains(t) ? _tags.remove(t) : _tags.add(t)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: _tags.contains(t) ? teal : null,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: _tags.contains(t) ? ink : lineGrey,
                              width: 2),
                        ),
                        child: Text(t,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: _tags.contains(t)
                                    ? FontWeight.w800
                                    : FontWeight.w700)),
                      ),
                    ),
                  GestureDetector(
                    onTap: _addCustom,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: orange,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ink, width: 2),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add, size: 18, color: ink),
                          SizedBox(width: 4),
                          Text('Custom',
                              style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            _label('Catatan faedah'),
            TextField(
              controller: _note,
              style: field,
              minLines: 4,
              maxLines: 8,
              decoration:
                  const InputDecoration(hintText: 'Satu hal yang kamu dapat hari ini'),
            ),
            const SizedBox(height: 16),
            const AppCard(
              padding: EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                        'Nama penulis terisi otomatis. Di HP pasangan tampil sebagai "Ditulis oleh Pasangan Anda".',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600, height: 1.4)),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 20),
            BigButton(
              label: 'Simpan & kabari pasangan',
              icon: Icons.check,
              loading: _busy,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
