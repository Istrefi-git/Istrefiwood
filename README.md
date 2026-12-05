# EVERFALL

An original fantasy RPG built with **Godot 4.3** (GDScript, 3D, isometric camera).
It runs **in the browser on PC and mobile**, and the same project can later be
exported as an Android/iOS app.

**Prototype 1: the village of Greenvale.** Walk around a small, colourful village,
meet Elder Maren by the glowing Heartstone, and talk to her.

**Phase 2: character creation and classes.** Start from the main menu, create a
hero (Kriger, Magiker, Jeger or Paladin), and enter Greenvale in that class's
outfit. Progress is saved automatically.

**Phase 3: turn-based combat.** Goblins, wolves and the boss Skogvokter roam the
edges of Greenvale. Touch one (or press **KJEMP** next to it) to fight it on a
separate battle screen.

![Greenvale](docs/screenshot-village.png)
![Battle](docs/screenshot-battle.png)
![Dialogue](docs/screenshot-dialogue.png)

## Controls

| | PC | Mobile / touch screen |
|---|---|---|
| Move | WASD / arrow keys, or click the ground (hold to keep walking) | Tap the ground (hold to keep walking) |
| Talk | Click the NPC, or press **E** / **Space** near them | Tap the NPC, or the **TALK** button |
| Next line of dialogue | Click anywhere, or E / Space / Enter | Tap anywhere |
| Zoom | Mouse wheel | Pinch with two fingers |
| Menu (save / main menu) | **Meny** button or **Esc** | **Meny** button |
| Enter / leave a house or dungeon | Walk into the gold circle, or **E** / **GÅ INN** / **GÅ UT** | Tap the gold circle, or the button |
| Start a battle | Walk into a red circle, or **E** / **KJEMP** near it | Tap the red circle, or **KJEMP** |
| Battle actions | Buttons, or keys **1**–**5** | Tap the buttons |

## Phones and tablets

The game is made for **landscape** on phones and tablets (PC works too).
`scripts/core/screen_scale.gd` (autoload `ScreenScale`) measures the screen in points
(CSS pixels on the web, dp on phones) and sizes the UI canvas to match:

- PC and tablets keep the 720-unit-high layout; phones get a smaller canvas, so text
  and buttons are bigger, and screens switch to a **compact layout**
  (`ScreenScale.compact`): tighter battle screen, character creation, HUD and menus.
  Small text is never below 14 units on phones.
