// campaign.qc
// The run: village, then four levels. This file handles moving between maps
// (your class, gear and gold come with you), lives, checkpoints, exits and
// the pits you can fall into.

void Fell_Cleared();            // fell.qc
float Delve_Onward();           // delve.qc

string Level_Map(float n)
{
	if (n == 1) return "qdc_e1";
	if (n == 2) return "qdc_e2";
	if (n == 3) return "qdc_e3";
	if (n == 4) return "qdc_e4";
	if (Place_Cave(n)) return strcat("qdc_c", ftos(n - ((n >= PLACE_POST) ? 8 : 4)));
	if (n == PLACE_WOODS) return "qdc_woods";
	if (n == PLACE_MARROW) return "qdc_marrow";
	if (n == PLACE_FAR) return "qdc_far";
	if (n == PLACE_FELL) return "qdc_fell";
	if (n == PLACE_RIME) return "qdc_rime";
	if (n == PLACE_ASH) return "qdc_ash";
	if (n == PLACE_ROOST) return "qdc_roost";
	if (n == PLACE_ASK) return "qdc_ask";
	if (n == PLACE_PANS) return "qdc_pans";
	if (n == PLACE_CLINTS) return "qdc_clints";
	if (n == PLACE_GRIKE) return "qdc_grike";
	if (n == PLACE_SLIP) return "e1m1";
	if (n == PLACE_TOWER) return "qdc_tower";
	return "qdc_village";
}

string Level_Name(float n)
{
	if (delve_on && n == place_num) return delve_name;
	if (n == 1) return "Outpost 9";
	if (n == 2) return "The Sunken Dungeon";
	if (n == 3) return "The Flesh Temple";
	if (n == 4) return "The Hollow Star";
	if (n == PLACE_BARROW) return "The Bell Barrow";
	if (n == PLACE_CHAPEL) return "The Drowned Chapel";
	if (n == PLACE_PITS) return "The Charcoal Pits";
	if (n == PLACE_WOODS) return "The Tithewood";
	if (n == PLACE_MARROW) return "Marrowby";
	if (n == PLACE_FAR) return "The Ebb";
	if (n == PLACE_FELL) return "The Weathering";
	if (n == PLACE_POST) return "Listening Post 4";
	if (n == PLACE_MEWS) return "The Mews";
	if (n == PLACE_RIME) return "The Hoarfell";
	if (n == PLACE_COLD) return "The Long Cold";
	if (n == PLACE_LARDER) return "The Red Larder";
	if (n == PLACE_ASH) return "The Scorched March";
	if (n == PLACE_UNDER) return "Below Vambrace";
	if (n == PLACE_HALLS) return "Vambrace";
	if (n == PLACE_ROOST) return "The Broken Crown";
	if (n == PLACE_ASK) return "The Asking";
	if (n == PLACE_MINE) return "The Long Want";
	if (n == PLACE_PANS) return "The Pans";
	if (n == PLACE_SALT) return "The Cellarage";
	if (n == PLACE_CLINTS) return "The Clints";
	if (n == PLACE_GRIKE) return "The Grike";
	if (n == PLACE_SLIP) return "The Slipgate Complex";
	if (n == PLACE_TOWER) return "Crake Tower";
	return "Hallowmere";
}

// ---------------------------------------------------------------------------
// Carrying a hero from map to map. Numbers travel in parm1-16, the pack as
// text in parm_string: one item per line, its fields separated by "|".
// ---------------------------------------------------------------------------

string Bar(float a, float b, float c)
{
	return sprintf("%g|%g|%g|", a, b, c);
}

