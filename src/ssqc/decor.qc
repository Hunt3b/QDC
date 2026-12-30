// decor.qc
// What stands about in the levels: chests to open, and scenery. The models
// come from tools/make_props.py. src/ssqc/generate.qc decides where things go.

// ---------------------------------------------------------------------------
// Chests: click one, and the hero walks over and lifts the lid. Supplies go straight to
// every hero nearby; weapons, armour and gems jump out onto the floor.
// ---------------------------------------------------------------------------
#define CHEST_LIDFRAMES 9

.float ch_gold, ch_rockets, ch_nails, ch_potions;
.float ch_gear;          // how many pieces of equipment
.float ch_rarity;        // at least this good
.float ch_item;          // one more piece: this base item
.float ch_gems;
.entity ch_by;           // who opened it
.float ch_hoard;         // the large one at the end of a place (hoard.qc)
.float ch_rigged;        // somebody left something in it: a grenade, bolts or gas

string Chest_Say(string s, string more)
{
	return (s == "") ? more : strcat(s, "\n", more);
}

// How many of these n are really in there
float Chest_Keep(float n, float chance)
{
	float i, k = 0;
	for (i = 0; i < n; i++)
		k += (random() < chance);
	return k;
}

void Hoard_Give();       // hoard.qc
void Hoard_Ready();
#define HOARD_SCALE 2.3
float wood_skip;
void Chest_Give()
{
	entity p;
	float left = self.ch_potions, got, i;
	vector org = self.origin;
	makevectors([0, self.angles_y, 0]);
	vector fwd = v_forward, side = v_right;

	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0 || FlatDist(p.origin, org) > 700)
			continue;
		string s = "";
		if (self.ch_gold)
		{
			p.qdc_gold += self.ch_gold;
			s = Chest_Say(s, strcat(ftos(self.ch_gold), " gold"));
		}
		got = min(self.ch_potions, Pot_Max(p) - p.qdc_potions);
		if (got > 0)
		{
			p.qdc_potions += got;
			left = 0;
			s = Chest_Say(s, (got > 1) ? strcat(ftos(got), " medkits") : "a medkit");
		}
		if (self.ch_rockets && p.qdc_rockets < 30)
		{
			p.qdc_rockets = min(30, p.qdc_rockets + self.ch_rockets);
			s = Chest_Say(s, strcat(ftos(self.ch_rockets), " rockets"));
		}
		if (self.ch_nails && p.qdc_nails < 250)
		{
			p.qdc_nails = min(250, p.qdc_nails + self.ch_nails);
			s = Chest_Say(s, strcat(ftos(self.ch_nails), " nails"));
		}
		if (s != "")
			centerprint(p, s);
	}
	if (left)
	{
		loot_by = self.ch_by;
		Loot_Spawn(LOOT_POTION, org + fwd * 46, left);
		loot_by = world;
	}

	if (self.ch_hoard)
	{
		Hoard_Give();
		return;
	}
	// The rest fans out in front. A bigger team finds more in the good ones.
	float good = (self.ch_rarity >= RARITY_ACCURSED), was = self.ch_gear, sure = level_num ? 1 : CHEST_OPEN;
	if (good && !level_num && random() > CHEST_OPEN_PURPLE)
		self.ch_rarity = RARITY_ENCHANTED;	if (was)
	{
		was += Party_Bonus(good ? 0.5 : 0.3);
		self.ch_gear = 0;
		for (i = 0; i < was; i++)
			self.ch_gear += ((!i && good && random() < sure) || random() < ((self.ch_rarity > RARITY_COMMON) ? CHEST_GEAR_GOOD : CHEST_GEAR) * autocvar_qdc_loot);
	}
	self.ch_gems = Chest_Keep(self.ch_gems, CHEST_RUNE * autocvar_qdc_loot);
	// The first launcher is always there: some walls won't open without one
	if (level_num != 1 || run_num)
		self.ch_item = self.ch_item ? Chest_Keep(1, CHEST_LAUNCHER) * Gun_Kind() : 0;
	float n = self.ch_gear + self.ch_gems + (self.ch_item != 0) + (self.ch_set != 0);
	for (i = 0; i < n; i++)
	{
		vector o = org + fwd * (50 + 8 * (i & 1)) + side * ((i - (n - 1) / 2) * 34) + '0 0 10';
		traceline(org + '0 0 14', o, MOVE_NOMONSTERS, self);
		if (trace_fraction < 1)
			o = trace_endpos - normalize(o - org) * 16;
		entity it;
		if (i < self.ch_gear)
		{
			float r = random(), th = min(14, Threat()), rar = RARITY_COMMON;
			if (r < 0.015 + th * 0.01) rar = RARITY_ACCURSED;
			else if (r < 0.38 + th * 0.03) rar = RARITY_ENCHANTED;
			if (i == 0)
				rar = max(rar, min(self.ch_rarity, RARITY_ACCURSED));
			// A chest that is marked as the best there is has the best odds, and no more than that
			if (Legend_Roll((i == 0 && good) ? ((self.ch_rarity >= RARITY_LEGENDARY) ? 0.08 : 0.015) : 0.002))
				rar = RARITY_LEGENDARY;
			it = (rar >= RARITY_LEGENDARY) ? Leg_May() : Item_Lucky(rar);
			Dry_Set(Dry() + 1);
		}
		else if (i < self.ch_gear + self.ch_gems)
			it = Gem_Random(0.15);
		else if (self.ch_set && i == n - 1)
			it = Set_Find(self.ch_set);
		else
		{
				it = Item_Create(self.ch_item, min(self.ch_rarity, RARITY_ACCURSED));
			it.it_shots = TRUE;
		}
		it.loot_kind = LOOT_ITEM;
		loot_by = self.ch_by;
		Loot_Place(it, o);
		loot_by = world;
		if (it.it_rarity >= RARITY_ACCURSED)
			particle(o, '0 0 4', (it.it_rarity == RARITY_LEGENDARY) ? 111 : 145, 80);
		Legend_Falls(it);
		Set_Announce(it);
	}
}

