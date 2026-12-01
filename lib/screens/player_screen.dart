import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';

/// Pemutar YouTube di dalam aplikasi. Untuk tantangan, episode yang tamat
/// otomatis ditandai selesai lalu lanjut ke episode berikutnya.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.couple,
    required this.episodes,
    this.startIndex = 0,
    this.challengeId,
  });
  final Couple couple;
  final List<Episode> episodes;
  final int startIndex;
  final String? challengeId;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final YoutubePlayerController _c;
  late int _i = widget.startIndex;
  bool _blocked = false;
  bool _handledEnd = false;

  Episode get _ep => widget.episodes[_i];

  @override
  void initState() {
    super.initState();
    _c = YoutubePlayerController.fromVideoId(
      videoId: _ep.id,
      autoPlay: true,
      params: const YoutubePlayerParams(
        showFullscreenButton: true,
        strictRelatedVideos: true,
      ),
    );
    _c.listen((v) {
      if (v.playerState == PlayerState.ended && !_handledEnd) {
        _handledEnd = true;
        _onEnded();
      } else if (v.playerState == PlayerState.playing) {
        _handledEnd = false;
      }
      final err = v.error != YoutubeError.none;
      if (err != _blocked && mounted) setState(() => _blocked = err);
    });
  }

  Future<void> _onEnded() async {
    final id = widget.challengeId;
    if (id != null) {
      await Repo.markEpisode(widget.couple.id, id, _i, true);
    }
    if (_i + 1 < widget.episodes.length) {
      _go(_i + 1);
    }
  }

  void _go(int i) {
    if (i < 0 || i >= widget.episodes.length) return;
    setState(() {
      _i = i;
      _blocked = false;
      _handledEnd = false;
    });
    _c.loadVideoById(videoId: widget.episodes[i].id);
  }

  @override
  void dispose() {
    _c.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayerScaffold(
      controller: _c,
      aspectRatio: 16 / 9,
      builder: (context, player) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: cream,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(
                widget.episodes.length > 1
                    ? 'Episode ${_i + 1} dari ${widget.episodes.length}'
                    : 'Kajian',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          ),
          body: SafeArea(
            child: widget.challengeId == null
                ? _content(player, null)
                : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: Repo.challengeDoc(widget.couple.id, widget.challengeId!),
                    builder: (context, snap) {
                      final ch = (snap.hasData && snap.data!.exists)
                          ? Challenge.from(snap.data!)
                          : null;
                      return _content(player, ch);
                    },
                  ),
          ),
        );
      },
    );
  }

  Widget _content(Widget player, Challenge? ch) {
    final partner = widget.couple.partnerUid;
    final mine = ch?.progress[Repo.uid] ?? <int>{};
    final theirs = ch?.progress[partner] ?? <int>{};
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        ClipRRect(borderRadius: BorderRadius.circular(16), child: player),
        const SizedBox(height: 12),
        if (_blocked) ...[
          AppCard(
            color: ink,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Video ini tidak boleh diputar di luar YouTube.',
                    style: TextStyle(
                        color: cream, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                BigButton(
                  label: 'Buka di YouTube',
                  icon: Icons.open_in_new,
                  onPressed: () => launchUrl(
                      Uri.parse('https://www.youtube.com/watch?v=${_ep.id}'),
                      mode: LaunchMode.externalApplication),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Text(_ep.title,
            style: const TextStyle(
                fontSize: 19, fontWeight: FontWeight.w800, height: 1.25)),
        const SizedBox(height: 12),
        if (widget.episodes.length > 1)
          Row(
            children: [
              Expanded(
                child: OutlineBigButton(
                    label: 'Sebelumnya',
                    icon: Icons.skip_previous,
                    onPressed: () => _go(_i - 1)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlineBigButton(
                    label: 'Berikutnya',
                    icon: Icons.skip_next,
                    onPressed: () => _go(_i + 1)),
              ),
            ],
          ),
        if (ch != null) ...[
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              children: [
                RaceBar(label: 'Kamu', done: mine.length, total: ch.total, color: ink),
                const SizedBox(height: 10),
                RaceBar(
                    label: widget.couple.partnerName,
                    done: theirs.length,
                    total: ch.total,
                    color: teal),
              ],
            ),
          ),
          const SizedBox(height: 12),
          BigButton(
            label: mine.contains(_i) ? 'Sudah selesai' : 'Tandai selesai',
            icon: Icons.check,
            color: mine.contains(_i) ? teal : orange,
            onPressed: () => Repo.markEpisode(
                widget.couple.id, ch.id, _i, !mine.contains(_i)),
          ),
          const SizedBox(height: 6),
          const Text('Episode yang tamat ditonton otomatis ditandai selesai.',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: inkSoft)),
          const SizedBox(height: 14),
          const SectionTitle('Episode'),
          const SizedBox(height: 8),
          for (var i = 0; i < ch.episodes.length; i++) ...[
            GestureDetector(
              onTap: () => _go(i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: i == _i ? orange : (mine.contains(i) ? teal : cardBg),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(mine.contains(i) ? Icons.check_circle : Icons.play_circle_outline,
                        color: ink),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('${i + 1}. ${ch.episodes[i].title}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w700)),
                    ),
                    if (theirs.contains(i)) ...[
                      const SizedBox(width: 8),
                      const Tag('Pasangan', mine: true),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],
      ],
    );
  }
}
