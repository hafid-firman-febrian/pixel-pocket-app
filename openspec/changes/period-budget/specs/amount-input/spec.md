# Spec Delta

## MODIFIED Requirements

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
