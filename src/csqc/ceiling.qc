// ceiling.qc
// The rock over your head and the rock between the rooms.
//
// The levels have no ceilings, so that you can look into them from above. In
// first person that would be a black hole overhead, so one is drawn here: a
// strip over every run of open tiles near the hero.

#define CEIL_Z 192

// Corners of walls that stick out into a room are cut off at an angle. Which
// one, for this tile: 1 north-east, 2 south-east, 3 north-west, 4 south-west,
// 0 none. The rule is that of Piece.cut in tools/rooms.py.
float Cut_Wall(float x, float y)
{
	float a = x % CELL, b = y % CELL;
	return a == 0 || a == CELL - 1 || b == 0 || b == CELL - 1 || Grid_At(x, y) == '#';
}
float Cut_Odd(float k) { return k == 'O' || k == 'L' || k == 'l' || k == 'n' || k == 'u' || k == 'v'; }
float Rock_Cut(float x, float y)
{
	float a = x % CELL, b = y % CELL, i;
	if (a == 0 || a == CELL - 1 || b == 0 || b == CELL - 1 || Grid_At(x, y) != '#')
		return 0;
	for (i = 1; i <= 4; i++)
	{
		float dx = (i < 3) ? 1 : -1, dy = (i & 1) ? 1 : -1;
		if (Cut_Wall(x + dx, y) || Cut_Wall(x, y + dy) || !Cut_Wall(x - dx, y) || !Cut_Wall(x, y - dy))
			continue;
		float p = Grid_At(x + dx, y), q = Grid_At(x, y + dy);
		if (Cut_Odd(p) || Cut_Odd(q) || (p == '~') != (q == '~') || Grid_Height(p) != Grid_Height(q))
			continue;
		return i;
	}
	return 0;
}
#define CEIL_FAR 26        // tiles

void Ceiling_Strip(string sh, float x1, float x2, float y, vector tint)
{
	vector a = [gd_ox + x1 * QDC_TILE, gd_oy + y * QDC_TILE, CEIL_Z];
	float w = (x2 - x1) * QDC_TILE;
	R_BeginPolygon(sh, 0);
	R_PolygonVertex(a, [x1, y, 0], tint, 1);
	R_PolygonVertex(a + [w, 0, 0], [x2, y, 0], tint, 1);
	R_PolygonVertex(a + [w, QDC_TILE, 0], [x2, y + 1, 0], tint, 1);
	R_PolygonVertex(a + [0, QDC_TILE, 0], [x1, y + 1, 0], tint, 1);
	R_EndPolygon();
}

void Ceiling_Draw()
{
	float lv = getstatf(STAT_QDC_LEVEL);
	if (!gd_w || !PLACE_ROOMS(lv))
		return;
	string sh = strcat("qdc_ceil", ftos(lv));
	vector tint = '0.95 1.05 1.2';
	if (lv == 2) tint = '0.95 0.85 0.7';
	if (lv == 3) tint = '1.35 0.75 0.7';
	if (lv == 4) tint = '0.95 0.8 0.55';
	if (lv == 6) tint = '0.8 1.05 1.05';
	if (lv == 7) tint = '1.25 0.85 0.65';
	if (lv == PLACE_POST) tint = '0.9 1 0.88';
	if (lv == PLACE_MEWS) tint = '1.1 0.92 0.75';
	if (lv == PLACE_COLD) tint = '0.9 1.05 1.2';
	if (lv == PLACE_LARDER) tint = '1.05 0.8 0.85';
	if (lv == PLACE_UNDER) tint = '0.9 0.95 0.85';
	if (lv == PLACE_HALLS) tint = '1.05 0.95 0.8';
	if (lv == PLACE_MINE) tint = '1.05 0.92 0.76';
	if (lv == PLACE_SALT) tint = '0.9 0.8 0.8';
	float px = floor((player_org_x - gd_ox) / QDC_TILE), py = floor((player_org_y - gd_oy) / QDC_TILE);
	float x, y, from;
	for (y = max(0, py - CEIL_FAR); y < min(gd_h, py + CEIL_FAR); y++)
	{
		from = -1;
		float last = min(gd_w, px + CEIL_FAR);
		for (x = max(0, px - CEIL_FAR); x <= last; x++)
		{
			float open = (x < last && (Grid_At(x, y) != '#' || Rock_Cut(x, y)));
			if (open && from < 0)
				from = x;
			if (!open && from >= 0)
			{
				Ceiling_Strip(sh, from, x, y, tint);
				from = -1;
			}
		}
	}
}

// Seen from above, the walls are boxes without lids: nothing in the maps closes
// them, because what may be seen depends on where you stand. So the rock is
// drawn here, twice over. One layer lies along the tops of the walls and fades
// with them (glsl/qdc_rock.glsl). The other lies just above the floor and fills
// the stumps of the walls that have faded. Secret rooms count as rock until
// you have been inside.

