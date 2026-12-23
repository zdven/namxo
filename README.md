# namxo

## Developers
- zaidev
- reyy

## NAMXO 3D: Reruntuhan Hutan Bulan

Branch terpisah untuk map pertama 3D. Versi 2D tetap di `main`. Kredit: **BY ZAI X REY**.

- Jalan bebas 360° dengan WASD atau tombol panah. Tahan klik kanan dan geser untuk memutar kamera; Shift untuk lari.
- Android: joystick di kiri, geser sisi kanan untuk memutar kamera. Tombol Suara mematikan musik dan efek.
- Cari tiga Pecahan Bulan di Pohon Tua, Batu Penjaga, dan Halaman Reruntuhan. Dekati tiap pecahan, lalu lewati Gerbang Bulan.
- Musik dan efek suara asli ada di `moonwood/audio/`. File OGG dapat diregenerasi dengan Python 3 dan FFmpeg.
- Untuk memainkan dari source, impor `project.godot` di Godot 4.4.1 dan jalankan F6 dari scene map atau F5 dari proyek.
- Untuk uji otomatis: `godot --headless --editor --import --quit`, lalu `godot --headless --path . --script res://moonwood/smoke.gd`.
- Paket Android prototipe: `com.xzsync.namxo3d`, terpisah dari aplikasi 2D.
