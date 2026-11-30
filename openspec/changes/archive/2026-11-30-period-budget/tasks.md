# Tasks

## 1. Database: tabel budgets dan schema v4

- [x] 1.1 Tambahkan tabel `Budgets` (`id`, `periodId`, `categoryId`, `amount`, unique `periodId`+`categoryId`) di `core/database/tables.dart`, daftarkan di `AppDatabase`, lalu jalankan `dart run build_runner build --delete-conflicting-outputs` dan verifikasi build sukses tanpa error
- [x] 1.2 Naikkan `schemaVersion` ke 4 dengan langkah `if (from < 4) createTable(budgets)` di `onUpgrade`, dan verifikasi lewat `test/core/database/migration_test.dart` bahwa upgrade 3 → 4 membuat tabel kosong tanpa mengubah baris kategori, periode, rekening, dan transaksi
- [x] 1.3 Tambahkan `delete(budgets)` ke `AppDatabase.wipeAllData`, dan verifikasi `test/features/auth/app_database_wipe_all_data_test.dart` mencakup kasus budget ikut terhapus
- [x] 1.4 Perbarui `CLAUDE.md` (komentar `app_database.dart` jadi schemaVersion 4 dengan v3→v4 budgets, dan daftar tabel di `tables.dart`), lalu verifikasi tidak ada lagi rujukan "schemaVersion 3" di file itu

## 2. Feature budgets: domain dan data

- [x] 2.1 Buat `features/budgets/domain/models/budget_model.dart` (`periodId`, `categoryId`, `amount`) sebagai entity murni tanpa Drift/Flutter/Riverpod, dan verifikasi `flutter analyze` bersih
- [x] 2.2 Buat `BudgetDao` dengan `getForPeriod`, `replaceForPeriod` (hapus lalu insert dalam satu transaksi, abaikan nominal ≤ 0), `copyFromPreviousPeriod(newPeriodId)` (sumber = periode dengan `startDate` terbesar yang lebih kecil dari `startDate` periode baru), `deleteByPeriod`, dan `deleteByCategory`, beserta `budgetDaoProvider`. Verifikasi dengan `test/features/budgets/budget_dao_test.dart` yang mencakup skenario simpan, kosongkan, salin ke periode berikutnya, salin saat periode disisipkan di antara dua periode, periode pertama tanpa sumber, dan hapus per periode/kategori
- [x] 2.3 Buat `BudgetRepository` sebagai pass-through tipis ke DAO beserta provider-nya, dan verifikasi `flutter analyze` bersih
- [x] 2.4 Perbarui `CLAUDE.md`: tambahkan `budgets` ke tabel lapisan per feature dan struktur folder, plus entri `BudgetModel` di bagian Models. Verifikasi isinya sesuai file yang dibuat

## 3. Perhitungan sisa per hari dan progres budget

- [x] 3.1 Buat `DailyAllowance` (mode `current`/`past`/`upcoming`/`noPeriod`/`allPeriods`, basis, spent, remaining, daysLeft, totalDays, dayIndex, perDay) dan `allowance_calculator.dart` sebagai fungsi murni (periode, selection, summary, today). Verifikasi dengan `test/features/budgets/allowance_calculator_test.dart` yang mencakup semua skenario di requirement "Basis uang periode", "Sisa per hari untuk periode berjalan", "Sisa periode yang minus", dan "Hero card mengikuti periode yang dipilih", memakai angka persis dari spec
- [x] 3.2 Buat `BudgetProgress` (kategori, warna, spent, budget opsional, persentase, over-amount, posisi pace atau null) dan fungsi penggabung expense per kategori dengan budget, dengan pengurutan ber-budget menurut persentase terpakai menurun lalu tanpa budget menurut nominal. Verifikasi dengan `test/features/budgets/budget_progress_test.dart` untuk skenario urutan, melewati budget, pace di hari ke-10 dari 30, tanpa pace untuk periode lampau/depan dan ≥100%, serta kategori income yang diabaikan
- [x] 3.3 Buat `BudgetService` (list per periode, simpan per periode, salin dari periode sebelumnya, hapus per periode/kategori) di atas repository, dan verifikasi dengan `test/features/budgets/budget_service_test.dart`

## 4. Siklus hidup budget di salary_period dan categories

- [x] 4.1 Panggil penyalinan budget dari `SalaryPeriodService.create` setelah periode tersimpan (edit periode tidak menyalin), dan verifikasi dengan test service atau DAO salary_period bahwa periode baru mewarisi budget periode sebelumnya sementara edit tidak mengubah budget
- [x] 4.2 Hapus budget periode di dalam penghapusan periode, dan budget kategori di dalam penghapusan kategori, dalam transaksi yang sama. Verifikasi di `test/features/salary_period/salary_period_dao_test.dart` dan `test/features/categories/category_dao_test.dart` bahwa budget terkait hilang dan budget lain tetap ada
- [x] 4.3 Tambahkan `budgetsRevisionProvider` dan naikkan nilainya dari `SalaryPeriodController` (create/delete) dan `CategoryController` (delete). Verifikasi lewat test controller bahwa provider progres budget dihitung ulang setelah aksi tersebut

