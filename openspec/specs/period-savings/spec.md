# period-savings Specification

## Purpose

Membantu pengguna menyisihkan tabungan tiap periode gaji: menandai rekening tabungan, mengatur target tabungan per periode, dan memastikan uang yang disisihkan tidak terbaca sebagai uang yang boleh dibelanjakan.

## Requirements

### Requirement: Menandai rekening tabungan
Form rekening SHALL menyediakan pilihan Savings account untuk menandai rekening sebagai rekening tabungan. Rekening baru dan rekening yang ada sebelum fitur ini SHALL tidak ditandai. Lebih dari satu rekening SHALL dapat ditandai.

#### Scenario: Menandai rekening
- **GIVEN** rekening Jago belum ditandai
- **WHEN** pengguna menyalakan Savings account di form rekening Jago lalu menyimpan
- **THEN** Jago tercatat sebagai rekening tabungan
- **AND** form rekening Jago yang dibuka lagi menampilkan Savings account menyala

#### Scenario: Rekening lama setelah update
- **GIVEN** rekening dibuat sebelum fitur tabungan
- **WHEN** app diperbarui
- **THEN** rekening itu tidak ditandai sebagai rekening tabungan

#### Scenario: Dua rekening tabungan
- **WHEN** pengguna menandai Jago dan BCA Tabungan sebagai rekening tabungan
- **THEN** keduanya tercatat sebagai rekening tabungan

### Requirement: Transfer bersih ke tabungan
Transfer bersih ke tabungan sebuah periode SHALL sama dengan jumlah transfer dari rekening non-tabungan ke rekening tabungan dikurangi jumlah transfer dari rekening tabungan ke rekening non-tabungan, untuk transfer bertanggal di dalam periode itu. Transfer antar dua rekening tabungan dan antar dua rekening non-tabungan SHALL NOT dihitung. Biaya admin transfer SHALL tetap dihitung sebagai expense.

#### Scenario: Menabung lalu mengambil
- **GIVEN** dalam periode Desember ada transfer GoPay ke Jago Rp 1.500.000 dan Jago ke GoPay Rp 300.000, dengan Jago rekening tabungan
- **WHEN** transfer bersih Desember dihitung
- **THEN** hasilnya Rp 1.200.000

#### Scenario: Antar rekening tabungan
- **GIVEN** Jago dan BCA Tabungan sama-sama rekening tabungan
- **WHEN** pengguna mentransfer Rp 500.000 dari Jago ke BCA Tabungan
- **THEN** transfer bersih periode itu tidak berubah

#### Scenario: Biaya admin transfer ke tabungan
- **WHEN** pengguna mentransfer Rp 1.000.000 dari BCA ke Jago dengan biaya admin Rp 2.500
- **THEN** transfer bersih bertambah Rp 1.000.000
- **AND** expense periode bertambah Rp 2.500

#### Scenario: Transfer di luar periode
- **GIVEN** transfer ke Jago Rp 1.000.000 bertanggal di periode November
- **WHEN** transfer bersih Desember dihitung
- **THEN** transfer itu tidak dihitung

#### Scenario: Penanda berubah
- **GIVEN** ada transfer ke Jago Rp 1.000.000 di periode Desember dan Jago belum ditandai
- **WHEN** pengguna menandai Jago sebagai rekening tabungan
- **THEN** transfer bersih Desember menjadi Rp 1.000.000

### Requirement: Tabungan periode
Tabungan sebuah periode SHALL sama dengan nilai terbesar antara target tabungan periode itu dan transfer bersih ke tabungan periode itu. Target yang tidak diisi SHALL dianggap nol, sehingga tabungan periode tanpa target sama dengan transfer bersih bila positif, dan nol bila tidak.

#### Scenario: Belum menabung
- **GIVEN** target tabungan Rp 1.000.000 dan transfer bersih Rp 0
- **WHEN** tabungan periode dihitung
- **THEN** hasilnya Rp 1.000.000

#### Scenario: Menabung lebih dari target
- **GIVEN** target tabungan Rp 1.000.000 dan transfer bersih Rp 1.500.000
- **WHEN** tabungan periode dihitung
- **THEN** hasilnya Rp 1.500.000

#### Scenario: Mengambil tabungan di bawah target
- **GIVEN** target tabungan Rp 1.000.000 dan transfer bersih Rp 700.000 setelah pengguna mengambil Rp 300.000
- **WHEN** tabungan periode dihitung
- **THEN** hasilnya tetap Rp 1.000.000

#### Scenario: Tanpa target
- **GIVEN** periode tanpa target tabungan dan transfer bersih Rp 400.000
- **WHEN** tabungan periode dihitung
- **THEN** hasilnya Rp 400.000

#### Scenario: Tanpa target dan mengambil tabungan
- **GIVEN** periode tanpa target tabungan dan transfer bersih minus Rp 300.000
- **WHEN** tabungan periode dihitung
- **THEN** hasilnya Rp 0

### Requirement: Mengatur target tabungan
Sheet budget SHALL menampilkan kolom nominal SAVINGS di atas daftar kategori untuk periode yang sedang dibuka. Menyimpan sheet SHALL menyimpan target tabungan periode itu. Mengosongkan kolom SAVINGS SHALL menghapus target periode itu. Mengubah target SHALL dihitung sebagai perubahan yang belum disimpan.

