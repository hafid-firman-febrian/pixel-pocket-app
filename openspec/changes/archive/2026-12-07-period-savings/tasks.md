# Tasks

## 1. Database: schema v6

- [x] 1.1 Tambahkan kolom `isSavings` (default false) ke tabel `Accounts` dan tabel baru `SavingsTargets` (`periodId` PK, `amount`) di `core/database/tables.dart`, daftarkan di `AppDatabase`, lalu jalankan `dart run build_runner build --delete-conflicting-outputs` dan verifikasi build sukses
- [x] 1.2 Naikkan `schemaVersion` ke 6 dengan `if (from >= 2 && from < 6) addColumn(accounts, accounts.isSavings)` dan `if (from < 6) createTable(savingsTargets)`. Verifikasi di `test/core/database/migration_test.dart` bahwa upgrade dari v1, v3, dan v5 berhasil, rekening lama bernilai `isSavings = false`, tabel target kosong, dan data lain tidak berubah
- [x] 1.3 Tambahkan `delete(savingsTargets)` ke `wipeAllData` dan parameter `savingsTargets` (default `const []`) ke `replaceAll`. Verifikasi di `test/features/auth/app_database_wipe_all_data_test.dart` dan `test/features/backup/app_database_replace_all_test.dart`
- [x] 1.4 Perbarui `CLAUDE.md` (schemaVersion 6 dengan v5→v6, tabel `SavingsTargets`, `AccountModel.isSavings`) dan verifikasi tidak ada lagi rujukan "schemaVersion 5"

## 2. Rekening tabungan

- [x] 2.1 Tambahkan `isSavings` ke `AccountModel`, dan teruskan lewat `AccountDao` (`_toModel`, `create`, `update`), repository, service, dan controller. Verifikasi di test DAO accounts bahwa penanda tersimpan saat create dan berubah saat update, dengan default `false`
- [x] 2.2 Tambahkan toggle Savings account di `AccountFormSheet`, dengan prefill dari rekening yang diedit. Verifikasi di `test/features/accounts/account_form_sheet_test.dart` untuk default mati, menyalakan lalu menyimpan, dan prefill saat edit

## 3. Data target dan transfer bersih

- [x] 3.1 Buat `SavingsDao` di `features/budgets/data/datasources/` dengan `netTransferToSavings(start, end)` sesuai query di design. Verifikasi di `test/features/budgets/savings_dao_test.dart` untuk skenario menabung lalu mengambil (Rp 1.200.000), antar dua rekening tabungan, antar dua rekening biasa, transfer di luar periode, rekening yang ditandai belakangan, dan biaya admin yang tidak ikut terhitung
- [x] 3.2 Perluas `BudgetDao`: `getSavingsTarget(periodId)`, target opsional di `replaceForPeriod` (nilai ≤ 0 atau null menghapus baris, dalam transaksi yang sama dengan budget), penyalinan target di `copyFromPreviousPeriod`, dan penghapusan target di `deleteByPeriod`. Verifikasi di `test/features/budgets/budget_dao_test.dart` untuk simpan, kosongkan, salin ke periode berikutnya, ubah target periode baru tanpa mengubah sumber, dan hapus periode
- [x] 3.3 Teruskan target dan transfer bersih lewat `BudgetRepository` dan `BudgetService`. Verifikasi di `test/features/budgets/budget_service_test.dart`

## 4. Perhitungan sisa

- [x] 4.1 Tambahkan `savingsTarget`, `savedNet`, dan getter `savings` ke `DailyAllowance`, lalu parameter `savingsTarget` dan `savedNet` (default 0) ke `calculateAllowance` sesuai design. Verifikasi di `test/features/budgets/allowance_calculator_test.dart` bahwa test lama tetap lulus tanpa diubah, dan test baru mencakup angka dari spec: Rp 225.000 / day, ambil tabungan di atas dan di bawah target, target melebihi basis (lewat Rp 500.000), periode belum mulai Rp 150.000 per hari, periode lewat tidak berubah, tanpa target dengan transfer Rp 400.000, dan transfer bersih minus tanpa target
- [x] 4.2 Buat `periodSavingsProvider(periodId)` (watch `budgetsRevisionProvider` dan `transactionsRevisionProvider`) dan sambungkan ke `dailyAllowanceProvider`. Verifikasi dengan test provider memakai `ProviderContainer` bahwa angka per hari berubah setelah transfer ke rekening tabungan, setelah simpan target, dan setelah rekening ditandai

