// Dijalankan GitHub Actions tiap ±5 menit.
// Mengirim: colek/kartu semangat, kajian baru, pengingat harian (+susulan premium),
// tantangan episode, dan rekap mingguan (premium, ditulis Claude bila ANTHROPIC_API_KEY ada).
const admin = require('firebase-admin');

const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
if (!raw) {
  console.log('FIREBASE_SERVICE_ACCOUNT belum diisi, dilewati.');
  process.exit(0);
}
admin.initializeApp({ credential: admin.credential.cert(JSON.parse(raw)) });
const db = admin.firestore();
// Sementara semua fitur Premium terbuka (uji coba berdua). Ubah ke false untuk memakai flag `premium` di Firestore.
const UNLOCK_ALL = true;
const FV = admin.firestore.FieldValue;

async function pushTo(uid, title, body) {
  const ref = db.doc(`users/${uid}`);
  const snap = await ref.get();
  const tokens = snap.get('tokens') || [];
  if (!tokens.length) return;
  const res = await admin.messaging().sendEachForMulticast({
    tokens,
    notification: { title, body },
    android: { priority: 'high' },
  });
  const dead = [];
  res.responses.forEach((r, i) => {
    const code = r.error && r.error.code;
    if (!r.success && (code === 'messaging/registration-token-not-registered' || code === 'messaging/invalid-registration-token')) {
      dead.push(tokens[i]);
    }
  });
  if (dead.length) await ref.update({ tokens: FV.arrayRemove(...dead) });
}

// ---------- Rekap mingguan dengan Claude ----------
async function writeRecap(stats, notes) {
  const key = process.env.ANTHROPIC_API_KEY;
  const fallback = {
    summary: `Pekan ini ${stats.map((s) => `${s.name} mendengar ${s.days} hari (${s.minutes} menit)`).join(', ')}. Terus semangat, ya.`,
    question: '',
  };
  if (!key) return fallback;
  const prompt = [
    'Kamu menulis rekap mingguan singkat untuk sepasang suami/istri atau calon pasangan yang saling menyemangati mendengar kajian.',
    'Tulis dalam bahasa Indonesia yang hangat, santai, tidak menggurui.',
    'Gunakan HANYA data berikut, jangan mengarang isi kajian.',
    '',
    'Statistik pekan ini:',
    ...stats.map((s) => `- ${s.name}: ${s.days} hari, ${s.minutes} menit`),
    '',
    'Catatan faedah pekan ini (bisa kosong):',
    ...(notes.length ? notes.map((n) => `- ${n.name}: ${n.title ? n.title + ' - ' : ''}${n.note}`) : ['(tidak ada)']),
    '',
    'Balas HANYA JSON dengan bentuk {"summary": "...", "question": "..."}.',
    '"summary": 2-3 kalimat merangkum pekan mereka dan menyemangati berdua.',
    '"question": satu pertanyaan renungan untuk didiskusikan berdua, diambil dari catatan faedah; kosongkan jika tidak ada catatan.',
  ].join('\n');
  try {
    const res = await fetch('https://api.anthropic.com/v1/messages', {
      method: 'POST',
      headers: {
        'x-api-key': key,
        'anthropic-version': '2023-06-01',
        'content-type': 'application/json',
      },
      body: JSON.stringify({
        model: 'claude-haiku-5-5',
        max_tokens: 600,
        messages: [{ role: 'user', content: prompt }],
      }),
    });
    if (!res.ok) {
      console.error('Claude API gagal:', res.status, await res.text());
      return fallback;
    }
    const data = await res.json();
    const text = (data.content || []).map((p) => p.text || '').join('');
    const m = text.match(/\{[\s\S]*\}/);
    if (!m) return fallback;
    const j = JSON.parse(m[0]);
    return { summary: String(j.summary || fallback.summary), question: String(j.question || '') };
  } catch (e) {
    console.error('Claude API error:', e.message);
    return fallback;
  }
}

async function weeklyRecap(c, day, weekday) {
  const [y, m, d] = day.split('-').map(Number);
  const monday = new Date(Date.UTC(y, m - 1, d - (weekday - 1)));
  const sunday = new Date(Date.UTC(y, m - 1, d - (weekday - 1) + 6));
  const iso = (dt) => dt.toISOString().slice(0, 10);
  const weekKey = iso(monday);
  if (c.get('lastRecap') === weekKey) return;

  const members = c.get('members') || [];
  const names = c.get('names') || {};
  const snap = await c.ref.collection('logs').where('day', '>=', weekKey).where('day', '<=', iso(sunday)).get();
  const logs = snap.docs.map((x) => x.data());
  const stats = members.map((u) => {
    const mine = logs.filter((l) => l.uid === u);
    return { name: names[u] || 'Pasangan', days: mine.length, minutes: mine.reduce((a, l) => a + (l.minutes || 0), 0) };
  });
  const notes = logs
    .filter((l) => l.note)
    .map((l) => ({ name: names[l.uid] || 'Pasangan', title: l.title || '', note: String(l.note).slice(0, 400) }));

  const out = await writeRecap(stats, notes);
  await c.ref.collection('recaps').doc(weekKey).set({
    week: weekKey,
    summary: out.summary,
    question: out.question,
    stats,
    createdAt: FV.serverTimestamp(),
  });
  for (const u of members) await pushTo(u, 'Rekap pekan ini', out.summary.slice(0, 160));
  await c.ref.update({ lastRecap: weekKey });
}

