```markdown
# HamkaOne (Flutter)

Aplikasi kasir dan manajemen stok konter HP berbasis Flutter. Mendukung satu basis kode untuk tiga role (Owner, Admin / Kasir, Staf) dan lintas platform (Android, iOS, Desktop).

## Cara menjalankan

```bash
flutter pub get
flutter test
flutter run

```

Konfigurasi platform:

* `android/gradle.properties`: `org.gradle.jvmargs=-Xmx2048m`
* `android/app/build.gradle(.kts)`: `compileSdk = 36` dan `targetSdk = 36`
* macOS (untuk simpan file lewat File Picker): tambahkan `com.apple.security.files.user-selected.read-write` di `macos/Runner/DebugProfile.entitlements` dan `Release.entitlements`.

Jika `flutter pub get` melaporkan konflik versi paket, jalankan `flutter pub upgrade --major-versions`.

## Struktur

Menggunakan pendekatan *feature-first*:

```text
lib/
├── main.dart
├── core/
│   ├── constants/   role, daftar pilihan, metode bayar
│   ├── theme/       ThemeData terang/gelap, ThemeController (shared_preferences)
│   ├── utils/       format Rupiah/tanggal, kalkulator cicilan
│   ├── services/    AppStore (data + aturan stok), ExportService (PDF/Excel)
│   └── widgets/     komponen neumorphism bersama
├── models/          Device, Accessory, Transaction, StockLog, StaffAccount
└── features/        auth, shell, home, catalog, calculator, transaction, report, settings

```

## Catatan keputusan

* **Penyimpanan**: seluruh data disimpan sebagai JSON di penyimpanan lokal perangkat lewat `AppStore`, tanpa paket database tambahan, sehingga jalan identik di semua platform. Mengganti ke SQLite/Drift cukup dengan mengubah `AppStore` (`_load`, `_save`, dan method CRUD); halaman tidak perlu diubah.
* **Stok tidak boleh minus**: `AppStore.sell` memeriksa stok dulu, baru menguranginya, dalam satu langkah tanpa jeda.
* **Belum ada sinkronisasi antar perangkat**: membutuhkan server (misalnya Firebase atau Supabase), di luar cakupan penyimpanan lokal.
* **Bunga cicilan**: memakai rumus flat per bulan `(harga - DP) x (1 + bunga% x tenor) / tenor`, dan hanya Admin yang bisa mengubah nilainya lewat menu Pengaturan Bunga.
* **Unit tersedia**: di Beranda dihitung dari total stok Device (bukan aksesoris).
* **Mode gelap**: Flutter tidak punya inner shadow bawaan, jadi efek "tekan" (inset) memakai gradien.

```

```
