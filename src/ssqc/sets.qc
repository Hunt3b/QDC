// sets.qc
// Things that belong together. Each of the sets has four pieces; two or
// three of one set help each other, and all four do something nothing else in
// the game does. Three of the sets lie in the caves under the Tithewood, the
// fourth belongs to what walks about in it. The fifth is somewhere else.
//
// A piece is an ordinary item whose it_leg is 100 + set * 10 + piece, so packs
// and saved games need to know nothing about it.


.float set_ready, set_kills, set_seen;
.float ch_set;               // chests: holds a piece of this set

float Set_Of(float l) { return (l > 100) ? floor((l - 100) / 10) : 0; }

string Set_Name(float s)
{
	switch (s)
	{
	case SET_BARROW: return "The Barrow King's Rest";
	case SET_DROWNED: return "The Drowned Vestments";
	case SET_BURNER: return "The Charcoal Burner's Best";
	case SET_KEEPER: return "The Last Watch";
	case SET_HARNESS: return "The Gentleman's Harness";
	case SET_PARTY: return "The Winter Party";
	case SET_HOUSE: return "The Household of Vambrace";
	case SET_ACCOUNT: return "One, Passing Through";
	}
	return "The Shepherd's Keeping";
}

string Set_Piece(float l)
{
	switch (l)
	{
	case 110: return "The King's Shut Eyes";
	case 111: return "Coat of Coffin Nails";
	case 112: return "Hands That Were Folded";
	case 113: return "The Bell-Wire Ring";
	case 120: return "The Prior's Diving Hood";
	case 121: return "Habit of the Undertow";
	case 122: return "Lead Sandals";
	case 123: return "The Saint of Still Water";
	case 130: return "Soot Cowl";
	case 131: return "Tongs and Mittens";
	case 132: return "Clinker Boots";
	case 133: return "Ring of Slow Coals";
	case 140: return "Fleece, Still Warm";
	case 141: return "Shearing Gloves";
	case 142: return "The Tally Ring";
	case 150: return "The Lampblack Hood";
	case 151: return "Oilskin, Never Dry";
	case 152: return "Boots Full of Sand";
	case 153: return "A Piece of the Glass";
	case 160: return "The Rufter Hood";
	case 161: return "The Left Glove";
	case 162: return "The Lure Bag";
	case 163: return "The Varvel Ring";
	case 170: return "The Captain's Good Hat";
	case 171: return "Okoro's Bedroll, Worn as a Coat";
	case 172: return "Lindqvist's Climbing Boots";
	case 173: return "Fourteen Names on a String";
	case 180: return "The Steward's Visor";
	case 181: return "Gauntlets, Put On by Somebody Else";
	case 182: return "Sabatons Too Hot to Take Off";
	case 183: return "The Signet, Melted Shut";
	case 190: return "The Clerk's Eyeshade";
	case 191: return "The Ruled Coat";
	case 192: return "A Small, Neat Mark";
	case 193: return "The Red Ink Belt";
	}
	return "The Bell With No Tongue";
}

float Set_Base(float l)
{
	switch (l)
	{
	case 110: case 120: case 130: case 150: case 160: case 170: case 180: case 190: return ITEM_HELM;
	case 111: case 121: case 140: case 151: case 171: case 191: return ITEM_HAUBERK;
	case 112: case 131: case 141: case 161: case 181: return ITEM_GAUNTLETS;
	case 162: case 193: return ITEM_BELT;
	case 122: case 132: case 152: case 172: case 182: return ITEM_GREAVES;
	case 113: case 133: case 142: case 163: case 183: case 192: return ITEM_RING;
	}
	return ITEM_AMULET;
}

