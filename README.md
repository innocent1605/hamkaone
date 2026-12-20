# HamkaOne (Flutter)

Aplikasi kasir dan manajemen stok konter HP HAMKA SIGNAL, Ciporang. Dibangun dari
`PRD.md`, `flow.md`, `arsitektur.md`, `style.md`, dan mockup `HamkaOne_App (1).html`.
Satu kode untuk tiga role (Owner, Admin / Kasir, Staf) dan tiga platform (Android, iOS, Desktop).

## Cara menjalankan

Folder ini hanya berisi `lib/`, `test/`, dan `pubspec.yaml`. Folder platform dibuat Flutter:

```bash
flutter create --platforms=android,ios,windows,macos,linux --project-name hamkaone hamkaone_app
cd hamkaone_app
# salin lib/, test/, dan pubspec.yaml dari zip ini ke sini (timpa yang ada)
rm test/widget_test.dart
flutter pub get
flutter test
flutter run
```

Konfigurasi Android (arsitektur.md bagian 1):

- `android/gradle.properties`: `org.gradle.jvmargs=-Xmx2048m`
- `android/app/build.gradle(.kts)`: `compileSdk = 36` dan `targetSdk = 36`
- macOS (untuk simpan file lewat File Picker): tambahkan `com.apple.security.files.user-selected.read-write`
  di `macos/Runner/DebugProfile.entitlements` dan `Release.entitlements`.

Jika `flutter pub get` melaporkan konflik versi paket, jalankan `flutter pub upgrade --major-versions`.

## Login demo

| Role | PIN |
| :--- | :--- |
| Owner | 1234 |
| Admin / Kasir | 1234 |
| Staf | 4821 (Rina), 135790 (Dimas). Sari (2468) nonaktif |

PIN Staf dipakai untuk mengenali akunnya, jadi Admin tidak bisa memberi dua staf PIN yang sama.

## Struktur

Mengikuti `arsitektur.md` (feature-first):

```text
lib/
├── main.dart
├── core/
│   ├── constants/   role, daftar pilihan, metode bayar
│   ├── theme/       ThemeData terang/gelap dari token style.md, ThemeController (shared_preferences)
│   ├── utils/       format Rupiah/tanggal, kalkulator cicilan
│   ├── services/    AppStore (data + aturan stok), ExportService (PDF/Excel)
│   └── widgets/     komponen neumorphism bersama
├── models/          Device, Accessory, Transaction, StockLog, StaffAccount
└── features/        auth, shell, home, catalog, calculator, transaction, report, settings
```

## Catatan keputusan

- **Penyimpanan**: seluruh data disimpan sebagai JSON di penyimpanan lokal perangkat lewat
  `AppStore`, tanpa paket database tambahan, sehingga jalan identik di semua platform.
  Mengganti ke SQLite/Drift cukup dengan mengubah `AppStore` (`_load`, `_save`, dan method CRUD);
  halaman tidak perlu diubah.
- **Stok tidak boleh minus**: `AppStore.sell` memeriksa stok dulu, baru menguranginya, dalam satu
  langkah tanpa jeda.
- **Belum ada sinkronisasi antar perangkat** (PRD 5.3 "real-time sync"). Itu butuh server
  (misalnya Firebase atau Supabase), di luar cakupan penyimpanan lokal.
- **Bunga cicilan** memakai rumus flat per bulan: `(harga - DP) x (1 + bunga% x tenor) / tenor`.
  Nilai awal 2,6% dan hanya Admin yang bisa mengubahnya (Pengaturan Bunga).
- **Unit tersedia** di Beranda dihitung dari total stok Device (bukan aksesoris).
- **Mode gelap**: Flutter tidak punya inner shadow bawaan, jadi efek "tekan" (inset) memakai gradien.
- Data awal berasal dari mockup; tanggalnya dihitung relatif terhadap hari pertama aplikasi dibuka.
