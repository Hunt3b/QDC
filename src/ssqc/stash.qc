// stash.qc
// The chest in Hallowmere where every hero can leave gear. It is one chest to look at,
// but each player only ever sees their own things in it. What is in it is part of the
// hero: it travels in parm_string and is written to the saved game with the pack
// (campaign.qc, save.qc), as lines that begin with "T|".
//
// Its things are entities like those in a pack, of the class "stashitem". Nothing that
// looks through a pack finds them, so they don't count as worn or carried.

#define STASH_AT '-212 -532 0'
#define STASH_NEAR 70

void Save_Soon();             // save.qc
.float stash_told;            // the owner's screen knows of this one

float Stash_Fits(entity p, float gx, float gy, entity it)
{
	if (gx < 0 || gy < 0 || gx + it.it_w > STASH_W || gy + it.it_h > STASH_H)
		return FALSE;
	entity e;
	for (e = find(world, classname, "stashitem"); e; e = find(e, classname, "stashitem"))
		if (e.owner == p && e != it && gx < e.it_gx + e.it_w && e.it_gx < gx + it.it_w && gy < e.it_gy + e.it_h && e.it_gy < gy + it.it_h)
			return FALSE;
	return TRUE;
}

string Stash_Save(entity p)
{
	string s = "";
	entity e;
	for (e = find(world, classname, "stashitem"); e; e = find(e, classname, "stashitem"))
		if (e.owner == p)
			s = strcat(s, "T|", Item_Save(e), "\n");
	return s;
}

float Stash_Load(entity p, string s)
{
	if (substring(s, 0, 2) != "T|")
		return FALSE;
	entity e = Item_Load(p, substring(s, 2, -1));
	if (e)
	{
		e.classname = "stashitem";
		e.it_equip = 0;
	}
	return TRUE;
}

void Stash_Clear(entity p)
{
	entity e, nx;
	for (e = find(world, classname, "stashitem"); e; e = nx)
	{
		nx = find(e, classname, "stashitem");
		if (e.owner == p)
			remove(e);
	}
}

float Stash_Open(entity p) { return p.shop && p.shop.qdc_kind == VENDOR_STASH; }

// Everything has to be looked at again: the chest was opened, or what you wear changed
// and with it what the things in there are worth to you.
void Stash_Untold(entity p)
{
	entity e;
	for (e = find(world, classname, "stashitem"); e; e = find(e, classname, "stashitem"))
		if (e.owner == p)
			e.stash_told = FALSE;
}

void Stash_Tell(entity p, entity e)
{
	e.stash_told = TRUE;
	if (clienttype(p) != CLIENTTYPE_REAL)
		return;
	string cmp = Inv_Compare(p, e);
	if (Inv_Sent(p, e, cmp))
		return;
	Evt_Begin(EVT_STASH_ITEM);
	WriteShort(MSG_MULTICAST, num_for_edict(e));
	WriteByte(MSG_MULTICAST, e.it_base);
	WriteByte(MSG_MULTICAST, Rarity_Shown(e));
	WriteByte(MSG_MULTICAST, e.it_gx);
	WriteByte(MSG_MULTICAST, e.it_gy);
	WriteByte(MSG_MULTICAST, e.it_w);
	WriteByte(MSG_MULTICAST, e.it_h);
	WriteString(MSG_MULTICAST, e.netname);
	WriteString(MSG_MULTICAST, e.it_desc);
	WriteString(MSG_MULTICAST, cmp);
	Evt_End(p);
}

// Put something in, at that place if it is free there, or else wherever there is room.
void Stash_Put(entity p, entity it, float gx, float gy)
{
	if (!Stash_Open(p) || p.health <= 0 || it.classname != "invitem" || it.owner != p)
		return;
	if (it.it_equip == SLOT_WEAPON)
	{
		centerprint(p, "You're holding that");
		return;
	}
	float ok = Stash_Fits(p, gx, gy, it), x, y;
	for (y = 0; y < STASH_H && !ok; y++)
		for (x = 0; x < STASH_W && !ok; x++)
			if (Stash_Fits(p, x, y, it))
			{
				gx = x;
				gy = y;
				ok = TRUE;
			}
	if (!ok)
	{
		centerprint(p, strcat("No room for ", it.netname, "\nYour chest is full"));
		return;
	}
	it.classname = "stashitem";
	it.it_equip = 0;
	it.it_gx = gx;
	it.it_gy = gy;
	it.stash_told = FALSE;
	Item_Describe(it);
	sound(p, CHAN_ITEM, "weapons/lock4.wav", 1, ATTN_NORM);
	Inv_Changed(p);
	Save_Soon();
}

