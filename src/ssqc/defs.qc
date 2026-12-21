// defs.qc
// Fields, constants and tuning knobs for the server game.
//
// Every "autocvar_" below is a console variable you can change while the
// game runs. Open the console with the ~ key and type, for example:
//     qdc_enemy_health 120
// Values reset when you quit unless you put them in qdc/autoexec.cfg.

// ---------------------------------------------------------------------------
// Tuning knobs (console variables)
// ---------------------------------------------------------------------------

// Movement: base walking speed in units per second (each class scales it)
var float autocvar_qdc_movespeed = 140;

// Swings. Damage and reach come from your weapon and class (see items.qc and
// classes.qc). These scale the timing and knockback for everyone.
var float autocvar_qdc_swing_time = 0.42;      // seconds per normal swing, before class and weapon speed
var float autocvar_qdc_heavy_time = 0.6;       // seconds per heavy swing (3rd of the combo)
var float autocvar_qdc_heavy_mult = 2.8;       // heavy swing damage = normal damage x this
var float autocvar_qdc_swing_knockback = 260;
var float autocvar_qdc_heavy_knockback = 620;

var float autocvar_qdc_crit_chance = 0.10;     // base chance a hit does 1.75x damage (items/classes add to it)

// Hit stop: how long (seconds) everyone in a hit freezes
var float autocvar_qdc_hitstop = 0.06;
var float autocvar_qdc_hitstop_heavy = 0.14;

// Gore
var float autocvar_qdc_gib_overkill = 30;      // damage past zero health that turns a body into gibs
var float autocvar_qdc_gib_count = 12;         // gibs per explosion
var float autocvar_qdc_gib_scale = 1.35;        // size of gibs (1 = vanilla Quake)
var float autocvar_qdc_gib_time = 60;          // seconds before gibs fade away
var float autocvar_qdc_corpse_health = 30;     // hit a corpse this hard and it bursts too

// Enemies
var float autocvar_qdc_enemies = 4;            // how many enemies the room keeps alive
var float autocvar_qdc_enemy_health = 80;
var float autocvar_qdc_enemy_damage = 9;
var float autocvar_qdc_enemy_speed = 11;       // units per tenth of a second (players are about 14)
var float autocvar_qdc_respawn_delay = 2.5;

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

#define TRUE 1
#define FALSE 0

#define DEAD_NO 0
#define DEAD_DYING 1
#define DEAD_DEAD 2

#define DAMAGE_NO 0
#define DAMAGE_YES 1
#define DAMAGE_AIM 2

#define CHAN_AUTO 0
#define CHAN_WEAPON 1
#define CHAN_VOICE 2
#define CHAN_ITEM 3
#define CHAN_BODY 4

#define ATTN_NONE 0
#define ATTN_NORM 1
#define ATTN_IDLE 2
#define ATTN_STATIC 3

#define VEC_HULL_MIN '-16 -16 -24'
#define VEC_HULL_MAX '16 16 32'

// ---------------------------------------------------------------------------
// Entity fields
// ---------------------------------------------------------------------------

// Filled in by the engine from the client's cursor every input packet.
// The client puts the world point under the mouse in cursor_trace_endpos and
// the enemy it has locked on to in cursor_trace_ent.
.vector cursor_trace_endpos;
.entity cursor_trace_ent;

// Callbacks for damage and death
.void(entity attacker, float damage) th_pain;
.void(entity attacker, float overkill, float heavy) th_die;

// Hit stop and hit flash
.float hitstop_until;        // entity is frozen until this time
.vector hitstop_vel;         // knockback waiting to be applied when the freeze ends
.float flash_until;          // white flash on the struck entity ends at this time
.vector qdc_tint;            // normal colour tint (players get one per class)

// Player swing state
.float attack_finished;      // can't start a new swing before this
.float swing_start;          // when the current swing began
.float swing_frametime;      // seconds per animation frame of the current swing
.float swing_baseframe;      // first animation frame of the current swing
.float swing_hit_time;       // when the current swing deals its damage (0 = already done)
.float swing_heavy;          // is the current swing the heavy combo finisher
.vector swing_dir;           // flat direction the current swing faces
.float last_swing;           // time the last swing started (for the combo timer)
.float combo;                // how many swings of the combo have been done

// Player stats networked to the client (must be floats)
.float qdc_hover;
.float qdc_lockdead;
.float qdc_hitcount;
.float qdc_hitpow;
.float qdc_combo;
.float qdc_kills;
.float qdc_alive;

.float respawn_time;         // dead player comes back at this time
.float pain_finished;        // no new pain reaction before this
.float attack_state;         // enemy: has the current attack hit yet
.float anim_end;             // enemy: frame where the current animation ends
.float anim_next;            // enemy: helper for animations

// Gibs
.float splat_time;

// Globals
float enemies_alive;
float next_spawn_check;

// ---------------------------------------------------------------------------
// Round 2: classes, loot, traps, village
// ---------------------------------------------------------------------------

#define CLASS_NONE 0
#define CLASS_WARDEN 1
#define CLASS_HEXBLADE 2
#define CLASS_VOIDCALLER 3
#define CLASS_STALKER 4

.float qdc_class;            // which class this player picked (0 = not yet)
.float in_dungeon;           // TRUE once the player went through the portal

// Final player stats, worked out from class + equipped items (Player_RecalcStats)
.float st_dmg;               // average damage of a normal swing
.float st_swingtime;         // seconds per normal swing
.float st_reach;             // swing reach
.float st_armor;             // flat damage taken off every hit
.float st_leech;             // percent of damage dealt returned as health
.float st_crit;              // crit chance, 0..1
.float st_move;              // walking speed

// More stats networked to the client
.float qdc_movespeed;
.float qdc_gold;
.float qdc_potions;
.float qdc_maxhp;
.float qdc_classstat;
.float qdc_invillage;

.float potion_time;          // can't drink again before this

// Items (both on the ground and in inventories)
.float it_base;              // which base item (ITEM_*)
.float it_rarity;            // RARITY_*
.float it_kind;              // SLOT_* type it can be equipped in
.float it_w, it_h;           // size in the inventory grid
.float it_gx, it_gy;         // position in the grid
.float it_equip;             // equipped in this slot (0 = in the grid)
.float it_dmg;               // weapon damage
.float it_spd;               // weapon speed, percent
.float it_reach;             // weapon reach
.float af_dmg, af_spd, af_hp, af_armor, af_leech, af_move, af_crit;   // affix bonuses
.string it_desc;             // tooltip lines, separated by newlines
.float loot_kind;            // on the ground: LOOT_ITEM, LOOT_GOLD, LOOT_POTION
.float loot_amount;          // gold amount

#define LOOT_ITEM 1
#define LOOT_GOLD 2
#define LOOT_POTION 3

#define RARITY_COMMON 0
#define RARITY_ENCHANTED 1
#define RARITY_ACCURSED 2

#define SLOT_WEAPON 1
#define SLOT_HEAD 2
#define SLOT_CHEST 3
#define SLOT_HANDS 4
#define SLOT_FEET 5
#define SLOT_RING 6      // equips into slot 6 or 7
#define SLOT_RING2 7
#define SLOT_AMULET 8

#define INV_W 10
#define INV_H 4

// Map entities with custom keys
.vector qdc_pos;             // portal destination / blade position
.float qdc_zone;             // portal: 1 = leads into the dungeon, 0 = back to the village
.vector qdc_size;            // spike trap: width and depth
.float trap_hurt_time;       // a trap can't hit the same thing again before this
.float trap_state;
.float speed;                // blade trap: degrees per second
