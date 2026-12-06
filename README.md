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

**Phase 6: Frostheim and the north.** The road south of Greenvale leads to the
snowy town of Frostheim (levels 20-40) with shops, an inn and the jarl's hall,
four wild areas, a mine and a temple dungeon with two big bosses, gear up to
level 40 with named weapons and sets, 13 new quests and six kinds of chests.
See "Frostheim, dungeons and bosses (phase 6)" below.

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
| Battle actions | Buttons, or keys **1**–**4** (attacks), **5** Forsvar, **6** Helsedrikk, **7** Manadrikk, **8** Flykt | Tap the buttons |
| Change attacks | **Meny** > **Mine angrep** | Same |
| Inventory and equipment | **Inventar** button or **I** | **Inventar** button |
| Quest log | **Oppdrag** button, **J**, or tap the quest tracker | **Oppdrag** button or the tracker |
| World map | **Kart** button or **M**; mouse wheel / **+** **−** zoom, drag or arrow keys pan, **Esc** / **M** closes | **Kart** button; pinch to zoom, drag to pan, tap a place |
| Accept a quest | Answer button, or **1** / **2** | Tap the answer button |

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
  per turn: one of your **four attacks**, **Forsvar** (the next enemy attack does about
  45 % of its damage), **Helsedrikk** (heals 35 %, at most 10 carried, 3 at the start),
  **Manadrikk** (restores 40 % mana) or
  **Flykt** (leave the battle). Buttons only work on your turn; an attack you cannot
  afford is dimmed and explains why.
- **Attacks** (`data/skills/*.tres`, listed per class in `data/classes/*.tres`): every
  class has 8 attacks. You start with *Angrep* and the class attack, and learn a new one
  at level **2, 3, 4, 6, 8 and 10**. You carry at most **4**: while a slot is free the
  new attack is added; after that a panel shows the new attack next to your four and you
  choose which one it replaces (or keep your four). Attacks you leave out stay learned
  and can be swapped in later under **Meny > Mine angrep**. You must always keep at least
  one attack that costs no mana, so a fight never ends with nothing to attack with.
  Attacks can hit several times, ignore defense, never miss, crit often, heal you,
  **stun** the enemy (it loses its next turn and any attack it was charging; bosses
  resist half the time; never two turns in a row) or **guard** (attack and defend in one).

  | Level | Kriger | Magiker | Jeger | Paladin |
  |---|---|---|---|---|
  | 1 | Angrep (0), Kraftslag (12) | Angrep (0), Ildkule (22) | Angrep (0), Presisjonsskudd (20) | Angrep (0), Hellig lys (22) |
  | 2 | Dobbelthugg (0) | Gnist (0) | Hurtigskudd (0) | Skjoldslag (0) |
  | 3 | Rustningsknuser (8) | Frostpil (12) | Fellepil (6) | Rettferdig slag (8) |
  | 4 | Lammende slag (6) | Lynnedslag (18) | Gjennomboring (14) | Vokterens slag (10) |
  | 6 | Virvelvind (16) | Livssug (14) | Pileregn (20) | Lysets dom (24) |
  | 8 | Jernvern (12) | Isstorm (30) | Dekkskudd (12) | Helbredende lys (16) |
  | 10 | Jordskjelv (28) | Meteor (46) | Dragepil (46) | Guddommelig vrede (44) |

- **Mana cost is calculated, not typed in** (`CombatRules.skill_value` / `skill_mana_cost`).
  Each attack gets a *value* compared with a plain Angrep (= 1.0):
  `power x hits x hit chance x crits x defense ignored x magic` plus its extras
  (healing 10 % = 0.3, stun chance 30 % = 0.3, guard = 0.35). Attacks worth at most 1.12
  are free; otherwise the cost is **15 mana per point of value above 1.0**, rounded to an
  even number. So an attack twice as good as Angrep costs 15 mana, three times as good
  costs 30. Classes with little mana (Kriger 40) get fewer uses of the same strength
  than the Magiker (150), which is what makes them different. The headless test prints
  the full table and checks that every attack is affordable at the level it unlocks.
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

## Quests, inventory, equipment and loot (phase 5)

Everything is data-driven: add content by editing the data files, not the game code.

