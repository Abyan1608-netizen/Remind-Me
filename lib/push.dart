import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// Alamat Edge Function Supabase untuk notifikasi seketika (diisi saat build dari secret PUSH_URL).
/// Kalau kosong atau gagal, notifikasi tetap dikirim lewat jadwal GitHub Actions.
const String _pushUrl = String.fromEnvironment('PUSH_URL');

/// Mengirim notifikasi ke pasangan sekarang juga. Mengembalikan true bila terkirim.
Future<bool> pushNow(String coupleId, String type,
    {Map<String, dynamic> data = const {}}) async {
  if (_pushUrl.isEmpty) return false;
  try {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) return false;
    final r = await http
        .post(
          Uri.parse(_pushUrl),
          headers: {'content-type': 'application/json', 'x-firebase-token': token},
          body: jsonEncode({'coupleId': coupleId, 'type': type, ...data}),
        )
        .timeout(const Duration(seconds: 12));
    return r.statusCode == 200;
  } catch (_) {
    return false;
  }
}
