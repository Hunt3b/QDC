// harm.qc
// If it glows or bubbles, it hurts. Lava, slime, brine and blood bubble by themselves
// (qdc/glsl/qdc_harm.glsl); here they get a line of light all along the bank. Water that is
// safe has none. It goes by what the map calls its liquids, and that is also what decides
// whether they hurt: *lava and *slime do, *water doesn't.

#define HARM_EDGES 1400
#define HARM_FAR 1250            // how far away from the hero it is drawn
#define HARM_IN 30               // how far it reaches out over the liquid
#define HARM_UP 26               // and up the bank

float hm_n;
vector hm_a[HARM_EDGES], hm_b[HARM_EDGES];     // from here to there
vector hm_in[HARM_EDGES];                      // the way to the liquid
vector hm_c[HARM_EDGES];                       // its color
float hm_cell[HARM_EDGES];                     // in this cell of a level made of rooms, or -1
string harm_map, harm_plan;

vector Harm_Color(string t)
{
	if (t == "*lava_void") return '0.62 0.26 1';
	if (t == "*lava_oil") return '1 0.62 0.14';
	if (substring(t, 0, 5) == "*lava") return '1 0.45 0.10';
	if (t == "*slime_blood") return '1 0.10 0.06';
	if (t == "*slime_brine") return '1 0.42 0.46';
	if (t == "*slime_melt") return '0.52 0.54 1';
	return '0.42 1 0.26';
}

void Harm_Edge(vector a, vector b, vector in, vector c, float cell)
{
	if (hm_n >= HARM_EDGES)
		return;
	hm_a[hm_n] = a;
	hm_b[hm_n] = b;
	hm_in[hm_n] = in;
	hm_c[hm_n] = c;
	hm_cell[hm_n++] = cell;
}

// The corners of pits are cut off (bank() in tools/rooms.py): which corner of this tile is
// filled in, or '0 0 0'
float Harm_Room(float r, float x, float y) { return kit_tile[r * 256 + y * CELL + x]; }
float Harm_Bank(float c) { return c == '.' || c == ',' || c == '='; }
vector Harm_Corner(float r, float x, float y)
{
	if (x < 1 || y < 1 || x > CELL - 2 || y > CELL - 2)
		return '0 0 0';
	for (float dx = 1; dx >= -1; dx -= 2)
		for (float dy = 1; dy >= -1; dy -= 2)
		{
			float far = Harm_Room(r, x - dx, y - dy);
			if (Harm_Bank(Harm_Room(r, x - dx, y)) && Harm_Bank(Harm_Room(r, x, y - dy)) && (Harm_Bank(far) || far == '#')
				&& Harm_Room(r, x + dx, y) == '~' && Harm_Room(r, x, y + dy) == '~')
				return [-dx, -dy, 0];
		}
	return '0 0 0';
}

// Is there a bank on this side of the tile? (Not under a bridge: the pit goes on there.)
float Harm_Ends(float x, float y, float dx, float dy)
{
	float c = Grid_At(x, y);
	if (c != '~' && c != 'n' && c != 'u')
		return FALSE;
	c = Grid_At(x + dx, y + dy);
	if (c == '~' || c == 'n' || c == 'u')
		return FALSE;
	float r = cell_room[floor(y / CELL) * cw + floor(x / CELL)];
	vector cut = Harm_Corner(r, x % CELL, y % CELL);
	return !((dx && cut_x == dx) || (dy && cut_y == dy));
}

void Harm_Rooms()
{
	float cx, cy, i, j, k, from;
	vector c = harm_col = Harm_Color(harm_tex);
	for (cy = 0; cy < ch; cy++)
		for (cx = 0; cx < cw; cx++)
		{
			float cell = cy * cw + cx, r = cell_room[cell];
			if (r < 0)
				continue;
			float z = kit_deep[r] ? -kit_deep[r] : -20;
			// One line for as long as the bank is straight
			for (k = 0; k < 4; k++)
			{
				float dx = (k == 0) - (k == 1), dy = (k == 2) - (k == 3);
				for (i = 0; i < CELL; i++)
				{
					from = -1;
					for (j = 0; j <= CELL; j++)
					{
						float x = cx * CELL + (dx ? i : j), y = cy * CELL + (dx ? j : i);
						float ends = (j < CELL && Harm_Ends(x, y, dx, dy));
						if (ends && from < 0)
							from = j;
						if (ends || from < 0)
							continue;
						float line = i + (dx + dy > 0);
						vector a = dx ? [line, from, 0] : [from, line, 0], b = dx ? [line, j, 0] : [j, line, 0];
						vector o = [gd_ox + cx * CELL_UNITS, gd_oy + cy * CELL_UNITS, z + 1];
						Harm_Edge(o + a * QDC_TILE, o + b * QDC_TILE, [-dx, -dy, 0], c, cell);
						from = -1;
					}
				}
			}
			for (j = 1; j < CELL - 1; j++)
				for (i = 1; i < CELL - 1; i++)
				{
					if (Harm_Room(r, i, j) != '~')
						continue;
					vector cut = Harm_Corner(r, i, j);
					if (!cut_x)
						continue;
					vector m = [gd_ox + (cx * CELL + i + 0.5) * QDC_TILE, gd_oy + (cy * CELL + j + 0.5) * QDC_TILE, z + 1];
					Harm_Edge(m + [cut_x, -cut_y, 0] * 0.5 * QDC_TILE, m + [-cut_x, cut_y, 0] * 0.5 * QDC_TILE, normalize(-cut), c, cell);
				}
		}
}

