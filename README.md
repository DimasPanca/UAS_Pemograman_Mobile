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
| Penyimpanan lokal | SQLite (data offline) dan SharedPreferences (preferensi dan sesi) |
| Ekspor | CSV yang bisa dibuka di Excel atau Google Sheets |

## Struktur folder
```
lib/
  main.dart
  app/
    core/        konfigurasi, tema, utilitas, widget umum
    data/
      models/        model data (kategori, transaksi)
      repositories/  sumber data offline-first (SQLite + Supabase)
      services/      akses Supabase, Google, penyimpanan lokal, sinkronisasi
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
- [x] Fase 2: transaksi dan kategori

## Fitur yang sudah ada
- Login email dan Google, sesi tetap tersimpan setelah aplikasi ditutup
- CRUD transaksi lengkap (tambah, lihat detail, ubah, hapus)
- CRUD kategori dengan pilihan ikon dan warna, kategori bawaan otomatis dibuat
- Filter transaksi per bulan, jenis, dan pencarian
- Offline-first: data tersimpan di SQLite, perubahan saat offline dikirim ulang otomatis
- Ekspor transaksi ke CSV lalu bagikan
- [ ] Fase 3: impor Gmail BCA, visualisasi, notifikasi
