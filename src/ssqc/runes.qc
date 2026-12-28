// runes.qc
// What is made at Skarhold and nowhere else: weapons, bone and pelts with one
// rune in them, and the rune does something no other thing in the game does.
// Only the mountain and what lies under it gives them up (Rune_Here). And the
// three epic sets, which are scattered wider and thinner than the others.
//
// A rune is a number in it_rune, saved with the item (campaign.qc). What a hero
// wears of them is st_rune, 1 bit each: two of the same are no better than one.

#define RUNE_GAP 0.9          // no more thunder than this
#define RUNE_WARD 10          // seconds between two blows that are turned

string Rune_Name(float r)
{
	switch (r)
	{
	case RUNE_ISA: return "Isa, the ice";
	case RUNE_THURS: return "Thurs, the thunder";
	case RUNE_HAGAL: return "Hagal, the hail";
	case RUNE_TYR: return "Tyr, the first blow";
	case RUNE_ALGIZ: return "Algiz, the shield";
	case RUNE_FEHU: return "Fehu, the blood";
	}
	return "Ur, the bull";
}

string Rune_Suffix(float r)
{
	switch (r)
	{
	case RUNE_ISA: return "of Isa";
	case RUNE_THURS: return "of Thurs";
	case RUNE_HAGAL: return "of Hagal";
	case RUNE_TYR: return "of Tyr";
	case RUNE_ALGIZ: return "of Algiz";
	case RUNE_FEHU: return "of Fehu";
	}
	return "of Ur";
}

string Rune_Text(float r)
{
	switch (r)
	{
	case RUNE_ISA: return "Ice grows on whatever you strike. The fifth blow shatters it";
	case RUNE_THURS: return "Heavy and critical blows bring down lightning";
	case RUNE_HAGAL: return "Every heavy attack is followed by hail";
	case RUNE_TYR: return "Whatever isn't hurt yet, you strike twice as hard";
	case RUNE_ALGIZ: return strcat("Once every ", ftos(RUNE_WARD), " seconds a blow does nothing to you");
	case RUNE_FEHU: return "Below a third of your health, a tenth of what you deal comes back to you";
	}
	return "5% more damage for each enemy close to you, up to five";
}

// Which ones go in what
float Rune_For(float kind)
{
	if (kind == SLOT_WEAPON)
		return RUNE_ISA + floor(random() * 3.99);
	return RUNE_ALGIZ + floor(random() * 2.99);
}

// For the rack at the smith's: what each of the four fights with, those who are here first
float Rune_Weapon(float n)
{
	entity p;
	float i = 0;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class && i++ == n)
			return ITEM_RUNEAXE + p.qdc_class - 1;
	return ITEM_RUNEAXE + n;
}

float Rune_Base()
{
	float n = 0, cls = 1 + floor(random() * 4);
	entity p;
	if (random() < 0.4)
		return (random() < 0.5) ? ITEM_TALISMAN : ITEM_PELT;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class)
		{
			n++;
			if (random() * n < 1)
				cls = p.qdc_class;
		}
	return ITEM_RUNEAXE + cls - 1;
}

entity Rune_Create(float base, float rarity)
{
	entity it = Item_Create(base, max(RARITY_ENCHANTED, min(rarity, RARITY_ACCURSED)));
	it.it_rune = Rune_For(it.it_kind);
	if (it.it_kind == SLOT_WEAPON && !it.it_sock)
		it.it_sock = 1;
	Item_BuildText(it, "", Rune_Suffix(it.it_rune));
	return it;
}

// Is this where they come from?
float Rune_Here() { return Place_North(place_num); }

