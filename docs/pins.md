# Semakan pin dua kampus

Versi 0.4.4 mengandungi **153 destinasi pada 106 koordinat**. Jadual [semakan-pin.csv](semakan-pin.csv) menyenaraikan koordinat destinasi dan akses laluan. Semua baris bermula dengan status *Belum disemak* untuk ujian fizikal. Jangan laporkan angka destinasi sebagai jumlah bangunan yang telah disahkan di tapak.

| Kampus | Destinasi | Koordinat berlainan | Titik mula atau tamat berjalan kaki |
| --- | ---: | ---: | ---: |
| KSAJS, Tanjong Malim | 50 | 40 | 40 |
| KSAS, Proton City | 103 | 66 | 66 |

## Menyemak senarai

Gunakan [PDF enam halaman](senarai-bangunan-upsi.pdf) untuk menanda semakan atau [fail Excel](senarai-bangunan-upsi.xlsx) untuk menapis dan merekodkan pembetulan. Nama dan ID diambil daripada eksport direktori aplikasi. Kod L-01 dan seterusnya merujuk koordinat kampus lama. Kod B-01 dan seterusnya merujuk koordinat kampus baharu. Kod semakan ini digunakan dalam kedua-dua fail. Gunakan ID destinasi untuk carian dalam aplikasi.

Kumpulan **Bangunan / unit** mengandungi 38 entri KSAJS dan 84 entri KSAS. Pengelasan ini merangkumi fakulti, pejabat, dewan, blok, kafe dan ruang dalam bangunan. Kumpulan **Lokasi lain** mengandungi 12 entri KSAJS dan 19 entri KSAS. Daripada 106 koordinat, 22 digunakan oleh lebih daripada satu destinasi. Satu pin pada tahap zum rendah juga boleh menggabungkan beberapa koordinat yang berdekatan.

## Maksud label

