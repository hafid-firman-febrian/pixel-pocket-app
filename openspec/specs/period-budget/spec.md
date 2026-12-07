# period-budget Specification

## Purpose

Membantu pengguna menjaga pengeluaran dalam satu periode gaji: menunjukkan berapa yang masih boleh dibelanjakan per hari dan seberapa dekat tiap kategori dengan batas budget-nya, langsung dari Home.

## Requirements

### Requirement: Basis uang periode
Basis uang sebuah periode SHALL sama dengan nilai terbesar antara Salary Amount periode itu dan total income periode itu. Salary Amount yang kosong SHALL dianggap nol. Hanya transaksi bertipe income yang dihitung sebagai income; transfer dan adjustment tidak dihitung.

#### Scenario: Gaji belum dicatat sebagai transaksi
- **GIVEN** periode dengan Salary Amount Rp 6.000.000 dan belum ada transaksi income
- **WHEN** basis periode dihitung
- **THEN** basisnya Rp 6.000.000

#### Scenario: Gaji dan bonus sudah dicatat
- **GIVEN** periode dengan Salary Amount Rp 6.000.000 dan income tercatat Rp 6.500.000
- **WHEN** basis periode dihitung
- **THEN** basisnya Rp 6.500.000, bukan Rp 12.500.000

#### Scenario: Salary Amount kosong
- **GIVEN** periode tanpa Salary Amount dan income tercatat Rp 5.000.000
- **WHEN** basis periode dihitung
- **THEN** basisnya Rp 5.000.000

#### Scenario: Transfer tidak menambah basis
- **GIVEN** periode tanpa Salary Amount, income Rp 5.000.000, dan transfer masuk antar-rekening Rp 1.000.000
- **WHEN** basis periode dihitung
- **THEN** basisnya Rp 5.000.000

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

### Requirement: Privasi angka di hero card
Angka per hari SHALL selalu terlihat. Sisa periode, total income, dan total expense di hero card SHALL mengikuti tombol tampil/samarkan saldo yang sudah ada, yang secara default menyamarkan.

#### Scenario: Home dibuka dalam keadaan tersamar
- **GIVEN** saldo dalam keadaan tersamar
- **WHEN** Home ditampilkan untuk periode berjalan
- **THEN** angka per hari terlihat
- **AND** sisa periode, income, dan expense tampil tersamar

#### Scenario: Pengguna membuka samaran
- **WHEN** pengguna menekan tombol mata
- **THEN** sisa periode, income, dan expense tampil sebagai nominal

### Requirement: Budget per kategori per periode
Pengguna SHALL dapat memberi satu nominal budget lebih dari nol untuk tiap kategori expense dalam satu periode gaji. Budget bersifat opsional; kategori tanpa budget tetap dihitung dalam sisa per hari. Kategori income SHALL NOT dapat diberi budget.

#### Scenario: Menyimpan budget
- **GIVEN** periode November dipilih di filter
- **WHEN** pengguna mengisi Meal Rp 900.000 dan Coffee Rp 300.000 di sheet budget lalu menyimpan
- **THEN** periode November punya budget Meal Rp 900.000 dan Coffee Rp 300.000
- **AND** periode lain tidak berubah

#### Scenario: Mengosongkan budget
- **GIVEN** Coffee punya budget Rp 300.000 di periode November
- **WHEN** pengguna mengosongkan nominal Coffee lalu menyimpan
- **THEN** Coffee tidak lagi punya budget di periode November

#### Scenario: Budget tidak mengubah sisa per hari
- **GIVEN** sisa per hari periode berjalan Rp 130.000
- **WHEN** pengguna menambahkan budget Groceries Rp 600.000
- **THEN** sisa per hari tetap Rp 130.000

### Requirement: Pilihan pace per budget
Setiap budget SHALL punya satu pace: None, Weekly, atau Daily, dengan default None. Sheet budget SHALL menampilkan pilihan pace hanya untuk kategori yang nominalnya diisi. Mengosongkan nominal SHALL menghapus budget beserta pace-nya.

#### Scenario: Budget baru tanpa memilih pace
- **WHEN** pengguna mengisi Coffee Rp 400.000 lalu menyimpan tanpa menyentuh pilihan pace
- **THEN** budget Coffee tersimpan dengan pace None

#### Scenario: Pilihan muncul setelah nominal diisi
- **GIVEN** kolom Transport kosong di sheet budget
- **WHEN** pengguna mengisi nominal Transport
- **THEN** pilihan pace Transport muncul

