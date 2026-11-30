# Cheatsheet Presentasi Praktikum — TimePilot (GetX)

> **Perintah Run di Perangkat:**
> ```powershell
> flutter run -d RR8X802HM9L --dart-define-from-file=env.json
> ```
> **Lokasi `env.json`:** `TimePilot/env.json` (berisi `SUPABASE_URL` & `SUPABASE_PUBLISHABLE_KEY`).

---

## 1. Pemetaan Materi Praktikum & Lokasi File

| No | Materi | Implementasi di TimePilot | Lokasi File Utama |
| :--- | :--- | :--- | :--- |
| **1** | **Widget** | `StatelessWidget`, `StatefulWidget`, `Scaffold`, `AppBar`, `Card`, `ListTile`, `CustomScrollView`, `SliverList.builder`, `ListView.separated`, `Form`, `TextFormField`, `DropdownButtonFormField`, `SegmentedButton`, `AlertDialog`, `showModalBottomSheet`, `FloatingActionButton`, `ThemeData` | - `lib/core/theme/app_theme.dart`<br>- `lib/features/auth/login_page.dart`<br>- `lib/features/tasks/task_list_page.dart`<br>- `lib/features/tasks/task_form_page.dart`<br>- `lib/features/profile/profile_page.dart`<br>- `lib/features/feedback/feedback_page.dart`<br>- `lib/features/earnings/earnings_page.dart` |
| **2** | **State & Data** | Model data Hive & remote (`Task`, `Client`, `Profile`, `WorkSession`, `AppUser`, `FeedbackEntry`, `Cafe`) + state reaktif `.obs`, `RxList`, `Rxn`, `Obx` via `GetxController` | - `lib/data/local/models/` (`task.dart`, `client.dart`, `profile.dart`, `work_session.dart`)<br>- `lib/data/models/app_user.dart`<br>- `lib/features/tasks/task_controller.dart`<br>- `lib/features/session/session_controller.dart`<br>- `lib/features/earnings/earnings_controller.dart`<br>- `lib/features/profile/profile_controller.dart`<br>- `lib/features/feedback/feedback_controller.dart` |
| **3** | **Navigation** | `GetMaterialApp`, Bottom Navigation 4 menu (`Home`, `Kesan Pesan`, `Profile`, `Logout`) memakai `NavigationBar` + `IndexedStack`, pindah halaman pakai `Get.to()`, `Get.off()`, `Get.back()`, serta navigasi dari ketukan notifikasi (`rootNavigatorKey`) | - `lib/main.dart`<br>- `lib/core/navigation.dart`<br>- `lib/core/navigation/main_shell.dart`<br>- `lib/features/auth/auth_gate.dart`<br>- `lib/features/profile/persona_gate.dart` |
| **4** | **HTTP Request** | 1. `http.get` kurs mata uang (`open.er-api.com/v6/latest/USD`) + parsing JSON ke `RateTable`<br>2. `http.post` / `http.get` tempat sekitar ke Overpass API & fallback Nominatim OpenStreetMap<br>3. RPC Supabase untuk Login/Register & CRUD Kesan Pesan | - `lib/core/currency/currency_service.dart`<br>- `lib/features/cafes/nearby_places_service.dart`<br>- `lib/data/repositories/auth_repository.dart`<br>- `lib/data/repositories/feedback_repository.dart` |
| **5** | **Local Storage** | 1. **Hive (`hive_ce_flutter`)**: menyimpan `profile`, `clients`, `tasks`, `sessions`, `rates` (cache kurs), dan `sync_meta` secara offline-first<br>2. **FlutterSecureStorage**: menyimpan token sesi, user cache offline, dan pengaturan suara alarm<br>3. **File lokal (`path_provider`)**: menyimpan foto profil | - `lib/data/local/hive_boxes.dart`<br>- `lib/data/repositories/` (`task_repository.dart`, `client_repository.dart`, `profile_repository.dart`, `work_session_repository.dart`)<br>- `lib/data/remote/session_storage.dart`<br>- `lib/core/notifications/alarm_sound.dart`<br>- `lib/data/local/models/profile_photo_store.dart` |
| **6** | **Notification** | Alarm terjadwal tepat waktu (`AndroidScheduleMode.alarmClock`), suara berulang (`ongoing: true`, `FLAG_INSISTENT`), custom suara alarm via `MethodChannel`, dan membuka `TaskSessionPage` saat notifikasi diketuk | - `lib/core/notifications/notification_service.dart`<br>- `lib/core/notifications/alarm_sound.dart`<br>- `lib/features/tasks/task_controller.dart` (`taskAlarmId`, `_syncAlarm`, `resyncAlarms`)<br>- `lib/main.dart` (`_openTask`, `_flushPending`, `_handleLaunch`) |
| **7** | **LBS (Location Based Service)** | Cek layanan GPS & izin lokasi (`geolocator`), ambil koordinat `Position`, tampilkan peta interaktif OpenStreetMap + marker posisi user & pin lokasi (`flutter_map` + `latlong2`), hitung jarak Haversine, dan buka rute ke Google Maps (`url_launcher`) | - `lib/features/cafes/location_service.dart`<br>- `lib/features/cafes/nearby_places_service.dart`<br>- `lib/features/cafes/cafe_map.dart`<br>- `lib/features/cafes/cafe_controller.dart`<br>- `lib/features/cafes/cafe_recommendation_page.dart` |
| **8** | **GetX** | Dependency Injection terpusat (`Bindings`), reactive state (`.obs` + `Obx`), worker `ever(...)` untuk sinkronisasi antar-controller saat login/logout, dan routing (`GetMaterialApp`, `Get.to`, `Get.off`, `Get.back`) | - `lib/core/app_bindings.dart`<br>- Seluruh `*_controller.dart` di `lib/features/` & `lib/core/currency/currency_controller.dart` |