#### Scenario: Menyimpan target
- **GIVEN** sheet budget periode Desember dibuka
- **WHEN** pengguna mengisi SAVINGS Rp 1.000.000 lalu menyimpan
- **THEN** periode Desember punya target tabungan Rp 1.000.000
- **AND** periode lain tidak berubah

#### Scenario: Mengosongkan target
- **GIVEN** periode Desember punya target tabungan Rp 1.000.000
- **WHEN** pengguna mengosongkan SAVINGS lalu menyimpan
- **THEN** periode Desember tidak punya target tabungan

#### Scenario: Menutup sheet setelah mengubah target
- **GIVEN** pengguna mengubah SAVINGS tanpa menyimpan
- **WHEN** pengguna menutup sheet
- **THEN** konfirmasi perubahan yang belum disimpan tampil

### Requirement: Target tabungan mengikuti periode
Saat periode gaji baru dibuat, target tabungan dari periode yang budget-nya disalin SHALL ikut disalin. Mengedit periode yang ada SHALL NOT menyalin target. Menghapus periode SHALL menghapus target tabungannya.

#### Scenario: Membuat periode berikutnya
- **GIVEN** periode November punya target tabungan Rp 1.000.000
- **WHEN** pengguna membuat periode Desember yang mulai setelah November
- **THEN** periode Desember punya target tabungan Rp 1.000.000

#### Scenario: Mengubah target periode baru
- **GIVEN** target Desember disalin dari November
- **WHEN** pengguna mengubah target Desember menjadi Rp 1.500.000
- **THEN** target November tetap Rp 1.000.000

#### Scenario: Periode dihapus
- **WHEN** pengguna menghapus periode November
- **THEN** target tabungan November ikut terhapus dan target periode lain tidak berubah

### Requirement: Baris SAVINGS di hero card
Hero card SHALL menampilkan baris SAVINGS berisi transfer bersih ke tabungan periode terpilih, ditambah target bila ada, misalnya Rp 600.000 of Rp 1.000.000. Nominal SHALL berwarna hijau bila transfer bersih mencapai target. Baris SHALL tampil hanya bila periode punya target atau transfer bersihnya lebih dari nol, dan SHALL NOT tampil untuk All Periods. Nominal di baris itu SHALL mengikuti tombol samarkan saldo.

#### Scenario: Sebagian target tercapai
- **GIVEN** target tabungan Rp 1.000.000 dan transfer bersih Rp 600.000
- **WHEN** Home menampilkan periode itu dengan saldo tidak tersamar
- **THEN** baris SAVINGS menampilkan Rp 600.000 of Rp 1.000.000 tanpa warna hijau

#### Scenario: Target tercapai
- **GIVEN** target tabungan Rp 1.000.000 dan transfer bersih Rp 1.000.000
- **WHEN** Home menampilkan periode itu
- **THEN** nominal di baris SAVINGS berwarna hijau

#### Scenario: Tanpa target dan tanpa transfer
- **GIVEN** periode tanpa target tabungan dan tanpa transfer ke rekening tabungan
- **WHEN** Home menampilkan periode itu
- **THEN** baris SAVINGS tidak tampil

#### Scenario: Tanpa target tapi ada transfer
- **GIVEN** periode tanpa target tabungan dan transfer bersih Rp 400.000
- **WHEN** Home menampilkan periode itu
- **THEN** baris SAVINGS menampilkan Rp 400.000 tanpa target

#### Scenario: Saldo tersamar
- **GIVEN** saldo dalam keadaan tersamar dan periode punya target tabungan
- **WHEN** Home ditampilkan
- **THEN** nominal di baris SAVINGS tampil tersamar dan angka per hari tetap terlihat

#### Scenario: Semua periode
- **WHEN** filter memilih All Periods
- **THEN** baris SAVINGS tidak tampil

### Requirement: Tabungan ikut backup dan restore
Backup ke Google Sheets SHALL menyertakan penanda rekening tabungan dan target tabungan tiap periode. Restore SHALL mengganti keduanya dengan isi backup. Restore dari backup yang dibuat sebelum fitur tabungan SHALL berhasil dan meninggalkan perangkat tanpa rekening tabungan dan tanpa target tabungan.

#### Scenario: Backup lalu restore
- **GIVEN** Jago ditandai sebagai rekening tabungan dan periode Desember punya target Rp 1.000.000
- **WHEN** pengguna melakukan backup lalu restore dari backup itu
- **THEN** Jago tetap rekening tabungan dan target Desember tetap Rp 1.000.000

#### Scenario: Restore backup lama
- **GIVEN** backup dibuat oleh versi sebelum fitur tabungan
- **WHEN** pengguna melakukan restore dari backup itu
- **THEN** restore berhasil, tidak ada rekening tabungan, dan tidak ada target tabungan

### Requirement: Forgot PIN menghapus target tabungan
Penghapusan data lewat Forgot PIN SHALL ikut menghapus semua target tabungan.

#### Scenario: Reset lewat Forgot PIN
- **GIVEN** ada target tabungan di beberapa periode
- **WHEN** pengguna menyelesaikan Forgot PIN
- **THEN** tidak ada target tabungan yang tersisa