#### Scenario: Menyimpan pace
- **WHEN** pengguna memilih Daily untuk Meal lalu menyimpan
- **THEN** sheet budget yang dibuka lagi menampilkan Meal dengan pace Daily

#### Scenario: Mengosongkan nominal
- **GIVEN** Meal punya budget dengan pace Daily
- **WHEN** pengguna mengosongkan nominal Meal lalu menyimpan
- **THEN** Meal tidak lagi punya budget, dan pilihan pace-nya kembali ke None bila nominalnya diisi lagi nanti

### Requirement: Budget disalin ke periode baru
Saat periode gaji baru dibuat, semua budget dari periode dengan tanggal mulai terdekat sebelum tanggal mulai periode baru SHALL disalin ke periode baru, beserta pace-nya. Mengedit periode yang sudah ada SHALL NOT menyalin budget.

#### Scenario: Membuat periode berikutnya
- **GIVEN** periode November punya budget Meal Rp 900.000 dan Coffee Rp 300.000
- **WHEN** pengguna membuat periode Desember yang mulai setelah November
- **THEN** periode Desember punya budget Meal Rp 900.000 dan Coffee Rp 300.000

#### Scenario: Pace ikut tersalin
- **GIVEN** periode November punya budget Meal dengan pace Daily dan Groceries dengan pace Weekly
- **WHEN** pengguna membuat periode Desember yang mulai setelah November
- **THEN** budget Meal Desember berpace Daily dan Groceries berpace Weekly

#### Scenario: Budget periode baru bisa diubah sendiri
- **GIVEN** budget Desember disalin dari November
- **WHEN** pengguna mengubah budget Meal Desember jadi Rp 1.000.000
- **THEN** budget Meal November tetap Rp 900.000

#### Scenario: Periode pertama
- **GIVEN** belum ada periode yang mulai sebelum periode baru
- **WHEN** pengguna membuat periode itu
- **THEN** periode itu tidak punya budget

### Requirement: Budget mengikuti umur periode dan kategorinya
Menghapus periode gaji SHALL menghapus semua budget periode itu. Menghapus kategori SHALL menghapus semua budget kategori itu di setiap periode.

#### Scenario: Periode dihapus
- **WHEN** pengguna menghapus periode November
- **THEN** budget November ikut terhapus dan budget periode lain tidak berubah

#### Scenario: Kategori dihapus
- **GIVEN** Coffee punya budget di November dan Desember
- **WHEN** pengguna menghapus kategori Coffee
- **THEN** tidak ada lagi budget Coffee di periode mana pun

### Requirement: Kartu BUDGET di Home
Kartu BUDGET SHALL menggantikan EXPENSES BY CATEGORY dan menampilkan expense periode terpilih per kategori dalam dua bagian: kategori ber-budget di atas, diurutkan dari persentase terpakai tertinggi, dan kategori tanpa budget di bagian OTHER SPENDING dengan nominal dan porsi dari total expense. Menekan baris mana pun SHALL membuka daftar transaksi kategori itu.

#### Scenario: Periode dengan budget
- **GIVEN** periode terpilih punya budget Meal (72% terpakai) dan Coffee (41% terpakai), dan ada expense Transport tanpa budget
- **WHEN** Home ditampilkan
- **THEN** Meal tampil di atas Coffee pada bagian budget
- **AND** Transport tampil di OTHER SPENDING

#### Scenario: Periode tanpa budget
- **GIVEN** periode terpilih tidak punya budget
- **WHEN** Home ditampilkan
- **THEN** kartu menampilkan tombol SET BUDGET di atas daftar expense per kategori

#### Scenario: Semua periode
- **WHEN** filter memilih All Periods
- **THEN** kartu tidak menampilkan bagian budget maupun tombol EDIT atau SET BUDGET
- **AND** tetap menampilkan expense per kategori

### Requirement: Bar budget dan penanda pace
Setiap kategori ber-budget SHALL menampilkan bar expense terhadap budget. Penanda pace SHALL tampil hanya untuk budget berpace Daily atau Weekly, di periode berjalan, selama terpakai di bawah 100%. Kategori yang melewati budget SHALL tampil dengan warna peringatan dan selisihnya, apa pun pace-nya.

#### Scenario: Pace None
- **GIVEN** periode berjalan di hari ke-5 dari 30 dan Coffee berpace None terpakai 75% dari budget
- **WHEN** Home ditampilkan
- **THEN** bar Coffee terisi 75% tanpa penanda

