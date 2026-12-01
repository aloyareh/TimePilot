# TimePilot

> **Navigate Your Time.** — Aplikasi manajemen tugas, alarm bertantangan, pelacak jam kerja, dan asisten produktivitas untuk freelancer lintas zona waktu.

Proyek mata kuliah **Pemrograman Aplikasi Mobile** — Sistem Informasi, UPN "Veteran" Yogyakarta.

---

## Ringkasan Aplikasi

**TimePilot** membantu freelancer dan pekerja remote mengelola jadwal klien di berbagai zona waktu agar tidak telat meeting, mencatat durasi kerja secara akurat, menghitung pendapatan dalam berbagai mata uang, serta menjaga integritas riwayat sesi kerja.

---

## Fitur Utama

### 1. Autentikasi & Keamanan (`features/auth/`)
- **Registrasi & Login:** Autentikasi custom melalui RPC Supabase (password di-hash di database PostgreSQL) dengan penyimpanan token terenkripsi menggunakan `flutter_secure_storage`.
- **Login & Kunci Biometrik:** Dukungan sidik jari/wajah (`local_auth`) untuk login cepat dan mengunci halaman **Pendapatan**.
- **Mode Offline-First:** Sesi dan data lokal tetap dapat diakses saat perangkat tidak terhubung ke internet.

### 2. User Persona & Manajemen Klien (`features/profile/`)
- **Onboarding Persona:** Pengaturan peran/pekerjaan dan zona waktu rumah (`WIB`, `WITA`, `WIT`, `London`).
- **Daftar Klien:** Kelola nama klien, zona waktu klien, tarif per jam, dan mata uang (`IDR`, `USD`, `GBP`, `EUR`) lengkap dengan pratinjau konversi waktu dan kurs ke IDR.
- **Foto Profil & Suara Alarm:** Unggah/crop foto profil (`image_picker`, `image_cropper`) dan impor suara alarm khusus dari perangkat.

### 3. Manajemen Tugas & Multi-Timezone (`features/tasks/`)
- **Dashboard Ringkas:** Menampilkan statistik tugas selesai, total keterlambatan, total waktu kerja, dan kurs `1 USD` terkini.
- **Konversi Zona Waktu Otomatis:** Deadline dijadwalkan dalam waktu klien dan ditampilkan berdampingan dengan waktu lokal pengguna (termasuk deteksi otomatis `GMT`/`BST` untuk London).
- **Pencarian, Filter & Urutkan:** Cari berdasarkan judul/klien serta filter berdasarkan status (`Belum`, `Berjalan`, `Selesai`), klien, mata uang, dan urutan waktu.

### 4. Alarm & Mini-Challenges (`core/notifications/`, `features/challenges/`)
- **Alarm Tepat Waktu:** Penjadwalan notifikasi alarm (`flutter_local_notifications` + `timezone`) yang berbunyi berulang dan langsung membuka halaman sesi tugas saat diketuk.
- **4 Tantangan Anti-Ngantuk:** Tombol *Start Work Session* terkunci sampai pengguna menyelesaikan tantangan acak untuk mematikan alarm:
  - **Shake to Wake** (sensor accelerometer via `sensors_plus`)
  - **Balance Challenge** (sensor accelerometer & gyroscope)
  - **Soal Matematika** (kuis perkalian beruntun)
  - **Puzzle Gambar** (sliding puzzle 3×3)

### 5. Sesi Kerja & Pendapatan (`features/session/`, `features/earnings/`)
- **Timer Sesi Kerja:** Menghitung durasi kerja real-time dan menit keterlambatan otomatis terhadap deadline.
- **Perhitungan Pendapatan Bersih:** Menghitung pendapatan kotor, denda keterlambatan, dan pendapatan bersih per klien dengan konversi ke IDR via HTTP API (`open.er-api.com`) yang di-cache di Hive.

### 6. LBS Tempat Kerja & Asisten AI (`features/cafes/`, `features/chat/`)
- **Tempat Kerja Terdekat (LBS):** Mengambil koordinat GPS (`geolocator`), menampilkan peta interaktif OpenStreetMap (`flutter_map`), mencari kafe/coworking terdekat via Overpass API & Nominatim, disertai ringkasan saran dari Gemini AI serta tombol buka rute di Google Maps.
- **Asisten AI (Chatbot):** Tanya jawab seputar manajemen waktu, penentuan tarif, dan kerja lintas zona waktu menggunakan Gemini REST API dengan konteks profil pengguna.

