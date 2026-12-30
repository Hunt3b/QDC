// places.qc
// Levels drawn by hand. tools/plans.py holds the drawings and says what sort of
// place every letter is; this reads what it wrote (qdc/data/maps/*_plan.txt),
// picks one of the drawings, and sets each room out the way the place asks for:
// in rows, in pairs, in a ring, always the same left and right.

string plan_row[24];

float Plan_Char(float row, float x) { return str2chr(plan_row[row], 1 + x); }

float Plan_LinkKind(float k)
{
	if (k == '-' || k == '|') return LINK_WAY;
	if (k == '=' || k == '"') return LINK_OPEN;
	if (k == '+' || (k >= '1' && k <= '3')) return LINK_DOOR;
	if (k == '%') return LINK_CRACK;
	return LINK_NONE;
}

float Plan_Drawn()
{
	string s;
	float i, x, y, c, n, d, k, plans = 0;
	if (!Places_Load(mapname))
		return FALSE;
	string file = strcat("maps/", mapname, "_plan.txt");
	float f = fopen(file, FILE_READ);
	while ((s = fgets(f)))
		if (substring(s, 0, 5) == "plan ")
			plans++;
	fclose(f);
	if (!plans)
		return FALSE;
	float pick = RndInt(plans), mirror = (Rnd() < 0.5);
	if (cvar("qdc_plan"))
		pick = (cvar("qdc_plan") - 1) % plans;
	f = fopen(file, FILE_READ);
	while ((s = fgets(f)))
		if (substring(s, 0, 5) == "plan " && --pick < 0)
			break;
	tokenize(s);
	cw = stof(argv(1));
	float rows = stof(argv(2));
	lock_n = stof(argv(3));
	ch = rows + (Place_Hall(level_num) ? 2 : 0);
	for (i = 0; i < rows * 2 - 1; i++)
		plan_row[i] = strzone(fgets(f));
	fclose(f);

	for (i = 0; i < cw * ch; i++)
	{
		cell_used[i] = cell_deep[i] = cell_region[i] = cell_kids[i] = cell_role[i] = cell_lock[i] = cell_named[i] = 0;
		cell_e[i] = cell_n[i] = cell_secret[i] = cell_place[i] = 0;
		cell_from[i] = cell_room[i] = -1;
	}
	float lock_e[CELLS_MAX], lock_u[CELLS_MAX];
	for (y = 0; y < rows; y++)
		for (x = 0; x < cw; x++)
		{
			float row = (rows - 1 - y) * 2, mx = mirror ? cw - 1 - x : x;
			c = y * cw + x;
			lock_e[c] = lock_u[c] = 0;
			if (Plan_Char(row, mx * 3) != ' ')
			{
				cell_used[c] = TRUE;
				cell_place[c] = Plan_Char(row, mx * 3);
				k = Plan_Char(row, mx * 3 + 1);
				if (k == 'S') { cell_role[c] = ROLE_START; gen_start = c; }
				if (k == 'E') { cell_role[c] = ROLE_EXIT; gen_exit = c; }
				if (k == 'X') gen_exit = c;
				if (k == 'G') cell_role[c] = ROLE_GUARD;
				if (k == 'V') cell_role[c] = ROLE_VAULT;
				if (k == 'N') cell_named[c] = 100;          // Gen_Level finds somebody
				if (k == '?') { cell_role[c] = ROLE_SECRET; cell_secret[c] = TRUE; }
				if (k >= '1' && k <= '3') { cell_role[c] = ROLE_KEY; cell_named[c] = '0' - k; }
			}
			if (x < cw - 1)
			{
				k = Plan_Char(row, mirror ? mx * 3 - 1 : mx * 3 + 2);
				cell_e[c] = Plan_LinkKind(k);
				if (k >= '1' && k <= '3') lock_e[c] = k - '0';
			}
			if (y < rows - 1)
			{
				k = Plan_Char(row - 1, mx * 3);
				cell_n[c] = Plan_LinkKind(k);
				if (k >= '1' && k <= '3') lock_u[c] = k - '0';
			}
		}

	// How far in everything is, and what lies behind which lock
	float todo[CELLS_MAX], head = 0, tail = 1;
	todo[0] = gen_start;
	while (head < tail)
	{
		c = todo[head++];
		for (d = 0; d < 4; d++)
		{
			n = Cell_Next(c, d);
			if (n < 0 || n == gen_start || cell_from[n] >= 0 || !cell_used[n] || Link_Get(c, n) == LINK_NONE)
				continue;
			k = (d == 0) ? lock_e[c] : ((d == 2) ? lock_e[n] : ((d == 1) ? lock_u[c] : lock_u[n]));
			cell_from[n] = c;
			cell_deep[n] = cell_deep[c] + 1;
			cell_kids[c] += 1;
			cell_lock[n] = k;
			cell_region[n] = cell_region[c] + (k > 0);
			todo[tail++] = n;
		}
	}

	// A key of either colour, or a switch
	float order = RndInt(6);
	lock_kind[1] = 1 + order % 3;
	lock_kind[2] = 1 + (order + ((order < 3) ? 1 : 2)) % 3;
	lock_kind[3] = 6 - lock_kind[1] - lock_kind[2];

	if (Place_Hall(level_num))
	{
		c = gen_exit + cw;
		cell_role[c] = cell_role[c + 1] = cell_role[c + cw] = cell_role[c + cw + 1] = ROLE_BOSS;
		Link_Set(gen_exit, c, LINK_DOOR);
		cell_region[c] = cell_region[gen_exit];
	}
	return TRUE;
}