#### Scenario: Pace Daily lebih cepat dari jadwal
- **GIVEN** periode berjalan di hari ke-10 dari 30 dan Meal berpace Daily terpakai 60% dari budget
- **WHEN** Home ditampilkan
- **THEN** bar Meal terisi 60% dengan penanda di sekitar 33%

#### Scenario: Pace pada periode yang tidak berjalan
- **GIVEN** filter memilih periode yang sudah lewat atau belum mulai, dengan Meal berpace Daily
- **WHEN** Home ditampilkan
- **THEN** bar Meal tampil tanpa penanda

#### Scenario: Melewati budget
- **GIVEN** Meal punya budget Rp 900.000 berpace Daily dan expense Meal Rp 1.000.000
- **WHEN** Home ditampilkan
- **THEN** bar Meal penuh dalam warna peringatan dan menampilkan lewat Rp 100.000
- **AND** penanda pace tidak tampil di bar Meal

### Requirement: Posisi penanda mingguan
Untuk budget berpace Weekly, penanda SHALL berada di posisi hari terakhir minggu berjalan dibagi jumlah hari periode, paling jauh 100%. Minggu SHALL dihitung per 7 hari sejak tanggal mulai periode, bukan sejak hari Senin. Jatah yang tidak terpakai terbawa ke minggu berikutnya karena penanda bersifat kumulatif.

#### Scenario: Minggu pertama
- **GIVEN** periode 30 hari di hari ke-5
- **WHEN** Home menampilkan budget berpace Weekly
- **THEN** penanda berada di sekitar 23%

#### Scenario: Hari terakhir dan hari pertama minggu
- **GIVEN** periode 30 hari
- **WHEN** hari berganti dari hari ke-7 ke hari ke-8
- **THEN** penanda pindah dari sekitar 23% ke sekitar 47%

#### Scenario: Pertengahan minggu kedua
- **GIVEN** periode 30 hari di hari ke-10
- **WHEN** Home menampilkan budget berpace Weekly
- **THEN** penanda berada di sekitar 47%

#### Scenario: Sisa hari di akhir periode
- **GIVEN** periode 30 hari di hari ke-29
- **WHEN** Home menampilkan budget berpace Weekly
- **THEN** penanda berada di 100%

### Requirement: Mengatur budget dari Home
Tombol EDIT atau SET BUDGET di kartu BUDGET SHALL membuka sheet budget untuk periode yang sedang dipilih di filter, berisi semua kategori expense dengan kolom nominal. Kategori yang sudah ber-budget SHALL tampil lebih dulu.

#### Scenario: Mengatur budget periode depan
- **GIVEN** periode Desember sudah dibuat tapi belum mulai
- **WHEN** pengguna memilih Desember di filter lalu menekan EDIT
- **THEN** sheet budget menampilkan budget Desember dan menyimpan perubahan ke Desember

### Requirement: Kartu ACCOUNTS terlipat
Kartu ACCOUNTS di Home SHALL tampil terlipat secara default sebagai satu baris berisi total saldo dan jumlah rekening aktif. Menekan baris itu SHALL membuka atau menutup daftar rekening. Status terakhir SHALL diingat saat app dibuka lagi. Total saldo SHALL mengikuti tombol samarkan saldo.

#### Scenario: Pertama kali membuka Home
- **GIVEN** ada 5 rekening aktif
- **WHEN** Home ditampilkan untuk pertama kali setelah update
- **THEN** kartu ACCOUNTS tampil sebagai satu baris berisi total dan angka 5

#### Scenario: Status buka diingat
- **GIVEN** pengguna membuka daftar rekening
- **WHEN** app ditutup lalu dibuka lagi
- **THEN** daftar rekening tetap terbuka

### Requirement: RECENT menampilkan tiga transaksi
Bagian RECENT di Home SHALL menampilkan paling banyak 3 transaksi terbaru dari periode terpilih.

#### Scenario: Periode dengan banyak transaksi
- **GIVEN** periode terpilih punya 40 transaksi
- **WHEN** Home ditampilkan
- **THEN** RECENT menampilkan 3 transaksi terbaru dan tautan SEE ALL

### Requirement: Budget ikut backup dan restore
Backup ke Google Sheets SHALL menyertakan semua budget beserta pace-nya. Restore SHALL mengganti budget di perangkat dengan budget dari backup; data pace yang kosong atau tidak dikenal SHALL menjadi None. Restore dari backup yang dibuat sebelum fitur budget SHALL berhasil dan meninggalkan perangkat tanpa budget.

#### Scenario: Backup lalu restore
- **GIVEN** periode November punya budget Meal Rp 900.000
- **WHEN** pengguna melakukan backup lalu restore dari backup itu di perangkat lain
- **THEN** periode November di perangkat itu punya budget Meal Rp 900.000