// What wearing n of a set gives, in words
string Set_Text(float s, float n)
{
	float k = item_power;
	switch (s * 10 + n)
	{
	case 12: return strcat("+5 armour, +", ftos(rint(20 * k)), " health, 20% poison resistance");
	case 13: return strcat("Whatever strikes you takes ", ftos(rint(30 * k)), " damage");
	case 14: return "Three barrow-lights circle you and burn what they touch";
	case 22: return strcat("+", ftos(rint(5 * k)), " cold damage, slows and freezes, 30% cold resistance");
	case 23: return "+2% life steal, +40% stamina";
	case 24: return "Every five seconds a black tide goes out from you";
	case 32: return strcat("+", ftos(rint(5 * k)), " fire damage, burns, 30% fire resistance");
	case 33: return "+8% attack speed, +6% move speed";
	case 34: return "You smoulder: whatever comes close catches fire";
	case 52: return strcat("+8% move speed, +", ftos(rint(26 * k)), " health, 10% to all resistances");
	case 53: return "+9% damage, +5 armour";
	case 54: return "A beam of light turns about you, and burns what it finds";
	case 62: return "+6% critical chance, +6% move speed";
	case 63: return "+10% damage, +30% stamina";
	case 64: return "Something hooded flies above you, and comes down on whatever is near";
	case 72: return strcat("+", ftos(rint(34 * k)), " health, 30% cold resistance");
	case 73: return "+6 armour, +40% stamina";
	case 74: return "Stand still and ice closes over you: you take half, and strike a fifth harder, until you move and it bursts. You are 10% slower";
	case 82: return strcat("+", ftos(rint(6 * k)), " fire damage, burns, 30% fire resistance");
	case 83: return "+9% attack speed, +6% critical chance";
	case 84: return "Below half your health you are alight: 30% more damage, and what is near you burns. Medkits give you half";
	case 92: return "+7% critical chance, 10% to all resistances";
	case 93: return "+16% damage, +1.5% life steal";
	case 94: return "Half of every wound is written down and paid over five seconds, and each kill strikes out a third of what you owe. A fifth of your health is the deposit";
	case 42: return "+8% damage, +4% critical chance, 20% lightning resistance";
	case 43: return strcat("+", ftos(rint(3 * k)), " health for every kill");
	}
	return "Every twelfth kill tolls the bell, and all who hear it stand still";
}

entity Set_Create(float l)
{
	entity it = Item_Create(Set_Base(l), RARITY_COMMON);
	vector st = Item_BaseStats(it.it_base);
	it.it_rarity = (l >= 170) ? RARITY_EPIC : RARITY_SET;
	it.it_ipow = item_power;
	it.it_rmul = 0;
	it.it_leg = l;
	it.af_dmg = it.af_spd = it.af_armor = it.af_hp = it.af_leech = it.af_move = it.af_crit = 0;
	it.af_fire = it.af_cold = it.af_pois = it.af_pow = 0;
	it.af_graft = it.af_stam = it.af_thorn = it.af_feast = 0;
	it.af_rfire = it.af_rcold = it.af_rpois = it.af_rstorm = it.af_rall = 0;
	it.it_dmg = rint(st_x * item_power) + ((it.it_base <= ITEM_GREAVES || it.it_base == ITEM_BELT) ? 2 : 0);
	it.it_curse = 0;
	it.it_g1 = it.it_g2 = it.it_g3 = 0;
	it.it_sock = Item_CanSocket(it) ? 1 : 0;
	switch (l)
	{
	case 110: it.af_hp = 24; it.af_crit = 3; break;
	case 111: it.af_hp = 30; it.af_thorn = 10; break;
	case 112: it.af_dmg = 7; it.af_armor = 1; break;
	case 113: it.af_dmg = 5; it.af_hp = 18; break;
	case 120: it.af_hp = 20; it.af_stam = 25; break;
	case 121: it.af_hp = 28; it.af_leech = 1; break;
	case 122: it.af_move = 7; it.af_stam = 20; break;
	case 123: it.af_cold = 4; it.af_dmg = 5; break;
	case 130: it.af_hp = 18; it.af_dmg = 5; break;
	case 131: it.af_spd = 7; it.af_dmg = 4; break;
	case 132: it.af_move = 8; it.af_armor = 1; break;
	case 133: it.af_fire = 4; it.af_crit = 3; break;
	case 140: it.af_hp = 34; it.af_armor = 1; break;
	case 141: it.af_dmg = 6; it.af_crit = 3; break;
	case 142: it.af_feast = 3; it.af_dmg = 5; break;
	case 143: it.af_hp = 26; it.af_dmg = 6; break;
	case 150: it.af_hp = 26; it.af_crit = 4; break;
	case 151: it.af_hp = 34; it.af_cold = 3; break;
	case 152: it.af_move = 9; it.af_stam = 25; break;
	case 153: it.af_dmg = 8; it.af_fire = 4; break;
	case 160: it.af_hp = 28; it.af_crit = 4; break;
	case 161: it.af_dmg = 9; it.af_armor = 2; break;
	case 162: it.af_hp = 30; it.af_feast = 4; it.af_stam = 20; break;
	case 163: it.af_crit = 4; it.af_spd = 6; break;
	case 170: it.af_hp = 34; it.af_crit = 4; break;
	case 171: it.af_hp = 44; it.af_cold = 4; break;
	case 172: it.af_armor = 3; it.af_stam = 30; break;
	case 173: it.af_dmg = 9; it.af_feast = 5; break;
	case 180: it.af_hp = 28; it.af_dmg = 6; break;
	case 181: it.af_dmg = 9; it.af_spd = 6; break;
	case 182: it.af_move = 9; it.af_fire = 5; break;
	case 183: it.af_fire = 5; it.af_crit = 5; break;
	case 190: it.af_crit = 6; it.af_hp = 24; break;
	case 191: it.af_hp = 38; it.af_armor = 3; break;
	case 192: it.af_dmg = 8; it.af_leech = 1; break;
	case 193: it.af_stam = 30; it.af_feast = 5; it.af_hp = 26; break;
	}
	it.af_fire = rint(it.af_fire * item_power);
	it.af_cold = rint(it.af_cold * item_power);
	it.af_hp = rint(it.af_hp * item_power);
	it.af_thorn = rint(it.af_thorn * item_power);
	it.af_feast = rint(it.af_feast * item_power);
	Item_BuildText(it, "", "");
	return it;
}