---

## 2. Slashing Logic Code (Logika Penting yang Sering Ditanyakan)

### A. Alur Startup & Kenapa Tetap Jalan Saat Offline
Urutan eksekusi dari `main()` (`lib/main.dart`):
1. `HiveBoxes.init()` → membuka 4 box Hive (`profile`, `clients`, `tasks`, `sessions`) dan mendaftarkan adapter model.
2. `Env.assertConfigured()` → memastikan `SUPABASE_URL` & `SUPABASE_PUBLISHABLE_KEY` tidak kosong.
3. `Supabase.initialize(...)` → inisialisasi client Supabase.
4. `challengeBuilders[...]` → mendaftarkan 4 mini-challenge (`shake`, `balance`, `puzzle`, `math`).
5. `AppBindings().dependencies()` → mendaftarkan service, repository, dan controller GetX.
6. `runApp(const MainApp())` → masuk ke `AuthGate` → `SyncLifecycle` → `PersonaGate` → `MainShell`.

**Pertanyaan dosen:** *"Kalau tidak ada internet, apakah datanya hilang atau aplikasi stuck?"*
- **Jawaban:** Tidak, karena arsitekturnya **offline-first**:
  - `AuthRepository.restoreSession()` (`lib/data/repositories/auth_repository.dart:57-74`): bila `app_me` gagal/offline, blok `catch` otomatis membaca `AppUser` yang tersimpan di `SessionStorage` (`flutter_secure_storage`).
  - `PersonaGate` (`lib/features/profile/persona_gate.dart:16-39`): langsung cek `profileCtrl.profile.value` dari Hive; jika sudah ada, langsung membuka `MainShell` tanpa menunggu jaringan.
  - `TasksController`, `ClientsController`, `SessionController`, dan `EarningsController` membaca langsung dari **Hive**.
  - `CurrencyService.getRates()` (`lib/core/currency/currency_service.dart:113-133`): cek cache Hive (`rates` box, umur < 12 jam) → kalau gagal HTTP, kembalikan cache lama atau `RateTable.fallback` (`USD: 1.0, IDR: 16000.0, GBP: 0.78, EUR: 0.92`).

---

