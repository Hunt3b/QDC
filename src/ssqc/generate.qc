// generate.qc
// Builds a new random level every time one starts.
//
// The map file for a level is only a kit: rooms and wall sections made by
// tools/rooms.py, sitting in a workshop nobody sees. Gen_Level:
//   1. grows a tree of cells from the start and picks the way out, far away
//   2. puts two or three locked doors on the way there, and hides each key or
//      switch in the part you can already reach, so it can always be finished
//   3. adds shortcuts (never past a lock) and secret rooms behind cracked walls
//   4. deals a room into every cell and copies its model there
//   5. fills the rooms with monsters, traps, crates and treasure
//
// Knobs (console variables):
//   qdc_rooms       how many rooms, 1 = normal, 0.5 = half
//   qdc_density     how many monsters, 1 = normal, 0 = none at all
//   qdc_seed        0 = different every time; any other number always gives
//                   the same levels

var float autocvar_qdc_rooms = 1;
var float autocvar_qdc_density = 1;
var float autocvar_qdc_seed = 0;

float cell_used[CELLS_MAX];     // part of the level
float cell_from[CELLS_MAX];     // the cell it was reached from, -1 = the start
float cell_deep[CELLS_MAX];     // steps from the start
float cell_region[CELLS_MAX];   // how many locks lie between the start and here
float cell_kids[CELLS_MAX];
float cell_role[CELLS_MAX];
#define ROLE_PLAIN 0
#define ROLE_START 1
#define ROLE_EXIT 2
#define ROLE_KEY 3              // holds what opens lock number cell_lock
#define ROLE_VAULT 4            // treasure in a dead end
#define ROLE_SECRET 5
#define ROLE_BOSS 6
#define ROLE_GUARD 7            // sealed fight before the way out
float cell_lock[CELLS_MAX];
float cell_named[CELLS_MAX];
float tile_used[GRID_MAX];
float tile_keep[GRID_MAX];      // stays free of anything solid, so there's always a way past

float lock_n;                   // locks on this level
float key_cell[6];               // where what opens it is kept
float lock_kind[6];             // 1 silver key, 2 gold key, 3 switch, 4 guardians
float gen_start, gen_exit, gen_done;
string gen_marks;
float plan_drawn;               // from a drawn plan (places.qc), not grown at random

float Plan_Drawn();
float Place_Room(float c, float links);
string Place_Pack(float c);
void Place_Dress(float c);
void Plan_Loops();
void Hops_From(float from, float open);
float hops[];

// --- random numbers of our own, so a seed always gives the same level --------
// (Three small generators added together, so the numbers stay small enough
// for QuakeC's floats to hold exactly.)
float rnd_a, rnd_b, rnd_c;
void Rnd_Seed(float n)
{
	rnd_a = 1 + n % 30000;
	rnd_b = 1 + (n * 7 + 1000) % 30000;
	rnd_c = 1 + (n * 13 + 5000) % 30000;
}
float Rnd()
{
	rnd_a = (rnd_a * 171) % 30269;
	rnd_b = (rnd_b * 172) % 30307;
	rnd_c = (rnd_c * 170) % 30323;
	return (rnd_a / 30269 + rnd_b / 30307 + rnd_c / 30323) % 1;
}
float RndInt(float n) { return min(n - 1, floor(Rnd() * n)); }

float Cell_X(float c) { return c % cw; }
float Cell_Y(float c) { return floor(c / cw); }

// The neighbour in direction d (0 east, 1 north, 2 west, 3 south), -1 = edge
float Cell_Next(float c, float d)
{
	float x = Cell_X(c), y = Cell_Y(c);
	if (d == 0) return (x + 1 < cw) ? c + 1 : -1;
	if (d == 1) return (y + 1 < ch) ? c + cw : -1;
	if (d == 2) return x ? c - 1 : -1;
	return y ? c - cw : -1;
}

float Link_Get(float a, float b)
{
	if (b == a + 1) return cell_e[a];
	if (b == a - 1) return cell_e[b];
	return (b > a) ? cell_n[a] : cell_n[b];
}
void Link_Set(float a, float b, float v)
{
	if (b == a + 1) cell_e[a] = v;
	else if (b == a - 1) cell_e[b] = v;
	else if (b > a) cell_n[a] = v;
	else cell_n[b] = v;
}

// --- the plan ----------------------------------------------------------------
float Plan_Try()
{
	float i, c, d, n, rows = Place_Hall(level_num) ? ch - 2 : ch;
	for (i = 0; i < cw * ch; i++)
	{
		cell_used[i] = cell_deep[i] = cell_region[i] = cell_kids[i] = cell_role[i] = cell_lock[i] = cell_named[i] = cell_place[i] = 0;
		cell_e[i] = cell_n[i] = cell_secret[i] = 0;
		cell_from[i] = -1;
		cell_room[i] = -1;
	}
	float want = 18 + level_deep * 2;
	if (level_num == 4) want = 21;
	if (delve_on)
		want = (delve_mouth < 0) ? 16 : 11 + min(3, delve_floor);
	want = bound(6, rint(want * autocvar_qdc_rooms), cw * rows - 3);

	gen_start = RndInt(cw);
	cell_used[gen_start] = TRUE;
	cell_role[gen_start] = ROLE_START;
	float have = 1, last = gen_start, tries = 0;
	while (have < want && tries < 4000)
	{
		tries++;
		// Mostly carry on from the newest room, so there are long ways round.
		c = last;
		if (Rnd() < 0.42)
			c = RndInt(cw * rows);
		if (!cell_used[c] || (c == gen_start && cell_kids[c] > 1))
		{
			last = RndInt(cw * rows);
			continue;
		}
		n = Cell_Next(c, RndInt(4));
		if (n < 0 || cell_used[n] || Cell_Y(n) >= rows)
		{
			if (Rnd() < 0.3)
				last = RndInt(cw * rows);
			continue;
		}
		cell_used[n] = TRUE;
		cell_from[n] = c;
		cell_deep[n] = cell_deep[c] + 1;
		cell_kids[c] += 1;
		Link_Set(c, n, LINK_WAY);
		have++;
		last = n;
	}
	if (have < want)
		return FALSE;

	// The way out: a dead end as deep as possible. On the last level it has
	// to be right below the boss's hall.
	float best = -1;
	for (i = 0; i < cw * rows; i++)
	{
		if (!cell_used[i] || cell_kids[i] || i == gen_start)
			continue;
		if (Place_Hall(level_num) && (Cell_Y(i) != rows - 1 || Cell_X(i) > cw - 2))
			continue;
		if (best < 0 || cell_deep[i] > cell_deep[best])
			best = i;
	}
	lock_n = (level_num == 1) ? 2 : 3;
	if (delve_on)
		lock_n = 1 + (delve_mouth < 0 || delve_floor > 1);
	if (best < 0 || cell_deep[best] < lock_n + 2)
		return FALSE;
	gen_exit = best;
	cell_role[best] = Place_Hall(level_num) ? ROLE_PLAIN : ROLE_EXIT;

	// Locks on the way there, spread out. The last door is sealed by a fight.
	float dist = cell_deep[best], k, far = 0;
	float order = RndInt(6);
	lock_kind[1] = (order < 2) ? 1 : ((order < 4) ? 3 : 2);
	lock_kind[2] = (order % 2) ? ((lock_kind[1] == 1) ? 2 : 1) : ((lock_kind[1] == 3) ? 2 : 3);
	if (lock_n == 1 && Rnd() < 0.4)
		lock_kind[1] = 3;
	if (lock_n == 2 && lock_kind[1] != 3 && lock_kind[2] != 3)
		lock_kind[2] = 3;
	for (k = 3; k > 0; k--)
		if (lock_kind[1] != k && lock_kind[2] != k)
			lock_kind[3] = k;
	for (k = lock_n; k >= 1; k--)
	{
		// the cell just past lock k
		far = max(k + 1, rint(dist * k / (lock_n + 0.4)));
		c = best;
		while (cell_deep[c] > far)
			c = cell_from[c];
		cell_lock[c] = k;
		Link_Set(c, cell_from[c], LINK_DOOR);
	}
	float seal = (!Place_Hall(level_num) && Link_Get(best, cell_from[best]) == LINK_WAY);

	// Regions: count the locks back to the start.
	for (i = 0; i < cw * rows; i++)
	{
		if (!cell_used[i])
			continue;
		n = 0;
		for (c = i; c >= 0; c = cell_from[c])
			if (cell_lock[c])
				n++;
		cell_region[i] = n;
	}

	// A home for each key or switch: the best dead end of the region before.
	for (k = 1; k <= lock_n; k++)
	{
		float top = -1, score = -1;
		for (i = 0; i < cw * rows; i++)
		{
			if (!cell_used[i] || cell_region[i] != k - 1 || cell_role[i] || cell_lock[i] || i == gen_exit)
				continue;
			float s = Rnd() * 3 + (cell_kids[i] ? 0 : 5) + cell_deep[i] * 0.5;
			if (s > score)
			{
				score = s;
				top = i;
			}
		}
		if (top < 0)
			return FALSE;
		cell_role[top] = ROLE_KEY;
		// cell_lock says which door a cell is behind; keep the key's number apart
		cell_named[top] = -k;
	}
	if (seal && cell_role[cell_from[best]] == ROLE_PLAIN)
	{
		cell_role[cell_from[best]] = ROLE_GUARD;
		Link_Set(best, cell_from[best], LINK_DOOR);
	}

	// Shortcuts and big open halls, but never past a lock.
	for (i = 0; i < cw * rows; i++)
	{
		for (d = 0; d < 2; d++)
		{
			n = Cell_Next(i, d);
			if (n < 0 || !cell_used[i] || !cell_used[n] || Cell_Y(n) >= rows || cell_region[i] != cell_region[n])
				continue;
			if (cell_role[i] == ROLE_EXIT || cell_role[n] == ROLE_EXIT || cell_role[i] == ROLE_GUARD || cell_role[n] == ROLE_GUARD)
				continue;
			float l = Link_Get(i, n);
			if (l == LINK_NONE && Rnd() < 0.3)
				l = LINK_WAY;
			if (l == LINK_WAY)
			{
				float r = Rnd();
				if (r < 0.34 && cell_role[i] != ROLE_START && cell_role[n] != ROLE_START)
					l = LINK_OPEN;
				else if (r > 0.86)
					l = LINK_DOOR;
			}
			Link_Set(i, n, l);
		}
	}

	// Secret rooms in the gaps, behind cracked walls.
	float hidden = 0;
	for (tries = 0; tries < 200 && hidden < (delve_on ? 1 : 2 + (level_num > 2)); tries++)
	{
		c = RndInt(cw * rows);
		n = Cell_Next(c, RndInt(4));
		if (n < 0 || !cell_used[c] || cell_secret[c] || cell_used[n] || Cell_Y(n) >= rows || cell_role[c] == ROLE_EXIT)
			continue;
		cell_used[n] = TRUE;
		cell_secret[n] = TRUE;
		cell_role[n] = ROLE_SECRET;
		cell_region[n] = cell_region[c];
		cell_from[n] = c;
		Link_Set(c, n, LINK_CRACK);
		hidden++;
	}

	// Dead ends with nothing in them yet get treasure.
	for (i = 0; i < cw * rows; i++)
		if (cell_used[i] && !cell_kids[i] && cell_role[i] == ROLE_PLAIN && i != gen_exit)
			cell_role[i] = ROLE_VAULT;

	if (Place_Hall(level_num))
	{
		c = gen_exit + cw;
		cell_role[c] = cell_role[c + 1] = cell_role[c + cw] = cell_role[c + cw + 1] = ROLE_BOSS;
		Link_Set(gen_exit, c, LINK_DOOR);
		cell_region[c] = lock_n;
	}
	return TRUE;
}

// --- dealing out the rooms -----------------------------------------------------
float room_dealt[KIT_MAX];

// The sides of a cell that lead somewhere, as in kit_mask
float Cell_Links(float c)
{
	float d, m = 0;
	for (d = 0; d < 4; d++)
	{
		float n = Cell_Next(c, d);
		if (n >= 0 && Link_Get(c, n) != LINK_NONE)
			m += pow(2, d);
	}
	return m;
}

