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
