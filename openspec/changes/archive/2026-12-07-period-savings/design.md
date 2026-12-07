# Design

## Context

Lihat `proposal.md` untuk motivasi, `specs/period-savings/spec.md` untuk perilaku tabungan, dan `specs/period-budget/spec.md` untuk perubahan sisa per hari. Kondisi kode yang membentuk pendekatan ini:

- `calculateAllowance` (`budgets/application/services/allowance_calculator.dart`) adalah fungsi murni yang menerima periode, `allPeriods`, `TransactionSummary`, dan `today`. `dailyAllowanceProvider` merangkainya dari `effectivePeriodProvider`, `dashboardSummaryProvider`, dan `todayProvider`.
- `SummaryDao` hanya menjumlahkan `income` dan `expense`; transfer diabaikan. Transfer disimpan sebagai satu baris `transfer` dengan `account_id` = asal dan `to_account_id` = tujuan. Biaya admin adalah baris `expense` terpisah.
- Tabel `accounts` belum punya penanda jenis rekening.
- `BudgetDao.copyFromPreviousPeriod` memilih periode sumber (tanggal mulai terdekat sebelumnya) lalu menyalin budget-nya. `SalaryPeriodService.create` memanggilnya lewat `BudgetService`. Penghapusan periode memanggil `deleteByPeriod`.
- `BudgetFormSheet` menyimpan salinan isian awal untuk deteksi perubahan, dan `_TotalSummary` membaca basis dari `dailyAllowanceProvider`.
- Migrasi di `AppDatabase.onUpgrade` membuat tabel baru dengan definisi terkini (`createTable`), sehingga kolom yang ditambah belakangan hanya perlu `addColumn` untuk tabel yang sudah ada sebelumnya.

## Goals / Non-Goals

**Goals:**
- Tabungan masuk ke perhitungan sisa lewat satu angka, `tabungan = max(target, transfer bersih)`, sehingga Home dan sheet budget memakai definisi yang sama.
- Target tabungan mengikuti siklus hidup budget periode (salin, hapus, restore, wipe) tanpa jalur baru di `salary_period`.

**Non-Goals:**
- Tidak mengubah arti transfer di tempat lain: saldo rekening, summary, chart, dan daftar transaksi tetap seperti sekarang.
- Tidak menambah satu target per rekening tabungan.
- Tidak menampilkan riwayat tabungan antar periode.

## Decisions

### 1. Penanda di kolom `accounts.is_savings`

Boolean dengan default `false`. Dibaca oleh DAO, tidak memengaruhi saldo maupun urutan.

Alternatif: tabel terpisah daftar rekening tabungan. Ditolak karena penanda adalah atribut rekening dan ikut dibackup bersama tab Accounts.

### 2. Target di tabel baru `savings_targets`, dimiliki feature `budgets`

```
savings_targets
  period_id  int PK   -> salary_periods.id
  amount     real     (> 0; target kosong berarti tidak ada baris)
```

Ditulis lewat jalur yang sama dengan budget. `BudgetDao.replaceForPeriod` menerima target opsional dan mengganti baris target dalam transaksi yang sama, sehingga satu kali SAVE di sheet menyimpan budget dan target bersamaan. `copyFromPreviousPeriod` menyalin target dari periode sumber yang sama, dan `deleteByPeriod` ikut menghapusnya.

Alternatif:
- *Kolom `savings_target` di `salary_periods`*: penyimpanan paling sedikit, tapi feature `budgets` akan menulis ke tabel milik `salary_period`, dan target ikut ter-reset bila form periode suatu saat menulis ulang seluruh baris.
- *Baris budget dengan `category_id` khusus*: memakai ulang tabel tanpa migrasi tabel baru, tapi setiap query budget harus mengecualikan id itu dan kartu BUDGET bisa salah menampilkannya.

### 3. Transfer bersih dihitung dengan satu query

`SavingsDao` (di `budgets/data/datasources/`) menghitung transfer bersih untuk rentang tanggal periode:

```sql
SELECT COALESCE(SUM(CASE
  WHEN src.is_savings = 0 AND dst.is_savings = 1 THEN t.amount
  WHEN src.is_savings = 1 AND dst.is_savings = 0 THEN -t.amount
  ELSE 0 END), 0)
FROM transactions t
JOIN accounts src ON src.id = t.account_id
JOIN accounts dst ON dst.id = t.to_account_id
WHERE t.transaction_type = 'transfer'
  AND t.transaction_date BETWEEN :start AND :end
```

Penanda dibaca saat query berjalan, sehingga menandai rekening belakangan langsung memengaruhi periode yang sudah ada (sesuai skenario "Penanda berubah"). Rekening yang diarsipkan tetap ikut karena barisnya masih ada.

### 4. `calculateAllowance` menerima tabungan sebagai input

Fungsi tetap murni. Parameter baru `savingsTarget` (double, default 0) dan `savedNet` (double, default 0). Di dalamnya `savings = max(savingsTarget, savedNet, 0)`, lalu:

