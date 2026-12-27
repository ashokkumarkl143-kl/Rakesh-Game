# ರಾಕೇಶ್ – ನಮ್ಮೂರಿನ ಪಯಣ

**Rakesh – Journey Through Our Village**  
A realistic third-person 3D open-world adventure game in **100% Kannada**, inspired by the real villages of **Siddanahalli (ಸಿದ್ದನಹಳ್ಳಿ)** and **Puravara (ಪುರವರ)** in Madhugiri Taluk, Tumakuru District, Karnataka, India.

> **Version:** `v0.1.0 – First Public Release` (Active Development)  
> **Engine:** Godot 4.8-stable (Desktop: **Forward+ Vulkan** · Browser: **Compatibility WebGL 2.0**)  
> **3D Pipeline:** Blender 5.3.1 (glTF 2.0 / PBR)

---

## 🎮 Play Online & Download

- **Play in Browser (GitHub Pages):** [https://ashokkumarkl143-kl.github.io/Rakesh-Game/](https://ashokkumarkl143-kl.github.io/Rakesh-Game/) *(WebGL 2.0 compatible desktop browsers; `~13.7 MB` WebP-optimized game pack + WebAssembly engine; click canvas once to lock mouse look)*
- **Download Windows 64-bit (`187.94 MB` ZIP) / Web Package (`23.67 MB` ZIP):** [GitHub Releases (`v0.1.0`)](https://github.com/ashokkumarkl143-kl/Rakesh-Game/releases)

---

## 📸 Screenshots

| Main Menu (Kannada UI) | Siddanahalli Village & Rakesh |
|---|---|
| ![Main Menu](documentation/screenshots/01_main_menu_kannada.png) | ![Siddanahalli Gameplay](documentation/screenshots/02_siddanahalli_gameplay_hud.png) |

| Siddanahalli Entrance Arch | Puravara Entrance Arch |
|---|---|
| ![Siddanahalli Arch](documentation/screenshots/04_siddanahalli_arch_street.png) | ![Puravara Arch](documentation/screenshots/05_puravara_arch_road.png) |

| Golden-Hour Kabaddi Ground | Kannada Dialogue System |
|---|---|
| ![Sports Ground Sunset](documentation/screenshots/06_sunset_sports_ground_road.png) | ![NPC Dialogue](documentation/screenshots/08_npc_dialogue_kannada.png) |

| Interactive Kannada Map (`M`) | Rakesh In-Engine Close-Up |
|---|---|
| ![Kannada Map](documentation/screenshots/07_kannada_map_overlay.png) | ![Rakesh Close-Up](documentation/screenshots/03_rakesh_closeup_ingame.png) |

---

## 📖 Story & Missions

Rakesh returns home to **ಸಿದ್ದನಹಳ್ಳಿ** and discovers that his village and neighbouring **ಪುರವರ** are preparing a joint village sports celebration (**ಕ್ರೀಡಾಕೂಟ**). Explore both villages along one seamless connecting road, help neighbours, ride a rural motorcycle, and bring everyone together.

1. **ಧ್ಯೇಯ ೧ – ಸಿದ್ದನಹಳ್ಳಿ ಪರಿಚಯ:** Meet village elder **ಶಿವಣ್ಣ** and kirana shopkeeper **ಮಂಜಣ್ಣ**.
2. **ಧ್ಯೇಯ ೨ – ನಮ್ಮೂರಿನ ಕೆಲಸ:** Deliver the message to farmer **ತಿಮ್ಮಣ್ಣ** in the ragi fields and pick up the **ಕ್ರೀಡಾ ಸಾಮಗ್ರಿ ಚೀಲ** by the sacred *aralikatte*.
3. **ಧ್ಯೇಯ ೩ – ಪುರವರಕ್ಕೆ ಪ್ರಯಾಣ:** Travel continuously east along the real-world-aligned village road to enter **ಪುರವರ** (no loading screens).
4. **ಧ್ಯೇಯ ೪ – ಸ್ನೇಹಿತರ ಭೇಟಿ:** Meet friend **ಕಾರ್ತಿಕ್** and student **ಕಾವ್ಯ** in Puravara.
5. **ಧ್ಯೇಯ ೫ – ಕ್ರೀಡಾಕೂಟದ ಸಿದ್ಧತೆ:** Set up the banner at the joint **ಕ್ರೀಡಾ ಮೈದಾನ** and return to **ಶಿವಣ್ಣ** to launch the celebration.

*(Note: The sports celebration story and NPC characters are original creative fiction and do not represent actual historical events or real residents.)*

---

## ✨ Key Features

- **Rakesh Hero Character (`Rakesh.blend` / `Rakesh.glb`):** 1.73 m tall humanoid built from the owner's reference sheet with photo-projected warm-tan skin, dark-brown eyes, left eyebrow slit, maroon heather micro-striped crew-neck tee with dark charcoal collar and patch pocket, charcoal slim denim, matte black sneakers, **53-bone `game_engine` skeleton**, **5 facial shape keys** (`Smile`, `Amused`, `Talk_Open`, `Blink`, `Brow_Raise`), and **12 animations** (`Idle`, `Walk`, `Run`, `Sprint`, `Jump`, `Land`, `TurnLeft`, `TurnRight`, `Sit`, `Stand`, `Interact`, `Talk`).
- **Siddanahalli (ಸಿದ್ದನಹಳ್ಳಿ) & Puravara (ಪುರವರ):** Built on real OpenStreetMap road orientation (`ODbL 1.0`) and Open-Meteo elevation data (`675–701 m ASL`), featuring Mangalore clay-tile houses, RCC homes with rooftop water tanks, kirana store, granite shrine, bus shelters, *aralikatte* peepal platform, BESCOM electric poles with sagging cables, neem/peepal/coconut trees, granite boulders, grass cover, reflective village tank, flying birds, auto-rickshaw, tractor, and a **drivable 125cc rural motorcycle**.
- **Full Kannada Experience:** All player-facing menus, HUD, map labels, village entrance arches, mission cards, notifications, and dialogues are in **Kannada Unicode** shaped natively with **HarfBuzz + Noto Sans Kannada** (zero missing-glyph boxes).
- **Dynamic Lighting & Audio:** Switchable **Morning, Noon, Evening/Sunset, and Night** lighting in Pause/Settings, plus original ambient birds, breeze, footsteps (soil vs asphalt), engine loop, and celebration fanfare.

---

## 🕹️ Controls

| Key | Action |
|---|---|
| `W / A / S / D` | Move / Drive motorcycle |
| `Mouse` | Orbit third-person camera *(click screen in browser to lock cursor)* |
| `Shift` | Run / Sprint |
| `Space` | Jump / Motorcycle brake / Advance dialogue |
| `E` | Interact / Talk / Mount or exit motorcycle |
| `M` | Open / close interactive Kannada village map |
| `ESC` | Pause, Save Game, Time-of-Day & Settings |

---

## 💻 Installation & System Requirements

### Option 1: Windows Desktop (Recommended Visual Quality — Forward+ Vulkan)
1. Download `Rakesh_Nammurina_Payana_v0.1.0_Windows_x64.zip` from [Releases](https://github.com/ashokkumarkl143-kl/Rakesh-Game/releases).
2. Extract the entire ZIP folder (keep `.exe` and `.pck` together).
3. Run `Rakesh_Nammurina_Payana.exe`.

**Minimum Specs:** Windows 10/11 64-bit, 8 GB RAM, Vulkan 1.2 GPU (tested on NVIDIA GeForce RTX 2050 4 GB VRAM).

### Option 2: Play in Browser (HTML5 / WebGL 2.0)
- Modern Chrome, Edge, or Firefox with WebGL 2.0 enabled.
- Uses Godot 4.8 **Compatibility** renderer (single-threaded WebAssembly for wide browser compatibility).

### Option 3: Open Source Project in Godot 4.8
1. Install **Godot 4.8-stable**.
2. Run:
   ```bash
   git clone https://github.com/ashokkumarkl143-kl/Rakesh-Game.git
   ```
3. Import `project.godot` in Godot 4.8 and press **F5**.

---

## 🛠️ Development Status

**`v0.1.0` — First Public Playable Release (Under Active Development)**
- Working: Complete Siddanahalli–Puravara connected map, Rakesh 3D model + 12 animations, 5 animated NPCs, 5-mission loop, save/load, interactive Kannada map, time-of-day switching, drivable motorcycle, ambient audio, Windows Forward+ build.
- Known Limitations / Planned Upgrades: Facial & hair photogrammetry refinement on Rakesh, richer vehicle meshes & NPC village crowd traffic, interior exploration, Kannada voice-overs, and mobile touch controls.

---

## 📜 Credits & Licenses

- **OpenStreetMap contributors** (`ODbL 1.0`) — Road orientation & village place metadata for Puravara and surrounding Madhugiri Taluk. *(No copyrighted Google map tiles or imagery are included.)*
- **Open-Meteo / Copernicus DEM / SRTM** — Elevation reference (`675–701 m ASL`).
- **MakeHuman Community / MPFB2** (`CC0 1.0`) — Base human topology, eyes, clothing/hair foundations.
- **Noto Sans Kannada** & **Noto Sans** (`SIL OFL 1.1`) — Kannada Unicode font family plus Latin key-cap fallback (`WASD`, `Shift`, `Space`, `E`, `M`, `ESC`).
- **Godot Engine 4.8** (`MIT`) · **Blender 5.3.1** (`GPL`).
- Audio assets in `assets/audio/` are original locally synthesized CC0 recordings.
- Character reference sheet supplied by the project owner.
