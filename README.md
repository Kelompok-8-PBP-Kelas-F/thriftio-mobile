# Thrift.io — Mobile

## Anggota Kelompok

| No | Nama | NPM |
| :-: | :--- | :--- |
| 1 | Luthfi Ahmad Fadhlan | 2506617203 |
| 2 | Maulana Farrel Arvindra | 2506552802 |
| 3 | Muhammad Nabil Hariri | 2506602302 |
| 4 | Marclay Ardell Taufiqurrachman Harahap | 2506621024 |
| 5 | Razan Alif Azhima | 2506632942 |

---

## Deskripsi Aplikasi

**Thrift.io** adalah aplikasi *mobile* berbasis Flutter yang mengusung konsep *slow fashion* dan *conscious shopping*. Aplikasi ini berfokus pada ekosistem *thrifting* (pasar barang *preloved* layak pakai) untuk mengurangi limbah *fashion* dan mendorong gaya hidup berkelanjutan.

Selain berfungsi sebagai *marketplace* jual-beli barang *preloved*, Thrift.io juga menjadi ruang komunitas bagi pecinta mode melalui fitur pencarian acara *thrifting* terdekat, pusat komunitas yang menggabungkan berita mode dan forum diskusi, serta kanvas *outfit builder* untuk memadupadankan pakaian dari foto.

---

## Tautan Penting

