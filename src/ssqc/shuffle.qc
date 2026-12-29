// shuffle.qc
// The country round the towns looks the same on every visit, but what is in it
// doesn't: when a trip starts, packs of monsters, chests and omens are dealt out
// afresh over the open ground, and a few things happen that didn't last time.
//
// tools/town.py writes down who belongs to which pack and where there is room,
// well away from the roads in, the towns and the places that have a story:
// data/maps/<map>_spots.txt. What stands where in the map file is only the start.
//
// Going down a cave and coming back up is still the same trip: qdc_trip is what
// the dice were seeded with, and qdc_wood who is dead (campaign.qc). So everything
// is dealt out before the dead are taken away, and with dice of its own (Rnd).

#define SPOT_MAX 1100
#define PACK_MAX 64
#define PACK_ROAM 2600       // no pack goes further from its old haunts than this
#define PACK_APART 540       // from the middle of one pack to the next

float open_n;
float open_px[SPOT_MAX];
float open_py[SPOT_MAX];
float open_pz[SPOT_MAX];     // how high the ground is there
float open_used[SPOT_MAX];

vector Spot_At(float i) { return [open_px[i], open_py[i], open_pz[i] + 26]; }

// Nothing else is dealt out within r of here
void Spot_Take(vector o, float r)
{
	float i;
	for (i = 0; i < open_n; i++)
		if (FlatDist(Spot_At(i), o) < r)
			open_used[i] = TRUE;
}

// Is there room to stand here, on the ground, in the open and in sight of the middle?
float Shuffle_Room(vector o, vector middle, float half)
{
	vector lo = [-half, -half, -20], hi = [half, half, 40];
	tracebox(o, lo, hi, o, MOVE_NOMONSTERS, world);
	if (trace_startsolid || trace_allsolid)
		return FALSE;
	traceline(middle, o, MOVE_NOMONSTERS, world);
	if (trace_fraction < 1)
		return FALSE;
	traceline(o, o - '0 0 60', MOVE_NOMONSTERS, world);
	return trace_fraction < 1 && Contents_At(trace_endpos + '0 0 3') == CONTENT_EMPTY;
}

// A free spot; near o, if roam isn't 0. -1: none.
float Spot_Find(vector o, float roam)
{
	float n;
	for (n = 0; n < 60; n++)
	{
		float i = RndInt(open_n);
		if (!open_used[i] && (!roam || FlatDist(Spot_At(i), o) < roam)
			&& Shuffle_Room(Spot_At(i), Spot_At(i), 28))
			return i;
	}
	return -1;
}

// Not on top of anybody else who has been dealt out already, or of a chest
float Shuffle_Clear(entity e, vector o)
{
	entity q;
	for (q = findfloat(world, shuffle, SHUFFLE_MONSTER); q; q = findfloat(q, shuffle, SHUFFLE_MONSTER))
		if (q != e && q.shuffle_at && FlatDist(q.origin, o) < 44)
			return FALSE;
	for (q = findfloat(world, shuffle, SHUFFLE_CHEST); q; q = findfloat(q, shuffle, SHUFFLE_CHEST))
		if (q != e && FlatDist(q.origin, o) < 60)
			return FALSE;
	return TRUE;
}

void Shuffle_Stand(entity e, vector middle, vector from)
{
	float n;
	vector o = middle + from * 0.8;
	for (n = 0; n < 40; n++)
	{
		if (Shuffle_Room(o, middle, 24) && Shuffle_Clear(e, o))
			break;
		float a = Rnd() * 6.28, d = 40 + Rnd() * 200;
		o = middle + [cos(a) * d, sin(a) * d, 0];
	}
	e.shuffle_at = TRUE;
	if (n < 40 || !e.shuffle_pack)      // (no room after all: it stays where the map has it)
		setorigin(e, (n < 40) ? o : middle);
}

// Who the wood remembers as dead or opened still takes a place, and then goes.
void Shuffle_Gone(entity e)
{
	e.classname = "shuffle_gone";
	e.solid = SOLID_NOT;
}

// Things that weren't here last time
entity Shuffle_Spawn(vector o, void() what)
{
	entity e = spawn(), oself = self;
	setorigin(e, o);
	self = e;
	what();
	self = oself;
	return e;
}

