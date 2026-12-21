// world.qc
// Map setup: precaching, stats, and the entities the test map uses.

void main() {}

void worldspawn()
{
	// Models and sounds come from your own copy of Quake (id1/pak0.pak).
	precache_model("progs/player.mdl");
	precache_model("progs/h_player.mdl");
	precache_model("progs/knight.mdl");
	precache_model("progs/h_knight.mdl");
	precache_model("progs/gib1.mdl");
	precache_model("progs/gib2.mdl");
	precache_model("progs/gib3.mdl");

	precache_sound("weapons/ax1.wav");
	precache_sound("player/axhit1.wav");
	precache_sound("player/axhit2.wav");
	precache_sound("player/udeath.wav");
	precache_sound("player/pain1.wav");
	precache_sound("player/pain2.wav");
	precache_sound("player/pain3.wav");
	precache_sound("player/death1.wav");
	precache_sound("player/death2.wav");
	precache_sound("knight/sword1.wav");
	precache_sound("knight/sword2.wav");
	precache_sound("knight/khurt.wav");
	precache_sound("knight/kdeath.wav");
	precache_sound("knight/ksight.wav");
	precache_sound("knight/idle.wav");
	precache_sound("zombie/z_miss.wav");
	precache_sound("zombie/z_hit.wav");
	// The engine plays this when a knocked-back enemy lands.
	precache_sound("demon/dland2.wav");
	precache_sound("weapons/lock4.wav");
	precache_sound("weapons/tink1.wav");
	precache_sound("items/itembk2.wav");
	precache_sound("items/health1.wav");
	precache_sound("items/protect.wav");
	precache_sound("misc/r_tele1.wav");
	precache_model("progs/backpack.mdl");
	precache_model("progs/armor.mdl");
	precache_model("progs/lavaball.mdl");
	precache_model("progs/spike.mdl");

	// Per-player values the client code reads (see qdc_shared.qh).
	clientstat(STAT_QDC_HOVER, EV_FLOAT, qdc_hover);
	clientstat(STAT_QDC_LOCKDEAD, EV_FLOAT, qdc_lockdead);
	clientstat(STAT_QDC_HITCOUNT, EV_FLOAT, qdc_hitcount);
	clientstat(STAT_QDC_HITPOW, EV_FLOAT, qdc_hitpow);
	clientstat(STAT_QDC_COMBO, EV_FLOAT, qdc_combo);
	clientstat(STAT_QDC_KILLS, EV_FLOAT, qdc_kills);
	clientstat(STAT_QDC_ALIVE, EV_FLOAT, qdc_alive);
	clientstat(STAT_QDC_CLASS, EV_FLOAT, qdc_classstat);
	clientstat(STAT_QDC_MOVESPEED, EV_FLOAT, qdc_movespeed);
	clientstat(STAT_QDC_GOLD, EV_FLOAT, qdc_gold);
	clientstat(STAT_QDC_POTIONS, EV_FLOAT, qdc_potions);
	clientstat(STAT_QDC_MAXHP, EV_FLOAT, qdc_maxhp);
	clientstat(STAT_QDC_INVILLAGE, EV_FLOAT, qdc_invillage);

	// Lightstyle 0 is normal light. Others flicker for torches.
	lightstyle(0, "m");
	lightstyle(1, "mmnmmommommnonmmonqnmmo");
	lightstyle(2, "abcdefghijklmnopqrstuvwxyzyxwvutsrqponmlkjihgfedcba");

	next_spawn_check = time + 1.5;
}

void StartFrame()
{
	// Only fill the crypt while someone is in it.
	entity d;
	for (d = find(world, classname, "player"); d; d = find(d, classname, "player"))
		if (d.in_dungeon)
			break;
	if (d)
		Enemy_Director();

	// Share the enemy count with every player's HUD.
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_alive = enemies_alive;
}

// Player start points
void info_player_start() {}
void info_player_coop() {}
void info_player_deathmatch() { self.classname = "info_player_coop"; }

// Lights are baked into the map when it is compiled; the entities aren't needed.
void light() { remove(self); }
void light_torch_small_walltorch() { remove(self); }
void light_flame_large_yellow() { remove(self); }
