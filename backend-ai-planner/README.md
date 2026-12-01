# TaskFlow AI Smart Planner — paket implementasi

Kode disiapkan untuk Laravel yang diperiksa di `D:\Laragon\www\taskflow-api` dan Flutter di `D:\Projects\taskflow`. Pengujian, migration, dan permintaan ke Groq **belum dijalankan**, sesuai permintaan. Flutter telah diedit langsung; backend harus dipasang dengan skrip di bawah karena folder Laragon tidak writable dari sesi pengerjaan.

## Pemasangan dan konfigurasi (Phase 1–2)

1. Buat API key di https://console.groq.com/keys menggunakan akunmu. Jangan kirim key dalam chat atau menaruhnya di Flutter.
2. Jalankan dari PowerShell milikmu:

```powershell
cd D:\Projects\taskflow
powershell -NoProfile -ExecutionPolicy Bypass -File .\backend-ai-planner\Install-Planner.ps1
```

Skrip hanya menyalin file baru dan menambahkan baris di akhir `routes/api.php`:

```php
require __DIR__.'/ai_planner.php';
```

Skrip menyimpan backup route, dapat dijalankan ulang dengan payload sama, dan berhenti jika menemukan file tujuan dengan isi berbeda. Tidak menimpa konfigurasi services atau controller reguler. Seluruh isi file backend tersedia utuh di `payload/`.

3. Edit `.env` **Laravel**, bukan Flutter. Tambahkan atau perbarui nilai yang sudah ada; jangan buat variabel duplikat:

```dotenv
GROQ_API_KEY=isi_key_dari_console_groq
GROQ_MODEL=openai/gpt-oss-20b
```

Model tersebut mendukung strict JSON schema menurut dokumentasi resmi: https://console.groq.com/docs/structured-outputs . Konfigurasi planner terpisah di `config/ai_planner.php`, tetapi memakai variabel Groq yang sudah digunakan fitur kategorisasi. Jangan mengganti model kategorisasi secara tidak sengaja jika sebelumnya berbeda. Kuota mengikuti akun Groq; tidak ada janji layanan gratis tanpa batas.

4. Pemeriksaan sumber migration dan metadata MySQL menunjukkan `schedules` sudah tersedia dan belum ada tabel AI. Migration baru memeriksa kolom tabel aktual **sebelum** membuat tabel dan berhenti bila tidak sesuai. Jalankan:

```powershell
cd D:\Laragon\www\taskflow-api
php artisan config:clear
php artisan migrate --path=database/migrations/2026_11_23_120000_create_ai_planner_tables.php
php artisan route:clear
```

Tidak perlu migrate:fresh, menghapus data, menginstal ulang Sanctum, atau membuat schedules baru. Laravel HTTP Client sudah tersedia. Jalankan server jika belum aktif:

```powershell
php artisan serve --host=127.0.0.1 --port=8000
```

## Struktur dan fungsi file (Phase 3–6)

| File dalam payload | Fungsi |
| --- | --- |
| `config/ai_planner.php` | Secret via env, model, timeout 30 detik, batas 14 hari/80 item/200 jadwal konteks. |
| `database/migrations/2026_11_23_120000_create_ai_planner_tables.php` | Membuat `ai_plans` dan `ai_plan_items`, foreign key dan indeks. |
| `app/Models/AiPlan.php` | Relasi pemilik dan item, cast preferences JSON dan tanggal. |
| `app/Models/AiPlanItem.php` | Data rekomendasi dan relasi opsional ke schedule hasil persetujuan. |
| `app/Http/Requests/AI/GeneratePlanRequest.php` | Validasi instruksi, tanggal, timezone, preferensi. |
| `app/Http/Requests/AI/UpdatePlanItemRequest.php` | Validasi penggantian item dan ownership plan/item. |
| `app/Services/AI/GroqPlannerService.php` | HTTP ke endpoint resmi Groq, strict JSON schema, parsing dan error terkontrol. |
| `app/Services/AI/PlannerValidator.php` | Validasi jam aktif, rentang tanggal, start < end, overlap dan jeda. |
| `app/Http/Controllers/Api/AiPlannerController.php` | Endpoint generate/list/show/edit/delete/approve, transaksi dan status. |
| `app/Http/Resources/AiPlanResource.php` | JSON konsisten, waktu output ISO UTC, items dan schedule_id. |
| `app/Exceptions/PlannerException.php` | Error domain dengan status HTTP dan errors. |
| `app/Http/Middleware/PlannerErrors.php` | Envelope kesalahan planner tanpa membocorkan stack trace ke client. |
| `app/Http/Middleware/ThrottlePlannerGeneration.php` | Rate limit generate per user dengan JSON 429 dan Retry-After, terpisah dari endpoint reguler. |
| `app/Http/Middleware/SerializeScheduleWrites.php` | Serialisasi penulisan jadwal per user agar approval tidak balapan dengan CRUD manual. |
| `routes/ai_planner.php` | Endpoint baru, auth Sanctum, batas generate 3/menit; menambahkan middleware lock ke route penulisan schedules yang sudah ada. |