### B. Cara Kerja GetX di Proyek Ini
1. **Dependency Injection (`lib/core/app_bindings.dart`)**:
   - `Get.put(..., permanent: true)` dipakai untuk repository dan controller inti (`AuthController`, `TasksController`, `ClientsController`, `ProfileController`, `SessionController`, `EarningsController`, `FeedbackController`, `CurrencyController`, `MainShellController`) agar selalu hidup selama aplikasi berjalan.
   - `Get.lazyPut(..., fenix: true)` dipakai pada `CafeController` agar baru dibuat saat halaman LBS dibuka dan dibuat ulang otomatis jika dibuka kembali setelah ditutup.
2. **Reaktivitas antar-controller (`ever`)**:
   - Di `ProfileController`, `ClientsController`, `TasksController`, `SessionController`, `EarningsController`, `FeedbackController`:
     `ever(_auth.user, (_) => reload())` otomatis me-reload atau mengosongkan state ketika user login/logout/ganti akun.
   - Di `EarningsController`: `ever(_session.sessionRevision, (_) => reload())` otomatis menghitung ulang pendapatan begitu sesi kerja berakhir.
3. **Navigasi GetX**:
   - `Get.to(() => Page())` → `Navigator.push`
   - `Get.off(() => Page())` → `Navigator.pushReplacement` (dipakai saat selesai kerja menuju `SessionSummaryPage` agar tombol Back tidak kembali ke timer yang sudah berhenti).
   - `Get.back(result: ...)` → `Navigator.pop(result)`.

---

### C. Dual Timezone & Validasi Deadline (`lib/core/time/time_service.dart` & `task_form_page.dart`)
- Semua deadline disimpan di Hive dalam format **UTC** (`deadlineUtc`).
- Saat membuat/mengubah tugas di `TaskFormPage`, user memilih tanggal & jam berdasarkan **zona waktu klien** (`client.timezoneId`), lalu dikonversi ke UTC lewat `TimeService.toUtc(...)`.
- Saat ditampilkan di kartu tugas (`_TaskCard` di `task_list_page.dart`) dan `TaskSessionPage`, `TimeService.dual(...)` menampilkan waktu klien dan waktu lokal user (`homeZone`, mis. WIB/WITA/WIT/London) berdampingan.
- Untuk London, `TimeService.zoneLabel` otomatis mendeteksi musim panas/dingin (**BST** vs **GMT**) menggunakan offset `TZDateTime`.

---

### D. Filter & Urutkan Tugas (`lib/features/tasks/task_controller.dart`)
- `applyTaskFilter(tasks, clientsMap, filter)` menggabungkan 4 kriteria dengan logika **AND**:
  1. `status` (`todo`, `inProgress`, `done`)
  2. `clientId`
  3. `currency` (diambil dari `clients[t.clientId]?.currency`)
  4. `query` (mencocokkan judul tugas **atau** nama klien secara case-insensitive).
- Sorting: tugas yang sudah `TaskStatus.done` selalu diletakkan di bagian bawah, sisanya diurutkan berdasarkan `deadlineUtc` terdekat (`_sorted`) atau terjauh (`sortTasksLatestFirst`).

---

### E. Perhitungan Sesi, Keterlambatan, Uang & Konversi Kurs
- **Keterlambatan (`computeLateMinutes` di `session_controller.dart`):**
  - Jika `startedUtc` <= `scheduledUtc` → `0` menit.
  - Jika lewat → `startedUtc.difference(scheduledUtc).inMinutes` (dibulatkan ke bawah).
- **Uang per sesi (`computeSessionMoney` di `session_money.dart`):**
  - `gross = (durationSeconds / 3600) * hourlyRate`
  - `penalty = (lateMinutes / 60) * hourlyRate`
  - `net = max(0, gross - penalty)` (dihitung per sesi di `buildEarnings` sehingga 1 sesi yang sangat telat tidak memotong penghasilan bersih sesi lain).
- **Konversi mata uang (`RateTable.convert` di `currency_service.dart`):**
  - Karena API `open.er-api.com` berbasis USD, konversi dari mata uang `from` ke `to` memakai rumus silang:
    `amount / perUsd[from] * perUsd[to]`.

