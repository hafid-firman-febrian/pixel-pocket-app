# Spec Delta

## MODIFIED Requirements

### Requirement: Sisa per hari untuk periode berjalan
Untuk periode yang mencakup hari ini, sisa periode SHALL sama dengan basis dikurangi tabungan periode dan total expense periode, dan sisa per hari SHALL sama dengan sisa periode dibagi jumlah hari tersisa, dihitung dari hari ini sampai tanggal akhir periode, termasuk keduanya. Adjustment dan transfer yang tidak melibatkan rekening tabungan SHALL NOT mengurangi sisa.

#### Scenario: Pertengahan periode
- **GIVEN** periode 25 Nov – 24 Des, hari ini 16 Des, basis Rp 6.000.000, expense Rp 4.830.000, tanpa target tabungan dan tanpa transfer ke rekening tabungan
- **WHEN** Home menampilkan periode itu
- **THEN** tertulis 9 hari tersisa, sisa Rp 1.170.000, dan Rp 130.000 / day

#### Scenario: Hari terakhir periode
- **GIVEN** hari ini sama dengan tanggal akhir periode dan sisa Rp 80.000
- **WHEN** Home menampilkan periode itu
- **THEN** tertulis 1 hari tersisa dan Rp 80.000 / day

#### Scenario: Adjustment tidak mengubah sisa
- **GIVEN** sisa per hari periode berjalan Rp 130.000
- **WHEN** pengguna menyimpan Adjust balance pada sebuah rekening
- **THEN** sisa per hari tetap Rp 130.000

#### Scenario: Target tabungan disisihkan sejak awal
- **GIVEN** periode 25 Nov – 24 Des, hari ini 5 Des, basis Rp 8.500.000, expense Rp 3.000.000, target tabungan Rp 1.000.000, dan transfer bersih ke tabungan Rp 600.000
- **WHEN** Home menampilkan periode itu
- **THEN** tertulis 20 hari tersisa, sisa Rp 4.500.000, dan Rp 225.000 / day

#### Scenario: Mengambil tabungan di atas target
- **GIVEN** target tabungan Rp 1.000.000 dan transfer bersih ke tabungan Rp 1.500.000
- **WHEN** pengguna mentransfer Rp 300.000 dari rekening tabungan ke GoPay
- **THEN** sisa periode bertambah Rp 300.000

#### Scenario: Mengambil tabungan di bawah target
- **GIVEN** target tabungan Rp 1.000.000 dan transfer bersih ke tabungan Rp 1.000.000
- **WHEN** pengguna mentransfer Rp 300.000 dari rekening tabungan ke GoPay
- **THEN** sisa periode tidak berubah

### Requirement: Sisa periode yang minus
Bila sisa periode bernilai negatif, termasuk karena tabungan periode melebihi basis, Home SHALL menampilkan berapa sisa itu kurang, dengan warna peringatan, alih-alih angka per hari yang negatif.

#### Scenario: Pengeluaran melewati basis
- **GIVEN** basis Rp 6.000.000, tanpa tabungan, dan expense periode Rp 6.250.000
- **WHEN** Home menampilkan periode itu
- **THEN** hero card menampilkan bahwa pengeluaran lewat Rp 250.000 dalam warna peringatan
- **AND** tidak ada angka per hari yang negatif

#### Scenario: Target tabungan melebihi basis
- **GIVEN** basis Rp 1.000.000, target tabungan Rp 1.500.000, dan belum ada expense
- **WHEN** Home menampilkan periode itu
- **THEN** hero card menampilkan lewat Rp 500.000 dalam warna peringatan

### Requirement: Hero card mengikuti periode yang dipilih
Isi hero card SHALL mengikuti pilihan di filter periode Home: sisa per hari untuk periode berjalan, rata-rata expense per hari untuk periode yang sudah lewat, basis dikurangi tabungan periode lalu dibagi seluruh hari periode untuk periode yang belum mulai, dan ajakan membuat periode gaji bila tidak ada periode yang mencakup hari ini.