`ai_plans` menambah timezone dan approved_at supaya batas tanggal lokal dan status persetujuan jelas. `ai_plan_items.schedule_id` menghubungkan hasil persetujuan ke jadwal nyata tanpa menambah kolom schedules. Priority/activity_type tetap disimpan di item karena tabel schedules tidak memiliki kolom tersebut. Task dan reminder jadwal hasil AI bernilai null; bisa diubah melalui fitur Schedule yang sudah ada.

Alur generate: input tervalidasi → ambil waktu jadwal aktif milik user → kirim konteks ke Groq → periksa JSON/semua waktu → transaksi penyimpanan draft. Tidak ada jadwal aktif yang dibuat pada tahap ini. Respons AI tidak valid atau tidak feasible menghasilkan error; tidak disimpan sebagai draft palsu. Tidak ada retry Groq otomatis agar tidak menghabiskan kuota berulang.

Alur approve: lock row user → lock plan milik user → ambil item → validasi ulang terhadap schedules saat ini → insert seluruh schedules + isi schedule_id → status approved dalam transaksi yang sama. Jika gagal, semuanya rollback. Approve plan approved mengembalikan plan yang sama tanpa insert ulang. Mengedit/menghapus item plan approved ditolak 409.

Penguncian row user juga membungkus POST/PUT/DELETE jadwal manual. Ini perubahan integrasi minimum pada middleware, bukan perubahan controller/validasi/kontrak API reguler. Semua penulisan jadwal harus lewat HTTP route tersebut atau mekanisme lock yang sama untuk jaminan konkurensi. Penulisan langsung lewat SQL atau job lain tidak tercakup. API jadwal manual tetap memiliki perilaku aslinya: tidak ditambahkan aturan baru untuk melarang overlap manual di kemudian hari.

Hapus plan akan menghapus itemnya, tetapi **tidak** menghapus schedules yang sudah dibuat. Hapus schedule manual membuat item.schedule_id null. Approve ulang tetap tidak membuat ulang jadwal yang sudah dihapus. Status rejected dicadangkan dalam schema; endpoint yang diminta memakai DELETE untuk membuang rencana, bukan transisi rejected.

## Kontrak API dan waktu

Semua request memakai `Accept: application/json`, `Content-Type: application/json`, dan `Authorization: Bearer <token-login>`. Prefix `/api`.

| Metode | URL | Isi |
| --- | --- | --- |
| POST | `/ai/plans/generate` | Input di bawah; 201 draft. |
| GET | `/ai/plans?page=1&per_page=15` | Daftar user, data + meta. |
| GET | `/ai/plans/{id}` | Detail termasuk items. |
| PUT | `/ai/plans/{id}/items/{itemId}` | Semua field item (full replacement). |
| DELETE | `/ai/plans/{id}/items/{itemId}` | Hapus item draft. |
| POST | `/ai/plans/{id}/approve` | Tanpa body; 200 approved, idempotent. |
| DELETE | `/ai/plans/{id}` | Hapus rencana, jadwal aktif tetap ada. |

Input generate:

```json
{
  "prompt": "Susun belajar pemrograman 2 jam setiap hari, olahraga 30 menit tiga kali seminggu, dan proyek prioritas tinggi 1 jam pada malam hari sebelum deadline Jumat.",
  "start_date": "2026-11-23",
  "end_date": "2026-11-29",
  "timezone": "Asia/Jakarta",
  "preferences": {
    "day_start": "07:00",
    "day_end": "22:00",
    "break_minutes": 15,
    "default_duration_minutes": 60,
    "notes": "Utamakan proyek pada malam hari."
  }
}
```

Rentang tanggal inklusif **dalam timezone rencana**. Database dan item input PUT menggunakan UTC `YYYY-MM-DD HH:mm:ss`. Output memakai ISO UTC (`Z`). WIB = UTC+7. Jam aktif harian harus berada di hari yang sama; kegiatan lintas tengah malam tidak didukung pada versi ini. Jeda minimum berlaku antar-item dan terhadap jadwal aktif, bukan hanya overlap. Dengan jeda 0, aktivitas boleh berakhir tepat saat aktivitas berikutnya dimulai.

Input edit item (contoh 19:00–20:00 WIB):

