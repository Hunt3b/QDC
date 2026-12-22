# QDC: Quake Dungeon Crawler (prototype, round 3)

An overhead, Diablo-style co-op dungeon crawler built on the FTEQW Quake engine.

**New in round 3:**

- **A four-level campaign** with a start, an end and several routes through each level: Outpost 9 (a military base), The Sunken Dungeon, The Flesh Temple and The Molten Deep, where the boss waits. Your class, gear and gold come with you.
- **Progression**: silver and gold keys, switches, sealed fights, jumps over acid and lava, checkpoints, three lives per level. Monsters never respawn.
- **Twelve monsters**, each with its own attack, plus elites and a boss.
- **Class weapons**: axe, hell knight's sword, shambler lightning, blue laser bolts.
- **Found weapons** on the right mouse button: grenade launcher, nailgun, rocket launcher.
- **Things to break**: crates, urns, exploding barrels, and cracked walls that hide secret rooms.
- **Pixel-art inventory and HUD**, and a **see-through minimap** you can move, resize and fade.
- Lower camera angle, slower pace, and much harder.

## Set it up on Windows (about 10 minutes)

You need: this folder, the FTE engine, and the `id1` folder from your own copy of Quake.

1. **Put this folder somewhere simple**, for example `C:\QDC`.
   (On GitHub: green **Code** button, **Download ZIP**, then unzip it to `C:\QDC`.)
2. **Get the FTE engine.** Go to <https://fteqw.org>, download the **Windows 64-bit** zip,
   and copy the `.exe` from it (named something like `fteqw64.exe`) into `C:\QDC`,
   next to `Play QDC.bat`.