#define ROCK_MAX 1200
#define ROCK_X 17          // tiles drawn east and west of the hero
#define ROCK_S 11
#define ROCK_N 22

float rk_n, rk_px, rk_py, rk_next;
float rk_x1[ROCK_MAX];
float rk_x2[ROCK_MAX];
float rk_y[ROCK_MAX];
float rk_sw[ROCK_MAX];     // how light each corner is
float rk_se[ROCK_MAX];
float rk_nw[ROCK_MAX];
float rk_ne[ROCK_MAX];
float rk_cut[ROCK_MAX];    // which corner is missing
float rk_in[ROCK_MAX];     // pillars are a little smaller than their tile

// Has anybody been to this cell? (src/ssqc/sight.qc)
vector seen_bits, seen_old;
float seen_since;
float Cell_Seen(float c)
{
	float m = (c < 16) ? seen_bits_x : ((c < 32) ? seen_bits_y : seen_bits_z);
	return m & pow(2, c % 16);
}

// Tell the shaders which rooms to leave out, and which are coming into view.
void Seen_Update()
{
	float wide = (mm_loaded == 1 && gd_w && Place_Random(getstatf(STAT_QDC_LEVEL)) && !cam_first) ? cw : 0;
	if (cvar("qdc_seen_wide") != wide)
	{
		cvar_set("qdc_seen_wide", ftos(wide));
		cvar_set("qdc_seen_high", ftos(ch));
	}
	vector v = [getstatf(STAT_QDC_SEEN1), getstatf(STAT_QDC_SEEN2), getstatf(STAT_QDC_SEEN3)];
	if (v != seen_bits)
	{
		seen_old = seen_bits;
		if ((v_x & seen_bits_x) != seen_bits_x || (v_y & seen_bits_y) != seen_bits_y || (v_z & seen_bits_z) != seen_bits_z)
			seen_old = '0 0 0';              // another level
		seen_bits = v;
		seen_since = time;
		rk_next = 0;
		cvar_set("qdc_seen_old", sprintf("%g %g %g", seen_old_x, seen_old_y, seen_old_z));
		cvar_set("qdc_seen_new", sprintf("%g %g %g", v_x, v_y, v_z));
	}
	float f = bound(0, (time - seen_since) / 0.7, 1);
	if (seen_since > time)
		f = 1;
	if (cvar("qdc_seen_fade") != f)
		cvar_set("qdc_seen_fade", ftos(f));
}

float Rock_At(float x, float y)
{
	if (x < 0 || y < 0 || x >= mm_w || y >= mm_h)
		return TRUE;
	if (!Cell_Seen(floor(y / CELL) * cw + floor(x / CELL)))
		return TRUE;
	float i = y * mm_w + x;
	if (mm_tile[i] == MM_SECRET)
		return !mm_seen[i];
	if (mm_tile[i] == MM_CRACK)       // whole until somebody has been behind it
		return !((mm_tile[i - 1] == MM_SECRET && mm_seen[i - 1]) || (mm_tile[i + 1] == MM_SECRET && mm_seen[i + 1])
			|| (mm_tile[i - mm_w] == MM_SECRET && mm_seen[i - mm_w]) || (mm_tile[i + mm_w] == MM_SECRET && mm_seen[i + mm_w]));
	return Grid_At(x, y) == '#';
}

// Rock is light where it meets a room and sinks into the dark behind.
float Rock_Corner(float x, float y)
{
	return (Rock_At(x, y) && Rock_At(x - 1, y) && Rock_At(x, y - 1) && Rock_At(x - 1, y - 1)) ? 0.22 : 1;
}

// A wall 192 high hides about two and a half tiles of floor to the north of it. Walls
// stay solid all the same; only when the hero is in such a place does a window open
// round them (window() in glsl/defaultwall.glsl). This works out whether they are.
float cut_open, cut_open_sent;
float Cut_Hidden()
{
	float i, s;
	if (gd_w && mm_loaded == 1)
	{
		float y = (player_org_y - gd_oy) / QDC_TILE;
		for (s = -1; s <= 1; s++)
		{
			float x = floor((player_org_x + s * 20 - gd_ox) / QDC_TILE);
			for (i = 0.3; i < 2.9; i += 0.5)
				if (Rock_At(x, floor(y - i)))
					return TRUE;
		}
		return FALSE;
	}
	// the village: is anything between the camera and their feet or head?
	for (s = -1; s <= 1; s++)
		for (i = 0; i < 2; i++)
		{
			vector a = player_org + [s * 18, 0, i ? 24 : -16];
			traceline(a, cam_origin, MOVE_NOMONSTERS, world);
			if (trace_fraction < 1 && !trace_startsolid && trace_endpos_z > cam_floor + 30)
				return TRUE;
		}
	return FALSE;
}
void Cut_Update()
{
	Storeys_Update();
	float to = cam_first ? 0 : (storeys && time < st_wall + 0.4 && st_wall <= time) || Cut_Hidden();
	cut_open += bound(-frametime * 3, to - cut_open, frametime * 5);
	if (cut_open == cut_open_sent)
		return;
	cut_open_sent = cut_open;
	cvar_set("qdc_cut_open", sprintf("%.3f", cut_open));
}