float Cell_Open(float c)
{
	float d;
	for (d = 0; d < 4; d++)
	{
		float n = Cell_Next(c, d);
		if (n >= 0 && Link_Get(c, n) == LINK_OPEN)
			return TRUE;
	}
	return FALSE;
}

float Cell_Corridor(float c) { return substring(kit_name[cell_room[c]], 0, 2) == "-c"; }

float bitcount(float m)
{
	m = floor(m + 0.5);
	return (m & 1) + ((m & 2) ? 1 : 0) + ((m & 4) ? 1 : 0) + ((m & 8) ? 1 : 0);
}

float gen_bosskind;
void Plan_Rooms()
{
	float i, r, bossr = -1, plain = 0;
	gen_bosskind = 1 + RndInt(delve_on ? 7 : 8);       // horrors.qc
	if (autocvar_qdc_boss)
		gen_bosskind = autocvar_qdc_boss;
	for (r = 0; r < kit_n; r++)
	{
		room_dealt[r] = 0;
		if (kit_name[r] == ((gen_bosskind == HZ_FURNACE && level_num == 4) ? "boss" : "boss2"))
			bossr = r;
		else if (kit_name[r] == "boss" || kit_name[r] == "boss2")
			continue;
		else if (kit_name[r] != "+")
			plain++;
	}
	for (i = 0; i < cw * ch; i++)
	{
		if (cell_role[i] == ROLE_BOSS || !cell_used[i])
			continue;
		float best = -1, score = 999;
		float links = Cell_Links(i), open = Cell_Open(i);
		if (plan_drawn && (r = Place_Room(i, links)) >= 0)
		{
			cell_room[i] = r;
			room_dealt[r] += 1;
			continue;
		}
		// What sort of place: a corridor, an odd-shaped room or a hall.
		float sort = Rnd(), role = cell_role[i], corr = 0;
		if (plan_drawn)
			corr = 9;                   // the plan says it's a passage
		else if (role == ROLE_PLAIN && links != 1 && links != 2 && links != 4 && links != 8)
			corr = open ? 0.25 : 0.62;
		sort = (sort < corr) ? 1 : ((Rnd() < (open ? 0.25 : 0.6)) ? 2 : 0);
		for (r = 0; r < plain; r++)
		{
			float is = kit_mask[r] ? ((substring(kit_name[r], 1, 1) == "c") ? 1 : 2) : 0;
			if (is != sort || (is && (links & kit_mask[r]) != links))
				continue;
			float s = room_dealt[r] * 4 + Rnd() * 3;
			if (kit_deep[r] && !room_dealt[r]) s -= 1.2;
			// better no blind alleys
			if (is == 1)
				s += 3 * bitcount(kit_mask[r] - links);
			// Every level gets a few rooms with more than one floor.
			if (!is && kit_tall[r] && role != ROLE_START && role != ROLE_EXIT && role != ROLE_SECRET) s -= 3.5;
			if (kit_tall[r] && role == ROLE_SECRET) s += 20;      // the darkness that hides a secret isn't deep enough
			// no two of the same drawing side by side
			if (i % cw && cell_room[i - 1] >= 0 && kit_name[cell_room[i - 1]] == kit_name[r]) s += 5;
			if (i >= cw && cell_room[i - cw] >= 0 && kit_name[cell_room[i - cw]] == kit_name[r]) s += 5;
			// a clear floor to arrive on
			if ((cell_role[i] == ROLE_START || cell_role[i] == ROLE_EXIT) && (kit_name[r] == "islands" || kit_name[r] == "pool" || kit_name[r] == "maze" || kit_name[r] == "flooded" || kit_name[r] == "-rrotunda" || kit_tall[r])) s += 20;
			if (s < score)
			{
				score = s;
				best = r;
			}
		}
		if (best < 0)
			best = RndInt(min(18, kit_n));
		cell_room[i] = best;
		room_dealt[best] += 1;
	}
	// Corridors join on through doorways, never through a missing wall.
	for (i = 0; i < cw * ch; i++)
	{
		float odd = (cell_room[i] >= 0 && kit_mask[cell_room[i]]);
		if (cell_e[i] == LINK_OPEN && (odd || kit_mask[cell_room[i + 1]]))
			cell_e[i] = LINK_WAY;
		if (cell_n[i] == LINK_OPEN && (odd || kit_mask[cell_room[i + cw]]))
			cell_n[i] = LINK_WAY;
	}
	if (Place_Hall(level_num))
	{
		i = gen_exit + cw;
		cell_room[i] = bossr;
		cell_room[i + 1] = bossr + 1;
		cell_room[i + cw] = bossr + 2;
		cell_room[i + cw + 1] = bossr + 3;
	}
}

// --- copying models out of the workshop ------------------------------------------
entity tpl_list;
.entity tpl_next;
void qdc_tpl()
{
	self.classname = "template";
	self.solid = SOLID_NOT;
	self.tpl_next = tpl_list;
	tpl_list = self;
}
void qdc_junk() { remove(self); }

float Gen_Has(string name)
{
	entity t;
	for (t = tpl_list; t; t = t.tpl_next)
		if (t.netname == name)
			return TRUE;
	return FALSE;
}

entity Gen_Piece(string name, vector org)
{
	entity t;
	for (t = tpl_list; t; t = t.tpl_next)
		if (t.netname == name)
			break;
	entity e = spawn();
	if (!t)
	{
		dprint("generate: no piece called ", name, "\n");
		return e;
	}
	e.model = t.model;
	setmodel(e, e.model);
	setorigin(e, org);
	return e;
}

#define ROOM_Z 2048        // rooms.py builds rooms this far above their origin

#define UPPER_Z 2140       // ... and raised floors this far
#define INNER_Z 2170       // ... and walls inside a room this far

entity Gen_Room(string name, vector org)
{
	string k = substring(name, 0, 2);
	entity e = Gen_Piece(name, org - [0, 0, (k == "up") ? UPPER_Z : ((k == "in") ? INNER_Z : ROOM_Z)]);
	e.classname = "room";
	e.solid = SOLID_BSP;
	e.movetype = MOVETYPE_PUSH;
	e.pvsflags = PVSF_IGNOREPVS;
	setorigin(e, e.origin);
	return e;
}

// Run a map-entity function on something made here.
void Gen_As(entity e, void() f)
{
	entity oself = self;
	self = e;
	f();
	self = oself;
}

// Where the lights are: monsters brighten as they walk past one.
#define GEN_LIGHTS 200
float light_n;
vector light_org[GEN_LIGHTS];
void Light_Update(entity e)
{
	float i, v = 0;
	for (i = 0; i < light_n; i++)
	{
		vector d = light_org[i] - e.origin;
		if (fabs(d_x) < 300 && fabs(d_y) < 300)
			v += max(0, 1 - vlen(d) / 300);
	}
	e.drawflags = 6;            // add this much light
	e.abslight = min(0.4, v * 0.42);
}

// What hangs on a wall fades with it. The walls inside a room don't, and
// glsl/qdc_wallskin.glsl can only tell by this. way: where the wall is, from here.
void On_Wall(entity e, vector way)
{
	vector p = e.origin + way * 30;
	if (Grid_Stands(floor((p_x - gd_ox) / QDC_TILE), floor((p_y - gd_oy) / QDC_TILE)))
		e.glowmod = '0.5 0.5 0.5';
}

void Sconce_Put(vector org, vector way, float lit);       // sconces.qc
void Gen_Torch(vector o)
{
	if (light_n < GEN_LIGHTS)
	{
		light_org[light_n] = o;
		light_n++;
	}
	if (level_num == 1)
		return;                  // the base has lamps
	Sconce_Put(o + '0 8 0', '0 -1 0', TRUE);
}

float tor_n;
float tor_room[256];
vector tor_org[256];
string tor_side[256];
void Kit_Line(string s, float room)
{
	if (tor_n >= 256)
		return;
	float n = tokenize(s);
	if (n < 4)
		return;
	if (argv(0) == "T")
	{
		tor_room[tor_n] = room;
		tor_side[tor_n] = "";
		tor_org[tor_n] = [stof(argv(1)), stof(argv(2)), stof(argv(3))];
		tor_n++;
	}
	else if (argv(0) == "V")
	{
		tor_room[tor_n] = -1;
		tor_side[tor_n] = strzone(argv(1));
		tor_org[tor_n] = [stof(argv(2)), stof(argv(3)), stof(argv(4))];
		tor_n++;
	}
}

void Gen_Side(string side, float link, vector org)
{
	float kind = (link == LINK_NONE) ? 0 : ((link == LINK_OPEN) ? 2 : 1), i;
	if (side == "N" && kind == 0 && Rnd() < 0.4)
		kind = 3;
	string name = strcat(side, ftos(kind));
	Gen_Room(name, org);
	for (i = 0; i < tor_n; i++)
		if (tor_side[i] == name)
			Gen_Torch(org + tor_org[i]);
}

vector Cell_Org(float c)
{
	return [gd_ox + Cell_X(c) * CELL_UNITS, gd_oy + Cell_Y(c) * CELL_UNITS, 0];
}

// A lift stands on every 2 x 2 block of L or l tiles.
void Gen_Lifts(float c)
{
	float x, y, bx = Cell_X(c) * CELL, by = Cell_Y(c) * CELL;
	for (y = by + 1; y < by + 14; y++)
	for (x = bx + 1; x < bx + 14; x++)
	{
		float k = Grid_At(x, y);
		if ((k != 'L' && k != 'l') || Grid_At(x - 1, y) == k || Grid_At(x, y - 1) == k)
			continue;
		entity e = Gen_Piece((k == 'L') ? "lift0" : "lift1", [gd_ox + (x + 1) * QDC_TILE, gd_oy + (y + 1) * QDC_TILE, Grid_Height(k) + 1]);
		e.height = (k == 'L') ? 80 : 64;
		Gen_As(e, qdc_lift);
	}
}

void Gen_Models()
{
	float c, i;
	for (c = 0; c < cw * ch; c++)
	{
		float r = cell_room[c];
		if (r < 0 || kit_name[r] == "+")
			continue;
		vector o = Cell_Org(c);
		Gen_Room(strcat("room", ftos(r)), o);
		if (Gen_Has(strcat("up", ftos(r))))
			Gen_Room(strcat("up", ftos(r)), o);
		if (Gen_Has(strcat("in", ftos(r))))
			Gen_Room(strcat("in", ftos(r)), o);
		Gen_Lifts(c);
		for (i = 0; i < tor_n; i++)
			if (tor_room[i] == r && Grid_AtPoint(o + tor_org[i]) != '#')
				Gen_Torch(o + tor_org[i]);
		if (kit_name[r] == "boss" || kit_name[r] == "boss2")
		{
			for (i = 0; i < tor_n; i++)
				if (tor_room[i] > r && tor_room[i] < r + 4)
					Gen_Torch(o + tor_org[i] + [((tor_room[i] - r) & 1) * CELL_UNITS, ((tor_room[i] - r) & 2) * CELL_UNITS / 2, 0]);
			continue;
		}
		if (kit_mask[r])
		{
			float shut = kit_mask[r] - (kit_mask[r] & Cell_Links(c));
			float d, n;
			for (d = 0; d < 4; d++)
				if (shut & pow(2, d))
					for (n = Grid_Plug(c, d) - 1; n >= 0; n--)
						Gen_Room((d == 0) ? "PE" : ((d == 1) ? "PN" : ((d == 2) ? "PW" : "PS")),
							o + [(d == 0) ? -n : ((d == 2) ? n : 0), (d == 1) ? -n : ((d == 3) ? n : 0), 0] * QDC_TILE);
			continue;
		}
		Gen_Side("E", cell_e[c], o);
		Gen_Side("N", cell_n[c], o);
		Gen_Side("W", (c % cw) ? cell_e[c - 1] : 0, o);
		Gen_Side("S", (c >= cw) ? cell_n[c - cw] : 0, o);
	}
}

