# UPSI Campus Navigation 0.4.0

## Skrin pembukaan dan Home

Pilih kampus sebelum menekan **Explore campus**. Pilihan asal ialah KSAJS. Pengguna boleh bertukar kampus pada Home. Ilustrasi dan jumlah tempat di bawah setiap kategori mengikut pilihan tersebut. Ilustrasi ini hiasan sahaja. Pin sebenar menggunakan koordinat direktori.

<img src="mula-040.png" width="210" alt="Pilihan kampus pada skrin pembukaan"> <img src="ksajs-040.png" width="210" alt="Home KSAJS"> <img src="ksas-040.png" width="210" alt="Home KSAS">

## Demonstrasi Satellite dan Directions

1. Dari Home, pilih **KSAS · Baru** dan buka **Campus Map**.
2. Tekan **Satellite**, seret peta dan zum masuk. Garisan jalan, bentuk bangunan yang tersedia dan pin dipaparkan di atas foto kampus.
3. Tekan **Search on map** dan taip `DKP`. Pilih **Dewan Kuliah Pusat**.
4. Buka **Directions → Choose a campus start**. Dalam kotak carian, taip `B8` dan pilih **Blok 8 · FPM**. Pratonton laluan ini memaparkan 845 m dan anggaran 12 minit berjalan.
5. Tekan **Steps** untuk membaca arahan atau **Simulate trip** untuk demonstrasi tanpa GPS. Pilih **My location** sebagai titik mula jika mahu menggunakan lokasi peranti.

<img src="satelit-ksajs-040.png" width="210" alt="Satellite di kampus lama"> <img src="satelit-ksas-040.png" width="210" alt="Satellite di kampus baharu"> <img src="laluan-040.png" width="210" alt="Laluan Blok 8 ke DKP">

## Skop semakan

- Analisis Flutter selesai tanpa isu dan semua 70 ujian lulus. Ujian termasuk teks besar dalam orientasi menegak dan mendatar, carian Polis Bantuan, pergerakan peta, laluan antara kampus dan panduan GPS simulasi.
- Semakan manual pada emulator Android x86_64 meliputi pemilihan kampus, seretan dan zum di kedua-dua kampus, carian DKP dan pratonton laluan dari Blok 8.
- SATELLITE dalam APK ini menggunakan semula lapisan setempat versi 0.3.8. Foto UPSI Sentinel-2 tahun 2026 mempunyai resolusi asal 10 m setiap piksel. Pada zum dekat, garis bangunan dan pin membantu mengenal pasti tempat. Imej luar kawasan foto UPSI dan pemanduan jarak jauh memerlukan internet.
- Ujian pada telefon ARM64 dan semakan ketepatan GPS di lapangan masih diperlukan.
