# ರಾಕೇಶ್ – ನಮ್ಮೂರಿನ ಪಯಣ

**Rakesh – Journey Through Our Village**  
A realistic third-person 3D open-world adventure game in **100% Kannada**, inspired by the real villages of **Siddanahalli (ಸಿದ್ದನಹಳ್ಳಿ)** and **Puravara (ಪುರವರ)** in Madhugiri Taluk, Tumakuru District, Karnataka, India.

> **Version:** `v0.6.0 – Photorealistic Paddy Farmstead, Cumulus Sky & Wet Earth`  
> **Engine:** Godot 4.8-stable (Desktop: **Forward+ Vulkan** · Laptop & Android Browser: **Compatibility WebGL 2.0 + PWA**)  
> **3D Pipeline:** Blender 5.3.1 (glTF 2.0 / PBR)

---

## 🎮 Play Online (Laptop & Android Phone) & Download

- **Play in Browser (Laptop, PC & Android Phones):** [https://ashokkumarkl143-kl.github.io/Rakesh-Game/](https://ashokkumarkl143-kl.github.io/Rakesh-Game/)  
  - **On Android Chrome:** Rotate phone to **Landscape** for best view — multi-touch Kannada controls (`Joystick`, camera drag look, `ಬಳಕೆ`/`ಇಳಿಯಿರಿ`, `ಜಿಗಿತ`/`ಬ್ರೇಕ್`, `ಓಟ`, `ನಕ್ಷೆ`, `ನಿಲ್ಲಿಸಿ`) activate automatically. Tap **⋮ → Add to Home screen** to launch it fullscreen like an app!
  - **On Laptop / Desktop:** Use `WASD` + mouse look (click screen once to capture cursor), or toggle on-screen touch controls inside Pause (`ESC`).
- **Download Windows 64-bit / Web Package (`v0.6.0`):** [GitHub Releases (`v0.6.0`)](https://github.com/ashokkumarkl143-kl/Rakesh-Game/releases/tag/v0.6.0)

---

## 📸 Screenshots (`v0.6.0`)

| Photorealistic Paddy Farmstead (Reference-Inspired) | Mud Hut, Puddles, Bullock Cart & Coconut Palms |
|---|---|
| ![Hero Paddy Farmstead](documentation/screenshots/23_hero_paddy_farmstead.png) | ![Farmstead Cumulus Sky](documentation/screenshots/24_farmstead_cumulus_sky.png) |

| Wet Tumakuru Soil, Lush Grass & Cumulus Sky | Expanded Puravara Mini-City Overview |
|---|---|
| ![Lush Road New Sky](documentation/screenshots/25_lush_road_new_sky.png) | ![Puravara Mini-City Overview](documentation/screenshots/19_puravara_city_overview.png) |

| New `ರಾಕಿ ಕಥೆ (Raki Story)` Inside 3D TV | Slim TV Menu & Compact Android Controls |
|---|---|
| ![Raki Story Inside TV](documentation/screenshots/21_raki_story_inside_tv.png) | ![Slim TV Menu & Touch HUD](documentation/screenshots/22_tv_menu_slim_mobile.png) |

---

## ✨ What's New in `v0.6.0`

- **Reference-Inspired Realistic Rural Paddy Farmstead (Siddanahalli):**
  - Built 7 new Blender 5.3.1 assets with custom procedural PBR albedo/normal/roughness maps: **`hut_thatch_mud.glb`**, **`bullock_cart_wooden.glb`** (`ಎತ್ತಿನ ಗಾಡಿ`), **`haystack_mound.glb`** (`ಹುಲ್ಲಿನ ಬಣವೆ`), **`wooden_fence_post.glb`**, **`grass_tall_lush.glb`**, **`paddy_lush_clump.glb`**, and **`weed_broadleaf.glb`**.
  - Flooded paddy yard framed by raised mud bunds (`ಬದು`), sky-reflecting shallow water puddles (animated Fresnel shader), `1,800` dense emerald paddy clumps, `420` tall feathery meadow grass clumps, `70` broadleaf weeds, `30` sunlit coconut palms, red rural tractor, sunlit compound wall, and blue rural tarp shed!
- **Cumulus Cloud Sky Shader & Golden-Blue Morning Lighting:**
  - Replaced the flat hazy peach sky with a custom drifting **cerulean blue sky + puffy sunlit cumulus clouds** shader working seamlessly on Desktop Vulkan & WebGL 2.0 Android.
  - Added deeper wet red-brown Tumakuru soil (`wet_mud_soil_*`), matte macro terrain, drastically reduced fog haze, sharper morning dappled canopy shadows, and `950` extra lush tall grass tufts lining both road verges!

## ✨ Prior `v0.5.0` Highlights (Included)

- **Replaced Horror Story with `ರಾಕಿ ಕಥೆ (Raki Story)`:** Deleted the old Horror Story video from both Desktop and Web/Android and added **`raki story.mp4`**, playing strictly inside the 3D 55" Smart TV screen inside **`ರಾಕೇಶ್ ಮನೆ`** (zero popup window on Desktop, Web & Android!).
- **Expanded Puravara (`ಪುರವರ`) into a Bustling Mini-City:** Built 4 realistic multi-story Karnataka town buildings in Blender 5.3.1 (`city_shop_2floor.glb`, `city_apartment_3floor.glb`, `city_complex_4floor.glb`, `city_school_hall.glb`) and expanded Puravara to **35+ buildings** along terrain-hugging cross streets, with Kannada town signage (`ಪುರವರ ಬ್ಯಾಂಕ್`, `ಹೋಟೆಲ್ ಸಾಗರ್`, `ಮಾರುಕಟ್ಟೆ ಸಂಕೀರ್ಣ`, `ವಸ್ತ್ರಾಲಯ`, `ವೈದ್ಯಕೀಯ ಮಳಿಗೆ`, `ಪುರವರ ಶಾಲೆ`), extra town LED street lamps, and parked auto-rickshaws.
- **Slimmer ("Thin") UI & Smoother Android Performance:** Made all menus, HUD panels, mission card, stamina bar, bike song popup, TV menu, joystick, and touch buttons sleek, compact, and translucent—never crowding phone screens—and turned off bush shadows on WebGL 2.0 for smoother Android FPS.
- **Cleaned Up Unnecessary Files:** Removed old `horror_story` videos, superseded `tree_neem.glb` / `tree_coconut.glb` assets, and obsolete local release artifacts (`v0.1.0`–`v0.4.0`).

## ✨ Prior `v0.4.0` Highlights (Included)

- **Video Strictly Inside the 3D TV Screen (NO Popup Window on Desktop, Web OR Android!):**
  - Replaced the fullscreen Web/Android modal `<video>` overlay with an offscreen hidden `<video>` → `<canvas>` frame streamer feeding live frames straight onto the **3D `TV_Screen` mesh** strictly inside the 55" TV bezel inside **`ರಾಕೇಶ್ ಮನೆ`**.
  - Closer cozy sofa-watch camera framing so Rakesh sits cleanly watching **ಗ್ರಾಮದ ಕಥೆ (Village Story)** and **ಭಯಾನಕ ಕಥೆ (Horror Story)** directly on the TV screen with a subtle `[E] ಟಿವಿ ಮೆನು / ಸೋಫಾದಿಂದ ಏಳಲು` hint.
- **Lush Realistic Tree-Lined Roads (Both Left & Right Full of Trees!):**
  - Built 4 new realistic vegetation assets in Blender 5.3.1 with custom shaded RGBA foliage textures, flared bark trunks, curved fronds, and wildflowers:
    - **`tree_neem_lush.glb`** (`236` instanced)
    - **`tree_banyan_shady.glb`** (`145` instanced)
    - **`tree_coconut_lush.glb`** (`182` instanced — ringed curved trunk, green coconuts, 16 arched fronds!)
    - **`roadside_bush.glb`** (`336` instanced — flowering roadside shrubs!)
  - Packed densely along **both left and right sides** of the Siddanahalli ↔ Puravara connecting road, Puravara N–S road, and Siddanahalli south lane using `MultiMeshInstance3D` instancing (`563` realistic trees + `336` bushes!) with real dappled leaf shadows across the asphalt.
  - Updated the Web loading splash screen to Rakesh riding through the lush tree-lined village avenue.

## ✨ Prior `v0.3.0` Highlights (Included)

- **Walkable Rakesh House (`ರಾಕೇಶ್ ಮನೆ`):**
  - Built in Blender 5.3.1 with raised granite plinth, easy walk-in porch steps, glowing porch bulb, bold Kannada **`ರಾಕೇಶ್ ಮನೆ`** nameplate, wide-open teak doorway, Mangalore tile roof, and blue Sintex tank.
  - Full living-room interior: glossy vitrified tile floor, maroon-gold rug, 3-seat **sofa with Sit/Stand option** (`Sit` animation facing TV), side armchair, small glass-top **coffee desk** with teacup and **pickable 3D TV remote**, spinning ceiling fan, glowing wall sconces, sheer curtains, framed wall art, and wall-mounted **55" Smart TV**.
  - Pick up the remote and select either video from the Kannada TV menu:
    1. **ಗ್ರಾಮದ ಕಥೆ (Village Story)**
    2. **ಭಯಾನಕ ಕಥೆ (Horror Story)**
  - **Cross-platform video playback:** Windows Desktop renders live Theora `.ogv` frames directly onto the 3D TV screen mesh; Web & Android stream hardware-accelerated H.264 `.mp4` videos through a built-in fullscreen Kannada `<video>` player overlay!
- **Motorcycle Ride MP3 Song Popup (`ಬೈಕ್ ಹಾಡುಗಳು (MP3)`):**
  - Automatically appears neatly below the mission card when mounting the 125cc motorcycle, with **Pause** & **Stop** controls and automatic stop on dismount:
    1. **ಹೊಸ ಹಾದಿಯ ಕನಸು**
    2. **ಮನೆ ದೀಪ**
    3. **ಬಡಕನಹಳ್ಳಿ ಸಿದ್ದನಹಳ್ಳಿ**
- **Photorealism & Rendering Upgrades:**
  - **Procedural instancing (`MultiMeshInstance3D`):** `1,600` grass tufts, `450` roadside pebbles, `320` marigold/wildflower clusters, and `720` ragi crop stalks.
  - **PBR materials, normal/roughness maps & alpha cutouts:** Soil, road, plaster, Mangalore tiles, foliage/fronds, grass, sheer curtains, and clearcoat glossy living-room tiles.
  - **Shadows & Image-Based Lighting (IBL):** Sky radiance lighting + reflections (`AMBIENT_SOURCE_SKY` / `REFLECTION_SOURCE_SKY`), interior & Siddanahalli square `ReflectionProbe`s, SSAO, and blended directional shadow cascades.
  - **Planar Reflections & Animated Water:** Live `512×288` `SubViewport` planar reflection + Fresnel ripple shader on the village tank (Desktop; sky Fresnel fallback on WebGL 2.0).
  - **GPU Particles (`GPUParticles3D`):** `48` sunlit interior dust motes inside `ರಾಕೇಶ್ ಮನೆ`, `90` outdoor golden village motes, and motorcycle exhaust/dust trail.
  - **Emissive Materials & Night Lights:** `6` village street lamps on BESCOM poles, temple brass diya, porch bulb, indoor wall sconces, TV standby LED, and motorcycle headlight (`SpotLight3D`).
  - **Post-Processing:** HDR bloom (`SOFTLIGHT`), ACES tonemapping, cinematic color grading (1D warm LUT + per-time-of-day contrast/saturation), and fullscreen velocity-based motion blur shader.

*(Prior `v0.2.0` highlights remain included: visible seated `Ride_Bike` rider, upgraded 125cc commuter motorcycle, relaxed realistic Rakesh character & face fixes, full Android multi-touch Kannada HUD, and responsive PWA support.)*

---

## 📖 Story & Missions

Rakesh returns home to **ಸಿದ್ದನಹಳ್ಳಿ** and discovers that his village and neighbouring **ಪುರವರ** are preparing a joint village sports celebration (**ಕ್ರೀಡಾಕೂಟ**). Explore both villages along one seamless connecting road, relax inside **ರಾಕೇಶ್ ಮನೆ** watching videos, ride the 125cc motorcycle with songs, help neighbours, and bring everyone together.

1. **ಧ್ಯೇಯ ೧ – ಸಿದ್ದನಹಳ್ಳಿ ಪರಿಚಯ:** Meet village elder **ಶಿವಣ್ಣ** and kirana shopkeeper **ಮಂಜಣ್ಣ**.
2. **ಧ್ಯೇಯ ೨ – ನಮ್ಮೂರಿನ ಕೆಲಸ:** Deliver the message to farmer **ತಿಮ್ಮಣ್ಣ** in the ragi fields and pick up the **ಕ್ರೀಡಾ ಸಾಮಗ್ರಿ ಚೀಲ** by the sacred *aralikatte*.
3. **ಧ್ಯೇಯ ೩ – ಪುರವರಕ್ಕೆ ಪ್ರಯಾಣ:** Travel continuously east along the real-world-aligned village road to enter **ಪುರವರ** (no loading screens).
4. **ಧ್ಯೇಯ ೪ – ಸ್ನೇಹಿತರ ಭೇಟಿ:** Meet friend **ಕಾರ್ತಿಕ್** and student **ಕಾವ್ಯ** in Puravara.
5. **ಧ್ಯೇಯ ೫ – ಕ್ರೀಡಾಕೂಟದ ಸಿದ್ಧತೆ:** Set up the banner at the joint **ಕ್ರೀಡಾ ಮೈದಾನ** and return to **ಶಿವಣ್ಣ** to launch the celebration.

*(Note: The sports celebration story and NPC characters are original creative fiction and do not represent actual historical events or real residents.)*

---

## 🕹️ Controls

### Desktop / Laptop
| Key | Action |
|---|---|
| `W / A / S / D` | Move / Drive motorcycle |
| `Mouse` | Orbit third-person camera *(click screen in browser to lock cursor)* |
| `Shift` | Run / Sprint |
| `Space` | Jump / Motorcycle brake / Advance dialogue |
| `E` | Interact / Pick remote / Sit or stand sofa / Mount or exit motorcycle |
| `M` | Open / close interactive Kannada village map |
| `ESC` | Pause, Save Game, Time-of-Day & Touch Controls Toggle |

### Android Phone / Tablet (Browser & PWA)
- **Bottom-left Joystick:** Walk / drive & steer motorcycle (push past 78% to run)
- **Right-side Drag:** Smoothly look / orbit camera (on foot & on bike)
- **`ಬಳಕೆ` / `ಇಳಿಯಿರಿ`:** Interact / Sit on sofa / Pick TV remote / Mount or exit motorcycle
- **`ಜಿಗಿತ` / `ಬ್ರೇಕ್`:** Jump on foot / Brake on bike
- **`ಓಟ`:** Toggle run/sprint · **`ನಕ್ಷೆ`:** Map · **`ನಿಲ್ಲಿಸಿ`:** Pause & Save
- **Dialogue:** Tap anywhere on the dialogue box to advance
- **TV & Bike Music:** Tap buttons directly on the Kannada Smart TV menu or `ಬೈಕ್ ಹಾಡುಗಳು (MP3)` player

---

## 💻 Installation & System Requirements

### Option 1: Play in Browser (Laptop & Android Phone)
- Open [https://ashokkumarkl143-kl.github.io/Rakesh-Game/](https://ashokkumarkl143-kl.github.io/Rakesh-Game/) in Chrome, Edge, Firefox, or Android Chrome (WebGL 2.0).
- On Android Chrome, tap **⋮ → Add to Home screen** for fullscreen landscape app mode.

### Option 2: Windows 64-bit Desktop (Highest Visual Quality — Forward+ Vulkan)
1. Download `Rakesh_Nammurina_Payana_v0.6.0_Windows_x64.zip` from [Releases](https://github.com/ashokkumarkl143-kl/Rakesh-Game/releases/tag/v0.6.0).
2. Extract the entire ZIP folder (keep `.exe` and `.pck` together).
3. Run `Rakesh_Nammurina_Payana.exe`.

**Minimum Specs:** Windows 10/11 64-bit, 8 GB RAM, Vulkan 1.2 GPU (tested on NVIDIA GeForce RTX 2050 4 GB VRAM).

### Option 3: Open Source Project in Godot 4.8
```bash
git clone https://github.com/ashokkumarkl143-kl/Rakesh-Game.git
```
Import `project.godot` in **Godot 4.8-stable** and press **F5**.

---

## 📜 Credits & Licenses

- **OpenStreetMap contributors** (`ODbL 1.0`) — Road orientation & village place metadata for Puravara and Madhugiri Taluk. *(No copyrighted Google map tiles or imagery included.)*
- **Open-Meteo / Copernicus DEM / SRTM** — Elevation reference (`675–701 m ASL`).
- **MakeHuman Community / MPFB2** (`CC0 1.0`) — Base human topology, eyes, clothing/hair foundations.
- **Noto Sans Kannada** & **Noto Sans** (`SIL OFL 1.1`) — Kannada Unicode font family plus Latin key-cap fallback (`WASD`, `Shift`, `Space`, `E`, `M`, `ESC`).
- **Godot Engine 4.8** (`MIT`) · **Blender 5.3.1** (`GPL`).
- Ambient village audio assets in `assets/audio/` are locally synthesized CC0 recordings; TV story videos (`village_story`, `horror_story`) and bike MP3 songs (`hosa_haadiya_kanasu`, `mane_deepa`, `badaknaali_siddhanaali`) were supplied by the project owner.
- Character reference sheet supplied by the project owner.
