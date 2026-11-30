# Proposal

## Why

Pixel Pocket sudah kuat untuk mencatat dan melihat ke belakang, tapi belum membantu menjawab pertanyaan harian "hari ini masih boleh keluar berapa?" dan "kategori mana yang sudah mendekati batas?". Periode gaji, yang jadi pembeda app ini, baru dipakai sebagai filter, dan `salaryAmount` yang diisi pengguna di tiap periode tidak dipakai di perhitungan mana pun. Di saat yang sama, Home sudah terasa ramai: dua angka "saldo" berbeda tampil bersebelahan dan daftar rekening memakan sekitar sepertiga layar pertama, sehingga fitur baru tidak bisa sekadar ditambahkan sebagai kartu lagi.

## What Changes

- **Sisa per hari** di Home: sisa uang periode dibagi jumlah hari tersisa, dengan basis `max(salaryAmount, income periode)` dikurangi expense periode. Hanya transaksi `income`/`expense` yang dihitung.
- **Budget per kategori per periode**: batas pengeluaran opsional untuk tiap kategori expense, menempel ke periode gaji, dan otomatis disalin dari periode sebelumnya saat periode baru dibuat. Tiap budget punya pace pilihan pengguna (None, Weekly, atau Daily; default None) yang ikut tersalin.
- **Kartu BUDGET** di Home yang menggantikan EXPENSES BY CATEGORY: kategori ber-budget tampil dengan bar terhadap budget, ditambah penanda pace bila budget-nya berpace Weekly atau Daily, sedangkan kategori tanpa budget tampil di bagian OTHER SPENDING dengan format sekarang. Tombol EDIT membuka sheet budget untuk periode yang sedang dipilih di filter.
- **Hero card Home diganti**: kartu BALANCE (income − expense periode, bar `SPENT`) diganti kartu sisa per hari dengan bar perjalanan hari periode. Angka per hari tidak disamarkan. Sisa total, IN, dan OUT tetap mengikuti tombol mata.
- **Home dirapikan**: kartu ACCOUNTS dilipat jadi satu baris total secara default (status buka/tutup diingat), dan RECENT menampilkan 3 transaksi (dari 5).
- **Total budget** di sheet budget, dibandingkan dengan uang periode. Melewatinya diberi peringatan tapi tetap bisa disimpan.
- **Sheet budget melindungi isian**: menutup sheet yang berubah meminta konfirmasi, dan sheet ini tidak lagi bisa ditutup dengan digeser ke bawah.
- **Animasi buka dan tutup** untuk Show more, Show less, dan daftar rekening.
- **Tombol `000`** di semua field nominal hanya tampil saat field itu sedang diisi, supaya field kosong tidak terbaca bernilai 000.
- **Backup** mendapat tab Budgets. Backup lama tanpa tab ini tetap bisa direstore.
- **Forgot PIN** ikut menghapus budget.

Di luar scope:
- Tagihan yang dicadangkan (BILL), yaitu budget yang dipotong dari sisa per hari sebelum dibayar. Ditunda sampai ada pengeluaran besar yang pasti, seperti cicilan atau sewa.
- Perbandingan pengeluaran antar periode.

## Capabilities

### New Capabilities
- `period-budget`: sisa uang per hari dalam periode gaji, budget per kategori per periode beserta penyalinannya ke periode baru, dan cara keduanya ditampilkan serta diatur di Home.

### Modified Capabilities
- `amount-input`: tombol `000` hanya tampil saat field nominal sedang diisi.

## Impact

- **Database**: schema v3 → v5, tabel baru `budgets` (v4) dengan kolom `pace` (v5). v5 dipisah karena build debug v4 sudah pernah dijalankan di perangkat. Migrasi berjalan otomatis dan tidak mengubah data yang ada.
- **Feature baru** `features/budgets/` dengan empat lapisan (`data`, `domain`, `application`, `presentation`).
- **`salary_period`**: pembuatan periode baru memicu penyalinan budget; penghapusan periode ikut menghapus budget-nya.
- **`categories`**: penghapusan kategori ikut menghapus budget-nya (tabel tidak memakai foreign key, jadi pembersihan dilakukan eksplisit).
- **`dashboard`**: `TransactionSummaryCard` dan `ExpensesByCategoryCard` diganti; `dashboard_screen.dart` disusun ulang.
- **`accounts`**: `AccountsCard` mendapat mode terlipat; status buka/tutup disimpan lewat `CacheStore`.
- **`backup`**: `backup_serialization.dart` dan alur restore menangani tab Budgets.
- **`auth`**: `pin_reset_service` (wipe) ikut menghapus tabel `budgets`.
- **`core/widgets`**: perubahan tombol `000` di `PixelAmountField` berlaku di semua form; komponen baru `PixelExpandable`; `showPixelBottomSheet` mendapat opsi untuk mematikan geser (default tetap aktif).
- **Dokumentasi**: `CLAUDE.md` (schema v5, feature `budgets`), CHANGELOG, dan screenshot dashboard.
- Tidak ada dependency atau permission baru.