#### Scenario: Periode yang sudah lewat
- **GIVEN** filter memilih periode 30 hari yang sudah selesai dengan expense Rp 4.500.000
- **WHEN** Home menampilkan periode itu
- **THEN** hero card menampilkan rata-rata Rp 150.000 per hari, bukan sisa per hari

#### Scenario: Periode yang belum mulai
- **GIVEN** filter memilih periode 30 hari yang belum mulai, dengan Salary Amount Rp 6.000.000, tanpa target tabungan, dan belum ada transaksi
- **WHEN** Home menampilkan periode itu
- **THEN** hero card menampilkan Rp 200.000 per hari dan 30 hari

#### Scenario: Periode yang belum mulai dengan target tabungan
- **GIVEN** filter memilih periode 30 hari yang belum mulai, dengan Salary Amount Rp 6.000.000, target tabungan Rp 1.500.000, dan belum ada transaksi
- **WHEN** Home menampilkan periode itu
- **THEN** hero card menampilkan Rp 150.000 per hari dan 30 hari

#### Scenario: Tidak ada periode untuk hari ini
- **GIVEN** filter pada mode periode otomatis dan tidak ada periode gaji yang mencakup hari ini
- **WHEN** Home ditampilkan
- **THEN** hero card mengajak pengguna membuat periode gaji, dengan jalan ke Settings

#### Scenario: Semua periode
- **WHEN** filter memilih All Periods
- **THEN** hero card tidak menampilkan angka per hari

### Requirement: Total dibandingkan dengan uang periode
Bila basis periode lebih dari nol, sheet SHALL menampilkan basis, tabungan periode bila lebih dari nol, dan bagian yang belum dibudgetkan, yaitu basis dikurangi tabungan periode dan total. Tabungan periode di sheet SHALL memakai target yang sedang diisi. Bila bagian itu minus, sheet SHALL menampilkan kekurangannya dalam warna peringatan, dan budget SHALL tetap bisa disimpan. Semua nominal itu SHALL mengikuti tombol samarkan saldo.

#### Scenario: Masih ada yang belum dibudgetkan
- **GIVEN** basis periode Rp 6.000.000, tanpa tabungan, dan total budget Rp 1.200.000
- **WHEN** sheet budget ditampilkan
- **THEN** sheet menampilkan basis Rp 6.000.000 dan Rp 4.800.000 belum dibudgetkan

#### Scenario: Tabungan dikurangkan lebih dulu
- **GIVEN** basis periode Rp 8.500.000, total budget Rp 3.300.000, dan transfer bersih ke tabungan Rp 0
- **WHEN** pengguna mengisi SAVINGS Rp 1.000.000
- **THEN** sheet menampilkan tabungan Rp 1.000.000 dan Rp 4.200.000 belum dibudgetkan

#### Scenario: Seluruh basis dibudgetkan
- **GIVEN** total budget ditambah tabungan periode sama dengan basis periode
- **WHEN** sheet budget ditampilkan
- **THEN** tertulis Rp 0 belum dibudgetkan tanpa warna peringatan

#### Scenario: Total melewati basis
- **GIVEN** basis periode Rp 6.000.000 dan tabungan periode Rp 1.000.000
- **WHEN** total budget menjadi Rp 6.200.000
- **THEN** sheet menampilkan bahwa total lewat Rp 1.200.000 dalam warna peringatan
- **AND** budget tetap bisa disimpan

#### Scenario: Saldo tersamar
- **GIVEN** saldo dalam keadaan tersamar
- **WHEN** sheet budget ditampilkan
- **THEN** total terlihat, sedangkan basis, tabungan, bagian yang belum dibudgetkan, dan selisih tampil tersamar

#### Scenario: Basis nol
- **GIVEN** basis periode nol
- **WHEN** sheet budget ditampilkan
- **THEN** hanya total yang tampil
