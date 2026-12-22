# DompetSync

Aplikasi pencatat keuangan pribadi berbasis Flutter untuk tugas akhir **Pemrograman Mobile** (tema Utilitas dan UMKM, topik Pencatat Keuangan Pribadi).

Keunggulan utamanya adalah pencatatan otomatis. Setiap kali pengguna bertransaksi lewat myBCA (QRIS, transfer, virtual account), BCA mengirim email notifikasi ke Gmail. DompetSync membaca email itu, mengambil nominal, waktu, dan tujuan transaksi, lalu mencatatnya sebagai pengeluaran lengkap dengan kategori.

## Sasaran pengguna
Mahasiswa dan pekerja yang memakai myBCA untuk pembayaran harian dan ingin tahu ke mana uangnya pergi tanpa harus mencatat manual.

## Teknologi
| Kebutuhan | Pilihan |
|---|---|
| Framework | Flutter dan Dart |
| State management, routing, DI | GetX (controller, binding, route) |
| Backend REST API dan Auth | Supabase (PostgreSQL + Row Level Security) |
| Login | Email dan kata sandi, Google Sign-In |
| Penyimpanan lokal | SharedPreferences (preferensi dan sesi) |

## Struktur folder
```
lib/
  main.dart
  app/
    core/        konfigurasi, tema, utilitas, widget umum
    data/
      services/  akses Supabase, Google, penyimpanan lokal
    modules/     satu folder per fitur
      <fitur>/
        bindings/     registrasi dependency (GetX Bindings)
        controllers/  logika dan state halaman
        views/        tampilan (widget) saja
    routes/      daftar route aplikasi
supabase/migrations/  skema database
docs/                 panduan setup
```
Logika bisnis ada di `controllers` dan `services`. Folder `views` hanya berisi widget tampilan.

## Cara menjalankan
1. Install Flutter 3.32 atau lebih baru.
2. Ikuti `docs/SETUP.md` untuk membuat tabel Supabase dan konfigurasi Google.
3. Jalankan:
   ```
   flutter pub get
   flutter run --dart-define-from-file=dart_defines.json
   ```
4. Build APK release:
   ```
   flutter build apk --release --dart-define-from-file=dart_defines.json
   ```
   Hasilnya ada di `build/app/outputs/flutter-apk/app-release.apk`.

## Anggota dan pembagian kerja
| Fase | Anggota | Cakupan |
|---|---|---|
| 1 | Dimas Panca Pamungkas | Fondasi proyek, tema, routing GetX, autentikasi, profil, skema database |
| 2 | Bastian | Transaksi dan kategori (CRUD), SQLite offline, sinkronisasi, ekspor CSV |
| 3 | Zikri | Impor otomatis email BCA dari Gmail, dashboard dan statistik, notifikasi |

## Progres
- [x] Fase 1: fondasi, autentikasi, profil
- [ ] Fase 2: transaksi dan kategori
- [ ] Fase 3: impor Gmail BCA, visualisasi, notifikasi
