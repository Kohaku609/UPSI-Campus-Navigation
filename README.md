# UPSI Campus Navigation

Aplikasi Flutter untuk Android ini merangkumi enam paparan dalam Rajah 3.3 dan Rajah 3.4, bahagian 3.4.4 laporan FYP. Pada skrin pembukaan, pilih **KSAJS · Lama** atau **KSAS · Baru**, kemudian tekan **Log in / Register** untuk masuk atau memilih **Continue as guest**. KSAJS ialah pilihan asal setiap kali aplikasi bermula. Pada Home, pilih kampus lain untuk menukar direktori, peta dan carian.

## Profil pengguna dan admin versi 0.5.5

Ikon **Account** pada Home membuka profil untuk akaun yang sudah log masuk. Pengguna dan admin boleh mengedit nama serta memilih gambar profil daripada galeri. Nama dan gambar disimpan dalam Supabase melalui jadual `public.profiles` dan bucket peribadi `profile-avatars`. Akaun Google menggunakan nama dan gambar Google sebagai nilai asal jika profil belum dikemas kini. E-mel akaun dipaparkan dan identiti admin disahkan oleh RPC `is_admin()`.

Pengguna biasa boleh membuka **My feedback & reports** untuk melihat status mesej sendiri. Admin boleh membuka **Admin dashboard**. Migrasi `20270102000004_user_profiles.sql` menghadkan bacaan dan perubahan profil kepada pemilik akaun serta membenarkan pengguna membaca maklum balas sendiri.

Kod profil berada dalam `lib/features/profile/` dan sejarah maklum balas dalam `lib/features/feedback/my_feedback_page.dart`.

## Feedback, Report dan admin versi 0.5.2

Pada Home, pilih **Feedback & reports**. Pilih Feedback untuk cadangan umum atau Report untuk masalah bangunan, GPS dan laluan. Tetamu dan pengguna biasa berdaftar boleh menghantar mesej. E-mel akaun pengguna berdaftar dapat dilihat oleh admin. Tetamu menghantar secara anonim. Akaun admin hanya menyemak mesej melalui dashboard admin.

Admin masuk melalui Account dengan akaun yang diberikan keahlian pentadbir dalam `upsi_private.admin_users`. Admin Dashboard memaparkan mesej terkini, penapis Feedback/Report dan status New, In review atau Resolved. Penentuan role menggunakan RPC `is_admin()` dan polisi Row Level Security. Pengguna biasa tidak mempunyai akses membaca mesej orang lain atau menukar status. Skema tersedia dalam migrasi `20270102000002_feedback_admin.sql`. Akaun dan kata laluan admin diurus melalui Supabase Auth.

### Google Sign-In

Butang **Continue with Google** menggunakan Supabase OAuth melalui browser dan PKCE. Untuk mengaktifkannya:

1. Buka [Google Auth Platform](https://console.cloud.google.com/auth/clients), pilih projek Google Cloud dan sediakan skrin persetujuan OAuth.
2. Cipta OAuth client dengan jenis **Web application**. Tambahkan callback Supabase dalam Authorized redirect URIs, iaitu `https://plwgchbenemajydsivpw.supabase.co/auth/v1/callback` bagi projek semasa.
3. Jika consent screen dalam mod Testing, masukkan akaun penguji dalam senarai Test users. Untuk penggunaan umum, sediakan penerbitan consent screen yang sesuai.
4. Buka [Google provider Supabase](https://supabase.com/dashboard/project/plwgchbenemajydsivpw/auth/providers), aktifkan Google dan masukkan Web Client ID serta Client Secret di dashboard.
5. Di Authentication → URL Configuration, benarkan redirect app `my.edu.upsi.campusnavigation://login-callback/`. Redirect ini sudah disediakan pada projek semasa.

Simpan Client Secret dalam Supabase, jangan masukkan ke APK atau GitHub. Jika Google provider belum aktif, app memaklumkan pengguna dan menyediakan pilihan e-mel atau Guest. Rujukan [Supabase Google OAuth](https://supabase.com/docs/guides/auth/social-sign-in/auth-google).

## Supabase versi 0.5.0

Aplikasi memuat turun direktori lokasi aktif daripada jadual `public.locations` sewaktu dibuka. Data sah disimpan pada telefon dan digunakan semasa offline. Jika konfigurasi atau data cache belum tersedia, aplikasi menggunakan direktori asal yang dibekalkan bersama APK. Tapak dan laluan jalan tempatan kekal di dalam aset.

Skema dan seed 153 lokasi ada di `supabase/migrations/`. Jalankan skema dahulu, diikuti seed, pada projek kosong melalui SQL Editor atau CLI. Polisi Row Level Security memberikan bacaan lokasi aktif kepada pengguna biasa dan tetamu. Pengurusan data dilakukan melalui Dashboard Supabase oleh pemilik projek. Data yang dikemas kini melalui Dashboard dimuat semula apabila aplikasi dibuka semula. Gunakan ID sedia ada apabila membetulkan lokasi supaya rujukan kekal konsisten. Laluan jalan luar talian memerlukan semakan lanjut jika bangunan dipindahkan jauh daripada jalan yang dipetakan.

## Akaun pengguna versi 0.4.9

Pilih **Log in / Register** pada Welcome atau ikon **Account** pada Home. Pengguna boleh mendaftar melalui e-mel dan kata laluan, mengesahkan e-mel apabila diperlukan, masuk dan keluar daripada akaun. Tetamu memilih **Continue as guest** pada halaman log masuk. Log keluar membuka semula halaman log masuk dan mengosongkan sejarah navigasi. Akaun admin boleh menyemak Feedback dan Report melalui dashboard admin.

Integrasi Supabase Auth disediakan tetapi memerlukan projek Supabase. Salin `supabase.example.json` ke `supabase.local.json`, isi URL projek dan publishable key daripada panel Connect Supabase, kemudian jalankan:

```powershell
flutter run --dart-define-from-file=supabase.local.json
```

Untuk APK gunakan `flutter build apk --release --dart-define-from-file=supabase.local.json`. Aktifkan Email provider di Authentication. Jika Confirm email dihidupkan, pengguna perlu mengesahkan melalui e-mel sebelum masuk. Projek ini mengekalkan pengesahan e-mel. Sediakan custom SMTP untuk pendaftaran pengguna di luar pasukan projek; perkhidmatan e-mel lalai Supabase terhad kepada ahli pasukan. [Panduan SMTP](https://supabase.com/docs/guides/auth/auth-smtp). Gunakan publishable key atau legacy anon key sahaja. Fail konfigurasi tempatan dikecualikan daripada GitHub. APK tanpa konfigurasi memaparkan status akaun belum disambungkan dan menyediakan akses tetamu. [Dokumentasi Supabase Flutter](https://supabase.com/docs/guides/getting-started/quickstarts/flutter).

## Pilihan pengangkutan versi 0.4.8

Dalam **Directions → Travel mode**, pilih Walking, Motorcycle, Bicycle atau Car. Automatic memilih berjalan kaki dalam kampus atau pemanduan antara kampus seperti versi terdahulu. Untuk lokasi yang disokong, Walking, Car dan Motorcycle menggunakan rangkaian jalan setempat. Bicycle dan perjalanan luar rangkaian memerlukan internet melalui OSRM (profil foot, bike atau car). Motorcycle menggunakan profil jalan kenderaan umum dan anggaran 420 m/min. Ikut sekatan motosikal dan papan tanda sebenar. Di kawasan kolej terkawal, pengguna perlu meneruskan perjalanan berjalan kaki jika dibenarkan masuk.

## Pembetulan versi 0.4.5

- **My location**, **Nearby** dan **Directions** menggunakan masa asal bacaan GPS. Selepas 10 saat tanpa bacaan sah, aplikasi menandakan isyarat lemah. Bacaan baharu memulakan semula tempoh itu. Menekan zum membatalkan pemusatan GPS yang masih menunggu.
- Jika kedudukan pengguna terkeluar daripada rangkaian jalan setempat, aplikasi menyimpan perjalanan dan mencuba semula apabila bacaan seterusnya tiba. Arahan lama daripada permintaan pengiraan semula diabaikan jika pengguna sudah kembali ke laluan dan tersasar sekali lagi.
- Pemanduan kekal aktif jika pengguna terlajak titik akhir di luar jejari ketibaan 15 m. Anggaran masa dan jarak tidak sah daripada perkhidmatan arah ditolak.
- Peta terbuka digunakan jika Android gagal membaca konfigurasi Google Maps. Semua koordinat dan data jalan versi 0.4.4 dikekalkan.

Selepas binaan Flutter, jalankan `python tool/check_android_lint.py` untuk menyemak Android. Skrip [semakan Android](tool/check_android_lint.py) membetulkan format pemisah pemacu Windows dalam dua laluan SDK yang dijana oleh Flutter. Pilihan `--offline` menggunakan pustaka sedia ada. Skrip menggunakan JDK Android Studio di Windows jika JAVA_HOME belum ditetapkan dan JDK tersebut tersedia.

[Konfigurasi Lint](android/app/lint.xml) mengecualikan satu laporan mengenai fungsi notifikasi Geolocator yang tidak digunakan oleh aplikasi. Semak semula pengecualian ini jika penjejakan latar belakang diaktifkan.

## Kafe KHAR versi 0.4.4

Cari **Cafe KHAR** di KSAS. Pilih **Kafe Kolej Harun Aminurrashid → Directions → Choose a campus start → Hentian KHAR** untuk melihat laluan ke pin kafe berhampiran Dewan KHAR. Lokasi kafe dianggarkan daripada [rujukan awam](https://malaysia.worldplaces.me/city/tanjong-malim/view-place/2530464-cafe-khar-upsi.html). Pintu masuk sebenar belum disahkan di tapak.

## Laluan KAB dan KZ versi 0.4.3

- Cari **KAB**, **KZ**, **Kafe Kolej Za’ba**, **CU Mart** atau **Surau Al-Falah** di KSAS. Setiap lokasi mempunyai pin sendiri. Untuk menguji, buka **Directions → Choose a campus start**, pilih **Hentian KAB** dan jalankan simulasi. Panduan melalui pintu kolej sebelum menuju pin.
- Dari kampus lama atau luar UPSI, aplikasi menggabungkan pemanduan ke jalan awam di pintu kolej dengan sambungan berjalan kaki. Jalan kolej mempunyai akses terkawal. Ikut arahan pengawal, tempat berhenti yang dibenarkan dan laluan pejalan kaki sebenar.
- Pelan fasiliti tidak melabel setiap blok. KAB B, KAB D dan KZ C menggunakan pin anggaran. KAB E menggunakan mercu tanda berdekatan. KAB A dan C serta KZ A, B, D dan E menggunakan pin kolej masing-masing. Lihat [status pin](docs/pins.md).

Pada emulator Android Pixel 7 dalam mod luar talian, perjalanan [Blok 8 ke KAB](docs/blok8-kab-043.png) dianggarkan 1.3 km dan 18 minit. Perjalanan [Hentian KAB ke KZ](docs/hentian-kz-043.png) dianggarkan 574 m dan 8 minit. Jarak ini termasuk sambungan anggaran ke pin. Ujian lapangan masih diperlukan.

## Pembetulan versi 0.4.2

- **Offline** kekal aktif apabila bertukar ke **Satellite** dan kembali. Pilih ikon awan untuk menukar mod. Pemanduan jarak jauh menggunakan perkhidmatan dalam talian.
- **My location** memaparkan amaran jika tiada bacaan baharu selama 10 saat. Jarak garis lurus disembunyikan sehingga GPS pulih. Semasa panduan, amaran menandakan kedudukan terakhir belum dikemas kini.
- Seret peta atau ketik ruang kosong untuk mengabaikan permintaan pemusatan GPS yang masih menunggu. Menamatkan navigasi membatalkan penggunaan hasil pengiraan yang tiba lewat.
- Pautan kredit peta yang gagal dibuka memaparkan mesej kepada pengguna.

## Ketepatan GPS versi 0.4.1

Di Android, aktifkan lokasi tepat untuk UPSI Campus Navigation. Di peta, tekan **My location** dan tunggu sehingga 25 saat di tempat terbuka. Android melaporkan anggaran ketepatan dalam meter. Aplikasi menolak bacaan lama melebihi 10 saat, bacaan tanpa angka ketepatan yang sah dan lokasi anggaran sahaja. Bagi titik mula, aplikasi mencari bacaan dengan anggaran ralat sehingga 12 m selama 8 saat pertama dan sehingga 20 m selepas itu. Angka ini anggaran peranti dan bukan jaminan kedudukan sebenar.

Untuk memulakan perjalanan dari GPS, pilih **Directions → My location**. Jika pratonton lama dibuka semula, pilih titik mula terkini apabila diminta. Titik biru mengikut koordinat peranti. Garisan laluan boleh bermula pada jalan yang boleh dilalui berhampiran titik itu. Fungsi simulasi menggunakan perjalanan contoh sahaja.

## Reka bentuk versi 0.4.0

Buka [semakan dan tangkap layar](docs/semakan-0.4.0.md) untuk demo. Home memaparkan ilustrasi kampus, kotak carian, empat pintasan dan enam kategori dengan bilangan lokasi sebenar. Cuba **Office** untuk mencari Polis Bantuan. Ilustrasi ialah hiasan dan tidak digunakan untuk penentuan arah. Apabila ruang skrin mendatar terhad, ilustrasi disembunyikan supaya carian dan pemilih kampus mudah dicapai.

<img src="docs/mula-040.png" alt="Skrin pembukaan" width="200"> <img src="docs/ksajs-040.png" alt="Home kampus lama" width="200"> <img src="docs/ksas-040.png" alt="Home kampus baharu" width="200">

Carian, foto satelit UPSI 2026 dan laluan kampus tersedia tanpa internet. Pemanduan jarak jauh dan imej luar kawasan UPSI memerlukan internet. Gunakan APK ARM64 untuk telefon yang serasi dan APK x86_64 untuk emulator.

## Senarai bangunan dan lokasi

Buka [senarai semak untuk cetakan](docs/senarai-bangunan-upsi.pdf) atau [fail Excel untuk semakan](docs/senarai-bangunan-upsi.xlsx). Tab **KSAJS** dan **KSAS** memaparkan nama dalam aplikasi, ID carian, rujukan pin, lokasi yang berkongsi koordinat dan akses laluan. Tapis **Jenis → Bangunan / unit** untuk menyemak 122 entri bangunan, blok dan unit. Sebanyak 31 lokasi lain merangkumi pintu, hentian, ATM dan kawasan luar.

Pada Home KSAJS, pilih **Block** untuk melihat Blok A hingga D. Untuk mendapatkan lokasi fakulti bahasa, cari **FBK**. Di KSAS, pilih **Block** untuk blok akademik atau **College** untuk kolej kediaman.

<img src="docs/ksajs-040.png" alt="Pintasan Block pada Home KSAJS" width="220"> <img src="docs/ksajs-blocks.png" alt="Empat blok di KSAJS" width="220"> <img src="docs/ksajs-fbk.png" alt="FBK pada peta" width="220">

## Polis Bantuan

Dalam **Search on map**, pilih kampus dan taip `Polis Bantuan` atau `Auxiliary Police`. Pilih **PB-KSAJS** untuk pos Pintu Timur atau **PB-KSAS** untuk lokasi anggaran berhampiran DKP dan Padang Kawad. Nama yang sama boleh dicari melalui **Office** dan **Nearby Facilities**. Rujuk [catatan pin](docs/pins.md) untuk butiran.

<img src="docs/sat-ksajs-office.png" alt="Pos Pintu Timur KSAJS" width="220"> <img src="docs/sat-ksas-office.png" alt="Anggaran pejabat KSAS di selatan DKP" width="220"> <img src="docs/sat-location.png" alt="My location di Blok 8 KSAS pada emulator" width="220">

## Lokasi ujian Android Studio

**My location** membaca koordinat Android. Android Studio menggunakan GPS simulasi peranti maya dan mungkin bermula di California. Kad **EMULATOR GPS** menandakan kedudukan ujian. Telefon sebenar menggunakan lokasi yang dilaporkan peranti. Apabila **My location** diaktifkan dalam kawasan kampus, peta memaparkan pin kampus yang sepadan dengan bacaan GPS. Pilihan pada Home kekal seperti sebelumnya. Dari luar UPSI, pilih **Directions → My location** untuk merancang pemanduan dari jalan yang bersambung ke UPSI.

Untuk memilih lokasi maya, buka **Extended controls → Location → Single points**, pilih koordinat dan tekan **Set location**. Rujuk [panduan Android](https://developer.android.com/studio/run/emulator-extended-controls#location). KSAJS menggunakan Perpustakaan Tuanku Bainun (3.6841837, 101.5248944) dan KSAS menggunakan Blok 8 (3.722639, 101.525277) sebagai contoh. Tekan ikon sasaran pada peta untuk memusatkan semula.

Untuk menukar GPS ujian pada emulator yang sedang berjalan, gunakan satu arahan dalam terminal folder projek. Tetapan ini mempengaruhi semua aplikasi pada emulator tersebut. Gunakan `--device emulator-5556` jika nombor emulator berbeza.

```powershell
python tool/set_emulator_location.py KSAJS
python tool/set_emulator_location.py KSAS
```

## Ikut pergerakan dan cuba simulasi

**Di UPSI** — Pilih destinasi dan tekan **Directions → My location**. Benarkan lokasi tepat semasa aplikasi digunakan. Tekan **Start**. Titik biru bertukar menjadi anak panah apabila Android mengesan arah perjalanan atau selepas beberapa meter pergerakan. Bahagian atas peta menghadap arah perjalanan. Memusingkan telefon sambil berdiri tidak mengubah arah gerakan.

Seret peta atau tekan **Route overview** untuk memeriksa laluan. Kemajuan masih dikemas kini. Tekan **Recenter** supaya kamera kembali mengikuti kedudukan semasa. Tekan **End** untuk tamat. Kemas kini dihentikan apabila aplikasi masuk ke latar belakang. Jika GPS telah diaktifkan dari peta sebelum panduan bermula, peta kembali ke mod tersebut selepas **End**.

**Di luar kampus** — Pilih destinasi di KSAJS atau KSAS. Tekan **Directions → My location** dan tunggu laluan. Tekan **Start** untuk ikut pergerakan GPS atau **Steps** untuk semak belokan. Pemanduan dari jalan bersambung di Semenanjung menggunakan [OSRM FOSSGIS](https://routing.openstreetmap.de/about.html) dan memerlukan internet. Koordinat mula dan destinasi dihantar semasa perancangan serta pengiraan semula. Penyedia merekod permintaan dalam log. Tiada trafik langsung. Semak papan tanda, sekatan jalan dan akses pintu masuk. Jika di Sabah, Sarawak atau Labuan, pilih pratonton bahagian darat dari KLIA Terminal 1. Tiada laluan memandu terus merentasi laut.

**Semakan sempadan** — Laluan yang dikesan melencong ke Thailand dari timur laut dicuba semula melalui jalan Machang–Jeli. Saringan menggunakan nama jalan dan garis sempadan anggaran [Natural Earth](https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-admin-0-countries/). Saringan ini tidak boleh menjamin semua jalan kekal di Malaysia.

**Simulasi** — Untuk demo automatik dari mana-mana negeri, cari FKMT di KSAJS, tekan **Directions → Choose a campus start** dan pilih **Tuanku Bainun Library** untuk berjalan atau **KSAS · Baru → Blok 8 · FPM** untuk memandu. Tekan **Simulate trip**. Anak panah ungu menunjukkan simulasi dipercepat. Ikon jeda dan main menjeda atau menyambung simulasi. Simulasi menggunakan peta tempatan dalam mod OpenStreetMap dan tidak mengubah lokasi Android. **Start preview** mengekalkan pilihan langkah manual.

**Ketepatan GPS** — Android diminta menghantar kemas kini setiap saat walaupun ketika berhenti. Kekerapan sebenar bergantung pada peranti. Aplikasi menggunakan arah perjalanan Android jika sesuai atau membandingkan koordinat selepas pergerakan kira-kira 5 m atau lebih. Bacaan susulan yang melaporkan ralat melebihi 20 m semasa berjalan atau 35 m semasa memandu diabaikan dalam navigasi. Mesej **Waiting for accurate GPS** muncul sehingga bacaan lebih baik diterima.

Dalam ujian pada emulator Pixel 7, kedudukan GPS disimulasikan dari Perpustakaan Tuanku Bainun ke FKMT. Aplikasi mengemas kini arahan ke Jalan Guru dan mengesan ketibaan. Gambar kedua menunjukkan simulasi automatik Blok 8 ke FKMT. Ketepatan di lokasi sebenar masih perlu diuji.

<img src="docs/gps-turn.png" alt="Penanda biru semasa ujian GPS pada emulator" width="220"> <img src="docs/gps-simulation.png" alt="Penanda ungu semasa simulasi memandu" width="220">

## Laluan KSAS ↔ KSAJS

1. Buka **Campus Map → Search on map**. Di bahagian atas carian, pilih kampus destinasi. Contohnya pilih **KSAJS · Lama**, taip `FKMT`, kemudian tekan nama fakulti.
2. Tekan **Directions → Choose a campus start**. Pilih **KSAS · Baru**, taip `Blok 8` dan tekan **Blok 8 · FPM**. Jika menggunakan kedudukan telefon di KSAS, pilih **My location** di langkah ini.
3. **Inter-campus drive** menunjukkan keseluruhan laluan. Cuba **Steps** untuk senarai belokan, **Start preview → Next step** untuk pratonton manual, **Simulate trip** untuk simulasi automatik atau **Start** apabila menggunakan GPS. Gunakan **End** dan tukar destinasi untuk perjalanan pulang. Kedua-dua pilihan kampus dalam carian dan titik mula boleh ditukar secara berasingan.
4. Peta OpenStreetMap menyokong mod luar talian. Tekan ikon awan sebelum memulakan perjalanan. Data jalan antara kampus disertakan dalam APK.

Dalam kampus yang sama, aplikasi mengira laluan berjalan kaki. Antara kampus, ia mengira laluan memandu mengikut arah segmen dan sekatan belokan yang direkodkan. Dalam simulasi versi ini, Blok 8 ke FKMT kira-kira **7.1 km, 15 minit** dan FKMT ke Blok 8 kira-kira **8.9 km, 18 minit**. Anggaran menggunakan 30 km/j dan dibundarkan ke atas. Ia tidak mengambil kira trafik langsung atau masa menunggu di pintu masuk.

Laluan kenderaan berakhir di jalan berhampiran destinasi. Garisan bertitik menyambung pin ke jalan secara anggaran. Semak akses, papan tanda dan keadaan sebenar sebelum perjalanan. Laluan ini belum diuji dengan pemanduan sebenar. Bagi KAB dan KZ, bahagian berjalan kaki menggunakan laluan dalaman yang dipetakan untuk pengguna dengan kebenaran masuk.

<img src="docs/drive-select.png" alt="Pilihan kampus untuk titik mula" width="220"> <img src="docs/gps-options.png" alt="Laluan Blok 8 ke FKMT dalam mod luar talian" width="220"> <img src="docs/drive-steps.png" alt="Arahan memandu dan susur keluar bulatan" width="220">

**Demo kampus baharu** — Pilih **KSAS · Baru → Block → Blok 8 · FPM → Directions → Choose a campus start**. Cari `DKP` dan pilih **Dewan Kuliah Pusat**. Tekan **Start preview** untuk mengikuti laluan. Untuk kolej, cuba `KAB Blok D`. Gunakan suis di Home untuk menukar kampus.

Rujuk [skop dan sumber pin](docs/pins.md) dan [jadual semakan koordinat](docs/semakan-pin.csv) sebelum demonstrasi. Sesetengah destinasi menggunakan titik rujukan kompleks. Dalam ujian APK pada Pixel 7, pilihan DKP ke Blok 8 memaparkan anggaran 845 m dan 12 minit. Laluan ini mengikut jaringan jalan yang dipetakan. Laluan pejalan kaki antara bangunan yang belum direkodkan boleh memendekkan perjalanan sebenar.

<img src="docs/ksas-040.png" alt="Pilihan kampus pada Home" width="200"> <img src="docs/ksas-map.png" alt="Peta KSAS dan kumpulan pin" width="200"> <img src="docs/ksas-blok8.png" alt="Blok 8 pada peta luar talian" width="200"> <img src="docs/ksas-route.png" alt="Pratonton DKP ke Blok 8" width="200">

Paparan versi terdahulu di bawah menunjukkan fungsi asas.

<img src="docs/welcome.png" alt="Skrin pembukaan" width="230"> <img src="docs/location-details.png" alt="Butiran FKMT dan anggaran perjalanan" width="230"> <img src="docs/offline-route.png" alt="Pratonton laluan luar talian pada emulator" width="230">

<img src="docs/campus-map.png" alt="Peta KSAJS dengan pin lokasi di atas OpenStreetMap" width="230">

## Cara menjalankan aplikasi

Buka folder projek yang mengandungi `pubspec.yaml` dalam VS Code. Hidupkan emulator Android atau sambungkan telefon yang telah mengaktifkan USB debugging. Jalankan arahan berikut dalam terminal projek.

```powershell
flutter pub get
flutter devices
flutter run
```

Jika ada beberapa peranti, gunakan `flutter run -d ID_PERANTI` dengan ID daripada `flutter devices`. Versi pembangunan yang digunakan ialah Flutter 3.41.6 dan Dart 3.11.4.

## Peta dalam aplikasi

**Peta luar talian** tersedia dalam versi OpenStreetMap. Tekan ikon awan di hujung bar carian untuk memilih **Offline**. Peta tempatan memaparkan jalan, bangunan, kawasan hijau dan sungai sekitar kampus pilihan. Carian, pemilihan pin dan pengiraan laluan boleh digunakan tanpa internet. Tekan ikon awan sekali lagi untuk kembali ke peta dalam talian. Jika jubin peta dalam talian gagal dimuatkan, aplikasi memaparkan peta tempatan dan butang **Retry map**. Peta tempatan meliputi kampus yang dipilih dan jalan penghubung semasa navigasi antara kampus.

### Foto satelit dan pin bangunan

Dalam binaan tanpa kunci Google, **Satellite** menggunakan semula paparan versi 0.3.8. Foto Sentinel-2 UPSI disimpan di dalam aplikasi bersama data jalan dan bangunan. Peta menggunakan satu kamera Flutter untuk imej, pin dan laluan. Paparan Esri, menu pertukaran sumber dan kebergantungan WebView telah dikeluarkan. Apabila kawasan luar liputan foto UPSI kelihatan, aplikasi boleh memuatkan imej EOX dari internet. Pertukaran **Map** dan **Satellite** mengekalkan pusat dan tahap zum.

1. Buka **Campus Map → Search on map**, pilih **KSAS** dan cari `PKU`. Pilih **University Health Centre · KSAS**.
2. Tekan **Satellite**. Zum menggunakan dua jari atau butang + dan −. Kod lokasi akan muncul apabila ada ruang. Tekan pin bernombor untuk memilih tempat yang berkongsi pin atau berdekatan.
3. Pada foto setempat, jalan utama berwarna kuning, jalan tempatan putih dan laluan pejalan kaki hijau muda. Garis putih di sekeliling bangunan, sungai dan tasik menggunakan data OpenStreetMap. Garis biru menunjukkan laluan yang dikira apabila navigasi aktif.
4. Tekan **Directions** untuk merancang laluan atau **Map** untuk kembali ke peta jalan. Binaan yang menggunakan kunci Google Maps SDK kekal menggunakan Google Hybrid.

<img src="docs/satelit-ksajs-040.png" alt="Paparan KSAJS" width="200"> <img src="docs/pku-2026.png" alt="Peta tahun 2026 sekitar PKU" width="200"> <img src="docs/shared-pin.png" alt="Pilihan destinasi pada pin berkongsi" width="200">

PKU dan PRKU berkongsi titik rujukan di jalan masuk. PRKU menggunakan PKU sebagai mercu tanda. Pin ini tidak mengesahkan kedudukan bangunan kolej baharu.

**Tarikh foto di PKU**. Piksel di koordinat PKU, 3.7224575° U dan 101.5348855° T, datang daripada [Sentinel-2A pada 5 Disember 2026](https://earth-search.aws.element84.com/v1/collections/sentinel-2-l2a/items/S2A_47NQE_20261205_0_L2A). Resolusi asal ialah 10 m setiap piksel. Gunakan foto ini untuk meninjau perubahan tapak. Ia tidak cukup terperinci untuk mengesahkan status siap, nama kolej atau pintu masuk.

**Sumber data**. Contains modified Copernicus Sentinel data 2026. [Sentinel-2 Cloud-Optimized GeoTIFFs](https://registry.opendata.aws/sentinel-2-l2a-cogs/) diakses pada 28 Disember 2026. Imej kawasan UPSI menggabungkan bahagian cerah enam rakaman T47NQE pada 29 September, 19 Oktober, 3 November, 3, 5 dan 13 Disember 2026. Rakaman pada 18, 23 dan 25 Disember dilindungi awan di PKU. Fail [build_satellite.py](tool/build_satellite.py) menggunakan pengelasan awan SCL, warna sebenar TCI dan unjuran EPSG:3857. Ini ialah imej tetap. Pemasangan APK tidak mengambil rakaman baharu secara automatik. Jika ingin membina semula aset, gunakan Python dengan rasterio, Pillow dan numpy. Jalankan `python tool/build_satellite.py` dari folder projek sebelum membina APK.

Di luar liputan foto UPSI, Satellite menggunakan [EOX Sentinel-2 cloudless 2024](https://maps.eox.at/) dengan lesen [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). Garisan bangunan dan jalan menggunakan data [OpenStreetMap](https://www.openstreetmap.org/copyright).

### Cara mengaktifkan Google Maps dan satelit Google

1. Pilih projek Google Cloud, pautkan akaun pengebilan dan aktifkan [Maps SDK for Android](https://console.cloud.google.com/apis/library/maps-android-backend.googleapis.com). Semak syarat pengebilan akaun sebelum mengaktifkan perkhidmatan.
2. Di [Credentials](https://console.cloud.google.com/google/maps-apis/credentials), cipta kunci API. Di **Application restrictions**, pilih **Android apps** dan tambah nama pakej `my.edu.upsi.upsi_campus_navigation` bersama SHA-1 sijil ujian komputer ini, `42:1A:3B:E3:1D:CF:9B:40:8F:DE:94:7F:7B:11:70:BB:B3:8F:12:92`. Di **API restrictions**, hadkan akses kepada **Maps SDK for Android**. Simpan perubahan.
3. Buka `android/secrets.properties`. Jika fail belum wujud, salin [secrets.properties.example](android/secrets.properties.example) ke nama itu. Masukkan kunci terus selepas `MAPS_API_KEY=` pada satu baris tanpa tanda petik. Jangan kongsi kunci dalam chat atau masukkan fail ke Git. Pemboleh ubah persekitaran `MAPS_API_KEY` mengatasi nilai fail jika ditetapkan.
4. Hentikan sesi Flutter yang lama dan jalankan `flutter run -d emulator-5554` atau gunakan ID peranti sebenar. Gradle membaca kunci semasa binaan, jadi hot reload sahaja tidak mencukupi. Untuk APK baharu, gunakan arahan binaan di bawah.
5. Buka **Campus Map**. Semak logo Google, tukar ke **Satellite** dan tekan ikon lokasi. Jika peta Google kosong, semak internet, pengaktifan SDK, pengebilan, nama pakej dan SHA-1. Sebarang nilai kunci yang berisi memilih Google semasa binaan. Kosongkan nilai kunci dan bina semula untuk kembali ke versi demonstrasi.

SHA-1 di atas khusus untuk sijil ujian tempatan. Untuk komputer atau sijil lain, jalankan `.\gradlew.bat signingReport` dari folder `android` dan gunakan SHA-1 varian yang dipasang. Rujuk [panduan konfigurasi Flutter Google Maps](https://developers.google.com/maps/flutter-package/config) dan [panduan keselamatan kunci](https://developers.google.com/maps/api-security-best-practices).

## Directions dalam kampus

Dalam **Location details**, tekan **Choose starting point** untuk mengira jarak berjalan, anggaran masa dan pratonton peta kecil. Pilih **My location** untuk GPS atau **Choose a campus start** untuk pratonton antara dua tempat. Tekan **Directions** untuk meneruskan perjalanan yang sama. Jika lokasi telah diperoleh melalui **Nearby Facilities** di UPSI, halaman butiran boleh menggunakan bacaan itu untuk anggaran setempat. Senarai Nearby menyusun lokasi mengikut jarak garis lurus.

Fungsi ini merujuk kepada skrin **Route to Destination** dalam Rajah 3.4, muka surat 42 laporan FYP. Ia mengira laluan dalam telefon menggunakan data jalan di kampus yang dipilih pada Home.

<img src="docs/walking-route.png" alt="Laluan dari Perpustakaan Tuanku Bainun ke FKMT" width="255"> <img src="docs/walking-steps.png" alt="Senarai arahan belokan dengan jarak setiap langkah" width="255">

**Demo tanpa menukar lokasi GPS emulator**

1. Cari `FKMT` melalui **Search Destination**. Pilih fakulti dan tekan **Directions**. Butang yang sama terdapat pada kad selepas memilih pin pada peta.
2. Tekan **Choose a campus start** dan pilih **Tuanku Bainun Library**. Data semasa menghasilkan anggaran **316 m** dan **5 minit**. Garisan biru mengikut jalan yang dipetakan. Garisan bertitik menunjukkan anggaran sambungan dari pin ke jalan. Gunakan laluan bertanda dan semak papan tanda pintu masuk.
3. Tekan **Steps** untuk melihat senarai belokan. Tekan **Start preview** dan **Next step** untuk mengikuti setiap arahan secara manual. Tekan ikon anak panah empat penjuru untuk melihat keseluruhan laluan atau ikon satelit untuk menukar latar peta. Tekan **End** atau butang kembali untuk menamatkan pratonton.

**Panduan GPS semasa berjalan**

Pilih **Directions → My location → Start** semasa berada berhampiran kampus. Butang **Recenter** memusatkan semula kamera pada lokasi pengguna. Aplikasi mengemas kini jarak dan arahan apabila kedudukan berubah. Ia mengira semula laluan jika bacaan tersasar lebih 30 m daripada laluan atau berpatah balik lebih 35 m. Pada jarak 15 m dari pin, aplikasi memaklumkan bahawa pengguna sudah berhampiran destinasi. Jika titik mula melebihi 80 m dari rangkaian jalan tempatan, pilih titik mula kampus untuk pratonton. Untuk menguji GPS di emulator, lihat langkah 6 dalam bahagian demonstrasi.

Masa berjalan dikira pada kadar andaian 75 meter seminit dan dibundarkan ke atas. Data ini meliputi jalan dan laluan yang bersambung, termasuk jalan perkhidmatan. Liputan kaki lima, pagar, lintasan, pintu masuk, tangga dan penutupan sementara mungkin tidak lengkap. Semak keadaan sebenar sebelum menggunakan sesuatu laluan. Dalam kampus yang sama, arahan berjalan kaki dipaparkan dalam bentuk teks dan peta.

### Keperluan pangkalan data

Supabase dan Firebase adalah pilihan untuk skop semasa. Direktori bangunan dan rangkaian jalan disertakan dengan aplikasi. Perubahan pada fail tempatan memerlukan binaan semula APK. [Supabase](https://supabase.com/docs) boleh digunakan kemudian jika pentadbir perlu mengemas kini data untuk semua pengguna, mengurus akaun atau menerima laporan penutupan laluan. Pengiraan laluan masih memerlukan algoritma navigasi. Aplikasi tidak menghantar koordinat perjalanan ke pelayan pengiraan laluan. Internet diperlukan untuk memuat turun imej peta yang belum disimpan dalam cache.

## Cari kod mengikut bahagian

Mulakan pembentangan kod dengan [home_page.dart](lib/features/home/home_page.dart). Kaedah `build` menyusun komponen Home. Fungsi `_search`, `_openMap`, `_nearby` dan `_help` menghubungkan komponen itu kepada tindakannya.

| Bahagian | Fail | Perkara yang boleh ditunjukkan |
| --- | --- | --- |
| Permulaan | [main.dart](lib/main.dart) dan [app.dart](lib/app.dart) | Menggunakan tema aplikasi dan membuka skrin pembukaan |
| Skrin pembukaan | [welcome_page.dart](lib/features/welcome/welcome_page.dart) | Pilihan kampus dan butang Log in / Register |
| Pengepala | [home_header.dart](lib/features/home/widgets/home_header.dart) | Ucapan mengikut jam peranti, tajuk, ikon pin dan bar carian |
| Tindakan pantas | [quick_actions.dart](lib/features/home/widgets/quick_actions.dart) | Empat kad tindakan dan susunan untuk skrin kecil |
| Lokasi popular | [popular_locations.dart](lib/features/home/widgets/popular_locations.dart) | Kategori, See all dan pintasan Block di KSAJS atau College di KSAS |
| Navigasi bawah | [home_navigation.dart](lib/features/home/widgets/home_navigation.dart) | Home, Map, Search dan Help |
| Carian | [search_sheet.dart](lib/features/search/search_sheet.dart) | Carian langsung dan penapis kategori |
| Pilihan kampus | [campus_selector.dart](lib/features/home/widgets/campus_selector.dart) dan [campus.dart](lib/core/campus.dart) | Pilihan kampus pada skrin pembukaan, Home dan carian |
| Senarai destinasi | [ksajs_locations.dart](lib/data/ksajs_locations.dart), [ksas_locations.dart](lib/data/ksas_locations.dart), [complex_blocks.dart](lib/data/complex_blocks.dart) | Bangunan dan blok setiap kampus |
| Data | [campus_place.dart](lib/core/campus_place.dart) dan [campus_locations.dart](lib/data/campus_locations.dart) | Struktur Jadual 3.3, koordinat dan kata kunci |
| Maklumat lokasi | [place_tile.dart](lib/features/locations/place_tile.dart), [location_details_page.dart](lib/features/locations/location_details_page.dart) dan [location_preview.dart](lib/features/locations/location_preview.dart) | Butiran destinasi, pilihan mula, jarak dan masa, pratonton laluan |
| Peta luar talian | [local_campus_layer.dart](lib/features/map/local_campus_layer.dart) | Paparan geometri tempatan serta garisan laluan yang dikongsi dengan peta kecil |
| Buka peta | [campus_map.dart](lib/features/map/campus_map.dart) | Menentukan pembekal peta dan membuka skrin kampus atau destinasi |
| Skrin peta | [campus_map_page.dart](lib/features/map/campus_map_page.dart) | Kamera, pilihan destinasi, carian dan kemas kini lokasi |
| Google Maps | [google_campus_layer.dart](lib/features/map/google_campus_layer.dart) | Google Maps SDK, paparan biasa, satelit dan pin |
| Ilustrasi | [campus_landscape.dart](lib/core/campus_landscape.dart) | Lukisan dua kampus dengan CustomPainter |
| Ikon kategori | [place_badge.dart](lib/core/place_badge.dart) | Warna, ikon dan saiz penanda kategori |
| Foto satelit | [satellite_detail_layer.dart](lib/features/map/satellite_detail_layer.dart) dan [campus_geometry.dart](lib/features/map/campus_geometry.dart) | Garisan vektor di atas foto 2026 dan geometri yang dikongsi oleh kedua-dua kampus |
| Peta tanpa kunci | [open_campus_layer.dart](lib/features/map/open_campus_layer.dart) dan [map_credits.dart](lib/features/map/map_credits.dart) | OpenStreetMap, Sentinel-2, percubaan semula dan lesen |
| Butang dan kad | [map_controls.dart](lib/features/map/map_controls.dart) dan [map_place_card.dart](lib/features/map/map_place_card.dart) | Bar carian, tukar lapisan, lokasi semasa, kembali ke kampus dan kad destinasi |
| Koordinat | [map_points.dart](lib/features/map/map_points.dart) | Pusat kampus dan pengumpulan lokasi yang berkongsi pin |
| Pilihan mod | [route_planner.dart](lib/features/directions/route_planner.dart) | Pilih rangkaian berdasarkan kampus asal atau kedudukan GPS dan destinasi |
| Indeks segmen | [segment_index.dart](lib/features/directions/segment_index.dart) | Menapis segmen mengikut grid sebelum mengukur jarak sebenar ke jalan |
| Pemanduan jauh | [malaysia_drive.dart](lib/features/directions/malaysia_drive.dart) | Permintaan OSRM, geometri jalan, semakan sempadan dan arahan |
| Antara kampus | [drive_network.dart](lib/features/directions/drive_network.dart) dan [driving_steps.dart](lib/features/directions/driving_steps.dart) | Algoritma A*, jalan sehala, sekatan belokan dan susur keluar bulatan |
| Pengiraan laluan | [walk_network.dart](lib/features/directions/walk_network.dart) | Mencari segmen jalan terdekat dan menggunakan algoritma Dijkstra untuk memilih laluan terpendek dalam rangkaian |
| Jarak dan belokan | [campus_route.dart](lib/features/directions/campus_route.dart) | Geometri laluan, arah kompas, belokan dan masa berjalan |
| Arah dan pergerakan | [travel_heading.dart](lib/features/directions/travel_heading.dart), [follow_camera.dart](lib/features/map/follow_camera.dart) dan [travel_marker.dart](lib/features/map/travel_marker.dart) | Pengiraan arah gerakan, putaran peta dan penanda |
| Simulasi | [route_simulation.dart](lib/features/directions/route_simulation.dart) dan [movement_test.dart](test/movement_test.dart) | Perjalanan automatik sepanjang laluan serta ujian pergerakan dan GPS |
| Navigasi | [route_session.dart](lib/features/directions/route_session.dart) | Kemajuan GPS, pengiraan semula, ketibaan dan pratonton manual |
| Antara muka Directions | [direction_sheets.dart](lib/features/directions/direction_sheets.dart) dan [directions_panel.dart](lib/features/directions/directions_panel.dart) | Pilihan titik mula, senarai arahan dan butang kawalan |
| Lokasi semasa | [location_service.dart](lib/features/nearby/location_service.dart) dan [nearby_sheet.dart](lib/features/nearby/nearby_sheet.dart) | Kebenaran Android, bacaan lokasi, susunan jarak dan percubaan semula |
| Bantuan | [help_sheet.dart](lib/features/help/help_sheet.dart) | Panduan penggunaan |
| Rupa aplikasi | [app_theme.dart](lib/core/app_theme.dart) dan [campus_sheet.dart](lib/core/campus_sheet.dart) | Warna, fon Poppins dan panel yang dikongsi |

## Cadangan demonstrasi kepada juri

1. Tunjukkan halaman utama dan padankan empat tindakan pantas dengan Rajah 3.3.
2. Tekan **Search Destination** dan taip `FKMT`. Buka keputusan untuk melihat nama fakulti dan lokasinya. Ulang carian dengan `fakulti komputeran` bagi menunjukkan sokongan bahasa Melayu.
3. Tekan **Library** untuk melihat kategori perpustakaan sahaja. Pilih **All** untuk melihat direktori. Masukkan perkataan yang tiada dalam direktori dan pilih **Show all locations**.
4. Tekan **Nearby Facilities**. Benarkan lokasi untuk menyusun kemudahan mengikut jarak garis lurus. Jika kebenaran ditolak, **Browse without location** masih membolehkan carian.
5. Buka **Campus Map**. Pilih **Search on map** dan cari `FKMT`. Tekan **Satellite**, cuba zum dan semak pin. Seret peta, zum keluar dan zum masuk semula. Pastikan foto 2026 dan pin kekal dipaparkan. Zum dekat untuk melihat garis bangunan yang tersedia. Tekan ikon carian di atas, pilih **KSAS**, cari `DKP` dan tekan **Directions**. Semak destinasi dalam perancang laluan.
6. Tekan ikon sasaran **My location** dan benarkan lokasi. Ikon sekolah **Back to campus** memusatkan semula peta pada UPSI. Jika emulator berada jauh dari kampus, tetapkan lokasi simulasi melalui **Extended controls → Location**. Contohnya, gunakan latitud `3.6841837` dan longitud `101.5248944` untuk perpustakaan. Gunakan butang kembali Android untuk pulang.

## Skop dan sumber data

Direktori tempatan mengandungi 50 destinasi KSAJS dan 103 destinasi KSAS pada 106 koordinat berbeza. Carian dan laluan berjalan kaki berfungsi dalam kampus yang dipilih. Data rujukan ialah [direktori UPSI](https://www.upsi.edu.my/campus/), [kolej kediaman](https://www.upsi.edu.my/accommodations/), pelan UPSI dan OpenStreetMap. Baca [panduan sumber, tahap ketepatan dan langkah semakan](docs/pins.md).

- **KSAS** menggunakan [rangkaian KSAS](assets/data/ksas_walk.json) dengan 1,769 nod dan 1,942 segmen serta [peta gabungan](assets/data/intercampus_basemap.json). Rangkaian berjalan kaki KAB dan Kolej Za’ba disambungkan melalui satu pintu. Hentian KAB kekal sebagai destinasi berasingan.
- **KSAJS** menggunakan pin PTB untuk T’cer Cafe, Costa Coffee dan kedai buku. FBK mempunyai pin sendiri. Pin Blok B sementara merujuk Blok A. Pintu masuk sebenar perlu disahkan di tapak.
- **Nearby Facilities** meminta satu bacaan lokasi setiap kali senarai dibuka atau disegar semula. Pada peta, **My location** memulakan kemas kini kedudukan peranti semasa skrin peta aktif. Aplikasi tidak menyimpan sejarah lokasi. Kedudukan bergantung pada ketepatan lokasi Android dan koordinat pin. Pembekal peta menerima permintaan imej bagi kawasan yang dipaparkan.
- Kad destinasi dan senarai Nearby menggunakan jarak garis lurus. **Directions** mengira panjang laluan jalan serta anggaran sambungan di kedua-dua hujung.
- [Data rangkaian jalan KSAJS](assets/data/ksajs_walk.json) mengandungi 1,112 nod dan 1,249 segmen daripada [OpenStreetMap](https://www.openstreetmap.org/copyright), © OpenStreetMap contributors. Data terbitan ini disediakan di bawah [Open Database License 1.0](https://opendatacommons.org/licenses/odbl/1-0/). [Skrip pengekstrakan](tool/build_walk_network.py) menapis jenis jalan, sekatan akses yang ditanda dan komponen yang bersambung dengan Lingkaran Budiman. Untuk membina semula, simpan [petikan JSON kawasan](https://api.openstreetmap.org/api/0.6/map.json?bbox=101.5165,3.6765,101.5350,3.6950) ke `.work/ksajs.json`, kemudian jalankan `python tool/build_walk_network.py .work/ksajs.json` dan `flutter test`. Semak perubahan sebelum membina APK.

## Data jalan antara kampus

[Rangkaian memandu](assets/data/intercampus_drive.json) dan [peta luar talian](assets/data/intercampus_basemap.json) berasal daripada [petikan OpenStreetMap](https://api.openstreetmap.org/api/0.6/map.json?bbox=101.502,3.6765,101.548,3.737), © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Rangkaian merangkumi 6,011 nod dan 10,924 segmen berarah. [Skrip penjana](tool/build_drive_network.py) mengambil kira sekatan kenderaan, pintu yang dihadkan, [jalan sehala](https://wiki.openstreetmap.org/wiki/Key:oneway) dan [larangan membelok](https://wiki.openstreetmap.org/wiki/Relation:restriction) yang ada dalam petikan. Ia mengekalkan sejarah segmen yang diperlukan apabila larangan merentasi beberapa jalan.

Untuk membina semula, simpan petikan dalam `.work/both.json` dan jalankan arahan berikut dari folder projek.

```powershell
python tool/build_drive_network.py .work/both.json
python tool/build_campus_map.py .work/both.json intercampus
flutter test test/intercampus_test.dart
```

[Ujian antara kampus](test/intercampus_test.dart) menyemak 5,280 perjalanan berarah antara 40 titik KSAJS dan 66 titik KSAS, termasuk ujian berasingan untuk larangan membelok dan jalan sehala. Ini mengesahkan kesinambungan dalam rangkaian peta. Semak keadaan semasa dan akses sebenar di lapangan.

## Ujian dan APK

Gunakan [senarai semak ujian telefon](docs/ujian-lapangan.csv) untuk merekodkan keputusan sebenar. Semua baris bermula dengan status **Belum diuji**. Gunakan salinan berasingan untuk setiap peranti. Simpan catatan pintu masuk, ketepatan pin, kesesuaian laluan dan masa perjalanan. Ujian peranti dan maklum balas pengguna perlu dibuat di lapangan.

[Ujian paparan](test/presentation_test.dart) menyemak skrin pembukaan pada skrin kecil, aliran GPS dan pratonton, penggunaan semula bacaan lokasi, serta peta tempatan tanpa permintaan jubin. [Data peta luar talian](assets/data/intercampus_basemap.json) disediakan di bawah [Open Database License 1.0](https://opendatacommons.org/licenses/odbl/1-0/), © OpenStreetMap contributors. Bina semula dengan `python tool/build_campus_map.py .work/both.json intercampus` menggunakan petikan kedua-dua kampus. Geometri bangunan dan jalan ialah rujukan visual sahaja. Algoritma laluan menggunakan fail rangkaian jalan yang ditapis secara berasingan.

[Ujian rangkaian](test/walk_network_test.dart) menyemak semua pasangan titik laluan berbeza bagi kedua-dua kampus, laluan yang terputus, koordinat di luar kawasan, pengiraan semula dan ketibaan. Ujian ini mengesahkan sambungan dalam data peta. Pemeriksaan laluan di kampus masih diperlukan.

Dalam versi 0.3.4 pada emulator Pixel 7, APK tanpa kunci berjaya memaparkan kedua-dua lapisan peta dan kedudukan simulasi Android. Carian `FKMT` memusatkan pin dan mengekalkan pilihan apabila bertukar ke **Satellite**. Pin perpustakaan menawarkan beberapa pilihan termasuk **Tuanku Bainun Library** dan **T’cer Cafe**. Butang kembali Android memulangkan pengguna ke Home apabila peta dibuka dari Home.

Dalam [ujian GPS pada emulator Pixel 7](docs/nearby-simulation.png), koordinat peranti disimulasikan pada pin Perpustakaan Tuanku Bainun. Senarai memaparkan perpustakaan pada 0 m dan Dewan SITC pada 128 m. T’cer Cafe turut dipaparkan pada 0 m kerana menggunakan pin perpustakaan. Ujian ini menyemak susunan dan pengiraan jarak. Ketepatan GPS di kampus masih memerlukan ujian lapangan.

```powershell
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64,android-x64 --split-per-abi
```

Fail dalam `build/app/outputs/flutter-apk/` ialah `app-arm64-v8a-release.apk` untuk telefon ARM64 dan `app-x86_64-release.apk` untuk emulator x86_64. Kekalkan `--split-per-abi` untuk kemas kini versi 0.4.1 dan seterusnya kerana kod versi Android berbeza mengikut seni bina. Projek menggunakan kunci ujian Android untuk demonstrasi tempatan. Penerbitan di Play Store memerlukan konfigurasi tandatangan pengeluaran sendiri.

Fon Poppins disertakan bersama [lesen OFL](assets/fonts/OFL.txt). Ikon menggunakan [Lucide](https://lucide.dev/) dan Material Icons.
