# Design

## Context

Lihat `proposal.md` (Why) untuk motivasi dan `specs/period-budget/spec.md` untuk perilaku yang diharapkan. Kondisi kode yang membentuk pendekatan ini:

- Periode gaji dibuat manual (`name`, `startDate`, `endDate`, `salaryAmount` opsional). Panjang periode bisa berbeda-beda dan bisa ada celah antar periode. `salaryAmount` saat ini hanya ditulis lewat form dan ikut di-backup, tanpa dibaca oleh perhitungan apa pun.
- Home memilih periode lewat `selectedPeriodProvider` (`AutoPeriod` / `AllPeriods` / `SpecificPeriod`), lalu `effectivePeriodProvider` menurunkan periode efektifnya. `dashboardSummaryProvider` dan `expensesByCategoryProvider` sudah menghitung income, expense, dan expense per kategori per periode, hanya untuk tipe `income`/`expense`.
- Tabel Drift tidak memakai foreign key. Penghapusan kategori dan periode adalah `delete` langsung di DAO masing-masing.
- Restore memanggil `AppDatabase.replaceAll` (hapus semua, lalu insert dalam satu transaksi). Forgot PIN memanggil `AppDatabase.wipeAllData`. Backup memakai daftar tab tetap di `sheets_data_source.dart` dan konversi baris di `backup_serialization.dart`.
- Mutasi transaksi menaikkan `transactionsRevisionProvider`, yang di-watch oleh provider dashboard untuk refetch.

## Goals / Non-Goals

**Goals:**
- Sisa per hari dan kartu budget dihitung dari data yang sudah ada ditambah satu tabel baru, tanpa mengubah arti transaksi apa pun.
- Fitur `budgets` berdiri sebagai feature sendiri mengikuti empat lapisan di `CLAUDE.md`, supaya `dashboard` tetap hanya merangkai tampilan.
- Home tidak bertambah jumlah kartunya: hero card dan kartu budget menggantikan kartu yang ada.

**Non-Goals:**
- Tidak ada BILL / tagihan yang dicadangkan, dan tidak ada kolom yang disiapkan untuknya. Bila nanti dibutuhkan, kolom ditambahkan lewat migrasi tersendiri.
- Tidak ada budget level periode yang disimpan atau membatasi, karena sisa per hari sudah berperan sebagai batas total. Total di sheet budget hanya ringkasan.
- Tidak menyamakan perilaku fallback `ChartDao` vs `SummaryDao` yang sudah tercatat divergen di `CLAUDE.md`.

## Decisions

### 1. Basis = `max(salaryAmount ?? 0, income periode)`

Pengguna mencatat gaji sebagai transaksi income, sehingga `salaryAmount + income` akan menghitung gaji dua kali. Dengan `max`, `salaryAmount` berperan sebagai perkiraan sampai transaksi gaji masuk, lalu digantikan oleh income riil, termasuk bonus dan freelance.

Alternatif:
- *Income saja*: paling sederhana, tapi `salaryAmount` tetap tidak berguna dan angka di hari gajian bisa nol sebelum gaji dicatat.
- *Salary Amount saja*: mengabaikan bonus/freelance, dan kosong bila field tidak diisi.

### 2. Hari tersisa termasuk hari ini

`hariTersisa = endDate − today + 1`. Di hari terakhir periode, angkanya 1, bukan 0, sehingga tidak ada pembagian dengan nol dan angkanya bermakna "boleh dipakai hari ini". Tanggal dibandingkan pada tingkat hari (sama seperti `_todayFloor` di `dashboard_state.dart`).

### 3. Model budget: satu tabel per periode, disalin saat periode dibuat

```
budgets
  id           int PK
  period_id    int    -> salary_periods.id
  category_id  int    -> categories.id
  amount       real   (> 0)
  pace         text   not null, default 'none'   ('none' | 'weekly' | 'daily')
  UNIQUE(period_id, category_id)
```

Penyalinan dilakukan di `SalaryPeriodService.create`: setelah periode tersimpan, cari periode dengan `startDate` terbesar yang lebih kecil dari `startDate` periode baru, lalu salin budget-nya. Ini dipanggil lewat layanan `budgets`, sehingga `salary_period` hanya bergantung pada `BudgetService`, bukan pada tabelnya.

`pace` disimpan di baris budget, sehingga ikut tersalin bersama nominalnya dan riwayat tiap periode tidak berubah. Alternatif menyimpannya di tabel `categories` ditolak karena mengubahnya akan mengubah tampilan periode lama, dan kategori tanpa budget tidak butuh pace.

Alternatif: *template default + override per periode*. Ditolak karena butuh dua tabel dan aturan prioritas, dan mengubah default akan mengubah riwayat periode lama. Dengan satu tabel per periode, budget Oktober tetap budget Oktober.

Menyimpan sheet budget memakai pola "ganti semua budget periode ini" dalam satu transaksi Drift: hapus baris `period_id` itu lalu insert ulang yang terisi. Kolom kosong berarti tidak ada baris.

### 4. Pembersihan eksplisit, bukan foreign key

