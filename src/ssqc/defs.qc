// defs.qc
// Fields, constants and tuning knobs for the server game.
//
// Every "autocvar_" below is a console variable you can change while the
// game runs. Open the console with the ~ key and type, for example:
//     qdc_enemy_health 1.5
// Values reset when you quit unless you put them in qdc/autoexec.cfg.

// ---------------------------------------------------------------------------
// Tuning knobs (console variables)
// ---------------------------------------------------------------------------

// Movement: base walking speed in units per second (each class scales it)
var float autocvar_qdc_movespeed = 115;

// Swings. Damage and reach come from your weapon and class (see items.qc and
// classes.qc). These scale the timing and knockback for everyone.
var float autocvar_qdc_swing_time = 0.55;      // seconds per normal swing, before class and weapon speed
var float autocvar_qdc_heavy_time = 0.8;       // seconds per heavy swing (3rd of the combo)
var float autocvar_qdc_heavy_mult = 2.8;       // heavy swing damage = normal damage x this
var float autocvar_qdc_swing_knockback = 260;
var float autocvar_qdc_heavy_knockback = 620;

var float autocvar_qdc_crit_chance = 0.10;     // base chance a hit does 1.75x damage (items/classes add to it)

// Hit stop: how long (seconds) everyone in a hit freezes
var float autocvar_qdc_hitstop = 0.06;
var float autocvar_qdc_hitstop_heavy = 0.14;

// Gore
var float autocvar_qdc_gib_overkill = 30;      // damage past zero health that turns a body into gibs
var float autocvar_qdc_gib_count = 6;          // gibs per explosion
var float autocvar_qdc_gib_scale = 1.0;         // size of gibs
var float autocvar_qdc_gib_time = 14;          // seconds before gibs fade away
var float autocvar_qdc_corpse_health = 30;     // hit a corpse this hard and it bursts too

// Difficulty. 1 is the intended challenge; 0.7 is relaxed, 1.5 is brutal.
var float autocvar_qdc_enemy_health = 1;       // multiplies every monster's health
var float autocvar_qdc_enemy_damage = 1;       // multiplies all damage monsters do
var float autocvar_qdc_enemy_speed = 1;        // multiplies monster walking speed
var float autocvar_qdc_lives = 3;              // team lives per level; run out and the level restarts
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
.vector cursor_trace_start;      // where their camera is
.entity cursor_trace_ent;
.float first_person;         // they look through the hero's eyes (button 8, see csqc/input.qc)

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
.float found_face;           // keep facing the found weapon's target until this time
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

.float death_time;           // when this player died
.float respawn_time;         // dead player comes back at this time
.float pain_finished;        // no new pain reaction before this

// Gibs
.float splat_time;

// Globals
float enemies_alive;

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
.float sheet_open, sheet_next;       // looking at the character screen, and when it was last told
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
.float it_ipow, it_rmul;     // how good its rolls could have been (0 = it wasn't rolled)
.float loot_kind;            // on the ground: LOOT_ITEM, LOOT_GOLD, LOOT_POTION
.float loot_amount;          // gold amount

#define LOOT_ITEM 1
#define LOOT_GOLD 2
#define LOOT_POTION 3

#define RARITY_COMMON 0
#define RARITY_ENCHANTED 1
#define RARITY_ACCURSED 2
#define RARITY_LEGENDARY 3
#define RARITY_SET 4          // part of something (sets.qc)
#define RARITY_EPIC 5         // part of something nobody finds all of in a hurry

// Runes (runes.qc)
.float it_rune, st_rune;      // which one is in it; all that a hero wears, 1 bit each
#define RUNE_ISA 1
#define RUNE_THURS 2
#define RUNE_HAGAL 3
#define RUNE_TYR 4
#define RUNE_ALGIZ 5
#define RUNE_FEHU 6
#define RUNE_UR 7
#define RUNE_BIT(r) pow(2, r)
float rune_busy;              // what is being dealt is a rune's doing: it sets off no other
.float fort_until, owed, owed_rate;
void Boom_Rune(vector o, entity by, float dmg, float r, float delay);
float Rune_Strikes(entity e, entity p, float damage, float heavy);
float Rune_Takes(entity p, entity by, float damage);
void Rune_Heavy(entity p, vector dir);
void Rune_Frame();
void Rune_Kill(entity p);
void Rune_May(vector o, float rank);
string Rune_Name(float r);
string Rune_Text(float r);
void Epic_Drop(vector o, float chance);
float Epic_Here();
entity Rune_Create(float base, float rarity);
float Rune_Base();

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
.float hd_open;              // the door of a house (homes.qc)
.float qdc_wide, qdc_lock;                  // (homes.qc)
.float trap_state;
.float speed;                // blade trap: degrees per second

