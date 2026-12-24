// minimap.qc
// A see-through map in the corner. It only shows rooms you have been in or
// near. The village's tiles come from qdc/data/maps/qdc_village.txt, written
// together with the map (see tools/qmap.py). A random level's come from its
// kit and the layout the server sends (see shared/grid.qc).
//
// Move, resize and fade it on the settings screen (O), or hide it with M.

var float autocvar_qdc_map = 1;           // show it at all
var float autocvar_qdc_map_x = 1;         // position: 0 = left edge, 1 = right edge
var float autocvar_qdc_map_y = 0;         //           0 = top,       1 = bottom
var float autocvar_qdc_map_size = 0.36;   // part of the screen's height
var float autocvar_qdc_map_alpha = 0.6;   // 1 = solid, 0.1 = barely there
var float autocvar_qdc_map_zoom = 30;     // how many tiles across

#define MM_WALL 0
#define MM_FLOOR 1
#define MM_HAZARD 2
#define MM_DOOR 3
#define MM_SECRET 4
#define MM_CRACK 5

#define MM_MAX 20736       // tiles
#define MM_SIGHT 9         // how many tiles around you get filled in
#define MM_MARKS 32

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
	gd_t = (float*)memalloc(GRID_MAX * sizeof(float));
	kit_tile = (float*)memalloc(KIT_TILES * sizeof(float));
}

vector mm_pos, mm_size;    // where it was drawn, for dragging

void Kit_Line(string s, float room) {}      // torch positions: the server's business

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
		else if (c == 'D') t = MM_DOOR;
		else if (c == 'X') t = MM_CRACK;
		else if (cell_secret[floor(floor(i / mm_w) / CELL) * cw + floor((i % mm_w) / CELL)]) t = MM_SECRET;
		mm_tile[i] = t;
		mm_seen[i] = FALSE;
	}
	mm_marks = 0;
	float n = tokenize(plan_marks);
	for (i = 0; i + 2 < n && mm_marks < MM_MARKS; i += 3)
	{
		mm_markt[mm_marks] = str2chr(argv(i), 0);
		mm_markx[mm_marks] = stof(argv(i + 1));
		mm_marky[mm_marks] = stof(argv(i + 2));
		mm_marks++;
	}
	mm_loaded = 1;
	Map_Fresh();
	return TRUE;
}

void Plan_Update()
{
	plan_layout = strzone(readstring());
	plan_marks = strzone(readstring());
	mm_loaded = 0;
}

void Map_Load()
{
	if (Place_Random(getstatf(STAT_QDC_LEVEL)))
	{
		Map_LoadLayout();
		return;
	}
	if (mapname != "qdc_village" && mapname != "qdc_woods" && mapname != "qdc_marrow")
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
			case '~': t = MM_HAZARD; break;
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
		Map_Runs();
}