float Set_Wears(entity p, float l)
{
	entity e;
	for (e = findfloat(world, it_leg, l); e; e = findfloat(e, it_leg, l))
		if (e.classname == "invitem" && e.owner == p && e.it_equip)
			return TRUE;
	return FALSE;
}

float Set_Count(entity p, float s)
{
	float i, n = 0;
	for (i = 0; i < SET_PIECES; i++)
		n += Set_Wears(p, 100 + s * 10 + i);
	return n;
}

// The lines under a piece: all four by name, and what 2, 3 and 4 of them do.
// A # is one you wear, or a bonus you have; a ~ is one you don't.
string Set_Lines(entity it)
{
	float s = Set_Of(it.it_leg), i, l, n = 0;
	entity p = (it.classname == "invitem") ? it.owner : world;
	if (p)
		n = Set_Count(p, s);
	string d = strcat("=\n#", Set_Name(s), sprintf("  (%g of 4 worn)\n", n));
	for (i = 0; i < SET_PIECES; i++)
	{
		l = 100 + s * 10 + i;
		d = strcat(d, (p && Set_Wears(p, l)) ? "#  " : "~  ", Set_Piece(l), "\n");
	}
	for (i = 2; i <= SET_PIECES; i++)
		d = strcat(d, (n >= i) ? "#" : "~", sprintf("With %g: ", i), Set_Text(s, i), "\n");
	return d;
}

// Called while Player_RecalcStats is adding up.
void Set_Stats(entity p)
{
	float s, n, k = item_power;
	p.st_set = 0;
	for (s = 1; s <= SETS_ALL; s++)
	{
		n = Set_Count(p, s);
		if (n >= 2)
			switch (s)
			{
			case SET_BARROW: sarm += 5; shp += rint(20 * k); srpois += 20; break;
			case SET_DROWNED: scold += rint(5 * k); srcold += 30; break;
			case SET_BURNER: sfire += rint(5 * k); srfire += 30; break;
			case SET_SHEPHERD: sdmg += 8; scrit += 4; srstorm += 20; break;
			case SET_KEEPER: smove += 8; shp += rint(26 * k); srfire += 10; srcold += 10; srpois += 10; srstorm += 10; break;
			case SET_HARNESS: scrit += 6; smove += 6; break;
			case SET_PARTY: shp += rint(34 * k); srcold += 30; break;
			case SET_HOUSE: sfire += rint(6 * k); srfire += 30; break;
			case SET_ACCOUNT: scrit += 7; srfire += 10; srcold += 10; srpois += 10; srstorm += 10; break;
			}
		if (n >= 3)
			switch (s)
			{
			case SET_BARROW: sthorn += rint(30 * k); break;
			case SET_DROWNED: sleech += 2; sstam += 40; break;
			case SET_BURNER: sspd += 8; smove += 6; break;
			case SET_SHEPHERD: sfeast += rint(3 * k); break;
			case SET_KEEPER: sdmg += 9; sarm += 5; break;
			case SET_HARNESS: sdmg += 10; sstam += 30; break;
			case SET_PARTY: sarm += 6; sstam += 40; break;
			case SET_HOUSE: sspd += 9; scrit += 6; break;
			case SET_ACCOUNT: sdmg += 16; sleech += 1.5; break;
			}
		if (n >= 4)
			p.st_set = p.st_set | pow(2, s);
	}
}