---

### F. Notifikasi Alarm & Deep-Link (`notification_service.dart` & `main.dart`)
- `taskAlarmId(taskId)` mengubah UUID string menjadi integer 28-bit positif (`<= 0x7fffffff`) yang stabil agar tiap tugas punya ID alarm tetap untuk `scheduleAt` dan `cancel`.
- Alarm dijadwalkan hanya jika `status == TaskStatus.todo` dan `deadlineUtc` belum lewat. Saat tugas mulai dikerjakan (`inProgress`), selesai (`done`), atau dihapus, alarm dibatalkan.
- **Alur saat notifikasi diketuk:**
  - Aplikasi sedang aktif → callback `onSelect` memanggil `_openTask(taskId)`.
  - Aplikasi baru dibuka dari kondisi mati (cold start) → `_handleLaunch()` membaca `launchPayload()` lalu memanggil `_openTask(taskId)`.
  - `_openTask` menunggu `auth.isRestoring` selesai, lalu `_flushPending()` membuka `TaskSessionPage(taskId: id, autoStart: true)` via `rootNavigatorKey`.
- **Anti-dismiss sebelum tantangan selesai:** notifikasi memakai `ongoing: true`, `autoCancel: false`, dan `FLAG_INSISTENT` (`additionalFlags: [4]`). Alarm baru di-cancel di `SessionController.clearChallenge(taskId)` setelah mini-challenge berhasil diselesaikan.

---

### G. LBS: GPS + Overpass + Nominatim + Haversine (`lib/features/cafes/`)
1. `LocationService.currentPosition()`: cek GPS aktif (`isLocationServiceEnabled`) → cek/minta permission → ambil koordinat (`Geolocator.getCurrentPosition`). Jika ditolak permanen/GPS mati, lempar `LocationException` dengan aksi tombol `"Buka pengaturan"`.
2. `NearbyPlacesService.search()`:
   - Coba endpoint Overpass API (`overpass-api.de`, lalu `overpass.kumi.systems`) dalam radius `1500` meter untuk tag `amenity=cafe`, `amenity=coworking_space`, `office=coworking`.
   - Jika kedua Overpass sibuk/timeout, otomatis fallback ke **Nominatim** (`nominatim.openstreetmap.org/search`).
   - Hitung jarak dari posisi user memakai rumus **Haversine** (`distanceMeters`), buang duplikat koordinat/nama, lalu urutkan dari jarak terdekat.
3. `CafeMap`: merender tile OpenStreetMap + marker biru posisi user + marker oranye/navy tempat terdekat.

---

### H. Mini-Challenges (`lib/features/challenges/`)
1. `ChallengePicker.assignedFor(taskId)` memilih 1 challenge secara acak dari `challengeBuilders` lalu men-cache pilihan itu per `taskId` selama app berjalan (agar user tidak bisa tutup-buka halaman untuk mencari challenge yang lebih mudah).
2. Jenis challenge saat ini:
   - `ShakeChallengePage` (`sensors_plus` UserAccelerometer + `ShakeCounter`)
   - `BalanceChallengePage` (`sensors_plus` Accelerometer + Gyroscope + `BalanceTracker`)
   - `MathChallengePage` (`MathQuiz`, 3 soal beruntun; salah satu ulang dari awal)
   - `PuzzleChallengePage` (`PuzzleBoard` sliding puzzle 3x3)
3. Setelah selesai, halaman challenge memanggil `Navigator.of(context).pop(true)` (atau `Get.back(result: true)`), yang membuat `TaskSessionPage` memanggil `SessionController.clearChallenge(taskId)` (mematikan alarm & mengaktifkan tombol **Start Work Session**).

---

## 3. Cheatsheet Live-Coding Challenge Saat Pengujian