void Chest_Tick()
{
	self.count -= 1;
	if (self.count > 0)
	{
		sound(self, CHAN_VOICE, "weapons/bounce.wav", 1, ATTN_NORM);
		particle(self.origin + '0 0 24', '0 0 3', 234, 12);
		Think_In(0.22);
		return;
	}
	vector org = self.origin + '0 0 20';
	Debris_Throw(org, '30 30 20', 8, '0.7 0.5 0.35', '0 0 0', 0);
	Explode(org, self, 55, 150, self);
	self.think = SUB_Null;
	self.nextthink = 0;
}

// Bolts in every direction, out of the lid
void Chest_Bolts()
{
	float i;
	for (i = 0; i < 14; i++)
	{
		float a = (i + 0.5) * M_PI / 7;
		vector d = [cos(a), sin(a), 0];
		entity m = Missile_Fire(self, self.origin + d * 22 + '0 0 26', d * 260, "progs/qdc_slug.mdl", 12);
		Missile_Iron(m);
	}
	sound(self, CHAN_WEAPON, "qdc/crossbow.ogg", 1, ATTN_NORM);
	self.think = SUB_Null;
	self.nextthink = 0;
}

void Chest_Lift()
{
	self.frame += 1;
	if (self.frame == 5)
	{
		sound(self, CHAN_ITEM, "qdc/coins.ogg", 0.8, ATTN_NORM);
		particle(self.origin + '0 0 20', '0 0 5', self.ch_rarity >= RARITY_ACCURSED ? 145 : 111, 60);
		Chest_Give();
	}
	if (self.frame < CHEST_LIDFRAMES)
	{
		Think_In(0.13);          // as slowly as it groans
		return;
	}
	self.effects = 0;
	if (self.ch_rigged)
	{
		// One of three surprises
		float r = random();
		if (r < 0.33)
		{
			self.think = Chest_Bolts;
			sound(self, CHAN_VOICE, "qdc/tread.ogg", 1, ATTN_NORM);
			Think_In(0.45);
			return;
		}
		if (r < 0.66)
		{
			Gas_Burst(self.origin);
			self.think = SUB_Null;
			self.nextthink = 0;
			return;
		}
		Team_Print("Something in the chest is ticking");
		self.count = 6;
		self.think = Chest_Tick;
		Think_In(0.1);
		return;
	}
	self.think = SUB_Null;
	self.nextthink = 0;
}

// Somebody clicked it and is standing next to it (Player_CheckPick in items.qc).
// Nothing else opens a chest: not a blade, not a rocket.
void Slip_Panel(entity p, string said);        // classic.qc
void Chest_Open(entity c)
{
	if (c.slip_panel)
	{
		Slip_Panel(self, "");
		return;
	}
	c.clickable = FALSE;
	c.ch_by = self;
	sound(c, CHAN_VOICE, "qdc/chest.ogg", 1, ATTN_NORM);
	c.think = Chest_Lift;
	c.nextthink = time + 0.16;
}

void Light_Update(entity e);
void qdc_chest()
{
	self.classname = "chest";
	if (!self.ch_hoard)              // (one the map says is large stays at the end of what it ends)
		self.shuffle = SHUFFLE_CHEST;
	if (Wood_Gone(self))
	{
		Shuffle_Gone(self);
		return;
	}
	// The best of what is marked in the country is worth the walk
	if (!self.ch_hoard && !Place_Cave(place_num) && !level_num && self.ch_rarity >= RARITY_LEGENDARY)
		self.ch_hoard = HOARD_CORNER;
	self.ch_potions = Chest_Keep(self.ch_potions, CHEST_MEDKIT);
	if (random() > CHEST_NAILS)
		self.ch_nails = 0;
	self.ch_gold = max(5, ceil(self.ch_gold * GOLD_SHARE));       // never quite empty
	if (self.ch_hoard)
		Hoard_Ready();
	setmodel(self, strcat("progs/qdc_chest", ftos((level_num == PLACE_LARDER) ? 3 : (Place_Cave(level_num) ? 2 : (level_num ? level_num : 2))), ".mdl"));
	self.scale = (self.ch_rarity >= RARITY_ACCURSED) ? 1.7 : 1.35;      // the good ones are big
	if (self.ch_hoard)
		self.scale = HOARD_SCALE;
	float w = 15 * self.scale;
	setsize(self, [-w, -w, 0], [w, w, 26 * self.scale]);
	self.solid = SOLID_BBOX;
	self.movetype = MOVETYPE_NONE;
	self.pvsflags = PVSF_IGNOREPVS;
	setorigin(self, self.origin);
	self.qdc_solidprop = TRUE;
	self.takedamage = DAMAGE_NO;
	self.clickable = TRUE;
	self.health = self.max_health = 1;
	if (self.ch_set)
		self.colormod = self.qdc_tint = '0.7 1.15 0.7';
	self.netname = self.ch_hoard ? "Hoard" : self.ch_set ? "Reliquary" : ((self.ch_rarity >= RARITY_ACCURSED) ? "Great Chest" : "Chest");
	self.nm_title = "Click to open";
	Light_Update(self);
	self.abslight += 0.12;               // easy to pick out in the dark
	if (self.ch_rarity >= RARITY_ACCURSED)
		self.effects = EF_DIMLIGHT;
}