// The map file outdoors says where there is a pool, and not what of
void Harm_Map(vector lo, vector hi)
{
	float x1 = floor((lo_x - mm_ox) / QDC_TILE), x2 = floor((hi_x - mm_ox) / QDC_TILE), y2 = floor((hi_y - mm_oy) / QDC_TILE);
	for (float y = floor((lo_y - mm_oy) / QDC_TILE); y <= y2; y++)
		for (float x = x1; x <= x2; x++)
			if (x >= 0 && y >= 0 && x < mm_w && y < mm_h && mm_tile[y * mm_w + x] == MM_WATER)
				mm_tile[y * mm_w + x] = MM_HAZARD;
}

// Maps that are one piece: every side of the liquid that has none beyond it
void Harm_World()
{
	entity w = spawn();
	setmodel(w, strcat("maps/", mapname, ".bsp"));
	float s, i, n, k, steps;
	for (s = 0; (n = getsurfacenumpoints(w, s)) > 0; s++)
	{
		string t = getsurfacetexture(w, s);
		if (substring(t, 0, 5) != "*lava" && substring(t, 0, 6) != "*slime")
			continue;
		vector up = getsurfacenormal(w, s);
		if (up_z < 0.9)
			continue;
		// (the engine puts a word of its own after the name)
		k = strstrofs(t, "#");
		vector c = Harm_Color((k > 0) ? substring(t, 0, k) : t), mid = '0 0 0', a, b, lo = '99999 99999 0', hi = '-99999 -99999 0';
		harm_col = c;
		for (i = 0; i < n; i++)
		{
			a = getsurfacepoint(w, s, i);
			mid += a * (1 / n);
			lo = [min(lo_x, a_x), min(lo_y, a_y), 0];
			hi = [max(hi_x, a_x), max(hi_y, a_y), 0];
		}
		Harm_Map(lo + '8 8 0', hi - '8 8 0');
		for (i = 0; i < n; i++)
		{
			a = getsurfacepoint(w, s, i);
			b = getsurfacepoint(w, s, (i + 1) % n);
			float long = vlen(b - a);
			if (long < 4)
				continue;
			vector in = normalize(crossproduct('0 0 1', b - a));
			if (in * (mid - a) < 0)
				in = -in;
			steps = ceil(long / 64);
			vector step = (b - a) * (1 / steps), from = a;
			float open = FALSE;
			for (k = 0; k <= steps; k++)
			{
				float bank = FALSE;
				if (k < steps)
				{
					float at = pointcontents(a + step * (k + 0.5) - in * 3 - '0 0 4');
					bank = (at == CONTENT_SOLID || at == CONTENT_EMPTY);
				}
				if (bank && !open)
					from = a + step * k;
				if (!bank && open)
					Harm_Edge(from + '0 0 1', a + step * k + '0 0 1', in, c, -1);
				open = bank;
			}
		}
	}
	remove(w);
	if (mm_loaded == 1)
		Map_Runs();
}

void Harm_Find()
{
	hm_n = 0;
	harm_map = strzone(mapname);
	harm_plan = strzone(plan_layout);
	if (gd_w && kit_n)
		Harm_Rooms();
	else
		Harm_World();
	dprint(sprintf("harm: %g edges, %s\n", hm_n, harm_tex));
}

void Harm_Draw()
{
	if (mm_loaded == 0)
		return;
	if (harm_map != mapname || (gd_w && harm_plan != plan_layout))
		Harm_Find();
	if (!hm_n)
		return;
	vector eye = getproperty(VF_ORIGIN), a, b, in, c;
	makevectors(getproperty(VF_ANGLES));
	float wide_x = sqrt(1 + cam_lens_x * cam_lens_x), wide_y = sqrt(1 + cam_lens_y * cam_lens_y);
	float beat = 0.85 + 0.15 * sin(cltime * 1.7);
	for (float i = 0; i < hm_n; i++)
	{
		a = hm_a[i];
		b = hm_b[i];
		vector o = (a + b) * 0.5;
		float r = vlen(b - a) * 0.5 + 32, away = vlen([o_x - player_org_x, o_y - player_org_y, 0]) - r;
		if (away > HARM_FAR)
			continue;
		if (hm_cell[i] >= 0 && !Cell_Seen(hm_cell[i]))
			continue;
		o -= eye;
		float ahead = o * v_forward;
		if (ahead < -r || fabs(o * v_right) > ahead * cam_lens_x + r * wide_x || fabs(o * v_up) > ahead * cam_lens_y + r * wide_y)
			continue;
		if (hm_cell[i] < 0 && areas_n && Area_Hidden((a + b) * 0.5 + '0 0 6'))
			continue;
		in = hm_in[i];
		c = hm_c[i];
		float k = beat * bound(0, (HARM_FAR - away) / 250, 1);
		// flat on the liquid, and up the bank
		R_BeginPolygon("qdc_harmedge", 0);
		R_PolygonVertex(a, '0 1', c, k);
		R_PolygonVertex(b, '1 1', c, k);
		R_PolygonVertex(b + in * HARM_IN, '1 0', c, k);
		R_PolygonVertex(a + in * HARM_IN, '0 0', c, k);
		R_EndPolygon();
		a += in;
		b += in;
		R_BeginPolygon("qdc_harmedge", 0);
		R_PolygonVertex(a, '0 1', c, k * 0.8);
		R_PolygonVertex(b, '1 1', c, k * 0.8);
		R_PolygonVertex(b + [0, 0, HARM_UP], '1 0', c, k * 0.8);
		R_PolygonVertex(a + [0, 0, HARM_UP], '0 0', c, k * 0.8);
		R_EndPolygon();
	}
}
