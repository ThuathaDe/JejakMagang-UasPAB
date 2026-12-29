# MagangFlow — Absensi, Peer Experience Match, OCR Memo & Generator CV

Aplikasi **Magang & PKL** berbasis Flutter + Supabase (khusus **Android** untuk fitur OCR offline):
1. **Absen**: Absen masuk/pulang, ajukan izin/sakit, catatan aktivitas + tag skill + status penyelesaian. Pembimbing memantau & memverifikasi real-time.
2. **Solusi (*Peer Experience Match*)**: Cari error/kendala dari logbook berstatus `Selesai` maupun diskusi lintas perusahaan.
3. **Memo (*OCR Offline*)**: Scan foto papan tulis/memo via kamera atau galeri (`google_mlkit_text_recognition`), edit teks, beri tag, dan simpan ke Supabase agar bisa dicari.
4. **CV & Rekap**: Statistik hadir/izin/sakit, daftar top skill otomatis dari logbook, dan generator poin CV siap salin.
5. **Profil**: Kelola nama tempat magang/PKL dan akun.

## Langkah Setup
1. Jalankan seluruh isi `supabase/schema.sql` di **SQL Editor** Supabase (sudah termasuk `GRANT` agar tidak terkena error `42501`).
2. Matikan **Confirm email** di **Authentication -> Sign In / Providers -> Email -> Save**.
3. Untuk menjadikan 1 akun sebagai **pembimbing**, jalankan SQL berikut setelah akun tersebut mendaftar:
   ```sql
   update public.profiles set role = 'pembimbing' where nama = 'NAMA_PEMBIMBING';
   ```
4. Buat project Flutter baru (`flutter create magangflow`), salin `lib/` dan `pubspec.yaml` (hapus `test/widget_test.dart` jika muncul error `MyApp`).
5. Isi `supabaseUrl` dan `supabasePublishableKey` di `lib/main.dart`.
6. Pastikan di `android/app/src/main/AndroidManifest.xml` terdapat izin:
   ```xml
   <uses-permission android:name="android.permission.INTERNET"/>
   <uses-permission android:name="android.permission.CAMERA"/>
   ```
7. Untuk laptop RAM terbatas, atur `android/gradle.properties`:
   ```properties
   org.gradle.jvmargs=-Xmx2G -XX:MaxMetaspaceSize=768m -XX:ReservedCodeCacheSize=256m
   kotlin.incremental=false
   ```
8. Jalankan `flutter pub get` lalu `flutter run` di HP Android.
