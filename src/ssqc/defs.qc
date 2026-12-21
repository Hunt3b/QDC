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

// Player
var float autocvar_qdc_player_health = 150;

// The cleaver: normal swings (hits 1 and 2 of the combo)
var float autocvar_qdc_swing_damage = 34;      // average damage of a normal hit
var float autocvar_qdc_swing_reach = 84;       // how far a swing reaches
var float autocvar_qdc_swing_time = 0.42;      // seconds per normal swing
var float autocvar_qdc_swing_knockback = 260;

// The cleaver: heavy swing (hit 3 of the combo)
var float autocvar_qdc_heavy_damage = 95;
var float autocvar_qdc_heavy_reach = 100;
var float autocvar_qdc_heavy_time = 0.6;
var float autocvar_qdc_heavy_knockback = 620;

var float autocvar_qdc_crit_chance = 0.15;     // chance a hit does 1.75x damage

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
var float autocvar_qdc_enemy_speed = 19;       // units per tenth of a second (player is about 28)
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