### Challenge 1: Ubah Warna Global / Tombol / AppBar / Card
**A. Ubah warna utama seluruh aplikasi (paling cepat):**
Buka `lib/core/theme/app_theme.dart` baris 4–17:
```dart
abstract class AppColors {
  static const navy = Color(0xFF0F2D5B);       // warna teks & aksen gelap
  static const orange = Color(0xFFFF8A00);     // warna aksen sekunder
  static const blue = Color(0xFF3B82F6);       // warna tombol utama, FAB, tab aktif
  static const background = Color(0xFFF8FAFC); // background Scaffold
  static const surfaceGray = Color(0xFFE5E7EB);
```
Cukup ubah nilai hex pada `AppColors.blue` atau `AppColors.navy` atau `AppColors.background`, lalu Hot Reload (`r`).

**B. Ubah warna khusus di halaman Mini-Challenges:**
- `ShakeChallengePage` (`lib/features/challenges/shake_challenge_page.dart:93`):
  `final accent = done ? AppColors.success : AppColors.orange;` → ubah `AppColors.orange` ke warna lain (mis. `AppColors.blue` / `Colors.purple`).
- `BalanceChallengePage` (`lib/features/challenges/balance_challenge_page.dart`):
  Warna lingkaran & bola ada di `_BoardPainter` / `AppColors.blue` & `AppColors.orange`.
- `MathChallengePage` (`lib/features/challenges/math_challenge_page.dart:114`):
  Progress bar memakai `AppColors.blue` / `AppColors.success` dan ikon api memakai `AppColors.orange`.
- `PuzzleChallengePage` (`lib/features/challenges/puzzle_challenge_page.dart:198`):
  Badge nomor petak memakai `AppColors.navy`.

---

### Challenge 2: Output List Warna Pakai Kondisi Ganjil-Genap
Misal penguji minta: *"Buat warna item list selang-seling pakai ganjil genap"* atau *"Tampilkan list warna berdasarkan indeks ganjil-genap"*.

**Varian A — Selang-seling warna Card pada `Daftar Tugas` (`lib/features/tasks/task_list_page.dart`):**
1. Di `SliverList.builder` (`task_list_page.dart` sekitar baris 329): kirim parameter `index: i` ke `_TaskCard`:
   ```dart
   itemBuilder: (context, i) => _TaskCard(
     task: tasks[i],
     client: byId[tasks[i].clientId],
     homeZone: home,
     index: i,
   ),
   ```
2. Di `_TaskCard`, tambahkan `final int index;` lalu ubah properti `color:` pada widget `Card`:
   ```dart
   return Card(
     color: index.isEven ? Colors.white : const Color(0xFFEFF6FF), // genap putih, ganjil biru muda
     margin: const EdgeInsets.only(bottom: AppSpacing.s8),
     ...
   ```
   *(Atau bisa juga pada `subtitle` / `Container` badge menambahkan teks `'Genap'` / `'Ganjil'`.)*

**Varian B — Selang-seling warna Card + Label Warna di `Daftar Kafe LBS` (`lib/features/cafes/cafe_recommendation_page.dart`):**
Di `ListView.separated` (`cafe_recommendation_page.dart` sekitar baris 295):
```dart
final idx = i - 1;
final isGenap = idx % 2 == 0;
return Card(
  color: isGenap ? Colors.blue.shade50 : Colors.orange.shade50,
  ...
```

**Varian C — Menampilkan Output List Warna Ganjil-Genap dalam Widget List Baru:**
Jika penguji minta membuat tampilan daftar output warna dari looping 1..N pakai ganjil-genap (mis. di halaman baru atau di dalam `ListView`):
```dart
final colors = [Colors.blue, Colors.orange]; // indeks 0=Genap, 1=Ganjil
final colorNames = ['Biru (Genap)', 'Oranye (Ganjil)'];

ListView.builder(
  itemCount: 10,
  itemBuilder: (context, index) {
    final isEven = index % 2 == 0;
    return Card(
      color: isEven ? Colors.blue.shade100 : Colors.orange.shade100,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isEven ? colors[0] : colors[1],
          child: Text('${index + 1}', style: const TextStyle(color: Colors.white)),
        ),
        title: Text('Item ke-${index + 1}'),
        subtitle: Text(isEven ? colorNames[0] : colorNames[1]),
      ),
    );
  },
)
```