Sesuai pola tabel lain, tidak ada FK/cascade. `CategoryDao.delete` dan `SalaryPeriodDao.delete` ikut menghapus baris `budgets` terkait di dalam transaksi yang sama. `replaceAll` dan `wipeAllData` menambahkan `delete(budgets)`.

Alternatif: menambah FK `ON DELETE CASCADE` di tabel baru saja. Ditolak karena SQLite perlu `PRAGMA foreign_keys` yang tidak aktif di app ini, dan menjadikan satu tabel berbeda perilakunya dari yang lain.

### 5. Struktur feature dan provider

```
features/budgets/
  data/datasources/budget_dao.dart        getForPeriod, replaceForPeriod,
                                          copyFromPreviousPeriod, deleteBy*
  data/repositories/budget_repository.dart
  domain/models/budget_model.dart         periodId, categoryId, amount, pace
  domain/models/budget_pace.dart          enum none / weekly / daily
  domain/models/budget_progress.dart      kategori + spent + budget? + pace
  domain/models/daily_allowance.dart      mode, basis, spent, remaining,
                                          daysLeft, totalDays, perDay
  application/services/budget_service.dart
  application/services/allowance_calculator.dart   (fungsi murni)
  presentation/states/budget_state.dart
  presentation/controllers/budget_controller.dart
  presentation/screens/widgets/budget_card.dart
  presentation/screens/widgets/budget_form_sheet.dart
  presentation/screens/widgets/allowance_hero_card.dart
```

`allowance_calculator.dart` adalah fungsi murni (periode, allPeriods, summary, today) → `DailyAllowance`, tanpa Drift dan Riverpod. `allPeriods` dikirim sebagai `bool` karena `PeriodSelection` tinggal di `presentation/states`, yang tidak boleh diimpor oleh `application`. Bentuk murni ini membuat seluruh tabel kasus di spec bisa diuji unit tanpa database. `DailyAllowance.mode` membedakan `current` / `past` / `upcoming` / `noPeriod` / `allPeriods`.

Provider baru di `budget_state.dart`:
- `dailyAllowanceProvider` watch `effectivePeriodProvider`, `selectedPeriodProvider`, `todayProvider`, dan `dashboardSummaryProvider`. Tidak ada query baru untuk sisa per hari.
- `budgetsForPeriodProvider(periodId)` membaca budget satu periode dan watch `budgetsRevisionProvider`.
- `budgetProgressProvider` watch `effectivePeriodProvider`, `expensesByCategoryProvider`, `categoriesProvider` (nama dan warna kategori yang belum punya expense), `dailyAllowanceProvider` (posisi hari), dan `budgetsForPeriodProvider`, lalu menggabungkan budget periode dengan expense per kategori.

Widget hero dan kartu budget tinggal di `budgets/presentation/screens/widgets/` dan dirangkai oleh `dashboard_screen.dart`, sama seperti `AccountsCard` milik `accounts` dirangkai di Home sekarang.

### 6. Refresh

`todayProvider` di `dashboard_state.dart` memegang tanggal hari ini. Ia di-invalidate saat app di-resume dan saat pull-to-refresh, sehingga angka per hari tidak tertinggal di hari kemarin; bila tanggalnya sama, tidak ada yang dihitung ulang. Untuk `SpecificPeriod`, `effectivePeriodProvider` membaca ulang periode dari daftar terbaru berdasarkan id, supaya perubahan Salary Amount atau tanggal langsung terpakai.

`BudgetController` menaikkan `budgetsRevisionProvider` setelah simpan. Pembuatan periode (penyalinan) dan penghapusan kategori/periode juga menaikkannya lewat controller masing-masing. Restore dan Forgot PIN menambahkan `budgetsRevisionProvider` ke daftar invalidate yang sudah ada.

### 7. Urutan dan penanda pace

- Bagian budget diurutkan berdasarkan `spent / budget` menurun, sehingga kategori yang paling mendesak tampil di tiga baris pertama sebelum "Show N more".
- Penanda hanya dirender untuk mode `current`, budget berpace `daily` atau `weekly`, dan `spent < budget`.
- `hariKe = today − startDate + 1`. Posisi `daily` = `hariKe / totalHari`. Posisi `weekly` = `min(ceil(hariKe / 7) × 7, totalHari) / totalHari`. Perhitungannya fungsi murni di `budget_progress_builder.dart`.
- Di sheet budget, pilihan NONE / WEEKLY / DAILY hanya dirender untuk baris yang nominalnya lebih dari nol, supaya 14 kategori tidak masing-masing membawa tiga chip.

Alternatif yang ditolak: satu pace linear untuk semua budget (alarm palsu pada pengeluaran yang tidak harian), menghapus penanda sama sekali (peringatan dini hilang untuk kategori rutin), dan menebak pace dari riwayat (penanda muncul dan hilang tanpa alasan yang terlihat).

### 8. Layout Home

```
  header
  PERIOD                 (tetap)
  AllowanceHeroCard      (ganti TransactionSummaryCard)
  AccountsCard, mode terlipat
  BudgetCard             (ganti ExpensesByCategoryCard)
  RECENT, limit 3
```