- **Quests** (`scripts/data/quest_catalog.gd`): each quest has a giver, the person it is
  handed in to, a level, requirements, objectives, rewards and dialogue. Objective
  types: `kill` (beat monsters), `collect` (items from monsters or the world; taken at
  hand-in, so it also works as "deliver"), `talk` (speak to someone). Six quests in
  Greenvale: *Et nytt ansikt* (Maren, talk), *Problemer i skogen* (guard, 5 goblins),
  *Forsyninger til smeden* (smith, 3 metallbiter), *Ulveproblemet* (hunter, 3 wolves,
  class weapon), *Den tapte amuletten* (Ingrid, find the amulet in the grove) and
  *Skogens vokter* (Maren, beat the boss). Markers: yellow **!** new, grey **?** in
  progress, green **?** ready to hand in. `scripts/core/quest_log.gd` keeps the state;
  a quest can only be handed in once (status must be "ready").
- **Inventory** (`scripts/core/inventory.gd`): 30 slots. Potions, materials and quest
  items stack; gear takes one slot each. Quest items cannot be thrown away. Health
  potions *are* "helsedrikk" items (old saves are converted).
- **Equipment** (`scripts/core/equipment.gd`): 8 slots. Total stats are worked out in
  ONE place, `CharacterData.get_total_stats()` = base (class + level) + gear; the base
  values never change, so taking gear off always gives them back. Class and level
  requirements are checked with a clear reason. Worn armour and good weapons tint the
  hero's model (`scripts/characters/gear_look.gd`).
- **Items** (`scripts/data/item_catalog.gd`): 57 items with their own name,
  description, bonuses and rarity (Vanlig grå, Uvanlig grønn, Sjelden blå, Episk lilla,
  Legendarisk oransje, Mytisk rød). Icons are drawn in code (`scripts/ui/item_icon.gd`).
- **Loot** (`scripts/data/loot_tables.gd`, rolled by `scripts/core/loot.gd`): gold range
  and drop chance per item per monster. Goblins: 60 % goblin ear, 14 % gear, 8 % mana
  potion, metallbit only during the smith's quest. Wolves: pelt, tooth, 13 % hunter
  gear. Skogvokteren: always gold, a core and good gear; 30 % epic, 3 % legendary,
  0.5 % mythic. Gear for your class is 3x as likely. If the bag is full, nothing is
  lost: items wait in "pending rewards" and are collected from the inventory.
- **Gold** is saved and shown in the HUD; prepared for a later shop (items have a value).
- **Saving:** quests, bag, counts, gear, gold and pending rewards are saved with the
  character (`save_version` 2). Older saves keep level, XP, stats and attacks.
- **Tests:** `godot --headless --path . --script res://tests/phase5_test.gd`
  (overwrites the local save).

## Frostheim, dungeons and bosses (phase 6)

Still turn-based, still the same zoomed-out isometric camera, still data-driven.

- **Places** (`scripts/data/area_catalog.gd`, 18 in all). Greenvale -> *Ravnedalen*
  (10-19, wilds north-east of the village, with the strong monsters Gråpels and
  Grimtann) and the road south to **Frostheim** (town, 20-40). From Frostheim:
  *Skyggenes skog* (west, 20-29), *Frostfjellene* (north, 25-38), *De gamle ruinene*
  (east, 30-40). Below the forest: *Den forlatte gruven* (20-25) -> *Gruvedypet*
  (boss). Below the ruins: *Skyggetempelet* (30-35) -> *Den indre helligdommen* (boss).
  Interiors in Frostheim: weapon shop, armour shop, smithy, alchemist, inn and the
  jarl's longhouse. Places lock until the level in `requires_level`.
- **Builders:** `region_builder.gd` (town), `wilds_builder.gd` (paths, landmarks,
  cliffs, chasm with bridge, lakes, ruins), `interior_builder.gd`, and
  `dungeon_builder.gd` (rooms and halls on a grid, tall walls behind and low walls in
  front so the camera always sees the hero, torches, rails, secret walls).
- **Monster levels come from the place**, never from the hero. 29 new monsters in
  `scripts/data/monster_catalog.gd` (families, actions, loot), using the standard
  curve in `monster_curve.gd`.
- **Bosses:** *Gruvens herre* (level 30) and *Den falne vokteren* (level 40) fight in
  phases (`boss_rules`: stronger below a health share, shields, helpers, a charged
  blow you can brace for with Forsvar). A beaten boss is remembered in the save
  (`boss_<monster>`, `boss_count_<monster>`) and returns after a while; its treasure
  chest opens once per victory.