// Somebody put a piece on or took one off: every piece they carry says so.
void Set_Reword(entity p)
{
	entity e;
	float s;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.owner == p && Set_Of(e.it_leg))
			Item_Describe(e);
	if (p.set_seen != p.st_set)
	{
		for (s = 1; s <= SETS_ALL; s++)
			if ((p.st_set & pow(2, s)) && !(p.set_seen & pow(2, s)) && time > 5)
			{
				centerprint(p, strcat(Set_Name(s), "\n\nis whole again\n", Set_Text(s, 4)));
				sound(p, CHAN_AUTO, "misc/secret.wav", 1, ATTN_NORM);
				particle(p.origin, '0 0 5', 111, 160);
			}
		p.set_seen = p.st_set;
	}
}

// A piece of this set that nobody here has yet. When they have them all, something
// purple instead.
entity Set_Find(float s)
{
	float i, n = 0, pick = 0;
	for (i = 0; i < SET_PIECES; i++)
		if (!findfloat(world, it_leg, 100 + s * 10 + i))
		{
			n++;
			if (random() * n < 1)
				pick = 100 + s * 10 + i;
		}
	return pick ? Set_Create(pick) : Item_Create(Item_RandomBase(), RARITY_ACCURSED);
}

// The set that belongs to this place
float Set_Home()
{
	if (place_num == PLACE_FAR)
		return SET_KEEPER;
	if (place_num >= PLACE_FELL)
		return SET_HARNESS;
	if (delve_on || place_num >= PLACE_MINE)
		return 0;
	return Place_Cave(place_num) ? place_num - PLACE_BARROW + 1 : SET_SHEPHERD;
}

// Whose piece it is, when something here has one
float Set_Here()
{
	// One in a while, one of the epic ones. (Nobody has beaten anything yet? Not even then.)
	if (Rare_May() && random() < 0.05)
		return Epic_Here();
	// Only the forest and its three caves, the Ebb and the Weathering have a set of their
	// own. Everywhere else, and a third of the time there too, it is a piece of any.
	if ((level_num && !Place_Cave(place_num)) || place_num >= PLACE_POST || random() < 0.33)
		return 1 + floor(random() * SETS);
	return Set_Home();
}

void Set_Announce(entity it)
{
	if (it.it_rarity != RARITY_SET && it.it_rarity != RARITY_EPIC)
		return;
	particle(it.origin, '0 0 5', (it.it_rarity == RARITY_EPIC) ? 44 : 56, 200);
	if (leg_rang == time)
	{
		// Out of the same chest as a legendary, which has rung already: say both
		Team_Print(strcat("A legendary falls\n\n", leg_told, "\nand ", strcat(it.netname, ", part of ", Set_Name(Set_Of(it.it_leg)))));
		return;
	}
	sound(it, CHAN_AUTO, "misc/secret.wav", 1, ATTN_NONE);
	Team_Print(strcat(it.netname, "\n\npart of ", Set_Name(Set_Of(it.it_leg))));
}

void Set_Drop(vector org, float s)
{
	entity it = Set_Find(s);
	Loot_Drop(it, org);
	Set_Announce(it);
}

// ---------------------------------------------------------------------------
// What a whole set does
// ---------------------------------------------------------------------------
.float set_touched, set_lights;
.entity beam;                // what somebody is turning: far.qc
void Shade_Make(entity p);    // fell.qc
entity Beam_Make(entity who, float z, float arms, float far, float rate, float dmg, float side);

void Set_BellToll(entity p)
{
	float i, a;
	sound(p, CHAN_AUTO, "qdc/bell.ogg", 1, 0.5);
	for (i = 0; i < 40; i++)
	{
		a = i * 0.157;
		particle(p.origin + [cos(a) * 60, sin(a) * 60, 0], [cos(a) * 9, sin(a) * 9, 0], 111, 6);
	}
	entity e = findradius(p.origin, 340), nx;
	while (e)
	{
		nx = e.chain;
		if (e.classname == "enemy" && e.health > 0 && e.takedamage)
		{
			if (e != boss)
				e.stun_until = max(e.stun_until, time + (e.qdc_elite ? 1.2 : 2.6));
			T_Damage(e, p, 15 + p.st_dmg * 1.1, FlatDir(p.origin, e.origin), 120, 0, FALSE);
		}
		e = nx;
	}
}

