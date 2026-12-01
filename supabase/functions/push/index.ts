// Supabase Edge Function: kirim notifikasi push FCM seketika ke pasangan.
// Gratis (tanpa kartu). Pengirim dibuktikan lewat token login Firebase (header x-firebase-token).
//
// Secret yang dibutuhkan (Edge Functions > Secrets):
//   FIREBASE_SERVICE_ACCOUNT  = isi lengkap file kunci service account (JSON)

const SA = JSON.parse(Deno.env.get('FIREBASE_SERVICE_ACCOUNT') ?? '{}');
const PID: string = SA.project_id;
const FS = `https://firestore.googleapis.com/v1/projects/${PID}/databases/(default)/documents`;

function b64url(input: ArrayBuffer | string): string {
  const bytes = typeof input === 'string' ? new TextEncoder().encode(input) : new Uint8Array(input);
  let s = '';
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function accessToken(): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = b64url(JSON.stringify({
    iss: SA.client_email,
    scope: 'https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  }));
  const pem = String(SA.private_key).replace(/-----[^-]+-----/g, '').replace(/\s+/g, '');
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    'pkcs8', der, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['sign'],
  );
  const sig = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(`${header}.${claim}`));
  const r = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: `${header}.${claim}.${b64url(sig)}`,
    }),
  });
  const j = await r.json();
  if (!j.access_token) throw new Error('oauth gagal');
  return j.access_token;
}

function b64urlToBytes(s: string): Uint8Array {
  const pad = '='.repeat((4 - (s.length % 4)) % 4);
  const bin = atob(s.replace(/-/g, '+').replace(/_/g, '/') + pad);
  return Uint8Array.from(bin, (c) => c.charCodeAt(0));
}

// Memverifikasi token login Firebase (tanda tangan RS256 + isi) tanpa API key.
async function uidFromToken(idToken: string): Promise<string | null> {
  try {
    const parts = idToken.split('.');
    if (parts.length !== 3) return null;
    const header = JSON.parse(new TextDecoder().decode(b64urlToBytes(parts[0])));
    const payload = JSON.parse(new TextDecoder().decode(b64urlToBytes(parts[1])));
    const now = Math.floor(Date.now() / 1000);
    if (header.alg !== 'RS256') return null;
    if (payload.aud !== PID || payload.iss !== `https://securetoken.google.com/${PID}`) return null;
    if (!payload.sub || payload.exp <= now) return null;
    const jwks = await (await fetch(
      'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com',
    )).json();
    const jwk = (jwks.keys ?? []).find((k: { kid: string }) => k.kid === header.kid);
    if (!jwk) return null;
    const key = await crypto.subtle.importKey(
      'jwk', jwk, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify'],
    );
    const ok = await crypto.subtle.verify(
      'RSASSA-PKCS1-v1_5', key, b64urlToBytes(parts[2]), new TextEncoder().encode(`${parts[0]}.${parts[1]}`),
    );
    return ok ? String(payload.sub) : null;
  } catch {
    return null;
  }
}

// deno-lint-ignore no-explicit-any
async function getDoc(path: string, at: string): Promise<any | null> {
  const r = await fetch(`${FS}/${path}`, { headers: { Authorization: `Bearer ${at}` } });
  return r.ok ? await r.json() : null;
}

// deno-lint-ignore no-explicit-any
const strs = (f: any): string[] => (f?.arrayValue?.values ?? []).map((v: any) => v.stringValue);
const cut = (x: unknown, n = 120) => String(x ?? '').slice(0, n);

function compose(b: Record<string, unknown>, me: string): { title: string; body: string } | null {
  switch (b.type) {
    case 'poke':
      return { title: `${me} mengingatkan`, body: cut(b.card) || 'Sudah dengar kajian hari ini? Sebentar saja, yuk.' };
    case 'log':
      return { title: `${me} sudah mendengar kajian`, body: 'Giliran kamu, sebentar saja, yuk.' };
    case 'challenge_new':
      return { title: `${me} mengajak tantangan`, body: `${cut(b.title, 60)} (${Number(b.total) || 0} episode). Siapa duluan yang tamat?` };
    case 'challenge_progress':
      return {
        title: `${me} sudah episode ${Number(b.count) || 0}/${Number(b.total) || 0}`,
        body: `Kamu di ${Number(b.theirs) || 0}/${Number(b.total) || 0}. Kejar, yuk.`,
      };
    case 'challenge_win':
      return { title: `${me} menang tantangan`, body: `${cut(b.title, 60)}. Selesaikan sisanya, ya.` };
    default:
      return null;
  }
}

Deno.serve(async (req) => {
  try {
    if (req.method !== 'POST') return new Response('method', { status: 405 });
    const b = await req.json();
    const uid = await uidFromToken(req.headers.get('x-firebase-token') ?? '');
    if (!uid) return new Response('unauthorized', { status: 401 });

    const at = await accessToken();
    const couple = await getDoc(`couples/${cut(b.coupleId, 60)}`, at);
    const members = strs(couple?.fields?.members);
    if (!members.includes(uid)) return new Response('forbidden', { status: 403 });

    const me = couple.fields.names?.mapValue?.fields?.[uid]?.stringValue ?? 'Pasangan';
    const msg = compose(b, me);
    if (!msg) return new Response('bad type', { status: 400 });
    const partner = members.find((m) => m !== uid);
    if (!partner) return new Response(JSON.stringify({ sent: 0 }), { status: 200 });

    const user = await getDoc(`users/${partner}`, at);
    const tokens = strs(user?.fields?.tokens);
    let sent = 0;
    for (const token of tokens) {
      const r = await fetch(`https://fcm.googleapis.com/v1/projects/${PID}/messages:send`, {
        method: 'POST',
        headers: { Authorization: `Bearer ${at}`, 'content-type': 'application/json' },
        body: JSON.stringify({
          message: {
            token,
            notification: { title: msg.title, body: msg.body },
            android: { priority: 'HIGH' },
          },
        }),
      });
      if (r.ok) sent++;
    }
    return new Response(JSON.stringify({ sent }), { status: 200 });
  } catch (e) {
    console.error(e);
    return new Response('error', { status: 500 });
  }
});
