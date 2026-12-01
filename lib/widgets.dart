import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'theme.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.color = cardBg,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.dashed = false,
  });
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final Color? borderColor;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 2),
      ),
      child: child,
    );
  }
}

class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = orange,
    this.loading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      width: double.infinity,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: ink,
          disabledBackgroundColor: color,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        child: loading
            ? const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 3, color: ink))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[Icon(icon, size: 26), const SizedBox(width: 10)],
                  Flexible(child: Text(label, textAlign: TextAlign.center)),
                ],
              ),
      ),
    );
  }
}

class OutlineBigButton extends StatelessWidget {
  const OutlineBigButton({super.key, required this.label, required this.onPressed, this.icon});
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: ink, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, size: 22), const SizedBox(width: 8)],
            Text(label),
          ],
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.mine = true, this.dashed = false});
  final String text;
  final bool mine;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: dashed ? null : (mine ? ink : teal),
        border: dashed ? Border.all(color: lineGrey, width: 2) : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: dashed ? ink : (mine ? cream : ink),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      );
}

String fmtMinutes(int? m) {
  if (m == null) return 'tercatat';
  if (m < 60) return '$m mnt';
  if (m == 60) return '1 jam';
  if (m % 60 == 0) return '${m ~/ 60} jam';
  return '${(m / 60).toString().replaceAll('.', ',')} jam';
}

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 40, this.color = ink});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/logo.png', width: size, height: size, color: color);
}

/// Menu bawah transparan seperti kaca (blur + tembus pandang).
class GlassNav extends StatelessWidget {
  const GlassNav({
    super.key,
    required this.index,
    required this.onTap,
    required this.icons,
    required this.labels,
  });
  final int index;
  final ValueChanged<int> onTap;
  final List<IconData> icons;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewPadding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              color: const Color(0x99F8F4ED),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(color: const Color(0xB3FFFFFF), width: 1),
            ),
            child: Row(
              children: [
                for (var i = 0; i < labels.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: Container(
                        margin: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: i == index
                              ? const Color(0x9976ABAE)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(icons[i], size: 24, color: ink),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(labels[i],
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: ink,
                                      fontWeight: i == index
                                          ? FontWeight.w800
                                          : FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


/// Bar balapan: kemajuan satu orang.
class RaceBar extends StatelessWidget {
  const RaceBar({
    super.key,
    required this.label,
    required this.done,
    required this.total,
    required this.color,
  });
  final String label;
  final int done;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 84,
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0).toDouble(),
              minHeight: 16,
              backgroundColor: dotGrey,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text('$done/$total',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
      ],
    );
  }
}


Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  String yes = 'Hapus',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: cardBg,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(body,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.4)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: ink))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(backgroundColor: orange, foregroundColor: ink),
          child: Text(yes, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
  return r == true;
}
