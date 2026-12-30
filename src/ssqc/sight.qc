// sight.qc
// Rooms nobody has been to yet stay hidden: they look like solid rock until
// one of the heroes comes up to the way in. What one hero has seen, the whole
// team sees.
//
// The server keeps the list, a bit for each cell. The client's shaders leave
// out the walls and floors of hidden cells (qdc/glsl/defaultwall.glsl) and the
// monsters and furniture in them aren't sent at all, because Sight_Entity
// says no. In first person nothing is held back: the walls do that job.

#define SIGHT_TILES 5           // how near you have to come, walking

float sight_on[CELLS_MAX];
float sight_1, sight_2, sight_3;        // sixteen cells each
float sight_next;
.float qdc_seen1, qdc_seen2, qdc_seen3;

void Sight_Reveal(float c)
{
	float todo[CELLS_MAX], n = 1, d;
	if (c < 0 || c >= cw * ch || cell_room[c] < 0 || sight_on[c])
		return;
	todo[0] = c;
	sight_on[c] = TRUE;
	while (n)
	{
		c = todo[--n];
		if (c < 16) sight_1 |= pow(2, c);
		else if (c < 32) sight_2 |= pow(2, c - 16);
		else sight_3 |= pow(2, c - 32);
		// Two rooms with no wall between them are one room.
		for (d = 0; d < 4; d++)
		{
			float m = Cell_Next(c, d);
			if (m >= 0 && cell_room[m] >= 0 && !sight_on[m]
				&& (Link_Get(c, m) == LINK_OPEN || (cell_role[c] == ROLE_BOSS && cell_role[m] == ROLE_BOSS)))
			{
				sight_on[m] = TRUE;
				todo[n++] = m;
			}
		}
	}
}

// Is this way through still shut?
float Sight_Shut(float x, float y)
{
	vector o = Grid_Pos(x, y) + '0 0 40';
	traceline(o, o + '0 0 1', MOVE_NOMONSTERS, self);
	return trace_startsolid || trace_fraction < 1;
}

// Everywhere a hero could walk to in a few steps
void Sight_From(entity p)
{
	float q[80], far[80], head = 0, tail = 1, i, d;
	float x = floor((p.origin_x - gd_ox) / QDC_TILE), y = floor((p.origin_y - gd_oy) / QDC_TILE);
	if (x < 0 || y < 0 || x >= gd_w || y >= gd_h)
		return;
	q[0] = y * gd_w + x;
	far[0] = 0;
	while (head < tail)
	{
		float t = q[head], k = gd_t[t];
		x = t % gd_w;
		y = floor(t / gd_w);
		if (head && (k == '#' || k == 'O' || ((k == 'D' || k == 'X') && Sight_Shut(x, y))))
		{
			head++;
			continue;
		}
		Sight_Reveal(floor(y / CELL) * cw + floor(x / CELL));
		if (far[head] < SIGHT_TILES)
			for (d = 0; d < 4; d++)
			{
				float a = x + ((d == 0) ? 1 : ((d == 1) ? -1 : 0)), b = y + ((d == 2) ? 1 : ((d == 3) ? -1 : 0));
				if (a < 0 || b < 0 || a >= gd_w || b >= gd_h || tail >= 80)
					continue;
				t = b * gd_w + a;
				for (i = 0; i < tail; i++)
					if (q[i] == t)
						break;
				if (i < tail)
					continue;
				q[tail] = t;
				far[tail] = far[head] + 1;
				tail++;
			}
		head++;
	}
}

float Sight_At(float x, float y)
{
	x = floor((x - gd_ox) / CELL_UNITS);
	y = floor((y - gd_oy) / CELL_UNITS);
	return x < 0 || y < 0 || x >= cw || y >= ch || sight_on[y * cw + x];
}

// The engine asks this before it tells a player about something.
float Sight_Entity()
{
	if (other.first_person || self.classname == "player")
		return TRUE;
	if (self.solid == SOLID_BSP)          // doors and the like stand on the line between two rooms
		return Sight_At(self.absmin_x - 40, self.absmin_y - 40) || Sight_At(self.absmax_x + 40, self.absmax_y + 40);
	return Sight_At(self.origin_x, self.origin_y);
}

void Sight_Frame()
{
	entity e;
	if (time < sight_next)
		return;
	sight_next = time + 0.1;
	for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
	{
		if (e.health > 0)
			Sight_From(e);
		e.qdc_seen1 = sight_1;
		e.qdc_seen2 = sight_2;
		e.qdc_seen3 = sight_3;
	}
	// Anything new since last time goes by the same rule.
	for (e = nextent(world); e; e = nextent(e))
		if (e.modelindex && !e.customizeentityforclient && e.classname != "room" && e.classname != "player" && e.classname != "plan")
			e.customizeentityforclient = Sight_Entity;
}

// ---------------------------------------------------------------------------
// A level that isn't made of cells: see shared/areas.qc
// ---------------------------------------------------------------------------
.float qdc_areas, areas_was, areas_wasat;
float Area_Sees(vector eye, float w)
{
	vector lo = way_lo[w], hi = way_hi[w], p = [bound(lo_x, eye_x, hi_x), bound(lo_y, eye_y, hi_y), bound(lo_z, eye_z, hi_z)];
	float i;
	if (vlen(p - eye) < 40)              // standing in it
		return TRUE;
	for (i = 0; i < 10; i++)
	{
		if (i == 1)
			p = (lo + hi) * 0.5;
		else if (i > 1)
			p = [(i & 1) ? hi_x * 0.9 + lo_x * 0.1 : lo_x * 0.9 + hi_x * 0.1, (i & 2) ? hi_y * 0.9 + lo_y * 0.1 : lo_y * 0.9 + hi_y * 0.1, (i & 4) ? hi_z * 0.85 + lo_z * 0.15 : lo_z * 0.85 + hi_z * 0.15];
		traceline(eye, p, MOVE_NOMONSTERS, world);
		if (trace_fraction >= 1 && !trace_startsolid)
			return TRUE;
	}
	return FALSE;
}

float Areas_Entity()
{
	if (other.first_person || self.classname == "player")
		return TRUE;
	if (self.solid == SOLID_BSP)
		return Area_Touch(self.absmin - '4 4 4', self.absmax + '4 4 4', other.qdc_areas);
	float a = Area_At(self.origin);
	return a < 0 || (other.qdc_areas & pow(2, a));
}

void Areas_Frame()
{
	entity e;
	float i, now;
	if (time < sight_next)
		return;
	sight_next = time + 0.1;
	for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
	{
		vector eye = e.origin + e.view_ofs;
		i = Area_At(eye);
		if (i < 0)
			continue;
		now = pow(2, i);
		for (i = 0; i < area_ways; i++)
			if (Area_Sees(eye, i))
				now |= pow(2, way_a[i]) | pow(2, way_b[i]);
		// What was in sight stays a moment, or it would come and go as you pass a pillar
		e.qdc_areas = now | e.areas_was;
		if (time > e.areas_wasat)
		{
			e.areas_was = now;
			e.areas_wasat = time + 0.6;
		}
		else
			e.areas_was |= now;
	}
	for (e = nextent(world); e; e = nextent(e))
		if (e.modelindex && !e.customizeentityforclient && e.classname != "player")
			e.customizeentityforclient = Areas_Entity;
}
