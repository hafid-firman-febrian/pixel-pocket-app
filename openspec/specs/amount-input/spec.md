# amount-input Specification

## Purpose

Mengatur cara pengguna memasukkan nominal uang di semua form Pixel Pocket, supaya pengisiannya cepat, bisa dikoreksi, dan berperilaku sama di setiap field nominal.

## Requirements

### Requirement: Format ribuan seragam
Setiap field nominal (Amount transaksi, Admin Fee, Opening Balance, Actual Balance, Salary Amount) SHALL menampilkan angka dengan titik sebagai pemisah ribuan selama pengguna mengetik, dan SHALL mengabaikan karakter selain digit.

#### Scenario: Mengetik nominal
- **WHEN** pengguna mengetik `8000000` di field nominal mana pun
- **THEN** field menampilkan `8.000.000`

#### Scenario: Salary Amount ikut berformat
- **WHEN** pengguna mengetik `7500000` di field Salary Amount
- **THEN** field menampilkan `7.500.000`

### Requirement: Kursor tetap di posisinya saat mengedit
Saat pengguna menyisipkan atau menghapus digit di tengah nominal, field SHALL menjaga kursor di posisi yang sama relatif terhadap digit di kanannya setelah format ribuan diterapkan ulang.

#### Scenario: Menyisipkan digit di tengah
- **GIVEN** field berisi `1.250.000` dan kursor tepat setelah digit `2`
- **WHEN** pengguna mengetik `9`
- **THEN** field menampilkan `12.950.000`
- **AND** kursor berada tepat setelah digit `9`

#### Scenario: Menghapus tepat setelah pemisah
- **GIVEN** field berisi `1.250.000` dan kursor tepat setelah titik pertama
- **WHEN** pengguna menekan backspace
- **THEN** digit `1` di kiri titik terhapus dan field menampilkan `250.000`
- **AND** kursor berada di awal angka

### Requirement: Batas 12 digit
Setiap field nominal SHALL menolak perubahan apa pun, baik dari ketikan, tombol `000`, chip, maupun stepper, yang membuat nominal lebih dari 12 digit; nominal sebelumnya tetap dipertahankan.

#### Scenario: Ketikan melebihi batas
- **GIVEN** field berisi `999.999.999.999`
- **WHEN** pengguna mengetik satu digit lagi
- **THEN** field tetap menampilkan `999.999.999.999`

### Requirement: Tombol 000
Setiap field nominal SHALL menyediakan tombol `000` yang menyambung tiga nol di belakang nominal. Tombol SHALL tampil hanya saat field tersebut sedang diisi. Tombol SHALL tidak berpengaruh saat nominal masih nol atau kosong.

#### Scenario: Menyambung tiga nol
- **GIVEN** field berisi `25` dan sedang diisi
- **WHEN** pengguna menekan tombol `000`
- **THEN** field menampilkan `25.000`

#### Scenario: Nominal masih nol
- **GIVEN** field berisi `0` dan sedang diisi
- **WHEN** pengguna menekan tombol `000`
- **THEN** field tetap menampilkan `0`

#### Scenario: Field tidak sedang diisi
- **WHEN** field nominal tidak sedang diisi, baik kosong maupun berisi
- **THEN** tombol `000` tidak tampil

#### Scenario: Pindah field
- **GIVEN** form punya dua field nominal
- **WHEN** pengguna pindah mengisi field yang lain
- **THEN** tombol `000` hanya tampil di field yang sedang diisi

#### Scenario: Setelah tombol ditekan
- **GIVEN** field sedang diisi
- **WHEN** pengguna menekan tombol `000`
- **THEN** field tetap sedang diisi dan tombol tetap tampil

### Requirement: Salary Amount tetap opsional
Field Salary Amount yang dikosongkan SHALL menyimpan periode gaji tanpa nominal gaji. Field yang berisi angka berformat SHALL menyimpan nilai angkanya.

#### Scenario: Salary Amount dikosongkan
- **WHEN** pengguna menyimpan periode gaji dengan Salary Amount kosong
- **THEN** periode tersimpan tanpa nominal gaji