// ---------------------------------------------------------------------------
// Scenery
// ---------------------------------------------------------------------------
#define DECOR_FLOOR 0        // on the floor, back to a wall
#define DECOR_WALL 1         // on the wall itself
#define DECOR_HANG 2         // from above, anywhere
#define DECOR_FLAT 3         // on the floor, walked over

// Which piece: sets these
string dk_model;
float dk_mount;
float dk_deep;               // how far its middle stands from the wall
float dk_wide;               // half its width; 0 = walk through it
float dk_body;               // it bleeds
float dk_long, dk_brk;       // see Decor_Named

void Decor_Is(string mdl, float mount, float deep, float wide, float bleeds)
{
	dk_model = mdl;
	dk_mount = mount;
	dk_deep = deep;
	dk_wide = wide;
	dk_body = bleeds;
	dk_long = 0;
	dk_brk = -1;
}

// The same by name, for the places in tools/plans.py. dk_long: half its length
// across, when it's longer than it is deep. dk_brk: not scenery but something to break.
void Decor_Named(string what)
{
	string m = strcat("qdc_", what);
	dk_long = 0;
	dk_brk = -1;
	Decor_Is(m, DECOR_FLOOR, 20, 16, FALSE);
	switch (what)
	{
	case "crate": dk_model = what; dk_brk = BRK_CRATE; break;
	case "barrel": dk_model = what; dk_brk = BRK_BARREL; break;
	case "urn": dk_model = what; dk_brk = BRK_URN; break;
	case "sigil": Decor_Is(m, DECOR_FLAT, 0, 0, FALSE); break;
	case "console": Decor_Is(m, DECOR_FLOOR, 16, 22, FALSE); break;
	case "servers": Decor_Is(m, DECOR_FLOOR, 16, 20, FALSE); break;
	case "valve": Decor_Is(m, DECOR_FLOOR, 18, 20, FALSE); break;
	case "worklamp": Decor_Is(m, DECOR_FLOOR, 24, 10, FALSE); break;
	case "pod": Decor_Is(m, DECOR_FLOOR, 18, 15, FALSE); break;
	case "drums": Decor_Is(m, DECOR_FLOOR, 20, 18, FALSE); break;
	case "fallen": Decor_Is(m, DECOR_FLOOR, 14, 0, TRUE); break;
	case "impaled": Decor_Is(m, DECOR_FLOOR, 30, 10, TRUE); break;
	case "pile": Decor_Is(m, DECOR_FLOOR, 30, 0, TRUE); break;
	case "banner": Decor_Is(m, DECOR_WALL, 0, 0, FALSE); break;
	case "statue": Decor_Is(m, DECOR_FLOOR, 18, 16, FALSE); break;
	case "candles": Decor_Is(m, DECOR_FLOOR, 22, 8, FALSE); break;
	case "gibbet": Decor_Is(m, DECOR_HANG, 0, 0, FALSE); break;
	case "skulls": Decor_Is(m, DECOR_FLOOR, 24, 0, FALSE); break;
	case "tomb": Decor_Is(m, DECOR_FLOOR, 20, 22, FALSE); break;
	case "stocks": Decor_Is(m, DECOR_FLOOR, 18, 14, FALSE); break;
	case "hung": Decor_Is(m, DECOR_HANG, 0, 0, TRUE); break;
	case "skin": Decor_Is(m, DECOR_FLOOR, 26, 24, TRUE); break;
	case "cross": Decor_Is(m, DECOR_FLOOR, 12, 16, TRUE); break;
	case "downcross": Decor_Is(m, DECOR_FLOOR, 12, 16, TRUE); break;
	case "xcross": Decor_Is(m, DECOR_FLOOR, 12, 16, TRUE); break;
	case "altar": Decor_Is(m, DECOR_FLOOR, 18, 24, FALSE); break;
	case "heart": Decor_Is(m, DECOR_FLOOR, 34, 22, TRUE); break;
	case "crawler": Decor_Is(m, DECOR_HANG, 0, 0, TRUE); break;
	case "tendrils": Decor_Is(m, DECOR_FLOOR, 20, 0, TRUE); break;
	case "sac": Decor_Is(m, DECOR_FLOOR, 24, 0, TRUE); break;
	case "wallface": Decor_Is(m, DECOR_WALL, 0, 0, TRUE); break;
	case "crystal": Decor_Is(m, DECOR_FLOOR, 24, 16, FALSE); break;
	case "idol": Decor_Is(m, DECOR_FLOOR, 20, 16, FALSE); break;
	case "obelisk": Decor_Is(m, DECOR_FLOOR, 22, 16, FALSE); break;
	case "charred": Decor_Is(m, DECOR_FLOOR, 24, 12, TRUE); break;
	case "bunk": Decor_Is(m, DECOR_FLOOR, 30, 28, FALSE); dk_long = 15; break;
	case "mess": Decor_Is(m, DECOR_FLOOR, 26, 24, FALSE); dk_long = 56; break;
	case "slab": Decor_Is(m, DECOR_FLOOR, 31, 28, TRUE); dk_long = 14; break;
	case "reactor": Decor_Is(m, DECOR_FLOOR, 40, 38, FALSE); dk_long = 0; break;
	case "rack": Decor_Is(m, DECOR_FLOOR, 12, 14, FALSE); dk_long = 0; break;
	case "pew": Decor_Is(m, DECOR_FLOOR, 16, 14, FALSE); dk_long = 58; break;
	case "shelf": Decor_Is(m, DECOR_FLOOR, 14, 14, FALSE); dk_long = 56; break;
	case "font": Decor_Is(m, DECOR_FLOOR, 30, 28, FALSE); dk_long = 0; break;
	case "watcher": Decor_Is(m, DECOR_FLOOR, 20, 14, FALSE); dk_long = 0; break;
	case "monolith": Decor_Is(m, DECOR_FLOOR, 16, 16, FALSE); dk_long = 0; break;
	case "pilgrim": Decor_Is(m, DECOR_FLOOR, 20, 14, FALSE); dk_long = 0; break;
	case "lonedoor": Decor_Is(m, DECOR_FLOOR, 14, 12, FALSE); dk_long = 0; break;
	case "hands": Decor_Is(m, DECOR_FLOOR, 24, 0, FALSE); dk_long = 0; break;
	case "orrery": Decor_Is(m, DECOR_FLOOR, 40, 30, FALSE); dk_long = 0; break;
	case "stalag": Decor_Is(m, DECOR_FLOOR, 22, 16, FALSE); break;
	case "fungus": Decor_Is(m, DECOR_FLOOR, 22, 0, FALSE); break;
	case "bones": Decor_Is(m, DECOR_FLOOR, 14, 0, FALSE); break;
	case "icespire": Decor_Is(m, DECOR_FLOOR, 22, 15, FALSE); dk_long = 0; break;
	case "icebody": Decor_Is(m, DECOR_FLOOR, 24, 17, FALSE); dk_long = 0; break;
	case "runestone": Decor_Is(m, DECOR_FLOOR, 20, 17, FALSE); dk_long = 0; break;
	case "campfire": Decor_Is(m, DECOR_FLOOR, 30, 20, FALSE); dk_long = 0; break;
	case "antlers": Decor_Is(m, DECOR_FLOOR, 22, 10, FALSE); dk_long = 0; break;
	case "beacon": Decor_Is(m, DECOR_FLOOR, 24, 14, FALSE); dk_long = 0; break;
	case "nest": Decor_Is(m, DECOR_FLOOR, 32, 0, TRUE); dk_long = 0; break;
	case "throne": Decor_Is(m, DECOR_FLOOR, 32, 34, FALSE); dk_long = 56; break;
	case "maiden": Decor_Is(m, DECOR_FLOOR, 26, 18, TRUE); dk_long = 0; break;
	case "wheel": Decor_Is(m, DECOR_FLOOR, 30, 24, TRUE); dk_long = 0; break;
	case "racked": Decor_Is(m, DECOR_FLOOR, 30, 24, TRUE); dk_long = 14; break;
	case "armour": Decor_Is(m, DECOR_FLOOR, 18, 15, FALSE); dk_long = 0; break;
	case "firebowl": Decor_Is(m, DECOR_FLOOR, 22, 11, FALSE); dk_long = 0; break;
	case "eggs": Decor_Is(m, DECOR_FLOOR, 32, 20, FALSE); dk_long = 0; break;
	case "orecart": Decor_Is(m, DECOR_FLOOR, 26, 20, FALSE); dk_long = 28; break;
	case "pitprop": Decor_Is(m, DECOR_FLOOR, 16, 12, FALSE); break;
	case "anvil": Decor_Is(m, DECOR_FLOOR, 26, 18, FALSE); break;
	case "goldpile": Decor_Is(m, DECOR_FLOOR, 26, 0, FALSE); break;
	case "saltspire": Decor_Is(m, DECOR_FLOOR, 24, 16, FALSE); break;
	case "fishrack": Decor_Is(m, DECOR_FLOOR, 22, 14, FALSE); dk_long = 36; break;
	case "icicle": Decor_Is(m, DECOR_HANG, 0, 0, FALSE); break;
	case "icehung": Decor_Is(m, DECOR_HANG, 0, 0, TRUE); break;
	case "oilpot": Decor_Is(m, DECOR_HANG, 0, 0, FALSE); break;
	case "tapestry": Decor_Is(m, DECOR_WALL, 0, 0, FALSE); dk_long = 56; break;
	case "wicker": Decor_Is(m, DECOR_FLOOR, 24, 14, FALSE); break;
	case "deadfall": Decor_Is(m, DECOR_FLOOR, 30, 22, FALSE); break;
	case "roast": Decor_Is(m, DECOR_FLOOR, 24, 22, FALSE); dk_long = 38; break;
	case "block": Decor_Is(m, DECOR_FLOOR, 24, 22, TRUE); dk_long = 30; break;
	case "hooks": Decor_Is(m, DECOR_HANG, 0, 0, TRUE); break;
	case "cauldron": Decor_Is(m, DECOR_FLOOR, 32, 22, FALSE); break;
	case "feast": Decor_Is(m, DECOR_FLOOR, 36, 30, FALSE); dk_long = 58; break;
	case "totem": Decor_Is(m, DECOR_FLOOR, 24, 12, FALSE); break;
	case "kneeler": Decor_Is(m, DECOR_FLOOR, 18, 14, FALSE); break;
	case "bed": Decor_Is(m, DECOR_FLOOR, 31, 28, FALSE); dk_long = 14; break;
	}
}