// --- finding room for things ---------------------------------------------------
void Tile_Use(float x, float y, float r)
{
	float i, j;
	for (j = y - r; j <= y + r; j++)
		for (i = x - r; i <= x + r; i++)
			if (i >= 0 && j >= 0 && i < gd_w && j < gd_h)
				tile_used[j * gd_w + i] = TRUE;
}

// Something that can't be broken stands here: keep the tiles round it open.
void Tile_Keep(float x, float y)
{
	float i, j;
	for (j = y - 1; j <= y + 1; j++)
		for (i = x - 1; i <= x + 1; i++)
			if (i >= 0 && j >= 0 && i < gd_w && j < gd_h)
				tile_keep[j * gd_w + i] = TRUE;
}

// Could something solid stand against this wall and leave a way past it?
float Tile_Past(float x, float y, vector wall)
{
	float i, sx = fabs(wall_y), sy = fabs(wall_x);
	if (tile_keep[y * gd_w + x])
		return FALSE;
	for (i = -1; i <= 1; i++)
	{
		float a = x - wall_x + sx * i, b = y - wall_y + sy * i;
		float k = Grid_At(a, b);
		if (Grid_Solid(k) || k == '~' || k == 'D' || Grid_Height(k) > Grid_Height(Grid_At(x, y)) + 16)
			return FALSE;
		if (tile_used[b * gd_w + a] == 2)
			return FALSE;
	}
	return TRUE;
}

float Grid_Bridge(float k) { return (k == 'n' || k == 'u' || k == 'v'); }

#define SPOT_ANY 0
#define SPOT_WALL 1         // against a wall, for crates and the like
#define SPOT_CLEAR 2        // two clear tiles all round, for spinning blades

// A free floor tile in a cell. spot_x and spot_y say which. FALSE if none was found.
float spot_x, spot_y;
float Gen_Spot(float c, float kind)
{
	float t, x, y, k, i, j;
	for (t = 0; t < 70; t++)
	{
		x = 1 + RndInt(14);
		y = 1 + RndInt(14);
		float gx = Cell_X(c) * CELL + x, gy = Cell_Y(c) * CELL + y;
		k = Grid_At(gx, gy);
		if (tile_used[gy * gd_w + gx] || Grid_Solid(k) || k == '~' || k == 'm' || k == 'w' || k == 'L' || k == 'l' || Grid_Bridge(k))
			continue;
		// never in front of a doorway
		if ((x >= 6 && x <= 9 && (y < 3 || y > 12)) || (y >= 6 && y <= 9 && (x < 3 || x > 12)))
			continue;
		if (kind == SPOT_WALL && !(Grid_Solid(Grid_At(gx + 1, gy)) || Grid_Solid(Grid_At(gx - 1, gy)) || Grid_Solid(Grid_At(gx, gy + 1)) || Grid_Solid(Grid_At(gx, gy - 1))))
			continue;
		if (kind == SPOT_CLEAR)
		{
			float ok = TRUE;
			for (j = -2; j <= 2; j++)
				for (i = -2; i <= 2; i++)
				{
					float q = Grid_At(gx + i, gy + j);
					if (q == '~' || Grid_Solid(q) || q == 'l' || q == 'L' || Grid_Height(q) != Grid_Height(k) || tile_used[(gy + j) * gd_w + gx + i])
						ok = FALSE;
				}
			if (!ok)
				continue;
		}
		spot_x = gx;
		spot_y = gy;
		return TRUE;
	}
	return FALSE;
}

// A floor tile with a wall beside it. The wall at the top of the screen is
// where things show best, then the sides. wall_yaw faces away from the wall.
// real: a flat wall, not a pillar. hard: for something solid. tries: how long to hold out for the best.
float wall_yaw;
vector wall_dir;
float Gen_WallSpot(float c, float tries, float real, float hard)
{
	float t, d, bx = -1, by = -1, bd = 9;
	for (t = 0; t < tries; t++)
	{
		if (!Gen_Spot(c, SPOT_WALL))
			break;
		for (d = 0; d < 4; d++)
		{
			// north, west, east, south
			float dx = (d == 1) ? -1 : ((d == 2) ? 1 : 0), dy = (d == 0) ? 1 : ((d == 3) ? -1 : 0);
			float k = Grid_At(spot_x + dx, spot_y + dy);
			if (d >= bd || !(k == '#' || (k == 'O' && !real)))
				continue;
			if (hard && !Tile_Past(spot_x, spot_y, [dx, dy, 0]))
				continue;
			bd = d;
			bx = spot_x;
			by = spot_y;
		}
		if (bd == 0 || (bd < 3 && t > tries * 0.6))
			break;
	}
	if (bx < 0)
		return FALSE;
	spot_x = bx;
	spot_y = by;
	wall_dir = (bd == 0) ? '0 1 0' : ((bd == 1) ? '-1 0 0' : ((bd == 2) ? '1 0 0' : '0 -1 0'));
	wall_yaw = (bd == 0) ? 270 : ((bd == 1) ? 0 : ((bd == 2) ? 180 : 90));
	return TRUE;
}

void Gen_Mark(string letter, float x, float y)
{
	gen_marks = strcat(gen_marks, letter, " ", ftos(x + 0.5), " ", strcat(ftos(y + 0.5), " "));
}

void Gen_Gate(vector o, string tn);
void Put_Spikes(vector o);
void Put_DoorTrap(vector o, float yaw, float start);

void Put_Prop(float c, string name, float kind)
{
	if (!Gen_Spot(c, SPOT_WALL))
		return;
	Tile_Use(spot_x, spot_y, 0);
	vector o = Grid_Pos(spot_x + (Rnd() - 0.5) * 0.2, spot_y + (Rnd() - 0.5) * 0.2);
	entity e = Gen_Piece(name, o);
	setorigin(e, o - [0, 0, e.mins_z]);
	e.qdc_kind = kind;
	Gen_As(e, qdc_breakable);
	// crates like company
	if (kind == BRK_CRATE && Rnd() < 0.45)
	{
		float d = (Rnd() < 0.5) ? 1 : -1;
		float k = Grid_At(spot_x + d, spot_y);
		if (k != '.' || tile_used[spot_y * gd_w + spot_x + d] || (((spot_x + d) % CELL) >= 5 && ((spot_x + d) % CELL) <= 10))
			return;
		Tile_Use(spot_x + d, spot_y, 0);
		o = Grid_Pos(spot_x + d, spot_y);
		e = Gen_Piece(strcat("crate", ftos(RndInt(4))), o);
		setorigin(e, o - [0, 0, e.mins_z]);
		Gen_As(e, qdc_breakable);
	}
}

// A chest against a wall, empty until somebody fills it in. The caller adds
// what's inside and then runs qdc_chest on it.
entity Put_Chest(float c, float rarity)
{
	if (!Gen_WallSpot(c, 30, FALSE, TRUE))
		return world;
	Tile_Use(spot_x, spot_y, 0);
	Tile_Keep(spot_x, spot_y);
	tile_used[spot_y * gd_w + spot_x] = 2;
	entity e = spawn();
	setorigin(e, Grid_Pos(spot_x, spot_y) + wall_dir * 8);
	e.angles = [0, wall_yaw, 0];
	e.ch_rarity = rarity;
	return e;
}

// The room's special spot, as a point on the floor.
vector Gen_Special(float c)
{
	float r = cell_room[c];
	spot_x = Cell_X(c) * CELL + kit_px[r];
	spot_y = Cell_Y(c) * CELL + kit_py[r];
	return Grid_Pos(spot_x, spot_y);
}

entity Put_Monster(float mon, float x, float y, float lesser)
{
	entity e = spawn();
	setorigin(e, Grid_Pos(x, y) + '0 0 26');
	e.qdc_mon = mon;
	e.qdc_lesser = lesser;
	return e;
}

void qdc_trap_oil();          // ash.qc
void qdc_trap_icefall();      // rime.qc
void qdc_trap_thinice();
void qdc_hoarlair();
void qdc_note();

// --- monsters ----------------------------------------------------------------------
// Each pack is a recipe. A letter is one monster, small letters are weak ones:
//   K knight  G grunt  E enforcer  D hound  Z zombie  O ogre  S scrag
//   F fiend  B spawn (blob)  V vore  H hell knight  X shambler
//   U husk  C crab  T treant  L floater  M marine  A fleeced one  Y unburied
//   W woodwose  P carver  N hooded one
// I, J, Q and R are whoever belongs to the country the level is in.
// (GO) means the first one rides on the second. * gives the whole pack's
// strong ones the same strange attack (see mutants.qc).
float Pack_Kind(string l)
{
	float k = strstrofs("IJRQ", strtoupper(l), 0);
	if (k >= 0)
	{
		if (level_num == PLACE_MINE)
			return MON_DELVER + k + (k == 3);            // I delver  J powderman  R ironclad  Q flenser
		if (level_num == PLACE_SALT)
			return (k == 0) ? MON_CURED : ((k == 1) ? MON_FLENSER : ((k == 2) ? MON_LURE : MON_HAND));
		if (Place_North(level_num))
			return MON_WHELP + k;                    // I whelp  J yeti     R bloodmane  Q rimed one
		return (k == 2) ? MON_WYRMLING : ((k == 3) ? MON_CENSER : MON_MACER + k);     // I macer  J bulwark  R wyrmling  Q censer
	}
	return strstrofs("KGEDZOSFBVHXUCTLMAYW123PN", strtoupper(l), 0) + 1;
}

// Under the Tithewood
string Pack_Cave()
{
	float r = RndInt(9);
	if (level_num == PLACE_BARROW)
		switch (r)
		{
		case 0: return "kkkkpPP";
		case 1: return "zzzzppK*";
		case 2: return "yyyyyY*";
		case 3: return "kkkkkkkkK*";
		case 4: return "aaaaaaA";
		case 5: return "(WK)zzzz";
		case 6: return "uuuuuYY";
		case 7: return "zzzzzkkkH";
		}
	else if (level_num == PLACE_POST)
		switch (r)
		{
		case 0: return "mmmmmM*";
		case 1: return "ggggggEE*";
		case 2: return "nnnnnN";
		case 3: return "mmmnnnN*";
		case 4: return "(NM)gggg";
		case 5: return "eeeeeE*";
		case 6: return "uuuuuuUM";
		case 7: return "ggddddND";
		default: return "mmmmggL*";
		}
	else if (level_num == PLACE_MEWS)
		switch (r)
		{
		case 0: return "nnnnnnN*";
		case 1: return "kkkkkKN";
		case 2: return "ssssssS*";
		case 3: return "nnnzzzzN";
		case 4: return "(NK)kkkk";
		case 5: return "yyyyynnY*";
		case 6: return "kkkkssH";
		case 7: return "nnnnFN*";
		default: return "zzzzzzkkN*";
		}
	else if (level_num == PLACE_COLD)
		switch (r)
		{
		case 0: return "iiiiiiiI*";
		case 1: return "qqqqqqQ*";
		case 2: return "iiiiJJ";
		case 3: return "qqqqqQJ";
		case 4: return "(QJ)iiii";
		case 5: return "iiiiiR";
		case 6: return "qqqiiiJ*";
		case 7: return "zzzzzzQQ";
		default: return "iiiiiiQQ*";
		}
	else if (level_num == PLACE_LARDER)
		switch (r)
		{
		case 0: return "iiiiiiiiI*";
		case 1: return "iiiiiJR";
		case 2: return "jjjJ*";
		case 3: return "qqqqqqQQ*";
		case 4: return "(QR)iiii";
		case 5: return "iiiiiRR";
		case 6: return "jjiiiiR*";
		case 7: return "zzzzzzzJJ";
		default: return "qqqqqJR";
		}
	else if (level_num == PLACE_UNDER)
		switch (r)
		{
		case 0: return "iiiiiiI*";
		case 1: return "zzzzzzzQ*";
		case 2: return "iiiiJJ";
		case 3: return "rrrrrR*";
		case 4: return "kkkkkQQ";
		case 5: return "(IJ)kkkk";
		case 6: return "zzzzzIIJ";
		case 7: return "ddddddRR";
		default: return "iiiiQQ*";
		}
	else if (level_num == PLACE_HALLS)
		switch (r)
		{
		case 0: return "iiiiiiiI*";
		case 1: return "iiiiiJJ*";
		case 2: return "iiiiQQJ";
		case 3: return "rrrrrRR";
		case 4: return "kkkkkkHH*";
		case 5: return "ssssssQQ";
		case 6: return "(IJ)(IJ)iii";
		case 7: return "iiiihhH";
		default: return "iiiiJHQ*";
		}
	else if (level_num == PLACE_MINE)
		switch (r)
		{
		case 0: return "iiiiiiiI*";
		case 1: return "iiiijjJ";
		case 2: return "iiiiiRR";
		case 3: return "jjjjJ*";
		case 4: return "iiiiiiIIR*";
		case 5: return "iiiijR";
		case 6: return "(IJ)iiiii";
		case 7: return "dddddiiI";
		default: return "iiiiiiiiiI";
		}
	else if (level_num == PLACE_SALT)
		switch (r)
		{
		case 0: return "iiiiiiiI*";
		case 1: return "iiiijJ";
		case 2: return "cccccccC*";
		case 3: return "iiiicccJ";
		case 4: return "qqqqqR";
		case 5: return "jjjJ*";
		case 6: return "iiiiiiJJ";
		case 7: return "yyyyyyiiI";
		default: return "zzzziiiiI*";
		}
	else if (level_num == PLACE_CHAPEL)
		switch (r)
		{
		case 0: return "zzzzzPP";
		case 1: return "ppppppP*";
		case 2: return "sssssYY";
		case 3: return "ccccccC*";
		case 4: return "zzzzzzzzZ*";
		case 5: return "ppppyyyY";
		case 6: return "yyyyyyY*";
		case 7: return "uuuussV";
		}
	else
		switch (r)
		{
		case 0: return "uuupppW";
		case 1: return "aaaaaaaA*";
		case 2: return "(WK)uuuu";
		case 3: return "ddddddO";
		case 4: return "uuuuuuuuU*";
		case 5: return "llllL*";
		case 6: return "aaaaWW";
		case 7: return "pppppP*";
		}
	return "aaaayyyW*";
}

