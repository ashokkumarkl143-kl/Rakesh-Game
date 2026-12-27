# ರಾಕೇಶ್ – ನಮ್ಮೂರಿನ ಪಯಣ
## RAKESH – JOURNEY THROUGH OUR VILLAGE

A playable **third-person 3D open-world adventure game** built with **Blender 5.3.1**, **Godot 4.8-stable (Forward+ Vulkan)**, and **100% Kannada UI/dialogue** (`Noto Sans Kannada` with native HarfBuzz shaping), grounded in the real-world geography of **Siddanahalli (ಸಿದ್ದನಹಳ್ಳಿ)** and **Puravara (ಪುರವರ)**, Madhugiri Taluk, Tumakuru District, Karnataka, India.

---

## How to Open & Play

### Quick Launch (One Click)
Double-click **`Play_Rakesh_Game.bat`** inside `Rakesh_Game/`.

### Launch via Godot 4.8 Editor
1. Open `_tools/godot/Godot_v4.8-stable_win64.exe`
2. Click **Import** and select `Rakesh_Game/project.godot`
3. Press **F5** (Play) to launch directly into **`ರಾಕೇಶ್ – ನಮ್ಮೂರಿನ ಪಯಣ`**!

### PC Keyboard Controls
| Key | Action (Kannada UI) |
|---|---|
| `W / A / S / D` | Move / Drive motorcycle |
| `Mouse` | Orbit third-person camera |
| `Shift` | Run / Sprint (uses stamina bar) |
| `Space` | Jump / Motorcycle brake / Advance dialogue |
| `E` | Interact with NPCs, pick up sports kit, place banner, mount/exit motorcycle |
| `M` | Toggle interactive Kannada village map (`ಸಿದ್ದನಹಳ್ಳಿ` – `ಪುರವರ`) |
| `ESC` | Pause menu (Resume, Save, Time-of-Day: Morning/Noon/Evening/Night, Main Menu) |

---

## Story & 5 Connected Missions
1. **ಧ್ಯೇಯ ೧ – ಸಿದ್ದನಹಳ್ಳಿ ಪರಿಚಯ**: Explore Siddanahalli, meet Elder **ಶಿವಣ್ಣ** and shopkeeper **ಮಂಜಣ್ಣ**.
2. **ಧ್ಯೇಯ ೨ – ನಮ್ಮೂರಿನ ಕೆಲಸ**: Deliver the festival message to farmer **ತಿಮ್ಮಣ್ಣ** in the ragi fields and pick up the **ಕ್ರೀಡಾ ಸಾಮಗ್ರಿ ಚೀಲ** near the sacred *aralikatte*.
3. **ಧ್ಯೇಯ ೩ – ಪುರವರಕ್ಕೆ ಪ್ರಯಾಣ**: Walk, sprint, or ride the 125cc motorcycle continuously east along the OSM-aligned Siddanahalli–Puravara road to enter **ಪುರವರ** (no loading screens!).
4. **ಧ್ಯೇಯ ೪ – ಸ್ನೇಹಿತರ ಭೇಟಿ**: Meet friend **ಕಾರ್ತಿಕ್** and student **ಕಾವ್ಯ** in Puravara.
5. **ಧ್ಯೇಯ ೫ – ಕ್ರೀಡಾಕೂಟದ ಸಿದ್ಧತೆ**: Set up the festive banner at the joint **ಕ್ರೀಡಾ ಮೈದಾನ** (kabaddi/sports ground) and return to **ಶಿವಣ್ಣ** to kick off the celebration!

---

## Project Structure
```
Rakesh_Game/
├── project.godot
├── Play_Rakesh_Game.bat
├── references/            # Uploaded Rakesh character sheet, crops, Cycles renders (.gdignore)
├── blender/
│   ├── Rakesh.blend       # Rigged, animated, textured Rakesh hero model
│   └── environment_assets.blend
├── assets/
│   ├── characters/        # Rakesh.glb (53-bone rig, 12 animations, 5 shape keys) + 5 village NPCs
│   ├── buildings/         # Mangalore tile houses, RCC houses, Kirana shop, shrine, bus stop, aralikatte
│   ├── environments/      # Neem, Peepal, Coconut palms, boulders, poles, grass, sports kit & banner
│   ├── vehicles/          # Drivable 125cc motorcycle, green-yellow auto-rickshaw, rural red tractor
│   ├── textures/          # 2K photo-projected Rakesh PBR maps + 1K Karnataka village PBR sets
│   ├── audio/             # Original synthesized ambience, footsteps, jump/land, engine, celebration
│   └── fonts/             # Noto Sans Kannada (Regular, Medium, SemiBold, Bold — OFL 1.1)
├── scenes/
│   ├── main_menu/main_menu.tscn
│   └── village/world.tscn
├── scripts/               # GDScript player, NPC, vehicle, mission, UI, save & localization systems
├── localization/kannada/strings_kn.json
└── documentation/
    ├── world_layout.json  # Real OSM roads & Open-Meteo elevation projection
    ├── osm_siddanahalli_puravara.json
    ├── elevation_siddanahalli_puravara.json
    ├── CREDITS_AND_LICENSES.md
    └── screenshots/       # Verified live Godot 4.8 Forward+ Vulkan screenshots
```

---

## Verification Summary
- **Engine Tested**: Godot `4.8.stable` Forward+ Vulkan on **NVIDIA GeForce RTX 2050 (4 GB VRAM)**
- **Hero Character (`Rakesh.glb`)**: 1.733 m tall, 53-bone `game_engine` skeleton, **12 live animations verified in Godot**: `Idle`, `Walk`, `Run`, `Sprint`, `Jump`, `Land`, `TurnLeft`, `TurnRight`, `Sit`, `Stand`, `Interact`, `Talk` + 5 facial shape keys (`Smile`, `Amused`, `Talk_Open`, `Blink`, `Brow_Raise`).
- **Kannada Unicode**: Verified zero missing glyphs across `NotoSansKannada` TTFs and live HarfBuzz shaping in menus, HUD, NPC `Label3D`, village entrance arches, map, and dialogue boxes.
- **Data Attribution**: See [CREDITS_AND_LICENSES.md](CREDITS_AND_LICENSES.md) for OpenStreetMap (ODbL 1.0), Open-Meteo elevation, MakeHuman CC0 assets, and Noto Sans Kannada (OFL-1.1).
- *Optional Realism Upgrade*: If you want even closer AI multiview photogrammetry reconstruction of Rakesh's head/hair mesh, connect your Blender MCP GUI session or sign in to the installed `tripo-3d` plugin and approve credits, then drop the resulting mesh onto the existing `Rakesh_Armature` rig.
