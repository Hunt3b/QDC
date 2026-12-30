// minimap.qc
// A see-through map in the corner. It only shows rooms you have been in or
// near. The village's tiles come from qdc/data/maps/qdc_village.txt, written
// together with the map (see tools/qmap.py). A random level's come from its
// kit and the layout the server sends (see shared/grid.qc).
//
// Move, resize and fade it on the settings screen (O), or hide it with N.
//
// M lays the same map over the whole screen, thin enough to fight through:
// the walls are drawn as lines and the floors hardly at all. Alt and the wheel show
// more or less of it. The left and right arrows put it at that side of the screen, clear
// of the hero in the middle.

var float autocvar_qdc_map = 1;           // show it at all
var float autocvar_qdc_map_x = 1;         // position: 0 = left edge, 1 = right edge
var float autocvar_qdc_map_y = 0;         //           0 = top,       1 = bottom
var float autocvar_qdc_map_size = 0.36;   // part of the screen's height
var float autocvar_qdc_map_alpha = 0.6;   // 1 = solid, 0.1 = barely there
var float autocvar_qdc_map_zoom = 30;     // how many tiles across
var float autocvar_qdc_big_alpha = 0.45;  // the big map: 1 = solid lines, 0.1 = barely there
#define BIG_NEAR 24
#define BIG_FAR 216                       // (the tallest country is 178)
#define BIG_TILES 88
var float autocvar_qdc_big_tiles = BIG_TILES;    // how many tiles from top to bottom
var float autocvar_qdc_big_side = 1;      // where: 0 = left, 1 = over everything, 2 = right
#define BIG_WIDE 0.42                     // how much of the screen's width it takes at a side
float big_open;                           // it is up
float big_now;                            // the tiles it shows this moment, on the way to that
float big_at;                             // and the same for the side it is at

#define MM_WALL 0
#define MM_FLOOR 1
#define MM_HAZARD 2
#define MM_DOOR 3
#define MM_SECRET 4
#define MM_CRACK 5
#define MM_WATER 6         // safe

#define MM_MAX 20736       // tiles
#define MM_SIGHT 9         // how many tiles around you get filled in
#define MM_MARKS 64

float mm_w, mm_h, mm_ox, mm_oy;
float mm_loaded;
// MM_MAX each. Pointers, because the compiler writes 28 bytes to csprogs.dat for
// every element of an ordinary array, and everyone who joins may have to fetch it.
float *mm_tile;
float *mm_seen;
float *mm_dist;             // used while exploring
float *mm_queue;
#define MM_TEAM 17
float mm_was[MM_TEAM];         // the tile each hero was last seen on, by player number

// Runs of same-coloured tiles, so a whole row of floor is one rectangle
float mm_runs;
float *mm_rx;
float *mm_ry;
float *mm_rn;
float *mm_rt;

// The big map's lines: where floor that has been seen meets wall that has
#define MM_EDGES 12000
float mm_edges;
float *mm_ex;
float *mm_ey;
float *mm_en;               // how long. Below 0: it runs north, not east

float mm_marks;
float mm_markx[MM_MARKS], mm_marky[MM_MARKS], mm_markt[MM_MARKS];   // types: letters from the file

void Map_Memory()
{
	mm_tile = (float*)memalloc(MM_MAX * sizeof(float));
	mm_seen = (float*)memalloc(MM_MAX * sizeof(float));
	mm_dist = (float*)memalloc(MM_MAX * sizeof(float));
	mm_queue = (float*)memalloc(MM_MAX * sizeof(float));
	mm_rx = (float*)memalloc(MM_MAX * sizeof(float));
	mm_ry = (float*)memalloc(MM_MAX * sizeof(float));
	mm_rn = (float*)memalloc(MM_MAX * sizeof(float));
	mm_rt = (float*)memalloc(MM_MAX * sizeof(float));
	mm_ex = (float*)memalloc(MM_EDGES * sizeof(float));
	mm_ey = (float*)memalloc(MM_EDGES * sizeof(float));
	mm_en = (float*)memalloc(MM_EDGES * sizeof(float));
	gd_t = (float*)memalloc(GRID_MAX * sizeof(float));
	kit_tile = (float*)memalloc(KIT_TILES * sizeof(float));
}

vector mm_pos, mm_size;    // where it was drawn, for dragging

