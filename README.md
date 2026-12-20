# Muno

Muno adalah aplikasi pencatatan keuangan pribadi berbasis Flutter. Aplikasi ini membantu pengguna mencatat pemasukan, pengeluaran, dan transfer antar-dompet, serta memantau ringkasan keuangan dengan tampilan yang sederhana.

## Screenshot

> Simpan screenshot di folder `docs/screenshots/` lalu sesuaikan nama file di bawah ini.

| Login | Dashboard | Transaksi |
|---|---|---|
| ![Login](docs/screenshots/login.jpeg) | ![Dashboard](docs/screenshots/dashboard.jpeg) | ![Transaksi](docs/screenshots/transactions.jpeg) |

| Statistik | Dompet | Profil |
|---|---|---|
| ![Statistik](docs/screenshots/statistics.jpeg) | ![Dompet](docs/screenshots/wallet.jpeg) | ![Profil](docs/screenshots/profile.jpeg) |

## Fitur

- **Autentikasi**
  - Daftar dan masuk dengan email & password.
  - Verifikasi email melalui link (sekali pakai) setelah pendaftaran.
  - Masuk dengan Google.
  - Reset password melalui email.

- **Dashboard**
  - Sapaan pengguna dan ringkasan saldo.
  - Ringkasan pemasukan/pengeluaran berdasarkan periode.
  - Daftar dompet aktif.
  - Transaksi terbaru.

- **Transaksi**
  - Tambah, lihat, edit, dan hapus transaksi.
  - Jenis transaksi: pemasukan, pengeluaran, dan transfer antar-dompet.
  - Filter transaksi.

- **Dompet**
  - Kelola beberapa dompet (contoh: Bank, Cash, E-Wallet).
  - Saldo dihitung otomatis dari saldo awal dan transaksi.

- **Kategori**
  - Kategori pemasukan dan pengeluaran.
  - Kategori default tersedia dan bisa dikelola.

- **Statistik**
  - Ringkasan pemasukan/pengeluaran.
  - Visualisasi data transaksi.

- **Profil & Akun**
  - Kelola profil pengguna.
  - Ubah foto profil.
  - Pengaturan akun.

## Tech Stack

- **Flutter** (Dart)
- **Firebase Authentication** (email/password & Google Sign-In)
- **Cloud Firestore** (penyimpanan data)
- **Cloudinary** (upload foto profil)

## Struktur Project

```text
lib/
  src/
    app.dart
    core/          # tema, utilitas, widget umum, l10n
    features/      # fitur (auth, dashboard, transactions, wallets, dll.)
```

## Menjalankan Project

### Prasyarat
- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- Project Firebase yang sudah dikonfigurasi

### Instalasi & Menjalankan
```bash
flutter pub get
flutter run
```

### Build APK (Opsional)
```bash
# Debug
flutter build apk --debug

# Release
flutter build apk --release

# Release per ABI (ukuran lebih kecil)
flutter build apk --release --split-per-abi
```

## Konfigurasi Firebase

Project ini menggunakan Firebase. Untuk menjalankan dengan Firebase project sendiri:

1. Buat project di [Firebase Console](https://console.firebase.google.com/).
2. Aktifkan **Authentication**:
   - Email/Password
   - Google (jika ingin memakai Google Sign-In)
3. Buat **Cloud Firestore**.
4. Konfigurasikan app Flutter dengan FlutterFire / file konfigurasi platform:
   - Android: `android/app/google-services.json`
   - iOS: `ios/Runner/GoogleService-Info.plist`
   - Dart: `lib/firebase_options.dart`
5. (Opsional) Terapkan rules/indexes:
   - `firestore.rules`
   - `firestore.indexes.json`
   - `storage.rules`

## Catatan Keamanan

- Jangan commit file rahasia seperti keystore release (`*.jks` / `*.keystore`), `key.properties`, atau `.env`.
- File `android/local.properties` bersifat lokal (sudah di-ignore).

## Lisensi

Belum ditentukan.
