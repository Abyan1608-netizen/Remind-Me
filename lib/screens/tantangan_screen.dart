import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';
import '../youtube.dart';
import 'player_screen.dart';
import 'premium_screen.dart';

Future<void> _open(String url) async {
  final u = Uri.tryParse(url);
  if (u == null) return;
  await launchUrl(u, mode: LaunchMode.externalApplication);
}

class TantanganScreen extends StatefulWidget {
  const TantanganScreen({super.key, required this.couple});
  final Couple couple;
  @override
  State<TantanganScreen> createState() => _TantanganScreenState();
}

class _TantanganScreenState extends State<TantanganScreen> {
  int _seg = 0;

  Widget _segBtn(String label, int i) => Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _seg = i),
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _seg == i ? teal : null,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _seg == i ? ink : lineGrey, width: 2),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: _seg == i ? FontWeight.w800 : FontWeight.w700)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = widget.couple;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      children: [
        const Text('Tantangan',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Balapan menamatkan episode, atau susun antrean kajian',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600, color: inkSoft)),
        const SizedBox(height: 16),
        if (!c.premium)
          PremiumLock(
            couple: c,
            title: 'Challenge episode',
            text:
                'Kirim link playlist YouTube ke pasangan, lalu kalian berlomba menamatkan semua episodenya. Ada juga antrean kajian untuk didengar bersama.',
          )
        else ...[
          Row(children: [
            _segBtn('Challenge', 0),
            const SizedBox(width: 8),
            _segBtn('Antrean', 1),
          ]),
          const SizedBox(height: 16),
          if (_seg == 0) _ChallengeList(couple: c) else _QueueList(couple: c),
        ],
      ],
    );
  }
}

// ================= Challenge =================

class _ChallengeList extends StatelessWidget {
  const _ChallengeList({required this.couple});
  final Couple couple;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Repo.challenges(couple.id),
      builder: (context, snap) {
        final list =
            (snap.data?.docs ?? []).map((d) => Challenge.from(d)).toList();
        final partner = couple.partnerUid;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BigButton(
              label: 'Mulai tantangan baru',
              icon: Icons.emoji_events_outlined,
              onPressed: partner == null
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => NewChallengeScreen(couple: couple))),
            ),
            if (partner == null) ...[
              const SizedBox(height: 8),
              const Text('Tunggu pasanganmu bergabung dulu.',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 16),
            if (list.isEmpty && snap.connectionState != ConnectionState.waiting)
              const AppCard(
                child: Text(
                    'Belum ada tantangan. Mulai satu: tempel link playlist YouTube berisi beberapa episode.',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600, height: 1.4)),
              ),
            for (final ch in list) ...[
              GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            ChallengeScreen(couple: couple, id: ch.id))),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(ch.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w800)),
                          ),
                          if (ch.finished)
                            Tag(
                                ch.winner == Repo.uid
                                    ? 'Kamu menang'
                                    : '${couple.partnerName} menang',
                                mine: ch.winner == Repo.uid),
                        ],
                      ),
                      const SizedBox(height: 12),
                      RaceBar(
                          label: 'Kamu',
                          done: ch.doneOf(Repo.uid),
                          total: ch.total,
                          color: ink),
                      const SizedBox(height: 8),
                      RaceBar(
                          label: 'Pasangan',
                          done: ch.doneOf(partner),
                          total: ch.total,
                          color: teal),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

class NewChallengeScreen extends StatefulWidget {
  const NewChallengeScreen({super.key, required this.couple});
  final Couple couple;
  @override
  State<NewChallengeScreen> createState() => _NewChallengeScreenState();
}

class _NewChallengeScreenState extends State<NewChallengeScreen> {
  final _url = TextEditingController();
  final _title = TextEditingController();
  final _count = TextEditingController();
  bool _busy = false;
  bool _checked = false;
  String? _error;
  String? _playlistId;
  List<Episode> _episodes = [];

  Future<void> _check() async {
    final url = _url.text.trim();
    if (!isYoutubeUrl(url)) {
      setState(() => _error = 'Tempel link YouTube yang valid.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final pid = playlistIdOf(url);
    YtPlaylist? pl;
    if (pid != null) pl = await fetchPlaylist(pid);
    final title = pl?.title ?? await youtubeTitle(url);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _checked = true;
      _playlistId = pid;
      _episodes = pl?.episodes ?? [];
      _title.text = title ?? '';
    });
  }