| Label dalam aplikasi | Bilangan destinasi | Cara menentukan pin |
| --- | ---: | --- |
| UPSI directory | 55 | Koordinat tempat daripada pautan [direktori UPSI](https://www.upsi.edu.my/campus/) dan [kolej kediaman](https://www.upsi.edu.my/accommodations/). Sesetengah pautan menunjukkan pejabat atau dewan di dalam bangunan. |
| OpenStreetMap | 19 | Objek bernama, hentian, pintu atau titik dalam garisan luar bangunan dan gelanggang yang dipetakan. |
| Estimated pin | 34 | Padanan pelan dengan bentuk bangunan, jalan atau rujukan awam. Ralat kedudukan boleh berlaku, terutama pada pelan ilustrasi yang tidak berskala. |
| Complex pin | 30 | Beberapa destinasi menggunakan titik rujukan kompleks yang sama. Ikut papan tanda untuk blok atau sayap. |
| Nearby landmark | 15 | Pin bangunan atau tempat pertemuan berdekatan. Pintu masuk sebenar belum dikenal pasti. |

## Pejabat Polis Bantuan

- **PB-KSAJS** berkongsi pin dengan `EAST` di Pintu Timur (3.6856954, 101.5280776). Pelan `MAPS-KSAJS-2.pdf` menunjukkan pos pengawal di pintu tersebut. Pemilik projek mengenal pasti Pintu Timur sebagai rujukan untuk pejabat. Sahkan pintu masuk pejabat di tapak.
- **PB-KSAS** menggunakan anggaran (3.7209204, 101.5276597). [Laporan Tahunan UPSI 2020, halaman PDF 178](https://www.parlimen.gov.my/ipms/eps/2022-03-07/ST.38.2022%20-%20ST%2038.2022.pdf#page=178) dan pemilik projek menempatkan pejabat di kawasan DKP dan Padang Kawad. [Bentuk bangunan dalam OpenStreetMap](https://www.openstreetmap.org/way/857816827) di kawasan itu tidak mempunyai nama. Sahkan bangunan dan pintu masuk sebelum menggunakan pin sebagai koordinat rasmi.

## Bangunan yang perlu diberi perhatian

- **KSAJS** merangkumi Blok A, B, C dan D. Direktori menamakan A sebagai Pusat Kebudayaan, C sebagai Institut Pengajian Siswazah dan D sebagai pusat kanak-kanak. Lokasi individu Blok B masih belum dikenal pasti. Carian Blok B menunjukkan Blok A sebagai tempat pertemuan sementara. Jangan gunakan titik ini sebagai bukti koordinat Blok B.
- Kedua-dua pautan direktori Tadahan membawa kepada Tadahan Selatan. Untuk Tadahan Utara, rujukan nombor 26 pada [pelan KSAJS](https://www.upsi.edu.my/wp-content/uploads/2026/04/Peta-Infografik-Kampus-Sultan-Abdul-Jalil-Shah.pdf) dipadankan dengan [bentuk bangunan utara](https://www.openstreetmap.org/way/369977880) yang mempunyai nama berbeza dalam OSM. Titik ini ditanda anggaran. Pin Padang SITC di laluan sebelah selatan padang.
- **KSAS** mempunyai sepuluh pin akademik berasingan. Urutan bangunan diperoleh daripada [pelan IPS](https://ips.upsi.edu.my/wp-content/uploads/2024/02/Peta-KSAS.pdf) dan [pelan IPS kedua](https://ips.upsi.edu.my/wp-content/uploads/2020/08/MAPS-KSAS-2.pdf). Untuk Blok 1–5, 7 dan 8, bentuk bangunan OSM dipilih mengikut susunan dua baris pada pelan. Blok 6, 9 dan 10 memakai pin direktori FSSKJ, FPM dan FPE. Semak kedudukan pintu dan penempatan jabatan di lapangan.
- **Kompleks Akademik A–D** menggunakan rujukan Kompleks Akademik. Nama sayap disemak dengan [ruang akademik UPSI](https://bhea.upsi.edu.my/wp-content/uploads/2024/02/BUKU-PANDUAN-PENGURUSAN-AKADEMIK-BPPA-UPSI-PINDAAN-2023_140224.pdf#page=131) dan [laporan tahunan 2019](https://anyflip.com/jqynu/dnoa/basic/151-200).
- **Kafe KHAR** menggunakan [koordinat anggaran kafe](https://malaysia.worldplaces.me/city/tanjong-malim/view-place/2530464-cafe-khar-upsi.html) di sisi Dewan KHAR pada 3.72210, 101.52069. Tanda 11 pada pelan fasiliti merujuk Kafe KHAR tetapi pelan tidak memberikan koordinat pintu. Semak di tapak sebelum mengesahkan kedudukan.
- **Kolej kediaman** meliputi KAB A–E termasuk Kolej Antarabangsa di A, KZ A–E, KAHS A–F, KHAR 1–6 dan KUO 1–6. Senarai ini sementara. [Laporan UPSI di Parlimen](https://www.parlimen.gov.my/ipms/eps/2024-02-29/ST.31.2024%20-%20ST31.2024.pdf#page=219) menyenaraikan KAB dan KZ. Rujukan tambahan termasuk [KAHS](https://epena.com.my/index.php/2023/08/16/604-pelajar-diploma-ambilan-ogos-upsi-mendaftar/), [KUO](https://epena.com.my/index.php/2023/03/14/kolej-ungku-omar-upsi-terima-318-pelajar-baharu/) dan [pengalaman penghuni KHAR](https://oddlypeculiarindividual.blogspot.com/2020/02/kolej-kediaman-di-upsi-khar.html). Rujukan lama dan baharu berbeza tentang agihan blok. Sahkan kod semasa dengan pentadbiran kolej.
- Empat anggaran blok kolej bersumberkan penyenaraian awam [KAB D](https://malaysia.worldplaces.me/review/201139550-blok-d-kolej-aminuddin-baki-upsi.html), [KZ C](https://malaysia.worldplaces.me/ms/city/tanjong-malim/view-place/2162656-blok-c-kolej-za-ba-upsi.html), [KUO 3](https://malaysia.worldplaces.me/city/tanjong-malim/view-place/3343888-kuo-blok-3.html) dan [KUO 4](https://malaysia.worldplaces.me/city/tanjong-malim/view-place/2281868-blok-4-kuo-upsi.html). Pin [KAB B](https://malaysia.worldplaces.me/id/city/tanjong-malim/view-place/1692812-kolej-kediaman-aminuddin-baki-upsi.html) dianggarkan daripada lokasi berdekatan. [Foyer aktiviti pelajar](https://malaysia.worldplaces.me/city/tanjong-malim/view-place/2445956-foyer-aktiviti-pelajar-jawatankuasa-kolej-aminuddin-baki-upsi.html) ialah mercu tanda untuk KAB E. Tiada pintu blok yang disahkan melalui ujian di tapak.
- **KAB dan KZ** menggunakan titik [direktori kolej UPSI](https://www.upsi.edu.my/accommodations/). KAB A dan C serta KZ A, B, D dan E berkongsi pin kolej masing-masing. Kedudukan Kafe Kolej Za’ba (9), CU Mart (23) dan Surau Al-Falah (25) dianggarkan melalui pelan fasiliti KSAS dan jalan berhampiran.
- **Akses kolej** menggunakan [sempadan kawasan](https://www.openstreetmap.org/way/500518657) dan [jalan dalaman](https://www.openstreetmap.org/way/500518654) OpenStreetMap. Laluan melalui pintu kolej untuk pengguna dengan kebenaran masuk. Panduan memandu berhenti di jalan awam dan bertukar kepada berjalan kaki. Ikut papan tanda untuk pintu dan lintasan sebenar. Garisan bertitik ialah jarak anggaran antara jalan dan pin. Hentian KAB mempunyai ID sendiri `BUS-KAB`.
- Pelan pengguna `MAPS-KSAJS-2.pdf` dan `Peta-Fasiliti-Kampus-Sultan-Azlan-Shah.pdf` digunakan untuk perbandingan. Rujukan lain termasuk [fasiliti KSAJS](https://www.upsi.edu.my/wp-content/uploads/2026/04/Peta-Fasiliti-Kampus-Sultan-Abdul-Jalil-Shah.pdf), [fasiliti KSAS](https://www.upsi.edu.my/wp-content/uploads/2026/04/Peta-Fasiliti-Kampus-Sultan-Azlan-Shah.pdf) dan [infografik KSAS](https://www.upsi.edu.my/wp-content/uploads/2026/04/Peta-Infografik-Kampus-Sultan-Azlan-Shah.pdf). Pelan tersebut tidak mengandungi senarai koordinat setiap pintu masuk. Semak operasi dan kebenaran masuk untuk tapak seperti I-Furqan dan kawasan rekreasi.

## Cara mengemas kini pin

1. Salin CSV semakan dan tapis mengikut kampus dan jenis pin. Dahulukan Blok B KSAJS, Tadahan Utara, Blok 1–10 KSAS, sayap Kompleks Akademik dan blok kediaman. Berdiri di pintu masuk awam dan catat latitud, longitud, tarikh, ketepatan bacaan dan nama pada papan tanda. Bandingkan beberapa bacaan.
2. Kemas kini [KSAJS](../lib/data/ksajs_locations.dart) atau [KSAS](../lib/data/ksas_locations.dart). Untuk mengasingkan satu blok, tambah rekod menggunakan ID yang sama seperti `KA-B`. [Penjana blok](../lib/data/complex_blocks.dart) akan melangkau ID itu. Semak sempadan dan kebenaran akses jika mengubah pin kolej. CSV ialah lembaran semakan sahaja.
3. Jalankan `flutter analyze` dan `flutter test`. Uji jarak ke jalan dan laluan sebenar. Untuk menghasilkan semula CSV sementara selepas perubahan, sediakan folder `.work` dan jalankan `flutter test --dart-define=EXPORT_PINS=true test/two_campuses_test.dart`. Hasilnya di `.work/pins.csv`. Simpan salinan catatan lapangan sebelum menggantikan sebarang jadual.

## Peta dan rangkaian jalan

Data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) di bawah [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Dua fail berasingan menyimpan bentuk peta dan rangkaian laluan setiap kampus. Sambungan jalan tertakluk kepada liputan dan sekatan yang direkodkan. Garisan bertitik menandakan jarak anggaran dari pin ke jalan.

Simpan [petikan KSAJS](https://api.openstreetmap.org/api/0.6/map.json?bbox=101.5165,3.6765,101.5350,3.6950) dan [petikan KSAS](https://api.openstreetmap.org/api/0.6/map.json?bbox=101.512,3.7100,101.548,3.7370) sebagai fail JSON yang sepadan sebelum menjana semula aset.

```powershell
python tool/build_campus_map.py .work/ksajs.json ksajs
python tool/build_walk_network.py .work/ksajs.json ksajs
python tool/build_campus_map.py .work/ksas.json ksas
python tool/build_walk_network.py .work/ksas.json ksas
flutter test
```