void Map_Draw(float w, float h, float u)
{
	if (shop_open)
		return;          // it would cover the shopkeeper
	if (mm_loaded != 1 || !(autocvar_qdc_map || set_open))
		return;

	float px = (player_org_x - mm_ox) / QDC_TILE;
	float py = (player_org_y - mm_oy) / QDC_TILE;

	float sz = h * bound(0.15, autocvar_qdc_map_size, 0.8);
	float margin = 8 * u;
	mm_size = [sz, sz, 0];
	mm_pos = [margin + (w - sz - 2 * margin) * bound(0, autocvar_qdc_map_x, 1), margin + (h - sz - 2 * margin) * bound(0, autocvar_qdc_map_y, 1), 0];
	// The open inventory covers the right side: step out of its way.
	if (inv_open && !set_open && mm_pos_x + sz > inv_panel_pos_x)
		mm_pos_x = max(margin, inv_panel_pos_x - sz - margin);
	mm_cell = sz / bound(10, autocvar_qdc_map_zoom, 64);
	mm_camx = px;
	mm_camy = py;
	float a = bound(0.1, autocvar_qdc_map_alpha, 1);

	drawfill(mm_pos, mm_size, '0.02 0.02 0.03', a * 0.55, 0);
	float i;
	for (i = 0; i < mm_runs; i++)
	{
		vector col = '0.5 0.44 0.36';                       // floor
		float ta = a * 0.75;
		if (mm_rt[i] == MM_WALL) { col = '0.17 0.15 0.14'; ta = a * 0.8; }
		if (mm_rt[i] == MM_HAZARD) col = (!Place_Random(getstatf(STAT_QDC_LEVEL)) || getstatf(STAT_QDC_LEVEL) == PLACE_CHAPEL) ? '0.2 0.35 0.55' : (getstatf(STAT_QDC_LEVEL) == PLACE_PITS) ? '0.9 0.35 0.08' : (getstatf(STAT_QDC_LEVEL) == 4) ? '0.9 0.35 0.08' : ((getstatf(STAT_QDC_LEVEL) == 3) ? '0.65 0.08 0.08' : '0.2 0.5 0.15');
		if (mm_rt[i] == MM_DOOR) col = '0.9 0.7 0.3';
		if (mm_rt[i] == MM_SECRET) col = '0.55 0.35 0.75';
		Map_Fill(mm_rx[i], mm_ry[i], mm_rn[i], 1, col, ta);
	}

	float isz = max(12, 9 * u), keys = getstatf(STAT_QDC_KEYS);
	for (i = 0; i < mm_marks; i++)
	{
		if (!Map_Seen(mm_markx[i], mm_marky[i]))
			continue;
		if (mm_markt[i] == 'E')
			Map_Fill(mm_markx[i] - 0.8, mm_marky[i] - 0.8, 1.6, 1.6, '0.7 0.4 1' * (0.8 + 0.2 * sin(time * 5)), min(1, a * 1.4));
		else if (mm_markt[i] == 'W')
			Map_Fill(mm_markx[i] - 0.4, mm_marky[i] - 0.4, 0.8, 0.8, '1 0.55 0.2', min(1, a * 1.4));
		else if (mm_markt[i] == 'C')
			Map_Fill(mm_markx[i] - 0.35, mm_marky[i] - 0.35, 0.7, 0.7, '1 0.9 0.4', min(1, a * 1.4));
		else if (mm_markt[i] == 'S' && !(keys & 1))
			Map_Icon(mm_markx[i], mm_marky[i], "key_s", isz * 1.3, min(1, a * 1.6));
		else if (mm_markt[i] == 'G' && !(keys & 2))
			Map_Icon(mm_markx[i], mm_marky[i], "key_g", isz * 1.3, min(1, a * 1.6));
	}

	// Friends, in the colour of their class, then us. One who is off the edge
	// is shown on it, so you know which way to go.
	entity e;
	for (e = find(world, classname, "heroview"); e; e = find(e, classname, "heroview"))
	{
		if (e.hv_ent == player_localentnum)
			continue;
		vector o = Hero_Where(e);
		float half = sz * 0.5 / mm_cell - 1.6, fx = (o_x - mm_ox) / QDC_TILE, fy = (o_y - mm_oy) / QDC_TILE;
		float out = (fabs(fx - px) > half || fabs(fy - py) > half);
		if (out)
		{
			float back = half / max(fabs(fx - px), fabs(fy - py));
			fx = px + (fx - px) * back;
			fy = py + (fy - py) * back;
		}
		if (!out)
			Map_Fill(fx - 0.7, fy - 0.7, 1.4, 1.4, '0 0 0', min(1, a * 1.6));
		Map_Fill(fx - 0.5, fy - 0.5, 1, 1, e.hv_class ? Class_Color(e.hv_class) * 1.25 : '0.4 1 0.4', min(1, a * 1.8) * (out ? 0.6 + 0.3 * sin(time * 5) : 1));
	}
	Map_Fill(px - 0.65, py - 0.65, 1.3, 1.3, '0 0 0', min(1, a * 1.6));
	Map_Fill(px - 0.45, py - 0.45, 0.9, 0.9, '1 1 1', min(1, a * 1.8));

	drawpic(mm_pos - [3 * u, 3 * u, 0], Gfx("mapframe"), mm_size + [6 * u, 6 * u, 0], '1 1 1', min(1, a * 1.3), 0);
}