// What each level has to choose from, and how often. r: 0 to 1.
float dk_left;
float Decor_Try(float share)
{
	dk_left -= share;
	return dk_left < 0;
}

void Decor_Pick(float lv, float r)
{
	dk_left = r * 100;
	if (lv == 4 && Decor_Try(30))
	{
		// It has been wet in here for a long time.
		dk_left = (r * 100 / 0.3) % 100;
		if (Decor_Try(34)) Decor_Is("qdc_fungus", DECOR_FLOOR, 22, 0, FALSE);
		else if (Decor_Try(30)) Decor_Is("qdc_stalag", DECOR_FLOOR, 22, 16, FALSE);
		else if (Decor_Try(20)) Decor_Is("qdc_bones", DECOR_FLOOR, 14, 0, FALSE);
		else Decor_Is("qdc_tendrils", DECOR_FLOOR, 20, 0, TRUE);
		return;
	}
	if (lv == PLACE_BARROW)
	{
		if (Decor_Try(14)) Decor_Named("totem");
		else if (Decor_Try(13)) Decor_Named("skulls");
		else if (Decor_Try(12)) Decor_Named("hooks");
		else if (Decor_Try(11)) Decor_Named("kneeler");
		else if (Decor_Try(9)) Decor_Named("block");
		else if (Decor_Try(9)) Decor_Named("bones");
		else if (Decor_Try(9)) Decor_Named("tomb");
		else if (Decor_Try(8)) Decor_Named("candles");
		else if (Decor_Try(6)) Decor_Named("hung");
		else if (Decor_Try(5)) Decor_Named("stalag");
		else Decor_Named("wicker");
		return;
	}
	if (lv == PLACE_CHAPEL)
	{
		if (Decor_Try(16)) Decor_Named("kneeler");
		else if (Decor_Try(14)) Decor_Named("fungus");
		else if (Decor_Try(11)) Decor_Named("totem");
		else if (Decor_Try(10)) Decor_Named("hooks");
		else if (Decor_Try(9)) Decor_Named("cauldron");
		else if (Decor_Try(9)) Decor_Named("statue");
		else if (Decor_Try(9)) Decor_Named("candles");
		else if (Decor_Try(8)) Decor_Named("downcross");
		else if (Decor_Try(7)) Decor_Named("stalag");
		else Decor_Named("skin");
		return;
	}
	if (lv == PLACE_PITS)
	{
		if (Decor_Try(16)) Decor_Named("charred");
		else if (Decor_Try(14)) Decor_Named("roast");
		else if (Decor_Try(11)) Decor_Named("cauldron");
		else if (Decor_Try(11)) Decor_Named("block");
		else if (Decor_Try(10)) Decor_Named("totem");
		else if (Decor_Try(9)) Decor_Named("hooks");
		else if (Decor_Try(9)) Decor_Named("deadfall");
		else if (Decor_Try(7)) Decor_Named("impaled");
		else if (Decor_Try(6)) Decor_Named("pile");
		else Decor_Named("skulls");
		return;
	}
	if (lv == PLACE_POST)
	{
		if (Decor_Try(15)) Decor_Named("dish");
		else if (Decor_Try(14)) Decor_Named("servers");
		else if (Decor_Try(13)) Decor_Named("console");
		else if (Decor_Try(12)) Decor_Named("worklamp");
		else if (Decor_Try(10)) Decor_Named("valve");
		else if (Decor_Try(9)) Decor_Named("drums");
		else if (Decor_Try(8)) Decor_Named("fallen");
		else if (Decor_Try(8)) Decor_Named("bones");
		else if (Decor_Try(6)) Decor_Named("perch");
		else Decor_Named("pile");
		return;
	}
	if (lv == PLACE_MEWS)
	{
		if (Decor_Try(24)) Decor_Named("perch");
		else if (Decor_Try(15)) Decor_Named("mewsbow");
		else if (Decor_Try(12)) Decor_Named("bones");
		else if (Decor_Try(10)) Decor_Named("candles");
		else if (Decor_Try(9)) Decor_Named("statue");
		else if (Decor_Try(8)) Decor_Named("hooks");
		else if (Decor_Try(8)) Decor_Named("gibbet");
		else if (Decor_Try(7)) Decor_Named("hung");
		else Decor_Named("skin");
		return;
	}
	if (lv == PLACE_COLD || lv == PLACE_LARDER)
	{
		float deep = (lv == PLACE_LARDER);
		if (Decor_Try(20)) Decor_Named("icespire");
		else if (Decor_Try(17)) Decor_Named("icicle");
		else if (Decor_Try(11)) Decor_Named("icebody");
		else if (Decor_Try(10)) Decor_Named(deep ? "icehung" : "fallen");
		else if (Decor_Try(10)) Decor_Named(deep ? "nest" : "beacon");
		else if (Decor_Try(9)) Decor_Named(deep ? "pile" : "drums");
		else if (Decor_Try(8)) Decor_Named(deep ? "hooks" : "worklamp");
		else if (Decor_Try(7)) Decor_Named("bones");
		else Decor_Named(deep ? "antlers" : "campfire");
		return;
	}
	if (lv == PLACE_UNDER)
	{
		if (Decor_Try(14)) Decor_Named("firebowl");
		else if (Decor_Try(12)) Decor_Named("stocks");
		else if (Decor_Try(12)) Decor_Named("gibbet");
		else if (Decor_Try(11)) Decor_Named("maiden");
		else if (Decor_Try(10)) Decor_Named("skulls");
		else if (Decor_Try(9)) Decor_Named("racked");
		else if (Decor_Try(9)) Decor_Named("wheel");
		else if (Decor_Try(8)) Decor_Named("hung");
		else if (Decor_Try(8)) Decor_Named("bones");
		else Decor_Named("tomb");
		return;
	}
	if (lv == PLACE_MINE)
	{
		if (Decor_Try(20)) Decor_Named("orecart");
		else if (Decor_Try(17)) Decor_Named("pitprop");
		else if (Decor_Try(13)) Decor_Named("anvil");
		else if (Decor_Try(11)) Decor_Named("goldpile");
		else if (Decor_Try(10)) Decor_Named("firebowl");
		else if (Decor_Try(9)) Decor_Named("keg");
		else if (Decor_Try(8)) Decor_Named("bones");
		else if (Decor_Try(6)) Decor_Named("stalag");
		else Decor_Named("bunk");
		return;
	}
	if (lv == PLACE_SALT)
	{
		if (Decor_Try(20)) Decor_Named("saltspire");
		else if (Decor_Try(15)) Decor_Named("icebody");
		else if (Decor_Try(13)) Decor_Named("hooks");
		else if (Decor_Try(12)) Decor_Named("ribs");
		else if (Decor_Try(10)) Decor_Named("fishrack");
		else if (Decor_Try(9)) Decor_Named("bones");
		else if (Decor_Try(9)) Decor_Named("keg");
		else if (Decor_Try(6)) Decor_Named("cauldron");
		else Decor_Named("candles");
		return;
	}
	if (lv == PLACE_HALLS)
	{
		if (Decor_Try(20)) Decor_Named("armour");
		else if (Decor_Try(19)) Decor_Named("firebowl");
		else if (Decor_Try(15)) Decor_Named("banner");
		else if (Decor_Try(11)) Decor_Named("tapestry");
		else if (Decor_Try(9)) Decor_Named("statue");
		else if (Decor_Try(8)) Decor_Named("candles");
		else if (Decor_Try(7)) Decor_Named("impaled");
		else if (Decor_Try(6)) Decor_Named("rack");
		else Decor_Named("tomb");
		return;
	}
	if (lv == 1)
	{
		// half of it carried down here, half of it here already
		if (Decor_Try(9)) Decor_Is("qdc_console", DECOR_FLOOR, 16, 22, FALSE);
		else if (Decor_Try(8)) Decor_Is("qdc_servers", DECOR_FLOOR, 16, 20, FALSE);
		else if (Decor_Try(8)) Decor_Is("qdc_valve", DECOR_FLOOR, 18, 20, FALSE);
		else if (Decor_Try(9)) Decor_Is("qdc_worklamp", DECOR_FLOOR, 24, 10, FALSE);
		else if (Decor_Try(7)) Decor_Is("qdc_pod", DECOR_FLOOR, 18, 15, FALSE);
		else if (Decor_Try(5)) Decor_Is("qdc_drums", DECOR_FLOOR, 20, 18, FALSE);
		else if (Decor_Try(17)) Decor_Is("qdc_stalag", DECOR_FLOOR, 22, 16, FALSE);
		else if (Decor_Try(10)) Decor_Is("qdc_fungus", DECOR_FLOOR, 22, 0, FALSE);
		else if (Decor_Try(5)) Decor_Is("qdc_drill", DECOR_FLOOR, 30, 20, FALSE);
		else if (Decor_Try(7)) Decor_Is("qdc_bones", DECOR_FLOOR, 14, 0, FALSE);
		else if (Decor_Try(8)) Decor_Is("qdc_fallen", DECOR_FLOOR, 14, 0, TRUE);
		else if (Decor_Try(4)) Decor_Is("qdc_impaled", DECOR_FLOOR, 30, 10, TRUE);
		else Decor_Is("qdc_pile", DECOR_FLOOR, 30, 0, TRUE);
		return;
	}
	if (lv == 2)
	{
		if (Decor_Try(7)) Decor_Is("qdc_bones", DECOR_FLOOR, 14, 0, FALSE);
		else if (Decor_Try(10)) Decor_Is("qdc_banner", DECOR_WALL, 0, 0, FALSE);
		else if (Decor_Try(14)) Decor_Is("qdc_statue", DECOR_FLOOR, 18, 16, FALSE);
		else if (Decor_Try(14)) Decor_Is("qdc_candles", DECOR_FLOOR, 22, 8, FALSE);
		else if (Decor_Try(11)) Decor_Is("qdc_gibbet", DECOR_HANG, 0, 0, FALSE);
		else if (Decor_Try(9)) Decor_Is("qdc_skulls", DECOR_FLOOR, 24, 0, FALSE);
		else if (Decor_Try(8)) Decor_Is("qdc_tomb", DECOR_FLOOR, 20, 22, FALSE);
		else if (Decor_Try(7)) Decor_Is("qdc_stocks", DECOR_FLOOR, 18, 14, FALSE);
		else if (Decor_Try(5)) Decor_Is("qdc_hung", DECOR_HANG, 0, 0, TRUE);
		else if (Decor_Try(6)) Decor_Is("qdc_fallen", DECOR_FLOOR, 14, 0, TRUE);
		else if (Decor_Try(5)) Decor_Is("qdc_impaled", DECOR_FLOOR, 30, 10, TRUE);
		else Decor_Is("qdc_skin", DECOR_FLOOR, 26, 24, TRUE);
		return;
	}
	if (lv == 3)
	{
		if (Decor_Try(9)) Decor_Is("qdc_cross", DECOR_FLOOR, 12, 16, TRUE);
		else if (Decor_Try(11)) Decor_Is("qdc_downcross", DECOR_FLOOR, 12, 16, TRUE);
		else if (Decor_Try(8)) Decor_Is("qdc_xcross", DECOR_FLOOR, 12, 16, TRUE);
		else if (Decor_Try(9)) Decor_Is("qdc_altar", DECOR_FLOOR, 18, 24, FALSE);
		else if (Decor_Try(9)) Decor_Is("qdc_heart", DECOR_FLOOR, 34, 22, TRUE);
		else if (Decor_Try(6)) Decor_Is("qdc_candles", DECOR_FLOOR, 22, 8, FALSE);
		else if (Decor_Try(9)) Decor_Is("qdc_hung", DECOR_HANG, 0, 0, TRUE);
		else if (Decor_Try(6)) Decor_Is("qdc_skin", DECOR_FLOOR, 26, 24, TRUE);
		else if (Decor_Try(7)) Decor_Is("qdc_impaled", DECOR_FLOOR, 30, 10, TRUE);
		else if (Decor_Try(6)) Decor_Is("qdc_pile", DECOR_FLOOR, 30, 0, TRUE);
		else if (Decor_Try(7)) Decor_Is("qdc_crawler", DECOR_HANG, 0, 0, TRUE);      // out in the open, like the hanging ones
		else if (Decor_Try(3)) Decor_Is("qdc_tendrils", DECOR_FLOOR, 20, 0, TRUE);
		else if (Decor_Try(3)) Decor_Is("qdc_sac", DECOR_FLOOR, 24, 0, TRUE);
		else Decor_Is("qdc_wallface", DECOR_WALL, 0, 0, TRUE);
		return;
	}
	if (Decor_Try(13)) Decor_Is("qdc_crystal", DECOR_FLOOR, 24, 16, FALSE);
	else if (Decor_Try(7)) Decor_Is("qdc_idol", DECOR_FLOOR, 20, 16, FALSE);
	else if (Decor_Try(10)) Decor_Is("qdc_obelisk", DECOR_FLOOR, 22, 16, FALSE);
	else if (Decor_Try(8)) Decor_Is("qdc_charred", DECOR_FLOOR, 24, 12, TRUE);
	else if (Decor_Try(14)) Decor_Named("watcher");
	else if (Decor_Try(15)) Decor_Named("hands");
	else if (Decor_Try(12)) Decor_Named("pilgrim");
	else if (Decor_Try(9)) Decor_Named("monolith");
	else if (Decor_Try(6)) Decor_Named("lonedoor");
	else Decor_Is("qdc_downcross", DECOR_FLOOR, 12, 16, TRUE);
}