string Pack_Pick()
{
	float r;
	if (Place_Cave(level_num) && Rnd() > 0.12)
		return Pack_Cave();
	// Now and then something from anywhere at all.
	float lv = level_num;
	if (Rnd() < 0.16 + run_num * 0.08)
		lv = 5;
	if (lv == 1)
	{
		r = RndInt(12);
		if (r == 0) return "ggggggEG";
		if (r == 1) return "dddddddD";
		if (r == 2) return "gggggEE*";
		if (r == 3) return "gggddddGD";
		if (r == 4) return "(GO)ggggg";
		if (r == 5) return "(GD)(GD)gggg";
		if (r == 6) return "eeeddddE*";
		if (r == 7) return "zzzzzgggG";
		if (r == 8) return "ggggggggG*";
		if (r == 9) return "(EO)ddd";
		if (r == 10) return "gggggSS";
		return "ddddggggO*";
	}
	if (lv == 2)
	{
		r = RndInt(13);
		if (r == 0) return "kkkkkkKK";
		if (r == 1) return "zzzzzzzZZ*";
		if (r == 2) return "kkkkkSSS";
		if (r == 3) return "kkkkkddO";
		if (r == 4) return "(SO)zzzzz";
		if (r == 5) return "(ZO)(ZO)kkk";
		if (r == 6) return "ssssssSS*";
		if (r == 7) return "kkkkkkH*";
		if (r == 8) return "zzzzzbbbb";
		if (r == 9) return "(KD)(KD)(KD)kkk";
		if (r == 10) return "gggggkkkkO*";
		if (r == 11) return "zzzzkkkkF";
		return "kkkkkkkkKK*";
	}
	if (lv == 3)
	{
		r = RndInt(13);
		if (r == 0) return "kkkkkkFF";
		if (r == 1) return "bbbbbbBB*";
		if (r == 2) return "(SF)zzzzz";
		if (r == 3) return "kkkkkkV";
		if (r == 4) return "ssssssHH*";
		if (r == 5) return "(VX)zzz";
		if (r == 6) return "(BF)(BF)kkkk";
		if (r == 7) return "zzzzzzzVS";
		if (r == 8) return "kkkkkkkHH*";
		if (r == 9) return "bbbbkkkkF*";
		if (r == 10) return "(HF)kkkkk";
		if (r == 11) return "zzzzssssO*";
		return "fffSS";
	}
	if (lv == 4)
	{
		r = RndInt(18);
		if (r == 13) return "uuuuuuTT";
		if (r == 14) return "llllL*";
		if (r == 15) return "cccccccC*";
		if (r == 16) return "mmmmM*";
		if (r == 17) return "tttuuuL";
		if (r == 0) return "kkkkkkOO*";
		if (r == 1) return "ggggddddX";
		if (r == 2) return "(EO)(EO)gggg";
		if (r == 3) return "kkkkkkkHV";
		if (r == 4) return "(HX)zzzz";
		if (r == 5) return "fffffF*";
		if (r == 6) return "bbbbbssssV*";
		if (r == 7) return "(SF)(SF)kkkk";
		if (r == 8) return "kkkkkeeeeX*";
		if (r == 9) return "ooookkkO";
		if (r == 10) return "(VO)bbbbb";
		if (r == 11) return "hhhhkkkkH*";
		return "zzzzzzzzXX";
	}
	r = RndInt(12);
	if (level_num < 3 && (r == 0 || r == 1 || r == 10))
		r = 5;                                  // no shamblers or vores before the third level
	if (r == 0) return "(DX)ddddd";
	if (r == 1) return "(XX)zzz";               // it happens
	if (r == 2) return "(BO)(BO)bbbb";
	if (r == 3) return "gkzdsbeG*";
	if (r == 4) return "ssssss(SS)(SS)";
	if (r == 5) return "ddddddddddddd";
	if (r == 6) return "(ZF)(ZF)zzzz";
	if (r == 7) return "GKZDSE*";
	if (r == 8) return "eeeeee(ED)(ED)";
	if (r == 9) return "zzzzzzzzzzzzz*";
	if (r == 10) return "OFVH*";
	return "(OD)(OD)(OD)";
}

// For corridors
string Pack_Few()
{
	float r = RndInt(6);
	if (level_num == PLACE_MINE)
		return (r == 0) ? "iii" : ((r == 1) ? "R" : ((r == 2) ? "ij" : ((r == 3) ? "iiii" : ((r == 4) ? "jj" : "iij"))));
	if (level_num == PLACE_SALT)
		return (r == 0) ? "iii" : ((r == 1) ? "ccc" : ((r == 2) ? "j" : ((r == 3) ? "iic" : ((r == 4) ? "qq" : "ij"))));
	if (level_num == PLACE_COLD || level_num == PLACE_LARDER)
		return (r == 0) ? "iii" : ((r == 1) ? "J" : ((r == 2) ? "qq" : ((r == 3) ? "iiii" : ((r == 4) ? "qqq" : "iiq"))));
	if (level_num == PLACE_UNDER || level_num == PLACE_HALLS)
		return (r == 0) ? "ii" : ((r == 1) ? "J" : ((r == 2) ? "kkk" : ((r == 3) ? "rr" : ((r == 4) ? "iii" : "kq"))));
	if (level_num >= PLACE_POST)
		return (r == 0) ? "nn" : ((r == 1) ? "N" : ((r == 2) ? ((level_num == PLACE_POST) ? "mm" : "kkk") : ((r == 3) ? "nnn" : ((r == 4) ? ((level_num == PLACE_POST) ? "ggg" : "sss") : "uun"))));
	if (Place_Cave(level_num))
		return (r == 0) ? "aaa" : ((r == 1) ? "yy" : ((r == 2) ? "uuu" : ((r == 3) ? "P" : ((r == 4) ? "ppp" : "ay"))));
	if (level_num == 1)
		return (r == 0) ? "ggg" : ((r == 1) ? "dddd" : ((r == 2) ? "G" : ((r == 3) ? "eg" : ((r == 4) ? "zzz" : "(GD)"))));
	if (level_num == 2)
		return (r == 0) ? "kkk" : ((r == 1) ? "zzzz" : ((r == 2) ? "K*" : ((r == 3) ? "ddd" : ((r == 4) ? "ssk" : "(KD)k"))));
	if (level_num == 3)
		return (r == 0) ? "bbb" : ((r == 1) ? "kkkk" : ((r == 2) ? "F" : ((r == 3) ? "zzzz" : ((r == 4) ? "ssS*" : "(SF)"))));
	return (r == 0) ? "ffk" : ((r == 1) ? "uuuu" : ((r == 2) ? "O*" : ((r == 3) ? "ccc" : ((r == 4) ? "llu" : "(ZF)z"))));
}

// A place in the ranks: the strong ones in the middle, the rest in lines in
// front of them, with the same number left and right.
float pack_formed;
float Pack_Rank(float c, float n)
{
	float row = floor(n / 5), i = n % 5;
	float x = ((i & 1) ? -1 : 1) * ceil(i / 2) * 2, y = row * 2 * ((row & 1) ? 1 : -1);
	float gx = Cell_X(c) * CELL + 8 + x - (x > 0), gy = Cell_Y(c) * CELL + 9 - y;
	if (fabs(x) > 6 || y < -5 || y > 7)
		return FALSE;            // a pack with more ranks than the room has space for
	float k = Grid_At(gx, gy);
	if (tile_used[gy * gd_w + gx] || Grid_Solid(k) || k == '~' || k == 'm' || k == 'w' || k == 'L' || k == 'l' || Grid_Bridge(k))
		return FALSE;
	spot_x = gx;
	spot_y = gy;
	return TRUE;
}

void Put_Pack(float c, string p, float group)
{
	float i, n = strlen(p), k, mutant = 0;
	if (substring(p, n - 1, 1) == "*")
	{
		n--;
		mutant = Mut_Random();
	}
	// Sometimes a pack is thinner or thicker than its recipe.
	float hx = -1, hy = -1, tries, rank = 0;
	for (i = 0; i < n; i++)
	{
		string l = substring(p, i, 1);
		float rider = 0;
		if (l == "(")
		{
			rider = Pack_Kind(substring(p, i + 1, 1));
			l = substring(p, i + 2, 1);
			i += 3;
		}
		k = Pack_Kind(l);
		float lesser = (l != strtoupper(l));
		if (lesser && Rnd() > autocvar_qdc_density)
			continue;
		// Stay near the first one, so it reads as a pack.
		float found = FALSE;
		for (tries = 0; tries < 6 && pack_formed && !found; tries++)
			found = Pack_Rank(c, rank++);
		for (tries = 0; tries < 6 && !found; tries++)
			if (Gen_Spot(c, SPOT_ANY) && (hx < 0 || fabs(spot_x - hx) + fabs(spot_y - hy) < 5 + tries * 2))
				found = TRUE;
		if (!found)
			continue;
		if (hx < 0)
		{
			hx = spot_x;
			hy = spot_y;
		}
		Tile_Use(spot_x, spot_y, (k == MON_OGRE || k == MON_FIEND || k == MON_VORE || k == MON_SHAMBLER || k == MON_YETI || k == MON_BLOODMANE) ? 1 : 0);
		entity e = Put_Monster(k, spot_x, spot_y, lesser);
		e.qdc_group = group;
		e.qdc_rider = rider;
		if (!lesser)
			e.qdc_mutant = mutant ? mutant : ((Rnd() < 0.1 + level_deep * 0.03 + run_num * 0.06) ? Mut_Random() : 0);
		else if (Rnd() < 0.03 + run_num * 0.02)
			e.qdc_mutant = Mut_Random();
		if (!lesser && !rider && Rnd() < 0.05 + run_num * 0.03)
			e.qdc_elite = 1;
		Gen_As(e, qdc_monster);
		// A bigger team meets some of the small ones twice.
		if (lesser && party_size > 1 && Rnd() < min(party_size - 1, 3) * autocvar_qdc_party_pack
			&& Gen_Spot(c, SPOT_ANY) && fabs(spot_x - hx) + fabs(spot_y - hy) < 12)
		{
			Tile_Use(spot_x, spot_y, 0);
			e = Put_Monster(k, spot_x, spot_y, lesser);
			e.qdc_group = group;
			Gen_As(e, qdc_monster);
		}
	}
}