```json
{
  "title": "Mengerjakan proyek",
  "description": "Selesaikan modul laporan",
  "activity_type": "proyek",
  "priority": "high",
  "start_datetime": "2026-11-23 12:00:00",
  "end_datetime": "2026-11-23 13:00:00"
}
```

Gunakan tanggal yang sesuai rencana. `default_duration_minutes` merupakan durasi fallback untuk model, bukan durasi wajib semua aktivitas. Instruksi bebas mengenai frekuensi/durasi/deadline dipahami model; server memvalidasi struktur dan batas waktu eksplisit, **tidak dapat menjamin seluruh makna bahasa alami terpenuhi**. Review pengguna tetap diperlukan.

## Pengujian mandiri Postman (Phase 7 — belum dijalankan)

Import `TaskFlow-AI-Planner.postman_collection.json`. Isi variable `token`, sesuaikan tanggal, jalankan generate, lalu salin `data.id` ke `plan_id` dan `data.items[0].id` ke `item_id`. Tidak ada test script otomatis atau API key di collection.

1. Generate → 201, status draft; GET schedules tidak bertambah.
2. List/detail → hanya plan user yang login.
3. Edit item valid → 200; waktu terbalik, di luar rentang, atau overlap → 422.
4. Hapus item → 200; semua item dihapus lalu approve → 422.
5. Buat jadwal manual yang berbenturan sesudah draft dibuat, lalu approve → 422; tidak ada penyimpanan sebagian. Ubah/hapus item yang bentrok sebelum mencoba lagi.
6. Approve valid → 200; schedules berisi seluruh item. Ulang approve → jumlah schedules tidak bertambah.
7. Pakai token akun kedua untuk show/edit/delete/approve plan akun pertama → 404.
8. Tanpa token → 401; batas generate → 429.
9. Groq key kosong → 503; key/model/provider bermasalah → error 502/503 terkontrol. Tidak ada draft/schedule palsu.
10. Hapus plan approved → schedules tetap ada. Uji permintaan approve bersamaan bila ingin memeriksa idempotensi transaksi.

Status utama: 200 berhasil, 201 draft dibuat, 401 tanpa auth, 404 bukan milik user/tidak ada, 409 plan bukan draft, 422 input/jadwal tidak valid, 429 limit aplikasi, 502 keluaran/provider gagal, 503 layanan tidak tersedia/kuota provider.

## Flutter (Phase 8)

File baru `lib/features/ai_planner/screens/ai_planner_screen.dart` berisi provider list/detail, layar riwayat, form generate, dan review/edit/delete/approve. Route `/ai-planner` beserta subroute dilindungi auth guard di `app_router.dart`. Tombol **AI Smart Planner** tersedia di tab **Schedule**. Sesudah approve, provider jadwal dan dashboard di-refresh.

```powershell
cd D:\Projects\taskflow
flutter pub get
flutter run -d chrome --web-hostname localhost --web-port 5173 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api
```

Masuk dengan akun Laravel → Schedule → AI Smart Planner → Buat rencana → tinjau draft → Setujui. Key Groq tidak diperlukan di Flutter. Waktu kartu detail mengikuti timezone perangkat; form edit secara eksplisit memakai UTC. Session token Flutter saat ini berada di memori; refresh browser perlu login ulang. Error validasi ditampilkan di halaman dan draft tetap bisa dibuka kembali.

## Troubleshooting

- Route 404: pastikan installer selesai, include berada di akhir routes/api.php, jalankan route:clear.
- Table not found: jalankan migration khusus AI sesudah konfigurasi database benar. Jangan migrate:fresh.
- Migration berhenti karena tabel AI sudah ada: periksa struktur aktual, jangan menghapus tabel untuk memaksa instalasi.
- 503 Groq belum dikonfigurasi: isi .env backend lalu config:clear. Jangan menyimpan key di repositori.
- 422 hasil AI bentrok: kurangi aktivitas/perluas jam aktif/perpendek rentang; tidak ada jadwal parsial yang disimpan.
- Draft lama bentrok setelah jadwal manual berubah: hapus atau edit item konflik; approval selalu memakai kondisi terbaru. Edit memvalidasi seluruh draft, sehingga jika banyak item lama bentrok kamu dapat menghapus item konflik terlebih dahulu.
- Timeout browser: periksa backend/network. Generate yang selesai di server mungkin sudah ada di riwayat; buka daftar sebelum mencoba lagi.
- Flutter SDK lockfile access denied pada lingkungan agent: jalankan Flutter dari terminal pengguna. Belum ada klaim build atau pengujian berhasil untuk implementasi ini.

Dokumentasi ini dan seluruh kode lengkap disediakan agar setiap phase bisa ditinjau; tidak ada fase testing yang dinyatakan lulus.