- **Gear** (`scripts/data/gear_catalog.gd`): new gear for every class and slot at
  levels 10-40 (own names per tier, never renamed Greenvale items), 12 named weapons,
  four class sets of three pieces plus *Gruveherrens arv*, and rare accessories.
  Effects: frost damage, critical hits, magic power, lifesteal, damage reduction and
  extra damage against a monster family. Set bonuses at 2 and 3/4 pieces.
- **Shops** (`scripts/data/shop_catalog.gd`, `scripts/ui/shop_panel.gd`): weapons,
  armour, shields and accessories (levels 20-40 only; never boss, set or rare gear),
  potions, and a room at the inn. Selling gives a quarter of the value. Every trade
  is saved at once.
- **Quests:** 13 new ones (19 in all), with full Norwegian dialogue. New objective
  type `visit` (enter a place). Chains lead from Greenvale to Frostheim, into the mine
  and finally to the temple; boss quests reward named class weapons.
- **Chests** (`scripts/data/chest_catalog.gd`, `scripts/world/chest.gd`): *vanlig,
  sjelden, magisk, skjult, dungeon* and *boss*, 29 in the world. Contents follow the
  place's level; hidden and dungeon chests can hold rare and set pieces; boss chests
  give a boss piece you do not own yet. A chest is marked opened and the game saved
  in the same step, and its contents are seeded by chest and hero, so saving and
  loading can never duplicate or re-roll rewards. Quest rewards are handed out once and saved at once.
- **Hidden areas:** cracked walls in the four dungeons hide treasure rooms (monsters,
  items and chests inside stay hidden until the wall falls; the navmesh is rebaked).
  Hidden chests in the wilds lie off the paths.
- **Free roaming and training:** no place is locked by level or quest (the level on
  each sign is only a recommendation, coloured by difficulty). When you leave a place,
  its monsters, bosses included, are back at once so you can train; what a boss has
  given (flags, quests, opened chests) is kept.