// One of the three: it only has to be seen, Set_Frame does the hurting.
void Light_Think()
{
	entity p = self.owner;
	self.nextthink = time + 0.05;
	if (p.classname != "player" || p.health <= 0 || !(p.st_set & pow(2, SET_BARROW)))
	{
		p.set_lights = FALSE;
		remove(self);
		return;
	}
	float a = time * 2.6 + self.count * 2.094;
	vector o = p.origin + [cos(a) * 92, sin(a) * 92, 14 + sin(time * 3 + self.count * 2) * 8];
	self.velocity = (o - self.origin) * 12;
	self.angles = [0, a * 57.3 + 90, 0];
	particle(self.origin, '0 0 0.6', (random() < 0.5) ? 250 : 254, 4);
}

void Light_Make(entity p, float n)
{
	entity e = spawn();
	e.owner = p;
	e.count = n;
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NOCLIP;
	setmodel(e, "progs/w_spike.mdl");
	setsize(e, '0 0 0', '0 0 0');
	setorigin(e, p.origin);
	e.scale = 1.6;
	e.effects = EF_FULLBRIGHT | (n ? 0 : EF_DIMLIGHT);
	e.think = Light_Think;
	e.nextthink = time + 0.05;
}

void Set_Kill(entity p)
{
	if (!(p.st_set & pow(2, SET_SHEPHERD)) || p.health <= 0)
		return;
	p.set_kills += 1;
	if (p.set_kills < 12)
		return;
	p.set_kills = 0;
	Set_BellToll(p);
}

// Every frame, for the hero in self.
void Set_Frame()
{
	entity e, nx;
	float i, a;
	if (!self.st_set)
		return;
	if ((self.st_set & pow(2, SET_KEEPER)) && !self.beam)
		Beam_Make(self, 6, 1, 310, 170, 10 * item_power, 1);
	if ((self.st_set & pow(2, SET_HARNESS)) && !self.shade)
		Shade_Make(self);
	if (self.st_set & pow(2, SET_BARROW))
	{
		if (!self.set_lights)
		{
			self.set_lights = TRUE;
			for (i = 0; i < 3; i++)
				Light_Make(self, i);
		}
		for (i = 0; i < 3; i++)
		{
			a = time * 2.6 + i * 2.094;
			vector o = self.origin + [cos(a) * 92, sin(a) * 92, 10 + sin(time * 3 + i * 2) * 8];
			if (time < self.light_time2)
				continue;
			e = findradius(o, 58);
			while (e)
			{
				nx = e.chain;
				if (e.classname == "enemy" && e.health > 0 && e.takedamage && time > e.set_touched)
				{
					e.set_touched = time + 0.7;
					particle(e.origin, '0 0 3', 250, 30);
					Fx_Apply(e, self, max(6, 6 * item_power), 0, 0, FALSE);
					T_Damage(e, self, 6 + self.st_dmg * 0.38, FlatDir(self.origin, e.origin), 90, 0, FALSE);
				}
				e = nx;
			}
		}
		if (time >= self.light_time2)
			self.light_time2 = time + 0.1;
	}
	if ((self.st_set & pow(2, SET_DROWNED)) && time > self.set_ready)
	{
		self.set_ready = time + (Leg_Nearest(self.origin + '0 0 10', 300) ? 5 : 0.4);
		if (self.set_ready > time + 1)
		{
			Frost_Nova(self, 270, max(12, self.st_cold));
			sound(self, CHAN_AUTO, "misc/h2ohit1.wav", 1, ATTN_NORM);
			e = findradius(self.origin, 270);
			while (e)
			{
				nx = e.chain;
				if (e.classname == "enemy" && e.health > 0 && e.takedamage)
					T_Damage(e, self, 10 + self.st_dmg * 0.65, FlatDir(self.origin, e.origin), 200, 0, FALSE);
				e = nx;
			}
		}
	}
	if ((self.st_set & pow(2, SET_BURNER)) && time > self.set_burn)
	{
		self.set_burn = time + 0.5;
		particle(self.origin + [crandom() * 14, crandom() * 14, -10], '0 0 4', 234, 8);
		if (vlen(self.velocity) > 60 && (self.flags & FL_ONGROUND))
			Patch_Leave(self, self.origin, 8 * item_power, 0, 2.4);
		e = findradius(self.origin, 150);
		while (e)
		{
			if (e.classname == "enemy" && e.health > 0 && e.takedamage)
				Fx_Apply(e, self, 6 * item_power + self.st_fire * 0.4, 0, 0, FALSE);
			e = e.chain;
		}
	}
}