## 5. State dan controller budgets

- [x] 5.1 Buat `budget_state.dart` dengan `dailyAllowanceProvider` (watch `selectedPeriodProvider`, `effectivePeriodProvider`, `dashboardSummaryProvider`) dan `budgetProgressProvider` (watch `effectivePeriodProvider`, `expensesByCategoryProvider`, `budgetsRevisionProvider`). Verifikasi dengan test provider memakai `ProviderContainer` dan override service bahwa nilainya berubah saat filter periode berubah dan saat transaksi baru menaikkan `transactionsRevisionProvider`
- [x] 5.2 Buat `BudgetController.saveForPeriod` yang memanggil service lalu menaikkan `budgetsRevisionProvider`, dan verifikasi dengan test controller bahwa budget tersimpan dan progres ter-refresh

## 6. Hero card sisa per hari

- [x] 6.1 Buat `AllowanceHeroCard` di `features/budgets/presentation/screens/widgets/`: angka per hari, hari tersisa, sisa periode, bar hari periode, serta IN/OUT. Pakai `balanceHiddenProvider` untuk sisa, IN, dan OUT, tapi tidak untuk angka per hari. Verifikasi dengan widget test bahwa dalam keadaan tersamar angka per hari terlihat dan nominal lain tersamar, lalu tombol mata membukanya
- [x] 6.2 Render setiap mode: `current`, minus (lewat Rp X dalam warna peringatan, tanpa angka per hari negatif), `past` (rata-rata per hari), `upcoming`, `noPeriod` (ajakan ke Settings), dan `allPeriods` (tanpa angka per hari). Verifikasi dengan widget test per mode memakai angka dari spec, plus state loading via Skeletonizer seperti kartu lain

## 7. Kartu BUDGET dan sheet budget

- [x] 7.1 Buat `BudgetCard`: bagian ber-budget (bar, penanda pace, persentase, lewat Rp X), bagian OTHER SPENDING (nominal + porsi), "Show N more" per bagian, tombol EDIT/SET BUDGET, dan tap baris membuka `CategoryTransactionsSheet`. Verifikasi dengan widget test untuk periode dengan budget, tanpa budget (SET BUDGET), All Periods (tanpa bagian budget dan tanpa tombol), dan kategori yang melewati budget
- [x] 7.2 Buat `BudgetFormSheet` untuk periode terpilih: semua kategori expense, ber-budget di atas, satu `PixelAmountField` per kategori, dan SAVE BUDGET memanggil `BudgetController`. Verifikasi dengan widget test bahwa mengisi dan mengosongkan nominal tersimpan untuk periode yang benar, dan kategori income tidak muncul

## 8. Layout Home

- [x] 8.1 Tambahkan mode terlipat ke `AccountsCard`: satu baris berisi total (mengikuti `balanceHiddenProvider`) dan jumlah rekening aktif, tap untuk buka/tutup, status disimpan lewat `CacheStore`, default terlipat. Verifikasi di `test/features/accounts/accounts_card_test.dart` untuk default terlipat, buka/tutup, dan status yang dipulihkan dari cache
- [x] 8.2 Ubah `recentTransactionsProvider` ke limit 3, dan verifikasi dengan test provider atau widget bahwa RECENT menampilkan 3 transaksi dari periode yang punya lebih banyak
- [x] 8.3 Susun ulang `dashboard_screen.dart` jadi header, PERIOD, `AllowanceHeroCard`, ACCOUNTS, `BudgetCard`, RECENT. Sesuaikan `_refresh`, `allFailed`, dan state error per bagian. Hapus `TransactionSummaryCard` dan `ExpensesByCategoryCard` bila tidak lagi dipakai. Verifikasi dengan `flutter analyze` bersih dan widget test dashboard yang memastikan urutan bagian dan pull-to-refresh memicu refetch budget

## 9. Backup, restore, dan reset

- [x] 9.1 Tambahkan `budgetsHeader`, `budgetToRow`, dan `budgetFromRow` di `backup_serialization.dart`, dan verifikasi round-trip di `test/features/backup/backup_serialization_test.dart`
- [x] 9.2 Tambahkan parameter `budgets` (default `const []`) ke `AppDatabase.replaceAll` yang menghapus lalu mengisi tabel budgets, dan verifikasi di `test/features/backup/app_database_replace_all_test.dart`
- [x] 9.3 Tulis tab `Budgets` saat backup (`ensureTab` + `writeTab`, ditambah hitungan di baris metadata) dan baca dengan `readTabIfExists` saat restore. Verifikasi di `test/features/backup/backup_service_restore_test.dart` bahwa restore backup baru memulihkan budget, dan restore backup tanpa tab Budgets berhasil dengan budget kosong
- [x] 9.4 Naikkan `budgetsRevisionProvider` setelah restore di `backup_controller.dart` dan setelah Forgot PIN di `pin_controller.dart`, lalu ganti invalidate provider kartu lama yang dihapus. Verifikasi dengan test controller yang sudah ada bahwa progres budget dan sisa per hari ter-refresh
- [x] 9.5 Tambahkan ke bagian Unreleased di `CHANGELOG.md`: tab Budgets di backup, catatan upgrade (schema 3 → 4, restore backup lama mengosongkan budget, restore backup baru ke versi lama mengabaikan budget), dan Forgot PIN ikut menghapus budget. Verifikasi isinya cocok dengan perilaku di spec

