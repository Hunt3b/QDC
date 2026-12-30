// hoard.qc
// The large chest at the end of a place. Every dungeon has one, so do the better corners of
// the country, and one comes up out of the floor where a boss has died. How much is in one
// is in bounty.qc. In a map: "qdc_chest" with "ch_hoard" "1", "2" or "3".

// Something this hero can use, and of a few of those the one that would help them most.
#define HOARD_TRIES 4
entity Hoard_Piece(entity p, float rarity)
{
	entity it, best = world;
	float i, g, bg = 0, cls;
	for (i = 0; i < HOARD_TRIES; i++)
	{
		do
		{
			g = Item_RandomBase();
			cls = Item_ForClass(g);
		} while (cls && cls != p.qdc_class);
		it = Item_Create(g, rarity);
		g = Inv_Gain(p, it);
		if (!best || g > bg)
		{
			if (best)
				remove(best);
			best = it;
			bg = g;
		}
		else
			remove(it);
	}
	return best;
}

float hoard_n;
vector hoard_at;             // where Hoard_Fits found room
void Hoard_Lay(entity it)
{
	// Two rows in front of it, from the middle outwards
	float row = hoard_n % 2, k = floor(hoard_n / 2);
	k = ceil(k / 2) * ((k % 2) ? 1 : -1);
	makevectors([0, self.angles_y, 0]);
	vector org = self.origin, o = org + v_forward * (66 + row * 36) + v_right * (k * 38 + row * 16) + '0 0 10';
	hoard_n++;
	traceline(org + '0 0 14', o, MOVE_NOMONSTERS, self);
	if (trace_fraction < 1)
		o = trace_endpos - normalize(o - org) * 16;
	it.loot_kind = LOOT_ITEM;
	loot_by = self.ch_by;
	Loot_Place(it, o);
	loot_by = world;
	if (it.it_rarity >= RARITY_ACCURSED)
		particle(o, '0 0 4', (it.it_rarity == RARITY_LEGENDARY) ? 111 : 145, 80);
	Legend_Falls(it);
	Set_Announce(it);
}

// Called by Chest_Give, when the gold and the medkits have been handed out
void Hoard_Give()
{
	float k = self.ch_hoard, i, n = 0, was = item_power, rar;
	entity p;
	hoard_n = 0;
	item_power = Threat_Loot(Threat() + HOARD_BETTER);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (!p.qdc_class || p.health <= 0)
			continue;
		// One for everybody at the end of a dungeon. Elsewhere it's one, and perhaps another.
		if (n && k == HOARD_CORNER && random() > HOARD_CORNER_MORE)
			continue;
		rar = (!n || random() < 0.5 + 0.4 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED;
		n++;
		Hoard_Lay(Hoard_Piece(p, rar));
		Dry_Set(Dry() + 1);
	}
	if (Legend_Roll(Hoard_Legend(k)))
		Hoard_Lay(Leg_Random());
	if (Set_Roll(Hoard_Set(k)))
		Hoard_Lay(Set_Find(Set_Here()));
	n = (k == HOARD_CORNER) ? 1 : 2;
	for (i = 0; i < n; i++)
		Hoard_Lay(Gem_Random(0.15 + k * 0.15));
	if (random() < Hoard_Launcher(k))
		Hoard_Lay(Item_Create(ITEM_GRENADES + floor(random() * 2.99), RARITY_ACCURSED));
	item_power = was;
}

// What makes a chest one of these. qdc_chest calls it.
void Hoard_Ready()
{
	self.ch_rarity = RARITY_ACCURSED;
	self.ch_gear = self.ch_gems = self.ch_item = self.ch_rigged = 0;
	self.ch_gold = Hoard_Gold(self.ch_hoard) * (1 + run_num * 0.35);
	self.ch_potions = (self.ch_hoard == HOARD_BOSS) ? 2 : 1;
	self.ch_rockets = 4;
}

void Hoard_Think()
{
	// Up through the floor, in a second
	self.m_f += 1;
	setorigin(self, self.origin + '0 0 5');
	particle(self.origin + '0 0 40', '0 0 2', 145, 12);
	self.nextthink = time + 0.1;
	if (self.m_f < 10)
		return;
	self.clickable = TRUE;
	self.think = SUB_Null;
	self.nextthink = 0;
}

// Somewhere near here where it fits, with solid floor to stand in front of it
float Hoard_Fits(vector o, vector from)
{
	traceline(from, o + '0 0 30', MOVE_NOMONSTERS, world);
	if (trace_fraction < 1)
		return FALSE;
	tracebox(o + '0 0 40', '-36 -36 0', '36 36 40', o - '0 0 60', MOVE_NOMONSTERS, world);
	if (trace_startsolid || trace_allsolid || trace_fraction == 1 || trace_plane_normal_z < 0.9 || fabs(trace_endpos_z - o_z) > 40)
		return FALSE;
	vector at = trace_endpos;
	if (pointcontents(at + '0 0 4') != CONTENT_EMPTY)
		return FALSE;
	traceline(at + '0 -70 30', at + '0 -70 -20', MOVE_NOMONSTERS, world);
	if (trace_fraction == 1 || trace_startsolid || pointcontents(trace_endpos + '0 0 4') != CONTENT_EMPTY)
		return FALSE;
	hoard_at = at;
	return TRUE;
}

void Hoard_Rise(vector org, float kind)
{
	float i, a, d, ok = FALSE;
	entity e, oself = self;
	vector o;
	traceline(org + '0 0 8', org - '0 0 600', MOVE_NOMONSTERS, world);
	vector floor_at = trace_endpos;
	for (d = 130; d < 420 && !ok; d += 48)
		for (i = 0; i < 12 && !ok; i++)
		{
			a = (i * 30 + 90) * M_PI / 180;
			o = floor_at + [cos(a) * d, sin(a) * d, 0];
			ok = Hoard_Fits(o, floor_at + '0 0 30');
		}
	if (!ok)
	{
		dprint("hoard: no room\n");
		hoard_at = floor_at;
	}
	e = spawn();
	setorigin(e, hoard_at);
	e.ch_hoard = kind;
	e.angles_y = 270;
	self = e;
	wood_skip = TRUE;
	qdc_chest();
	wood_skip = FALSE;
	self.clickable = FALSE;
	setorigin(self, self.origin - '0 0 50');
	self.think = Hoard_Think;
	self.nextthink = time + 1.6;
	sound(self, CHAN_AUTO, "doors/stndr1.wav", 1, ATTN_NORM);
	self = oself;
}