// Some things give off steam, or sparks. (The light is in src/csqc/glow.qc.)
float Decor_Breathes(string mdl)
{
	return mdl == "qdc_valve" || mdl == "qdc_crystal" || mdl == "qdc_heart" || mdl == "qdc_sigil" || mdl == "qdc_monolith";
}

// The ones with a light inside (the list in src/csqc/glow.qc): they mustn't
// throw a shadow, or they would stand in their own light.
float Decor_Shines(string mdl)
{
	switch (mdl)
	{
	case "qdc_worklamp": case "qdc_candles": case "qdc_altar": case "qdc_crystal":
	case "qdc_sigil": case "qdc_servers": case "qdc_idol": case "qdc_statue":
	case "qdc_heart": case "qdc_reactor": case "qdc_slab": case "qdc_watcher":
	case "qdc_monolith": case "qdc_lonedoor": case "qdc_orrery": case "qdc_obelisk":
	case "qdc_roast": case "qdc_cauldron": case "qdc_feast": case "qdc_campfire": case "qdc_firebowl": case "qdc_beacon": case "qdc_eggs": case "qdc_totem": case "qdc_kneeler":
		return TRUE;
	}
	return FALSE;
}

void Decor_Breathe()
{
	Think_In(0.3 + random() * 0.4);
	if (!Player_Near(self.origin, 700))
		return;
	if (self.netname == "qdc_valve")
	{
		// It leaks in bursts
		if (sin(time * 0.9 + self.origin_x) < 0)
			return;
		Think_In(0.12);
		makevectors([0, self.angles_y, 0]);
		particle(self.origin + [0, 0, 60] + v_forward * 6 - v_right * 22, v_forward * 2.6 + '0 0 1', 10, 9);
	}
	else if (self.netname == "qdc_crystal")
		particle(self.origin + [crandom() * 24, crandom() * 24, 20 + random() * 50], '0 0 1.4', 234, 2);
	else if (self.netname == "qdc_heart")
		particle(self.origin + [crandom() * 12, crandom() * 12, 34], [crandom(), crandom(), 1.5], 70, 4);
	else
		particle(self.origin + [crandom() * 60, crandom() * 60, 2], '0 0 1.8', 234, 2);
}