// The drawings are trees: every branch ends in a room you have to walk back out
// of. So some neighbours that are far apart on foot get a way through. Never past
// a lock, a crack in a wall or the guards at the end.
float hops[CELLS_MAX];

float Link_Barred(float a, float b)
{
	return Link_Get(a, b) == LINK_CRACK || (cell_from[b] == a && cell_lock[b]) || (cell_from[a] == b && cell_lock[a]);
}

// How many rooms it is from one to everywhere. Below 0: it can't be reached.
// open: all the locks are.
void Hops_From(float from, float open)
{
	float todo[CELLS_MAX], head = 0, tail = 1, c, n, d;
	for (c = 0; c < cw * ch; c++)
		hops[c] = -1;
	todo[0] = from;
	hops[from] = 0;
	while (head < tail)
	{
		c = todo[head++];
		for (d = 0; d < 4; d++)
		{
			n = Cell_Next(c, d);
			if (n < 0 || !cell_used[n] || hops[n] >= 0 || Link_Get(c, n) == LINK_NONE || Link_Get(c, n) == LINK_CRACK)
				continue;
			if (!open && Link_Barred(c, n))
				continue;
			hops[n] = hops[c] + 1;
			todo[tail++] = n;
		}
	}
}

float Loop_May(float c)
{
	float r = cell_role[c];
	return cell_used[c] && r != ROLE_EXIT && r != ROLE_GUARD && r != ROLE_SECRET && r != ROLE_BOSS;
}

var float autocvar_qdc_loops = 5;
void Plan_Loops()
{
	float i, c, d, n, best, a = 0, b = 0;
	for (i = 0; i < autocvar_qdc_loops; i++)
	{
		best = 0;
		for (c = 0; c < cw * ch; c++)
		{
			if (!Loop_May(c))
				continue;
			Hops_From(c, FALSE);
			for (d = 0; d < 2; d++)
			{
				n = Cell_Next(c, d);
				if (n < 0 || !Loop_May(n) || Link_Get(c, n) != LINK_NONE || hops[n] < 3)
					continue;
				// The room has to have a drawing with a way out there.
				Link_Set(c, n, LINK_WAY);
				float fits = (cell_place[c] == 'c' || Place_Room(c, Cell_Links(c)) >= 0) && (cell_place[n] == 'c' || Place_Room(n, Cell_Links(n)) >= 0);
				Link_Set(c, n, LINK_NONE);
				float s = hops[n] + (cell_role[c] == ROLE_KEY || cell_role[n] == ROLE_KEY) * 2 + Rnd();
				if (fits && s > best)
				{
					best = s;
					a = c;
					b = n;
				}
			}
		}
		if (!best)
			return;
		Link_Set(a, b, (Rnd() < 0.5) ? LINK_DOOR : LINK_WAY);
	}
}

