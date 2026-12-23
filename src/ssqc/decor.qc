// decor.qc
// What stands about in the levels: chests to open, and scenery. The models
// come from tools/make_props.py. src/ssqc/generate.qc decides where things go.

// ---------------------------------------------------------------------------
// Chests: click one (or hit it) and the lid comes up. Supplies go straight to
// every hero nearby; weapons, armour and gems jump out onto the floor.
// ---------------------------------------------------------------------------
#define CHEST_LIDFRAMES 9

.float ch_gold, ch_rockets, ch_nails, ch_potions;
.float ch_gear;          // how many pieces of equipment
.float ch_rarity;        // at least this good
.float ch_item;          // one more piece: this base item
.float ch_gems;
.float ch_rigged;        // somebody left a grenade in it

string Chest_Say(string s, string more)
{
	return (s == "") ? more : strcat(s, "\n", more);
}

void Chest_Give()
{
	entity p;
	float left = self.ch_potions, got;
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
		got = min(self.ch_potions, 6 - p.qdc_potions);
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
		Loot_Spawn(LOOT_POTION, org + fwd * 46, left);

	// The rest fans out in front.
	float n = self.ch_gear + self.ch_gems + (self.ch_item != 0), i;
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
			if (r < 0.004 + th * 0.001) rar = RARITY_LEGENDARY;
			else if (r < 0.07 + th * 0.012) rar = RARITY_ACCURSED;
			else if (r < 0.5 + th * 0.03) rar = RARITY_ENCHANTED;
			if (i == 0)
				rar = max(rar, self.ch_rarity);
			it = (rar >= RARITY_LEGENDARY) ? Leg_Random() : Item_Create(Item_RandomBase(), rar);
		}
		else if (i < self.ch_gear + self.ch_gems)
			it = Gem_Random(0.15);
		else
			it = Item_Create(self.ch_item, min(self.ch_rarity, RARITY_ACCURSED));
		it.loot_kind = LOOT_ITEM;
		Loot_Place(it, o);
		if (it.it_rarity >= RARITY_ACCURSED)
			particle(o, '0 0 4', (it.it_rarity == RARITY_LEGENDARY) ? 111 : 145, 80);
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

void Chest_Lift()
{
	self.frame += 1;
	if (self.frame == 5)
	{
		sound(self, CHAN_ITEM, "misc/medkey.wav", 1, ATTN_NORM);
		particle(self.origin + '0 0 20', '0 0 5', self.ch_rarity >= RARITY_ACCURSED ? 145 : 111, 60);
		Chest_Give();
	}
	if (self.frame < CHEST_LIDFRAMES)
	{
		Think_In(0.05);
		return;
	}
	self.effects = 0;
	if (self.ch_rigged)
	{
		Team_Print("Something in the chest is ticking");
		self.count = 6;
		self.think = Chest_Tick;
		Think_In(0.1);
		return;
	}
	self.think = SUB_Null;
	self.nextthink = 0;
}

void Chest_Hit(entity attacker, float overkill, float heavy)
{
	if (attacker.classname != "player")
	{
		// Only heroes open things.
		self.health = 1;
		self.takedamage = DAMAGE_YES;
		return;
	}
	self.clickable = FALSE;
	self.colormod = self.qdc_tint;
	self.flash_until = 0;
	sound(self, CHAN_VOICE, "doors/meduse.wav", 1, ATTN_NORM);
	self.think = Chest_Lift;
	Think_In(0.05);
}