float ev_mon, ev_lesser, ev_elite, ev_named;
void Event_Monster()
{
	self.qdc_mon = ev_mon;
	self.qdc_lesser = ev_lesser;
	self.qdc_elite = ev_elite;
	self.qdc_named = ev_named;
	qdc_monster();
}
void Event_Pack(vector o, float mon, float elite, float named, float friends)
{
	float i;
	ev_mon = mon;
	ev_elite = elite;
	ev_named = named;
	ev_lesser = FALSE;
	Shuffle_Stand(Shuffle_Spawn(o, Event_Monster), o, '0 0 0');
	ev_elite = ev_named = 0;
	ev_lesser = TRUE;
	for (i = 0; i < friends; i++)
	{
		float a = (i + Rnd()) * 6.28 / friends;
		Shuffle_Stand(Shuffle_Spawn(o, Event_Monster), o, [cos(a), sin(a), 0] * 130);
	}
}

float ev_rare, ev_gold;
void Event_Chest()
{
	self.ch_rarity = ev_rare;
	self.ch_gold = ev_gold;
	self.ch_gear = 1;
	self.ch_potions = 1;
	self.angles_y = 270;
	qdc_chest();
}

void Event_Grave()
{
	self.qdc_mon = ev_mon;
	self.wood_id = 0;
	if (Wood_Gone(self))
		remove(self);
	else
		qdc_trap_grave();
}

void Shuffle_Event2(float kind, vector o, float mon);     // events.qc
void Quests_Lay();                                        // quests.qc
#define EVENTS 8
void Shuffle_Event(float kind, vector o, float mon)
{
	float i;
	switch (kind)
	{
	case 0:       // somebody with a name, and company
		Event_Pack(o, mon, 0, 99, 4);
		break;
	case 1:       // a chest, and who found it first
		ev_rare = (Rnd() < 0.4) ? RARITY_LEGENDARY : RARITY_ENCHANTED;
		ev_gold = 90 + RndInt(60);
		Shuffle_Spawn(o - '0 0 26', Event_Chest);
		Event_Pack(o - '0 90 0', mon, 1, 0, 3);
		break;
	case 2:       // a chest with nobody near it, and bones all round
		ev_rare = 2;
		ev_gold = 50 + RndInt(50);
		Shuffle_Spawn(o - '0 0 26', Event_Chest);
		ev_mon = mon;
		for (i = 0; i < 3; i++)
		{
			vector g = o + [cos(i * 2.09 + 0.5), sin(i * 2.09 + 0.5), 0] * 105;
			if (Shuffle_Room(g, o, 16))
				Shuffle_Spawn(g - '0 0 2', Event_Grave);
		}
		break;
	default:
		Shuffle_Event2(kind, o, mon);
	}
}

