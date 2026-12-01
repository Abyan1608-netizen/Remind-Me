import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:intl/intl.dart';

class Couple {
  Couple({
    required this.id,
    required this.members,
    required this.names,
    required this.code,
    required this.reminderHour,
  });
  final String id;
  final List<String> members;
  final Map<String, String> names;
  final String code;
  final int reminderHour;

  factory Couple.from(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    final rawNames = (m['names'] as Map?) ?? {};
    return Couple(
      id: d.id,
      members: List<String>.from(m['members'] ?? const []),
      names: rawNames.map((k, v) => MapEntry(k.toString(), v.toString())),
      code: (m['code'] ?? '').toString(),
      reminderHour: (m['reminderHour'] ?? 20) as int,
    );
  }

  String? get partnerUid {
    for (final u in members) {
      if (u != Repo.uid) return u;
    }
    return null;
  }

  String get partnerName {
    final u = partnerUid;
    if (u == null) return 'Pasangan';
    return names[u] ?? 'Pasangan';
  }
}

class LogEntry {
  LogEntry({
    required this.uid,
    required this.day,
    this.minutes,
    this.title,
    this.speaker,
    this.note,
    this.at,
  });
  final String uid;
  final String day;
  final int? minutes;
  final String? title;
  final String? speaker;
  final String? note;
  final DateTime? at;

  factory LogEntry.from(Map<String, dynamic> m) => LogEntry(
        uid: (m['uid'] ?? '').toString(),
        day: (m['day'] ?? '').toString(),
        minutes: m['minutes'] as int?,
        title: m['title'] as String?,
        speaker: m['speaker'] as String?,
        note: m['note'] as String?,
        at: (m['createdAt'] as Timestamp?)?.toDate(),
      );
}

class Repo {
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  static String get uid => _auth.currentUser!.uid;
  static String get myName => _auth.currentUser?.displayName ?? 'Aku';
  static String get email => _auth.currentUser?.email ?? '';
  static String dayKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  static DocumentReference<Map<String, dynamic>> userDoc() =>
      _db.collection('users').doc(uid);
  static DocumentReference<Map<String, dynamic>> couple(String id) =>
      _db.collection('couples').doc(id);

  // ---------- Akun ----------
  static String _authError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Kata sandi minimal 6 karakter.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      default:
        return e.message ?? 'Terjadi kesalahan.';
    }
  }

  static Future<void> register(String name, String email, String pass) async {
    try {
      final c = await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: pass);
      await c.user!.updateDisplayName(name.trim());
      await _db.collection('users').doc(c.user!.uid).set({
        'name': name.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      throw _authError(e);
    }
  }

  static Future<void> login(String email, String pass) async {
    try {
      await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: pass);
    } on FirebaseAuthException catch (e) {
      throw _authError(e);
    }
  }

  static Future<void> logout() async {
    try {
      await removeToken();
    } catch (_) {}
    await _auth.signOut();
  }

  // ---------- Notifikasi ----------
  static Future<void> saveToken() async {
    final m = FirebaseMessaging.instance;
    await m.requestPermission();
    final t = await m.getToken();
    if (t != null) {
      await userDoc().set({'tokens': FieldValue.arrayUnion([t])},
          SetOptions(merge: true));
    }
    m.onTokenRefresh.listen((n) {
      userDoc().set({'tokens': FieldValue.arrayUnion([n])},
          SetOptions(merge: true));
    });
  }

  static Future<void> removeToken() async {
    final t = await FirebaseMessaging.instance.getToken();
    if (t != null) {
      await userDoc().set({'tokens': FieldValue.arrayRemove([t])},
          SetOptions(merge: true));
    }
  }

  // ---------- Pasangan ----------
  static String _newCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  static Future<void> createCouple() async {
    final code = _newCode();
    final ref = _db.collection('couples').doc();
    await ref.set({
      'members': [uid],
      'names': {uid: myName},
      'code': code,
      'reminderHour': 20,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _db
        .collection('invites')
        .doc(code)
        .set({'coupleId': ref.id, 'owner': uid});
    await userDoc().set({'coupleId': ref.id}, SetOptions(merge: true));
  }

  static Future<void> joinCouple(String code) async {
    final inv = await _db
        .collection('invites')
        .doc(code.trim().toUpperCase())
        .get();
    if (!inv.exists) throw 'Kode tidak ditemukan.';
    final cid = inv.data()!['coupleId'] as String;
    try {
      await couple(cid).update({
        'members': FieldValue.arrayUnion([uid]),
        'names.$uid': myName,
      });
    } on FirebaseException {
      throw 'Kode ini sudah dipakai atau tidak bisa digunakan.';
    }
    await userDoc().set({'coupleId': cid}, SetOptions(merge: true));
  }

  static Future<void> setReminderHour(String cid, int h) =>
      couple(cid).update({'reminderHour': h});

  // ---------- Kajian ----------
  static Future<void> saveLog(
    String cid, {
    int? minutes,
    String? title,
    String? speaker,
    String? note,
  }) async {
    final day = dayKey(DateTime.now());
    String? clean(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();
    final ref = couple(cid).collection('logs').doc('${day}_$uid');
    final existing = await ref.get();
    await ref.set({
      'uid': uid,
      'day': day,
      'minutes': minutes,
      'title': clean(title),
      'speaker': clean(speaker),
      'note': clean(note),
      'updatedAt': FieldValue.serverTimestamp(),
      if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
      if (!existing.exists) 'notified': false,
    }, SetOptions(merge: true));
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> logs(String cid) =>
      couple(cid)
          .collection('logs')
          .orderBy('day', descending: true)
          .limit(60)
          .snapshots();

  static Future<void> poke(String cid) => couple(cid)
      .collection('pokes')
      .add({'from': uid, 'sent': false, 'createdAt': FieldValue.serverTimestamp()});
}
