# Reservasi Tabebuya

Aplikasi Flutter untuk memesan meja dan menu di restoran Tabebuya.

## Menjalankan aplikasi

1. Aktifkan MySQL dan atur `DB_HOST`, `DB_USER`, `DB_PASSWORD`, serta `DB_NAME` di `.env`.
2. Jalankan `npm install` dan `node db_setup.js` untuk menyiapkan tabel. Untuk membuat admin pertama, isi `ADMIN_EMAIL` dan `ADMIN_PASSWORD` sebelum menjalankan setup.
3. Jalankan `npm start` untuk memulai API.
4. Dari terminal lain, jalankan `flutter pub get` dan `flutter run`.

Admin mengisi ruangan, kapasitas, tarif, dan menu melalui panel pengelolaan. Pelanggan bisa membuat akun melalui tombol **Daftar**.
