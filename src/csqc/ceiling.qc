// ceiling.qc
// The rock over your head and the rock between the rooms.
//
// The levels have no ceilings, so that you can look into them from above. In
// first person that would be a black hole overhead, so one is drawn here: a
// strip over every run of open tiles near the hero.

#define CEIL_Z 192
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
	if (!gd_w || lv < 1 || lv > 4)
		return;
	string sh = strcat("qdc_ceil", ftos(lv));
	vector tint = '0.95 1.05 1.2';
	if (lv == 2) tint = '0.95 0.85 0.7';
	if (lv == 3) tint = '1.35 0.75 0.7';
	if (lv == 4) tint = '1.2 0.78 0.55';
	float px = floor((player_org_x - gd_ox) / QDC_TILE), py = floor((player_org_y - gd_oy) / QDC_TILE);
	float x, y, from;
	for (y = max(0, py - CEIL_FAR); y < min(gd_h, py + CEIL_FAR); y++)
	{
		from = -1;
		float last = min(gd_w, px + CEIL_FAR);
		for (x = max(0, px - CEIL_FAR); x <= last; x++)
		{
			float open = (x < last && Grid_At(x, y) != '#');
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
float rk_in[ROCK_MAX];     // pillars are a little smaller than their tile

float Rock_At(float x, float y)
{
	if (x < 0 || y < 0 || x >= mm_w || y >= mm_h)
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
			float pillar = (Grid_At(x, y) == 'O');
			if (!pillar && !Rock_At(x, y))
			{
				run = FALSE;
				continue;
			}
			// carry on with the last strip if nothing changes along it
			if (run && !pillar && sw == se && nw == ne && rk_sw[rk_n - 1] == sw && rk_se[rk_n - 1] == sw && rk_nw[rk_n - 1] == nw && rk_ne[rk_n - 1] == nw)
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
			rk_n++;
			run = !pillar;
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
			a += [rk_in[i], rk_in[i], 0];
			w -= rk_in[i] * 2;
			h = w;
		}
		R_BeginPolygon(sh, 0);
		R_PolygonVertex(a + [0, h, 0], [x1, y + 1, 0], tint * rk_nw[i], 1);
		R_PolygonVertex(a + [w, h, 0], [x2, y + 1, 0], tint * rk_ne[i], 1);
		R_PolygonVertex(a + [w, 0, 0], [x2, y, 0], tint * rk_se[i], 1);
		R_PolygonVertex(a, [x1, y, 0], tint * rk_sw[i], 1);
		R_EndPolygon();
	}
}

void Rock_Draw()
{
	float lv = getstatf(STAT_QDC_LEVEL);
	if (!gd_w || lv < 1 || lv > 4 || mm_loaded != 1)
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
	vector tint = '0.8 0.86 1';
	if (lv == 2) tint = '0.95 0.85 0.68';
	if (lv == 3) tint = '1.15 0.62 0.58';
	if (lv == 4) tint = '1.05 0.7 0.5';
	Rock_Layer(sh, cam_floor + 11, tint * 0.7);
	Rock_Layer(sh, CEIL_Z, tint);
}