string harm_tex;
void Kit_Line(string s, float room)          // (where the torches are is the server's business)
{
	if (substring(s, 0, 2) == "H ")
		harm_tex = strzone(substring(s, 2, -1));       // what is in the pits here (harm.qc)
}

string plan_layout, plan_marks;

float seen_map;                // the rooms the team had been to before we came are still to be drawn
float Seen_Cell(float c)
{
	float m = getstatf((c < 16) ? STAT_QDC_SEEN1 : ((c < 32) ? STAT_QDC_SEEN2 : STAT_QDC_SEEN3));
	return floor(m / pow(2, c % 16)) % 2;
}

void Map_Fresh()
{
	float i;
	seen_map = TRUE;
	for (i = 0; i < MM_TEAM; i++)
		mm_was[i] = -1;
}

// What there is to find, and where: a letter and a tile for each.
void Map_Marks()
{
	float i, n = tokenize(plan_marks);
	mm_marks = 0;
	for (i = 0; i + 2 < n && mm_marks < MM_MARKS; i += 3)
	{
		mm_markt[mm_marks] = str2chr(argv(i), 0);
		mm_markx[mm_marks] = stof(argv(i + 1));
		mm_marky[mm_marks] = stof(argv(i + 2));
		mm_marks++;
	}
}

// Is there one of these on this level?
float Map_Has(float letter)
{
	float i;
	for (i = 0; i < mm_marks; i++)
		if (mm_markt[i] == letter)
			return TRUE;
	return FALSE;
}

// The plan of a random level. FALSE if the server hasn't sent it yet.
float Map_LoadLayout()
{
	string l = plan_layout;
	if (l == "" || !Kit_Load(mapname) || !Layout_Read(l))
		return FALSE;
	Places_Load(mapname);
	mm_w = gd_w;
	mm_h = gd_h;
	mm_ox = gd_ox;
	mm_oy = gd_oy;
	float i, c, t;
	for (i = 0; i < mm_w * mm_h; i++)
	{
		c = gd_t[i];
		t = MM_FLOOR;
		if (c == '#' || c == 'O') t = MM_WALL;
		else if (c == '~') t = MM_HAZARD;
		else if (c == 'w') t = MM_WATER;
		else if (c == 'D') t = MM_DOOR;
		else if (c == 'X') t = MM_CRACK;
		else if (cell_secret[floor(floor(i / mm_w) / CELL) * cw + floor((i % mm_w) / CELL)]) t = MM_SECRET;
		mm_tile[i] = t;
		mm_seen[i] = FALSE;
	}
	Map_Marks();
	mm_loaded = 1;
	Map_Fresh();
	return TRUE;
}

void Plan_Update()
{
	string l = readstring(), m = readstring();
	float same = (mm_loaded == 1 && plan_layout != "" && l == plan_layout);
	plan_marks = strzone(m);
	if (same)
	{
		// The server sends it again now and then. What has been explored stays.
		Map_Marks();
		return;
	}
	plan_layout = strzone(l);
	mm_loaded = 0;
}

// The country outside is the same every time, so what you have seen of it is
// kept in a file until somebody starts a new campaign: one letter for every
// six tiles.
float seen_changed, seen_save;
#define SEEN_PLACES "qdc_village qdc_woods qdc_marrow qdc_far qdc_fell qdc_rime qdc_ash qdc_roost qdc_pans qdc_clints qdc_grike"

float Map_Kept() { return strstrofs(strcat(" ", SEEN_PLACES, " "), strcat(" ", mapname, " ")) >= 0; }

void Map_Keep()
{
	if (!seen_changed || mm_loaded != 1 || !Map_Kept())
		return;
	seen_changed = FALSE;
	float f = fopen(strcat("qdc_seen_", mapname, ".txt"), FILE_WRITE), x, y, i, v;
	if (f < 0)
		return;
	fputs(f, strcat(ftos(mm_w), " ", ftos(mm_h), "\n"));
	for (y = 0; y < mm_h; y++)
	{
		string s = "";
		for (x = 0; x < mm_w; x += 6)
		{
			v = 0;
			for (i = 0; i < 6 && x + i < mm_w; i++)
				if (mm_seen[y * mm_w + x + i])
					v += pow(2, i);
			s = strcat(s, chr2str(48 + v));
		}
		fputs(f, s, "\n");
	}
	fclose(f);
}

