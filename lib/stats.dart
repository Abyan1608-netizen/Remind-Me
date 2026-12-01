import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'repo.dart';

Set<String> daysOf(List<LogEntry> logs, String? uid) =>
    {for (final l in logs) if (l.uid == uid) l.day};

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Streak berjalan: hari berurutan sampai hari ini (atau kemarin jika hari ini belum).
int streakOf(Set<String> days) {
  var d = _dateOnly(DateTime.now());
  if (!days.contains(Repo.dayKey(d))) d = DateTime(d.year, d.month, d.day - 1);
  var n = 0;
  while (days.contains(Repo.dayKey(d))) {
    n++;
    d = DateTime(d.year, d.month, d.day - 1);
  }
  return n;
}

/// Streak terbaik sepanjang riwayat.
int bestStreakOf(Set<String> days) {
  final list = days.map((e) => DateTime.tryParse(e)).whereType<DateTime>().toList()
    ..sort();
  var best = 0, cur = 0;
  DateTime? prev;
  for (final d in list) {
    if (prev != null && _dateOnly(d).difference(_dateOnly(prev)).inDays == 1) {
      cur++;
    } else {
      cur = 1;
    }
    if (cur > best) best = cur;
    prev = d;
  }
  return best;
}

int minutesIn(List<LogEntry> logs, String? uid, String monthPrefix) {
  var t = 0;
  for (final l in logs) {
    if (l.uid == uid && l.day.startsWith(monthPrefix)) t += l.minutes ?? 0;
  }
  return t;
}

int totalMinutes(List<LogEntry> logs) =>
    logs.fold<int>(0, (a, l) => a + (l.minutes ?? 0));

/// Jumlah hari mendengar pada pekan berjalan (Senin-Minggu).
int daysThisWeek(List<LogEntry> logs, String? uid) {
  final now = _dateOnly(DateTime.now());
  final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
  final keys = {
    for (var i = 0; i < 7; i++)
      Repo.dayKey(DateTime(monday.year, monday.month, monday.day + i))
  };
  return daysOf(logs, uid).where(keys.contains).length;
}

String monthPrefix(DateTime d) => DateFormat('yyyy-MM').format(d);

const weekdayNames = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'
];

/// Hari yang paling sering dipakai berdua mendengar, atau null kalau belum ada data.
String? busiestWeekday(List<LogEntry> logs) {
  final c = List<int>.filled(7, 0);
  for (final l in logs) {
    final d = DateTime.tryParse(l.day);
    if (d != null) c[d.weekday - 1]++;
  }
  var best = 0;
  for (var i = 1; i < 7; i++) {
    if (c[i] > c[best]) best = i;
  }
  return c[best] == 0 ? null : weekdayNames[best];
}

class BadgeInfo {
  const BadgeInfo(this.title, this.desc, this.icon, this.earned);
  final String title;
  final String desc;
  final IconData icon;
  final bool earned;
}

List<BadgeInfo> badgesFor(List<LogEntry> logs, String? me, String? partner) {
  final mine = daysOf(logs, me);
  final theirs = daysOf(logs, partner);
  final bestShared = bestStreakOf(mine.intersection(theirs));
  final minutes = totalMinutes(logs);
  final notes = logs.where((l) => (l.note ?? '').isNotEmpty).length;
  return [
    BadgeInfo('Langkah pertama', 'Berdua sudah mencatat kajian',
        Icons.flag_outlined, mine.isNotEmpty && theirs.isNotEmpty),
    BadgeInfo('Kompak 3 hari', '3 hari berturut-turut berdua',
        Icons.looks_3_outlined, bestShared >= 3),
    BadgeInfo('Sepekan penuh', '7 hari berturut-turut berdua',
        Icons.local_fire_department_outlined, bestShared >= 7),
    BadgeInfo('Sebulan istiqamah', '30 hari berturut-turut berdua',
        Icons.workspace_premium_outlined, bestShared >= 30),
    BadgeInfo('Seratus hari', '100 hari berturut-turut berdua',
        Icons.military_tech_outlined, bestShared >= 100),
    BadgeInfo('10 jam bersama', 'Total 10 jam mendengar',
        Icons.headphones_outlined, minutes >= 600),
    BadgeInfo('50 jam bersama', 'Total 50 jam mendengar',
        Icons.library_music_outlined, minutes >= 3000),
    BadgeInfo('Penulis faedah', '10 catatan faedah terkumpul',
        Icons.edit_note_outlined, notes >= 10),
  ];
}
