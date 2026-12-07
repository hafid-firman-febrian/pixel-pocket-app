# Proposal

## Why

Sisa per hari di 1.3.0 menganggap seluruh uang periode boleh dibelanjakan. Pengguna yang menyisihkan tabungan tetap tiap bulan (misalnya Rp 1.000.000) melihat angka per hari yang terlalu longgar, karena transfer ke rekening tabungan tidak dihitung sebagai pengeluaran dan app tidak tahu ada uang yang sengaja disisihkan.

## What Changes

- **Rekening tabungan**: form rekening mendapat toggle **Savings account**. Boleh lebih dari satu rekening ditandai.
- **Target tabungan per periode**: diatur di sheet budget sebagai baris SAVINGS di atas daftar kategori, disimpan per periode gaji, dan ikut tersalin ke periode baru bersama budget.
- **Tabungan mengurangi sisa periode**: `sisa = basis − tabungan − expense`, dengan `tabungan = max(target, transfer bersih ke rekening tabungan)`. Transfer bersih adalah transfer dari rekening biasa ke rekening tabungan dikurangi transfer sebaliknya, dalam periode itu. Transfer antar dua rekening tabungan tidak dihitung. Target berperan sebagai lantai: mengambil tabungan hanya menambah sisa selama tabungan periode itu masih di atas target.
- **Hero card** mendapat baris SAVINGS berupa teks, misalnya `Rp 600.000 of Rp 1.000.000`, berwarna hijau bila target tercapai dan mengikuti tombol mata. Angka per hari tetap tidak disamarkan.
- **Ringkasan di sheet budget** menjadi: uang periode − tabungan − total budget = belum dibudgetkan. Peringatan lewat dihitung dari uang periode dikurangi tabungan.
- **Backup** menyimpan penanda rekening tabungan dan target tabungan. Backup lama tetap bisa direstore, tanpa target dan tanpa rekening tabungan.
- **Forgot PIN** ikut menghapus target tabungan.

Tidak berubah: kartu ACCOUNTS (total tetap termasuk saldo tabungan), kartu BUDGET, RECENT, dan halaman rekening. Biaya admin transfer ke tabungan tetap dihitung sebagai expense.

Di luar scope:
- Target per rekening tabungan (misalnya Dana Darurat dan Liburan dengan target masing-masing).
- Tabungan jangka panjang yang melintasi beberapa periode.

## Capabilities

### New Capabilities
- `period-savings`: rekening tabungan, target tabungan per periode gaji beserta penyalinan dan pengaturannya, perhitungan tabungan periode dari target dan transfer, serta tampilannya di Home dan backup.

### Modified Capabilities
- `period-budget`: sisa per hari, sisa minus, isi hero card per periode, dan ringkasan total di sheet budget kini memperhitungkan tabungan periode.

## Impact

- **Database**: schema v5 → v6. Kolom baru `accounts.is_savings` (default false) dan tabel baru `savings_targets` (satu baris per periode). Migrasi otomatis, data lain tidak berubah.
- **`accounts`**: model, DAO, service, controller, dan `AccountFormSheet` membawa penanda tabungan.
- **`budgets`**: perhitungan sisa per hari, `DailyAllowance`, `AllowanceHeroCard`, `BudgetFormSheet`, `BudgetController`, serta penyalinan dan penghapusan per periode menangani target tabungan. Query transfer bersih ke rekening tabungan ditambahkan.
- **`salary_period`**: tidak ada perubahan kode di luar jalur penyalinan dan penghapusan budget yang sudah ada.
- **`backup`**: kolom `is_savings` di tab Accounts dan tab baru `Savings`.
- **`auth`**: Forgot PIN (`wipeAllData`) ikut mengosongkan target tabungan.
- **Dokumentasi**: `CLAUDE.md` (schema v6, model), CHANGELOG.
- Tidak ada dependency atau permission baru.