- **Gear on the hero** (`scripts/characters/gear_model.gd`, `gear_look.gd`): every worn
  piece is drawn on the figure, in the world and in battle: helmet or hood, cuirass,
  robe or vest with shoulder guards, leg armour, boots, gauntlets, a buckler (the
  paladin's own shield changes colour), a pendant or glowing ring, and the weapon in
  the colour and size of the item (glowing edge for epic and frost weapons). Three
  tiers (level 1-15, 16-30, 31+) look progressively grander. The inventory shows the
  hero in 3D between the eight slots.
- **Tests:** `godot --headless --path . --script res://tests/phase6_test.gd`
  (overwrites the local save). Older saves from phases 1-5 load: level, gear, gold
  and quests are kept.

## Shops, crafting and upgrades (phase 7)

All trading is between the hero and the game's shopkeepers. No online features, no
player trading, no auction house, no servers.

- **One shop system for every shop** (`scripts/data/shop_catalog.gd`,
  `scripts/ui/shop_panel.gd`). Greenvale now has four shopkeepers on the market
  square: *Våpenhandler Torstein* (weapons for all four classes), *Rustningsmaker
  Ragna* (helmets, armour, trousers, gloves, boots and shields), *Urtekone Liv*
  (health and mana potions in three strengths, attack/defense/speed elixirs) and *Smed
  Halvard* (materials, a recipe, crafting and upgrades). Greenvale sells nothing above
  level 15; Frostheim sells levels 20-40. Better wares are listed early, greyed out
  with "Låses opp på nivå X". Every ware shows icon, rarity, level, classes, stats and
  price; buying asks first, a full bag never takes your gold, and legendary and mythic
  items are only sold after two questions. Worn gear never shows up for sale.
- **Economy:** `character_data.gd` has the one place gold is spent
  (`spend_gold`, never below zero) and the one place it is earned (`add_gold`). Gold
  comes from monsters, quests, bosses, chests, selling and exploring a new place for
  the first time. Every trade, craft and upgrade is saved at once, so nothing can be
  duplicated by reloading.
- **Materials** (`item_catalog.gd`, drops in `scripts/data/material_drops.gd`): common
  *Jernmalm, Treverk, Lær, Goblinøre, Ulvepels, Ulvetann*; rare *Magisk krystall,
  Forsterket stål, Gammelt runestøv, Mystisk skinn*; epic/legendary *Bossrelikvie,
  Eldgammel krystall, Magisk essens, Legendariske metallfragmenter*. Each has its own
  icon. Goblins drop ore and wood, wolves pelts and teeth, the mine iron ore, magic
  monsters crystals, bosses relics and rare materials; chests give materials by kind.
  All chances are data.
- **Crafting** (`scripts/data/craft_catalog.gd`, `scripts/core/crafting.gd`,
  `scripts/ui/craft_view.gd`): 80 recipes at the smith (*Smi*: weapons, armour, helmets,
  trousers, gloves, boots, shields, accessories, smelting) and the alchemist (*Brygg*:
  health and mana potions, elixirs, essences). Every class has its own weapons and
  armour, e.g. *Greenvales stålsverd* (Kriger, 10), *Skogvokterens bue* (Jeger, 15),
  *Lærlingens krystallstav* (Magiker, 10), *Greenvales hellige klinge* (Paladin, 15),
  Halvard's and Brage's armour lines and legendary weapons from the last boss. The
  window shows known and locked recipes, the result with stats compared to what you
  wear, materials (have / need), gold, and a craft button that stays off until
  everything is there. Recipes are learned by level, quests, beating a boss, scrolls in
  chests and scrolls bought in shops; learned recipes are saved for good (older saves
  get the recipes of quests and bosses they already finished).
- **Upgrades** (`scripts/data/upgrade_rules.gd`, `scripts/ui/upgrade_view.gd`): every
  piece of gear goes from +0 to +10 at the smith. +1-3 small steps, +4-6 bigger, +7-9
  strong, +10 the biggest. Weapons gain attack, armour defense (and the other stats a
  little). Each step costs gold and materials: iron/leather/wood first, then reinforced
  steel, then crystals and rune dust, and legendary fragments, essence and an ancient
  crystal for +10. An upgrade always succeeds: nothing breaks or goes down. An
  upgraded piece is the item `"<id>+N"`, so it keeps its level in the bag, when worn,
  in the save and in the sell price; the icon shows "+N" and the name ends in "+N".
  The window shows the stats now and after the step side by side.
- **Potions and elixirs in battle:** the potion buttons count every strength and drink
  the weakest potion that fills what is missing (or the strongest if none does).
  Elixirs raise attack, defense or speed for the next 3 (strong: 5) battles; they
  are saved and shown in the inventory and the battle log.
- **Tests:** `godot --headless --path . --script res://tests/phase7_test.gd`
  (overwrites the local save).

## Combat areas, tutorial and world map (phase 8)

- **Monsters indoors.** Villages, roads and the open land have no battle circles any
  more. Every monster, level, loot table and XP reward from before still exists: they
  were moved, not removed, into themed combat areas entered like houses (gold circle,
  name and levels on the entrance, fade, exit back out):
  *Goblinleiren* and *Grimtanns hall*, *Ulvehulen* and *Gråpels' hi*, *Røverskjulet*
  (Ravnedalen); *Skyggehulen* and *Det glemte tempelet* (Skyggenes skog); *Isgrotten*,
  *Trollgruven* and *Isdragens reir* (Frostfjellene); *Ruinhallen* and *Runekrypten*
  (De gamle ruinene); *Vokterens kammer* (Skogvokterens lund). Data:
  `scripts/data/combat_area_catalog.gd`, built by `dungeon_builder.gd` with new themes
  (camp, den, shadow cave, ruin, root chamber). Bosses live only in their own boss
  rooms (marked BOSSROM) and greet the player with a short intro line on entry.
- **Tutorial** (`scripts/core/tutorial.gd`, `tutorial_state.gd`,
  `scripts/data/tutorial_catalog.gd`, `scripts/npc/guide.gd`): a new character is met
  by *Eventyrer Rune* in Greenvale, who walks over and offers "Fortsett opplæringen" or
  "Hopp over". Ten short steps (walking, talking, quests, combat, inventory, shops,
  crafting, map) each let the player try the feature, with a hint box and an arrow
  over the right person. Progress is saved in the character's flags; it is shown
  once, old characters are never forced through it, and it can be restarted from the
  menu or by talking to Rune.
- **World map** (`scripts/ui/world_map.gd`, `world_map_view.gd`,
  `scripts/data/world_map_catalog.gd`, `scripts/core/discovery.gd`): an illustrated map
  of every place in the game (towns, wilds, groves, houses, combat areas, boss rooms)
  with coast, mountains, forests, rivers, lakes and roads. Tap a place for its name,
  type, description, recommended level, difficulty for your hero, important places,
  combat areas and monsters, all read from the area data. Undiscovered places are
  under fog ("Ukjent land" / "???"); discovery uses the flags the game already saves,
  so old saves show where they have been. A pulsing marker shows where the player is,
  down to the dungeon. Nothing is locked (a lock icon exists if a place is ever
  closed).
- **Tests:** `godot --headless --path . --script res://tests/phase8_test.gd`
  (overwrites the local save).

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
  npc/npc.gd             Dialogue, quests (offer / progress / hand in), quest marker
  npc/elder_model.gd     Villager looks (Maren, guard, hunter, smith, villager)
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
  ui/skill_choice_panel.gd     Choose which attack a new one replaces / "Mine angrep"
  ui/skill_text.gd             Norwegian texts for an attack (cost, strength, tags)
  core/inventory.gd, core/equipment.gd, core/quest_log.gd, core/loot.gd  Phase 5 logic
  data/item_catalog.gd, data/item_registry.gd, data/item_data.gd  Items
  data/quest_catalog.gd, data/quest_registry.gd, data/loot_tables.gd  Quests and loot
  ui/inventory_panel.gd, ui/quest_log_panel.gd, ui/reward_panel.gd  Windows (modal_panel.gd)
  ui/item_icon.gd, ui/item_text.gd, ui/reward_list.gd  Item icons and texts
  world/world_pickup.gd        Items lying in houses / dungeons (area_data.gd `pickups`)
  characters/gear_look.gd      The hero's colours from the worn gear
  data/skill_data.gd, data/monster_data.gd, data/monster_action.gd
  world/greenvale_builder.gd  Village layout data + building + nav bake
  world/prop_factory.gd  Houses, trees, well, stalls, fences... + mesh merging
  world/heartstone.gd    Animated magic crystal shrine
  world/environment_builder.gd  Sky, sun, fog, glow
data/classes/            kriger.tres, magiker.tres, jeger.tres, paladin.tres
data/skills/             All attacks (8 per class, "angrep" is shared)
data/monsters/           goblin.tres, ulv.tres, skogvokter.tres
data/areas/              forlatt_hus.tres, ulvehiet.tres, skogvokterens_lund.tres
  data/area_catalog.gd, data/monster_catalog.gd, data/monster_curve.gd  Phase 6 places, monsters
  data/gear_catalog.gd, data/shop_catalog.gd, data/chest_catalog.gd  Gear 10-40, shops, chests
  world/region_builder.gd, world/wilds_builder.gd, world/interior_builder.gd,
  world/dungeon_builder.gd, world/nordic_props.gd  Builders for Frostheim and the north
  world/chest.gd, world/secret_wall.gd  Chests and cracked walls
  ui/shop_panel.gd             Shop window (buy, sell, and the smith/alchemist tabs)
  data/craft_catalog.gd, data/upgrade_rules.gd, data/material_drops.gd  Recipes, upgrades, materials
  core/crafting.gd             Crafting and upgrading (checks and trades)
  ui/craft_view.gd, ui/upgrade_view.gd, ui/confirm_dialog.gd  Smi/Brygg, Oppgrader, "Er du sikker?"
tests/                   Headless tests (battle rules, phase 5, phase 6, phase 7)
assets/shaders/          Grass ground and water shaders
```

### Technical notes
- The village is built procedurally from primitive meshes (placeholder art). To keep
  draw calls low on phones, all static parts are merged into **one vertex-coloured mesh**,
  and grass, flowers and cobblestones use **MultiMesh**.
- The navigation mesh is **baked at start-up** from the colliders, so tap-to-move walks
  around houses, trees and fences. The player asks the navigation server for a path and
  follows it on the ground plane (the navmesh lies a little above the ground; measuring
  in 3D made the hero overshoot corners and turn back, which looked like stuttering).
  Walking through a rune circle on the way somewhere else does not trigger it.
- Touches arrive as mouse events (`emulate_mouse_from_touch`), so the same input code
  serves PC and mobile.
- Layout (houses, lamps, etc.) is data in `greenvale_builder.gd`, so it is easy to tweak.
- Physics layers: 1 = world, 2 = player, 3 = NPCs and circles (tap targets).
