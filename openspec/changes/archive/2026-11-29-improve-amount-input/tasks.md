# Tasks

## 1. Logika format dan controller nominal

- [x] 1.1 Ubah `ThousandsInputFormatter` supaya menjaga kursor berdasarkan jumlah digit di kanannya, menghapus digit di kiri saat backspace tepat setelah titik, membuang nol di depan, dan mengembalikan `oldValue` bila hasil lebih dari 12 digit; verifikasi dengan unit test baru `test/core/utils/thousands_input_formatter_test.dart` yang mencakup skenario sisip di tengah, backspace setelah titik, dan batas 12 digit dari spec
- [x] 1.2 Tambah `AmountEditingController` (`isNegative`, getter/setter `amount` bertanda, aksi `appendThousand`, penolakan nilai lebih dari 12 digit, `notifyListeners` saat tanda berubah); verifikasi dengan unit test `test/core/utils/amount_editing_controller_test.dart` untuk set/get negatif, `000` saat nol, dan penolakan di atas batas

## 2. Widget `PixelAmountField`

- [x] 2.1 Buat `lib/core/widgets/pixel_amount_field.dart` yang membungkus satu `TextFormField` dengan prefix `Rp `/`-Rp `, suffix tombol `000` dan clear opsional, toggle tanda bila `allowNegative`, serta opsi `validator`; verifikasi dengan widget test `test/core/widgets/pixel_amount_field_test.dart` untuk tombol `000`, toggle tanda yang mengubah prefix, dan tidak ada toggle saat `allowNegative` false
- [x] 2.2 Tambahkan `pixel_amount_field.dart` ke daftar `core/widgets/` di `CLAUDE.md`; verifikasi entri muncul di bagian Struktur Folder

## 3. Field nominal di accounts dan salary period

- [x] 3.1 Ganti field Opening Balance di `account_form_sheet.dart` dengan `PixelAmountField(allowNegative: true)` dan prefill dari `openingBalance` bertanda; verifikasi `account_form_sheet_test.dart` tetap lulus dan tambah test yang menyimpan rekening dengan saldo awal -500000 lewat toggle
- [x] 3.2 Ganti field Actual Balance di `adjust_balance_sheet.dart` dengan `PixelAmountField(allowNegative: true)`, prefill saldo negatif apa adanya, dan hitung selisih dari `amount`; verifikasi `adjust_balance_sheet_test.dart` tetap lulus dan tambah test untuk prefill `-Rp 200.000` dengan `No change` serta selisih `Difference: -Rp 150.000`
- [x] 3.3 Ganti field Salary Amount di `salary_period_form_sheet.dart` dengan `PixelAmountField`, prefill lewat format ribuan, dan simpan `null` bila kosong atau `amount` bila terisi (hapus `double.parse`); verifikasi dengan widget test baru `test/features/salary_period/salary_period_form_sheet_test.dart` untuk Salary Amount kosong dan `7.500.000`

## 4. Field nominal di form transaksi

- [x] 4.1 Ganti field Amount dan Admin Fee di `transaction_form_sheet.dart` dengan `PixelAmountField`; pindahkan `_setAmount`/`_bumpAmount` ke `AmountEditingController` sehingga stepper dan chip `+` menghormati batas 12 digit dan tidak turun di bawah nol; verifikasi `transaction_form_sheet_test.dart` tetap lulus dan tambah test chip `+5K` dari `10.000` menjadi `15.000`

## 5. Saran nominal dari riwayat

- [x] 5.1 Tambah `TransactionDao.frequentAmounts({type, since, limit})` sesuai query di design (filter tipe, tanpa baris biaya admin, `transaction_date >= since`, urut jumlah pakai lalu `MAX(id)`); verifikasi dengan test di `transaction_dao_test.dart` untuk urutan frekuensi, tie-break paling baru, pengecualian biaya admin, dan batas tanggal
- [x] 5.2 Tambah pass-through di `TransactionRepository` dan `TransactionService.frequentAmounts(type, {DateTime? today})` yang menghitung `since = today - 90 hari`; verifikasi dengan test di `transaction_service_test.dart` bahwa transaksi 91 hari lalu tidak ikut
- [x] 5.3 Tambah `frequentAmountsProvider` (`FutureProvider.family<List<double>, String>`) di `transaction_state.dart` yang me-watch `transactionsRevisionProvider`; verifikasi dengan test bahwa provider mengembalikan hasil baru setelah transaksi disimpan
- [x] 5.4 Buat widget baris chip saran di `features/transactions/presentation/screens/widgets/`, tampilkan di atas chip `+` dengan label tanpa `+`; tap mengganti nominal; sembunyikan saat kosong, loading, atau error; ikuti tipe transaksi terpilih; verifikasi dengan widget test di `transaction_form_sheet_test.dart` untuk urutan chip, tap yang mengganti `10.000` menjadi `25.000`, pergantian tipe expense ke income, dan baris tersembunyi tanpa riwayat

## 6. Verifikasi integrasi

- [x] 6.1 Jalankan `flutter analyze` dan `flutter test`; verifikasi tidak ada issue baru dan semua test lulus
- [x] 6.2 Jalankan app di perangkat/emulator layar kecil; verifikasi saat keyboard terbuka field Amount tidak tertutup, chip tetap bisa dijangkau dengan scroll, dan kelima field nominal berperilaku sama

## Workflow follow-up

- Archive change ini setelah review selesai, supaya `amount-input` masuk ke `openspec/specs/`.