void Map_Recall()
{
	float f = fopen(strcat("qdc_seen_", mapname, ".txt"), FILE_READ), x, y, i, v;
	if (f < 0)
		return;
	if (tokenize(fgets(f)) >= 2 && stof(argv(0)) == mm_w && stof(argv(1)) == mm_h)
		for (y = 0; y < mm_h; y++)
		{
			string s = fgets(f);
			for (x = 0; x < mm_w; x += 6)
			{
				v = str2chr(s, x / 6) - 48;
				for (i = 0; i < 6 && x + i < mm_w && v > 0; i++)
					if (v & pow(2, i))
						mm_seen[y * mm_w + x + i] = TRUE;
			}
		}
	fclose(f);
}

// A new campaign: all of it is unknown again. The title screen says when one begins, but
// it only counts once you leave the town.
var float autocvar_qdc_newgame = 0;
void World_Forget();        // worldmap.qc
void Map_Forget()
{
	float i, f, n = tokenize(SEEN_PLACES);
	for (i = 1; i < n; i++)              // all but the first: everybody knows Hallowmere
	{
		f = fopen(strcat("qdc_seen_", argv(i), ".txt"), FILE_WRITE);
		if (f >= 0)
			fclose(f);
	}
	World_Forget();
	cvar_set("qdc_newgame", "0");
}

void Map_Load()
{
	if (autocvar_qdc_newgame && mapname != "qdc_village")
		Map_Forget();
	if (Place_Random(getstatf(STAT_QDC_LEVEL)))
	{
		Map_LoadLayout();
		return;
	}
	if (!Map_Kept())
		return;              // the level number hasn't arrived yet
	mm_loaded = -1;
	float f = fopen(strcat("maps/", mapname, ".txt"), FILE_READ);
	if (f < 0)
		return;
	tokenize(fgets(f));
	mm_w = stof(argv(0));
	mm_h = stof(argv(1));
	mm_ox = stof(argv(2));
	mm_oy = stof(argv(3));
	if (mm_w * mm_h > MM_MAX || !mm_w)
	{
		fclose(f);
		return;
	}
	float x, y, t = MM_WALL;
	string s;
	for (y = 0; y < mm_h; y++)
	{
		s = fgets(f);
		for (x = 0; x < mm_w; x++)
		{
			switch (str2chr(s, x))
			{
			case '.': t = MM_FLOOR; break;
			case '~': t = MM_WATER; break;         // (Harm_World in harm.qc marks what hurts)
			case 'D': t = MM_DOOR; break;
			case 'S': t = MM_SECRET; break;
			case 'X': t = MM_CRACK; break;
			default: t = MM_WALL; break;
			}
			mm_tile[y * mm_w + x] = t;
			mm_seen[y * mm_w + x] = FALSE;
		}
	}
	mm_marks = 0;
	while ((s = fgets(f)))
	{
		if (tokenize(s) < 3 || mm_marks >= MM_MARKS)
			continue;
		mm_markt[mm_marks] = str2chr(argv(0), 0);
		mm_markx[mm_marks] = stof(argv(1));
		mm_marky[mm_marks] = stof(argv(2));
		mm_marks++;
	}
	fclose(f);
	mm_loaded = 1;
	Map_Recall();
	Map_Fresh();
}

// Fill in what can be reached on foot from where we stand, up to MM_SIGHT
// tiles away. Closed doors and cracked walls block it until you're in them.
void Map_Explore(float px, float py)
{
	float i, x, y, head = 0, tail = 0, k, nx, ny, d, t;
	for (i = 0; i < mm_w * mm_h; i++)
		mm_dist[i] = 0;
	if (px < 0 || py < 0 || px >= mm_w || py >= mm_h)
		return;
	mm_queue[tail] = py * mm_w + px;
	tail++;
	mm_dist[py * mm_w + px] = 1;
	while (head < tail)
	{
		i = mm_queue[head];
		head++;
		mm_seen[i] = TRUE;
		d = mm_dist[i];
		x = i % mm_w;
		y = floor(i / mm_w);
		t = mm_tile[i];
		if (d > MM_SIGHT || t == MM_WALL)
			continue;
		if ((t == MM_DOOR && d > 1) || (t == MM_CRACK && d > 1))
			continue;
		for (k = 0; k < 4; k++)
		{
			nx = x + ((k == 0) ? 1 : ((k == 1) ? -1 : 0));
			ny = y + ((k == 2) ? 1 : ((k == 3) ? -1 : 0));
			if (nx < 0 || ny < 0 || nx >= mm_w || ny >= mm_h)
				continue;
			i = ny * mm_w + nx;
			if (mm_dist[i])
				continue;
			mm_dist[i] = d + 1;
			mm_queue[tail] = i;
			tail++;
		}
	}
}

