# Sorot

**Sorot** adalah perekam layar Windows dengan auto-zoom mengikuti klik dan
kursor, penghalusan gerakan kursor, bubble webcam, latar dan bingkai,
anotasi, serta editor timeline untuk memangkas dan mengekspor hasil rekaman
ke MP4 atau GIF. Hasilnya video demo yang terasa dipoles, tanpa perlu
mengedit manual frame demi frame.

Oleh **Levv**. Gratis selamanya: tanpa akun, tanpa cloud, tanpa paywall,
tanpa auto-update, tanpa telemetry. Bahasa Indonesia adalah bahasa awal
instalasi baru, bahasa lain tetap bisa dipilih di pengaturan.

## Status

Versi `0.1.0-test1` adalah build uji pertama, portable ZIP untuk Windows
x64. Ekstrak ZIP-nya lalu jalankan `Sorot.exe`, tidak perlu installer.
Proyek disimpan sebagai berkas `.sorot`; berkas lama `.recordly` dan
`.openscreen` tetap bisa dibuka.

## Fitur utama

- Rekam layar atau jendela aplikasi di Windows (Windows Graphics Capture
  dan WASAPI lewat helper native).
- Auto-zoom mengikuti klik, penghalusan kursor, efek klik, dan pilihan
  gaya kursor.
- Bubble webcam, latar gradasi bawaan atau gambar sendiri, bingkai dan
  bayangan.
- Editor timeline: pangkas, potong, anotasi, teks, dan caption otomatis
  lokal dengan whisper.cpp (model diunduh hanya saat kamu menekan tombol
  unduh di pengaturan caption).
- Ekspor MP4 dan GIF, termasuk jalur GPU bila perangkat mendukung.

Catatan: compositor CUDA NVIDIA bersifat opsional dan tidak disertakan
bila SDK-nya tidak tersedia saat build. Opsi terkait otomatis disembunyikan
bila helper-nya tidak ada. Fitur lain tidak bergantung padanya.

## Yang sengaja dibuang dari upstream

Auto-updater, feed pengumuman, tombol Account, dan tab Extensions dibuang
total. Sorot tidak menghubungi server upstream. Jaringan hanya dipakai
saat kamu sendiri memintanya: mengunduh model Whisper, memuat Google Fonts
bila kamu menambah font kustom, atau membuka tautan eksternal yang kamu
klik.

## Membangun dari sumber

Butuh Windows x64, Node.js 22, Python 3.11, CMake, dan Visual Studio 2022
dengan workload C++. Urutan yang sama dipakai GitHub Actions di
`.github/workflows/build-windows-portable.yml`:

```powershell
npm ci --ignore-scripts
node scripts/install-ffmpeg-static.mjs
pip install pillow
python scripts/generate-sorot-assets.py
# salin web-demuxer.wasm dari node_modules/web-demuxer ke public/wasm/
npx electron-builder install-app-deps
npm run build:win
```

`build:win` membangun helper native, mengompilasi TypeScript dan renderer,
lalu memaketkan ZIP portable ke folder `release/` tanpa publish.

## Lisensi dan atribusi

Sorot adalah fork dari [Recordly](https://github.com/webadderallorg/Recordly)
v1.4.0 oleh webadderall, yang merupakan fork dari
[OpenScreen](https://github.com/siddharthvaddem/openscreen) oleh
Siddharth Vaddem. Sorot berlisensi GNU Affero General Public License v3.0
(AGPL-3.0), sama seperti upstream: lihat `LICENSE.md` dan `NOTICE.md`.
Kode sumber Sorot dipublikasikan di https://github.com/cnyel9/sorot

Nama dan logo Recordly serta OpenScreen bukan brand Sorot. Logo, ikon, dan
wallpaper Sorot dibuat sendiri oleh proyek ini.