#### Scenario: Salary Amount berformat
- **WHEN** pengguna menyimpan periode gaji dengan Salary Amount `7.500.000`
- **THEN** periode tersimpan dengan nominal gaji 7500000

### Requirement: Nominal negatif untuk saldo
Field Opening Balance dan Actual Balance SHALL menyediakan toggle tanda yang membalik nominal antara positif dan negatif, dan SHALL menampilkan nominal negatif dengan awalan `-Rp`. Field Amount transaksi, Admin Fee, dan Salary Amount MUST NOT menerima nilai negatif.

#### Scenario: Opening balance negatif
- **GIVEN** field Opening Balance berisi `500.000`
- **WHEN** pengguna menekan toggle tanda lalu menyimpan rekening
- **THEN** rekening tersimpan dengan saldo awal -500000

#### Scenario: Selisih Adjust Balance ke saldo negatif
- **GIVEN** saldo rekening saat ini Rp 100.000
- **WHEN** pengguna mengisi Actual Balance `50.000` dan menekan toggle tanda
- **THEN** teks selisih menampilkan `Difference: -Rp 150.000`

### Requirement: Saldo negatif yang ada ditampilkan apa adanya
Saat form Adjust Balance atau Edit Account dibuka untuk rekening bersaldo atau bersaldo awal negatif, field nominal SHALL terisi nilai negatif tersebut, bukan nol.

#### Scenario: Membuka Adjust Balance dengan saldo negatif
- **GIVEN** saldo rekening saat ini -Rp 200.000
- **WHEN** pengguna membuka Adjust Balance
- **THEN** field Actual Balance menampilkan `-Rp 200.000`
- **AND** teks selisih menampilkan `No change`

### Requirement: Saran nominal dari riwayat
Form transaksi SHALL menampilkan baris chip berisi hingga 4 nominal yang paling sering dipakai untuk tipe transaksi terpilih dalam 90 hari terakhir, diurutkan dari yang paling sering lalu yang paling baru dipakai. Baris biaya admin MUST NOT dihitung. Baris ini SHALL disembunyikan bila tidak ada riwayat.

#### Scenario: Riwayat expense
- **GIVEN** dalam 90 hari terakhir ada expense 25.000 sebanyak 5 kali, 15.000 sebanyak 3 kali, dan 12.000 sebanyak 1 kali
- **WHEN** pengguna membuka form transaksi bertipe expense
- **THEN** baris saran menampilkan chip `25.000`, `15.000`, `12.000` dengan urutan itu

#### Scenario: Ganti tipe transaksi
- **WHEN** pengguna mengganti tipe dari expense ke income
- **THEN** baris saran menampilkan nominal tersering untuk income

#### Scenario: Biaya admin tidak dihitung
- **GIVEN** satu-satunya expense dalam 90 hari terakhir adalah biaya admin 6.500 dari sebuah transfer
- **WHEN** pengguna membuka form transaksi bertipe expense
- **THEN** baris saran tidak ditampilkan

#### Scenario: Belum ada riwayat
- **GIVEN** belum ada transaksi bertipe terpilih dalam 90 hari terakhir
- **WHEN** pengguna membuka form transaksi
- **THEN** baris saran tidak ditampilkan dan chip `+5K`/`+10K`/`+50K`/`+100K` tetap tampil

### Requirement: Chip saran mengganti, chip tambah menambah
Menekan chip saran riwayat SHALL mengganti nominal dengan nilai chip. Menekan chip `+5K`/`+10K`/`+50K`/`+100K` SHALL menambahkan nilainya ke nominal saat ini, dan stepper -/+ SHALL mengubah nominal sebesar 1.000 tanpa turun di bawah nol.

#### Scenario: Tap chip saran
- **GIVEN** field Amount berisi `10.000`
- **WHEN** pengguna menekan chip saran `25.000`
- **THEN** field Amount menampilkan `25.000`

#### Scenario: Tap chip tambah
- **GIVEN** field Amount berisi `10.000`
- **WHEN** pengguna menekan chip `+5K`
- **THEN** field Amount menampilkan `15.000`