- Result screens shrink to fit if they are taller than the screen.
- Phones held upright show a **"Snu enheten"** hint (with "Fortsett likevel");
  tablets also work upright (the 3D cameras keep the scene's width).
- Greenvale: **pinch with two fingers** to zoom; the camera starts a little closer on phones.

## Play it

### Option A: in the Godot editor (fastest for development)
1. Install **Godot 4.3** (standard version, not .NET): https://godotengine.org/download/archive/4.3-stable/
2. Open Godot → **Import** → choose this folder's `project.godot` → **Import & Edit**.
3. Press **F5** (or the ▶ Play button at the top right).

### Option B: as a website on your own computer
1. In Godot: **Editor → Manage Export Templates → Download and Install** (once).
2. **Project → Export → Web → Export Project**, and save as `build/web/index.html`.
   Command-line alternative: `godot --headless --export-release "Web" build/web/index.html`
3. Serve the folder with any static web server, for example:
   `cd build/web && python3 -m http.server 8000`, then open http://localhost:8000
   (opening `index.html` directly as a file will not work).
4. To try it on your phone, open `http://<your-PC-IP>:8000` on the same Wi-Fi network.

### Option C: publish online with GitHub Pages
`.github/workflows/deploy-web.yml` builds and publishes the game automatically on
every push to `main`. One-time setup: **Settings → Pages → Source: GitHub Actions**.
The game will then be live at `https://<user>.github.io/<repo>/`.

The web build uses the **Compatibility (WebGL 2) renderer** with **no thread support**,
so it works on ordinary static hosting such as GitHub Pages, without special server
headers. It is also a **PWA**, so players can "Add to Home Screen" and launch it like an app.

## Classes, character data and saving

| Class | Health | Mana | Attack | Defense | Speed | Look |
|---|---:|---:|---:|---:|---:|---|
| Kriger | 150 | 40 | 15 | 14 | 7 | Heavy armour, horned helm, two-handed sword |
| Magiker | 90 | 150 | 8 | 6 | 9 | Robe, wizard hat, staff |
| Jeger | 115 | 70 | 13 | 8 | 12 | Leather, hood, bow and quiver |
| Paladin | 140 | 90 | 11 | 13 | 6 | Plate armour, great helm, sword and shield |

- **Class data** lives in `data/classes/*.tres` (resource type `scripts/data/character_class.gd`):
  texts, starting stats, growth per level and appearance. Edit the values in the Godot
  inspector. To add a class, create a new `.tres` and list it in `scripts/data/class_registry.gd`.
- **Character data** (`scripts/core/character_data.gd`) holds the name, class, level, XP,
  XP to the next level, health/mana and stats. Every character starts at level 1;
  `add_xp()` handles level-ups (XP needed: 100 × 1.5^(level-1)) using the class's growth values.
- **Speed** gently affects walking speed (3.7 + speed × 0.2 m/s).
- **Saving** (`scripts/core/save_system.gd`): JSON with the character, flags (such as
  "met Maren") and position. On the web it is stored in the browser's `localStorage`
  (also written to `user://everfall_save.json`); on desktop/app it is stored in the
  user-data folder. Saves happen when the character is created, on XP, every 20 seconds,
  from **Meny → Lagre spillet**, and when the app is closed or loses focus.
  Starting a new game first copies the old save to a backup
  (`everfall_save_backup`).

## Combat (phase 3)

- **Turns:** the faster fighter (Hastighet) acts first; ties go to the player. One action
  per turn: **Angrep** (free), the class skill (costs mana), **Forsvar** (the next enemy
  attack does about 45 % of its damage), **Helsedrikk** (heals 35 %, at most 5 carried,
  3 at the start) or **Flykt** (leave the battle). Buttons only work on your turn; an
  action you cannot afford is dimmed and explains why.
- **Class skills** (`data/skills/*.tres`): Kriger *Kraftslag* (12 mana, heavy physical
  hit), Magiker *Ildkule* (30 mana, strong magic damage), Jeger *Presisjonsskudd*
  (14 mana, never misses, high crit, ignores some armour), Paladin *Hellig lys*
  (22 mana, magic damage and heals 10 %).
- **Monsters** (`data/monsters/*.tres`): name, base level, stats, growth per level, XP,
  loot chance and a weighted list of actions (`monster_action.gd`). The Goblin sometimes
  swings wildly, the Wolf bites, claws twice and sometimes bites hard, and Skogvokter
  hits with branches, drains with roots, and **announces** its *Skogens vrede* one turn
  early, so you can defend against it. Below 40 % health monsters favour their strongest moves.
- **Where the monsters are:** Greenvale itself is peaceful. Glowing **gold rune circles**
  at the edge of the village lead into three places (`data/areas/*.tres`), each showing its
  name and monster levels:
  - *Det forlatte huset* (west road): goblins, level 1–2.
  - *Ulvehiet* (east road, a cave): wolves and a goblin, level 3–5.
  - *Skogvokterens lund* (north forest road): wolves level 4–5 and the boss Skogvokter (10).

  Inside, every monster waits in a **red battle circle**; step in (or tap it / press E) to
  fight. The battle backdrop matches the place (house, cave or forest). After a battle you
  are back inside, next to the circle; a beaten circle turns grey ("Beseiret") until the
  monster returns. A gold circle inside leads back to Greenvale. The game saves which
  place you are in. The level colour compares a monster with you: green = lower,
  yellow = same or +1, orange = +2–3, red = +4 or more.
- **Damage** (all numbers in `scripts/battle/combat_rules.gd`):
  attack × power × 30 / (30 + defense), ±10 % variance, crits (×1.6), small evade
  chance, always at least 1.
- **Victory:** XP (scaled by monster level), maybe health potions, level-up with full
  health and mana, autosave. Beaten monsters respawn after a while.
  **Defeat:** nothing is lost; you wake up in the village with half health. No XP.
  Outside battle, health and mana slowly regenerate.
- **Testing shortcut:** add `?kamp=goblin:2` (or `ulv:5`, `skogvokter:10`) to the web
  address, then continue a saved game: the battle starts at once. On desktop:
  `godot --path . -- --kamp=ulv:3`. Rules test:
  `godot --headless --path . --script res://tests/battle_rules_test.gd` (overwrites the local save).

## Project structure

```
project.godot            Engine settings (Compatibility renderer, autoloads, stretch mode)
export_presets.cfg       Web export preset (PWA, no threads)
scenes/
  menu/main_menu.tscn    Start scene: continue / new game
  menu/character_creation.tscn  Class selection with 3D preview, stats, name
  main.tscn              Game scene: world + player + NPC + camera + UI
  world/greenvale.tscn   Village root (NavRegion holds all colliding props)
  player/player.tscn     CharacterBody3D + NavigationAgent3D + model
  npc/npc.tscn           Interactable villager (collider, name label, "!" marker)
  ui/hud.tscn            HUD canvas layer
  ui/dialogue_box.tscn   Dialogue canvas layer
  battle/battle.tscn     Battle screen (everything is built by battle_scene.gd)
scripts/
  main.gd                Wires player, camera and lighting together
  core/events.gd         Global signal bus (autoload "Events")
  core/game_state.gd     Active character, flags, autosave (autoload "GameState")
  core/character_data.gd Character stats, level/XP logic, (de)serialisation
  core/save_system.gd    Saving/loading (localStorage on web, file elsewhere)
  core/screen_scale.gd   Fits the UI to phones/tablets/PC (autoload "ScreenScale")
  data/character_class.gd, data/class_registry.gd  Class resource + list of classes
  menu/main_menu.gd, menu/character_creation.gd, menu/menu_stage.gd  Menus + 3D backdrop
  core/input_setup.gd    Registers keyboard input actions
  camera/iso_camera.gd   Fixed isometric camera, smooth follow, zoom
  player/player.gd       Keyboard + tap-to-move (pathfinding) + interaction
  characters/character_model.gd  Stylised human model (rig with knees/elbows, face, hair),
                         class armour and weapons, walk animation, merged meshes
  npc/npc.gd             Dialogue lines, XP reward, faces the player
  npc/elder_model.gd     Elder Maren (reuses the human character model)
  ui/hud.gd, ui/dialogue_box.gd, ui/ui_style.gd
  battle/battle_controller.gd  Turn state machine; returns events for the scene to play
  battle/combat_rules.gd Every combat number: damage, crits, potions, scaling, colours
  battle/enemy_ai.gd     Weighted monster action choice (cooldowns, enrage)
  battle/combatant.gd    One fighter's battle stats
  battle/battle_scene.gd Plays the events: movement, attacks, hits, results
  battle/battle_ui.gd, battle/battle_vfx.gd, battle/battle_arena.gd  UI, effects, backdrop
  characters/model_builder.gd  Shared helpers + mesh merging for procedural models
  monsters/monster_model.gd    Goblin, Wolf and Skogvokter models + animation
  area_scene.gd                Scene script for the inside of a house or dungeon
  world/area_builder.gd        Builds house / cave / grove interiors + nav bake
  world/rune_circle.gd         Glowing rune circle visual (gold or red)
  world/circle_node.gd         Base for circles: step in, tap or press E
  world/area_entrance.gd       Gold circle: enter a place / back to Greenvale
  world/encounter_circle.gd    Red circle with a waiting monster: starts a battle
  data/area_data.gd, data/area_registry.gd  Place resource (entrance, size, encounters)
  data/skill_data.gd, data/monster_data.gd, data/monster_action.gd
  world/greenvale_builder.gd  Village layout data + building + nav bake
  world/prop_factory.gd  Houses, trees, well, stalls, fences... + mesh merging
  world/heartstone.gd    Animated magic crystal shrine
  world/environment_builder.gd  Sky, sun, fog, glow
data/classes/            kriger.tres, magiker.tres, jeger.tres, paladin.tres
data/skills/             One skill per class
data/monsters/           goblin.tres, ulv.tres, skogvokter.tres
data/areas/              forlatt_hus.tres, ulvehiet.tres, skogvokterens_lund.tres
tests/                   Headless rules test
assets/shaders/          Grass ground and water shaders
```

### Technical notes
- The village is built procedurally from primitive meshes (placeholder art). To keep
  draw calls low on phones, all static parts are merged into **one vertex-coloured mesh**,
  and grass, flowers and cobblestones use **MultiMesh**.
- The navigation mesh is **baked at start-up** from the colliders, so tap-to-move walks
  around houses, trees and fences.
- Touches arrive as mouse events (`emulate_mouse_from_touch`), so the same input code
  serves PC and mobile.
- Layout (houses, lamps, etc.) is data in `greenvale_builder.gd`, so it is easy to tweak.
- Physics layers: 1 = world, 2 = player, 3 = NPCs and circles (tap targets).
