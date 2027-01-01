# Semakan akhir UPSI Campus Navigation 0.3.7

## Ujian fungsi

Tarikh semakan 28 Disember 2026. Binaan untuk demonstrasi Android menggunakan sijil ujian tempatan. Kod sumber merangkumi direktori 152 destinasi dan data navigasi dua kampus.

- Flutter Analyze selesai tanpa isu. Kesemua 57 ujian automatik lulus.
- Carian mengenali nama, kod, alias dan blok bernombor. Ujian mengesahkan Blok 1 dan Blok 10 kekal berasingan.
- Ujian GPS meliputi kebenaran ditolak, percubaan semula, pertukaran kampus, ketibaan dan pemilihan tempat semasa jawapan GPS masih tertangguh.
- Ujian paparan menyemak peta luar talian, penggunaan semula pin dan lapisan geometri ketika seretan, serta kebolehcapaian zum dan Directions dalam paparan melintang.
- Peta HD memerlukan internet. Semasa memuatkan imej, tekan **Use Satellite 2026 now** untuk kembali ke foto setempat bagi destinasi pilihan.

## Pengiraan laluan

Pengiraan pejalan kaki menggunakan Dijkstra. Pengiraan kenderaan menggunakan A* dengan jarak garis lurus ke titik di jalan sebagai anggaran minimum. Kedua-dua rangkaian menggunakan indeks grid untuk mengecilkan senarai segmen sebelum mengukur jarak ke jalan. Had 80 m dan peraturan jalan sehala serta larangan membelok dikekalkan.

Perbandingan ini menjalankan algoritma 0.3.6 dan 0.3.7 dalam proses ujian Flutter yang sama pada komputer pembangunan. Setiap pasangan titik mula dan akhir diuji mengikut arah perjalanan. Masa dalam jadual ialah jumlah masa pengiraan dalam satu larian, tanpa pemuatan grafik, pemerolehan GPS atau masa memandu sebenar.

| Kumpulan | Pasangan | 0.3.6 | 0.3.7 |
|---|---:|---:|---:|
| Berjalan dalam KSAS | 3,080 | 1.827 s | 1.461 s |
| Berjalan dalam KSAJS | 1,560 | 0.322 s | 0.193 s |
| Memandu KSAJS ke KSAS | 2,240 | 16.849 s | 13.853 s |
| Memandu KSAS ke KSAJS | 2,240 | 12.482 s | 5.902 s |

Untuk semua 9,120 pasangan, jarak sepadan dalam toleransi 0.00001 m atau kedua-dua versi memberi keputusan ralat yang sama. Semakan tidak mensyaratkan urutan jalan yang sama jika terdapat dua laluan sama panjang. Masa pengiraan antara kampus turun sekitar 33% dalam larian ini. Prestasi pada telefon bergantung pada peranti.

## Semakan pada emulator Android

Pin HD muncul di KSAJS selepas imej dimuatkan. Carian PKU dari situ memusatkan peta di KSAS. Menekan pin berkongsi memaparkan dua pilihan. Selepas memilih **University Health Centre**, butang **Directions** membuka perancang laluan dengan destinasi yang betul. Selepas perancang ditutup, peta Satellite 2026 masih menunjukkan PKU. Foto HD di lokasi ini bertarikh 29 Januari 2024.

Dalam tiga percubaan menyeret peta Satellite bagi setiap versi, sela median antara bingkai pada emulator ialah 52–54 ms bagi 0.3.6 dan 53–61 ms bagi 0.3.7. Angka ini hanya mengambil kira sela positif di bawah 100 ms. Penggunaan semula lapisan peta mengurangkan kerja membina widget tetapi ujian ini belum menunjukkan paparan yang lebih lancar.

## Ujian demo

1. Buka **Explore campus → Campus Map**. Pilih **Satellite** dan zum. Seret peta dan perhatikan kedudukan pin.
2. Tekan **Search on map**. Pilih **KSAS**, cari **PKU** dan tekan **HD**. PKU dan PRKU berkongsi titik rujukan di jalan masuk. Tarikh foto boleh berbeza antara paparan HD dan Satellite 2026.
3. Untuk demo tanpa GPS, pilih FKMT di KSAJS dan tekan **Directions → Choose a campus start**. Pilih Blok 8 di KSAS. Semak **Steps** dan **Simulate trip**.
4. Untuk ujian GPS lapangan, gunakan telefon Android dengan lokasi tepat di kampus. Catat hasil sebenar dalam [borang lapangan](ujian-lapangan.csv).

## Batas pengesahan

Ujian Android dilakukan pada emulator x86_64. Lokasi telefon, ketepatan pintu masuk, akses jalan dan keadaan sebenar kampus memerlukan semakan lapangan. **HD** dan peta jalan dalam talian bergantung pada rangkaian. Foto kampus 2026 dan pengiraan laluan tersedia secara setempat. Google Maps SDK hanya diuji menggunakan paparan ganti kerana tiada kunci API.
