# TaskFlow — Profil

Flutter sudah diperbarui langsung. Endpoint backend ada di `payload/` dan harus dipasang ke project Laravel menggunakan terminal pengguna. Tidak ada migration baru: `users.profile_photo_path` sudah tersedia pada migration yang diperiksa.

## Pasang backend

```powershell
cd D:\Projects\taskflow
powershell -NoProfile -ExecutionPolicy Bypass -File .\backend-profile\Install-Profile.ps1
cd D:\Laragon\www\taskflow-api
php artisan route:clear
php artisan storage:link
```

Installer menyalin file baru dan menambahkan `require __DIR__.'/profile.php';` di akhir routes/api.php. Route asli dibackup dan file tujuan yang berbeda tidak ditimpa. Tidak menjalankan migration atau testing otomatis.

Pastikan `.env` Laravel mempunyai alamat yang dapat diakses browser:

```dotenv
APP_URL=http://127.0.0.1:8000
```

Setelah mengubahnya jalankan `php artisan config:clear`. Jangan duplikasi baris APP_URL. Foto disimpan di disk public dan diakses lewat /storage; gunakan foto yang memang ingin dijadikan foto profil publik. Tidak diperlukan API key baru.

## Flutter

```powershell
cd D:\Projects\taskflow
flutter pub get
flutter run -d chrome --web-port 5173 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api
```

Dependency baru `image_picker` dipakai untuk memilih foto. Lakukan restart aplikasi penuh setelah menambah plugin. Target utama integrasi ini adalah Chrome; izin pemilihan foto iOS dan macOS juga disediakan, tetapi build perangkat belum diverifikasi.

## Perilaku

- Profil menampilkan nama, email, foto, tanggal bergabung, dan tombol logout.
- GET profil gagal: tampilkan pesan dan Coba lagi; aksi edit dinonaktifkan sampai data berhasil dimuat. Logout tetap tersedia.
- Edit nama tidak meminta password. Mengubah email memerlukan password saat ini; email harus unik. Email verified_at direset jika email berubah. Tidak mengklaim adanya verifikasi email otomatis.
- Foto dipilih dari galeri/file, diperlihatkan pratinjau, kemudian diupload multipart. JPG/PNG/WebP saja, maksimal 2 MB dan dimensi 4096 x 4096. Nama file penyimpanan dibuat backend; tidak memakai nama file pengguna sebagai path.
- Ganti/hapus foto membersihkan foto lama milik pengguna setelah database berhasil disimpan.
- Password memerlukan password saat ini, minimal 8 karakter, konfirmasi cocok, serta berbeda dari password lama. Semua Sanctum token dan session database pengguna dicabut setelah berhasil; aplikasi kembali ke login.
- Perubahan nama/email ikut memperbarui state autentikasi agar sapaan aplikasi mengikuti data baru.
- Endpoint regular /user, login, register, dan fitur task tidak diganti.

## Endpoint dan pengujian mandiri

Gunakan header `Accept: application/json` dan `Authorization: Bearer <token>`.

| Method | URL | Body |
| --- | --- | --- |
| GET | /api/profile | Tidak ada |
| PUT | /api/profile | JSON name, email, current_password jika email berubah |
| POST | /api/profile/photo | form-data: photo dengan tipe File |
| DELETE | /api/profile/photo | Tidak ada |
| PUT | /api/profile/password | JSON current_password, password, password_confirmation |

Contoh edit profil:

```json
{"name":"Vincent Novanto","email":"vincent.demo@example.com","current_password":"password_saat_ini"}
```

Contoh ubah password:

```json
{"current_password":"password_saat_ini","password":"PasswordBaru!2026","password_confirmation":"PasswordBaru!2026"}
```

Cek bahwa nama berubah di halaman lain, email duplikat ditolak 422, password salah ditolak 422, file non-gambar ditolak, foto dapat dihapus, dan token lama mendapat 401 setelah ubah password. Gunakan akun demo. Tidak ada permintaan pengubahan data pengguna yang dijalankan oleh agent.

## Struktur kode

- `ProfileController`: mengambil pengguna dari Sanctum, transaksi update, verifikasi password, dan pembersihan file.
- `Requests/Profile/*`: validasi nama/email, password dan upload.
- `ProfileResource`: hanya field profil publik; tidak menyertakan hash password/token.
- `routes/profile.php`: route terproteksi dan throttle pada perubahan sensitif.
- `lib/features/profile/screens/profile_screen.dart`: layar, dialog edit/password, pratinjau foto dan state loading/error.
- `ApiClient.uploadPhoto`: upload multipart melalui Dio dengan bearer token dan penanganan error yang sama.
- Model `User` dan `AuthNotifier`: sinkronisasi perubahan profil dan pengakhiran sesi setelah ubah password.

Jika foto tidak tampil: pastikan storage:link berhasil, APP_URL benar, dan web server mengizinkan akses public/storage. Jika endpoint 404: pasang paket dan jalankan route:clear. Jika `image_picker` belum ditemukan: jalankan flutter pub get dari terminal pengguna.
