# UPSI Campus Navigation 0.3.9

## Ujian dari luar UPSI

1. Pasang APK **ARM64** pada telefon Android arm64-v8a. Binaan **x86_64** untuk emulator Android Studio. Kemas kini menggunakan tandatangan ujian projek yang sama.
2. Hidupkan internet dan GPS. Pada **Campus Map**, pilih kampus, cari bangunan dan tekan **Directions → My location**. Benarkan lokasi tepat semasa menggunakan aplikasi.
3. Semak laluan dan tekan **Steps** untuk melihat jalan serta belokan. **Start** memulakan panduan. Gerakkan peta untuk meninjau dan tekan **Recenter** untuk mengikut GPS semula.
4. Tekan **Satellite**, zum dekat dan berhenti seketika. Butang **Local map** mengembalikan foto UPSI 2026. **Show aerial imagery** memuatkan semula imej dalam talian. Foto terperinci mungkin lebih lama, terutama di sekitar PKU.

## Keputusan semakan

- Semakan Dart selesai tanpa isu. 64 ujian automatik lulus, termasuk pengiraan 4,480 pasangan hentian antara kampus, perubahan arahan, isyarat lemah, sambungan gagal dan pengiraan semula.
- Emulator Android x86_64 menggunakan koordinat simulasi pusat Kota Bharu ke PKU di KSAS. Aplikasi memaparkan 471.0 km dan 5 jam 56 minit. Selepas kedudukan berubah, jarak berkurang kepada 470.9 km dan arahan bertukar ke Jalan Hospital. GPS emulator dikembalikan ke Blok 8 selepas ujian.
- Sampel laluan sebenar daripada OSRM diuji dalam Flutter untuk Kota Bharu ke PKU dan KLIA ke FKMT. Permintaan contoh Johor Bahru ke FKMT juga mendapat respons. Jarak dan masa ialah anggaran semasa semakan, tanpa trafik langsung.
- Pada emulator, bangunan dan pin kelihatan pada foto jarak dekat di KSAJS dan KSAS. Imej terperinci menggunakan [Esri Imagery Hybrid](https://www.arcgis.com/home/item.html?id=86265e5a4bbb4187a59719cf134e0018) dalam aplikasi. Tarikh dan kejelasan bergantung pada pembekal. Kredit sumber imej boleh dilihat di bahagian bawah peta.

## Skop dan batasan

<img src="kota-bharu-0.3.9.png" alt="Ujian pergerakan GPS di Jalan Hospital, Kota Bharu, dalam perjalanan ke PKU" width="260">

Peta kampus tempatan serta laluan dalam dan antara kampus kekal tersedia tanpa internet. Peta gambaran keseluruhan menggunakan garis pantai anggaran [Natural Earth](https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-admin-0-countries/). Panduan jarak jauh memerlukan jalan yang bersambung. Dari Sabah, Sarawak dan Labuan, pengguna boleh melihat pratonton bahagian darat dari KLIA Terminal 1. Penerbangan dan perjalanan merentasi laut tidak termasuk.

Aplikasi menyaring lencongan yang dikesan masuk ke Thailand dan mencuba laluan alternatif dari timur laut melalui jalan Machang–Jeli. Peta sempadan anggaran tidak menjamin semua lencongan dikesan. Semak laluan, papan tanda, pintu masuk serta keadaan jalan sebenar. Ujian di telefon ARM64 dalam perjalanan sebenar masih diperlukan.

Permintaan laluan jarak jauh menghantar koordinat mula dan destinasi ke [OSRM oleh FOSSGIS](https://routing.openstreetmap.de/about.html), yang merekod permintaan. Aplikasi mengehadkan kekerapan permintaan dan mengekalkan laluan semasa jika pengiraan semula gagal. Apabila mengezum Satellite, Esri menerima maklumat kawasan yang dipaparkan. Rangkaian peta menggunakan data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). Perkhidmatan awam ini sesuai untuk ujian FYP berskala kecil. Ketersediaannya tidak dijamin.
