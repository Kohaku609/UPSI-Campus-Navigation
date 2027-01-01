# Semakan UPSI Campus Navigation 0.3.8

## Binaan Android

Pilih satu APK sahaja. Saiz dalam jadual mengikut 1 MB = 1,000,000 bait.

| APK | Kegunaan | Saiz |
|---|---|---:|
| 0.3.7 universal | Binaan terdahulu untuk tiga jenis pemproses | 55.89 MB |
| 0.3.8 ARM64 | Telefon Android arm64-v8a | 20.32 MB |
| 0.3.8 x86_64 | Emulator Android Studio yang diuji | 21.68 MB |

Sebahagian besar penjimatan saiz berpunca daripada pembungkusan enjin Flutter untuk satu jenis pemproses pada setiap APK. Binaan menggunakan tandatangan ujian projek untuk demonstrasi. Untuk telefon 32 bit ARM, gunakan `flutter build apk --release --target-platform android-arm`.

## Paparan peta

- **Satellite** memaparkan imej Sentinel-2 UPSI tahun 2026 dalam aplikasi. Pilihan HD melalui Esri dan pakej WebView telah dikeluarkan.
- **Map** dan **Satellite** mengekalkan tahap zum serta destinasi semasa bertukar paparan.
- Zum dekat memaparkan garisan bangunan, kawasan hijau, air, jalan utama berwarna kuning, jalan tempatan putih dan laluan pejalan kaki hijau muda. Kod bangunan dipaparkan apabila ada ruang di atas pin.
- Aplikasi mengira geometri sekali dan melukis kumpulan bentuk yang bersilang dengan paparan semasa. Kedua-dua kampus dan jalan penghubung berkongsi satu fail peta tempatan.
- Resolusi asal foto ialah 10 m setiap piksel. Perincian tambahan datang daripada geometri OpenStreetMap. Bangunan baharu mungkin belum dipetakan. Liputan luar UPSI menggunakan imej dalam talian yang berbeza.

## Semakan 28 Disember 2026

- `flutter analyze` selesai tanpa isu dan kesemua 57 ujian lulus, termasuk pengiraan laluan untuk 4,480 pasangan hentian antara kampus.
- Data 152 destinasi dikekalkan. Semua bentuk dalam fail peta kampus lama dan baharu ditemui dalam fail gabungan sebelum kedua-dua salinan dikeluarkan.
- Hanya enjin pemproses sasaran dan lima aset data peta serta navigasi dimuatkan dalam setiap APK. Imej disemak dengan membandingkan kandungan fail APK dan aset projek.
- Ujian automatik menyemak kedua-dua kampus pada beberapa tahap zum, pin boleh ditekan, pilihan PKU dan butang Directions. Ujian emulator menggunakan Android x86_64. Telefon ARM64, bacaan GPS sebenar dan ketepatan pintu masuk memerlukan [ujian lapangan](ujian-lapangan.csv).
- Pada emulator, carian dari KSAJS ke PKU di KSAS memaparkan pin berkongsi PKU dan PRKU. Selepas memilih University Health Centre, Directions membuka perancang ke destinasi yang betul. Sesetengah bangunan di sekitar PKU belum mempunyai garis bentuk dalam peta.
- Kedua-dua APK lulus pengesahan tandatangan Android dengan apksigner.
