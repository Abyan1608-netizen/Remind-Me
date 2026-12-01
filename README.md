# Remind Me

Aplikasi Android (Flutter + Firebase) untuk saling memantau dan mengingatkan mendengarkan kajian.
Fitur: akun + kode pasangan, catat kajian, catatan faedah (penulis otomatis), riwayat,
notifikasi (colek, kajian baru, pengingat harian).

- APK dibuat otomatis oleh GitHub Actions (`.github/workflows/build.yml`) dan muncul di **Releases**.
- Notifikasi dikirim oleh GitHub Actions (`.github/workflows/notify.yml`, tiap ±5 menit). Tanpa kartu.

## Pengaturan satu kali
1. Firebase Console → buat project (paket **Spark/gratis**).
2. Authentication → Sign-in method → aktifkan **Email/Password**.
3. Firestore Database → Create database → tab **Rules** → tempel isi `firestore.rules` → Publish.
4. Project settings → Add app → Android, package name `id.kajianberdua.kajian_berdua` → unduh `google-services.json`.
5. Project settings → Service accounts → Generate new private key (file JSON).
6. GitHub repo → Settings → Secrets and variables → Actions → New repository secret:
   - `GOOGLE_SERVICES_JSON` = seluruh isi `google-services.json`
   - `FIREBASE_SERVICE_ACCOUNT` = seluruh isi file private key
7. Tab Actions → jalankan **Build APK**. Hasilnya ada di Releases:
   `https://github.com/<akun>/<repo>/releases/latest/download/remind-me.apk`


## Premium, challenge episode, dan rekap AI

- **Mengaktifkan Premium** untuk sepasang pengguna: Firebase Console > Firestore > `couples/<ID pasangan>` > tambah field `premium` (boolean) = `true`. ID pasangan tampil di layar Premium aplikasi. Aplikasi tidak bisa mengubah field ini (dikunci di `firestore.rules`).
- **Rekap mingguan AI**: tambahkan secret `ANTHROPIC_API_KEY` di GitHub (Settings > Secrets and variables > Actions). Kunci hanya dipakai oleh `tools/notify.js` di GitHub Actions, tidak pernah masuk ke APK. Tanpa kunci, rekap tetap dibuat dengan teks sederhana.
- **Challenge episode**: daftar episode dibaca dari halaman playlist YouTube tanpa API key. Kalau YouTube mengubah halamannya dan gagal terbaca, aplikasi meminta jumlah episode secara manual.
- Setelah mengubah `firestore.rules`, salin isinya ke Firebase Console > Firestore > Rules > Publish.


## Notifikasi seketika (Supabase, gratis tanpa kartu)

Tanpa ini notifikasi tetap terkirim lewat jadwal GitHub Actions (terlambat beberapa menit). Dengan ini, colek dan catatan sampai ke pasangan dalam hitungan detik.

1. supabase.com > New project (paket Free).
2. Edge Functions > Deploy a new function > Via Editor > nama `push` > tempel isi `supabase/functions/push/index.ts` > Deploy.
3. Di function `push`, matikan **Verify JWT** (kita memverifikasi token Firebase sendiri).
4. Edge Functions > Secrets > tambah `FIREBASE_SERVICE_ACCOUNT` = isi lengkap file kunci service account (JSON).
5. Salin URL function (`https://<ref>.supabase.co/functions/v1/push`), simpan di GitHub sebagai secret `PUSH_URL`, lalu jalankan ulang Build APK.
