import 'dart:convert';
import 'package:http/http.dart' as http;

/// Nomor build APK ini; diisi oleh GitHub Actions (--dart-define=BUILD_NUMBER).
const int currentBuild = int.fromEnvironment('BUILD_NUMBER', defaultValue: 0);

const _api = 'https://api.github.com/repos/Abyan1608-netizen/Remind-Me/releases/latest';
const apkUrl =
    'https://github.com/Abyan1608-netizen/Remind-Me/releases/latest/download/remind-me.apk';

class UpdateInfo {
  UpdateInfo(this.build, this.notes);
  final int build;
  final String notes;
}

/// Mengembalikan info pembaruan bila ada build yang lebih baru, selain itu null.
Future<UpdateInfo?> checkUpdate() async {
  if (currentBuild == 0) return null;
  try {
    final r = await http
        .get(Uri.parse(_api), headers: {'Accept': 'application/vnd.github+json'})
        .timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) return null;
    final body = (jsonDecode(r.body) as Map)['body']?.toString() ?? '';
    final m = RegExp(r'build:(\d+)').firstMatch(body);
    if (m == null) return null;
    final latest = int.parse(m.group(1)!);
    if (latest <= currentBuild) return null;
    final notes = body.replaceFirst(RegExp(r'build:\d+\s*'), '').trim();
    return UpdateInfo(latest, notes);
  } catch (_) {
    return null;
  }
}