// ---------------------------------------------------------------------------
// Round 3: ranged classes, found weapons, monsters, campaign
// ---------------------------------------------------------------------------

#define SLOT_GEM 10          // gems never go in a slot of their own, only into sockets
#define SLOT_FOUND 9         // grenade launcher, nailgun, rocket launcher (right click)

#define LOOT_ROCKETS 4
#define LOOT_NAILS 5
#define LOOT_PAGE 6           // a runeword, written down (forge.qc)

// How a class attacks
#define STYLE_MELEE 0
#define STYLE_BOLT 1         // Stalker: iron quarrels
#define STYLE_STORM 2        // Voidcaller: shambler lightning

.float st_explode;           // every third attack explodes for this much
.float st_chain;             // extra lightning jumps
.float st_split;             // extra bolts per shot
.float af_explode, af_chain, af_split;   // the same, on items

.float fire2;                // right mouse button held
.float found_time;           // found weapon ready again at this time

// More stats networked to the client
.float qdc_rockets, qdc_nails, qdc_found, qdc_range, qdc_keystat, qdc_lifestat;
.float qdc_secretstat, qdc_secretmaxstat, qdc_bossstat, qdc_dreadstat, qdc_bardstat, qdc_bardsince, qdc_lockrad, qdc_hoveropen, qdc_levelstat, qdc_rangedstat;

// Things you can click to attack: monsters, crates, barrels
.float clickable;

// Campaign state shared by the whole team
float place_num;             // which map this is (PLACE_*)
float level_num;             // the same for random levels; 0 in the open and in the towns
float level_deep;            // how far down that is, for everything that gets worse with depth
float came_from;             // the place the team was in before this one, -1 = none
float deeds;                 // DEED_*: what the team has done above ground
#define DEED_MARROW 1        // found the way to Marrowby
#define DEED_BELL 2          // killed the Bellwether
#define DEED_LAMPS 28        // 4, 8 and 16: see far.qc
#define DEED_KEEPER 32
#define DEED_FELL 64          // these five: see fell.qc
#define DEED_POST 128
#define DEED_MEWS 256
#define DEED_VAIL 512
#define DEED_HAGGARD 1024
#define DEED_COLD 2048        // through the Long Cold: rime.qc
#define DEED_FATHER 4096
#define DEED_UNDER 8192       // and up from below the castle: ash.qc
#define DEED_HALLS 16384
#define DEED_WYRM 32768
#define DEED_W 65536          // the three old runes (wcc.qc): held,
#define DEED_C1 131072
#define DEED_C2 262144
#define DEED_SETW 524288      // on their stands,
#define DEED_SETC1 1048576
#define DEED_SETC2 2097152
#define DEED_ANSWER 4194304   // and answered
#define DEED_ASK (DEED_W | DEED_C1 | DEED_C2 | DEED_SETW | DEED_SETC1 | DEED_SETC2 | DEED_ANSWER)
void Letter_Drop(vector o, float n);
void Save_Soon();
string Wcc_Sheet();
void Wcc_Precache();
string Wcc_Rumour(float k, float n);
float team_keys;             // 1 silver, 2 gold
float team_lives;
float secrets_found, secrets_total;
float monsters_total;
entity boss;                 // the boss, once awake
entity checkpoint;           // where players come back
float level_ending;          // someone reached the exit

// Set just before T_Damage by anything that explodes. Cracked walls only
// give way to explosions.
float dmg_explosive;

// Map keys used by the campaign entities
.string qdc_next;
.float qdc_group;            // monsters: which fight they belong to; doors: opens when that fight is won
.float qdc_key;              // doors and keys: 1 silver, 2 gold
.float qdc_mon;              // which monster (MON_*)
.float qdc_elite;            // 1 = bigger, tougher, better loot
.float qdc_item;             // item pickups: base item
.float qdc_kind;             // breakables: 0 crate, 1 barrel, 2 cracked wall, 3 urn
.float qu_tag;               // part of somebody's job, or of something that happens (quests.qc, events.qc)
.float height;
.void(entity activator) used;
.vector safe_org;            // players: last solid ground (hazard pits put you back here)
.float safe_time;
.float protect_until;        // players: can't be hurt before this (just respawned)

