<div align="center">

  <img src="assets/images/kasku_logo.svg" alt="KasKu Flutter Logo" width="110" height="110"/>

  # 💳 KasKu Flutter: Smart Cash Flow & AI Expense Tracker

  **Aplikasi Manajemen Keuangan Pribadi Cerdas & Pelacak Pengeluaran Modern berbasis Flutter dengan Tema Gemini Blue ("Sapphire & Ice"), Database Lokal SQLite, dan Integrasi AI (Google Gemini & LM Studio).**

  <p align="center">
    <img src="https://img.shields.io/badge/Flutter-3.16+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter"/>
    <img src="https://img.shields.io/badge/Dart-3.2+-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart"/>
    <img src="https://img.shields.io/badge/Database-SQLite_(sqflite)-003B57?style=for-the-badge&logo=sqlite&logoColor=white" alt="SQLite"/>
    <img src="https://img.shields.io/badge/AI_Engine-Gemini_%26_LM_Studio-1A73E8?style=for-the-badge&logo=google&logoColor=white" alt="AI"/>
    <img src="https://img.shields.io/badge/Theme-Gemini_Blue-4E6EF2?style=for-the-badge" alt="Theme"/>
  </p>

</div>

---

## ✨ Fitur Utama

- **Splash Screen & Onboarding Personal**: Animasi logo *Royal Cobalt Ascend Bars* + *Gemini Sparkle* dan dialog pengaturan profil serta dompet pertama.
- **Dashboard & Multi-Wallet Card Stack**: Kartu saldo kumulatif bergradasi *Gemini Cobalt → Indigo*, geser kartu ke bawah/ketuk untuk berganti antar rekening (Tunai, Bank, E-Wallet), sakelar sembunyikan saldo, serta grafik arus kas 7 hari interaktif (*Surplus/Defisit*).
- **Riwayat & Pencarian Transaksi**: Ringkasan agregat pemasukan/pengeluaran, pencarian instan, filter kategori (*Semua / Pengeluaran / Pemasukan*), detail transaksi lengkap, dan pembaruan saldo dompet atomik.
- **Catat Cepat AI & Input Manual**: Ekstraksi kalimat bahasa sehari-hari (NLP) atau input manual dengan konversi multi-mata uang otomatis (`IDR`, `USD`, `EUR`, `SGD`, `MYR`, `JPY`, `GBP`, `AUD`, `SAR`).
- **Pindai Struk AI Vision (OCR)**: Ambil foto struk via kamera atau galeri untuk diekstrak otomatis oleh Gemini Vision / LM Studio.
- **Tren & Analisis**: Grafik arus kas Mingguan/Bulanan dan rincian persentase pengeluaran per kategori.
- **KasKu AI Assistant (Autonomous Actions)**: Konsultasi keuangan kontekstual berbasis saldo & riwayat transaksi, drawer sesi persisten, serta kemampuan eksekusi aksi mandiri (`CREATE_TRANSACTION`, `REDUCE_TRANSACTION`, `DELETE_TRANSACTION`, `CREATE_ACCOUNT`).
- **Kurs Valas Live & Pengaturan**: Integrasi REST API `open.er-api.com`, manajemen dompet lengkap, pengaturan API Key Gemini / URL LM Studio, serta panduan interaktif tiap layar.

---

## 🗺️ Struktur Direktori

```text
kasku-flutter/
├── assets/
│   └── images/
│       └── kasku_logo.svg              # Logo Royal Cobalt Ascend Bars
├── lib/
│   ├── core/
│   │   ├── theme/                      # AppColors (Gemini Blue) & AppTheme
│   │   └── utils/                      # CurrencyConfig & IconMapper
│   ├── data/
│   │   ├── local/                      # KasKuDatabase (SQLite) & ChatHistoryManager
│   │   ├── preferences/                # UserPreferences & AiPreferences
│   │   ├── remote/                     # AiService (Gemini/LM Studio) & CurrencyApiService
│   │   └── repository/                 # KasKuRepository (Atomic SQLite transactions)
│   ├── domain/
│   │   └── models/                     # Transaction, Category, Account, Receipt, Chat models
│   ├── providers/                      # AiInsightsProvider & CurrencyProvider
│   ├── ui/
│   │   ├── components/                 # BottomBar, AddTransactionSheet, WalletManager, TopNotif, TutorialOverlay
│   │   └── screens/                    # Splash, Onboarding, Dashboard, Transactions, Scanner, Insights, AiChat, Detail, Settings
│   └── main.dart
└── test/
    └── widget_test.dart
```

---

## ⚡ Quick Start

```bash
# 1. Masuk ke direktori proyek
cd kasku-flutter

# 2. Pasang dependensi
flutter pub get

# 3. Analisis & Pengujian
flutter analyze
flutter test

# 4. Jalankan di perangkat / emulator Android
flutter run
```
