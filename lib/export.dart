import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'repo.dart';

/// Ekspor catatan faedah menjadi PDF lalu bagikan/simpan lewat share sheet.
Future<void> exportNotesPdf(List<LogEntry> notes, Couple couple) async {
  pw.ThemeData theme;
  try {
    final base = await PdfGoogleFonts.notoSansRegular();
    final bold = await PdfGoogleFonts.notoSansBold();
    final arabic = await PdfGoogleFonts.notoSansArabicRegular();
    theme = pw.ThemeData.withFont(base: base, bold: bold, fontFallback: [arabic]);
  } catch (_) {
    theme = pw.ThemeData();
  }
  final doc = pw.Document(theme: theme);
  doc.addPage(
    pw.MultiPage(
      build: (ctx) => [
        pw.Text('Catatan Faedah - Remind Me',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text('${notes.length} catatan'),
        pw.SizedBox(height: 16),
        for (final n in notes)
          pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 14),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                    '${n.day}  |  ${n.uid == Repo.uid ? 'Kamu' : couple.partnerName}',
                    style: const pw.TextStyle(fontSize: 10)),
                pw.Text(
                    [
                      if ((n.title ?? '').isNotEmpty) n.title!,
                      if ((n.speaker ?? '').isNotEmpty) n.speaker!,
                    ].join(' - ').isEmpty
                        ? 'Kajian'
                        : [
                            if ((n.title ?? '').isNotEmpty) n.title!,
                            if ((n.speaker ?? '').isNotEmpty) n.speaker!,
                          ].join(' - '),
                    style: pw.TextStyle(
                        fontSize: 14, fontWeight: pw.FontWeight.bold)),
                if (n.tags.isNotEmpty)
                  pw.Text(n.tags.join(', '),
                      style: const pw.TextStyle(fontSize: 10)),
                pw.SizedBox(height: 3),
                pw.Text(n.note ?? '', style: const pw.TextStyle(fontSize: 12)),
              ],
            ),
          ),
      ],
    ),
  );
  await Printing.sharePdf(
      bytes: await doc.save(), filename: 'catatan-remind-me.pdf');
}