// ---------- Tantangan episode ----------
async function challenges(c, names, other) {
  const snap = await c.ref.collection('challenges').get();
  for (const ch of snap.docs) {
    const d = ch.data();
    const eps = (d.episodes || []).length;
    const progress = d.progress || {};
    const last = d.lastNotified || {};
    const upd = {};

    if (d.notifiedNew === false) {
      const to = other(d.createdBy);
      if (to) await pushTo(to, `${names[d.createdBy] || 'Pasangan'} mengajak tantangan`, `${d.title} (${eps} episode). Siapa duluan yang tamat?`);
      upd.notifiedNew = true;
    }

    for (const u of Object.keys(progress)) {
      const count = (progress[u] || []).length;
      const prev = last[u] || 0;
      if (count !== prev) {
        const to = other(u);
        if (count > prev && count < eps && to) {
          const theirs = (progress[to] || []).length;
          await pushTo(to, `${names[u] || 'Pasangan'} sudah episode ${count}/${eps}`, `Kamu di ${theirs}/${eps}. Kejar, yuk.`);
        }
        upd[`lastNotified.${u}`] = count;
      }
    }

    if (d.status === 'finished' && !d.notifiedFinish && d.winner) {
      const loser = other(d.winner);
      await pushTo(d.winner, 'Kamu menang tantangan!', `${d.title}: semua episode tamat lebih dulu.`);
      if (loser) await pushTo(loser, `${names[d.winner] || 'Pasangan'} menang tantangan`, `${d.title}. Selesaikan sisanya, ya.`);
      upd.notifiedFinish = true;
    }

    if (Object.keys(upd).length) await ch.ref.update(upd);
  }
}

async function main() {
  const now = new Date().toLocaleString('sv-SE', { timeZone: 'Asia/Jakarta' }); // "YYYY-MM-DD HH:mm:ss"
  const day = now.slice(0, 10);
  const hour = parseInt(now.slice(11, 13), 10);
  const [yy, mm, dd] = day.split('-').map(Number);
  const dow = new Date(Date.UTC(yy, mm - 1, dd)).getUTCDay(); // 0 = Minggu
  const weekday = dow === 0 ? 7 : dow; // 1 = Senin ... 7 = Minggu
  const couples = await db.collection('couples').get();

  for (const c of couples.docs) {
    const members = c.get('members') || [];
    const names = c.get('names') || {};
    const other = (u) => members.find((m) => m !== u);
    const premium = UNLOCK_ALL || c.get('premium') === true;

    // 1. Colek / kartu semangat
    const pokes = await c.ref.collection('pokes').where('sent', '==', false).get();
    for (const p of pokes.docs) {
      const from = p.get('from');
      const to = other(from);
      const card = p.get('card');
      if (to) await pushTo(to, `${names[from] || 'Pasangan'} mengingatkan`, card || 'Sudah dengar kajian hari ini? Sebentar saja, yuk.');
      await p.ref.update({ sent: true });
    }

    // 2. Kajian baru dicatat
    const logs = await c.ref.collection('logs').where('notified', '==', false).get();
    for (const l of logs.docs) {
      const from = l.get('uid');
      const to = other(from);
      if (to) await pushTo(to, `${names[from] || 'Pasangan'} sudah mendengar kajian`, 'Giliran kamu, sebentar saja, yuk.');
      await l.ref.update({ notified: true });
    }

    // 3. Pengingat harian (jam per hari untuk premium) dan pengingat susulan
    const reminderHours = c.get('reminderHours') || {};
    const baseHour = c.get('reminderHour') || 20;
    const todayHour = premium && reminderHours[String(weekday)] != null ? reminderHours[String(weekday)] : baseHour;
    if (hour === todayHour) {
      const last = c.get('lastReminded') || {};
      for (const uid of members) {
        if (last[uid] === day) continue;
        const log = await c.ref.collection('logs').doc(`${day}_${uid}`).get();
        if (!log.exists) await pushTo(uid, 'Pengingat kajian', 'Kamu belum mencatat kajian hari ini.');
        await c.ref.update({ [`lastReminded.${uid}`]: day });
      }
    }
    const esc = c.get('escalateHour');
    if (premium && esc != null && hour === esc && esc !== todayHour) {
      const last = c.get('lastEscalated') || {};
      for (const uid of members) {
        if (last[uid] === day) continue;
        const log = await c.ref.collection('logs').doc(`${day}_${uid}`).get();
        if (!log.exists) await pushTo(uid, 'Masih sempat', 'Hari ini belum ada kajian tercatat. Sebelum tidur, yuk.');
        await c.ref.update({ [`lastEscalated.${uid}`]: day });
      }
    }

    // 4. Tantangan episode (premium)
    if (premium) await challenges(c, names, other);

    // 5. Rekap mingguan: Minggu malam
    if (premium && weekday === 7 && hour >= 20) await weeklyRecap(c, day, weekday);
  }
}

main().then(() => process.exit(0)).catch((e) => { console.error(e); process.exit(1); });
