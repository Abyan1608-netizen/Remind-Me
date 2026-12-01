import 'dart:convert';
import 'package:http/http.dart' as http;
import 'repo.dart';

class YtPlaylist {
  YtPlaylist(this.title, this.episodes);
  final String? title;
  final List<Episode> episodes;
}

bool isYoutubeUrl(String url) {
  final h = Uri.tryParse(url.trim())?.host.toLowerCase() ?? '';
  return h.contains('youtube.com') || h.contains('youtu.be');
}

String? playlistIdOf(String url) => Uri.tryParse(url.trim())?.queryParameters['list'];

const _ua =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36';

/// Membaca daftar episode dari halaman playlist YouTube (tanpa API key).
/// Mengembalikan null kalau gagal; aplikasi lalu meminta jumlah episode manual.
Future<YtPlaylist?> fetchPlaylist(String id) async {
  try {
    final res = await http.get(
      Uri.parse('https://www.youtube.com/playlist?list=$id&hl=id'),
      headers: {'User-Agent': _ua, 'Accept-Language': 'id,en;q=0.8'},
    ).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) return null;
    final body = res.body;
    const marker = 'var ytInitialData = ';
    final s = body.indexOf(marker);
    if (s < 0) return null;
    final e = body.indexOf(';</script>', s);
    if (e < 0) return null;
    final data = jsonDecode(body.substring(s + marker.length, e));

    final eps = <Episode>[];
    final seen = <String>{};
    void walk(dynamic n) {
      if (eps.length >= 100) return;
      if (n is Map) {
        final r = n['playlistVideoRenderer'];
        if (r is Map) {
          final vid = r['videoId']?.toString();
          final runs = r['title']?['runs'];
          final title = runs is List
              ? runs.map((x) => x['text']?.toString() ?? '').join()
              : (r['title']?['simpleText']?.toString() ?? '');
          if (vid != null && seen.add(vid)) {
            eps.add(Episode(vid, title.isEmpty ? 'Episode ${eps.length + 1}' : title));
          }
        }
        for (final v in n.values) {
          walk(v);
        }
      } else if (n is List) {
        for (final v in n) {
          walk(v);
        }
      }
    }

    walk(data);
    if (eps.isEmpty) return null;
    final title =
        data['metadata']?['playlistMetadataRenderer']?['title']?.toString();
    return YtPlaylist(title, eps);
  } catch (_) {
    return null;
  }
}

/// Judul video/playlist lewat oEmbed (tanpa API key).
Future<String?> youtubeTitle(String url) async {
  try {
    final r = await http
        .get(Uri.parse(
            'https://www.youtube.com/oembed?format=json&url=${Uri.encodeComponent(url.trim())}'))
        .timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) return null;
    return (jsonDecode(r.body) as Map)['title']?.toString();
  } catch (_) {
    return null;
  }
}

/// ID video dari berbagai bentuk link YouTube; null kalau tidak ada.
String? videoIdOf(String url) {
  final u = Uri.tryParse(url.trim());
  if (u == null) return null;
  final host = u.host.toLowerCase();
  if (host.contains('youtu.be')) {
    return u.pathSegments.isNotEmpty ? u.pathSegments.first : null;
  }
  if (!host.contains('youtube.com')) return null;
  final v = u.queryParameters['v'];
  if (v != null && v.isNotEmpty) return v;
  final segs = u.pathSegments;
  if (segs.length >= 2 && (segs[0] == 'shorts' || segs[0] == 'embed' || segs[0] == 'live')) {
    return segs[1];
  }
  return null;
}