void Rune_Drop(vector o, float n)
{
	float i;
	for (i = 0; i < n; i++)
		Loot_Drop(Rune_Create(Rune_Base(), (random() < 0.25 + 0.3 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED), o + [crandom() * 40, crandom() * 30, 0]);
}

// Something has died there. rank: as Loot_EnemyDrop
void Rune_May(vector o, float rank)
{
	if (Rune_Here() && random() < By(rank, 0.004 * Party_Loot(), 0.004 * Party_Loot(), 0.04, 0.2) * autocvar_qdc_loot)
		Rune_Drop(o, 1);
}

// ---------------------------------------------------------------------------
// The epic sets
// ---------------------------------------------------------------------------
float Epic_Here()
{
	if (Place_North(place_num))
		return SET_PARTY;
	if (Place_Burnt(place_num))
		return SET_HOUSE;
	return SET_ACCOUNT;
}

void Epic_Drop(vector o, float chance)
{
	if (random() < chance * autocvar_qdc_rare)
		Set_Drop(o, Epic_Here());
}

// ---------------------------------------------------------------------------
// Hailstones. Seen falling, and then felt.
// ---------------------------------------------------------------------------
void Hail_Land()
{
	entity by = self.owner, e, nx;
	vector o = self.pw_to;
	particle(o + '0 0 4', '0 0 3', 44, 40);
	sound(self, CHAN_AUTO, "qdc/icebreak.ogg", 0.5, ATTN_NORM);
	if (by.classname == "player")
	{
		rune_busy = TRUE;
		e = findradius(o, 84);
		while (e)
		{
			nx = e.chain;
			if (e.classname == "enemy" && e.health > 0 && e.takedamage)
			{
				Hit_Elements(0, max(2, by.st_cold * 0.5), 0, FALSE);
				T_Damage(e, by, self.mi_damage, FlatDir(o, e.origin), 60, 0, FALSE);
				Hit_Clear();
			}
			e = nx;
		}
		rune_busy = FALSE;
	}
	remove(self);
}

void Hail_Drop(entity by, vector o, float dmg, float delay)
{
	traceline(o + '0 0 20', o - '0 0 120', MOVE_NOMONSTERS, by);
	if (trace_fraction == 1 || trace_startsolid)
		return;
	entity e = spawn();
	e.owner = by;
	e.pw_to = trace_endpos;
	e.mi_damage = dmg;
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NOCLIP;
	setmodel(e, "progs/qdc_shard.mdl");
	e.scale = 1.5;
	e.abslight = 0.6;
	e.angles = '80 0 0';
	e.velocity = '0 0 -620';
	setorigin(e, trace_endpos + '0 0 620' * delay);
	e.think = Hail_Land;
	e.nextthink = time + delay;
}

void Rune_Heavy(entity p, vector dir)
{
	if (!(p.st_rune & RUNE_BIT(RUNE_HAGAL)))
		return;
	entity t = Leg_Nearest(p.origin + '0 0 10' + dir * 110, 260);
	vector o = t ? t.origin : p.origin + dir * 150;
	float i;
	for (i = 0; i < 6; i++)
		Hail_Drop(p, o + [crandom() * 80, crandom() * 80, 0], 6 + p.st_dmg * 0.32, 0.35 + i * 0.13);
}

// ---------------------------------------------------------------------------
// From T_Damage. A hero strikes a monster: how hard, after all?
// ---------------------------------------------------------------------------
.float rune_ice, rune_icetime, rune_next, rune_crowd, rune_look, rune_ward, rune_fehu;

float Rune_Strikes(entity e, entity p, float damage, float heavy)
{
	if (p.st_set & pow(2, SET_PARTY))
		if (p.fort_until > time)
			damage = damage * 1.2;
	if ((p.st_set & pow(2, SET_HOUSE)) && p.health < p.max_health * 0.5)
		damage = damage * 1.3;
	if (!p.st_rune)
		return damage;
	if (p.st_rune & RUNE_BIT(RUNE_UR))
		damage = damage * (1 + 0.05 * p.rune_crowd);
	if ((p.st_rune & RUNE_BIT(RUNE_FEHU)) && p.health < p.max_health * 0.34 && p.health > 0 && time > p.rune_fehu)
	{
		p.rune_fehu = time + 0.35;             // however fast the blows come
		Leech_Heal(p, damage * 0.1);
	}
	if (rune_busy)
		return damage;
	if ((p.st_rune & RUNE_BIT(RUNE_TYR)) && e.health >= e.max_health)
	{
		damage = damage * 2;
		sound(e, CHAN_AUTO, "weapons/tink1.wav", 1, ATTN_NORM);
		particle(e.origin + '0 0 10', '0 0 2', 254, 30);
	}
	if ((p.st_rune & RUNE_BIT(RUNE_THURS)) && heavy && time > p.rune_next)
	{
		p.rune_next = time + RUNE_GAP;
		te_lightning2(e, e.origin + '0 0 260', e.origin);
		sound(e, CHAN_AUTO, "ambience/thunder1.wav", 0.8, ATTN_NORM);
		Boom_Rune(e.origin, p, 8 + p.st_dmg * 0.7, 105, 0.05);
	}
	if ((p.st_rune & RUNE_BIT(RUNE_ISA)) && time > e.rune_icetime)
	{
		e.rune_icetime = time + 0.25;
		e.rune_ice += 1;
		e.fx_cold_until = max(e.fx_cold_until, time + 1.5);
		particle(e.origin + '0 0 8', '0 0 1', 44, 8 * e.rune_ice);
		if (e.rune_ice >= 5)
		{
			e.rune_ice = 0;
			sound(e, CHAN_AUTO, "qdc/icebreak.ogg", 1, ATTN_NORM);
			Debris_Throw(e.origin + '0 0 10', '14 14 14', 6, '0.7 0.95 1.35', '0 0 1', 160);
			Boom_Rune(e.origin, p, 12 + p.st_dmg * 1.3, 95, 0.05);
		}
	}
	return damage;
}

// A blast that is neither fire nor anybody's blow
void Boom_RuneThink()
{
	entity by = self.owner, e, nx;
	if (by.classname == "player")
	{
		rune_busy = TRUE;
		e = findradius(self.origin, self.mi_radius + 60);
		while (e)
		{
			nx = e.chain;
			if (e.classname == "enemy" && e.health > 0 && e.takedamage && FlatDist(BoxNearest(e, self.origin), self.origin) < self.mi_radius)
				T_Damage(e, by, self.mi_damage, FlatDir(self.origin, e.origin), 90, 0, FALSE);
			e = nx;
		}
		rune_busy = FALSE;
	}
	remove(self);
}
void Boom_Rune(vector o, entity by, float dmg, float r, float delay)
{
	entity e = spawn();
	e.owner = by;
	e.mi_damage = dmg;
	e.mi_radius = r;
	setorigin(e, o);
	e.think = Boom_RuneThink;
	e.nextthink = time + delay;
}

// From T_Damage. Something strikes a hero: how much is left of it? -1 = nothing at all.
float Rune_Takes(entity p, entity by, float damage)
{
	if ((p.st_rune & RUNE_BIT(RUNE_ALGIZ)) && time > p.rune_ward && damage > p.max_health * 0.04)
	{
		p.rune_ward = time + RUNE_WARD;
		sound(p, CHAN_AUTO, "weapons/ric2.wav", 1, ATTN_NORM);
		particle(p.origin + '0 0 10', '0 0 1', 44, 50);
		p.colormod = '2 3 5';
		p.flash_until = time + 0.15;
		return -1;
	}
	if (p.fort_until > time && (p.st_set & pow(2, SET_PARTY)))
		damage = damage * 0.5;
	if ((p.st_set & pow(2, SET_ACCOUNT)) && by != p)
	{
		p.owed += damage * 0.5;
		p.owed_rate = p.owed / 5;
		damage = damage * 0.5;
	}
	return damage;
}

// Every frame, for the hero in self
.vector fort_at;
.float fort_since, owed_next, house_next;
void Rune_Frame()
{
	entity e;
	if ((self.st_rune & RUNE_BIT(RUNE_UR)) && time > self.rune_look)
	{
		self.rune_look = time + 0.3;
		self.rune_crowd = 0;
		e = findradius(self.origin, 210);
		while (e)
		{
			if (e.classname == "enemy" && e.health > 0 && self.rune_crowd < 5)
				self.rune_crowd += 1;
			e = e.chain;
		}
		if (self.rune_crowd >= 3)
			particle(self.origin + '0 0 -14', '0 0 1', 73, 3 * self.rune_crowd);
	}
	// The Winter Party: whoever stands still is dug in
	if (self.st_set & pow(2, SET_PARTY))
	{
		if (FlatDist(self.origin, self.fort_at) > 34)
		{
			if (self.fort_until > time)
			{
				Frost_Nova(self, 210, max(10, self.st_cold));
				sound(self, CHAN_AUTO, "qdc/icebreak.ogg", 1, ATTN_NORM);
				Debris_Throw(self.origin, '20 20 14', 8, '0.7 0.95 1.35', '0 0 1', 170);
			}
			self.fort_at = self.origin;
			self.fort_since = time;
			self.fort_until = 0;
		}
		else if (time > self.fort_since + 1.2)
		{
			if (!self.fort_until)
				sound(self, CHAN_AUTO, "qdc/icecrack.ogg", 0.8, ATTN_NORM);
			self.fort_until = time + 0.3;
			particle(self.origin + [cos(time * 5) * 26, sin(time * 5) * 26, -16], '0 0 1', 44, 5);
			particle(self.origin - [cos(time * 5) * 26, sin(time * 5) * 26, 16], '0 0 1', 44, 5);
		}
	}
	// The Household of Vambrace: alight, once it goes badly
	if ((self.st_set & pow(2, SET_HOUSE)) && self.health < self.max_health * 0.5 && time > self.house_next)
	{
		self.house_next = time + 0.4;
		particle(self.origin + [crandom() * 12, crandom() * 12, crandom() * 14], '0 0 4', 234, 14);
		e = findradius(self.origin, 150);
		while (e)
		{
			if (e.classname == "enemy" && e.health > 0 && e.takedamage)
				Fx_Apply(e, self, 7 * item_power + self.st_fire * 0.5, 0, 0, FALSE);
			e = e.chain;
		}
	}
	// One, Passing Through: what was written down is paid
	if (self.owed > 0 && time > self.owed_next)
	{
		self.owed_next = time + 0.5;
		float pay = min(self.owed, max(1, self.owed_rate * 0.5));
		self.owed -= pay;
		if (!(self.st_set & pow(2, SET_ACCOUNT)))
			self.owed = 0;           // (they took it off: it is all due now)
		particle(self.origin + '0 0 10', '0 0 -0.4', 73, 6);
		dmg_dot = TRUE;
		T_Damage(self, world, pay, '0 0 0', 0, 0, FALSE);
		dmg_dot = FALSE;
	}
}

void Rune_Kill(entity p)
{
	if (p.owed > 0)
	{
		p.owed = p.owed * 0.7;
		p.owed_rate = p.owed / 5;
	}
}