## 10. Integrasi

- [x] 10.1 Jalankan `flutter analyze` dan `flutter test`, lalu verifikasi semuanya hijau
- [x] 10.2 Jalankan app di perangkat atau emulator dengan database v3 yang sudah berisi data. Verifikasi migrasi ke v4 tanpa kehilangan data, lalu jalani alur: set budget November, catat expense, lihat sisa per hari dan pace berubah, buat periode Desember dan pastikan budget tersalin, lalu ganti filter ke periode lampau, periode depan, dan All Periods
- [x] 10.3 Lengkapi entri Unreleased di `CHANGELOG.md` untuk fitur yang terlihat pengguna (sisa per hari, budget per periode, Home yang dirapikan), lalu perbarui `docs/screenshots/dashboard.png`. Verifikasi screenshot memperlihatkan layout baru

## 11. Pace per budget

- [x] 11.1 Tambahkan kolom `pace` (default `none`) ke tabel `budgets`, jalankan build_runner, dan naikkan `schemaVersion` ke 5 dengan langkah `from == 4` yang menambah kolom. Verifikasi di `test/core/database/migration_test.dart` bahwa upgrade dari v3 dan dari v4 yang sudah berisi budget berhasil, budget lama menjadi `none`, dan data lain tidak berubah
- [x] 11.2 Tambahkan `BudgetPace` ke `BudgetModel`, simpan dan salin lewat `BudgetDao`, repository, service, dan controller. Verifikasi di `test/features/budgets/budget_dao_test.dart` bahwa pace tersimpan, ikut tersalin ke periode baru, dan default-nya `none`
- [x] 11.3 Hitung posisi penanda dari pace tiap budget (`none`, `weekly`, `daily`). Verifikasi di `test/features/budgets/budget_progress_test.dart` memakai angka dari requirement "Bar budget dan penanda pace" dan "Posisi penanda mingguan"
- [x] 11.4 Tambahkan pilihan NONE / WEEKLY / DAILY di `BudgetFormSheet` yang muncul hanya saat nominal lebih dari nol. Verifikasi dengan widget test untuk default, muncul setelah diisi, tersimpan, prefill, dan reset setelah nominal dikosongkan
- [x] 11.5 Tambahkan kolom `pace` ke backup dan restore. Verifikasi di test serialisasi dan restore bahwa pace round-trip, dan sel kosong atau tidak dikenal menjadi `none`
- [x] 11.6 Perbarui CHANGELOG, `CLAUDE.md`, dan `docs/screenshots/dashboard.png`. Verifikasi dengan `flutter analyze`, `flutter test`, dan update di emulator dari build v4 berisi budget ke v5 tanpa kehilangan data

## 12. Penyesuaian tampilan

- [x] 12.1 Tampilkan tombol `000` di `PixelAmountField` hanya saat field-nya fokus. Verifikasi dengan widget test untuk field tidak fokus, pindah fokus antar field, tombol tetap tampil setelah ditekan, dan tinggi field yang tidak berubah
- [x] 12.2 Tambahkan total budget dan perbandingannya dengan basis periode di `BudgetFormSheet`. Verifikasi dengan widget test untuk total yang mengikuti ketikan, seluruh basis terpakai, lewat basis yang tetap bisa disimpan, saldo tersamar, basis nol, dan total yang diam saat daftar di-scroll
- [x] 12.3 Buat `PixelExpandable` dan pakai untuk Show more / Show less di `BudgetCard` serta daftar di `AccountsCard`, dengan ikon panah yang berputar. Verifikasi dengan widget test animasi buka dan tutup
- [x] 12.4 Minta konfirmasi saat menutup sheet budget yang berubah, dan matikan geser lewat opsi `enableDrag` di `showPixelBottomSheet`. Verifikasi dengan widget test untuk tiap cara menutup, lanjut mengisi, buang, nilai yang dikembalikan, simpan, dan geser

## Workflow follow-up

- Bump versi dan tulis report rilis lewat skill `flutter-release-report` setelah change selesai.
- Archive change dengan `openspec-archive-change` setelah review, lalu verifikasi `openspec/specs/period-budget/spec.md` terbentuk.
