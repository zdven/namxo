# NAMXO 3D - native Android Java/libGDX
Experimental non-commercial personal fan prototype. Not affiliated with the creators of Renegade Immortal.
This branch contains a separate native Java/libGDX application. The legacy Godot project remains untouched.
## Features in this commit
Third-person camera, 360-degree character movement, Android touchscreen controls, combat, dodge, jump, monsters, NPC interactions, five connected biomes plus central cultivation sect, quests, cultivation progression, character roster data, inventory, minimap and real-time synthesised original ambience, battle and footstep audio.
Geometric graphics are temporary placeholders, NOT original donghua character models, outfits or music. The full character roster and story are not implemented.
## Build
Java 17, Android SDK 35 and Gradle 8.10.2.
Run `gradle :android:assembleDebug`; resulting APK: `android/build/outputs/apk/debug/android-debug.apk`.
Run `gradle :desktop:run` for desktop.
GitHub Actions workflow: NAMXO Native 3D.
## Controls
Desktop: WASD, mouse dragging to orbit camera, Space attack, Shift dodge, J jump, E interact, I inventory, K cultivation, M map.
Android: left virtual pad movement, right Attack, Dodge, Jump, Talk and camera swipe.
Character likeness requires separately created or properly licensed 3D assets.

## Video settings
Tap SETTINGS at the upper right, or press F3/O. Tap FPS CAP to cycle 30/45/60/90/120/Unlimited, GRAPHICS to cycle Low/Medium/High/Ultra, SHOW FPS to toggle the counter. Settings persist. Graphics adjusts draw distance and scenery density, not true texture resolution or shadows. FPS caps are best-effort on Android.

## Credits and attribution
- zaidev — NAMXO fan project creator and developer.
- reyy — NAMXO development collaborator.
- Original source material: **Renegade Immortal / Xian Ni (仙逆)**, based on the novel by **Er Gen (耳根)**.
- Donghua adaptation and associated character designs, dialogue, soundtrack, visuals, and other protected materials belong to their respective creators and rights holders.
- NAMXO is an **unofficial, non-commercial personal fan prototype**. It is not endorsed, sponsored, licensed, or affiliated with the original creators or rights holders. Attribution does **not** grant permission to reuse protected material.
- Current 3D models and audio are placeholders/procedural; no claim is made that official assets are included.
- In-game credits: press **C** or tap **CREDITS** in the upper-right HUD.