.float walk_at;       // when this hero last walked on their own feet
.float slip_panel;           // not a chest at all: what turns the slipgate on (classic.qc)
.float qdc_solidprop;        // a thing, not a creature: no blood or knockback
.float m_heavybody;          // knockback multiplier for big monsters (0 = normal)
.float count;
.string save_id;                 // which hero this is
.string hero_name;
.float qdc_drinkstat, qdc_drunkstat, qdc_tavernstat;
void Slip_Said(entity p, float n);           // classic.qc
void Slip_Word(entity p, string s);
void Slip_Test(entity p, float n);
float Tavern_In(vector o);                   // tavern.qc
float Tavern_Kind(float k);
#define FOLK_HOME 60           // and up: those who live in the houses (homes.qc)
float Home_Kind(float k);
float Tavern_Forbids(entity p);
void Tavern_Punch();
void Tavern_PunchLands();
string Tavern_Name(float k);
string Tavern_Line(float k, float n);
string Tavern_Archer(float n);
string Tavern_Deals(entity p, entity f);
void Tavern_Deal(entity p, entity f, float i);
void Tavern_Frame();
void Tavern_Soon();
float Drink_Hits(entity p);
float Drink_Takes(entity p);
float Drink_Haste(entity p);
float Drink_Move(entity p);
vector Drink_Aim(entity p, vector d);
void Drink_Frame(entity p);
void Drinks_Keep();
.float dr_kind;
.float tv_punch;
.float qdc_talk, qdc_asking, talk_seen;      // whom you could ask something, and whether you are (town.qc)


// ---------------------------------------------------------------------------
// Round 4: elements, sockets, legendaries, named monsters, vendors
// ---------------------------------------------------------------------------

// Set these just before T_Damage (Hit_Elements in effects.qc) and clear them
// after: whatever is hit catches the effect.
float hit_fire, hit_cold, hit_pois;
// What the whole of the next blow is made of, for whoever resists that (combat.qc)
#define RES_FIRE 1
#define RES_COLD 2
#define RES_POIS 3
#define RES_STORM 4
#define RES_MAX 75           // percent, however much you wear
float hit_kind;
.float mi_kind;              // the same, on something that hurts later
.float st_rfire, st_rcold, st_rpois, st_rstorm;
float hit_heavy;             // a heavy blow: cold freezes solid
float dmg_dot;               // this damage is a burn or poison ticking, not a blow

.float fx_burn, fx_burn_until, fx_pois, fx_pois_until, fx_cold_until, fx_frozen_until;
.entity fx_by;               // who set it on fire / poisoned it
.float mi_fire, mi_cold, mi_pois;    // elements a missile carries
.float mi_splash;            // its explosion damage (0 = doesn't explode)
.float mi_radius;            // explosion size
.float mi_home;              // turning speed of a homing missile

.float af_fire, af_cold, af_pois;    // on items
.float st_fire, st_cold, st_pois;    // totals on a player
.float it_curse;             // Accursed items: 1 health, 2 speed, 3 armour
.float it_sock;              // number of sockets
.float it_g1, it_g2, it_g3;  // what is in them: gem type x 10 + quality
.float it_leg;               // which legendary (LEG_*), 0 = not one
.float it_word;              // which runeword x 10 + how good its worst rune is (forge.qc), 0 = none
.float it_forge;             // how often a bonus was changed at a rune forge, + 100 if one was added
.float qdc_words;            // on a player: the runewords they know, 1 bit each
.float it_price;             // on a vendor's shelf

// Legendary powers, added together in st_leg
#define LP_CORPSE  1         // kills explode
#define LP_NOVA    2         // heavy attacks release a ring of frost
#define LP_ECHO    4         // attacks sometimes strike twice
#define LP_SKULLS  8         // heavy attacks loose homing skulls
#define LP_STORM   16        // lightning strikes enemies near you
#define LP_THORNS  32        // attackers burn
#define LP_FRENZY  64        // kills make you faster
#define LP_TRAIL   128       // you leave fire where you walk
#define LP_REVIVE  256       // cheat death
#define LP_PIERCE  512       // bolts fly through bodies
#define LP_TRIPLE  1024      // launchers fire three at once
#define LP_SKIN    2048      // grafts cost no health
#define LP_FLAY    4096      // parts you cut out are two grades better
// From here on they change a blow as it lands (Leg_Strikes asks for LP_GLASS or more)
#define LP_GLASS   8192      // you deal more and take more
#define LP_COIN    16384     // gold for your life
#define LP_SLAM    32768     // landing shakes the ground
#define LP_PATIENT 65536     // the longer you wait, the harder you hit
#define LP_STILL   131072    // near death, everything else stops
#define LP_REAP    262144    // the nearly dead die
#define LP_COUNT   524288    // the seventh blow
#define LP_QUIET   1048576   // lightning that finds you three times
#define LP_BITE    2097152   // every bolt in the same body goes deeper
#define LP_REFUND  4194304   // a shot that kills comes back
#define LP_GHOST   8388608   // the dead go after the living
#define GLASS_MORE 1.3
.float st_leg;
.float leg_ready;            // storm: next strike
.float leg_revive;           // cheat death works again at this time
.float leg_echo;             // the swing in progress is already an echo
.float trail_time;
.float frenzy, frenzy_until;