#### Scenario: Pace ikut di-backup
- **GIVEN** budget Meal berpace Daily
- **WHEN** pengguna melakukan backup lalu restore dari backup itu
- **THEN** budget Meal tetap berpace Daily

#### Scenario: Backup tanpa data pace
- **GIVEN** backup punya budget tanpa data pace
- **WHEN** pengguna melakukan restore dari backup itu
- **THEN** budget itu direstore dengan pace None

#### Scenario: Restore backup lama
- **GIVEN** backup dibuat oleh versi sebelum fitur budget
- **WHEN** pengguna melakukan restore dari backup itu
- **THEN** restore berhasil dan tidak ada budget di perangkat

### Requirement: Forgot PIN menghapus budget
Penghapusan data lewat Forgot PIN SHALL ikut menghapus semua budget.

#### Scenario: Reset lewat Forgot PIN
- **GIVEN** ada budget di beberapa periode
- **WHEN** pengguna menyelesaikan Forgot PIN
- **THEN** tidak ada budget yang tersisa

### Requirement: Total budget di sheet
Sheet budget SHALL menampilkan jumlah semua nominal budget yang diisi dan memperbaruinya selama pengguna mengetik. Total SHALL tetap terlihat saat daftar kategori di-scroll, dan SHALL NOT disamarkan.

#### Scenario: Total mengikuti ketikan
- **GIVEN** sheet budget menampilkan total Rp 1.200.000
- **WHEN** pengguna mengisi Transport Rp 250.000
- **THEN** total menjadi Rp 1.450.000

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

### Requirement: Perubahan yang belum disimpan dilindungi
Menutup sheet budget SHALL meminta konfirmasi bila budget yang akan tersimpan (nominal lebih dari nol beserta pace-nya) berbeda dari saat sheet dibuka. Pengguna SHALL dapat melanjutkan mengisi atau membuang perubahan. Menutup dialog tanpa memilih SHALL berarti melanjutkan mengisi.

#### Scenario: Tidak ada perubahan
- **GIVEN** sheet budget belum diubah
- **WHEN** pengguna menutupnya
- **THEN** sheet langsung tertutup

#### Scenario: Ada perubahan
- **GIVEN** pengguna mengubah nominal atau pace sebuah budget
- **WHEN** pengguna menekan tombol tutup atau tombol back
- **THEN** konfirmasi tampil dan sheet tetap terbuka

#### Scenario: Melanjutkan mengisi
- **GIVEN** konfirmasi sedang tampil
- **WHEN** pengguna memilih melanjutkan mengisi atau menutup dialog tanpa memilih
- **THEN** sheet tetap terbuka dengan isiannya

#### Scenario: Membuang perubahan
- **GIVEN** konfirmasi sedang tampil
- **WHEN** pengguna memilih membuang perubahan
- **THEN** sheet tertutup dan tidak ada yang tersimpan

#### Scenario: Kembali ke nilai semula
- **GIVEN** pengguna mengubah sebuah budget lalu mengembalikan nominal dan pace-nya
- **WHEN** pengguna menutup sheet
- **THEN** sheet tertutup tanpa konfirmasi

#### Scenario: Baris yang tidak akan tersimpan
- **GIVEN** pengguna mengisi kategori tanpa budget, memilih pace, lalu mengosongkan nominalnya
- **WHEN** pengguna menutup sheet
- **THEN** sheet tertutup tanpa konfirmasi

#### Scenario: Menyimpan perubahan
- **WHEN** pengguna menyimpan perubahan
- **THEN** sheet tertutup tanpa konfirmasi

### Requirement: Sheet budget tidak ditutup dengan digeser
Sheet budget SHALL NOT tertutup saat digeser ke bawah, ada perubahan atau tidak.

#### Scenario: Header digeser ke bawah
- **WHEN** pengguna menggeser header sheet budget ke bawah
- **THEN** sheet tetap terbuka beserta isiannya

### Requirement: Animasi buka dan tutup
Baris tambahan di kartu BUDGET dan daftar rekening di kartu ACCOUNTS SHALL membuka dan menutup dengan animasi singkat, dan ikon panahnya SHALL berputar mengikutinya.

#### Scenario: Membuka
- **WHEN** pengguna membuka baris tambahan atau daftar rekening
- **THEN** isinya muncul bertahap dan ikon panah berputar

#### Scenario: Menutup
- **WHEN** pengguna menutupnya
- **THEN** isinya tetap terlihat selama animasi, lalu hilang