void Shuffle_Go()
{
	shuffled = TRUE;
	string file = strcat("maps/", mapname, "_spots.txt");
	float f = Place_Random(place_num) ? -1 : fopen(file, FILE_READ), i, n = 0, c;
	if (f < 0)
		return;
	open_n = min(SPOT_MAX, stof(fgets(f)));
	string packs = strzone(fgets(f));
	for (i = 0; i < open_n; i++)
	{
		tokenize(fgets(f));
		open_px[i] = stof(argv(0));
		open_py[i] = stof(argv(1));
		open_pz[i] = stof(argv(2));
	}
	fclose(f);

	// Another trip, or back up from a cave?
	float trip = cvar("qdc_trip");
	if (!trip || cvar_string("qdc_wood") == "")
		trip = cvar("qdc_seed") ? cvar("qdc_seed") : 1 + floor(random() * 29990);
	cvar_set("qdc_trip", ftos(trip));
	Rnd_Seed(trip + place_num * 101);

	// The packs. The file lists monsters in the order the map has them.
	entity e, was;
	vector o;
	float to;
	vector pk_o[PACK_MAX];
	float pk_n[PACK_MAX];
	float pk_mon[PACK_MAX];
	float pk_last = 0;
	c = tokenize(packs);
	if (shuffle_count != c)
		dprint(sprintf("shuffle: %g monsters, but %s knows of %g\n", shuffle_count, file, c));
	for (n = 1; n <= c; n++)
	{
		e = findfloat(world, shuffle_n, n);
		if (!e)
			continue;
		i = e.shuffle_pack = min(PACK_MAX - 1, stof(argv(n - 1)));
		if (i)
		{
			pk_o[i] += e.origin;
			pk_n[i]++;
			if (!e.qdc_lesser || !pk_mon[i])
				pk_mon[i] = e.qdc_mon;
			pk_last = max(pk_last, i);
		}
		else
		{
			e.shuffle_at = TRUE;
			Spot_Take(e.origin, 300);
		}
	}
	strunzone(packs);
	for (i = 1; i <= pk_last; i++)
	{
		if (!pk_n[i])
			continue;
		vector old = pk_o[i] * (1 / pk_n[i]);
		to = Spot_Find(old, PACK_ROAM);
		if (to < 0)
			to = Spot_Find(old, 0);
		o = (to < 0) ? old : Spot_At(to);
		Spot_Take(o, PACK_APART);
		for (e = findfloat(world, shuffle_pack, i); e; e = findfloat(e, shuffle_pack, i))
			if (to < 0)
				e.shuffle_at = TRUE;
			else
				Shuffle_Stand(e, o, [e.origin_x - old_x, e.origin_y - old_y, 0]);
	}

	// Chests change places with each other, or turn up somewhere new.
	entity ct[PACK_MAX];
	vector at[PACK_MAX];
	n = 0;
	for (e = findfloat(world, shuffle, SHUFFLE_CHEST); e && n < PACK_MAX; e = findfloat(e, shuffle, SHUFFLE_CHEST))
	{
		ct[n] = e;
		at[n] = e.origin;
		n++;
	}
	for (i = 0; i < open_n; i++)     // packs may stand by a chest, but not on it
		open_used[i] = FALSE;
	for (i = 0; i < n; i++)
		Spot_Take(at[i], 260);
	for (i = n - 1; i > 0; i--)
	{
		c = RndInt(i + 1);
		vector t = at[i];
		at[i] = at[c];
		at[c] = t;
	}
	for (i = 0; i < n; i++)
	{
		o = at[i];
		if (Rnd() < 0.5)
		{
			c = Spot_Find('0 0 0', 0);
			for (e = findfloat(world, shuffle, SHUFFLE_MONSTER); e && c >= 0; e = findfloat(e, shuffle, SHUFFLE_MONSTER))
				if (FlatDist(e.origin, Spot_At(c)) < 60)
					c = -1;          // somebody is standing there: an old place, then
			if (c >= 0)
				o = Spot_At(c) - '0 0 26';
			Spot_Take(o, 260);
		}
		setorigin(ct[i], o);
		if (ct[i].classname == "chest")
		{
			Light_Update(ct[i]);
			ct[i].abslight += 0.12;
		}
	}

	for (e = findfloat(world, shuffle, SHUFFLE_OMEN); e; e = findfloat(e, shuffle, SHUFFLE_OMEN))
	{
		c = Spot_Find('0 0 0', 0);
		if (c >= 0)
			setorigin(e, Spot_At(c));
	}

	// And what else is going on: clear of the packs
	if (pk_last)
	{
		for (e = findfloat(world, shuffle, SHUFFLE_MONSTER); e; e = findfloat(e, shuffle, SHUFFLE_MONSTER))
			Spot_Take(e.origin, 330);
		if (place_num != PLACE_TOWN)
			Delve_Mouths(2 + RndInt(2));
		// Every kind once before any comes twice
		float ev[EVENTS];
		for (i = 0; i < EVENTS; i++)
			ev[i] = i;
		for (i = EVENTS - 1; i > 0; i--)
		{
			c = RndInt(i + 1);
			n = ev[i];
			ev[i] = ev[c];
			ev[c] = n;
		}
		n = (place_num == PLACE_TOWN) ? 2 + RndInt(2) : 4 + RndInt(3);
		for (i = 0; i < n; i++)
		{
			to = Spot_Find('0 0 0', 0);
			if (to < 0 || !Shuffle_Room(Spot_At(to), Spot_At(to), 40))
				continue;
			Spot_Take(Spot_At(to), 1100);
			c = ev[i];
			if (c == 7 && place_num < PLACE_FELL)        // (no such rock down here)
				c = 0;
			if (cvar("qt_event"))        // (for testing: only this kind)
				c = cvar("qt_event");
			Shuffle_Event(c, Spot_At(to), pk_mon[1 + RndInt(pk_last)]);
		}
	}

	// Now those who aren't here any more can go.
	for (e = find(world, classname, "shuffle_gone"); e; e = was)
	{
		was = find(e, classname, "shuffle_gone");
		remove(e);
	}
	Quests_Lay();
}
