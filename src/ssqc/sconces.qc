// sconces.qc
// Torches in iron brackets. The old ones, on the north walls, were lit when the maps
// were made. These are hung when the level is put together, on the other walls too,
// and in both towns; src/csqc/fire.qc draws their flames, sparks and smoke, and
// src/csqc/glow.qc lights them. The model is by tools/make_props.py.

#define SCONCE_HIGH 72        // over the floor
#define SCONCE_BIG 1.6
#define SCONCE_TOWN_HIGH 48   // under the eaves
#define SCONCE_TOWN_BIG 1.2
#define SCONCE_LEVEL 60       // at most this many more in a level
#define SCONCE_TOWN 22

// One on a wall. way: out of the wall. lit: its light is in the map already.
void Sconce_Put(vector org, vector way, float lit)
{
	entity e = spawn();
	e.classname = "sconce";
	setmodel(e, "progs/qdc_sconce.mdl");
	e.frame = lit;
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NONE;
	e.pvsflags = PVSF_IGNOREPVS;
	e.effects = EF_NOSHADOW;
	e.angles = [0, vectoyaw(way), 0];
	e.scale = (level_num || place_num == PLACE_TOWER) ? SCONCE_BIG : SCONCE_TOWN_BIG;
	setorigin(e, org);
	e.drawflags = 6;
	e.abslight = 0.25;
	if (level_num)
		On_Wall(e, way * -1);
}

// What a wall is made of, where the last trace hit it
string Wall_Made()
{
	float s = getsurfacenearpoint(trace_ent, trace_endpos);
	return (s < 0) ? "" : getsurfacetexture(trace_ent, s);
}

float Wall_Suits(string t)
{
	switch (substring(t, 0, 4))
	{
	case "tec_": return FALSE;              // the outpost has lamps of its own
	case "vil_": return (t == "vil_timber" || t == "vil_castle" || t == "vil_wall");
	case "mar_": return (t == "mar_plank" || t == "mar_board");
	case "dun_": return (t != "dun_books" && t != "dun_door" && t != "dun_doorx" && t != "dun_crack");
	}
	return (t != "" && strstrofs(t, "door") < 0 && strstrofs(t, "crack") < 0 && t != "fle_eye");
}

// Is there a good piece of wall this way from here? from: 72 over the floor.
.float tor_row;
vector sconce_at, sconce_way;
string sconce_wall;
float Sconce_Fits(vector from, vector way, float far)
{
	vector side = [way_y, -way_x, 0], at, out;
	traceline(from, from + way * far, MOVE_NOMONSTERS, world);
	if (trace_fraction == 1 || trace_startsolid || fabs(trace_plane_normal_z) > 0.1 || trace_plane_normal * way > -0.7)
		return FALSE;
	if (trace_ent != world && trace_ent.classname != "room")
		return FALSE;                 // doors, covers, lifts
	at = trace_endpos;
	out = trace_plane_normal;
	// Flat to both sides, and for some way up and down
	float i, wide = level_num ? 15 : 10;
	for (i = 0; i < 4; i++)
	{
		vector o = at + out * 6 + ((i == 0) ? side * wide : ((i == 1) ? side * -wide : ((i == 2) ? [0, 0, level_num ? 34 : 18] : '0 0 -26')));
		traceline(at + out * 6, o, MOVE_NOMONSTERS, world);
		if (trace_fraction < 1)
			return FALSE;
		traceline(o, o - out * 12, MOVE_NOMONSTERS, world);
		if (trace_fraction == 1 || fabs(trace_fraction - 0.5) > 0.2)
			return FALSE;
	}
	// Not over a bed or a banner, and not next to another
	entity e;
	for (e = findradius(at, 90); e; e = e.chain)
		if (e.classname == "decor" || e.classname == "trap" || e.classname == "chest" || e.classname == "vendor")
			return FALSE;
	for (e = find(world, classname, "sconce"); e; e = find(e, classname, "sconce"))
		if (vlen(e.origin - at) < 300)
			return FALSE;
	// What it is made of comes last: finding that out goes through the whole map
	for (i = 0; i < 3; i++)
	{
		vector q = at + out * 6 + ((i == 0) ? '0 0 0' : ((i == 1) ? side * wide : side * -wide));
		traceline(q, q - out * 12, MOVE_NOMONSTERS, world);
		string made = Wall_Made();
		if (!Wall_Suits(made))
			return FALSE;
		if (!i)
			sconce_wall = made;
	}
	sconce_at = at;
	sconce_way = out;
	return TRUE;
}