// Named monsters. Powers are added together in nm_mods.
#define NM_FIRE   1
#define NM_COLD   2
#define NM_POIS   4
#define NM_SWIFT  8
#define NM_SPLIT  16
#define NM_SUMMON 32
#define NM_BLINK  64
#define NM_STORM  128
#define NM_SOUL   256
#define NM_VAMP   512
#define NM_COUNT  10
.float qdc_named;            // map key: which named monster (0 = none, 99 = random)
.float qdc_lesser;           // a weak one that comes in numbers
.float nm_mods;
.entity nm_boss;             // minions: their leader
.float nm_next, nm_blink, nm_patch, nm_seen;
.string nm_title;            // "Pack Father: Burning, Summoner"

.float qdc_runs;             // times this hero has beaten the campaign
float run_num;               // the same for the team: monsters and loot scale with it
float party_size;            // players when the level started
.float qdc_tgthp, qdc_tgtrank, qdc_runstat;
.entity tgt_last;
.float tgt_time;

.entity pick_target;         // loot this player clicked on
.float pick_until;
.float pick_still;            // when they last came nearer to it
.float pick_near;             // and how near that was
.float full_time;             // last told that there is no room
.entity shop;                // vendor this player is trading with


// ---------------------------------------------------------------------------
// Round 5: random levels, strange attacks, riders
// ---------------------------------------------------------------------------
// Strange attacks, for monsters and for weapons (see powers.qc)
#define PW_TRIPLE   1      // three grenades at once
#define PW_CLUSTER  2      // a grenade that bursts into six more
#define PW_SPIRAL   3      // a turning spiral of nails
#define PW_RING     4      // a ring of fire with a gap to stand in
#define PW_METEOR   5      // rocks from above, marked on the floor
#define PW_SPIKES   6      // spikes tear along the floor: jump
#define PW_SKULLS   7      // three skulls that follow you
#define PW_FROST    8      // a ring of ice rolling outwards: jump
#define PW_PLAGUE   9      // a pot of poison that leaves pools
#define PW_WEB      10     // lightning strung between monsters
#define PW_SAW      11     // a saw blade that flies out and comes back
#define PW_VORTEX   12     // drags you in, then blows up
#define PW_MINES    13
#define PW_LASER    14     // a beam that sweeps the room
#define PW_CHARGE   15     // a leap that leaves fire behind
#define PW_BROOD    16     // throws eggs with smaller monsters in them
#define PW_POD      17     // the Vore's pods, two at a time
#define PW_THUNDER  18     // lightning walks towards you, bolt by bolt
#define PW_FAN      19     // fan after fan of fire
#define PW_SIEGE    20     // a volley of rockets
#define PW_COUNT    20
#define PW_HOMING   21     // launchers only: shots that steer
#define PW_BOUNCE   22     // launchers only: shots that bounce on and explode again

.float qdc_mutant;           // which strange attack it has (PW_* in powers.qc)
.float mut_next;             // ready again at this time
.float qdc_rider;            // while waiting to be placed: who rides it (MON_*)
.float qdc_riding;
.entity nm_mount, nm_rider;
.float mi_mod;               // a grenade or rocket with a twist (PW_*)
.float af_pow;               // on items: a power (PW_*)
.float af_graft;             // on items: every graft counts as this many grades better
.float af_rfire, af_rcold, af_rpois, af_rstorm, af_rall;   // resistances, %
.float af_stam, af_thorn, af_feast;   // stamina %, damage to attackers, health for a kill
.float it_flesh, it_fgrade;  // a weapon with somebody's part sewn into it (PT_*), and its grade
.float st_stam, st_thorn, st_feast, st_flesh, st_fleshpow, thorn_time;
.float gr_plus;              // grades that items add to every graft
.float st_pow, st_pow2;      // the power of a player's weapon, and of their other gear

// Think again in this many seconds. Brush models (doors, crates, switches)
// keep their own clock, which runs a little behind the world's.
void Think_In(float delay)
{
	self.nextthink = ((self.movetype == MOVETYPE_PUSH) ? self.ltime : time) + delay;
}

// ---------------------------------------------------------------------------
// Round 6: levels, skills, two weapons, the town
// ---------------------------------------------------------------------------
#define SLOT_BELT 12
#define SLOT_OFF 11          // the other hand: a second one-handed weapon