- `remaining = basis − savings − spent` untuk semua mode periode.
- `current`: `perDay = remaining / daysLeft` bila tidak minus.
- `upcoming`: `perDay = (basis − savings) / totalDays`, minus berarti tanpa angka per hari.
- `past`: `perDay = spent / totalDays`, tidak berubah.
- `noPeriod` dan `allPeriods`: tabungan diabaikan.

`DailyAllowance` mendapat `savingsTarget`, `savedNet`, dan getter `savings`. `dailyAllowanceProvider` membaca target dan transfer bersih lewat provider baru `periodSavingsProvider(periodId)`, yang watch `budgetsRevisionProvider` dan `transactionsRevisionProvider`. `AccountController` sudah menaikkan `transactionsRevisionProvider` setiap rekening disimpan, sehingga angka per hari berubah setelah transfer, simpan target, atau ganti penanda.

Nilai default 0 membuat semua test `allowance_calculator_test.dart` yang ada tetap berlaku tanpa diubah.

### 5. Hero card

`AllowanceHeroCard` menambah baris SAVINGS di bawah INCOME/EXPENSE, dipisah divider, hanya bila `savingsTarget > 0 || savedNet > 0` dan mode bukan `allPeriods`/`noPeriod`. Teksnya `savedNet` (minimal 0) dan ` of <target>` bila target ada; hijau (`AppColors.income`) bila target ada dan `savedNet >= savingsTarget`. Teks saja, tanpa bar, supaya kartu BUDGET tetap satu-satunya tempat bar persentase di Home. Mengikuti `balanceHiddenProvider`.

Baris tetap tampil tanpa target bila ada transfer bersih, karena transfer itu mengurangi sisa; tanpa baris, turunnya angka per hari tidak punya penjelasan.

### 6. Sheet budget

- Satu `PixelAmountField` SAVINGS di atas daftar kategori, tanpa pilihan pace.
- Salinan isian awal untuk deteksi perubahan diperluas dengan target, sehingga konfirmasi tutup juga menjaga target.
- `_TotalSummary` menghitung `savings = max(targetYangDiketik, savedNet)` dengan `savedNet` dari `dailyAllowanceProvider`, lalu `belum dibudgetkan = basis − savings − total`. Baris tabungan hanya tampil bila `savings > 0`.
- `BudgetController.saveForPeriod` menerima `savingsTarget` dan menaikkan `budgetsRevisionProvider` seperti sekarang.

### 7. Form rekening

`AccountFormSheet` menambah toggle Savings account (memakai komponen pixel yang sudah ada, atau chip on/off bila belum ada switch pixel). `AccountModel` mendapat `isSavings`, diteruskan lewat DAO, repository, service, dan controller pada create dan update. Tidak ada refresh baru: `_afterChange` di controller sudah menaikkan `transactionsRevisionProvider`.

### 8. Backup

- Tab Accounts mendapat kolom ketujuh `is_savings`. Baris lama yang lebih pendek sudah dipadatkan ke lebar header oleh `padRow`, jadi sel kosong dibaca sebagai `false`.
- Tab baru `Savings` dengan kolom `period_id, amount`, ditambahkan ke `backupTabs`, ditulis lewat `ensureTab` + `writeTab`, dibaca lewat `readTabIfExists`, dan dihitung di baris metadata.
- `AppDatabase.replaceAll` mendapat parameter `savingsTargets` dengan default `const []`; `replaceAll` dan `wipeAllData` menghapus tabel itu.

## Risks / Trade-offs

- [Menandai rekening yang sudah punya riwayat mengubah angka per hari periode berjalan dan periode lama] → Sesuai spec; penanda menjelaskan sifat rekening, bukan kejadian. Dicatat di CHANGELOG.
- [Transfer ke tabungan tanpa target ikut mengurangi sisa] → Konsisten dengan rumus `max`; baris SAVINGS tetap tampil sehingga penyebabnya terlihat.
- [Saldo tabungan tetap ikut di total kartu ACCOUNTS] → Disengaja; kartu itu menjawab "uang saya ada berapa", bukan "boleh belanja berapa".
- [Restore backup lama mengosongkan penanda dan target] → Sesuai semantik restore yang mengganti semua data. Dicatat di upgrade notes.
- [Restore backup baru ke versi lama] → Versi lama mengabaikan kolom `is_savings` dan tab `Savings`; data lain utuh.
- [Belanja langsung dari rekening tabungan] → Tetap expense biasa dan tidak mengubah transfer bersih, sehingga tidak terhitung dua kali.

## Migration Plan

1. `schemaVersion` 5 → 6. Di `onUpgrade`: `if (from >= 2 && from < 6) addColumn(accounts, accounts.isSavings)` (untuk `from < 2`, `createTable(accounts)` sudah membuat kolomnya), dan `if (from < 6) createTable(savingsTargets)`.
2. Rollback: menurunkan versi app tidak didukung tanpa reinstall, sama seperti migrasi sebelumnya.
3. Perbarui `CLAUDE.md` (schema v6, `AccountModel.isSavings`, tabel `SavingsTargets`) dan CHANGELOG.