void Decor_Calm()
{
	self.colormod = self.qdc_tint;
	self.flash_until = 0;
	if (Decor_Breathes(self.netname))
	{
		self.think = Decor_Breathe;
		Think_In(0.1);
	}
}

// Hanging meat can be hit. It doesn't fight back.
void Decor_Hurt(entity attacker, float damage)
{
	vector dir = FlatDir(attacker.origin, self.origin);
	Blood_Spray(self.origin + [0, 0, self.maxs_z * 0.6], dir, 14);
	sound(self, CHAN_BODY, "zombie/z_hit.wav", 0.8, ATTN_NORM);
	self.think = Decor_Calm;
	Think_In(0.1);
}

void Decor_Burst(entity attacker, float overkill, float heavy)
{
	vector org = self.origin + [0, 0, self.maxs_z * 0.6], dir = FlatDir(attacker.origin, self.origin);
	float i;
	sound(self, CHAN_AUTO, "player/udeath.wav", 0.8, ATTN_NORM);
	Blood_Spray(org, dir, 34);
	Gore_Set(self, "zombie", BLOOD_RED);
	for (i = 0; i < 5; i++)
		Gib_Piece(self, i, org, dir, 260);
	// What it was hanging on goes with it, but not the stain.
	setmodel(self, "progs/qdc_blood1.mdl");
	self.netname = "";
	self.think = SUB_Null;
	self.colormod = self.qdc_tint;
	self.flash_until = 0;
	self.solid = SOLID_NOT;
	self.angles = [0, random() * 360, 0];
	setorigin(self, [self.origin_x, self.origin_y, self.origin_z]);
}