// Always the same places for the same level: this must not use up Rnd(), or every
// level number would come out as another level than it did before.
float Sconce_Die(float x, float y)
{
	float h = sin(x * 12.9898 + y * 78.233) * 43758.5453;
	return h - floor(h);
}

void Sconces_Level()
{
	float i, x, y, d, n = 0, all = gd_w * gd_h;
	// Every tile once, but hopping about, so that they don't all end up in one corner
	for (i = 0; i < all && n < SCONCE_LEVEL; i++)
	{
		float t = (i * 7919) % all;
		x = t % gd_w;
		y = floor(t / gd_w);
		float k = Grid_At(x, y);
		if (k != '.' && k != ',' && k != '=')
			continue;
		d = floor(Sconce_Die(y, x + 7) * 3);           // west, east or north
		vector way = (d == 0) ? '-1 0 0' : ((d == 1) ? '1 0 0' : '0 1 0');
		if (!Grid_Solid(Grid_At(x + way_x, y + way_y)))
			continue;
		if (!Sconce_Fits(Grid_Pos(x, y) + [0, 0, SCONCE_HIGH], way, 44))
			continue;
		Sconce_Put(sconce_at, sconce_way, FALSE);
		n++;
	}
	dprint("sconces: ", ftos(n), "\n");
}

// The towns: on the houses, facing the street, then on the inside of the town wall.
// One row at a time, a moment apart: it is a lot of looking.
float sconce_sky;             // how high the sky is: nothing in a town is higher
void Sconces_Town()
{
	float x, d;
	for (x = -1640; x <= 1640 && self.count < SCONCE_TOWN; x += 38)
	{
		vector o = [x, self.tor_row, 40], way;
		if (pointcontents(o) != CONTENT_EMPTY)
			continue;
		traceline(o, o - '0 0 90', MOVE_NOMONSTERS, world);
		if (trace_fraction == 1 || trace_startsolid)
			continue;
		o = trace_endpos + [0, 0, SCONCE_TOWN_HIGH];
		traceline(o, o + '0 0 700', MOVE_NOMONSTERS, world);       // not indoors
		if (trace_fraction < 1 && trace_endpos_z < sconce_sky - 1)
			continue;
		for (d = 0; d < 3; d++)
		{
			way = (d == 0) ? '0 1 0' : ((d == 1) ? '-1 0 0' : '1 0 0');
			if (!Sconce_Fits(o, way, 70) || substring(sconce_wall, 0, 4) == "wod_")
				continue;
			if (sconce_wall == "vil_castle" && (!self.style || sconce_way * sconce_at > 0))
				continue;
			Sconce_Put(sconce_at, sconce_way, FALSE);
			self.count++;
			break;
		}
	}
	self.tor_row += 38;
	if (self.tor_row > 1640)
	{
		self.tor_row = -1640;
		self.style++;
	}
	if (self.style < 2 && self.count < SCONCE_TOWN)
		self.nextthink = time + 0.02;
	else
	{
		dprint("sconces: ", ftos(self.count), "\n");
		remove(self);
	}
}

// After everything else in the map is there
void Sconces_Think()
{
	if (level_num)
		Sconces_Level();
	else if (place_num == PLACE_TOWN || place_num == PLACE_MARROW)
	{
		float x, y;
		sconce_sky = 0;
		for (x = -1600; x <= 1600; x += 400)
			for (y = -1600; y <= 1600; y += 400)
				if (pointcontents([x, y, 40]) == CONTENT_EMPTY)
				{
					traceline([x, y, 40], [x, y, 740], MOVE_NOMONSTERS, world);
					sconce_sky = max(sconce_sky, trace_endpos_z);
				}
		self.tor_row = -1640;
		self.think = Sconces_Town;
		self.nextthink = time;
		return;
	}
	remove(self);
}

void Sconces_Soon()
{
	entity e = spawn();
	e.think = Sconces_Think;
	e.nextthink = time + 0.4;
}