// Dragged to another place in the chest. What lies there changes places with it, or makes
// room somewhere else, as in the pack (Inv_Move). On top of two things it goes nowhere.
void Stash_Move(entity p, entity it, float gx, float gy)
{
	if (!Stash_Open(p) || p.health <= 0 || it.classname != "stashitem" || it.owner != p)
		return;
	entity e, o = world;
	float ox = it.it_gx, oy = it.it_gy, x, y;
	gx = bound(0, floor(gx), STASH_W - it.it_w);
	gy = bound(0, floor(gy), STASH_H - it.it_h);
	if (gx == ox && gy == oy)
		return;
	for (e = find(world, classname, "stashitem"); e; e = find(e, classname, "stashitem"))
		if (e.owner == p && e != it && gx < e.it_gx + e.it_w && e.it_gx < gx + it.it_w && gy < e.it_gy + e.it_h && e.it_gy < gy + it.it_h)
		{
			if (o)
				return;
			o = e;
		}
	it.it_gx = gx;
	it.it_gy = gy;
	if (o)
	{
		float ok = Stash_Fits(p, ox, oy, o);
		if (ok)
		{
			o.it_gx = ox;
			o.it_gy = oy;
		}
		for (y = 0; y < STASH_H && !ok; y++)
			for (x = 0; x < STASH_W && !ok; x++)
				if (Stash_Fits(p, x, y, o))
				{
					o.it_gx = x;
					o.it_gy = y;
					ok = TRUE;
				}
		if (!ok)
		{
			// Nowhere to go: everything stays where it was
			it.it_gx = ox;
			it.it_gy = oy;
			return;
		}
		o.stash_told = FALSE;
	}
	it.stash_told = FALSE;             // Stash_Think tells their screen
	Save_Soon();
}

// Into the pack, at that place if it is free there, or else wherever there is room.
void Stash_Take(entity p, entity it, float gx, float gy)
{
	if (!Stash_Open(p) || p.health <= 0 || it.classname != "stashitem" || it.owner != p)
		return;
	float x = it.it_gx, y = it.it_gy, there = Inv_Fits(p, gx, gy, it.it_w, it.it_h, it);
	if (!Inv_Give(p, it, FALSE))
	{
		it.it_gx = x;
		it.it_gy = y;
		centerprint(p, strcat("No room for ", it.netname, "\nYour pack is full"));
		return;
	}
	if (there)
	{
		it.it_gx = gx;
		it.it_gy = gy;
	}
	Evt_Begin(EVT_STASH_GONE);
	WriteShort(MSG_MULTICAST, num_for_edict(it));
	Evt_End(p);
	sound(p, CHAN_ITEM, "weapons/lock4.wav", 1, ATTN_NORM);
	Inv_Changed(p);
	Save_Soon();
}

// Whoever walks up to it has it open. A few things at a time go to their screen.
void Stash_Think()
{
	self.nextthink = time + 0.05;
	entity p, e, lid = self.enemy;
	float busy = FALSE, n;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		float d = FlatDist(p.origin, self.origin);
		if (p.shop == self && (d > 130 || p.health <= 0))
			Shop_Close(p);
		else if (!p.shop && d < STASH_NEAR && p.health > 0 && p.qdc_class)
		{
			p.shop = self;
			sound(lid, CHAN_VOICE, "qdc/chest.ogg", 0.7, ATTN_NORM);
			for (e = find(world, classname, "stashitem"); e; e = find(e, classname, "stashitem"))
				if (e.owner == p)
					e.sent_as = "";
			Stash_Untold(p);
			Shop_Send(p, self);
		}
		if (p.shop != self)
			continue;
		busy = TRUE;
		n = isbackbuffered(p) ? 16 : 0;        // (what they were sent last has to get there first)
		for (e = find(world, classname, "stashitem"); e && n < 16; e = find(e, classname, "stashitem"))
			if (e.owner == p && !e.stash_told)
			{
				Stash_Tell(p, e);
				n++;
			}
	}
	if (time > self.pain_finished)
	{
		self.pain_finished = time + 0.1;
		lid.frame = bound(0, lid.frame + (busy ? 1 : -1), 6);
	}
}

// Called for the town only
void Stash_Spawn()
{
	entity c = spawn(), v = spawn();
	c.classname = "stash";
	setmodel(c, "progs/qdc_chest2.mdl");
	c.scale = 1.7;
	c.colormod = '0.7 0.66 0.6';         // (the shine in it is meant for darker places)
	c.angles = '0 270 0';
	setsize(c, '-25 -25 0', '25 25 44');
	c.solid = SOLID_BBOX;
	c.movetype = MOVETYPE_NONE;
	c.pvsflags = PVSF_IGNOREPVS;
	c.qdc_solidprop = TRUE;
	c.takedamage = DAMAGE_NO;
	setorigin(c, STASH_AT);
	Light_Update(c);
	c.abslight += 0.05;

	// Its name, and what the players' screens open
	v.classname = "vendor";
	v.qdc_kind = VENDOR_STASH;
	v.enemy = c;
	setmodel(v, "progs/player.mdl");
	setsize(v, VEC_HULL_MIN, VEC_HULL_MAX);
	setorigin(v, STASH_AT + '0 0 26');
	v.SendEntity = Vendor_Send;
	v.SendFlags = 1;
	v.pvsflags = PVSF_IGNOREPVS;
	v.think = Stash_Think;
	v.nextthink = time + 1;
}