string Item_Save(entity e)
{
	string s = strcat(Bar(e.it_base, e.it_rarity, e.it_gx), Bar(e.it_gy, e.it_equip, e.it_dmg), Bar(e.it_spd, e.it_reach, e.af_dmg));
	s = strcat(s, Bar(e.af_spd, e.af_hp, e.af_armor), Bar(e.af_leech, e.af_move, e.af_crit), Bar(e.af_explode, e.af_chain, e.af_split));
	s = strcat(s, Bar(e.af_fire, e.af_cold, e.af_pois), Bar(e.it_curse, e.it_sock, e.it_leg), Bar(e.it_g1, e.it_g2, e.it_g3));
	s = strcat(s, Bar(e.af_pow, e.af_graft, e.af_stam), Bar(e.af_thorn, e.af_feast, e.it_flesh));
	s = strcat(s, Bar(e.it_fgrade, e.it_ipow, e.it_rmul));
	s = strcat(s, Bar(e.af_rfire, e.af_rcold, e.af_rpois), Bar(e.af_rstorm, e.af_rall, e.it_rune));
	s = strcat(s, ftos(e.it_word), "|", ftos(e.it_forge), "|");
	return strcat(s, "39|", e.netname);        // which round's rules it was made by
}

// Things found before round 22 had far more fire, frost and percentages on
// them than anything does now. They keep their names and what they do, but are
// brought in line with what lies about today.
void Item_Tame(entity e)
{
	if (e.it_kind == SLOT_GEM)
		return;
	float weapon = (e.it_kind == SLOT_WEAPON || e.it_kind == SLOT_FOUND);
	float k = weapon ? 1 : 0.6;
	if (weapon && e.it_ipow)
		e.it_dmg = rint(e.it_dmg * Iron(e.it_ipow) / e.it_ipow);
	e.it_ipow = e.it_rmul = 0;         // its ranges no longer mean anything
	e.af_fire = ceil(e.af_fire * 0.6 * k);
	e.af_cold = ceil(e.af_cold * 0.6 * k);
	e.af_pois = ceil(e.af_pois * 0.6 * k);
	e.af_dmg = ceil(e.af_dmg * 0.75 * k);
	e.af_spd = ceil(e.af_spd * 0.8 * k);
	e.af_crit = ceil(e.af_crit * 0.75 * k);
	e.af_leech = ceil(e.af_leech * 0.65 * k);
	e.af_explode = ceil(e.af_explode * 0.5 * k);
	e.af_chain = ceil(e.af_chain * 0.6 * k);
	e.af_split = ceil(e.af_split * 0.5 * k);
}

// Things from before round 39 were stronger: weapons grew faster with where they came
// from, and life steal was worth twice what it is. They keep their names, their runes and
// everything they do, and their numbers come down to what the same place gives now.
float Iron_From(float x)          // Iron (items.qc) turned about
{
	return (sqrt(0.3249 + 1.72 * max(1, x)) - 0.57) / 0.86;
}
float Settle_Ratio(float have, float plain) { return (have && plain) ? have / plain : 0; }
void Item_Settle(entity e)
{
	if (e.it_kind == SLOT_GEM)
		return;
	float was = e.it_ipow, now, k, pc, held = item_power;
	float weapon = (e.it_kind == SLOT_WEAPON || e.it_kind == SLOT_FOUND);
	if (!was && weapon)
		was = Iron_From(e.it_dmg / max(1, Base_Damage(e.it_base) * ((e.it_kind == SLOT_WEAPON && e.it_leg) ? 1.15 : 1)));
	if (!was && e.it_leg)
	{
		// Its bonuses are fixed: what they were multiplied by says where it was found
		item_power = 1;
		entity m = (e.it_leg > 100) ? Set_Create(e.it_leg) : Leg_Create(e.it_leg);
		item_power = held;
		was = max(Settle_Ratio(e.af_hp * ((e.it_leg > 100) ? 1 : LEG_MORE), m.af_hp), Settle_Ratio(e.af_fire, m.af_fire), Settle_Ratio(e.af_cold, m.af_cold), Settle_Ratio(e.af_thorn, m.af_thorn));
		remove(m);
	}
	was = bound(1, was ? was : 1.3, 4);
	now = Threat_Loot(Threat_Loot_Was(was));
	k = now / was;
	pc = (1 + (now - 1) * 0.4) / (1 + (was - 1) * 0.4);
	if (weapon)
		e.it_dmg = rint(e.it_dmg * Iron(now) / Iron(was));
	if (e.it_ipow)
		e.it_ipow = now;
	e.af_fire = ceil(e.af_fire * k);
	e.af_cold = ceil(e.af_cold * k);
	e.af_pois = ceil(e.af_pois * k);
	e.af_hp = ceil(e.af_hp * k);
	e.af_armor = ceil(e.af_armor * k);
	e.af_thorn = ceil(e.af_thorn * k);
	e.af_explode = ceil(e.af_explode * k);
	e.af_feast = ceil(e.af_feast * k * 0.6);
	e.af_dmg = ceil(e.af_dmg * pc);
	e.af_spd = ceil(e.af_spd * pc);
	e.af_crit = ceil(e.af_crit * pc);
	e.af_move = ceil(e.af_move * pc);
	e.af_leech = ceil(e.af_leech * pc) / 2;
}