- Hero card: angka per hari tidak pernah disamarkan. Sisa periode, IN, dan OUT memakai `balanceHiddenProvider`. Bar `SPENT` diganti bar hari periode, sehingga satu-satunya bar persentase di Home ada di kartu budget.
- `AccountsCard` mendapat parameter mode terlipat. Status buka/tutup disimpan di `CacheStore` dengan satu kunci boolean. Halaman detail rekening tidak berubah.
- `TransactionSummaryCard` dan `ExpensesByCategoryCard` dihapus bila tidak dipakai di tempat lain. `CategoryTransactionsSheet` tetap dipakai oleh `BudgetCard`.

### 9. Backup

Tab baru `Budgets` ditambahkan ke daftar tab di `sheets_data_source.dart` dengan kolom `id, period_id, category_id, amount, pace`. Sel `pace` yang kosong, tidak ada, atau tidak dikenal dibaca sebagai `none`. Spreadsheet lama yang belum punya tab ini mendapat tab saat backup berikutnya, mengikuti cara tab `Accounts` ditambahkan di 1.1.0. Saat restore, tab yang tidak ada dibaca sebagai daftar kosong. Parameter baru di `replaceAll` diberi default `const []`, sama seperti `accounts`.

### 10. Total di sheet budget

Total dihitung dari isi field dan tidak disimpan. Pembandingnya adalah basis yang sama dengan sisa per hari, dibaca dari `dailyAllowanceProvider`, sehingga Home dan sheet tidak punya dua definisi uang periode. Melewati basis tidak memblokir penyimpanan, karena basis masih bisa naik saat income dicatat.

### 11. Pengaman perubahan yang belum disimpan

`PopScope` menahan penutupan selama hasil yang akan tersimpan (nominal > 0 beserta pace) berbeda dari salinan yang diambil saat sheet dibuka. Menyimpan memakai `pop` langsung, sehingga tidak bertanya. Geser ke bawah melewati `PopScope`, jadi sheet ini mematikannya lewat opsi `enableDrag` di `showPixelBottomSheet`. Sheet lain tidak berubah. Opsi itu ditetapkan saat sheet dibuka, sehingga geser mati juga saat belum ada perubahan.

Alternatif yang ditolak: penanda "pernah diubah" (tetap bertanya walau nilainya sudah kembali, sehingga pengguna terbiasa membuang tanpa membaca) dan menangani gesture geser sendiri (lebih rumit dan rawan bentrok dengan scroll daftar).

### 12. Animasi buka dan tutup

Satu komponen `PixelExpandable` di `core/widgets` dipakai bersama oleh kartu BUDGET dan ACCOUNTS: perubahan ukuran dan pudar selama 200 ms. Isinya tidak dibangun saat tertutup penuh.

### 13. Tombol `000` mengikuti fokus

`PixelAmountField` memegang `FocusNode` sendiri dan merender tombol `000` hanya saat field itu fokus.

## Risks / Trade-offs

- [Restore backup lama menghapus budget yang ada di perangkat] → Sesuai semantik restore yang mengganti semua data. Dicatat di upgrade notes CHANGELOG.
- [Restore backup baru ke versi lama mengabaikan tab Budgets] → Tidak merusak data; budget hanya tidak ikut. Dicatat di upgrade notes.
- [Kategori diubah dari expense ke income setelah diberi budget] → Budget-nya tetap tersimpan tapi tidak ditampilkan karena kartu hanya membaca expense. Saat menyimpan sheet berikutnya, baris itu tidak ikut ditulis ulang, sehingga hilang dengan sendirinya. Tidak perlu migrasi khusus.
- [`salaryAmount` diisi lebih besar dari gaji yang benar-benar diterima] → Basis terlalu optimis sampai pengguna mengoreksi field itu. Diterima: field itu diisi manual dan bisa diedit.
- [Periode baru dibuat di antara dua periode lama] → Budget disalin dari periode dengan `startDate` terdekat sebelumnya, bukan dari periode yang paling baru dibuat. Sesuai spec dan konsisten dengan urutan tanggal.
- [Sheet budget tidak bisa digeser untuk ditutup] → Tombol tutup dan tombol back tetap berfungsi. Di layar selebar ponsel, tap di area atas sheet tidak menutup sheet mana pun, dan perilaku itu tidak diubah.
- [Home berubah cukup banyak dalam satu rilis] → Screenshot dashboard di README dan `docs/screenshots/` diperbarui, dan perubahan dijelaskan di CHANGELOG.

## Migration Plan

1. `schemaVersion` 3 → 5. Di `onUpgrade`, `if (from < 4)` membuat tabel `budgets` (sudah lengkap dengan `pace`), dan `if (from == 4)` hanya menambah kolom `pace`. Jalur kedua ada untuk perangkat yang sudah menjalankan build debug v4; budget yang ada di sana menjadi `none`. Tidak ada data lain yang diubah.
2. Rollback: versi lama tidak tahu tabel `budgets`. Menurunkan versi app tidak didukung oleh Drift tanpa reinstall, sama seperti migrasi sebelumnya.
3. Perbarui `CLAUDE.md` (schema v5, feature `budgets`, tabel lapisan per feature) dan CHANGELOG.
