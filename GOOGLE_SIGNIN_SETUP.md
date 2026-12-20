# Panduan Mengaktifkan Login dengan Google

Kode aplikasi **sudah siap** (tombol "Lanjutkan dengan Google" di halaman login
memanggil `AuthRepository.signInWithGoogle()`). Yang tersisa hanya konfigurasi di
Firebase/Google Cloud. Project Firebase: **muno-036**.

Alur di kode:

- **Web** → `FirebaseAuth.signInWithPopup(GoogleAuthProvider())`
  (tidak perlu client ID di kode; Firebase yang mengurus).
- **Android/iOS** → plugin `google_sign_in` + `signInWithCredential(idToken)`
  (butuh *Web client ID* di `AppConstants.googleServerClientId`).

---

## 1. Aktifkan provider Google di Firebase (wajib, semua platform)

1. Buka https://console.firebase.google.com/ dan pilih project **muno-036**.
2. Menu kiri → **Build → Authentication**.
3. Tab **Sign-in method** → klik **Google**.
4. Geser **Enable** ke aktif.
5. Isi **Project support email** (pilih emailmu).
6. Klik **Save**.

Setelah ini, tombol Google di halaman login akan berfungsi di **web**
(`http://localhost:8090`).

## 2. Pastikan `localhost` diizinkan (web)

1. **Authentication → Settings → Authorized domains**.
2. `localhost` sudah ada secara default. Kalau belum, klik **Add domain** →
   tambahkan `localhost`.
3. Nanti saat online, tambahkan juga domain produksimu (mis. `muno.web.app`).

> Selesai untuk uji coba di Chrome. Jalankan `flutter run -d chrome` atau buka
> build web di `http://localhost:8090`, lalu klik **Lanjutkan dengan Google**.

---

## 3. Setup Android (untuk APK)

Google perlu memverifikasi aplikasi Android lewat **SHA-1** dan **Web client ID**.

### 3a. Ambil SHA-1 debug

```bash
# dari folder muno/, di macOS:
keytool -list -v \
  -alias androiddebugkey \
  -keystore ~/.android/debug.keystore \
  -storepass android -keypass android
```

Salin baris **SHA1** (format `AA:BB:CC:...`).

### 3b. Daftarkan SHA-1 di Firebase

1. Firebase Console → **Project settings** (ikon gerigi) → tab **General**.
2. Di bagian **Your apps**, pilih app Android
   (`com.example.muno`, appId `1:565421411001:android:4022bde9911fd708a92968`).
3. Klik **Add fingerprint** → tempel SHA-1 tadi → **Save**.
4. Unduh ulang **`google-services.json`** → timpa
   `muno/android/app/google-services.json`.
5. (Produksi) Ulangi untuk SHA-1 rilis:
   `keytool -list -v -keystore <keystore-rilis>.jks -alias <alias>`.

### 3c. Ambil Web client ID & pasang di kode

1. Firebase Console → **Authentication → Sign-in method → Google**.
2. Bagian **Web SDK configuration** → salin **Web client ID**
   (format `xxxxx.apps.googleusercontent.com`).
3. Buka `muno/lib/src/core/utils/formatters.dart`, isi:
   ```dart
   static const String googleServerClientId = 'XXXX.apps.googleusercontent.com';
   ```
4. Rebuild APK.

> Kalau **Web SDK configuration** belum muncul, buka
> https://console.cloud.google.com/apis/credentials → project `muno-036`,
> cari **OAuth 2.0 Client ID** bertipe *Web application* (dibuat otomatis oleh
> Firebase). Client ID itu yang dipakai.

---

## 4. Setup iOS (opsional)

1. Firebase Console → **Project settings → General → Your apps** → app iOS → daftarkan
   **Bundle ID**.
2. Unduh `GoogleService-Info.plist` → taruh di `muno/ios/Runner/`.
3. Di `GoogleService-Info.plist`, salin `CLIENT_ID` (iOS client) dan
   `REVERSED_CLIENT_ID`.
4. Buka `muno/ios/Runner/Info.plist`, tambahkan URL scheme `REVERSED_CLIENT_ID`.
5. Untuk idToken, Android/iOS sama-sama memakai Web client ID di
   `AppConstants.googleServerClientId`.

---

## Troubleshooting

| Gejala | Penyebab / solusi |
| --- | --- |
| `operation-not-allowed` | Provider Google belum di-**Enable** (langkah 1). |
| `unauthorized-domain` | Domain belum ada di **Authorized domains** (langkah 2). |
| `popup-closed-by-user` | Normal, user menutup popup — aplikasi menanganinya diam-diam. |
| Android: `ApiException: 10` | SHA-1 belum/ salah didaftarkan (langkah 3b), atau `google-services.json` belum diperbarui. |
| Android: idToken null | `googleServerClientId` belum diisi (langkah 3c). |
| Web: `missing-client-id` | Provider Google belum diaktifkan sehingga Web client ID belum dibuat. |

## Catatan implementasi

- Web memakai **popup**, jadi tidak butuh `serverClientId`.
- Android/iOS memakai plugin `google_sign_in` (v7).
- Saat tombol Google ditekan dan popup dibatalkan, tidak ada pesan error
  (`AuthException.cancelled == true`).
- "Ingat Saya" mengatur persistensi sesi web (`LOCAL` vs `SESSION`).