// One of the rooms this place may use, whichever has been seen least.
float Place_Room(float c, float links)
{
	float p = cell_place[c], best = -1, score = 999, r, role = cell_role[c];
	if (p == 'c' || p == 0)
		return -1;
	string list = place_rooms[Place_Slot(p)];
	for (r = 0; r < kit_n; r++)
	{
		if (strstrofs(strcat(" ", list), strcat(" ", kit_name[r], " "), 0) < 0)
			continue;
		if (kit_mask[r] && (links & kit_mask[r]) != links)
			continue;
		float s = room_dealt[r] * 2 + Rnd() * 3;
		if (kit_deep[r] && !room_dealt[r]) s -= 1.2;       // (everybody should come across a chasm)
		if (kit_mask[r]) s += 1.5 * bitcount(kit_mask[r] - links);
		if ((role == ROLE_START || role == ROLE_EXIT || role == ROLE_SECRET) && kit_tall[r]) s += 20;
		// Rooms that run together are the same room
		if (c % cw && cell_e[c - 1] == LINK_OPEN && cell_place[c - 1] == p && cell_room[c - 1] == r) s -= 6;
		if (c >= cw && cell_n[c - cw] == LINK_OPEN && cell_place[c - cw] == p && cell_room[c - cw] == r) s -= 6;
		if (s < score)
		{
			score = s;
			best = r;
		}
	}
	return best;
}

string Place_Pack(float c)
{
	string l = place_packs[Place_Slot(cell_place[c])];
	if (l == "" || Rnd() < 0.1 + run_num * 0.06)
		return Pack_Pick();
	float n = tokenizebyseparator(l, ";");
	return strcat(argv(RndInt(n)));
}

// --- setting a room out ---------------------------------------------------------
// Put one thing (dk_) on a tile. test: only say whether it would fit.
float Place_Put(float x, float y, float yaw, vector wall, float test)
{
	if (x < 0 || y < 0 || x >= gd_w || y >= gd_h)
		return FALSE;
	float k = Grid_At(x, y), i, j, h = Grid_Height(k);
	float lx = x % CELL, ly = y % CELL;
	float free = (dk_mount == DECOR_FLAT);
	if (Grid_Solid(k) || k == '~' || k == 'w' || k == 'L' || k == 'l' || k == 'D' || Grid_Bridge(k))
		return FALSE;
	if (tile_used[y * gd_w + x] && !free)
		return FALSE;
	if (!free && dk_mount != DECOR_HANG && ((lx >= 6 && lx <= 9 && (ly < 3 || ly > 12)) || (ly >= 6 && ly <= 9 && (lx < 3 || lx > 12))))
		return FALSE;
	if (dk_mount == DECOR_HANG && h)
		return FALSE;
	if (wall)
	{
		if (Grid_At(x + wall_x, y + wall_y) != '#')
			return FALSE;
		if (dk_wide && !Tile_Past(x, y, wall))
			return FALSE;
		if (dk_long > 40)
			for (i = -1; i <= 1; i += 2)
			{
				float ax = x + i * fabs(wall_y), ay = y + i * fabs(wall_x);
				if (tile_used[ay * gd_w + ax] || Grid_Height(Grid_At(ax, ay)) != h || Grid_At(ax + wall_x, ay + wall_y) != '#')
					return FALSE;
			}
	}
	else if (dk_wide)
	{
		// Out on the floor: leave a way round it.
		float rx = 1, ry = 1;
		for (j = -ry; j <= ry; j++)
			for (i = -rx; i <= rx; i++)
			{
				float q = Grid_At(x + i, y + j);
				if (Grid_Solid(q) || q == 'l' || q == 'L' || Grid_Bridge(q) || (q == '~' && fabs(i) < 2 && fabs(j) < 2) || Grid_Height(q) != h || tile_used[(y + j) * gd_w + x + i] == 2)
					return FALSE;
			}
	}
	if (test)
		return TRUE;
	vector o = Grid_Pos(x, y);
	entity e;
	if (dk_mount != DECOR_FLAT)
		Tile_Use(x, y, 0);
	if (dk_wide)
	{
		tile_used[y * gd_w + x] = 2;
		if (dk_long > 40)
			for (i = -1; i <= 1; i += 2)
			{
				if (yaw % 180 == 90) tile_used[y * gd_w + x + i] = 2;
				else tile_used[(y + i) * gd_w + x] = 2;
			}
	}
	if (dk_brk >= 0)
	{
		e = Gen_Piece((dk_model == "crate") ? strcat("crate", ftos(RndInt(4))) : dk_model, o);
		setorigin(e, o - [0, 0, e.mins_z]);
		e.qdc_kind = dk_brk;
		Gen_As(e, qdc_breakable);
		return TRUE;
	}
	e = spawn();
	if (wall)
		o += wall * (32 - dk_deep);
	if (dk_mount == DECOR_FLAT)
		o_z += 0.4;
	setorigin(e, o);
	e.angles = [0, yaw, 0];
	e.netname = dk_model;
	if (dk_model == "qdc_sigil")
		e.scale = 1.6;
	Gen_As(e, qdc_decor);
	return TRUE;
}

