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
	if (!gd_w || lv < 1 || lv > 7)
		return;
	string sh = strcat("qdc_ceil", ftos(lv));
	vector tint = '0.95 1.05 1.2';
	if (lv == 2) tint = '0.95 0.85 0.7';
	if (lv == 3) tint = '1.35 0.75 0.7';
	if (lv == 4) tint = '0.95 0.8 0.55';
	if (lv == 6) tint = '0.8 1.05 1.05';
	if (lv == 7) tint = '1.25 0.85 0.65';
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
float rk_st[ROCK_MAX];     // walls inside a room stay up: see Grid_Stands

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

// A wall 192 high hides about three tiles of floor to the north of it, and nothing
// else. If those are rock too, nobody can be behind it, and it has no reason to
// fade: the walls between two rooms side by side, and spurs that run north. If it is
// such a wall, but with a doorway further along, it opens only around the hero.
// 0 = not rock, 1 = fades, 2 = opens around the hero, 3 = stays
float Rock_Open(float x, float y)
{
	return !Rock_At(x, y) || (Rock_Cut(x, y) && Cell_Seen(floor(y / CELL) * cw + floor(x / CELL)));
}
float Rock_Keep(float x, float y)
{
	if (!Rock_At(x, y))
		return 0;
	if (Rock_Open(x, y + 1))
		return 1;
	if (Rock_Open(x, y + 2) || Rock_Open(x, y + 3))
		return (Rock_Open(x - 1, y) || Rock_Open(x + 1, y)) ? 2 : 1;
	return 3;
}

// Tell the wall shaders which those are, around the hero
#define KEEP_W 24
#define KEEP_H 12
float keep_on;
float keep_x, keep_y;
float keep_row[KEEP_H];
float tile_row[KEEP_H];
void Keep_Off()
{
	if (keep_on)
		cvar_set("qdc_keep_at", "0 0 0");
	keep_on = FALSE;
}
void Keep_Send(float px, float py)
{
	float x, y, b;
	keep_on = TRUE;
	keep_x = px - KEEP_W / 2;
	keep_y = py - KEEP_H + 2;
	for (y = 0; y < KEEP_H; y++)
	{
		keep_row[y] = tile_row[y] = 0;
		b = 1;
		for (x = 0; x < KEEP_W; x++)
		{
			float k = Rock_Keep(keep_x + x, keep_y + y);
			if (k & 1)
				tile_row[y] += b;
			if (k & 2)
				keep_row[y] += b;
			b *= 2;
		}
	}
	for (y = 0; y < 4; y++)
	{
		cvar_set(strcat("qdc_keep", ftos(y + 1)), sprintf("%d %d %d", keep_row[y * 3], keep_row[y * 3 + 1], keep_row[y * 3 + 2]));
		cvar_set(strcat("qdc_tile", ftos(y + 1)), sprintf("%d %d %d", tile_row[y * 3], tile_row[y * 3 + 1], tile_row[y * 3 + 2]));
	}
	cvar_set("qdc_keep_at", sprintf("%d %d 1", gd_ox + keep_x * QDC_TILE, gd_oy + keep_y * QDC_TILE));
}

// Where a wall that stays meets one that fades, you would look into its hollow
// inside: nothing in the maps closes it there.
void Rock_Ends(string sh, vector tint)
{
	float x, y, s;
	for (y = keep_y; y < keep_y + KEEP_H; y++)
		for (x = keep_x; x < keep_x + KEEP_W; x++)
		{
			float k = Rock_Keep(x, y);
			if (k < 2)
				continue;
			for (s = 0; s < 2; s++)
			{
				float n = s ? x + 1 : x - 1;
				if (!Rock_At(n, y) || Rock_Keep(n, y) == 3)
					continue;
				vector a = [gd_ox + (x + s) * QDC_TILE, gd_oy + (y + (s ? 0 : 1)) * QDC_TILE, cam_floor + 28.6];
				vector b = a + [0, s ? QDC_TILE : -QDC_TILE, 0], up = [0, 0, CEIL_Z - a_z];
				float h = up_z / QDC_TILE;
				R_BeginPolygon(sh, 0);
				// dark where the rock is: only near a room does light fall on it
				float la = 0.7 * Rock_Corner(x + s, y + (s ? 0 : 1)), lb = 0.7 * Rock_Corner(x + s, y + (s ? 1 : 0));
				R_PolygonVertex(a + up, [y, h, 0], tint * la, 0.1);
				R_PolygonVertex(b + up, [y + 1, h, 0], tint * lb, 0.1);
				R_PolygonVertex(b, [y + 1, 0, 0], tint * lb * 0.3, 0.1);
				R_PolygonVertex(a, [y, 0, 0], tint * la * 0.3, 0.1);
				R_EndPolygon();
			}
		}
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
			float stands = pillar ? 0 : (Grid_Stands(x, y) && Cell_Seen(floor(y / CELL) * cw + floor(x / CELL)));
			float k = pillar ? 0 : Rock_Keep(x, y);
			if (k > 1)
				stands = k;
			// carry on with the last strip if nothing changes along it
			if (run && !pillar && !cut && stands == rk_st[rk_n - 1] && sw == se && nw == ne && rk_sw[rk_n - 1] == sw && rk_se[rk_n - 1] == sw && rk_nw[rk_n - 1] == nw && rk_ne[rk_n - 1] == nw)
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
			rk_st[rk_n] = stands;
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
		float cut = rk_cut[i], a1 = (rk_st[i] && z >= CEIL_Z) ? ((rk_st[i] == 3) ? 0.1 : ((rk_st[i] == 2) ? 0.2 : 0.25)) : 1;
		R_BeginPolygon(sh, 0);
		if (cut != 3) R_PolygonVertex(a + [0, h, 0], [x1, y + 1, 0], tint * rk_nw[i], a1);
		if (cut != 1) R_PolygonVertex(a + [w, h, 0], [x2, y + 1, 0], tint * rk_ne[i], a1);
		if (cut != 2) R_PolygonVertex(a + [w, 0, 0], [x2, y, 0], tint * rk_se[i], a1);
		if (cut != 4) R_PolygonVertex(a, [x1, y, 0], tint * rk_sw[i], a1);
		R_EndPolygon();
	}
}

void Rock_Draw()
{
	float lv = getstatf(STAT_QDC_LEVEL);
	if (!gd_w || lv < 1 || lv > 7 || mm_loaded != 1)
	{
		Keep_Off();
		return;
	}
	float px = floor((player_org_x - gd_ox) / QDC_TILE), py = floor((player_org_y - gd_oy) / QDC_TILE);
	if (px != rk_px || py != rk_py || time > rk_next || rk_next > time + 1)
	{
		rk_px = px;
		rk_py = py;
		rk_next = time + 0.5;     // a secret may have been found
		Rock_Gather(px, py);
		Keep_Send(px, py);
	}
	string sh = strcat("qdc_rock", ftos(lv));
	vector tint = '1 0.92 0.8';
	if (lv == 2) tint = '0.95 0.85 0.68';
	if (lv == 3) tint = '1.15 0.62 0.58';
	if (lv == 4) tint = '0.85 0.72 0.5';
	if (lv == 5) tint = '0.85 0.78 0.68';
	if (lv == 6) tint = '0.62 0.85 0.85';
	if (lv == 7) tint = '0.9 0.6 0.48';
	Rock_Layer(sh, cam_floor + 28.6, tint * 0.7);
	Rock_Layer(sh, CEIL_Z, tint);
	Rock_Ends(sh, tint);
}