entity Item_Load(entity p, string s)
{
	float n = tokenizebyseparator(s, "|");
	if (n < 29)
		return world;
	entity e = spawn();
	e.classname = "invitem";
	e.owner = p;
	e.it_base = stof(argv(0));
	e.it_rarity = stof(argv(1));
	e.it_gx = stof(argv(2));
	e.it_gy = stof(argv(3));
	e.it_equip = stof(argv(4));
	e.it_dmg = stof(argv(5));
	e.it_spd = stof(argv(6));
	e.it_reach = stof(argv(7));
	e.af_dmg = stof(argv(8));
	e.af_spd = stof(argv(9));
	e.af_hp = stof(argv(10));
	e.af_armor = stof(argv(11));
	e.af_leech = stof(argv(12));
	e.af_move = stof(argv(13));
	e.af_crit = stof(argv(14));
	e.af_explode = stof(argv(15));
	e.af_chain = stof(argv(16));
	e.af_split = stof(argv(17));
	e.af_fire = stof(argv(18));
	e.af_cold = stof(argv(19));
	e.af_pois = stof(argv(20));
	e.it_curse = stof(argv(21));
	e.it_sock = stof(argv(22));
	e.it_leg = stof(argv(23));
	e.it_g1 = stof(argv(24));
	e.it_g2 = stof(argv(25));
	e.it_g3 = stof(argv(26));
	e.af_pow = stof(argv(27));
	if (n >= 35)
	{
		e.af_graft = stof(argv(28));
		e.af_stam = stof(argv(29));
		e.af_thorn = stof(argv(30));
		e.af_feast = stof(argv(31));
		e.it_flesh = stof(argv(32));
		e.it_fgrade = stof(argv(33));
	}
	if (n >= 37)
	{
		e.it_ipow = stof(argv(34));
		e.it_rmul = stof(argv(35));
	}
	if (n >= 44)
	{
		e.af_rfire = stof(argv(36));
		e.af_rcold = stof(argv(37));
		e.af_rpois = stof(argv(38));
		e.af_rstorm = stof(argv(39));
		e.af_rall = stof(argv(40));
		e.it_rune = stof(argv(41));
	}
	if (n >= 46)
	{
		e.it_word = stof(argv(42));
		e.it_forge = stof(argv(43));
	}
	float old = (n < 38), before = (n < 44 || stof(argv(n - 2)) < 39);
	e.netname = argv(n - 1);           // older ones have fewer numbers
	e.it_kind = Item_BaseKind(e.it_base);
	vector sz = Item_BaseSize(e.it_base);
	e.it_w = sz_x;
	e.it_h = sz_y;
	if (old)
		Item_Tame(e);
	if (before)
		Item_Settle(e);
	Item_Describe(e);
	return e;
}

.string saved_pack;       // the hero as they entered this level, in case the
.vector saved_stuff;      // team runs out of lives and has to start it over
.vector saved_ammo;

string Pack_Save(entity p)
{
	string s = "";
	entity e;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.owner == p)
			s = strcat(s, Item_Save(e), "\n");
	return s;
}

// Every thing remembers whose pack it was in when the level began, and as what line of
// saved_pack: it may be moved, get a gem or change hands before a nemesis takes it.
.entity pack_of;
.string pack_line;