void Rock_Gather(float px, float py)
{
	float x, y, sw, se, nw, ne;
	rk_n = 0;
	for (y = py - ROCK_S; y <= py + ROCK_N; y++)
	{
		float run = FALSE;
		se = Rock_Corner(px - ROCK_X, y);
		ne = Rock_Corner(px - ROCK_X, y + 1);
		for (x = px - ROCK_X; x <= px + ROCK_X; x++)
		{
			sw = se;
			nw = ne;
			se = Rock_Corner(x + 1, y);
			ne = Rock_Corner(x + 1, y + 1);
			float pillar = (Grid_At(x, y) == 'O' && !Rock_At(x, y));
			float cut = pillar ? 0 : Rock_Cut(x, y);
			if (cut && !Cell_Seen(floor(y / CELL) * cw + floor(x / CELL)))
				cut = 0;
			if (!pillar && !Rock_At(x, y))
			{
				run = FALSE;
				continue;
			}
			// carry on with the last strip if nothing changes along it
			if (run && !pillar && !cut && sw == se && nw == ne && rk_sw[rk_n - 1] == sw && rk_se[rk_n - 1] == sw && rk_nw[rk_n - 1] == nw && rk_ne[rk_n - 1] == nw)
			{
				rk_x2[rk_n - 1] = x + 1;
				continue;
			}
			if (rk_n >= ROCK_MAX)
				return;
			rk_x1[rk_n] = x;
			rk_x2[rk_n] = x + 1;
			rk_y[rk_n] = y;
			rk_sw[rk_n] = pillar ? 2 : sw;
			rk_se[rk_n] = pillar ? 2 : se;
			rk_nw[rk_n] = pillar ? 2 : nw;
			rk_ne[rk_n] = pillar ? 2 : ne;
			rk_in[rk_n] = pillar ? 2 : 0;
			rk_cut[rk_n] = cut;
			rk_n++;
			run = (pillar || cut) ? FALSE : TRUE;
		}
	}
}

void Rock_Layer(string sh, float z, vector tint)
{
	float i;
	for (i = 0; i < rk_n; i++)
	{
		float x1 = rk_x1[i], x2 = rk_x2[i], y = rk_y[i];
		vector a = [gd_ox + x1 * QDC_TILE, gd_oy + y * QDC_TILE, z];
		float w = (x2 - x1) * QDC_TILE, h = QDC_TILE;
		if (rk_in[i])
		{
			// The top of a pillar, eight-sided. Pillars don't fade with the walls,
			// so it needs no lower layer; the 0.5 tells the shader what it is.
			float n;
			if (z < CEIL_Z)
				continue;
			R_BeginPolygon(sh, 0);
			for (n = 8; n > 0; n--)
			{
				float t = (n * 45 - 22.5) * M_PI / 180;
				vector e = [cos(t), sin(t), 0] * 32.4;
				R_PolygonVertex(a + '32 32 0' + e, [x1 + 0.5 + e_x / 64, y + 0.5 + e_y / 64, 0], tint * 2, 0.5);
			}
			R_EndPolygon();
			continue;
		}
		float cut = rk_cut[i];
		R_BeginPolygon(sh, 0);
		if (cut != 3) R_PolygonVertex(a + [0, h, 0], [x1, y + 1, 0], tint * rk_nw[i], 1);
		if (cut != 1) R_PolygonVertex(a + [w, h, 0], [x2, y + 1, 0], tint * rk_ne[i], 1);
		if (cut != 2) R_PolygonVertex(a + [w, 0, 0], [x2, y, 0], tint * rk_se[i], 1);
		if (cut != 4) R_PolygonVertex(a, [x1, y, 0], tint * rk_sw[i], 1);
		R_EndPolygon();
	}
}