---

### Challenge 3: Memaksa / Memilih Mini-Challenge Tertentu Saat Demo
Karena `ChallengePicker` memilih acak di antara 4 challenge (`shake`, `balance`, `math`, `puzzle`), jika saat presentasi dosen minta mencoba **Math** atau **Puzzle** atau **Shake** secara spesifik (misal di emulator tidak bisa digoyang):
Buka `lib/features/challenges/challenges_picker.dart` baris 10–16, ubah sementara return-nya:
```dart
  String assignedFor(String taskId) {
    return ChallengeType.math; // paksa Math (atau ganti .puzzle / .shake / .balance)
  }
```
*(Jangan lupa kembalikan setelah demo jika ingin tetap acak.)*

---

### Challenge 4: Tambah Snackbar / Dialog / Navigasi GetX Cepat
- **Snackbar GetX:**
  ```dart
  Get.snackbar('Info', 'Data berhasil diperbarui', snackPosition: SnackPosition.BOTTOM);
  ```
- **Navigasi GetX ke halaman baru:**
  ```dart
  Get.to(() => const NamaHalamanBaru());
  ```
- **State reaktif cepat dengan GetX:**
  ```dart
  final counter = 0.obs;
  // di UI:
  Obx(() => Text('Total: ${counter.value}'));
  ```

---

### Challenge 5: Ubah Radius Pencarian LBS
Buka `lib/features/cafes/nearby_places_service.dart` baris 31–35:
```dart
  Future<List<Cafe>> search({
    required double latitude,
    required double longitude,
    int radiusMeters = 1500, // ubah misal ke 3000 (3 km)
    int limit = 8,           // jumlah maksimal tempat yang tampil
  })
```

---

## 4. Alur Demo Presentasi yang Aman (3–5 Menit)

1. **Login & Offline-First (`AuthGate` + `LoginPage`)**: Login akun → tunjukkan langsung masuk ke Dashboard (data Hive langsung tampil).
2. **Profile & User Persona (`ProfilePage` + `PersonaSetupPage`)**:
   - Tunjukkan tab **Profile** (foto lokal, pekerjaan, zona waktu rumah, daftar klien dengan tarif & mata uang berbeda, serta pengaturan suara alarm).
   - Buka **Ubah Persona** → tambahkan/tunjukkan 1 klien dengan zona waktu berbeda (mis. London/WITA) untuk demo konversi waktu & kurs langsung di dialog klien.
3. **Home Dashboard + HTTP Request Kurs + Filter Tugas (`TaskListPage` + `TaskFormPage`)**:
   - Tunjukkan kartu **Ringkasan Statistik** (termasuk **Kurs 1 USD** yang diambil via HTTP Request).
   - Buat 1 tugas baru (`+`) dengan deadline 1–2 menit ke depan untuk memicu **Notification**.
   - Demo **Search / Filter / Sort** pada daftar tugas.
4. **Notification + Mini-Challenge + Work Session + Earnings**:
   - Saat notifikasi alarm berbunyi, ketuk notifikasi → langsung diarahkan ke `TaskSessionPage`.
   - Selesaikan mini-challenge → tombol **Start Work Session** terbuka → klik Start → biarkan berjalan sebentar → **Akhiri sesi** → lihat `SessionSummaryPage` → buka menu **Pendapatan** (`EarningsPage`).
5. **LBS + HTTP OpenStreetMap (`CafeRecommendationPage`)**:
   - Ketuk kartu biru **"Lihat Kafe untuk Co-working Terdekat"** → **Cari sekitar saya** → tampilkan peta OpenStreetMap, pin lokasi GPS user & daftar tempat terdekat → klik salah satu tempat → klik **Buka di Google Maps**.
6. **Kesan Pesan (`FeedbackPage`) & Logout (`MainShell`)**:
   - Buka tab **Kesan Pesan** → tambah/ubah/hapus pesan (Supabase RPC) → tutup dengan **Logout** (konfirmasi dialog).