void Pack_Mark(entity p)
{
	entity e;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.owner == p)
		{
			e.pack_of = p;
			e.pack_line = strcat(Item_Save(e), "\n");
		}
	p.saved_pack = Pack_Save(p);
}

// It is gone for good: starting the level over doesn't bring it back.
void Pack_Forget(entity e)
{
	entity p = e.pack_of;
	if (!p || p.classname != "player" || e.pack_line == "")
		return;
	float at = strstrofs(p.saved_pack, e.pack_line, 0);
	if (at >= 0)       // just the one, there may be two alike
		p.saved_pack = strcat(substring(p.saved_pack, 0, at), substring(p.saved_pack, at + strlen(e.pack_line), -1));
	e.pack_of = world;
}

string Aside_Save(entity p);             // wardrobe.qc
float Aside_Load(entity p, string s);
string Stash_Save(entity p);             // stash.qc
float Stash_Load(entity p, string s);
void Pack_Load(entity p, string s)
{
	// Line by line. (Not with tokenizebyseparator: there is a limit to how many it finds.)
	float at = 0, to, len = strlen(s);
	string l;
	while (at < len)
	{
		to = strstrofs(s, "\n", at);
		if (to < 0)
			to = len;
		l = substring(s, at, to - at);
		at = to + 1;
		if (l != "" && !Hero_Load(p, l) && !Graft_Load(p, l) && !Stash_Load(p, l) && !Aside_Load(p, l))
			Item_Load(p, l);
	}
}

float level_restart;      // TRUE while restarting the same level

void SetNewParms()
{
	parm1 = CLASS_NONE;
	parm2 = 0;            // gold
	parm3 = 3;            // potions
	parm4 = 0;            // rockets
	parm5 = 0;            // nails
	parm6 = 0;            // kills
	parm7 = 0;            // times the campaign has been beaten
	parm_string = "S|1|0\n";
}

void SetChangeParms()
{
	if (place_num == PLACE_TITLE)
	{
		SetNewParms();          // nobody has been anybody yet
		return;
	}
	parm1 = self.qdc_class;
	parm6 = self.qdc_kills;
	parm7 = self.qdc_runs;
	if (level_restart)
	{
		parm2 = self.saved_stuff_x;
		parm3 = max(2, self.saved_stuff_y);
		parm4 = self.saved_ammo_x;
		parm5 = self.saved_ammo_y;
		parm_string = strcat(Hero_Save(self), Graft_Save(self), Aside_Save(self), Stash_Save(self), self.saved_pack);     // what you learned stays learned
		return;
	}
	parm2 = self.qdc_gold;
	parm3 = max(2, self.qdc_potions);
	parm4 = self.qdc_rockets;
	parm5 = self.qdc_nails;
	parm_string = strcat(Hero_Save(self), Graft_Save(self), Aside_Save(self), Stash_Save(self), Pack_Save(self));
}

// How many times the team has beaten the campaign: monsters, loot and prices
// all scale with it (see growth.qc).
void Run_Set(float n)
{
	run_num = n;
	item_power = Threat_Loot(Threat());
}

void Hero_FromParms()
{
	self.qdc_class = parm1;
	self.qdc_gold = parm2;
	self.qdc_potions = parm3;
	self.qdc_rockets = parm4;
	self.qdc_nails = parm5;
	self.qdc_kills = parm6;
	self.qdc_runs = parm7;
	if (place_num == PLACE_TOWN)
		Run_Set(max(run_num, self.qdc_runs));
	Pack_Load(self, parm_string);
	Class_Arm(self);
	Graft_Pack(self);
	Pack_Mark(self);
	self.saved_stuff = [parm2, parm3, 0];
	self.saved_ammo = [parm4, parm5, 0];
	// Joined a friend mid-run without a class: pick one for them to start
	// with (they can still choose from the cards).
}

// ---------------------------------------------------------------------------
// Changing level
// ---------------------------------------------------------------------------
float next_level;

