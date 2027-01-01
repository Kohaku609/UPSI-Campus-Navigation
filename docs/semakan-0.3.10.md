# UPSI Campus Navigation 0.3.10

## Satellite kekal semasa peta bergerak

Versi terdahulu menutup foto udara pada setiap perubahan kamera dan menunggu 320 milisaat selepas pergerakan berhenti sebelum memaparkannya semula. Zum keluar juga boleh mengaktifkan peta setempat secara automatik.

Versi ini mengekalkan satu paparan Esri sepanjang interaksi dalam mod Satellite. Semasa pengguna menyeret, mengezum atau mengikuti GPS, aplikasi menghantar kedudukan terkini ke peta. Perubahan kamera yang sudah lapuk dilangkau supaya paparan tidak perlu mengejar semua kedudukan sebelumnya.

## Cara menukar imej

1. Buka **Campus Map → Satellite**. Tunggu foto pertama dimuatkan. Foto terperinci memerlukan internet dan tarikh rakaman berbeza mengikut kawasan.
2. Sentuh peta, seret dan zum masuk atau keluar. Pin dan laluan kekal pada peta.
3. Untuk menukar sumber, tekan ikon lapisan di kiri bawah. Pilih **Local map** untuk foto UPSI 2026 atau **Aerial imagery** untuk paparan Esri. Menutup menu tanpa memilih apa-apa mengekalkan pilihan asal.
4. Jika paparan dalam talian gagal, pin dan peta setempat masih tersedia. Tekan **Retry aerial imagery** untuk mencuba semula.

## Semakan 29 Disember 2026

- Flutter Analyze selesai tanpa isu dan 69 ujian automatik lulus. Lima ujian baharu meliputi seretan, zum dua jari, putaran, kelewatan paparan, pemilihan sumber, percubaan semula dan penggunaan luar talian.
- Ujian emulator Android x86_64 di KSAJS mengesahkan foto udara kekal kelihatan selepas sentuhan, semasa seretan dan selepas jari diangkat. Zum keluar tiga tahap dan masuk semula turut mengekalkan sumber yang sama.

| Sebelum seret | Semasa seret | Selepas seret |
|---|---|---|
| ![Sebelum](sebelum-seret.png) | ![Semasa](semasa-seret.png) | ![Selepas](selepas-seret.png) |

Foto terperinci menggunakan [Esri Imagery Hybrid](https://www.arcgis.com/home/item.html?id=86265e5a4bbb4187a59719cf134e0018). Imej dan kredit pembekal dipaparkan oleh SDK Esri. Ketika sambungan perlahan, bahagian imej baharu mungkin mengambil masa untuk menjadi jelas. Ujian visual menggunakan emulator dan belum dijalankan pada telefon ARM64.
