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

## 3D development build: Kastil Naga Bara

The Godot 4.4.1 entry point is `castle/stage.tscn`. The 3D lobby offers Kastil Naga Bara and the original Reruntuhan Hutan Bulan. Castle progression is saved on the device; neither map requires login, a network service, or a database.

- Touch: left stick to move, drag the right half to look, and tap the round action buttons. External controller or keyboard activity hides touch controls in Auto mode, but the HUD stays visible.
- Keyboard/mouse: WASD; hold right mouse button to look; J to attack, Space to dash, Z for skill, X for potion, E to interact. Keyboard and gamepad bindings can be changed in Settings.
- Castle loop: defeat the two guards, open the gate, hatch the dragon egg, then face the boss on the tower. Victory unlocks Fire. Return to the lobby to equip or upgrade available pets and weapons.

The Android workflow produces a signed debug APK, not a Play Store release. A different debug signing key may prevent installing it over older local debug builds. Export or back up local progress before removing an older install. Desktop smoke tests exercise the original Moonwood map, input modes, saved progression, and the complete castle flow. A physical Android performance pass is separate.