void Deeds_Set(float d)
{
	deeds = d;
	cvar_set("qdc_deeds", ftos(d));
}

// The wood stays as you left it while you are in one of its caves: who is
// dead and what has been opened, one character for each, in the order the map
// has them.
float wood_n;
float wood_skip;           // what is put down now is not for remembering (quests.qc)
string wood_gone;

float Wood_Gone(entity e)
{
	if (!Place_Kept(place_num) || wood_skip)
		return FALSE;
	if (!wood_n)
		wood_gone = strzone(cvar_string("qdc_wood"));
	e.wood_id = ++wood_n;
	return substring(wood_gone, wood_n - 1, 1) == "x";
}

float Wood_Left(entity e)
{
	if (e.classname == "chest")
		return e.clickable;
	if (e.classname == "trap_grave")
		return !e.trap_state;
	return e.classname == "monster_waiting" || e.classname == "captive" || e.classname == "bowl" || (e.classname == "breakable" && e.health > 0) || e.classname == "lair" || (e.classname == "enemy" && e.health > 0);
}

string Wood_Remember()
{
	string s = "";
	float i;
	entity e;
	for (i = 1; i <= wood_n; i++)
	{
		e = findfloat(world, wood_id, i);
		s = strcat(s, Wood_Left(e) ? "-" : "x");
	}
	return s;
}

float by_portal;           // they are coming home by one, and land in the square (ways.qc)
#define FROM_PORTAL 99       // no place has it. (Not -1: that is a fresh start, and world.qc forgets the story then)
void Nem_Wounds();
void Prize_Leave();        // quests.qc
void Clints_Leave();       // clints.qc
float Place_Bottom();      // ropes.qc
float Tower_Fell(entity p);  // tower.qc
void Level_Change()
{
	Prize_Leave();
	Clints_Leave();
	Drinks_Keep();
	Nem_Wounds();
	// Monsters are placed before anyone has joined the new level, so leave
	// word of how hard to make it.
	entity p;
	float n = 0, r = 0;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		n++;
		r = max(r, p.qdc_runs);
	}
	if (Place_Kept(place_num))
	{
		if (!Place_Hole(next_level) || (!delve_go && Place_Above(next_level) != place_num))
			cvar_set("qdc_delved", "0");
		cvar_set("qdc_wood", (Place_Hole(next_level) && (delve_go || Place_Above(next_level) == place_num)) ? Wood_Remember() : "");
	}
	else if (!Place_Hole(place_num) || next_level != (delve_on ? delve_from : Place_Above(place_num)))
		if (!Place_Hole(place_num) || !Place_Hole(next_level))
			cvar_set("qdc_wood", "");
	cvar_set("qdc_from", ftos((level_restart ? came_from : ((delve_on && delve_mouth >= 0 && next_level == delve_from) ? DELVE_CAME + delve_mouth : (by_portal ? FROM_PORTAL : place_num))) + 1));
	if (!delve_go && !level_restart)
		cvar_set("qdc_delve", "");
	cvar_set("qdc_party", ftos(n));
	cvar_set("qdc_beaten", ftos(r));
	if (next_level == PLACE_SLIP)
	{
		// The engine leaves out what a Quake map keeps for other skills and for deathmatch
		cvar_set("deathmatch", "0");
		cvar_set("skill", (n > 1) ? "2" : "1");
	}
	changelevel(Level_Map(next_level));
}

void Level_Goto(float n, float restart, float delay)
{
	if (level_ending)
		return;
	level_ending = TRUE;
	level_restart = restart;
	next_level = n;
	entity t = spawn();
	t.think = Level_Change;
	t.nextthink = time + delay;
}

void Team_LoseLife()
{
	if (!level_num)
		return;
	team_lives = max(0, team_lives - 1);
	if (level_ending)
		return;
	if (team_lives > 0)
	{
		Team_Print(strcat(nem_did, self.netname, " fell. ", ftos(team_lives), (team_lives == 1) ? " life left" : " lives left"));
		nem_did = "";
		return;
	}
	if (Down_Begin(self))
	{
		nem_did = "";
		return;                  // the others have a minute (rules.qc)
	}
	Team_Print(strcat(nem_did, "No lives left\n\nThe level begins again..."));
	nem_did = "";
	Level_Goto(level_num, TRUE, 4);
}