- **Backend Django / Web PTS (PWS):** https://luthfi-ahmad51-thriftio.pws.cs.ui.ac.id/
- **Repository Backend Django (PTS):** https://github.com/Kelompok-8-PBP-Kelas-F/pbp-kel-8
- **Video Demo Aplikasi:** [Demo-Thriftio.mp4 (Google Drive)](https://drive.google.com/file/d/1G7ERXb_xEPpa7DbXOXQoqCdT7Fsyxxs0/view?usp=drivesdk)
- **Tautan Unduh Aplikasi (Bitrise):** [Install Thrift.io (Android)](https://app.bitrise.io/app/86e5a312-893d-4547-94cd-131708585e9c/installable-artifacts/387656f8a73bee58/public-install-page/a3d98e43631c348c9180dbc9b26d217b)
- **Desain UI/UX Mobile App (Figma):** [Thrift.io — Mobile App Screens](https://www.figma.com/design/H6BsfK1mgTE7RZRbtNPSYi/Thrift.io?node-id=498-107)

---

## Daftar Modul & Pembagian Kerja

| No | Modul | Penanggung Jawab (PIC) | Deskripsi Singkat |
| :-: | :--- | :--- | :--- |
| 1 | **Autentikasi & Profil Pengguna** | Marclay Ardell Taufiqurrachman Harahap | Registrasi, login, logout, serta manajemen profil pengguna yang terintegrasi dengan sesi Django. |
| 2 | **Preloved Items Marketplace** | Muhammad Nabil Hariri *(Seller)* & Luthfi Ahmad Fadhlan *(Buyer)* | CRUD daftar barang *preloved*, pencarian, filter kategori, wishlist, pengelolaan toko penjual, dan alur transaksi/keranjang belanja. |
| 3 | **Fashion/Thrifting Event Near You** | Razan Alif Azhima | Pemetaan interaktif dan daftar acara *fashion* (bazar, pameran, *swap meet*) di sekitar pengguna. |
| 4 | **Fashion News** *(Tab Komunitas)* | Marclay Ardell Taufiqurrachman Harahap | Agregasi dan kurasi artikel atau berita terbaru seputar *slow fashion* dan tren mode. |
| 5 | **Fashion Forum** *(Tab Komunitas)* | Maulana Farrel Arvindra | Wadah diskusi komunitas untuk berbagi tips *styling*, perawatan pakaian, dan diskusi *sustainable fashion*. |
| 6 | **Outfit Builder from Photos** | Razan Alif Azhima | Fitur interaktif untuk mengunggah foto pakaian dari galeri/kamera, menghapus latar belakang, dan memadupadankan (*mix and match*) pakaian di kanvas virtual. |

> **Catatan Navigasi:** Pada aplikasi *mobile*, modul **Fashion Forum** dan **Fashion News** digabungkan di dalam satu tab navigasi **Komunitas** dengan pemilih sub-bagian (*Forum* / *Berita*), sementara implementasi kode masing-masing tetap terpisah pada folder fiturnya.

---

## Peran / Aktor Pengguna Aplikasi

1. **Guest (Pengunjung Belum Login)**
   - Dapat melihat halaman beranda, membaca artikel berita *fashion*, menelusuri daftar dan peta acara *thrifting*, melihat katalog *marketplace*, serta membaca diskusi publik di forum.
   - Tidak dapat melakukan aksi yang memodifikasi data (seperti menjual barang, membuat *thread*/komentar, atau menyimpan wishlist/outfit) sebelum masuk ke akun.
2. **Registered User (Pembeli & Penjual)**
   - Memiliki seluruh akses *Guest*, ditambah akses penuh untuk mengelola profil, menjual dan mengelola barang *preloved* di toko sendiri, menyimpan *wishlist* / melakukan pembelian, membuat *thread* dan balasan di forum, mendaftar/menyimpan acara, serta menggunakan fitur *Outfit Builder*.
3. **Admin / Moderator**
   - Memiliki hak akses untuk mengelola data pengguna, meninjau atau menghapus *listing* barang yang melanggar aturan, mengelola kurasi artikel berita, serta memoderasi konten pada forum diskusi.

### Akun Testing (PWS)

Akun berikut sudah terdaftar pada backend PWS (`https://luthfi-ahmad51-thriftio.pws.cs.ui.ac.id/`) dan dapat langsung digunakan untuk pengujian aplikasi:

| Username | Email | Password | Peran |
| :--- | :--- | :--- | :--- |
| `demo_arya` | `demo_arya@gmail.com` | `Password123!` | Registered User |
| `demo_bima` | `demo_bima@gmail.com` | `Password123!` | Registered User |
| `demo_citra` | `demo_citra@gmail.com` | `Password123!` | Registered User |

> **Catatan:** Untuk pengujian peran **Guest**, klik *"Jelajahi sebagai Tamu"* pada halaman *Onboarding*. Untuk pengujian peran **Admin / Superuser**, gunakan akun superuser yang dibuat melalui Django `createsuperuser` / panel `/admin/` pada backend PWS.

---

## Arsitektur & Teknologi

- **Frontend / Mobile Framework:** Flutter (Dart) dengan Material Design 3 dan manajemen *state* menggunakan `Provider`.
- **Networking & Session Management:** `pbp_django_auth` (`CookieRequest`) dan `http` untuk komunikasi RESTful API serta persistensi *session cookie*.
- **Backend & Web Service:** Django & Django REST Framework (DRF) yang di-*deploy* pada **PWS (Pacil Web Service)** sebagai penyedia *endpoint* JSON.
- **Database:** SQLite / PostgreSQL terpusat pada *backend* Django di PWS.
- **Integrasi Pihak Ketiga:**
  - `flutter_map` / OpenStreetMap API untuk pemetaan lokasi acara *thrifting*.
  - `image_picker` & Poof.bg API untuk unggah foto dan penghapusan latar belakang (*background removal*) pada modul *Outfit Builder*.
  - NewsAPI / *endpoint* kurasi berita *fashion* untuk modul *Fashion News*.

---

## Alur Pengintegrasian Data (Mobile Flutter ↔ Web PWS via Django REST Framework)

Aplikasi *mobile* Flutter dan situs web dari Proyek Tengah Semester (PTS) terhubung ke satu *backend* dan basis data yang sama di **PWS (Pacil Web Service)**, sehingga seluruh data tetap tersinkronisasi secara langsung antarplatform (*single source of truth*).

```text
[Aplikasi Mobile (Flutter)]
        │  HTTP Request (JSON / Multipart + Session Cookie via CookieRequest)
        ▼
[Web Service Django REST Framework di PWS]
        │  Validasi Auth/Role & Serialisasi Data (DRF Serializer)
        ▼
[Database Terpusat PWS (SQLite / PostgreSQL)]
        ▲
        │  Query & Render Halaman Web (PTS)
[Situs Web Thrift.io di PWS]
```

Tahapan alur integrasinya adalah sebagai berikut:

1. **Autentikasi & Persistensi Sesi**
   - Pengguna melakukan login atau registrasi dari aplikasi Flutter dengan mengirim kredensial ke *endpoint* autentikasi Django di PWS melalui `CookieRequest` (`pbp_django_auth`).
   - Django memverifikasi akun dan mengembalikan *session cookie* serta informasi peran pengguna (*Registered User* / *Admin*). `CookieRequest` menyimpan *cookie* tersebut sehingga status login tetap terjaga selama sesi aplikasi berjalan.
2. **Pengambilan Data (*Read* — `GET`)**
   - Saat pengguna membuka modul (misalnya katalog *Marketplace*, daftar *Event*, artikel *Fashion News*, *thread* *Forum*, atau *Profil*), Flutter mengirim permintaan `GET` ke *endpoint* JSON yang disediakan Django REST Framework di PWS.
   - DRF mengambil data dari basis data PWS, mengubahnya ke format JSON melalui *Serializer*, lalu mengirimkannya kembali ke Flutter untuk di-*parsing* menjadi objek model Dart dan dirender ke antarmuka.
3. **Pembuatan, Pembaruan, dan Penghapusan Data (*Create, Update, Delete* — `POST`, `PUT`/`PATCH`, `DELETE`)**
   - Ketika pengguna melakukan perubahan data (seperti menambah/mengedit/menghapus produk, membuat *thread* atau komentar forum, menyimpan *wishlist*/acara, atau menyimpan komposisi *outfit*), Flutter mengirim *payload* JSON (atau *multipart form data* untuk gambar) beserta *session cookie* ke *endpoint* DRF terkait.
   - DRF memeriksa autentikasi dan hak akses sesuai peran pengguna, memvalidasi input melalui *Serializer*, lalu menulis perubahan ke basis data terpusat di PWS dan mengembalikan status keberhasilan beserta data terbaru dalam format JSON.
4. **Sinkronisasi Web & Mobile**
   - Karena situs web PTS dan aplikasi *mobile* membaca serta menulis ke basis data PWS yang sama melalui Django, setiap perubahan yang dilakukan di aplikasi *mobile* (misalnya produk baru, komentar forum, atau perubahan profil) akan langsung muncul di situs web PWS, begitu pula sebaliknya.