// The same thing left and right, or not at all
float place_n;
void Place_Pair(float bx, float by, float x, float y, float yaw, vector wall)
{
	vector w2 = [-wall_x, wall_y, 0];
	float yaw2 = (yaw % 180) ? yaw : 180 - yaw;
	if (yaw2 < 0)
		yaw2 += 360;
	if (!Place_Put(bx + x, by + y, yaw, wall, TRUE) || !Place_Put(bx + 15 - x, by + y, yaw2, w2, TRUE))
		return;
	Place_Put(bx + x, by + y, yaw, wall, FALSE);
	Place_Put(bx + 15 - x, by + y, yaw2, w2, FALSE);
	place_n += 2;
}

void Place_Dress(float c)
{
	float bx = Cell_X(c) * CELL, by = Cell_Y(c) * CELL;
	string all = place_stuff[Place_Slot(cell_place[c])];
	string ops[10];
	float i, j, k, n = tokenizebyseparator(all, " ");
	place_n = 0;
	for (i = 0; i < n && i < 10; i++)
		ops[i] = strcat(argv(i));
	for (i = 0; i < n && i < 10; i++)
	{
		k = strstrofs(ops[i], ":", 0);
		string how = substring(ops[i], 0, k), what = substring(ops[i], k + 1, -1);
		Decor_Named(what);
		if (how == "north")
		{
			if (dk_long > 40)
				Place_Pair(bx, by, 4, 14, 270, '0 1 0');
			else for (j = 5; j > 0; j -= 2)
				Place_Pair(bx, by, j, 14, 270, '0 1 0');
			if (!dk_long && cell_n[c] == LINK_NONE)
				Place_Pair(bx, by, 7, 14, 270, '0 1 0');
		}
		else if (how == "sides")
		{
			Place_Pair(bx, by, 1, 11, 0, '-1 0 0');
			Place_Pair(bx, by, 1, 4, 0, '-1 0 0');
			Place_Pair(bx, by, 1, 13, 0, '-1 0 0');
			Place_Pair(bx, by, 1, 2, 0, '-1 0 0');
		}
		else if (how == "flank")
		{
			if (cell_n[c] != LINK_NONE && cell_n[c] != LINK_OPEN)
				Place_Pair(bx, by, 5, 14, 270, '0 1 0');
			if (c >= cw && cell_n[c - cw] != LINK_NONE && cell_n[c - cw] != LINK_OPEN)
				Place_Pair(bx, by, 5, 1, 90, '0 -1 0');
			for (k = 0; k < 2; k++)
			{
				float l = k ? cell_e[c] : (Cell_X(c) ? cell_e[c - 1] : LINK_NONE);
				if (l == LINK_NONE || l == LINK_OPEN)
					continue;
				vector w = k ? '1 0 0' : '-1 0 0';
				if (Place_Put(bx + k * 13 + 1, by + 10, k * 180, w, TRUE) && Place_Put(bx + k * 13 + 1, by + 5, k * 180, w, TRUE))
				{
					Place_Put(bx + k * 13 + 1, by + 10, k * 180, w, FALSE);
					Place_Put(bx + k * 13 + 1, by + 5, k * 180, w, FALSE);
					place_n += 2;
				}
			}
		}
		else if (how == "rows")
		{
			for (j = 12; j >= 3; j -= (j == 10) ? 5 : 2)
			{
				if (dk_long > 40)
				{
					Place_Pair(bx, by, 4, j, (what == "shelf") ? 270 : 90, '0 0 0');
					continue;
				}
				k = dk_long ? 270 : 90;             // beds point the other way
				Place_Pair(bx, by, 5, j, k, '0 0 0');
				Place_Pair(bx, by, 3, j, k, '0 0 0');
			}
		}
		else if (how == "quad")
		{
			Place_Pair(bx, by, 4, 11, 270, '0 0 0');
			Place_Pair(bx, by, 4, 4, 270, '0 0 0');
		}
		else if (how == "hang")
		{
			Place_Pair(bx, by, 3, 9, 270, '0 0 0');
			Place_Pair(bx, by, 6, 12, 270, '0 0 0');
			Place_Pair(bx, by, 6, 4, 270, '0 0 0');
		}
		else if (how == "ring")
		{
			for (j = -2; j <= 2; j += 2)
				Place_Pair(bx, by, j ? 6 : 5, 8 + j, 270, '0 0 0');
		}
		else if (how == "stack")
		{
			float cx = (Rnd() < 0.5) ? 1 : 14, cy = (Rnd() < 0.5) ? 1 : 14, m;
			for (m = 0; m < 2; m++)
			{
				float sx = (cx == 1) ? 1 : -1, sy = (cy == 1) ? 1 : -1;
				Place_Put(bx + cx, by + cy, 0, '0 0 0', FALSE);
				Place_Put(bx + cx + sx, by + cy, 0, '0 0 0', FALSE);
				Place_Put(bx + cx, by + cy + sy, 0, '0 0 0', FALSE);
				if (Rnd() < 0.5)
					Place_Put(bx + cx + sx, by + cy + sy, 0, '0 0 0', FALSE);
				if (Rnd() < 0.5)
					Place_Put(bx + cx + sx * 2, by + cy, 0, '0 0 0', FALSE);
				cx = 15 - cx;               // and across from it
				if (Rnd() < 0.5)
					cy = 15 - cy;
			}
			place_n += 2;
		}
		else
		{
			// mid and floor: the room's own spot, unless something important is there
			Gen_Special(c);
			if (cell_role[c] == ROLE_PLAIN && !(how == "floor" && tile_used[spot_y * gd_w + spot_x])
				&& Place_Put(spot_x, spot_y, 270, '0 0 0', FALSE))
			{
				place_n += 2;
				if (dk_wide > 24)
				{
					float a, b;
					for (a = spot_x - 1; a <= spot_x + 1; a++)
						for (b = spot_y - 1; b <= spot_y + 1; b++)
							if (!tile_used[b * gd_w + a])
								tile_used[b * gd_w + a] = TRUE;
				}
			}
		}
	}
	// Some rooms leave little to hang things on.
	if (place_n < 4)
		Put_Decor(c);
}