// The way out of a level. Swirling portal; everyone travels together.
string Cave_Onward(float n)
{
	switch (n)
	{
	case PLACE_COLD: return "\n\nThere is a way down. It smells of it";
	case PLACE_LARDER: return "\n\nBack out into the snow";
	case PLACE_UNDER: return "\n\nUp the turning stair, into the castle";
	case PLACE_HALLS: return "\n\nUp again. There is a wind coming down";
	}
	return (n >= PLACE_POST) ? "\n\nBack out into the wind" : "\n\nBack up into the trees";
}

// Once everybody is ready (leave.qc)
void Exit_Go()
{
	entity p = leave_by;
	float to = level_num + 1;
	if (delve_on)
		to = Delve_Onward();
	else if (Place_Cave(level_num))
	{
		Team_Print(strcat(Level_Name(level_num), "\n\nSecrets ", ftos(secrets_found), strcat(" of ", ftos(secrets_total), Cave_Onward(level_num))));
		to = Place_Next(level_num);
		Fell_Cleared();
	}
	else if (to > 4)
	{
		Team_Print(strcat("VICTORY\n\nWhat lived under the star is dead.\nKills: ", ftos(p.qdc_kills), "\n\nTraders have come to the village.\nThe dark below is already stirring again...\n\nReady for more? $settings$, Team and difficulty"));
		entity q;
		for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
			q.qdc_runs = run_num + 1;
		to = 0;
		Deeds_Set(deeds & (DEED_MARROW | DEED_LAMPS | DEED_FELL | DEED_POST | DEED_MEWS | DEED_HAGGARD | DEED_COLD | DEED_UNDER | DEED_HALLS | DEED_ASK));
	}
	else if (level_num)
		{
		string sum = strcat(Level_Name(level_num), " cleared\n\nSecrets ", ftos(secrets_found), " of ", ftos(secrets_total));
		Team_Print(strcat(sum, "\nMonsters left behind: ", ftos(enemies_alive), "\n\nNext: ", Level_Name(to)));
	}
	else
		Team_Print(strcat("Entering ", Level_Name(to)));
	te_teleport(p.origin);
	sound(p, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NONE);
	Level_Goto(to, FALSE, level_num ? 4 : 1.2);
}

// Where it goes, for the question. Nothing has happened yet
string Exit_To()
{
	if (delve_on)
		return (delve_floor < delve_floors) ? sprintf("floor %g of %g", delve_floor + 1, delve_floors) : Level_Name(delve_from);
	if (Place_Cave(level_num))
		return Level_Name(Place_Next(level_num));
	return Level_Name((level_num < 4) ? level_num + 1 : 0);
}

void Exit_Think()
{
	self.nextthink = time + 0.1;
	if (self.targetname != "" && !self.trap_state)
		return;      // not open yet
	float a = time * 4, i;
	for (i = 0; i < 3; i++)
	{
		float ang = a + i * 2.09;
		particle(self.origin + [cos(ang) * 44, sin(ang) * 44, -18 + random() * 60], '0 0 1', 145, 4);
	}
	if (level_ending)
		return;
	entity p = Player_Near(self.origin, 54);
	if (!p)
		return;
	if (!p.qdc_class)
	{
		if (time > self.pain_finished)
		{
			self.pain_finished = time + 3;
			centerprint(p, "Choose a class first:\nclick one of the cards, or press 1 to 4");
		}
		return;
	}
	Leave_At(54, Exit_To(), level_num ? sprintf("Secrets %g of %g", secrets_found, secrets_total) : "", Exit_Go);
}

void Exit_Used(entity activator)
{
	self.trap_state = 1;
	sound(self, CHAN_VOICE, "misc/r_tele1.wav", 1, ATTN_NONE);
	Team_Print("The way out is open");
}

