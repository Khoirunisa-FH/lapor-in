# LAPOR-IN — Mobile Application

Aplikasi mobile untuk sistem pelaporan dan pemantauan fasilitas kampus berbasis **Flutter** dan **Dart**. Dikembangkan sebagai bagian dari proyek Kelompok 8 — Sistem Web dan Seluler Lanjut.

## Deskripsi Proyek

LAPOR-IN merupakan aplikasi yang dirancang untuk memudahkan mahasiswa dan civitas akademika dalam menyampaikan pengaduan terkait fasilitas kampus serta memantau perkembangan laporan.

Aplikasi ini dikembangkan sebagai bagian mobile dari sistem LAPOR-IN yang terintegrasi dengan backend REST API.

## Fitur Aplikasi

- **Autentikasi:** Login menggunakan NIM/NIP dan kata sandi.
- **Beranda:** Menampilkan informasi dan ringkasan pengaduan.
- **Daftar Fasilitas:** Menampilkan informasi fasilitas kampus.
- **Riwayat Pengaduan:** Menampilkan laporan beserta status penanganannya.
- **Buat Laporan:** Formulir untuk menyampaikan pengaduan.
- **Detail Pengaduan:** Menampilkan informasi dan perkembangan laporan.

## Teknologi yang Digunakan

| Teknologi | Keterangan |
|---|---|
| Flutter | Framework aplikasi mobile |
| Dart | Bahasa pemrograman |
| Provider | State management |
| REST API | Komunikasi dengan backend |
| Git & GitHub | Version control dan kolaborasi |

## Cara Menjalankan Proyek (Lokal)

### 1. Clone repositori dan masuk ke direktori proyek

```bash
git clone https://github.com/Nadinerachma/lapor_in_app.git
cd lapor_in_app
```

### 2. Instal dependensi

```bash
flutter pub get
```

### 3. Jalankan aplikasi

Untuk menjalankan aplikasi pada perangkat atau emulator:

```bash
flutter run
```

Untuk menjalankan melalui browser Google Chrome:

```bash
flutter run -d chrome
```

## Pengujian dan Analisis

Menjalankan pengujian:

```bash
flutter test
```

Memeriksa kode dan menemukan potensi masalah:

```bash
flutter analyze
```

## Struktur Direktori

```text
lib/
├── main.dart
├── models/
│   └── ui_state.dart
├── providers/
│   └── ui_state_provider.dart
├── widgets/
│   └── state_view.dart
└── pages/
    ├── login_page.dart
    ├── auth_gate.dart
    ├── facility_list_page.dart
    ├── complaint_history_page.dart
    └── home_page.dart

test/
└── widget_test.dart
```

## Pengembangan

Proyek ini dikembangkan secara kolaboratif menggunakan Git dan GitHub. Setiap anggota mengerjakan bagian masing-masing melalui branch dan melakukan integrasi perubahan ke branch utama.

## Tim Pengembang

**Kelompok 8 — Sistem Web dan Seluler Lanjut**

Proyek LAPOR-IN terdiri dari pengembangan aplikasi mobile dan backend REST API sebagai satu kesatuan sistem pelaporan fasilitas kampus.