// --- locks and doors -----------------------------------------------------------------
void Put_Door(float a, float b, float link)
{
	// a is always west or south of b
	float ns = (b != a + 1);
	vector o = Cell_Org(b) + (ns ? [CELL_UNITS / 2, 0, 0] : [0, CELL_UNITS / 2, 0]);
	string ax = ns ? "x" : "y";
	entity e;
	if (link == LINK_CRACK)
	{
		e = Gen_Piece(strcat("crack", ax), o);
		setorigin(e, o - [0, 0, e.mins_z]);
		e.qdc_kind = BRK_WALL;
		float s = cell_secret[a] ? a : b;
		e.target = strcat("secret", ftos(s));
		Gen_As(e, qdc_breakable);
		// Something to open it with, more often than not.
		if (Rnd() < 0.6)
			Put_Prop(cell_secret[a] ? b : a, "barrel", BRK_BARREL);
		return;
	}
	float past = (cell_from[b] == a) ? b : ((cell_from[a] == b) ? a : -1);
	float lock = 0, k = 0;
	if (past >= 0 && cell_region[a] != cell_region[b])
	{
		lock = cell_lock[past];
		k = lock_kind[lock];
	}
	else if (cell_role[a] == ROLE_GUARD && b == gen_exit || cell_role[b] == ROLE_GUARD && a == gen_exit)
		k = 4;
	e = Gen_Piece(strcat("door", (k == 1) ? "1" : ((k == 2) ? "2" : ((k > 2) ? "3" : "0")), ax), o);
	setorigin(e, o - [0, 0, e.mins_z]);
	if (k == 1 || k == 2)
		e.qdc_key = k;
	if (k == 3)
		e.targetname = strcat("lock", ftos(lock));
	if (k == 4)
		e.qdc_group = 77;
	if (k > 0 && k < 4)
	{
		// The map shows what it wants, until it is open.
		e.plan_mark = strzone(strcat((k == 1) ? "A " : ((k == 2) ? "B " : "L "), ftos((o_x - gd_ox) / QDC_TILE), " ", strcat(ftos((o_y - gd_oy) / QDC_TILE), " ")));
		gen_marks = strcat(gen_marks, e.plan_mark);
	}
	Gen_As(e, qdc_door);
}

void Gen_Links()
{
	float c;
	for (c = 0; c < cw * ch; c++)
	{
		if (cell_e[c] >= LINK_DOOR)
			Put_Door(c, c + 1, cell_e[c]);
		if (cell_n[c] >= LINK_DOOR)
			Put_Door(c, c + cw, cell_n[c]);
		// Something nasty in some of the doorways
		if (cell_e[c] == LINK_WAY)
			Put_DoorTrap(Cell_Org(c + 1) + [0, CELL_UNITS / 2, 0], 90, cell_role[c] == ROLE_START || cell_role[c + 1] == ROLE_START);
		if (cell_n[c] == LINK_WAY)
			Put_DoorTrap(Cell_Org(c + cw) + [CELL_UNITS / 2, 0, 0], 0, cell_role[c] == ROLE_START || cell_role[c + cw] == ROLE_START);
	}
}

void Put_Spikes(vector o)
{
	Trap_Model("progs/qdc_holes.mdl", o + '0 0 0.3', RndInt(4) * 90);
	entity e = spawn();
	setorigin(e, o + '0 0 2');
	e.qdc_size = '118 118 0';
	Gen_As(e, qdc_trap_spikes);
}

// Traps belong where you have to go: in doorways, between two walls, along a
// bridge, or in front of something worth having. Gen_Choke finds the narrow
// places. A gap w tiles wide with something on both sides of it; choke is its
// middle and choke_yaw is 0 if you walk through it north-south.
vector choke;
float choke_yaw;
float Choke_Side(float x, float y, float hard)
{
	float k = Grid_At(x, y);
	if (hard)
		return (k == '#');
	return (Grid_Solid(k) || k == '~');
}
float Choke_Walk(float x, float y, float h)
{
	float k = Grid_At(x, y);
	return !(Grid_Solid(k) || k == '~' || k == 'm' || k == 'w' || k == 'D' || k == 'L' || k == 'l') && fabs(Grid_Height(k) - h) <= 16;
}
float Gen_Choke(float c, float w, float hard)
{
	float x, y, i, d, n = 0, bx = Cell_X(c) * CELL, by = Cell_Y(c) * CELL;
	for (d = 0; d < 2; d++)              // 0: a gap along x, walked north-south
	for (y = by + 1; y < by + 15; y++)
	for (x = bx + 1; x < bx + 15; x++)
	{
		float ax = !d, ay = d;
		if (!Choke_Side(x - ax, y - ay, hard) || !Choke_Side(x + ax * w, y + ay * w, hard))
			continue;
		float h = Grid_Height(Grid_At(x, y)), ok = (h >= 0 && h != 80 && Grid_At(x, y) != 'v');
		for (i = 0; i < w && ok; i++)
		{
			float gx = x + ax * i, gy = y + ay * i;
			if (!Choke_Walk(gx, gy, h) || Grid_Height(Grid_At(gx, gy)) != h || tile_used[gy * gd_w + gx]
				|| !Choke_Walk(gx + ay, gy + ax, h) || !Choke_Walk(gx - ay, gy - ax, h))
				ok = FALSE;
		}
		if (!ok)
			continue;
		n++;
		if (Rnd() * n >= 1)
			continue;
		choke = [gd_ox + (x + (ax ? w / 2 : 0.5)) * QDC_TILE, gd_oy + (y + (ay ? w / 2 : 0.5)) * QDC_TILE, h];
		choke_yaw = d ? 90 : 0;
		spot_x = x;
		spot_y = y;
	}
	if (!n)
		return FALSE;
	for (i = 0; i < w; i++)
		Tile_Use(spot_x + (choke_yaw ? 0 : i), spot_y + (choke_yaw ? i : 0), 0);
	return TRUE;
}

void Put_Inset(vector o)
{
	entity e = Gen_Piece("inset", o + '0 0 0.2');
	e.solid = SOLID_NOT;
	e.pvsflags = PVSF_IGNOREPVS;
}

// Something across a gap two tiles wide. yaw: 0 when the way through runs
// north-south. walls: there's rock on both sides for slabs to come out of.
void Put_GapTrap(vector o, float yaw, float walls)
{
	float r = Rnd();
	entity e;
	if (level_num == 3 && r < 0.3)
	{
		e = spawn();
		setorigin(e, o + '0 0 1');
		Gen_As(e, qdc_trap_snap);
		return;
	}
	if (r < 0.32 || (!walls && r < 0.42))
	{
		Put_Spikes(o);
		return;
	}
	e = spawn();
	setorigin(e, o);
	if (r < 0.54)
	{
		Gen_As(e, qdc_trap_fall);
		return;
	}
	if (r < 0.64)
	{
		e.trap_plate = Plate_Make(o);
		Gen_As(e, qdc_trap_gas);
		return;
	}
	e.angles = [0, yaw, 0];
	if (walls && r < 0.84)
	{
		Gen_As(e, qdc_trap_crush);
		return;
	}
	if (level_num == 1 || (level_num == 2 && Rnd() < 0.3))
	{
		e.height = 57;           // the coils stand against the sides
		Gen_As(e, qdc_trap_fence);
		return;
	}
	e.height = 2;
	Gen_As(e, qdc_trap_vents);
}

void Put_DoorTrap(vector o, float yaw, float start)
{
	if (!start && Rnd() < 0.4)
		Put_GapTrap(o, yaw, TRUE);
}

// A face in the wall with a clear line across the room. FALSE if there's no place.
float Put_Spitter(float c, float corridor)
{
	float t, run, n, x, y;
	for (t = 0; t < 12; t++)
	{
		if (!Gen_WallSpot(c, 6, TRUE, FALSE))
			return FALSE;
		x = spot_x;
		y = spot_y;
		if (wall_yaw == 90)
			continue;                // nobody would see it
		for (run = 1; run < 13; run++)
		{
			float k = Grid_At(x - wall_dir_x * run, y - wall_dir_y * run);
			if (Grid_Solid(k) || Grid_Height(k) > 0 || k == 'D')
				break;
		}
		if (run < 6 || Grid_At(x, y) != '.')
			continue;
		// Best of all it rakes a bridge, or the way in and out.
		float good = corridor;
		for (n = 1; n < run && !good; n++)
		{
			float hx = x - wall_dir_x * n, hy = y - wall_dir_y * n;
			good = Grid_Bridge(Grid_At(hx, hy));
		}
		if (wall_dir_x ? ((y % CELL) >= 6 && (y % CELL) <= 9) : ((x % CELL) >= 6 && (x % CELL) <= 9))
			good = TRUE;
		if (!good && t < 9)
			continue;
		// By a plate somewhere along its line, or by the clock
		entity plate = world, e;
		vector o = Grid_Pos(x, y);
		if (Rnd() < 0.6)
		{
			for (n = 0; n < 8 && !plate; n++)
			{
				float q = 2 + RndInt(run - 2);
				float px = x - wall_dir_x * q, py = y - wall_dir_y * q;
				float g = Grid_At(px, py);
				if (g != '.' && g != ',' && g != '=' || tile_used[py * gd_w + px])
					continue;
				Tile_Use(px, py, 0);
				plate = Plate_Make(Grid_Pos(px, py));
			}
		}
		n = (plate && Rnd() < 0.5) ? 2 : 1;
		float i, bolts = (plate && Rnd() < 0.55);
		for (i = 0; i < n; i++)
		{
			float sx = x + (wall_dir_y ? i : 0), sy = y + (wall_dir_x ? i : 0);
			if (i && (!Grid_Solid(Grid_At(sx + wall_dir_x, sy + wall_dir_y)) || Grid_Solid(Grid_At(sx, sy)) || tile_used[sy * gd_w + sx]))
				continue;
			Tile_Use(sx, sy, 0);
			e = spawn();
			setorigin(e, Grid_Pos(sx, sy) + wall_dir * 32);
			e.origin_z = o_z;
			setorigin(e, e.origin);
			e.angles = [0, wall_yaw, 0];
			e.trap_bolts = bolts;
			e.qdc_kind = plate ? 2 : 1 + (Rnd() < 0.3 + level_deep * 0.1);
			e.wait = 1.2 + Rnd() * 0.8;
			e.delay = i * 0.2;
			e.trap_plate = plate;
			Gen_As(e, qdc_trap_spit);
		}
		return TRUE;
	}
	return FALSE;
}

// A tentacle that has come up out of a pit beside a path or a bridge
float Put_Lash(float c)
{
	float x, y, d, n = 0;
	vector at = '0 0 0';
	if (kit_deep[cell_room[c]])                // (it would have to be a long one)
		return FALSE;
	for (y = Cell_Y(c) * CELL + 1; y < Cell_Y(c) * CELL + 15; y++)
	for (x = Cell_X(c) * CELL + 1; x < Cell_X(c) * CELL + 15; x++)
	{
		if (Grid_At(x, y) != '~' || tile_used[y * gd_w + x])
			continue;
		float near = 0;
		for (d = 0; d < 4; d++)
		{
			float k = Grid_At(x + ((d == 0) ? 1 : ((d == 2) ? -1 : 0)), y + ((d == 1) ? 1 : ((d == 3) ? -1 : 0)));
			if (k == 'n')
				near = 3;
			else if (k == '.' || k == ',' || k == '=')
				near = max(near, 1);
		}
		n += near;
		if (near && Rnd() * n < near)
		{
			at = [gd_ox + (x + 0.5) * QDC_TILE, gd_oy + (y + 0.5) * QDC_TILE, -22];
			spot_x = x;
			spot_y = y;
		}
	}
	if (!n)
		return FALSE;
	tile_used[spot_y * gd_w + spot_x] = TRUE;
	entity e = spawn();
	setorigin(e, at);
	Gen_As(e, qdc_trap_lash);
	return TRUE;
}