### 7. Verifikasi Blockchain & Sinkronisasi (`features/blockchain/`, `features/sync/`)
- **Log Jam Kerja Berantai:** Setiap sesi kerja yang selesai dicatat sebagai blok berantai (hash SHA-256) dan dapat dijangkarkan ke testnet **Ethereum Sepolia** melalui Edge Function Supabase (`anchor-chain`).
- **Sinkronisasi Otomatis:** Data lokal di Hive disinkronkan secara berkala (last-write-wins) ke Supabase saat online.

### 8. Kesan & Pesan (`features/feedback/`)
- Halaman komunitas untuk mengirim, mengubah, dan menghapus kesan & pesan antar pengguna lengkap dengan thumbnail foto penulis.

---

## Arsitektur & Teknologi

Aplikasi menerapkan arsitektur **Local-First, Feature-Based** dengan **Riverpod** sebagai state management dan dependency injection.

### Stack Teknologi
| Komponen | Teknologi / Package |
| :--- | :--- |
| **Framework** | Flutter (Dart SDK `^3.13.2`) |
| **State Management** | `flutter_riverpod` |
| **Penyimpanan Lokal** | `hive_ce`, `hive_ce_flutter`, `flutter_secure_storage`, `path_provider` |
| **Backend & Database** | `supabase_flutter` (PostgreSQL RPC & Edge Functions) |
| **HTTP & API Eksternal** | `http` (Kurs `open.er-api.com`, Overpass & Nominatim OSM, Gemini API) |
| **Notifikasi & Zona Waktu** | `flutter_local_notifications`, `flutter_timezone`, `timezone` |
| **LBS & Peta** | `geolocator`, `flutter_map`, `latlong2`, `url_launcher` |
| **Sensor & Keamanan** | `sensors_plus`, `local_auth`, `crypto` |
| **Media** | `image_picker`, `image_cropper`, `image` |

### Struktur Folder (`lib/`)
```text
lib/
├── core/                  # Tema, env, navigasi global, notifikasi, kurs, waktu, biometrik
│   ├── currency/          # Layanan kurs mata uang + cache Hive
│   ├── image/             # Kompresi thumbnail avatar
│   ├── navigation/        # MainShell (Bottom Navigation 4 tab)
│   ├── notifications/     # NotificationService & custom alarm sound
│   ├── theme/             # AppColors, AppSpacing, AppRadius, AppTheme
│   └── time/              # TimeService (konversi zona waktu dual-time)
├── data/
│   ├── local/             # Konfigurasi HiveBoxes & model Hive + TypeAdapters
│   ├── models/            # Model AppUser
│   ├── remote/            # Klien remote Supabase (persona, photo, session_storage, SQL schema)
│   └── repositories/      # Repository Auth, Client, Feedback, Profile, Task, WorkSession
├── features/
│   ├── auth/              # Login, register, AuthGate, biometrik
│   ├── blockchain/        # Chain lokal, verifikasi & anchor Ethereum Sepolia
│   ├── cafes/             # LBS GPS, peta OpenStreetMap, Overpass/Nominatim, saran AI
│   ├── challenges/        # Shake, Balance, Math, Puzzle & ChallengePicker
│   ├── chat/              # Chatbot Asisten AI (Gemini)
│   ├── earnings/          # Ringkasan pendapatan per klien + kunci biometrik
│   ├── feedback/          # Halaman Kesan & Pesan
│   ├── profile/           # ProfilePage, PersonaSetupPage, ClientListSection, Avatar, AlarmSound
│   ├── session/           # TaskSessionPage, SessionSummaryPage, perhitungan uang
│   ├── sync/              # Sinkronisasi otomatis Hive <-> Supabase
│   └── tasks/             # TaskListPage (Dashboard), TaskFormPage, filter & sort
└── main.dart              # Entry point, inisialisasi Hive/Supabase, dan notifikasi
```

---

## Panduan Menjalankan Aplikasi

### 1. Prasyarat
- Flutter SDK terpasang (`flutter --version`)
- Perangkat Android / Emulator aktif
- File konfigurasi `env.json` di root proyek

### 2. Konfigurasi `env.json`
Buat file `env.json` di folder root proyek (sejajar dengan `pubspec.yaml`):
```json
{
  "SUPABASE_URL": "https://PROJECT_ID.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "YOUR_SUPABASE_KEY",
  "GEMINI_API_KEY": "YOUR_GEMINI_API_KEY"
}
```
> **Catatan:** File `env.json` di-ignore oleh Git (`.gitignore`) agar kredensial tidak ikut terunggah ke repository.

### 3. Instalasi Dependensi & Menjalankan Aplikasi
```powershell
flutter pub get
flutter run --dart-define-from-file=env.json
```

### 4. Menjalankan Pengujian
```powershell
flutter analyze
flutter test
```

---

## Tim Pengembang
- **Hera Yola Ardini** — Full Stack
- **Rosa Vinay Herdante Putri** — Full Stack
