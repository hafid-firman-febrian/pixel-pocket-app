# Proposal

## Why

Mengisi nominal adalah langkah yang paling sering dilakukan di Pixel Pocket, tapi pengalamannya kasar dan tidak seragam di lima field nominal: kursor selalu loncat ke ujung sehingga salah ketik di tengah tidak bisa dibetulkan langsung, form transaksi baru butuh tap ekstra sebelum bisa mengetik, nominal besar butuh banyak ketukan, saldo negatif tidak bisa diisi, dan field Salary Amount bahkan belum memakai pemisah ribuan. Perbaikan ini dikerjakan tanpa keypad custom dan tanpa kalkulator, supaya tetap kecil.

## What Changes

- Satu field nominal bersama dipakai di kelima tempat: Amount transaksi, Admin Fee transfer, Opening Balance rekening, Actual Balance (Adjust Balance), dan Salary Amount periode gaji.
- Posisi kursor dipertahankan saat mengedit di tengah angka; pemisah ribuan tetap diformat otomatis.
- Nominal dibatasi maksimal 12 digit.
- Tombol `000` di dalam field untuk menyambung tiga nol.
- Salary Amount memakai format ribuan yang sama; field kosong tetap berarti "tidak diisi".
- Opening Balance dan Actual Balance bisa bernilai negatif lewat tombol toggle tanda; Adjust Balance menampilkan saldo negatif yang ada dengan benar, bukan `0`.
- Baris chip baru di atas chip `+5K`/`+10K`/`+50K`/`+100K`: nominal yang paling sering dipakai untuk tipe transaksi yang sedang dipilih. Tap chip riwayat **mengganti** nominal; chip `+` tetap **menambah**. Stepper -/+ 1.000 tetap ada.

Di luar scope: kalkulator/operator (ditunda), keypad custom (dicoret).

## Capabilities

### New Capabilities
- `amount-input`: cara pengguna memasukkan nominal uang di form mana pun, mencakup format, pengeditan, batas, tanda negatif, dan saran nominal dari riwayat transaksi.

### Modified Capabilities
(tidak ada; belum ada spec di `openspec/specs/`)

## Impact

- `lib/core/widgets/`: widget field nominal baru.
- `lib/core/utils/thousands_input_formatter.dart`, `currency_formatter.dart`: logika kursor, batas digit, tanda negatif.
- `lib/features/transactions/`: `transaction_form_sheet.dart` (chip riwayat, field baru), plus query nominal tersering di DAO → repository → service → provider.
- `lib/features/accounts/`: `account_form_sheet.dart`, `adjust_balance_sheet.dart`.
- `lib/features/salary_period/`: `salary_period_form_sheet.dart`, termasuk parsing yang sekarang memakai `double.parse` langsung dan akan gagal pada teks berformat.
- Tidak ada perubahan skema database, dependency baru, atau format backup.
