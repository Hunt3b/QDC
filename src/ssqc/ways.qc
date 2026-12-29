// ways.qc
// Getting about above ground: roads that lead off the edge of the map, cave
// mouths, the places you come in by, and what is written on the signposts.
// The team travels together, like through a portal, but nobody is taken by
// surprise: somebody has to stand there a moment.

float Fell_Open();           // fell.qc
float Vendor_Send(entity to, float sendflags);     // vendor.qc
.float qdc_to;               // PLACE_*

// Map entity, several for each way in: where the team stands when it comes
// from the place qdc_to.
void qdc_arrive()
{
	self.classname = "arrive";
	self.solid = SOLID_NOT;
}

entity Way_Start()
{
	entity e;
	for (e = find(world, classname, "arrive"); e; e = find(e, classname, "arrive"))
		if (e.qdc_to == came_from && !Spot_Occupied(e.origin))
			return e;
	return world;
}

#define WAY_WAIT 11          // tenths of a second

void Way_Think()
{
	entity p = Player_Near(self.origin, self.height);
	float a, i;
	self.nextthink = time + 0.1;
	if (level_ending)
		return;
	if (self.qdc_to == PLACE_MARROW && place_num == PLACE_TOWN && !(deeds & DEED_MARROW))
		return;              // the carter won't go where he hasn't been
	if (self.qdc_to == PLACE_FAR && Lamps_Lit() < 3)
		return;
	if (self.qdc_to == PLACE_FELL && place_num == PLACE_TOWN && !Fell_Open())
		return;
	if (place_num == PLACE_ASH && self.qdc_to == PLACE_HALLS)
	{
		if (!Keep_Open())
			return;
		if (deeds & DEED_HALLS)
		{
			// Somebody has already fought their way up. The stair is clear
			self.qdc_to = PLACE_ROOST;
			self.message = "the top of the castle";
		}
	}
	if (Mon_AudienceAt(self.origin, 900))
		for (i = 0; i < 2; i++)
		{
			a = random() * 6.283;
			particle(self.origin + [cos(a) * self.height * 0.7, sin(a) * self.height * 0.7, -20 + random() * 10], '0 0 1', 6 + floor(random() * 4), 2);
		}
	if (!p)
	{
		self.count = 0;
		self.trap_state = TRUE;      // nobody leaves by the way they came without stepping away from it
		return;
	}
	if (time < self.pain_finished || !self.trap_state)
		return;
	if (!p.qdc_class || boss)
	{
		self.pain_finished = time + 3;
		centerprint(p, boss ? "It will not let you go" : "Choose a class first:\nclick one of the cards, or press 1 to 4");
		return;
	}
	self.count += 1;
	if (self.count == 1)
		centerprint(p, strcat("To ", self.message, "\n\nstay here to go on"));
	if (self.count < WAY_WAIT + 4)
		return;
	Team_Print(strcat("To ", self.message));
	sound(p, CHAN_AUTO, Place_Cave(self.qdc_to) ? "doors/stndr1.wav" : "misc/r_tele1.wav", 0.7, ATTN_NONE);
	Level_Goto(self.qdc_to, FALSE, 1.2);
}

// Map entity. Keys: qdc_to (where), message (its name), height (how near).
void qdc_way()
{
	self.classname = "way";
	self.solid = SOLID_NOT;
	self.pain_finished = time + 4;       // you've only just come out of it
	self.think = Way_Think;
	self.nextthink = time + 1;
}

// ---------------------------------------------------------------------------
// The way home: in every town but Hallowmere there is a portal back to its square.
// ---------------------------------------------------------------------------
void Home_Think()
{
	float i, a;
	Way_Think();
	if (level_ending)
	{
		if (next_level == PLACE_TOWN && self.count > WAY_WAIT)
			by_portal = TRUE;
		return;
	}
	if (!Mon_AudienceAt(self.origin, 1000))
		return;
	for (i = 0; i < 2; i++)
	{
		a = time * 4 + i * 3.1416;
		particle(self.origin + [cos(a) * 40, sin(a) * 40, -20 + random() * 56], '0 0 1', 145, 3);
	}
}

