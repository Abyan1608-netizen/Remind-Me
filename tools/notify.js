// Dijalankan GitHub Actions tiap ±5 menit: mengirim notifikasi (colek, kajian baru, pengingat harian).
const admin = require('firebase-admin');

const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
if (!raw) {
  console.log('FIREBASE_SERVICE_ACCOUNT belum diisi, dilewati.');
  process.exit(0);
}
admin.initializeApp({ credential: admin.credential.cert(JSON.parse(raw)) });
const db = admin.firestore();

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
  if (dead.length) await ref.update({ tokens: admin.firestore.FieldValue.arrayRemove(...dead) });
}

async function main() {
  const now = new Date().toLocaleString('sv-SE', { timeZone: 'Asia/Jakarta' }); // "YYYY-MM-DD HH:mm:ss"
  const day = now.slice(0, 10);
  const hour = parseInt(now.slice(11, 13), 10);
  const couples = await db.collection('couples').get();

  for (const c of couples.docs) {
    const members = c.get('members') || [];
    const names = c.get('names') || {};
    const other = (u) => members.find((m) => m !== u);

    // 1. Tombol "Colek"
    const pokes = await c.ref.collection('pokes').where('sent', '==', false).get();
    for (const p of pokes.docs) {
      const from = p.get('from');
      const to = other(from);
      if (to) await pushTo(to, `${names[from] || 'Pasangan'} mengingatkan`, 'Sudah dengar kajian hari ini? Sebentar saja, yuk.');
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

    // 3. Pengingat harian untuk yang belum mencatat
    if (hour === (c.get('reminderHour') || 20)) {
      const last = c.get('lastReminded') || {};
      for (const uid of members) {
        if (last[uid] === day) continue;
        const log = await c.ref.collection('logs').doc(`${day}_${uid}`).get();
        if (!log.exists) await pushTo(uid, 'Pengingat kajian', 'Kamu belum mencatat kajian hari ini.');
        await c.ref.update({ [`lastReminded.${uid}`]: day });
      }
    }
  }
}

main().then(() => process.exit(0)).catch((e) => { console.error(e); process.exit(1); });