void Light_Update(entity e);
void qdc_chest()
{
	self.classname = "chest";
	setmodel(self, strcat("progs/qdc_chest", ftos(level_num ? level_num : 2), ".mdl"));
	self.scale = (self.ch_rarity >= RARITY_ACCURSED) ? 1.7 : 1.35;      // the good ones are big
	float w = 15 * self.scale;
	setsize(self, [-w, -w, 0], [w, w, 26 * self.scale]);
	self.solid = SOLID_BBOX;
	self.movetype = MOVETYPE_NONE;
	self.pvsflags = PVSF_IGNOREPVS;
	setorigin(self, self.origin);
	self.qdc_solidprop = TRUE;
	self.takedamage = DAMAGE_YES;
	self.clickable = TRUE;
	self.health = self.max_health = 1;
	self.th_die = Chest_Hit;
	self.netname = (self.ch_rarity >= RARITY_ACCURSED) ? "Great Chest" : "Chest";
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

void Decor_Is(string mdl, float mount, float deep, float wide, float bleeds)
{
	dk_model = mdl;
	dk_mount = mount;
	dk_deep = deep;
	dk_wide = wide;
	dk_body = bleeds;
}

// r: 0 to 1
void Decor_Pick(float lv, float r)
{
	if (lv == 1)
	{
		if (r < 0.24) Decor_Is("qdc_console", DECOR_FLOOR, 16, 22, FALSE);
		else if (r < 0.44) Decor_Is("qdc_pod", DECOR_FLOOR, 18, 15, FALSE);
		else if (r < 0.62) Decor_Is("qdc_drums", DECOR_FLOOR, 20, 18, FALSE);
		else if (r < 0.90) Decor_Is("qdc_fallen", DECOR_FLOOR, 14, 0, TRUE);
		else if (r < 0.95) Decor_Is("qdc_impaled", DECOR_FLOOR, 30, 10, TRUE);
		else Decor_Is("qdc_pile", DECOR_FLOOR, 30, 0, TRUE);
		return;
	}
	if (lv == 2)
	{
		if (r < 0.20) Decor_Is("qdc_gibbet", DECOR_HANG, 0, 0, FALSE);
		else if (r < 0.40) Decor_Is("qdc_skulls", DECOR_FLOOR, 24, 0, FALSE);
		else if (r < 0.54) Decor_Is("qdc_tomb", DECOR_FLOOR, 20, 22, FALSE);
		else if (r < 0.66) Decor_Is("qdc_stocks", DECOR_FLOOR, 18, 14, FALSE);
		else if (r < 0.76) Decor_Is("qdc_hung", DECOR_HANG, 0, 0, TRUE);
		else if (r < 0.86) Decor_Is("qdc_fallen", DECOR_FLOOR, 14, 0, TRUE);
		else if (r < 0.94) Decor_Is("qdc_impaled", DECOR_FLOOR, 30, 10, TRUE);
		else Decor_Is("qdc_skin", DECOR_FLOOR, 26, 24, TRUE);
		return;
	}
	if (lv == 3)
	{
		if (r < 0.10) Decor_Is("qdc_cross", DECOR_FLOOR, 12, 16, TRUE);
		else if (r < 0.23) Decor_Is("qdc_downcross", DECOR_FLOOR, 12, 16, TRUE);
		else if (r < 0.32) Decor_Is("qdc_xcross", DECOR_FLOOR, 12, 16, TRUE);
		else if (r < 0.43) Decor_Is("qdc_hung", DECOR_HANG, 0, 0, TRUE);
		else if (r < 0.51) Decor_Is("qdc_skin", DECOR_FLOOR, 26, 24, TRUE);
		else if (r < 0.60) Decor_Is("qdc_impaled", DECOR_FLOOR, 30, 10, TRUE);
		else if (r < 0.69) Decor_Is("qdc_pile", DECOR_FLOOR, 30, 0, TRUE);
		else if (r < 0.79) Decor_Is("qdc_crawler", DECOR_HANG, 0, 0, TRUE);      // out in the open, like the hanging ones
		else if (r < 0.82) Decor_Is("qdc_ribs", DECOR_FLOOR, 14, 0, FALSE);
		else if (r < 0.87) Decor_Is("qdc_tendrils", DECOR_FLOOR, 20, 0, TRUE);
		else if (r < 0.90) Decor_Is("qdc_sac", DECOR_FLOOR, 24, 0, TRUE);
		else Decor_Is("qdc_wallface", DECOR_WALL, 0, 0, TRUE);
		return;
	}
	if (r < 0.26) Decor_Is("qdc_obelisk", DECOR_FLOOR, 22, 16, FALSE);
	else if (r < 0.54) Decor_Is("qdc_charred", DECOR_FLOOR, 24, 12, TRUE);
	else if (r < 0.68) Decor_Is("qdc_skulls", DECOR_FLOOR, 24, 0, FALSE);
	else if (r < 0.80) Decor_Is("qdc_impaled", DECOR_FLOOR, 30, 10, TRUE);
	else if (r < 0.90) Decor_Is("qdc_gibbet", DECOR_HANG, 0, 0, FALSE);
	else Decor_Is("qdc_downcross", DECOR_FLOOR, 12, 16, TRUE);
}

void Decor_Calm()
{
	self.colormod = self.qdc_tint;
	self.flash_until = 0;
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
	Blood_Spray(org, dir, 60);
	for (i = 0; i < 7; i++)
		ThrowGib((i & 1) ? "progs/gib1.mdl" : ((i & 2) ? "progs/gib2.mdl" : "progs/gib3.mdl"), org, dir, 260);
	// What it was hanging on goes with it, but not the stain.
	setmodel(self, "progs/qdc_blood1.mdl");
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
		setsize(self, [-dk_wide, -dk_wide, 0], [dk_wide, dk_wide, 70]);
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
	Light_Update(self);
	self.abslight += (level_num == 3) ? 0.3 : 0.13;        // blood should show, even in the dark
}