float Home_Fits(vector o)
{
	entity e;
	traceline(o + '0 0 40', o - '0 0 80', MOVE_NOMONSTERS, world);
	if (trace_startsolid || trace_fraction == 1 || trace_plane_normal_z < 0.9 || Contents_At(trace_endpos + '0 0 3') != CONTENT_EMPTY)
		return FALSE;
	o = trace_endpos;
	tracebox(o + '0 0 30', '-52 -52 -26', '52 52 60', o + '0 0 30', MOVE_NORMAL, world);
	if (trace_startsolid || trace_allsolid)
		return FALSE;
	for (e = findradius(o, 150); e; e = e.chain)
		if (e.classname == "vendor" || e.classname == "way" || e.classname == "arrive" || e.classname == "chest" || e.classname == "note" || (e.classname == "townsfolk" && FlatDist(e.origin, o) < 90))
			return FALSE;
	return TRUE;
}

// near: about where. It takes the nearest place with room for it.
void Home_Portal(vector near)
{
	float r, a;
	vector o;
	entity e, v;
	for (r = 0; r < 700; r += 32)
		for (a = 0; a < 6.28; a += 0.3927)
		{
			o = near + [cos(a) * r, sin(a) * r, 0];
			if (!Home_Fits(o))
				continue;
			traceline(o + '0 0 40', o - '0 0 80', MOVE_NOMONSTERS, world);
			o = trace_endpos + '0 0 24';
			e = spawn();
			e.classname = "way";
			e.solid = SOLID_NOT;
			e.movetype = MOVETYPE_NOCLIP;
			setmodel(e, "progs/qdc_whorl.mdl");
			e.scale = 0.62;
			e.colormod = '1.1 0.75 1.8';
			e.effects = EF_FULLBRIGHT | EF_DIMLIGHT;
			e.avelocity = '0 -90 0';
			e.pvsflags = PVSF_IGNOREPVS;
			setorigin(e, o);
			e.qdc_to = PLACE_TOWN;
			e.message = "Hallowmere";
			e.height = 58;                // (all of what turns there)
			e.pain_finished = time + 3;
			e.think = Home_Think;
			e.nextthink = time + 0.5;
			// Its name, and its mark on the map
			v = spawn();
			v.classname = "homename";
			v.qdc_kind = VENDOR_PORTAL;
			setmodel(v, "progs/player.mdl");
			setsize(v, VEC_HULL_MIN, VEC_HULL_MAX);
			setorigin(v, o);
			v.SendEntity = Vendor_Send;
			v.SendFlags = 1;
			v.pvsflags = PVSF_IGNOREPVS;
			dprint(sprintf("portal home at %v\n", o));
			return;
		}
	dprint("no room for a portal home\n");
}

// The middle of the town, or beside whoever lives there
void Home_Place()
{
	entity e, w = self;
	vector o = (town_min + town_max) * 0.5;
	if (place_num == PLACE_MARROW || place_num == PLACE_FELL)
	{
		for (e = find(world, classname, "townsfolk"); e; e = find(e, classname, "townsfolk"))
			if (e.qdc_kind == ((place_num == PLACE_FELL) ? 10 : FOLK_REEVE))
				o = e.origin;
	}
	else
		for (e = find(world, classname, "townsfolk"); e; e = find(e, classname, "townsfolk"))
			if (In_Town(e.origin))
				o_z = e.origin_z;
	Home_Portal(o);
	remove(w);
}

void Home_Soon()
{
	if (place_num != PLACE_MARROW && place_num != PLACE_FELL && place_num != PLACE_RIME && place_num != PLACE_ASH && place_num != PLACE_PANS)
		return;
	precache_model("progs/qdc_whorl.mdl");
	entity e = spawn();
	e.think = Home_Place;
	e.nextthink = time + 1.2;
}

// Map entity: somebody painted this on a board. Key: message.
void Sign_Think()
{
	self.nextthink = time + 0.3;
	entity p = Player_Near(self.origin, 80);
	if (!p)
	{
		self.count = 0;
		return;
	}
	if (self.count)
		return;
	self.count = 1;
	centerprint(p, self.message);
}
void qdc_sign()
{
	self.solid = SOLID_NOT;
	self.think = Sign_Think;
	self.nextthink = time + 1;
}

// Map entity: a thread of smoke.
void Smoke_Think()
{
	self.nextthink = time + 0.15;
	if (!Mon_AudienceAt(self.origin, 900))
	{
		self.nextthink = time + 1;
		return;
	}
	particle(self.origin + [crandom() * 6, crandom() * 6, 0], [0.4 + crandom() * 0.3, 0, 3.5], 4 + floor(random() * 4), 3);
	if (random() < 0.15)
		particle(self.origin, '0 0 3', 234, 2);
}
void qdc_smoke()
{
	self.think = Smoke_Think;
	self.nextthink = time + 1 + random();
}
