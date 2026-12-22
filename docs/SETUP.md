# Setup Supabase dan Google Cloud

Dokumen ini menjelaskan konfigurasi yang dibutuhkan agar login, database, dan impor Gmail berjalan. Cukup dikerjakan sekali oleh pemilik proyek, kecuali langkah SHA-1 yang perlu ditambahkan untuk laptop setiap anggota.

## 1. Supabase

### 1.1 Buat tabel
1. Buka Supabase Dashboard, pilih proyek `rsynicssgyrelhccsbel`.
2. Masuk ke **SQL Editor**, klik **New query**.
3. Salin seluruh isi `supabase/migrations/20261214_001_init_schema.sql`, lalu klik **Run**.
4. Cek di **Table Editor**, harus ada tabel `categories` dan `transactions` dengan RLS aktif.

### 1.2 Pengaturan Auth
1. **Authentication > Sign In / Providers > Email** tetap aktif.
2. Untuk masa pengembangan, matikan **Confirm email** supaya akun baru bisa langsung masuk. Kalau dibiarkan aktif, aplikasi akan meminta pengguna membuka tautan konfirmasi di email.
3. **Authentication > Sign In / Providers > Google**, aktifkan lalu isi:
   - **Client IDs**: Web Client ID dari langkah 2.4
   - **Client Secret**: secret dari Web Client yang sama
   - Simpan.

### 1.3 Keamanan key
- Aplikasi hanya memakai **publishable key** (`sb_publishable_...`), sudah ada di `lib/app/core/config/env.dart`.
- **Secret key** (`sb_secret_...`) tidak boleh masuk ke kode, chat grup, atau GitHub. Kalau pernah tersebar, buat key baru di **Project Settings > API Keys** lalu hapus yang lama.

## 2. Google Cloud (Login Google dan Gmail API)

### 2.1 Buat proyek
1. Buka https://console.cloud.google.com, buat proyek baru, misalnya `DompetSync`.

### 2.2 Aktifkan Gmail API
1. **APIs & Services > Library**, cari **Gmail API**, klik **Enable**.

### 2.3 OAuth consent screen
1. **APIs & Services > OAuth consent screen** (atau **Google Auth Platform**).
2. User type **External**, isi nama aplikasi dan email.
3. Pada **Data access / Scopes**, tambahkan scope `.../auth/gmail.readonly`.
4. Pada **Audience / Test users**, tambahkan email Gmail ketiga anggota kelompok dan akun yang dipakai saat demo. Selama status aplikasi **Testing**, hanya test user yang bisa login dan memberi izin Gmail.

### 2.4 Buat OAuth Client ID
Buat **dua** client di **APIs & Services > Credentials > Create credentials > OAuth client ID**.

**a. Web application**
- Nama bebas, misalnya `DompetSync Web`.
- Tidak perlu redirect URI untuk login native. Untuk berjaga-jaga, tambahkan `https://rsynicssgyrelhccsbel.supabase.co/auth/v1/callback`.
- Salin **Client ID** dan **Client Secret**. Client ID ini adalah `GOOGLE_WEB_CLIENT_ID`.

**b. Android** (buat satu untuk setiap laptop anggota)
- Package name: lihat `applicationId` di `android/app/build.gradle.kts`, contohnya `id.kelompok.dompet_sync`.
- SHA-1: jalankan perintah berikut di laptop masing-masing.

Windows (PowerShell):
```
keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

macOS atau Linux:
```
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

Salin nilai baris `SHA1:` ke form. APK release proyek ini ditandatangani dengan debug keystore, jadi SHA-1 yang sama juga berlaku untuk APK release yang dibuild di laptop tersebut.

## 3. Menjalankan aplikasi

```
flutter pub get
flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=xxxxxxxx.apps.googleusercontent.com
```

Supaya tidak mengetik ulang, buat file `dart_defines.json` (sudah masuk `.gitignore`):
```json
{ "GOOGLE_WEB_CLIENT_ID": "xxxxxxxx.apps.googleusercontent.com" }
```
lalu jalankan `flutter run --dart-define-from-file=dart_defines.json`.

Build APK release:
```
flutter build apk --release --dart-define-from-file=dart_defines.json
```

Login email dan semua fitur selain Google tetap berjalan walaupun `GOOGLE_WEB_CLIENT_ID` belum diisi.

## 4. Notifikasi (sekali setelah fase 3)
`flutter_local_notifications` membutuhkan core library desugaring. Jalankan sekali:
```
dart run tool/enable_desugaring.dart
```
Script ini menambahkan `isCoreLibraryDesugaringEnabled = true` dan dependency `desugar_jdk_libs` ke `android/app/build.gradle.kts`.

## 5. Ikon aplikasi (opsional)
```
dart run flutter_launcher_icons
```

## 6. Uji impor Gmail
1. Login di aplikasi, buka **Profil > Sinkronisasi Gmail BCA** atau kartu di beranda.
2. Ketuk **Hubungkan Gmail**, pilih akun yang menerima email myBCA, izinkan akses.
3. Transaksi 60 hari terakhir langsung muncul di tab Transaksi dengan ikon amplop kecil.