// A plate with a long clear way on one side of it, two tiles wide, for a
// boulder to come down. FALSE if there's none.
float Roll_Lane(float x, float y, vector d, float far)
{
	float n, i;
	for (n = -1; n <= far; n++)
		for (i = 0; i < 2; i++)
		{
			float gx = x + d_x * n + (d_y ? i : 0), gy = y + d_y * n + (d_x ? i : 0);
			float k = Grid_At(gx, gy);
			if ((k != '.' && k != ',' && k != '=') || tile_used[gy * gd_w + gx])
				return FALSE;
		}
	return TRUE;
}
float Put_Roller(float c)
{
	float t, n, i;
	for (t = 0; t < 40; t++)
	{
		float x = Cell_X(c) * CELL + 2 + RndInt(11), y = Cell_Y(c) * CELL + 2 + RndInt(11), far = 7 + RndInt(3);
		vector d = (Rnd() < 0.5) ? '1 0 0' : '0 1 0';
		if (Rnd() < 0.5)
			d = d * -1;
		if (!Roll_Lane(x, y, d, far))
			continue;
		vector side = [d_y ? 32 : 0, d_x ? 32 : 0, 0];
		vector at = Grid_Pos(x, y) + side;
		traceline(at + '0 0 40', at + d * (far * QDC_TILE + 20) + '0 0 40', TRUE, world);
		if (trace_fraction < 1)
			continue;
		for (n = -1; n <= far; n++)
			for (i = 0; i < 2; i++)
				Tile_Use(x + d_x * n + (d_y ? i : 0), y + d_y * n + (d_x ? i : 0), 0);
		entity e = spawn();
		setorigin(e, at + d * far * QDC_TILE);
		e.roll_dir = d * -1;
		e.trap_plate = Plate_Make(at);
		Gen_As(e, qdc_trap_roll);
		return TRUE;
	}
	return FALSE;
}

// One trap, built into the room.
void Put_Trap(float c, float corridor)
{
	float r = Rnd(), w;
	entity e;
	if (Rnd() < 0.2 && Put_Roller(c))
		return;
	float icy = (level_num == PLACE_COLD || level_num == PLACE_LARDER), oily = (level_num == PLACE_UNDER || level_num == PLACE_HALLS);
	if ((icy || oily) && Rnd() < (corridor ? 0.35 : 0.55) && Gen_Spot(c, SPOT_ANY))
	{
		Tile_Use(spot_x, spot_y, icy ? 1 : 0);
		e = spawn();
		setorigin(e, Grid_Pos(spot_x, spot_y));
		if (oily)
			Gen_As(e, qdc_trap_oil);
		else if (Rnd() < 0.5)
			Gen_As(e, qdc_trap_icefall);
		else
			Gen_As(e, qdc_trap_thinice);
		return;
	}
	if (!corridor && Rnd() < 0.2 && Gen_Spot(c, SPOT_ANY))
	{
		// In the open: a bad roof, or a grave
		Tile_Use(spot_x, spot_y, 0);
		e = spawn();
		setorigin(e, Grid_Pos(spot_x, spot_y));
		if (Rnd() < 0.45)
			Gen_As(e, qdc_trap_fall);
		else
			Gen_As(e, qdc_trap_grave);
		return;
	}
	if ((level_num == 3 || level_num == 1) && r < ((level_num == 3) ? 0.35 : 0.12) && Put_Lash(c))
		return;
	if (r < 0.62)
	{
		if (Gen_Choke(c, 2, TRUE))
		{
			Put_GapTrap(choke, choke_yaw, TRUE);
			return;
		}
		if (Gen_Choke(c, 2, FALSE))
		{
			Put_GapTrap(choke, choke_yaw, FALSE);
			return;
		}
	}
	if (!corridor && r > 0.3 && Rnd() < 0.5)
		for (w = 4; w > 2; w--)          // a blade needs a wider gap to fill
			if (Gen_Choke(c, w, FALSE))
			{
				Put_Inset(choke);
				e = Gen_Piece("blade", choke);
				e.speed = (150 + Rnd() * 60) * ((Rnd() < 0.5) ? 1 : -1);
				Gen_As(e, qdc_trap_blade);
				return;
			}
	if (Put_Spitter(c, corridor))
		return;
	if (level_num == 3)
		Put_Lash(c);
}

// The floor in front of a chest gives way to spikes, or bites.
void Put_Guard(entity chest, vector from)
{
	vector o = chest.origin - from * 96;
	float x = floor((o_x - gd_ox) / QDC_TILE + 0.5), y = floor((o_y - gd_oy) / QDC_TILE + 0.5), i, j;
	for (j = y - 1; j <= y; j++)
		for (i = x - 1; i <= x; i++)
			if (Grid_At(i, j) != '.' && Grid_At(i, j) != ',' && Grid_At(i, j) != '=' || tile_used[j * gd_w + i])
				return;
	for (j = y - 1; j <= y; j++)
		for (i = x - 1; i <= x; i++)
			tile_used[j * gd_w + i] = TRUE;
	o = [gd_ox + x * QDC_TILE, gd_oy + y * QDC_TILE, 0];
	entity e;
	if (Rnd() < 0.4)
	{
		e = spawn();
		setorigin(e, o);
		Gen_As(e, qdc_trap_fall);
		return;
	}
	if (level_num < 3)
	{
		Put_Spikes(o);
		return;
	}
	e = spawn();
	setorigin(e, o + '0 0 1');
	Gen_As(e, qdc_trap_snap);
}

// Scenery. The Flesh Temple gets the most.
// Some of the Flesh Temple's rooms are bleeding: down the walls you can see,
// and out of the dark overhead.
void Put_Bleeding(float c)
{
	float x, y, d, i, n = 0;
	entity e;
	for (y = Cell_Y(c) * CELL; y < Cell_Y(c) * CELL + CELL; y++)
	for (x = Cell_X(c) * CELL; x < Cell_X(c) * CELL + CELL; x++)
	{
		float k = Grid_At(x, y);
		if (k != '.' && k != ',' && k != '=')
			continue;
		for (d = 0; d < 3 && n < 14; d++)
		{
			// the north wall, then west and east
			float dx = (d == 1) ? -1 : ((d == 2) ? 1 : 0), dy = (d == 0);
			if (Grid_At(x + dx, y + dy) != '#' || Rnd() > (d ? 0.32 : 0.62))
				continue;
			e = spawn();
			setorigin(e, Grid_Pos(x, y) + [dx * 31.5, dy * 31.5, 0]);
			e.angles = [0, (d == 0) ? 270 : ((d == 1) ? 0 : 180), 0];
			e.netname = strcat("qdc_bleed", ftos(1 + RndInt(3)));
			e.scale = 1.07;
			Decor_Is(e.netname, DECOR_WALL, 0, 0, FALSE);
			On_Wall(e, [dx, dy, 0]);
			Gen_As(e, qdc_decor);
			n++;
		}
	}
	n = Cell_Corridor(c) ? 3 : 6 + RndInt(4);
	for (i = 0; i < n; i++)
	{
		if (!Gen_Spot(c, SPOT_ANY))
			return;
		e = spawn();
		setorigin(e, Grid_Pos(spot_x, spot_y) + [(Rnd() - 0.5) * 30, (Rnd() - 0.5) * 30, 0.4]);
		e.angles = [0, Rnd() * 360, 0];
		e.scale = 0.8 + Rnd() * 0.6;
		e.netname = "qdc_drip";
		Decor_Is(e.netname, DECOR_FLAT, 0, 0, FALSE);
		Gen_As(e, qdc_decor);
	}
}

void Put_Stains(float c);
void Put_Decor(float c)
{
	float corridor = Cell_Corridor(c), i, n, tries = 0;
	entity e;
	n = corridor ? RndInt(3) : 4 + RndInt(3);
	if (level_num == 3 || level_num == 4)
		n = corridor ? 1 + RndInt(2) : 5 + RndInt(3);
	string had = "";
	for (i = 0; i < n && tries < 20; tries++)
	{
		Decor_Pick(level_num, Rnd());
		if (dk_model == had || (corridor && dk_wide))
			continue;
		vector o = '0 0 0';
		float yaw = 0;
		if (dk_mount == DECOR_HANG)
		{
			if (!Gen_Spot(c, SPOT_ANY))
				return;
			o = Grid_Pos(spot_x, spot_y);
			if (o_z)
				continue;            // the chain is as long as the walls are high
			yaw = 270 + (Rnd() - 0.5) * 80;
			Tile_Use(spot_x, spot_y, 0);
		}
		else
		{
			if (!Gen_WallSpot(c, 16, dk_mount == DECOR_WALL, dk_wide))
				return;
			if (dk_mount == DECOR_WALL && wall_yaw == 90)
				continue;
			o = Grid_Pos(spot_x, spot_y) + wall_dir * (32 - dk_deep);
			yaw = wall_yaw + ((dk_mount == DECOR_WALL) ? 0 : (Rnd() - 0.5) * 24);
			Tile_Use(spot_x, spot_y, 0);
			if (dk_wide)
			{
				Tile_Keep(spot_x, spot_y);
				tile_used[spot_y * gd_w + spot_x] = 2;
			}
		}
		had = dk_model;
		e = spawn();
		setorigin(e, o);
		e.angles = [0, yaw, 0];
		e.netname = dk_model;
		if (dk_mount == DECOR_WALL)
			On_Wall(e, [-cos(yaw * M_PI / 180), -sin(yaw * M_PI / 180), 0]);
		Gen_As(e, qdc_decor);
		i++;
	}
	// Something drawn on the floor, with candles around it
	if (level_num > 1 && !corridor && Rnd() < 0.24 && Gen_Spot(c, SPOT_CLEAR))
	{
		Tile_Use(spot_x, spot_y, 1);
		Decor_Is("qdc_sigil", DECOR_FLAT, 0, 0, FALSE);
		e = spawn();
		setorigin(e, Grid_Pos(spot_x, spot_y) + '0 0 0.4');
		e.angles = [0, Rnd() * 360, 0];
		e.netname = dk_model;
		e.scale = 1.3;
		Gen_As(e, qdc_decor);
	}
	// The Flesh Temple's own idea of an avenue
	if (level_num == 3 && !corridor && Rnd() < 0.42 && Gen_Spot(c, SPOT_CLEAR))
	{
		Tile_Use(spot_x, spot_y, 2);
		vector mid = Grid_Pos(spot_x, spot_y);
		for (i = -1; i <= 1; i++)
		{
			float up = Rnd();
			Decor_Is((up < 0.5) ? "qdc_downcross" : ((i == 0 || up < 0.75) ? "qdc_cross" : "qdc_xcross"), DECOR_FLOOR, 0, 12, TRUE);
			e = spawn();
			setorigin(e, mid + [i * 112, i ? -24 : 16, 0]);
			e.angles = [0, 270 + (Rnd() - 0.5) * 16, 0];
			e.netname = dk_model;
			e.scale = i ? 1.4 : 1.75;
			Gen_As(e, qdc_decor);
		}
	}
	Put_Stains(c);
}

void Put_Stains(float c)
{
	float i, n;
	entity e;
	if (level_num == 3 && Rnd() < 0.36)
		Put_Bleeding(c);
	n = (level_num == 3 || level_num == 4 || Place_Cave(level_num)) ? 2 + RndInt(3) : ((Rnd() < 0.4) ? 1 : 0);
	for (i = 0; i < n; i++)
	{
		if (!Gen_Spot(c, SPOT_ANY))
			return;
		Decor_Is((Rnd() < 0.6) ? "qdc_blood1" : "qdc_blood2", DECOR_FLAT, 0, 0, FALSE);
		e = spawn();
		setorigin(e, Grid_Pos(spot_x, spot_y) + '0 0 0.3');
		e.angles = [0, Rnd() * 360, 0];
		e.scale = 0.7 + Rnd() * 0.6;
		e.netname = dk_model;
		Gen_As(e, qdc_decor);
	}
}