// Rough walls bulge out over the floor, and there is no floor inside the bulge. Where the
// window has cut one open, that would be a black hole: put some rock under it.
void Rock_Under(string sh, vector tint, float px, float py)
{
	float x, y, c;
	for (y = py - 4; y <= py + 1; y++)
		for (x = px - 5; x <= px + 5; x++)
		{
			c = Grid_At(x, y);
			if (Rock_At(x, y) || c == '~' || c == 'n' || c == 'u')
				continue;
			if (!Rock_At(x - 1, y) && !Rock_At(x + 1, y) && !Rock_At(x, y - 1) && !Rock_At(x, y + 1))
				continue;
			vector a = [gd_ox + x * QDC_TILE, gd_oy + y * QDC_TILE, Grid_Height(c) - 1];
			R_BeginPolygon(sh, 0);
			R_PolygonVertex(a + [0, QDC_TILE, 0], [x, y + 1, 0], tint, 1);
			R_PolygonVertex(a + [QDC_TILE, QDC_TILE, 0], [x + 1, y + 1, 0], tint, 1);
			R_PolygonVertex(a + [QDC_TILE, 0, 0], [x + 1, y, 0], tint, 1);
			R_PolygonVertex(a, [x, y, 0], tint, 1);
			R_EndPolygon();
		}
}

// The rooms and the removable sections of the walls round them are separate models, and
// each has its own faces where they meet. They are inside the rock, but a window lets you
// look in there, and they'd hang in it like loose panels: rock goes in front of them.
void Rock_Curtain(string sh, vector tint, vector a, vector b, float t1, float t2)
{
	vector up = [0, 0, CEIL_Z - 1 - a_z];
	R_BeginPolygon(sh, 0);
	R_PolygonVertex(a + up, [t1, 3, 0], tint, 1);
	R_PolygonVertex(b + up, [t2, 3, 0], tint, 1);
	R_PolygonVertex(b, [t2, 0, 0], tint, 1);
	R_PolygonVertex(a, [t1, 0, 0], tint, 1);
	R_EndPolygon();
}
void Rock_Seams(string sh, vector tint, float px, float py)
{
	float x, y, z = cam_floor + 28;
	for (y = py - 1; y <= py + 4; y++)
		for (x = px - 7; x <= px + 7; x++)
		{
			if (!Rock_At(x, y))
				continue;
			float a = x % CELL, b = y % CELL;
			vector o = [gd_ox + x * QDC_TILE, gd_oy + y * QDC_TILE, z];
			if (b == CELL - 1 && a > 2 && a < CELL - 3 && Rock_At(x, y - 1) && !Rock_Cut(x, y - 1))
				Rock_Curtain(sh, tint, o + '0 -1 0', o + [QDC_TILE, -1, 0], x, x + 1);
			if (b < 3 || b > CELL - 4)
				continue;
			if (a == CELL - 1 && Rock_At(x - 1, y) && !Rock_Cut(x - 1, y))
				Rock_Curtain(sh, tint, o + [-1, QDC_TILE, 0], o + '-1 0 0', y + 1, y);
			if (a == 0 && Rock_At(x + 1, y) && !Rock_Cut(x + 1, y))
				Rock_Curtain(sh, tint, o + [QDC_TILE + 1, 0, 0], o + [QDC_TILE + 1, QDC_TILE, 0], y, y + 1);
		}
}

void Rock_Draw()
{
	Cut_Update();
	float lv = getstatf(STAT_QDC_LEVEL);
	if (!gd_w || !PLACE_ROOMS(lv) || mm_loaded != 1)
		return;
	float px = floor((player_org_x - gd_ox) / QDC_TILE), py = floor((player_org_y - gd_oy) / QDC_TILE);
	if (px != rk_px || py != rk_py || time > rk_next || rk_next > time + 1)
	{
		rk_px = px;
		rk_py = py;
		rk_next = time + 0.5;     // a secret may have been found
		Rock_Gather(px, py);
	}
	string sh = strcat("qdc_rock", ftos(lv));
	vector tint = '1 0.92 0.8';
	if (lv == 2) tint = '0.95 0.85 0.68';
	if (lv == 3) tint = '1.15 0.62 0.58';
	if (lv == 4) tint = '0.85 0.72 0.5';
	if (lv == 5) tint = '0.85 0.78 0.68';
	if (lv == 6) tint = '0.62 0.85 0.85';
	if (lv == 7) tint = '0.9 0.6 0.48';
	if (lv == PLACE_POST) tint = '0.78 0.85 0.74';
	if (lv == PLACE_MEWS) tint = '0.88 0.72 0.56';
	if (lv == PLACE_COLD) tint = '0.7 0.85 1';
	if (lv == PLACE_LARDER) tint = '0.8 0.6 0.66';
	if (lv == PLACE_UNDER) tint = '0.76 0.8 0.72';
	if (lv == PLACE_HALLS) tint = '0.88 0.78 0.66';
	if (lv == PLACE_MINE) tint = '0.9 0.78 0.62';
	if (lv == PLACE_SALT) tint = '0.74 0.64 0.64';
	Rock_Layer(sh, cam_floor + 28.6, tint * 0.7);
	Rock_Layer(sh, CEIL_Z, tint);
	if (cut_open > 0)
	{
		Rock_Under(sh, tint * 0.7, px, py);
		Rock_Seams(sh, tint * 0.3, px, py);
	}
}