// Turn what has been seen into rectangles to draw.
void Map_Runs()
{
	float i, x, y, t;
	mm_runs = 0;
	for (y = 0; y < mm_h; y++)
	{
		float start = 0, cur = -1;
		for (x = 0; x <= mm_w; x++)
		{
			t = -1;
			if (x < mm_w)
			{
				i = y * mm_w + x;
				if (mm_seen[i])
				{
					t = mm_tile[i];
					if (t == MM_CRACK)
						t = MM_WALL;     // don't give secrets away
				}
			}
			if (t != cur)
			{
				if (cur >= 0 && mm_runs < MM_MAX)
				{
					mm_rx[mm_runs] = start;
					mm_ry[mm_runs] = y;
					mm_rn[mm_runs] = x - start;
					mm_rt[mm_runs] = cur;
					mm_runs++;
				}
				start = x;
				cur = t;
			}
		}
	}
}

// 1 floor of some kind, 0 wall, -1 not seen
float Map_Ground(float x, float y)
{
	if (x < 0 || y < 0 || x >= mm_w || y >= mm_h)
		return -1;
	float i = y * mm_w + x;
	if (!mm_seen[i])
		return -1;
	return mm_tile[i] != MM_WALL && mm_tile[i] != MM_CRACK;
}

void Map_Edge(float x, float y, float n)
{
	if (mm_edges >= MM_EDGES)
		return;
	mm_ex[mm_edges] = x;
	mm_ey[mm_edges] = y;
	mm_en[mm_edges] = n;
	mm_edges++;
}

void Map_Lines()
{
	float x, y, from, a, b, line;
	mm_edges = 0;
	for (y = 0; y <= mm_h; y++)
		for (x = 0, from = -1, a = -1, b = -1; x <= mm_w; x++)
		{
			a = Map_Ground(x, y - 1);
			b = Map_Ground(x, y);
			line = (a >= 0 && b >= 0 && a != b);
			if (line && from < 0)
				from = x;
			if (!line && from >= 0)
			{
				Map_Edge(from, y, x - from);
				from = -1;
			}
		}
	for (x = 0; x <= mm_w; x++)
		for (y = 0, from = -1; y <= mm_h; y++)
		{
			a = Map_Ground(x - 1, y);
			b = Map_Ground(x, y);
			line = (a >= 0 && b >= 0 && a != b);
			if (line && from < 0)
				from = y;
			if (!line && from >= 0)
			{
				Map_Edge(x, from, from - y);
				from = -1;
			}
		}
}

// A filled rectangle in tile units, clipped to the map window.
float mm_cell, mm_camx, mm_camy;
void Map_Fill(float x, float y, float w, float h, vector rgb, float alpha)
{
	float x1 = mm_pos_x + mm_size_x * 0.5 + (x - mm_camx) * mm_cell;
	float y2 = mm_pos_y + mm_size_y * 0.5 - (y - mm_camy) * mm_cell;
	float x2 = x1 + w * mm_cell, y1 = y2 - h * mm_cell;
	x1 = floor(max(x1, mm_pos_x)); x2 = floor(min(x2, mm_pos_x + mm_size_x));
	y1 = floor(max(y1, mm_pos_y)); y2 = floor(min(y2, mm_pos_y + mm_size_y));
	if (x2 > x1 && y2 > y1)
		drawfill([x1, y1, 0], [x2 - x1, y2 - y1, 0], rgb, alpha, 0);
}

void Map_Icon(float x, float y, string pic, float sz, float alpha)
{
	vector p = [mm_pos_x + mm_size_x * 0.5 + (x - mm_camx) * mm_cell, mm_pos_y + mm_size_y * 0.5 - (y - mm_camy) * mm_cell, 0];
	if (p_x < mm_pos_x + sz * 0.5 || p_y < mm_pos_y + sz * 0.5 || p_x > mm_pos_x + mm_size_x - sz * 0.5 || p_y > mm_pos_y + mm_size_y - sz * 0.5)
		return;
	drawpic(p - [sz / 2, sz / 2, 0], Gfx(pic), [sz, sz, 0], '1 1 1', alpha, 0);
}

