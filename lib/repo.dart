import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:intl/intl.dart';
import 'push.dart';

/// Sementara semua fitur Premium terbuka untuk semua pengguna (uji coba berdua).
/// Ubah ke false untuk kembali memakai flag `premium` di Firestore.
const bool kUnlockAll = true;

class Couple {
  Couple({
    required this.id,
    required this.members,
    required this.names,
    required this.code,
    required this.reminderHour,
    this.premium = false,
    this.goalWeeklyDays = 5,
    this.goalMonthlyMinutes = 600,
    this.reminderHours = const {},
    this.escalateHour,
  });
  final String id;
  final List<String> members;
  final Map<String, String> names;
  final String code;
  final int reminderHour;
  final bool premium;
  final int goalWeeklyDays;
  final int goalMonthlyMinutes;
  final Map<int, int> reminderHours;
  final int? escalateHour;

  /// Jam pengingat untuk hari tertentu (1 = Senin ... 7 = Minggu).
  int hourFor(int weekday) => reminderHours[weekday] ?? reminderHour;

  factory Couple.from(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    final rawNames = (m['names'] as Map?) ?? {};
    final goal = (m['goal'] as Map?) ?? {};
    final rh = (m['reminderHours'] as Map?) ?? {};
    return Couple(
      id: d.id,
      members: List<String>.from(m['members'] ?? const []),
      names: rawNames.map((k, v) => MapEntry(k.toString(), v.toString())),
      code: (m['code'] ?? '').toString(),
      reminderHour: ((m['reminderHour'] ?? 20) as num).toInt(),
      premium: kUnlockAll || m['premium'] == true,
      goalWeeklyDays: ((goal['weeklyDays'] ?? 5) as num).toInt(),
      goalMonthlyMinutes: ((goal['monthlyMinutes'] ?? 600) as num).toInt(),
      reminderHours: {
        for (final e in rh.entries)
          int.parse(e.key.toString()): (e.value as num).toInt(),
      },
      escalateHour: (m['escalateHour'] as num?)?.toInt(),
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
    this.tags = const [],
  });
  final List<String> tags;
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
        tags: List<String>.from(m['tags'] ?? const []),
      );
}

class Episode {
  Episode(this.id, this.title);
  final String id;
  final String title;
  Map<String, dynamic> toMap() => {'id': id, 'title': title};
  factory Episode.from(Map m) =>
      Episode((m['id'] ?? '').toString(), (m['title'] ?? '').toString());
}

class Challenge {
  Challenge({
    required this.id,
    required this.title,
    required this.url,
    required this.playlistId,
    required this.createdBy,
    required this.status,
    required this.winner,
    required this.episodes,
    required this.progress,
  });
  final String id;
  final String title;
  final String url;
  final String? playlistId;
  final String createdBy;
  final String status;
  final String? winner;
  final List<Episode> episodes;
  final Map<String, Set<int>> progress;

  factory Challenge.from(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    final prog = <String, Set<int>>{};
    ((m['progress'] as Map?) ?? {}).forEach((k, v) {
      prog[k.toString()] =
          ((v as List?) ?? const []).map((e) => (e as num).toInt()).toSet();
    });
    return Challenge(
      id: d.id,
      title: (m['title'] ?? 'Tantangan').toString(),
      url: (m['url'] ?? '').toString(),
      playlistId: m['playlistId'] as String?,
      createdBy: (m['createdBy'] ?? '').toString(),
      status: (m['status'] ?? 'active').toString(),
      winner: m['winner'] as String?,
      episodes: ((m['episodes'] as List?) ?? const [])
          .map((e) => Episode.from(e as Map))
          .toList(),
      progress: prog,
    );
  }

  int get total => episodes.length;
  bool get finished => status == 'finished';
  int doneOf(String? uid) => uid == null ? 0 : (progress[uid]?.length ?? 0);
}