3. **Copy your Quake data.** Find your Quake install and copy its `id1` folder
   (the one with `PAK0.PAK` and `PAK1.PAK` in it) into `C:\QDC`.
   - Steam: right-click Quake, **Manage**, **Browse local files**. The `id1` folder is there.
   - GOG: usually `C:\GOG Games\Quake\id1`.
   - No Quake? The free [LibreQuake](https://github.com/lavenderdotpet/LibreQuake) data works too: use its `id1` folder instead.
4. **Double-click `Play QDC.bat`.**

Your folder should look like this:

```
C:\QDC\
    fteqw64.exe          <- from step 2
    id1\                 <- from step 3 (never shared, never committed)
    qdc\                 <- the game code, maps and art (already built)
    Play QDC.bat
    Host co-op.bat
    Join co-op.bat
    Build code.bat
    default.fmf
    src\  tools\  maps\
```

## Controls

| Input | What it does |
|---|---|
| Left click on the floor | Walk there (hold to keep walking toward the cursor) |
| Left click on a monster, crate or barrel | Get in range and attack (hold to keep attacking) |
| Right click | Fire your found weapon at the cursor (needs rockets or nails) |
| Shift + left click | Attack where you stand, toward the cursor |
| Left click on a loot label | Walk over and pick it up (walking over loot picks it up too) |
| Space | Jump. Hold the mouse button across the gap and press Space at the edge |
| I or Tab | Open or close the inventory |
| 1 or Q | Drink a healing potion |
| M | Show or hide the minimap |
| O | Settings: minimap, camera, screen shake, help text |
| W A S D | Walk directly (optional) |
| F1 | Hide or show the help text |
| ~ | Open the console |

In the inventory: left click an item to equip it (or take it off), right click
to drop it. Hover over an item to see its stats.

**Moving the minimap:** press O, then drag the minimap anywhere with the mouse.
The sliders change its size, how solid it is and how much it shows. Settings are
remembered in `qdc\data\qdc_settings.txt`.

## Classes

Pick one in the village: click its card, press 1 to 4, or step onto its shrine.
Then walk into the gate at the north end.

| Class | Weapons | How it plays | Health | Extra |
|---|---|---|---|---|
| Warden | Great axe, cleaver, mace | Slow swings that hit a wide arc | 200 | 3 armour, slightly slower walk |
| Hexblade | Longsword, Hellblade | Quick swings | 150 | Heals 6% of damage dealt, 2 armour |
| Voidcaller | Rune Staff, Storm Rod | Lightning that jumps between enemies | 110 | Mid range |
| Stalker | Bolt Caster, Repeater | Blue laser bolts | 120 | Long range, +10% crit, faster walk |

Every third attack in a row is a heavy one: the third pip lights up and says
HEAVY READY.

## Loot

- **Common** (white), **Enchanted** (blue, one or two bonuses) and **Accursed**
  (purple, three or four strong bonuses and one curse).
- Weapons can roll special bonuses: *of Detonation* makes every third attack
  explode, *of Storms* makes lightning jump further, *Forked* fires more bolts.
- Found weapons go in their own slot. Rockets feed the grenade and rocket
  launchers, nails feed the nailgun.
- Finishing a level makes you stronger: +15% damage and +15 health.
- Dying costs a quarter of your gold and one of the team's three lives. Out of
  lives, the level starts again with what you brought into it.

## Exploring

- **Keys** are shared by the team. Silver opens the silver lock, gold the gold one.
- **Switches**: walk up to them. A message says what opened.
- **Sealed doors** open when every guardian in the room is dead.
- **Checkpoints** (small braziers) light when you pass. You come back there.
- **Cracked walls** only give way to explosions: grenades, rockets, barrels or
  a weapon *of Detonation*. The top left corner counts the secrets.
- **Acid and lava** cost health and put you back on solid ground.
- **Spike floors** click before they fire, and **blades** can be jumped. Both hurt monsters too.
- **The boss**: walk into the storm pylons to stun it, and step out of the
  glowing rings.

## Difficulty and feel (no coding needed)

Press `~` and type a setting name and value, for example `qdc_enemy_damage 0.7`.
To keep it, put the line in a new file `qdc\autoexec.cfg` starting with `set`,
for example `set qdc_enemy_damage 0.7`.

| Setting | Default | What it changes |
|---|---|---|
| `qdc_enemy_damage` | 1 | How hard everything hits you (0.7 = easier, 1.5 = brutal) |
| `qdc_enemy_health` | 1 | Monster health (set it before entering a level) |
| `qdc_enemy_speed` | 1 | Monster walking speed |
| `qdc_max_shooters` | 2 | How many monsters may shoot at one player at the same moment |
| `qdc_lives` | 3 | Lives per level |
| `qdc_boss_health` | 6500 | Boss health |
| `qdc_movespeed` | 115 | Your walking speed before class and items |
| `qdc_swing_time` / `qdc_heavy_time` | 0.55 / 0.8 | Seconds per normal / heavy attack |
| `qdc_regen` | 1 | Health regained per second out of combat |
| `qdc_cam_pitch` / `qdc_cam_dist` | 50 / 800 | Camera angle and distance (also on the settings screen) |
| `qdc_hitstop` / `qdc_hitstop_heavy` | 0.06 / 0.14 | Freeze on hit, in seconds |
| `qdc_gib_overkill` / `qdc_gib_count` | 30 / 12 | How easily bodies burst, and into how many pieces |

**For testing**, type these in the console: `impulse 21` to `impulse 24` jump to
levels 1 to 4 (`impulse 20` is the village), `impulse 12` drops a random item,
`impulse 13`, `14` and
`15` give a grenade launcher, nailgun or rocket launcher with ammo (if that slot is empty), `impulse 101` to `impulse 112`
spawn one of each monster.

## Co-op

1. The host double-clicks `Host co-op.bat`.
2. Friends double-click `Join co-op.bat` and type the host's address, like `203.0.113.5:27500`.
   - Same house: use the host's local address (run `ipconfig` and look for IPv4 Address).
   - Over the internet: the host forwards **UDP port 27500** on their router to their PC and
     shares their public IP. Or everyone installs a free virtual LAN like Tailscale and uses
     the host's Tailscale address, which needs no router changes.
3. Every player needs their own `C:\QDC` set up the same way, including their own `id1`.
   The game code is sent to joining players automatically.

## Changing the code

The game is written in QuakeC, Quake's own scripting language.

- `src\ssqc\` runs on the host:
  - `defs.qc`: the main tuning numbers. Start here.
  - `classes.qc`, `player.qc`: the classes and their attacks.
  - `items.qc`: items, bonuses, drops and the inventory.
  - `monsters.qc`, `boss.qc`: every monster's numbers and behaviour.
  - `missiles.qc`: bolts, grenades, rockets, lightning, explosions.
  - `props.qc`: crates, barrels, cracked walls, doors, switches, keys.
  - `campaign.qc`: moving between levels, lives, checkpoints, exits.
  - `traps.qc`, `village.qc`, `combat.qc`, `gore.qc`: what they say.
- `src\csqc\` runs on each player's PC: `camera.qc`, `input.qc`, `hud.qc`,
  `inventory.qc`, `minimap.qc`, `settings.qc`, `ents.qc` (loot on the floor).

To rebuild after an edit:

1. Download the Windows 64-bit FTEQCC zip from <https://www.fteqcc.org> and put
   `fteqcc64.exe` from it into `C:\QDC`.
2. Double-click `Build code.bat`. It prints `Build OK` or the file and line of the error.
3. Start the game again.

## Maps and art

- `tools\make_levels.py` describes the village and all four levels tile by tile:
  rooms, doors, monsters, crates. It also checks that each level can be finished.
  `tools/build_map.sh` compiles them (needs Python and
  [ericw-tools](https://github.com/ericwa/ericw-tools)). The `.map` files open in
  [TrenchBroom](https://trenchbroom.github.io) too.
- `tools\make_art.py` draws all the pixel art (needs Python with Pillow and numpy).
- Textures come from LibreQuake (BSD licence, see
  `maps\LICENSE-LibreQuake-textures.txt`). The repository contains no files from
  id Software's Quake data; monsters and sounds come from your own copy.

## Notes and known limits

- The wall cut-away slices walls and pillars open near the camera, so you see
  their black insides.
- There is no save game yet: a campaign is one sitting. `impulse 21` to `24`
  get you back to a level, but without your gear.

## Licence and credits

QDC's own code and art (`src\`, `tools\`, `qdc\`) are MIT licensed, see `LICENSE`.
`src\shared\fteextensions.qc` is generated by the FTE engine.
The destructible scenery was inspired by
[Quake VR](https://github.com/vittorioromeo/quakevr). That mod is GPL licensed, so
none of its code is used here; ours is written from scratch.