  Future<void> _start() async {
    List<Episode> eps = _episodes;
    if (eps.isEmpty) {
      final n = int.tryParse(_count.text.trim()) ?? 0;
      if (n < 2 || n > 200) {
        setState(() => _error = 'Isi jumlah episode antara 2 dan 200.');
        return;
      }
      eps = List.generate(n, (i) => Episode('', 'Episode ${i + 1}'));
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Repo.createChallenge(
        widget.couple.id,
        title: _title.text.trim().isEmpty ? 'Tantangan kajian' : _title.text.trim(),
        url: _url.text.trim(),
        playlistId: _playlistId,
        episodes: eps,
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Gagal membuat tantangan. Coba lagi.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const field = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Tantangan baru',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const Text('Link YouTube (playlist berisi episode)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            TextField(
              controller: _url,
              style: field,
              keyboardType: TextInputType.url,
              onChanged: (_) {
                if (_checked) setState(() => _checked = false);
              },
              decoration: const InputDecoration(
                  hintText: 'https://www.youtube.com/playlist?list=...'),
            ),
            const SizedBox(height: 14),
            if (!_checked)
              BigButton(
                label: 'Cek link',
                icon: Icons.search,
                loading: _busy,
                onPressed: _check,
              ),
            if (_checked) ...[
              AppCard(
                color: teal,
                child: Text(
                    _episodes.isNotEmpty
                        ? 'Ditemukan ${_episodes.length} episode.'
                        : 'Daftar episode tidak bisa dibaca otomatis. Isi jumlah episode di bawah.',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700, height: 1.4)),
              ),
              const SizedBox(height: 14),
              const Text('Nama tantangan',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              TextField(
                  controller: _title,
                  style: field,
                  decoration: const InputDecoration(hintText: 'Contoh: Sirah Nabawi')),
              if (_episodes.isEmpty) ...[
                const SizedBox(height: 14),
                const Text('Jumlah episode',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                TextField(
                    controller: _count,
                    style: field,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'Contoh: 12')),
              ],
              const SizedBox(height: 18),
              BigButton(
                label: 'Mulai tantangan',
                icon: Icons.flag,
                loading: _busy,
                onPressed: _start,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 16),
            const AppCard(
              padding: EdgeInsets.all(14),
              child: Text(
                  'Pasangan langsung dapat notifikasi. Siapa yang lebih dulu menamatkan semua episode, dia menang.',
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600, height: 1.4)),
            ),
          ],
        ),
      ),
    );
  }
}

class ChallengeScreen extends StatelessWidget {
  const ChallengeScreen({super.key, required this.couple, required this.id});
  final Couple couple;
  final String id;

