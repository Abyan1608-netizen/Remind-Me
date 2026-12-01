import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../update.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';
import 'catatan_screen.dart';
import 'home_screen.dart';
import 'riwayat_screen.dart';
import 'statistik_screen.dart';
import 'tantangan_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, required this.coupleId});
  final String coupleId;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  StreamSubscription<RemoteMessage>? _fg;

  @override
  void dispose() {
    _fg?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    Repo.saveToken();
    // Saat aplikasi terbuka, Android tidak menampilkan notifikasi push: tampilkan sebagai banner.
    _fg = FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n == null || !mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: ink,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        content: Text('${n.title ?? ''}\n${n.body ?? ''}'.trim(),
            style: const TextStyle(
                color: cream, fontSize: 15, fontWeight: FontWeight.w700)),
      ));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdate());
  }

  Future<void> _checkUpdate() async {
    final u = await checkUpdate();
    if (u == null || !mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardBg,
        title: const Text('Pembaruan tersedia',
            style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text(
            u.notes.isEmpty
                ? 'Ada versi Remind Me yang lebih baru.'
                : 'Yang baru:\n${u.notes}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Nanti', style: TextStyle(color: ink))),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              launchUrl(Uri.parse(apkUrl), mode: LaunchMode.externalApplication);
            },
            style: FilledButton.styleFrom(
                backgroundColor: orange, foregroundColor: ink),
            child: const Text('Perbarui',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: Repo.couple(widget.coupleId).snapshots(),
      builder: (context, snap) {
        if (!snap.hasData || !snap.data!.exists) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator(color: ink)));
        }
        final couple = Couple.from(snap.data!);
        final pages = <Widget>[
          HomeScreen(couple: couple),
          CatatanScreen(couple: couple),
          TantanganScreen(couple: couple),
          StatistikScreen(couple: couple),
          RiwayatScreen(couple: couple),
        ];
        return Scaffold(
          extendBody: true,
          body: SafeArea(
            bottom: false,
            child: IndexedStack(index: _tab, children: pages),
          ),
          bottomNavigationBar: GlassNav(
            index: _tab,
            onTap: (i) => setState(() => _tab = i),
            icons: const [
              Icons.home_outlined,
              Icons.description_outlined,
              Icons.emoji_events_outlined,
              Icons.bar_chart,
              Icons.history,
            ],
            labels: const ['Beranda', 'Catatan', 'Tantangan', 'Statistik', 'Riwayat'],
          ),
        );
      },
    );
  }
}