// self.netname is the model; the rest is in the dk_ globals.
void qdc_decor()
{
	self.classname = "decor";
	setmodel(self, strcat("progs/", self.netname, ".mdl"));
	self.movetype = MOVETYPE_NONE;
	self.solid = SOLID_NOT;
	self.pvsflags = PVSF_IGNOREPVS;
	if (dk_wide)
	{
		float wx = dk_wide, wy = dk_long ? dk_long : dk_wide;
		if (self.angles_y % 180 == 90)
		{
			wx = wy;
			wy = dk_wide;
		}
		setsize(self, [-wx, -wy, 0], [wx, wy, 70]);
		self.solid = SOLID_BBOX;
	}
	else
		setsize(self, '-16 -16 0', '16 16 70');
	if (!self.scale)
		self.scale = (self.netname == "qdc_cross" || self.netname == "qdc_xcross" || self.netname == "qdc_downcross") ? 1.45 : 1.22;
	setorigin(self, self.origin);
	if (dk_body)
	{
		self.qdc_solidprop = TRUE;
		self.takedamage = DAMAGE_YES;
		self.health = self.max_health = 45;
		self.th_pain = Decor_Hurt;
		self.th_die = Decor_Burst;
	}
	if (Decor_Breathes(self.netname))
	{
		self.think = Decor_Breathe;
		Think_In(0.5 + random());
	}
	Light_Update(self);
	self.abslight += (level_num == 3) ? 0.3 : 0.13;        // blood should show, even in the dark
	if (Decor_Shines(self.netname))
		self.effects = self.effects | EF_NOSHADOW;
}