float Map_Seen(float x, float y)
{
	return mm_seen[floor(y) * mm_w + floor(x)];
}

// Is this spot in a secret room that hasn't been opened?
float Map_Hidden(vector o)
{
	if (Area_Hidden(o))
		return TRUE;
	if (mm_loaded != 1)
		return FALSE;
	float x = floor((o_x - mm_ox) / QDC_TILE), y = floor((o_y - mm_oy) / QDC_TILE);
	if (x < 0 || y < 0 || x >= mm_w || y >= mm_h)
		return FALSE;
	float i = y * mm_w + x;
	return mm_tile[i] == MM_SECRET && !mm_seen[i];
}

// Fill in the map around every hero: what one of them finds, all of them have.
void Map_Update()
{
	float e, i, x, y, found = FALSE;
	vector o;
	entity h;
	if (!mm_loaded)
		Map_Load();
	if (mm_loaded != 1)
		return;
	if (seen_map && Place_Random(getstatf(STAT_QDC_LEVEL)) && (getstatf(STAT_QDC_SEEN1) || getstatf(STAT_QDC_SEEN2) || getstatf(STAT_QDC_SEEN3)))
	{
		// Came in later than the others: they have been to these rooms already.
		for (i = 0; i < mm_w * mm_h; i++)
			if (Seen_Cell(floor(floor(i / mm_w) / CELL) * cw + floor((i % mm_w) / CELL)))
				mm_seen[i] = TRUE;
		seen_map = FALSE;
		found = TRUE;
	}
	for (h = find(world, classname, "heroview"); h; h = find(h, classname, "heroview"))
	{
		e = min(h.hv_ent, MM_TEAM - 1);
		o = Hero_Where(h);
		x = floor((o_x - mm_ox) / QDC_TILE);
		y = floor((o_y - mm_oy) / QDC_TILE);
		if (y * mm_w + x == mm_was[e])
			continue;
		mm_was[e] = y * mm_w + x;
		Map_Explore(x, y);
		found = TRUE;
	}
	if (found)
	{
		Map_Runs();
		if (big_open)
			Map_Lines();
		seen_changed = TRUE;
	}
	if (time > seen_save || seen_save > time + 60)
	{
		seen_save = time + 6;
		Map_Keep();
	}
}

// What hurts has the color of its glow (harm.qc), and water that is safe is blue
#define MAP_WATER '0.2 0.35 0.55'
var vector harm_col = '0.42 1 0.26';
vector Map_Hazard() { return harm_col * 0.82; }

// A lock on the map, in the colour of what opens it
void Map_Lock(float x, float y, vector col, float sz, float alpha)
{
	Map_Fill(x - 0.75 * sz, y - 0.75 * sz, 1.5 * sz, 1.5 * sz, '0 0 0', alpha);
	Map_Fill(x - 0.55 * sz, y - 0.55 * sz, 1.1 * sz, 1.1 * sz, col, alpha);
	Map_Fill(x - 0.14 * sz, y - 0.3 * sz, 0.28 * sz, 0.6 * sz, '0 0 0', alpha);
}