void qdc_exit()
{
	self.classname = "exit";
	self.solid = SOLID_NOT;
	self.used = Exit_Used;
	self.think = Exit_Think;
	self.nextthink = time + 1;
}

// ---------------------------------------------------------------------------
// Checkpoints: a dead brazier that lights when you reach it. Key: height = how near
// ---------------------------------------------------------------------------
void Checkpoint_Think()
{
	self.nextthink = time + 0.1;
	if (checkpoint == self)
	{
		particle(self.origin + [crandom() * 8, crandom() * 8, 24], '0 0 4', 234, 6);
		return;
	}
	entity p = Player_Near(self.origin, self.height ? self.height : 90);
	if (!p || self.trap_state)
		return;
	self.trap_state = 1;
	checkpoint = self;
	setmodel(self, "progs/flame2.mdl");
	self.frame = 1;
	self.effects = EF_DIMLIGHT | EF_FULLBRIGHT;
	sound(self, CHAN_VOICE, "items/protect.wav", 1, ATTN_NORM);
	Team_Print("Checkpoint lit");
	// It also patches everyone up a little.
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0)
			Hero_Heal(p, p.max_health * 0.35);
}

void qdc_checkpoint()
{
	self.classname = "checkpoint";
	self.solid = SOLID_NOT;
	self.think = Checkpoint_Think;
	self.nextthink = time + 1;
}

// ---------------------------------------------------------------------------
// Triggers: an invisible spot that sets something off when you walk in.
// Keys: target, height = radius
// ---------------------------------------------------------------------------
void Spot_Think()
{
	self.nextthink = time + 0.1;
	entity p = Player_Near(self.origin, self.height);
	if (!p)
		return;
	if (self.message != "")
		Team_Print(self.message);
	SUB_UseTargets(self, p);
	remove(self);
}
void qdc_trigger()
{
	if (!self.height)
		self.height = 120;
	self.think = Spot_Think;
	self.nextthink = time + 1;
}

// ---------------------------------------------------------------------------
// Pits of lava, acid or nothing at all: you're hurt and put back on the last
// solid ground you stood on.
// ---------------------------------------------------------------------------
void Player_CheckHazard()
{
	float c = Contents_At(self.origin - '0 0 20');
	float fell = (self.origin_z < Place_Bottom() || Tower_Fell(self));
	if (c == CONTENT_LAVA || c == CONTENT_SLIME || fell)
	{
		if (c == CONTENT_LAVA)
			sound(self, CHAN_BODY, "player/lburn1.wav", 1, ATTN_NORM);
		else
			sound(self, CHAN_BODY, "player/slimbrn2.wav", 1, ATTN_NORM);
		particle(self.origin, '0 0 4', (c == CONTENT_LAVA) ? 234 : 56, 80);
		self.velocity = '0 0 0';
		hit_kind = (c == CONTENT_LAVA) ? RES_FIRE : ((c == CONTENT_SLIME) ? RES_POIS : 0);
		T_Damage(self, world, 22, '0 0 0', 0, 0, FALSE);
		if (self.health > 0 && self.safe_org != '0 0 0')
		{
			setorigin(self, self.safe_org);
			self.velocity = '0 0 0';
			te_teleport(self.origin);
		}
		return;
	}
	if ((self.flags & FL_ONGROUND) && time > self.safe_time)
	{
		self.safe_time = time + 0.2;
		// Only remember spots with solid floor under all four corners, away
		// from ledges.
		float ok = TRUE, i;
		for (i = 0; i < 4; i++)
		{
			vector o = self.origin + [(i & 1) ? 26 : -26, (i & 2) ? 26 : -26, 0];
			traceline(o, o - '0 0 48', MOVE_NOMONSTERS, self);
			if (trace_fraction == 1 || Contents_At(trace_endpos + '0 0 2') != CONTENT_EMPTY || (trace_ent != world && trace_ent.classname != "room"))
				ok = FALSE;
		}
		if (ok)
			self.safe_org = self.origin;
	}
}
