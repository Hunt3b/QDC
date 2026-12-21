# QDC: Quake Dungeon Crawler (phase 1 prototype, round 2)

An overhead, Diablo-style co-op dungeon crawler built on the FTEQW Quake engine.

Phase 1 is a small test: a village, one crypt room and one enemy type. The
point is to find out whether the game *feels* right before building anything bigger.

**New in round 2:**

- **A village to start in.** Pick your class there, then walk through the portal at the north end into the crypt. A portal in the crypt's south-west corner takes you back.
- **Four classes** that look and play differently (see below). Each swings at its own speed.
- **Loot and an inventory.** Enemies drop gold, healing potions and gear. Gear comes in three tiers and goes in a grid pack with equipment slots.
- **Jumping** (Space) and **traps**: spike floors and spinning blades. Both can be jumped, and both hurt enemies too.
- Walking speed halved (enemies slowed to match), and the camera pulled back 50%.

**From round 1:**

- **Fixed overhead camera** that follows you and never rotates (like Diablo 2).
- **Wall cut-away**: walls and pillars between the camera and you are sliced off, so you are never hidden.
- **Click to move, click to attack**: click an enemy to walk up and swing, hold the button to keep swinging. The cursor snaps to the nearest enemy, so clicks in a crowd land where you meant.
- **A 3-hit combo** with every weapon: two quick arcs, then a slow heavy chop. Every swing hits everything in its arc.
- **One enemy**, a grave knight (Quake's knight model) that rushes you and winds up a sword swing you can read from above.
- **Big gibs**: overkill decides how a body breaks. Heavy hits burst bodies into oversized gibs you can kick around; light kills leave corpses you can hack apart.
- **Hit stop**: attacker and target freeze for a split second on every hit, with screen shake and a white flash on the struck enemy.
- **Online co-op from day one**: up to 4 players using Quake's normal client/server networking.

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
    qdc\                 <- the game code and map (already built)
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
| Left click on an enemy | Walk up to it and swing (hold to keep swinging) |
| Shift + left click | Swing where you stand, toward the cursor |
| Left click on a loot label | Walk over and pick it up (walking over loot picks it up too) |
| Space | Jump |
| I or Tab | Open or close the inventory |
| 1 or Q | Drink a healing potion (in the village, 1 to 4 pick a class instead) |
| W A S D | Walk directly (optional) |
| F1 | Spawn a pack of six enemies |
| F3 | Spawn one enemy right in front of you |
| F4 | Drop a random item at your feet (for testing) |
| R | Restart (respawn) |
| F2 | Hide or show the help text |
| ~ | Open the console |

In the inventory: left click an item to equip it (or take it off), right click
to drop it on the floor. Hover over an item to see its stats.

Every third swing in a row is the heavy chop: the third pip at the bottom
lights up and says HEAVY READY. Wait more than a second between swings and the
combo resets.

## Classes

Pick one in the village: click its card, press 1 to 4, or step onto its shrine.
You can change class as often as you like while you're in the village.

| Class | Looks | Starts with | Swing speed | Damage | Health | Extra |
|---|---|---|---|---|---|---|
| Warden | Steel blue, bigger | War Axe | Slowest (x1.3 time) | x1.3 | 200 | 3 armour, slightly slower walk |
| Hexblade | Blood red, red glow | Longsword | Quick (x0.9 time) | x1.05 | 150 | Heals 6% of damage dealt |
| Voidcaller | Purple, blue glow | Rune Staff | Slow (x1.15 time) | x0.9 | 110 | +12 reach |
| Stalker | Green, smaller | Twin Daggers | Fastest (x0.7 time) | x0.75 | 120 | +15% crit, faster walk |

The weapon changes speed too: daggers are 30% faster, a war axe 15% slower.
The Voidcaller's spells and the Stalker's bow come in a later phase; for now
everyone fights in melee.

## Loot

Enemies drop gold (55% chance), healing potions (15%) and gear (30%).
Gear comes in three tiers, shown by the colour of its label:

- **Common** (white): just the base item.
- **Enchanted** (blue): one or two bonuses, like *Cruel* (+damage) or *of the Fox* (+move speed).
- **Accursed** (purple): three or four strong bonuses, and one curse (less health, speed or armour).

There are six weapons (Cleaver, Longsword, War Axe, Mace, Rune Staff, Twin
Daggers), four armour pieces (helm, hauberk, gauntlets, greaves), rings and
amulets. Items take up space in the 10 x 4 pack depending on their size.
You can carry up to 6 potions; each heals 60. Dying costs 10% of your gold.

## Traps

- **Spike floors** (metal grates): they click and puff dust, then spikes shoot up.
  Step off or jump when you see the dust.
- **Spinning blades**: a bright blade sweeping low over the floor. Jump over it or time your run.

Traps hurt enemies too, so lure them across.

## Tuning the feel (no coding needed)

Press `~` to open the console and type a setting name and value, for example
`qdc_hitstop_heavy 0.2`. Changes apply right away. To keep them, put the same
lines in a new file `qdc\autoexec.cfg`, each starting with `set`
(for example `set qdc_cam_pitch 70`).

| Setting | Default | What it changes |
|---|---|---|
| `qdc_cam_pitch` | 62 | Camera angle in degrees (90 = straight down) |
| `qdc_cam_dist` | 780 | Camera distance (bigger = see more, everything smaller) |
| `qdc_cam_fov` | 46 | Field of view (smaller = flatter look) |
| `qdc_cam_cut` | 120 | Wall cut-away distance in front of you (smaller cuts more) |
| `qdc_shake` | 1 | Screen shake strength (0 = off) |
| `qdc_movespeed` | 140 | Walking speed before class and items (round 1 was 280) |
| `qdc_swing_time` / `qdc_heavy_time` | 0.42 / 0.6 | Seconds per normal / heavy swing, before class and weapon speed |
| `qdc_heavy_mult` | 2.8 | Heavy chop damage = normal damage x this |
| `qdc_swing_knockback` / `qdc_heavy_knockback` | 260 / 620 | How far hits push enemies |
| `qdc_hitstop` / `qdc_hitstop_heavy` | 0.06 / 0.14 | Hit stop freeze, in seconds |
| `qdc_crit_chance` | 0.10 | Base chance of a 1.75x critical hit (classes and items add to it) |
| `qdc_gib_overkill` | 30 | Overkill damage needed to burst a body (lower = more gibs) |
| `qdc_gib_count` / `qdc_gib_scale` | 12 / 1.35 | Gibs per burst / gib size |
| `qdc_gib_time` | 60 | Seconds before gibs disappear |
| `qdc_enemies` | 4 | Enemies the room keeps alive |
| `qdc_enemy_health` / `qdc_enemy_damage` / `qdc_enemy_speed` | 80 / 9 / 11 | Enemy toughness, hit strength, speed |
| `qdc_regen` | 4 | Health regained per second out of combat |
| `qdc_spike_damage` / `qdc_blade_damage` | 28 / 32 | Trap damage |

Weapon damage and reach, class numbers and loot drop chances are in the code:
`src\ssqc\items.qc` and `src\ssqc\classes.qc`.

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

- `src\ssqc\` runs on the server (or host): combat, enemies, gibs, spawning.
  - `defs.qc`: the main tuning numbers. Start here.
  - `classes.qc`: the four classes: their stats and how they look.
  - `items.qc`: items, affixes, loot drops and the inventory.
  - `traps.qc`: spike floors and spinning blades.
  - `village.qc`: class shrines and portals.
  - `player.qc`: the combo, swinging and getting hurt.
  - `enemy.qc`: the grave knight's behaviour and the enemy spawner.
  - `combat.qc`, `gore.qc`: damage, hit stop, knockback, gibs, corpses.
- `src\csqc\` runs on each player's PC: the camera, mouse controls and HUD.
  - `camera.qc`: the overhead camera and wall cut-away.
  - `input.qc`: click-to-move and click-to-attack.
  - `hud.qc`: health bar, combo pips, target rings and the class cards.
  - `inventory.qc`: the inventory screen.
  - `ents.qc`: loot on the floor, its labels, and the shrine statues.
- `src\shared\qdc_shared.qh`: numbers both sides must agree on.

To rebuild after an edit:

1. Download the Windows 64-bit FTEQCC zip from <https://www.fteqcc.org> and put
   `fteqcc64.exe` from it into `C:\QDC`.
2. Double-click `Build code.bat`. It prints `Build OK` or the file and line of the error.
3. Start the game again.

## The map

`maps\qdc_arena.map` holds both the village and the crypt. It is generated by
`tools\make_map.py` and can also be opened
in [TrenchBroom](https://trenchbroom.github.io). The built map is in `qdc\maps\`.
Its textures come from LibreQuake (BSD licence, see `maps\LICENSE-LibreQuake-textures.txt`),
so the repository contains no files from id Software's Quake data.

To rebuild the map you need the [ericw-tools](https://github.com/ericwa/ericw-tools)
compilers (`qbsp`, `vis`, `light`); `tools/build_map.sh` shows the steps.

## Notes and known limits

- The wall cut-away slices through walls and pillars, so you see their hollow
  black insides where they're cut. Good enough to test the camera; a nicer
  fade can come later.
- Gibs and blood are sent over the network. With big hordes online they will
  need to move to the client side, as the design doc says.
- `qdc_debug 1` prints the cursor and target the server sees, for debugging clicks.

## Licence

QDC's own code (everything in `src\`, `tools\` and `qdc\`) is MIT licensed, see `LICENSE`.
`src\shared\fteextensions.qc` is the API definition file generated by the FTE engine.