// The last hall: the whole congregation kneels in a ring round what they called,
// with a standing stone behind every few of them.
// Where the Hoar-Father keeps what he has been keeping
void Place_Larder(vector pit)
{
	float px = floor((pit_x - gd_ox) / QDC_TILE), py = floor((pit_y - gd_oy) / QDC_TILE), i, a;
	for (i = 0; i < 20; i++)
	{
		a = (i + 0.5) * 18;
		makevectors([0, a, 0]);
		float r = (i & 1) ? 13 : 12;
		if (v_forward_y > 0.9 || v_forward_y < -0.9)
			continue;
		Decor_Named((i % 5 == 0) ? "antlers" : ((i % 5 == 1) ? "icebody" : ((i % 5 == 2) ? "icespire" : ((i % 5 == 3) ? "pile" : "nest"))));
		Place_Put(rint(px + v_forward_x * r), rint(py + v_forward_y * r), (a + 180) % 360, '0 0 0', FALSE);
	}
	for (i = 0; i < 6; i++)
	{
		a = i * 60 + 30;
		makevectors([0, a, 0]);
		Decor_Named("icehung");
		Place_Put(rint(px + v_forward_x * 9), rint(py + v_forward_y * 9), a, '0 0 0', FALSE);
	}
}

void Place_BossHall(vector pit)
{
	float px = floor((pit_x - gd_ox) / QDC_TILE), py = floor((pit_y - gd_oy) / QDC_TILE);
	float i, ring;
	for (ring = 0; ring < 2; ring++)
		for (i = 0; i < 24; i++)
		{
			float a = (i + 0.5) * 15, r = ring ? 14 : 11;
			if (ring && (i % 3) != 1)
				continue;
			makevectors([0, a, 0]);
			float x = rint(px + v_forward_x * r), y = rint(py + v_forward_y * r);
			Decor_Named(ring ? ((i % 2) ? "monolith" : "watcher") : "pilgrim");
			entity e = findradius(Grid_Pos(x, y), 90);
			while (e && e.classname != "chest" && e.classname != "breakable" && e.classname != "pylon" && e.classname != "hallstone" && e.classname != "trigger" && e.classname != "decor")
				e = e.chain;
			if (!e)
				Place_Put(x, y, (a + 180) % 360, '0 0 0', FALSE);
		}
	Decor_Named("sigil");
	Place_Put(px, py - 7, 0, '0 0 0', FALSE);
}