// --- filling one room ------------------------------------------------------------------
float gen_grenades;        // the launcher that opens secrets has been placed

.float qdc_to;
void qdc_way();
void Put_Veins(float c);              // mine.qc
// The way back from a key to its door: a pair of rifts, shut until the key is
// taken or the switch is pressed, if it is far enough to be a bore.
void Put_Rifts(float c)
{
	float i, k, l;
	for (k = 1; k <= lock_n; k++)
	{
		for (l = -1, i = 0; i < cw * ch; i++)
			if (cell_lock[i] == k)
				l = cell_from[i];
		if (l < 0 || key_cell[k] < 0 || (c != l && c != key_cell[k]))
			continue;
		Hops_From(key_cell[k], TRUE);
		if (hops[l] < 3 || !Gen_Spot(c, SPOT_WALL))
			continue;
		Tile_Use(spot_x, spot_y, 1);
		Tile_Keep(spot_x, spot_y);
		entity e = spawn();
		setorigin(e, Grid_Pos(spot_x, spot_y));
		e.angles = [0, wall_yaw, 0];
		e.rift_lock = k;
		e.plan_mark = strzone(strcat("R ", ftos(spot_x + 0.5), " ", strcat(ftos(spot_y + 0.5), " ")));
		Gen_As(e, qdc_rift);
	}
}

void Gen_Fill(float c)
{
	float role = cell_role[c], i, n;
	entity e;
	vector o = Gen_Special(c);
	float sx = spot_x, sy = spot_y;

	if (role == ROLE_START)
	{
		n = Cell_Y(c) * CELL + max(1, Grid_Plug(c, 3));      // just inside the closed way out behind them
		Tile_Use(Cell_X(c) * CELL + 7, n + 1, 2);
		i = 0;
		for (e = find(world, classname, "info_player_start"); e; e = find(e, classname, "info_player_start"))
		{
			setorigin(e, Grid_Pos(Cell_X(c) * CELL + 7 + (i & 1), n + floor(i / 2)) + '0 0 25');
			e.angles = '0 90 0';
			i++;
		}
		if (Place_Cave(level_num))
		{
			// Daylight, of a sort: back up to the wood
			e = spawn();
			setorigin(e, Grid_Pos(Cell_X(c) * CELL + 7, n) + '108 -4 28');
			e.qdc_to = delve_on ? delve_from : Place_Above(level_num);
			e.message = Level_Name(e.qdc_to);
			e.height = 46;
			Gen_As(e, qdc_way);
			local entity door = spawn();
			setmodel(door, "progs/qdc_lonedoor.mdl");
			setorigin(door, e.origin - '0 0 28');
			door.angles = '0 90 0';
		}
	}
	if (role == ROLE_EXIT)
	{
		Tile_Use(sx, sy, 1);
		Gen_Gate(o, "");
	}
	if (role == ROLE_KEY)
	{
		float k = -cell_named[c];
		cell_named[c] = 0;
		Tile_Use(sx, sy, 1);
		if (lock_kind[k] == 3)
		{
			e = Gen_Piece("switch", o);
			setorigin(e, o - [0, 0, e.mins_z]);
			e.target = strcat("lock", ftos(k));
			e.message = "Somewhere, a door grinds open";
			e.rift_lock = k;
			Gen_As(e, qdc_switch);
			Gen_Mark("W", sx, sy);
		}
		else
		{
			Gen_Piece("pedestal", o);
			e = spawn();
			setorigin(e, o + '0 0 28');
			e.qdc_key = lock_kind[k];
			e.rift_lock = k;
			Gen_As(e, qdc_keyitem);
			Gen_Mark((e.qdc_key == 1) ? "S" : "G", sx, sy);
		}
	}
	if (role == ROLE_VAULT || role == ROLE_SECRET)
	{
		// The room's reason for being here
		Tile_Use(sx, sy, 1);
		Tile_Keep(sx, sy);
		e = spawn();
		setorigin(e, o);
		e.angles = '0 270 0';
		e.ch_rarity = (role == ROLE_SECRET) ? ((Rnd() < 0.12) ? RARITY_LEGENDARY : RARITY_ACCURSED) : RARITY_ENCHANTED;
		e.ch_gear = (Rnd() < 0.35) ? 2 : 1;
		if (Rnd() < 0.3)
			e.ch_item = ITEM_GRENADES + RndInt(3);
		e.ch_gems = (role == ROLE_SECRET) ? 1 : (Rnd() < 0.3);
		e.ch_gold = 40 + RndInt(60) + ((role == ROLE_SECRET) ? 60 + RndInt(80) : 0);
		if (role == ROLE_SECRET)
			e.ch_rockets = 6;
		e.ch_potions = 1;
		Gen_As(e, qdc_chest);
	}
	Put_Rifts(c);
	// A brazier past every lock
	if (cell_lock[c] || (Place_Hall(level_num) && c == gen_exit))
	{
		if (Gen_Spot(c, SPOT_WALL))
		{
			Tile_Use(spot_x, spot_y, 1);
			o = Grid_Pos(spot_x, spot_y);
			e = Gen_Piece("brazier", o);
			e.solid = SOLID_BSP;
			e.movetype = MOVETYPE_PUSH;
			setorigin(e, o);
			e = spawn();
			setorigin(e, o + '0 0 26');
			Gen_As(e, qdc_checkpoint);
			Gen_Mark("C", spot_x, spot_y);
		}
	}
	if (role == ROLE_BOSS)
		return;

	// Named ones first: they need the space.
	if (cell_named[c] > 0 && autocvar_qdc_density > 0 && Gen_Spot(c, SPOT_ANY))
	{
		Tile_Use(spot_x, spot_y, 1);
		e = Put_Monster(0, spot_x, spot_y, 0);
		e.qdc_named = cell_named[c];
		e.qdc_mutant = (Rnd() < 0.5 + run_num * 0.2) ? Mut_Random() : 0;
		if (role == ROLE_GUARD)
			e.qdc_group = 77;
		Gen_As(e, qdc_monster);
	}

	float corridor = Cell_Corridor(c), dressed = FALSE;
	if (plan_drawn && !corridor && place_name[Place_Slot(cell_place[c])] != "" && cell_place[c] != 'c')
	{
		dressed = TRUE;
		Place_Dress(c);
	}

	// Traps
	if (role != ROLE_START && role != ROLE_SECRET && role != ROLE_EXIT)
	{
		if (Rnd() < 0.44 + level_deep * 0.06)
			Put_Trap(c, corridor);
		if (!corridor && Rnd() < 0.05 + level_deep * 0.05)
			Put_Trap(c, corridor);
	}

	// Things to break
	n = corridor ? RndInt(4) : (dressed ? RndInt(3) : 3 + RndInt(5));
	for (i = 0; i < n; i++)
	{
		// Two things side by side would block a corridor.
		if (corridor && Gen_Spot(c, SPOT_WALL))
		{
			if (Rnd() < 0.4) Put_Prop(c, "barrel", BRK_BARREL);
			else Put_Prop(c, "urn", BRK_URN);
			Tile_Use(spot_x, spot_y, 2);
			continue;
		}
		float r = Rnd();
		if (r < 0.5) Put_Prop(c, strcat("crate", ftos(RndInt(4))), BRK_CRATE);
		else if (r < 0.72) Put_Prop(c, "barrel", BRK_BARREL);
		else Put_Prop(c, "urn", BRK_URN);
	}

	if (delve_mod == DELVE_RICH && !corridor && role != ROLE_START && role != ROLE_BOSS && Rnd() < 0.3)
	{
		e = Put_Chest(c, RARITY_ENCHANTED);
		if (e)
		{
			e.ch_gold = 60 + RndInt(60);
			e.ch_gems = 1;
			Gen_As(e, qdc_chest);
		}
	}
	// A cave has a good chest by the way out and one in the vault. In the three under the
	// Tithewood the one in the vault keeps a piece of that cave's set.
	// And the end of every one of them, and of the first three levels, has the large one.
	if (role == ROLE_EXIT && !(delve_on && delve_floor < delve_floors))
	{
		e = Put_Chest(c, RARITY_ACCURSED);
		if (e)
		{
			Tile_Use(spot_x, spot_y, 1);         // it is as wide as three
			setorigin(e, e.origin - wall_dir * 20);
			e.ch_hoard = HOARD_DEEP;
			Gen_As(e, qdc_chest);
		}
		else
			dprint("hoard: no wall for it\n");
	}
	else if (Place_Cave(level_num) && (role == ROLE_EXIT || role == ROLE_VAULT))
	{
		e = Put_Chest(c, RARITY_ENCHANTED);
		if (e)
		{
			if (role == ROLE_VAULT && level_num <= PLACE_PITS && !delve_on)
				e.ch_set = Set_Home();
			else
				e.ch_gear = 1;
			e.ch_gold = 60;
			e.ch_gems = 1;
			Gen_As(e, qdc_chest);
		}
	}

	// Supplies are locked up. Nothing worth having lies about on the floor.
	if (!gen_grenades && role != ROLE_START && role != ROLE_SECRET && role != ROLE_VAULT && cell_region[c] == 0)
	{
		e = Put_Chest(c, (level_num > 1) ? RARITY_ENCHANTED : RARITY_COMMON);
		if (e)
		{
			gen_grenades = TRUE;
			e.ch_item = ITEM_GRENADES + ((level_num > 1) ? RndInt(3) : 0);
			e.ch_rockets = 4;
			Gen_As(e, qdc_chest);
		}
	}
	else if (role != ROLE_SECRET && role != ROLE_VAULT && (role == ROLE_START || Rnd() < (corridor ? 0.4 : 0.72)))
	{
		e = Put_Chest(c, 0);
		if (e)
		{
			e.ch_potions = (role == ROLE_START || Rnd() < 0.6);
			e.ch_rockets = (Rnd() < 0.5) ? 2 + RndInt(3) : 0;
			e.ch_nails = (Rnd() < 0.36) ? 40 + RndInt(40) : 0;
			e.ch_gear = (Rnd() < 0.3);
			e.ch_gems = (Rnd() < 0.24);
			e.ch_gold = 10 + RndInt(30);
			if (role != ROLE_START && !corridor && Rnd() < 0.16 + level_deep * 0.05)
				Put_Guard(e, wall_dir);
			e.ch_rigged = (role != ROLE_START && Rnd() < 0.04 + level_deep * 0.02);
			Gen_As(e, qdc_chest);
		}
	}
	if (level_num == PLACE_MINE && !corridor && role != ROLE_START)
		Put_Veins(c);
	if (!dressed)
		Put_Decor(c);
	else if (level_num == 3)
		Put_Stains(c);

	if (role == ROLE_START || role == ROLE_EXIT || role == ROLE_SECRET || autocvar_qdc_density <= 0)
		return;
	if (corridor)
	{
		// A few things in the dark, or nothing at all, or spikes.
		if (Rnd() < 0.62)
			Put_Pack(c, Pack_Few(), 0);
		if (Rnd() < 0.3 && kit_px[cell_room[c]] >= 0)
			Put_Spikes(Cell_Org(c) + [(kit_px[cell_room[c]] + 1) * QDC_TILE, (kit_py[cell_room[c]] + 1) * QDC_TILE, 0]);
		return;
	}
	pack_formed = dressed;              // standing in ranks where the plan put them
	Put_Pack(c, dressed ? Place_Pack(c) : Pack_Pick(), (role == ROLE_GUARD) ? 77 : 0);
	pack_formed = FALSE;
	if (role == ROLE_GUARD || (delve_mod == DELVE_FULL && Rnd() < 0.6) || (cell_named[c] <= 0 && Rnd() < 0.08 + level_deep * 0.05 + run_num * 0.08))
		Put_Pack(c, Pack_Pick(), (role == ROLE_GUARD) ? 77 : 0);
}