  @override
  Widget build(BuildContext context) {
    final partner = couple.partnerUid;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Tantangan',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Hapus tantangan',
            icon: const Icon(Icons.delete_outline, color: ink),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Hapus tantangan?'),
                  content: const Text('Tantangan ini hilang untuk kalian berdua.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Batal')),
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Hapus')),
                  ],
                ),
              );
              if (ok == true) {
                await Repo.deleteChallenge(couple.id, id);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: Repo.challengeDoc(couple.id, id),
          builder: (context, snap) {
            if (!snap.hasData || !snap.data!.exists) {
              return const Center(child: CircularProgressIndicator(color: ink));
            }
            final ch = Challenge.from(snap.data!);
            final mine = ch.progress[Repo.uid] ?? <int>{};
            final theirs = ch.progress[partner] ?? <int>{};
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(ch.title,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800, height: 1.2)),
                const SizedBox(height: 12),
                if (ch.finished) ...[
                  AppCard(
                    color: ch.winner == Repo.uid ? teal : ink,
                    child: Text(
                        ch.winner == Repo.uid
                            ? 'Kamu menang! Semua episode sudah tamat.'
                            : '${couple.partnerName} menang. Selesaikan sisanya, ya.',
                        style: TextStyle(
                            color: ch.winner == Repo.uid ? ink : cream,
                            fontSize: 17,
                            fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 12),
                ],
                AppCard(
                  child: Column(
                    children: [
                      RaceBar(
                          label: 'Kamu',
                          done: mine.length,
                          total: ch.total,
                          color: ink),
                      const SizedBox(height: 10),
                      RaceBar(
                          label: couple.partnerName,
                          done: theirs.length,
                          total: ch.total,
                          color: teal),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (ch.episodes.isNotEmpty && ch.episodes.first.id.isNotEmpty) ...[
                  BigButton(
                    label: 'Tonton di aplikasi',
                    icon: Icons.play_arrow,
                    onPressed: () {
                      var start = 0;
                      for (var k = 0; k < ch.total; k++) {
                        if (!mine.contains(k)) {
                          start = k;
                          break;
                        }
                      }
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => PlayerScreen(
                                  couple: couple,
                                  episodes: ch.episodes,
                                  startIndex: start,
                                  challengeId: ch.id)));
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                OutlineBigButton(
                  label: 'Buka di YouTube',
                  icon: Icons.open_in_new,
                  onPressed: () => _open(ch.url),
                ),
                const SizedBox(height: 18),
                const SectionTitle('Episode'),
                const SizedBox(height: 10),
                for (var i = 0; i < ch.episodes.length; i++) ...[
                  Builder(builder: (context) {
                    final done = mine.contains(i);
                    final ep = ch.episodes[i];
                    return Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: done ? teal : cardBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () =>
                                Repo.markEpisode(couple.id, ch.id, i, !done),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: done ? ink : null,
                                shape: BoxShape.circle,
                                border: done
                                    ? null
                                    : Border.all(color: ink, width: 2),
                              ),
                              child: done
                                  ? const Icon(Icons.check, color: cream)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: ep.id.isEmpty
                                  ? null
                                  : () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => PlayerScreen(
                                              couple: couple,
                                              episodes: ch.episodes,
                                              startIndex: i,
                                              challengeId: ch.id))),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Episode ${i + 1}',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: inkSoft)),
                                  Text(ep.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          height: 1.25)),
                                ],
                              ),
                            ),
                          ),
                          if (theirs.contains(i)) ...[
                            const SizedBox(width: 8),
                            const Tag('Pasangan', mine: true),
                          ],
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

// ================= Antrean kajian =================

class _QueueList extends StatefulWidget {
  const _QueueList({required this.couple});
  final Couple couple;
  @override
  State<_QueueList> createState() => _QueueListState();
}

class _QueueListState extends State<_QueueList> {
  final _url = TextEditingController();
  bool _busy = false;

  Future<void> _add() async {
    final url = _url.text.trim();
    if (url.isEmpty) return;
    setState(() => _busy = true);
    final title = isYoutubeUrl(url) ? await youtubeTitle(url) : null;
    await Repo.addQueue(widget.couple.id, url, title ?? url);
    _url.clear();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.couple;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _url,
                keyboardType: TextInputType.url,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                decoration:
                    const InputDecoration(hintText: 'Tempel link kajian'),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 56,
              width: 56,
              child: FilledButton(
                onPressed: _busy ? null : _add,
                style: FilledButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: ink,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 3, color: ink))
                    : const Icon(Icons.add, size: 28),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Repo.queue(c.id),
          builder: (context, snap) {
            final items =
                (snap.data?.docs ?? []).map((d) => QueueItem.from(d)).toList();
            if (items.isEmpty && snap.connectionState != ConnectionState.waiting) {
              return const AppCard(
                child: Text(
                    'Antrean kosong. Tambahkan kajian yang ingin kalian dengar bersama.',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600, height: 1.4)),
              );
            }
            return Column(
              children: [
                for (final q in items) ...[
                  Dismissible(
                    key: ValueKey(q.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                          color: orange, borderRadius: BorderRadius.circular(18)),
                      child: const Icon(Icons.delete_outline, color: ink),
                    ),
                    onDismissed: (_) => Repo.deleteQueue(c.id, q.id),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: q.done ? teal : cardBg,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Repo.setQueueDone(c.id, q.id, !q.done),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: q.done ? ink : null,
                                shape: BoxShape.circle,
                                border:
                                    q.done ? null : Border.all(color: ink, width: 2),
                              ),
                              child: q.done
                                  ? const Icon(Icons.check, size: 20, color: cream)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                final vid = videoIdOf(q.url);
                                if (vid == null) {
                                  _open(q.url);
                                } else {
                                  Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => PlayerScreen(
                                              couple: c,
                                              episodes: [Episode(vid, q.title)])));
                                }
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(q.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          decoration: q.done
                                              ? TextDecoration.lineThrough
                                              : null)),
                                  const SizedBox(height: 2),
                                  Text(
                                      q.addedBy == Repo.uid
                                          ? 'Ditambah oleh Kamu'
                                          : 'Ditambah oleh Pasangan Anda',
                                      style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: inkSoft)),
                                ],
                              ),
                            ),
                          ),
                          const Icon(Icons.open_in_new, size: 20, color: ink),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 4),
        const Text('Geser ke kiri untuk menghapus.',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: inkSoft)),
      ],
    );
  }
}