class QueueItem {
  QueueItem({
    required this.id,
    required this.url,
    required this.title,
    required this.addedBy,
    required this.done,
  });
  final String id;
  final String url;
  final String title;
  final String addedBy;
  final bool done;
  factory QueueItem.from(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return QueueItem(
      id: d.id,
      url: (m['url'] ?? '').toString(),
      title: (m['title'] ?? '').toString(),
      addedBy: (m['addedBy'] ?? '').toString(),
      done: m['done'] == true,
    );
  }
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
    List<String> tags = const [],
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
      'tags': tags,
      'updatedAt': FieldValue.serverTimestamp(),
      if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
      if (!existing.exists) 'notified': false,
    }, SetOptions(merge: true));
    if (!existing.exists && await pushNow(cid, 'log')) {
      await ref.update({'notified': true});
    }
  }

  /// Menghapus catatan milik sendiri pada hari tertentu.
  static Future<void> deleteLog(String cid, String day) =>
      couple(cid).collection('logs').doc('${day}_$uid').delete();

  static Stream<QuerySnapshot<Map<String, dynamic>>> logs(String cid) =>
      couple(cid)
          .collection('logs')
          .orderBy('day', descending: true)
          .limit(600)
          .snapshots();

  static Future<void> poke(String cid, {String? card}) async {
    final ref = await couple(cid).collection('pokes').add({
      'from': uid,
      'sent': false,
      if (card != null) 'card': card,
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (await pushNow(cid, 'poke', data: {'card': card})) {
      await ref.update({'sent': true});
    }
  }

  // ---------- Premium: target & pengingat pintar ----------
  static Future<void> setGoal(String cid, int weeklyDays, int monthlyMinutes) =>
      couple(cid).update({
        'goal': {'weeklyDays': weeklyDays, 'monthlyMinutes': monthlyMinutes},
      });

  static Future<void> setSmartReminder(
          String cid, Map<int, int> hours, int? escalate) =>
      couple(cid).update({
        'reminderHours': hours.map((k, v) => MapEntry(k.toString(), v)),
        'escalateHour': escalate ?? FieldValue.delete(),
      });

  static Stream<QuerySnapshot<Map<String, dynamic>>> recaps(String cid) =>
      couple(cid)
          .collection('recaps')
          .orderBy('createdAt', descending: true)
          .limit(6)
          .snapshots();

  // ---------- Challenge episode ----------
  static Stream<QuerySnapshot<Map<String, dynamic>>> challenges(String cid) =>
      couple(cid)
          .collection('challenges')
          .orderBy('createdAt', descending: true)
          .snapshots();

  static Stream<DocumentSnapshot<Map<String, dynamic>>> challengeDoc(
          String cid, String id) =>
      couple(cid).collection('challenges').doc(id).snapshots();

  static Future<void> createChallenge(
    String cid, {
    required String title,
    required String url,
    String? playlistId,
    required List<Episode> episodes,
  }) async {
    final ref = await couple(cid).collection('challenges').add({
      'title': title,
      'url': url,
      'playlistId': playlistId,
      'createdBy': uid,
      'status': 'active',
      'episodes': episodes.map((e) => e.toMap()).toList(),
      'progress': <String, dynamic>{},
      'notifiedNew': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (await pushNow(cid, 'challenge_new',
        data: {'title': title, 'total': episodes.length})) {
      await ref.update({'notifiedNew': true});
    }
  }

  /// Menandai episode selesai/belum. Yang pertama menyelesaikan semua episode menang.
  static Future<void> markEpisode(
      String cid, String id, int index, bool done) async {
    final ref = couple(cid).collection('challenges').doc(id);
    final res = await _db.runTransaction<Map<String, dynamic>>((tx) async {
      final snap = await tx.get(ref);
      final m = snap.data() ?? {};
      final prog = Map<String, dynamic>.from((m['progress'] as Map?) ?? {});
      final mine =
          ((prog[uid] as List?) ?? const []).map((e) => (e as num).toInt()).toList();
      final before = mine.length;
      if (done) {
        if (!mine.contains(index)) mine.add(index);
      } else {
        mine.remove(index);
      }
      final total = ((m['episodes'] as List?) ?? const []).length;
      final upd = <String, Object?>{'progress.$uid': mine};
      var won = false;
      if (m['status'] == 'active' && total > 0 && mine.length >= total) {
        won = true;
        upd['status'] = 'finished';
        upd['winner'] = uid;
        upd['finishedAt'] = FieldValue.serverTimestamp();
      }
      tx.update(ref, upd);
      var theirs = 0;
      prog.forEach((k, v) {
        if (k != uid) theirs = (v as List).length;
      });
      return {
        'increased': mine.length > before,
        'count': mine.length,
        'total': total,
        'won': won,
        'theirs': theirs,
        'title': (m['title'] ?? '').toString(),
      };
    });
    if (res['increased'] != true) return;
    final count = res['count'] as int;
    if (res['won'] == true) {
      if (await pushNow(cid, 'challenge_win', data: {'title': res['title']})) {
        await ref.update({'notifiedFinish': true, 'lastNotified.$uid': count});
      }
    } else if (await pushNow(cid, 'challenge_progress', data: {
      'count': count,
      'total': res['total'],
      'theirs': res['theirs'],
    })) {
      await ref.update({'lastNotified.$uid': count});
    }
  }

  static Future<void> deleteChallenge(String cid, String id) =>
      couple(cid).collection('challenges').doc(id).delete();

  // ---------- Antrean kajian ----------
  static Stream<QuerySnapshot<Map<String, dynamic>>> queue(String cid) =>
      couple(cid)
          .collection('queue')
          .orderBy('createdAt', descending: true)
          .snapshots();

  static Future<void> addQueue(String cid, String url, String title) =>
      couple(cid).collection('queue').add({
        'url': url,
        'title': title,
        'addedBy': uid,
        'done': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

  static Future<void> setQueueDone(String cid, String id, bool done) =>
      couple(cid).collection('queue').doc(id).update({'done': done});

  static Future<void> deleteQueue(String cid, String id) =>
      couple(cid).collection('queue').doc(id).delete();
}