// The things worth marking. How much larger than on the corner map: grow in tiles, and
// pics for the pictures, which don't go by the tiles
void Map_Symbols(float u, float a, float grow, float pics)
{
	float i, isz = max(12, 9 * u) * pics, chest = 0.35 * max(1, grow * 0.8), keys = getstatf(STAT_QDC_KEYS), x, y, bright = min(1, a * 1.4);
	for (i = 0; i < mm_marks; i++)
	{
		x = mm_markx[i];
		y = mm_marky[i];
		// (a door stands between two tiles, and only the near one has been seen)
		if (!Map_Seen(x, y) && !((mm_markt[i] < 'C' || mm_markt[i] == 'L') && (Map_Seen(x - 1, y) || Map_Seen(x, y - 1))))
			continue;
		switch (mm_markt[i])
		{
		case 'E': Map_Fill(x - 0.8 * grow, y - 0.8 * grow, 1.6 * grow, 1.6 * grow, '0.7 0.4 1' * (0.8 + 0.2 * sin(time * 5)), bright); break;
		case 'W': Map_Fill(x - 0.45 * grow, y - 0.45 * grow, 0.9 * grow, 0.9 * grow, '1 0.55 0.2', bright); break;
		case 'C': Map_Fill(x - chest, y - chest, 2 * chest, 2 * chest, '1 0.9 0.4', bright); break;
		case 'R': Map_Fill(x - 0.6 * grow, y - 0.6 * grow, 1.2 * grow, 1.2 * grow, '0.3 0.9 1' * (0.7 + 0.3 * sin(time * 4)), bright); break;
		case 'S': if (!(keys & 1)) Map_Icon(x, y, "key_s", isz * 1.3, min(1, a * 1.6)); break;
		case 'G': if (!(keys & 2)) Map_Icon(x, y, "key_g", isz * 1.3, min(1, a * 1.6)); break;
		case 'A': if (!(keys & 1)) Map_Lock(x, y, '0.75 0.8 0.9', grow, bright); break;
		case 'B': if (!(keys & 2)) Map_Lock(x, y, '1 0.75 0.15', grow, bright); break;
		case 'L': Map_Lock(x, y, '1 0.45 0.15', grow, bright); break;
		}
	}
	// The portal home isn't in the map's file: the server puts it there (ssqc/ways.qc)
	entity e;
	for (e = findfloat(world, vendor_kind, VENDOR_PORTAL); e; e = findfloat(e, vendor_kind, VENDOR_PORTAL))
	{
		x = floor((e.base_org_x - mm_ox) / QDC_TILE);
		y = floor((e.base_org_y - mm_oy) / QDC_TILE);
		if (Map_Seen(x, y))
			Map_Fill(x - 0.8 * grow, y - 0.8 * grow, 1.6 * grow, 1.6 * grow, '0.7 0.4 1' * (0.8 + 0.2 * sin(time * 5)), bright);
	}
}

void Quest_Marks_Map(float px, float py, float a, float grow);      // below
// Friends, in the colour of their class, then us. One who is off the edge
// is shown on it, so you know which way to go. px, py: the middle of the map
void Map_Heroes(float px, float py, float a, float grow)
{
	entity e;
	float i;
	for (e = find(world, classname, "heroview"); e; e = find(e, classname, "heroview"))
	{
		if (e.hv_ent == player_localentnum)
			continue;
		vector o = Hero_Where(e);
		float halfx = mm_size_x * 0.5 / mm_cell - 1.6 * max(1, grow * 0.8), halfy = mm_size_y * 0.5 / mm_cell - 1.6 * max(1, grow * 0.8);
		float fx = (o_x - mm_ox) / QDC_TILE, fy = (o_y - mm_oy) / QDC_TILE;
		float far = max(fabs(fx - px) / halfx, fabs(fy - py) / halfy), out = (far > 1);
		if (out)
		{
			fx = px + (fx - px) / far;
			fy = py + (fy - py) / far;
		}
		if (!out)
			Map_Fill(fx - 0.7 * grow, fy - 0.7 * grow, 1.4 * grow, 1.4 * grow, '0 0 0', min(1, a * 1.6));
		Map_Fill(fx - 0.5 * grow, fy - 0.5 * grow, grow, grow, e.hv_class ? Class_Color(e.hv_class) * 1.25 : '0.4 1 0.4', min(1, a * 1.8) * (out ? 0.6 + 0.3 * sin(time * 5) : 1));
	}
	Quest_Marks_Map(px, py, a, grow);
	px = (player_org_x - mm_ox) / QDC_TILE;
	py = (player_org_y - mm_oy) / QDC_TILE;
	if (cam_first)
	{
		// The map doesn't turn with you, so show which way you look.
		makevectors([0, view_angles_y, 0]);
		for (i = 1; i <= 4; i++)
			Map_Fill(px + v_forward_x * i * 0.62 * grow - 0.3 * grow, py + v_forward_y * i * 0.62 * grow - 0.3 * grow, 0.6 * grow, 0.6 * grow, '1 0.85 0.4', min(1, a * 1.8) * (1.1 - i * 0.2));
	}
	Map_Fill(px - 0.65 * grow, py - 0.65 * grow, 1.3 * grow, 1.3 * grow, '0 0 0', min(1, a * 1.6));
	Map_Fill(px - 0.45 * grow, py - 0.45 * grow, 0.9 * grow, 0.9 * grow, '1 1 1', min(1, a * 1.8));
}

