# Reservasi Tabebuya

Aplikasi Flutter untuk memesan meja dan menu di restoran Tabebuya.

- [Buka aplikasi Reservasi Tabebuya](https://agungsw678.github.io/reservasi-tabebuya/)
- [Lihat `lib/main.dart`](lib/main.dart), titik masuk aplikasi Flutter.
- [Lihat kode pada branch `main`](https://github.com/Lybes/reservasi_restauran/tree/main).

## Menjalankan aplikasi

1. Jalankan `flutter pub get` dari folder proyek.
2. Jalankan `flutter run -d chrome` untuk versi web lokal.

Alur reservasi memakai Firebase Authentication dan Cloud Firestore yang dikonfigurasi di `lib/firebase_options.dart`. API Node.js dan MySQL dipakai oleh integrasi lama, termasuk tautan bukti pembayaran lama yang masih mengarah ke server tersebut.

Admin mengisi ruangan, kapasitas, dan menu melalui panel pengelolaan. Pelanggan bisa membuat akun melalui tombol **Daftar**.

Simpan gambar QRIS resmi restoran sebagai `assets/images/qris.png` sebelum membuat build untuk pembayaran sungguhan. Foto bukti dikirim ke dokumen reservasi di Firestore (maksimal 700 KB). Gunakan aturan Firestore yang memberi pelanggan akses ke reservasinya sendiri dan memberi admin akses untuk memverifikasi bukti.