## 5. Tampilan

- [x] 5.1 Tambahkan baris SAVINGS di `AllowanceHeroCard` sesuai design. Verifikasi dengan widget test untuk sebagian tercapai (`Rp 600.000 of Rp 1.000.000`), tercapai (hijau), tanpa target tanpa transfer (tidak tampil), tanpa target dengan transfer (tanpa "of"), tersamar (nominal tersamar, per hari terlihat), dan All Periods (tidak tampil)
- [x] 5.2 Tambahkan kolom SAVINGS di atas daftar kategori di `BudgetFormSheet`, sertakan target di deteksi perubahan, dan teruskan ke `BudgetController.saveForPeriod`. Verifikasi di `test/features/budgets/budget_form_sheet_test.dart` untuk prefill, simpan, kosongkan, dan konfirmasi tutup setelah target diubah
- [x] 5.3 Ubah `_TotalSummary` menjadi basis − tabungan − total, dengan tabungan = `max(target yang diketik, transfer bersih)`. Verifikasi dengan widget test untuk skenario "Tabungan dikurangkan lebih dulu" (Rp 4.200.000), seluruh basis terpakai, lewat basis yang tetap bisa disimpan, tersamar, dan basis nol

## 6. Backup dan restore

- [x] 6.1 Tambahkan kolom `is_savings` ke `accountsHeader`, `accountToRow`, dan `accountFromRow`, serta `savingsHeader`, `savingsTargetToRow`, dan `savingsTargetFromRow`. Verifikasi round-trip di `test/features/backup/backup_serialization_test.dart`, termasuk baris Accounts lama tanpa kolom `is_savings` yang dibaca sebagai `false`
- [x] 6.2 Tambahkan tab `Savings` ke `backupTabs`, tulis saat backup (dengan hitungan di metadata) dan baca lewat `readTabIfExists` saat restore. Verifikasi di `test/features/backup/backup_service_restore_test.dart` bahwa backup baru memulihkan penanda dan target, dan backup tanpa tab `Savings` berhasil tanpa target
- [x] 6.3 Pastikan restore dan Forgot PIN me-refresh angka per hari lewat `budgetsRevisionProvider` dan `transactionsRevisionProvider` yang sudah ada. Verifikasi dengan test controller backup dan PIN yang sudah ada

## 7. Integrasi

- [x] 7.1 Lengkapi CHANGELOG bagian Unreleased: rekening tabungan, target tabungan, baris SAVINGS, ringkasan sheet budget, tab Savings, dan upgrade notes (schema 5 → 6, menandai rekening mengubah periode lama, restore backup lama mengosongkan target). Verifikasi isinya cocok dengan spec
- [x] 7.2 Jalankan `flutter analyze` dan `flutter test`, lalu verifikasi semuanya hijau
- [x] 7.3 Jalankan app di perangkat atau emulator dari build v1.3.0 yang berisi data. Verifikasi migrasi ke v6 tanpa kehilangan data, lalu jalani alur: tandai rekening tabungan, isi target Rp 1.000.000, transfer Rp 600.000 dan lihat per hari serta baris SAVINGS, ambil Rp 300.000, buat periode berikutnya dan pastikan target tersalin, lalu ganti filter ke periode lampau, periode depan, dan All Periods

## Workflow follow-up

- Bump versi dan tulis report rilis lewat skill `flutter-release-report` setelah change selesai.
- Archive change dengan `openspec-archive-change` setelah review, lalu verifikasi `openspec/specs/period-savings/spec.md` terbentuk.