// Where a job wants you, and who has one or owes you for one (quests.qc). Off the edge it
// is shown on it, like a friend.
void Quest_Marks_Map(float px, float py, float a, float grow)
{
	float i, halfx = mm_size_x * 0.5 / mm_cell - 1.4 * max(1, grow * 0.8), halfy = mm_size_y * 0.5 / mm_cell - 1.4 * max(1, grow * 0.8);
	for (i = 0; i < qm_n; i++)
	{
		vector o = Quest_MarkOrg(i), col = Quest_MarkColor(qm_t[i]);
		float fx = (o_x - mm_ox) / QDC_TILE, fy = (o_y - mm_oy) / QDC_TILE;
		float far = max(fabs(fx - px) / halfx, fabs(fy - py) / halfy);
		if (far > 1)
		{
			if (qm_t[i] == QM_WORK)
				continue;                 // (they aren't going anywhere)
			fx = px + (fx - px) / far;
			fy = py + (fy - py) / far;
		}
		float r = (qm_t[i] == QM_GOAL) ? 0.95 : 0.7;
		// A diamond: three strips are enough at this size
		Map_Fill(fx - r * grow, fy - r * 0.45 * grow, 2 * r * grow, r * 0.9 * grow, '0 0 0', min(1, a * 1.6));
		Map_Fill(fx - r * 0.45 * grow, fy - r * grow, r * 0.9 * grow, 2 * r * grow, '0 0 0', min(1, a * 1.6));
		r = r - 0.18;
		col = col * (0.85 + 0.15 * sin(time * 5));
		Map_Fill(fx - r * grow, fy - r * 0.4 * grow, 2 * r * grow, r * 0.8 * grow, col, min(1, a * 1.8));
		Map_Fill(fx - r * 0.4 * grow, fy - r * grow, r * 0.8 * grow, 2 * r * grow, col, min(1, a * 1.8));
	}
}

// Where to look at a map this long so that none of the view is wasted beyond its ends
float Map_Middle(float at, float long, float view)
{
	return (view >= long) ? long * 0.5 : bound(view * 0.5, at, long - view * 0.5);
}

// The big one, over everything
void Map_Big(float w, float h, float u)
{
	float i, a = bound(0.1, autocvar_qdc_big_alpha, 1);
	float side = bound(0, autocvar_qdc_big_side, 2);
	big_at = big_now ? big_at + (side - big_at) * min(1, frametime * 14) : side;
	if (fabs(big_at - side) < 0.004)
		big_at = side;
	float wide = floor(w * (1 - (1 - BIG_WIDE) * fabs(big_at - 1)));
	mm_pos = [(big_at > 1) ? w - wide : 0, 0, 0];
	mm_size = [wide, h, 0];
	float want = bound(BIG_NEAR, autocvar_qdc_big_tiles, BIG_FAR);
	big_now = big_now ? big_now + (want - big_now) * min(1, frametime * 14) : want;
	mm_cell = h / big_now;
	float grow = 8 * u / mm_cell;        // the marks stay as large as they are, however many tiles there are
	mm_camx = (player_org_x - mm_ox) / QDC_TILE;
	mm_camy = (player_org_y - mm_oy) / QDC_TILE;
	// You are in the middle, but from far off that would waste half the screen near an edge:
	// there it moves over, until the whole place is in view.
	float over = bound(0, (big_now - BIG_TILES) / 72, 1);
	mm_camx += (Map_Middle(mm_camx, mm_w, wide / mm_cell) - mm_camx) * over;
	mm_camy += (Map_Middle(mm_camy, mm_h, big_now) - mm_camy) * over;
	vector haz = Map_Hazard();
	for (i = 0; i < mm_runs; i++)
	{
		if (mm_rt[i] == MM_WALL)
			continue;
		vector col = '0.62 0.54 0.42';
		float ta = a * 0.2;
		if (mm_rt[i] == MM_HAZARD) { col = haz; ta = a * 0.6; }
		if (mm_rt[i] == MM_WATER) { col = MAP_WATER; ta = a * 0.5; }
		if (mm_rt[i] == MM_DOOR) { col = '1 0.75 0.3'; ta = a; }
		if (mm_rt[i] == MM_SECRET) { col = '0.6 0.35 0.85'; ta = a * 0.4; }
		Map_Fill(mm_rx[i], mm_ry[i], mm_rn[i], 1, col, ta);
	}
	float t = max(2, floor(1.1 * u)), x, y, n;
	vector line = '0.92 0.8 0.6';
	float x0 = mm_pos_x, x1 = mm_pos_x + wide, to;
	for (i = 0; i < mm_edges; i++)
	{
		x = floor(x0 + wide * 0.5 + (mm_ex[i] - mm_camx) * mm_cell);
		y = floor(h * 0.5 - (mm_ey[i] - mm_camy) * mm_cell);
		n = mm_en[i] * mm_cell;
		if (n > 0)
		{
			to = min(x + ceil(n), x1);
			x = max(x, x0);
			if (y > -t && y < h && x < to)
				drawfill([x, y, 0], [to - x, t, 0], line, a, 0);
		}
		else if (x >= x0 && x < x1 && y > 0 && y + n < h)
			drawfill([x, y + n, 0], [t, ceil(-n), 0], line, a, 0);
	}
	Map_Symbols(u, min(1, a * 1.6), grow, 1.25);
	Map_Heroes(mm_camx, mm_camy, min(1, a * 1.6), grow);
}