void Gen_Gate(vector o, string tn)
{
	Gen_Piece("gate", o);
	entity e = spawn();
	setorigin(e, o + '0 0 28');
	e.targetname = tn;
	Gen_As(e, qdc_exit);
	Gen_Mark("E", floor((o_x - gd_ox) / QDC_TILE), floor((o_y - gd_oy) / QDC_TILE));
}

void Gen_Ambush(vector o, float mon, string tn)
{
	entity e = spawn();
	setorigin(e, o);
	e.qdc_mon = mon;
	e.targetname = tn;
	Gen_As(e, qdc_monster);
}

void Place_BossHall(vector pit);
void Place_Forge(vector pit);         // mine.qc
void qdc_kinglair();
void Place_Larder(vector pit);
void Gen_Boss()
{
	vector o = Cell_Org(gen_exit + cw);
	vector pit = o + [16 * QDC_TILE, 17 * QDC_TILE, 0];
	entity e = spawn();
	if (delve_on && delve_mouth < 0)
	{
		setorigin(e, pit + '0 0 26');
		e.target = "boss_dead";
		Gen_As(e, qdc_kinglair);
		Gen_Gate(pit + [0, 9 * QDC_TILE, 0], "boss_dead");
		Place_Forge(pit);
		return;
	}
	if (level_num == PLACE_LARDER)
	{
		setorigin(e, pit + '0 0 26');
		e.height = 700;
		e.target = "boss_dead";
		Gen_As(e, qdc_hoarlair);
		Gen_Gate(pit + [0, 9 * QDC_TILE, 0], "boss_dead");
		Place_Larder(pit);
		return;
	}
	setorigin(e, pit + ((gen_bosskind == HZ_FURNACE) ? '0 0 -56' : '0 0 24'));
	e.hz_kind = gen_bosskind;
	e.targetname = "boss";
	e.target = "boss_dead";
	e.qdc_pos = pit + [0, -5 * QDC_TILE, 24];
	Gen_As(e, qdc_boss);
	e = spawn();
	setorigin(e, o + [8 * QDC_TILE, 4.5 * QDC_TILE, 24]);
	e.target = "boss";
	e.height = 130;
	Gen_As(e, qdc_trigger);
	Gen_Gate(pit + [0, 8 * QDC_TILE, 0], "boss_dead");

	Gen_As(Gen_Piece("pylon", pit + [-5 * QDC_TILE, -4 * QDC_TILE, 0]), qdc_pylon);
	Gen_As(Gen_Piece("pylon", pit + [5 * QDC_TILE, -4 * QDC_TILE, 0]), qdc_pylon);
	Gen_As(Gen_Piece("pylon", pit + [0, 5 * QDC_TILE, 0]), qdc_pylon);

	if (gen_bosskind == HZ_FURNACE && level_num == 4)
	{
	Gen_Ambush(pit + [-8 * QDC_TILE, 5 * QDC_TILE, 26], MON_FIEND, "boss_wave1");
	Gen_Ambush(pit + [8 * QDC_TILE, 5 * QDC_TILE, 26], MON_FIEND, "boss_wave1");
	Gen_Ambush(pit + [-8 * QDC_TILE, -5 * QDC_TILE, 26], MON_FIEND, "boss_wave2");
	Gen_Ambush(pit + [8 * QDC_TILE, -5 * QDC_TILE, 26], MON_FIEND, "boss_wave2");
	Gen_Ambush(pit + [0, 6.5 * QDC_TILE, 26], MON_HELLKNIGHT, "boss_wave2");
	}

	// Supplies along the walls
	float i;
	for (i = 0; i < 5; i++)
	{
		e = spawn();
		setorigin(e, pit + [(i & 1) ? 11 * QDC_TILE : -11 * QDC_TILE, (i - 2) * 3.5 * QDC_TILE, 0]);
		e.angles = [0, (i & 1) ? 180 : 0, 0];
		e.ch_potions = 1;
		e.ch_rockets = (i & 1) ? 0 : 4;
		e.ch_nails = (i & 1) ? 40 : 0;
		Gen_As(e, qdc_chest);
	}
	for (i = 0; i < 10; i++)
	{
		string nm = (i < 4) ? "barrel" : "urn";
		vector p = o + [(4 + ((i & 1) ? 24 : 0) + Rnd()) * QDC_TILE, (7 + i * 2) * QDC_TILE, 0];
		e = Gen_Piece(nm, p);
		setorigin(e, p - [0, 0, e.mins_z]);
		e.qdc_kind = (i < 4) ? BRK_BARREL : BRK_URN;
		Gen_As(e, qdc_breakable);
	}
	if (gen_bosskind != HZ_FURNACE || level_num != 4)
		Hall_Stones(pit);
	Place_BossHall(pit);
}

// Which hand-made named monsters live here
float Gen_NamedFor(float n)
{
	if (level_num == PLACE_BARROW) return (n % 3 == 0) ? 13 : ((n % 3 == 1) ? 4 : 3);
	if (level_num == PLACE_CHAPEL) return (n % 3 == 0) ? 14 : ((n % 3 == 1) ? 5 : 12);
	if (level_num == PLACE_PITS) return (n % 3 == 0) ? 15 : ((n % 3 == 1) ? 8 : 3);
	if (level_num == PLACE_POST) return (n % 3 == 0) ? 16 : ((n % 3 == 1) ? 1 : 17);
	if (level_num == PLACE_MEWS) return (n % 3 == 0) ? 17 : ((n % 3 == 1) ? 4 : 8);
	if (level_num == PLACE_COLD) return (n % 3 == 0) ? 20 : ((n % 3 == 1) ? 19 : 4);
	if (level_num == PLACE_LARDER) return (n % 3 == 0) ? 21 : ((n % 3 == 1) ? 19 : 20);
	if (level_num == PLACE_UNDER) return (n % 3 == 0) ? 23 : ((n % 3 == 1) ? 24 : 4);
	if (level_num == PLACE_MINE) return 26 + n % 3;
	if (level_num == PLACE_SALT) return (n % 3 == 0) ? 29 : ((n % 3 == 1) ? 30 : 14);
	if (level_num == PLACE_HALLS) return (n % 3 == 0) ? 22 : ((n % 3 == 1) ? 24 : 25);
	if (level_num == 1) return 1 + (n & 1);
	if (level_num == 2) return 3 + n % 3;
	if (level_num == 3) return (n % 4 == 3) ? 12 : ((n % 4 == 2) ? 10 : 6 + n % 4);
	return (n % 3 == 0) ? 8 : ((n % 3 == 1) ? 9 : 11);
}

// Everyone gets the plan as an entity of its own, including late joiners: the
// usual serverinfo strings are cut short for players on other machines.
entity plan_ent;
float Plan_Send(entity to, float flags)
{
	WriteByte(MSG_ENTITY, CSENT_PLAN);
	WriteString(MSG_ENTITY, self.message);
	WriteString(MSG_ENTITY, gen_marks);
	return TRUE;
}

// Something on the map has come or gone.
void Plan_Mark(string mark, float on)
{
	if (!plan_ent || mark == "")
		return;
	gen_marks = strzone(on ? strcat(gen_marks, mark) : strreplace(mark, "", gen_marks));
	plan_ent.SendFlags = 1;
}

void Plan_Share()
{
	entity e = spawn();
	e.classname = "plan";
	e.message = strzone(Layout_Write());
	gen_marks = strzone(gen_marks);
	plan_ent = e;
	e.pvsflags = PVSF_IGNOREPVS;
	e.SendEntity = Plan_Send;
	e.SendFlags = 1;
}

// What somebody left on the floor of a room in here (rime.qc has the words)
void Gen_Notes()
{
	float first = 0, n = 0, i, tries;
	if (delve_on)
		return;
	if (level_num == PLACE_COLD) { first = 8; n = 3; }
	if (level_num == PLACE_LARDER) { first = 11; n = 1; }
	if (level_num == PLACE_UNDER) { first = 12; n = 1; }
	if (level_num == PLACE_HALLS) { first = 13; n = 1; }
	for (tries = 0, i = 0; tries < 60 && i < n; tries++)
	{
		float c = RndInt(cw * ch);
		if (!cell_used[c] || Cell_Corridor(c) || cell_role[c] == ROLE_BOSS || cell_role[c] == ROLE_SECRET || cell_role[c] == ROLE_EXIT || !Gen_Spot(c, SPOT_CLEAR))
			continue;
		Tile_Use(spot_x, spot_y, 0);
		entity e = spawn();
		setorigin(e, Grid_Pos(spot_x, spot_y) + '0 0 1');
		e.angles = [0, 250 + Rnd() * 40, 0];
		e.count = first + i;
		Gen_As(e, qdc_note);
		i++;
	}
}

void Gen_Level()
{

	float i, tries;
	gen_done = TRUE;
	Rnd_Seed(autocvar_qdc_seed ? autocvar_qdc_seed * 101 + level_num * 977 + run_num * 13 : floor(random() * 500000));
	for (i = 0; i < 9; i++)
		Rnd();
	if (!Kit_Load(mapname))
		return;
	cw = Place_Cave(level_num) ? 5 : ((level_num == 1 || level_num == 4) ? 6 : 7);
	ch = (Place_Hall(level_num) && level_num != 4) ? 6 : Place_Cave(level_num) ? 4 : (level_num == 4) ? 8 : ((level_num == 1) ? 5 : 6);
	plan_drawn = (autocvar_qdc_rooms == 1 && !delve_on && Plan_Drawn());
	for (tries = 0; tries < 400 && !plan_drawn; tries++)
		if (Plan_Try())
			break;
	if (plan_drawn)
		Plan_Loops();
	dprint("generate: plan ", ftos(tries), "\n");
	Plan_Rooms();
	Grid_Build();
	for (i = 0; i < gd_w * gd_h; i++)
		tile_used[i] = tile_keep[i] = FALSE;

	// Homes for the named ones: whoever holds a key, the guards, then anywhere.
	float n = RndInt(12), left = 3 + (level_num > 2) + min(3, run_num);
	if (Place_Cave(level_num))
	{
		n = 0;                 // whoever the place belongs to is always there
		left = (delve_on ? 1 + (delve_mod == DELVE_NAMED) * 4 : 2) + min(3, run_num);
		if (delve_on && delve_mouth >= 0)
			n = RndInt(3);
	}
	for (i = 0; i < cw * ch; i++)
		if ((cell_role[i] == ROLE_GUARD || cell_named[i] == 100) && left > 0)
		{
			cell_named[i] = Gen_NamedFor(n);
			n++;
			left--;
		}
	for (tries = 0; tries < 200 && left > 0; tries++)
	{
		i = RndInt(cw * ch);
		if (!cell_used[i] || cell_named[i] > 0 || Cell_Corridor(i) || (cell_role[i] != ROLE_VAULT && cell_role[i] != ROLE_PLAIN) || cell_deep[i] < 2)
			continue;
		cell_named[i] = Gen_NamedFor(n);
		n++;
		left--;
	}

	for (i = 0; i < cw * ch; i++)
		if (cell_named[i] == 100)
			cell_named[i] = 0;

	for (i = 0; i <= 5; i++)
		key_cell[i] = -1;
	for (i = 0; i < cw * ch; i++)
		if (cell_role[i] == ROLE_KEY && cell_named[i] < 0)
			key_cell[-cell_named[i]] = i;

	Gen_Models();
	gen_marks = "";
	gen_grenades = FALSE;
	Gen_Links();
	for (i = 0; i < cw * ch; i++)
	{
		if (!cell_used[i])
			continue;
		Gen_Fill(i);
		if (cell_secret[i])
		{
			vector o = Cell_Org(i);
			entity e = Gen_Piece("cover0", o);
			e.targetname = strcat("secret", ftos(i));
			Gen_As(e, qdc_cover);
			e = Gen_Piece("cover1", o);
			e.targetname = strcat("secret", ftos(i));
			Gen_As(e, qdc_cover);
		}
	}
	if (Place_Hall(level_num))
		Gen_Boss();
	Gen_Notes();

	// Everyone who joins gets the plan, for their minimap and mouse.
	Plan_Share();
	dprint("generate: ", Layout_Write(), "\n");
}
