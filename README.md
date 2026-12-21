# QDC: Quake Dungeon Crawler (phase 1 prototype)

An overhead, Diablo-style co-op dungeon crawler built on the FTEQW Quake engine.

Phase 1 is one small room, one weapon and one enemy. The point is to find out
whether the combat *feels* right before building anything bigger:

- **Fixed overhead camera** that follows you and never rotates (like Diablo 2).
- **Wall cut-away**: walls and pillars between the camera and you are sliced off, so you are never hidden.
- **Click to move, click to attack**: click an enemy to walk up and swing, hold the button to keep swinging. The cursor snaps to the nearest enemy, so clicks in a crowd land where you meant.
- **One weapon, a cleaver** with a 3-hit combo: two quick arcs, then a slow heavy chop. Every swing hits everything in its arc.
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
| Shift + left click, or Space | Swing where you stand, toward the cursor |
| W A S D | Walk directly (optional) |
| F1 | Spawn a pack of six enemies |
| F3 | Spawn one enemy right in front of you |
| R | Restart (respawn) |
| F2 | Hide or show the help text |
| ~ | Open the console |

Every third swing in a row is the heavy chop: the third pip at the bottom
lights up and says HEAVY READY. Wait more than a second between swings and the
combo resets.

## Tuning the feel (no coding needed)

Press `~` to open the console and type a setting name and value, for example
`qdc_hitstop_heavy 0.2`. Changes apply right away. To keep them, put the same
lines in a new file `qdc\autoexec.cfg`, each starting with `set`
(for example `set qdc_cam_pitch 70`).

| Setting | Default | What it changes |
|---|---|---|
| `qdc_cam_pitch` | 62 | Camera angle in degrees (90 = straight down) |
| `qdc_cam_dist` | 520 | Camera distance (bigger = see more, everything smaller) |
| `qdc_cam_fov` | 46 | Field of view (smaller = flatter look) |
| `qdc_cam_cut` | 120 | Wall cut-away distance in front of you (smaller cuts more) |
| `qdc_shake` | 1 | Screen shake strength (0 = off) |
| `qdc_swing_damage` / `qdc_heavy_damage` | 34 / 95 | Damage of normal / heavy swings |
| `qdc_swing_time` / `qdc_heavy_time` | 0.42 / 0.6 | Seconds per normal / heavy swing |
| `qdc_swing_reach` / `qdc_heavy_reach` | 84 / 100 | Reach of normal / heavy swings |
| `qdc_swing_knockback` / `qdc_heavy_knockback` | 260 / 620 | How far hits push enemies |
| `qdc_hitstop` / `qdc_hitstop_heavy` | 0.06 / 0.14 | Hit stop freeze, in seconds |
| `qdc_crit_chance` | 0.15 | Chance of a 1.75x critical hit |
| `qdc_gib_overkill` | 30 | Overkill damage needed to burst a body (lower = more gibs) |
| `qdc_gib_count` / `qdc_gib_scale` | 12 / 1.35 | Gibs per burst / gib size |
| `qdc_gib_time` | 60 | Seconds before gibs disappear |
| `qdc_enemies` | 4 | Enemies the room keeps alive |
| `qdc_enemy_health` / `qdc_enemy_damage` / `qdc_enemy_speed` | 80 / 9 / 19 | Enemy toughness, hit strength, speed |
| `qdc_player_health` / `qdc_regen` | 150 / 4 | Your health, and health regained per second out of combat |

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
  - `defs.qc`: all the tuning numbers. Start here.
  - `player.qc`: the cleaver, combo, swinging and getting hurt.
  - `enemy.qc`: the grave knight's behaviour and the enemy spawner.
  - `combat.qc`, `gore.qc`: damage, hit stop, knockback, gibs, corpses.
- `src\csqc\` runs on each player's PC: the camera, mouse controls and HUD.
  - `camera.qc`: the overhead camera and wall cut-away.
  - `input.qc`: click-to-move and click-to-attack.
  - `hud.qc`: health bar, combo pips and target rings.
- `src\shared\qdc_shared.qh`: numbers both sides must agree on.

To rebuild after an edit:

1. Download the Windows 64-bit FTEQCC zip from <https://www.fteqcc.org> and put
   `fteqcc64.exe` from it into `C:\QDC`.
2. Double-click `Build code.bat`. It prints `Build OK` or the file and line of the error.
3. Start the game again.

## The test room

`maps\qdc_arena.map` is generated by `tools\make_arena.py` and can also be opened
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
