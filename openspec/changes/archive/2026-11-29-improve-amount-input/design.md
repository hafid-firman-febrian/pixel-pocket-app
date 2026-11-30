# Design

## Context

Motivasi ada di proposal.md, perilaku yang diminta ada di `specs/amount-input/spec.md`.

Kondisi kode sekarang:

- Empat field nominal merakit `TextFormField`/`TextField` sendiri dengan `ThousandsInputFormatter` (`core/utils/thousands_input_formatter.dart`). Formatter itu memformat ulang seluruh teks dan selalu memindahkan kursor ke ujung.
- Field kelima, Salary Amount (`salary_period_form_sheet.dart`), memakai `FilteringTextInputFormatter.digitsOnly` dan menyimpan lewat `double.parse(amountText)`, yang akan gagal pada teks berformat `7.500.000`.
- Semua pemanggil membaca nilai dengan `CurrencyFormatter.parse(controller.text)`. Prefill Opening Balance dan Actual Balance memakai `x > 0 ? input(x) : '0'`, sehingga nilai negatif hilang jadi `0`.
- Logika chip dan stepper di form transaksi (`_setAmount`, `_bumpAmount`, `_quickAmounts`) hidup di state sheet.
- Pola "riwayat jadi default" sudah ada: `AccountDao.lastUsedAccountId` diteruskan sampai `lastUsedAccountIdProvider`, yang me-watch `transactionsRevisionProvider`. Revision itu dinaikkan setelah create/edit/delete transaksi, adjust balance, reset PIN, dan restore backup.
- `transactions.transaction_date` disimpan sebagai teks `YYYY-MM-DD`, jadi perbandingan leksikal sama dengan perbandingan tanggal.

## Goals / Non-Goals

**Goals:**
- Satu tempat yang memiliki perilaku field nominal, sehingga kelima field tidak bisa berbeda lagi.
- Logika format, kursor, dan batas digit bisa diuji sebagai fungsi murni tanpa widget.
- Query nominal tersering mengikuti lapisan DAO → repository → service → state yang sudah dipakai.

**Non-Goals:**
- Tidak mengubah skema database, format backup, atau `TransactionModel`.
- Tidak menyentuh tampilan nominal di luar field input (list, dashboard, chart).
- Tidak mengganti keyboard sistem.

## Decisions

### 1. `PixelAmountField` di `core/widgets/` + `AmountEditingController`

Widget baru membungkus `TextFormField` dan dipakai kelima field. Opsinya: `allowNegative`, `showClear`, `validator`. Tombol `000` dan tombol clear tampil sebagai suffix; toggle tanda tampil sebagai tombol di kiri field hanya bila `allowNegative`.

Nilai dipegang `AmountEditingController extends TextEditingController`, yang menambah `isNegative` dan getter/setter `amount` (double bertanda). Teks controller hanya berisi digit berformat; tanda disimpan terpisah dan ditampilkan lewat `prefixText` (`-Rp ` atau `Rp `). Setter `amount` dan aksi programatik (`000`, chip, stepper) menolak nilai lebih dari 12 digit.

Pemanggil mengganti `CurrencyFormatter.parse(_c.text)` dengan `_c.amount`. Karena controller tetap `TextEditingController`, `ValueListenableBuilder` yang sudah ada (tombol clear, teks selisih Adjust Balance) tetap bekerja; toggle tanda memanggil `notifyListeners`.

*Alternatif:* menyimpan `-` di dalam teks (`-500.000`). Ditolak karena tampilannya jadi `Rp -500.000`, berbeda dari format `-Rp 25.000` yang sudah dipakai teks selisih Adjust Balance, dan keyboard angka iOS tidak punya tombol `-`.

*Alternatif:* memperbaiki tiap field di tempat. Ditolak karena itulah asal ketidakseragaman sekarang.

### 2. Kursor dihitung dari digit di kanannya

`ThousandsInputFormatter` menghitung jumlah digit di kanan kursor pada `newValue`, memformat ulang, lalu menaruh kursor sehingga jumlah digit di kanannya sama. Kasus khusus: bila old → new hanya menghapus satu `.` (digit tidak berubah), formatter menghapus digit di kiri titik itu. Tanpa ini, backspace setelah titik terlihat tidak melakukan apa-apa. Bila hasil melebihi 12 digit, formatter mengembalikan `oldValue`.

Logika ini ditaruh di formatter (fungsi murni) supaya bisa diuji per kasus tanpa `WidgetTester`.

### 3. Query nominal tersering di `TransactionDao`

Method baru `frequentAmounts({required String type, required String since, int limit = 4})`:

```
SELECT amount, COUNT(*) AS uses, MAX(id) AS last_id
FROM transactions
WHERE transaction_type = :type
  AND linked_transaction_id IS NULL
  AND transaction_date >= :since
GROUP BY amount
ORDER BY uses DESC, last_id DESC
LIMIT :limit
```

Tie-break `MAX(id)` (paling baru dicatat) mengikuti `lastUsedAccountId` yang juga mengurutkan berdasarkan `id`. `linked_transaction_id IS NULL` membuang baris biaya admin.

`TransactionService.frequentAmounts(type, {DateTime? today})` menghitung `since = today - 90 hari`. Batas 90 hari adalah aturan bisnis, jadi tinggal di service, bukan DAO. Parameter `today` mengikuti pola `AccountService.adjustBalance` supaya bisa diuji. Repository hanya pass-through.

### 4. `frequentAmountsProvider` me-watch revision

`FutureProvider.family<List<double>, String>` (key = tipe transaksi) di `transaction_state.dart`, me-watch `transactionsRevisionProvider` seperti `lastUsedAccountIdProvider`. Karena revision sudah dinaikkan setelah simpan/hapus transaksi, reset PIN, dan restore, tidak perlu menambah `ref.invalidate` di `pin_controller` atau `backup_controller`.

### 5. Dua baris chip di form transaksi

Baris saran (label `CurrencyFormatter.input`, misalnya `25.000`, tanpa `+`) berada di atas baris `+5K`…`+100K`. Ketiadaan `+` adalah pembeda visual antara "ganti" dan "tambah". Baris saran tampil juga saat mengedit transaksi, sama seperti chip statis sekarang, dan disembunyikan saat provider kosong, loading, atau error. Kegagalan query saran tidak boleh mengganggu form.

Baris saran dibuat sebagai widget lokal di `features/transactions/presentation/screens/widgets/`, karena hanya dipakai form transaksi.

## Risks / Trade-offs

- [Test yang ada memakai `find.byType(TextFormField).at(i)` dan `find.byType(TextField)`] → `PixelAmountField` membungkus tepat satu `TextFormField` dan tombol suffix bukan text field, jadi indeks tetap valid. Jalankan suite yang ada sebagai regresi.
- [Nominal transaksi lama bisa pecahan (dari restore atau data lama), sehingga `GROUP BY amount` memisahkan 25000.0 dan 25000.4] → dibiarkan. App hanya mencatat rupiah bulat sejak awal, jadi dampaknya kosmetik.
- [Chip tambah di dekat batas 12 digit] → aksi ditolak dan nilai tidak berubah. Tidak ada snackbar, karena kasus ini praktis tidak terjadi.

## Migration Plan

Tidak ada migrasi data. Rollback cukup dengan revert commit; tidak ada perubahan skema atau format yang tertinggal.