// Is it on the screen now?
float Map_BigShown()
{
	return big_open && mm_loaded == 1 && !set_open && !inv_open && !sk_open && !shop_open;
}

// It is up, and at the left, where the help text is (hud.qc)
float Map_BigLeft() { return Map_BigShown() && autocvar_qdc_big_side < 0.5; }

// Show more or fewer tiles (Alt and the wheel, input.qc)
void Map_BigZoom(float k)
{
	cvar_set("qdc_big_tiles", ftos(rint(bound(BIG_NEAR, autocvar_qdc_big_tiles * k, BIG_FAR))));
}

// One place to the left (-1) or to the right (1): the arrows, input.qc
void Map_BigSide(float d)
{
	cvar_set("qdc_big_side", ftos(bound(0, rint(autocvar_qdc_big_side) + d, 2)));
}

void Map_Toggle()
{
	big_open = !big_open;
	big_now = 0;
	if (big_open)
		Map_Lines();
}

void Map_Draw(float w, float h, float u)
{
	if (shop_open)
		return;          // it would cover the shopkeeper
	if (mm_loaded != 1)
		return;
	if (big_open && !set_open)
	{
		if (!inv_open && !sk_open)
			Map_Big(w, h, u);
		return;
	}
	if (!(autocvar_qdc_map || set_open) || (inv_open && !set_open))       // (the inventory needs the room)
		return;

	float px = (player_org_x - mm_ox) / QDC_TILE;
	float py = (player_org_y - mm_oy) / QDC_TILE;

	float sz = h * bound(0.15, autocvar_qdc_map_size, 0.8);
	float margin = 8 * u;
	mm_size = [sz, sz, 0];
	mm_pos = [margin + (w - sz - 2 * margin) * bound(0, autocvar_qdc_map_x, 1), margin + (h - sz - 2 * margin) * bound(0, autocvar_qdc_map_y, 1), 0];
	mm_cell = sz / bound(10, autocvar_qdc_map_zoom, 64);
	mm_camx = px;
	mm_camy = py;
	float a = bound(0.1, autocvar_qdc_map_alpha, 1);

	drawfill(mm_pos, mm_size, '0.02 0.02 0.03', a * 0.55, 0);
	float i;
	vector haz = Map_Hazard();
	for (i = 0; i < mm_runs; i++)
	{
		vector col = '0.5 0.44 0.36';                       // floor
		float ta = a * 0.75;
		if (mm_rt[i] == MM_WALL) { col = '0.17 0.15 0.14'; ta = a * 0.8; }
		if (mm_rt[i] == MM_HAZARD) col = haz;
		if (mm_rt[i] == MM_WATER) col = MAP_WATER;
		if (mm_rt[i] == MM_DOOR) col = '0.9 0.7 0.3';
		if (mm_rt[i] == MM_SECRET) col = '0.55 0.35 0.75';
		Map_Fill(mm_rx[i], mm_ry[i], mm_rn[i], 1, col, ta);
	}
	Map_Symbols(u, a, 1, 1);
	Map_Heroes(px, py, a, 1);

	drawpic(mm_pos - [3 * u, 3 * u, 0], Gfx("mapframe"), mm_size + [6 * u, 6 * u, 0], '1 1 1', min(1, a * 1.3), 0);
	Clock_Draw(mm_pos + [2 * u, mm_size_y, 0], u, min(1, a * 1.8));
}