.float xp_base;              // monsters: experience for killing one
.float xp_done;
.float st_offdmg;            // damage of the weapon in the other hand (0 = none)
.float st_offbase;           // what that weapon is
.entity hero_view;            // tells the clients how to draw this hero (skills.qc)
.float cry_until, cry_dmg;   // heroes: War Cry; monsters: dreading one
.float stun_until;           // monsters: can't move

// Bosses (boss.qc, horrors.qc)
.entity hz_core;            // hit this and hz_core feels it
.float hz_kind;             // which boss
.float hz_hits, hz_hittime;
#define HZ_FURNACE 8

// ---------------------------------------------------------------------------
// Round 17: stamina, grafts, the nemesis
// ---------------------------------------------------------------------------
var float autocvar_qdc_stamina = 1;   // 0 = run for ever
.float stamina, stam_max;             // seconds of running left, and with full lungs
.float stam_rest;                     // begins to come back at this time
.float winded;                        // ran until nothing was left: walk until some is back
.float stam_look, stam_fight;         // is anything after them?

.float gr_k[4], gr_g[4];              // grafts: which part is in each place, and its grade
.string gr_who[4];                    // whose it was
.float gr_pack;                       // the same, packed for the clients (shared/grafts.qc)
.float gr_cell;                       // Enforcer's Cell: charged again at this time
.float carving, carve_t, carve_beat;
.float beast_until, beast_ready;
.float qdc_graftstat, qdc_gradestat, qdc_stamstat, qdc_carvestat, qdc_beaststat, qdc_beastcdstat;

string nem_did;              // what it did to whoever just died, for the message
.float nemesis;                       // this monster is the one (nemesis.qc)
.entity worn_view;                    // tells the clients what a monster wears

void Glory(vector org, float amount);         // gore.qc

// ---------------------------------------------------------------------------
// Round 22: skills that help instead of hurt (skills.qc)
// ---------------------------------------------------------------------------
.float oath_until, oath;     // Iron Oath: % less damage
.float oath_heal, oath_back; // and what else it does: % of health a second, damage to whoever strikes
.float haste_until, haste_kind;
.float haste_atk, haste_move;    // % faster
.float shroud_until;         // Grave Shroud: monsters can't see this hero
.float ambush;               // the blow that ends it: damage times this
.float mi_share;             // storms: how much of the hero's elements each strike carries

// ---------------------------------------------------------------------------
// Round 32: the country is dealt out afresh on every trip (shuffle.qc)
// ---------------------------------------------------------------------------
float shuffled, shuffle_count;
.float shuffle;              // what sort of thing this is
#define SHUFFLE_MONSTER 1
#define SHUFFLE_CHEST 2
#define SHUFFLE_OMEN 3
.float shuffle_n, shuffle_pack, shuffle_at;

// Sets of things that belong together (sets.qc)
#define SET_BARROW 1
#define SET_DROWNED 2
#define SET_BURNER 3
#define SET_SHEPHERD 4
#define SET_KEEPER 5
#define SET_HARNESS 6
#define SETS 6                // and the epic ones, which nobody sells
#define SET_PARTY 7
#define SET_HOUSE 8
#define SET_ACCOUNT 9
#define SETS_ALL 9
#define SET_PIECES 4

// Townsfolk (town.qc, marrow.qc, folk.qc)
#define FOLK_FARMER 1
#define FOLK_MAID 2
#define FOLK_MONK 3
#define FOLK_GUARD 4

// Random dungeons: delve.qc
float delve_on;              // in one now
float delve_from;            // the country it is under (PLACE_*)
float delve_floor, delve_floors;
float delve_mouth;           // which of the holes, -1: the mine, which is always there
float delve_mod;             // what is odd about it
float delve_go;              // the next change of map goes down one, or further down
string delve_name;
#define DELVE_CAME 100       // came_from, back up out of one: this and which it was
#define DELVE_PLAIN 0
#define DELVE_FULL 1         // more of everybody
#define DELVE_RICH 2
#define DELVE_OLD 3          // worse, and better
#define DELVE_NAMED 4        // somebody in every other room
#define DELVES 5

.float daze_until, daze_safe;       // heroes: stunned (stomp.qc)
.float dl_mouth, dl_floors, dl_mod; // a hole in the ground: which, how deep, what is odd (delve.qc)
.float hz_small;                    // the ones at the bottom of those (horrors.qc)
.float dk_split;                    // until when it is open
.float dk_plate;                    // a boss in armour: what part of a blow gets through (combat.qc)
