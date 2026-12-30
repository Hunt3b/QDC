// trim.qc
// Beams, braces and arches that hang from a ceiling, in the levels of shared/areas.qc. The
// ceiling itself can't be seen from above, so they would float in the air over the room. They
// are looked up in the map itself when the level begins: every upright face that goes up to
// a ceiling, has air below it and isn't high. Those of one ceiling are put together into flat
// boxes, and the shaders leave out what is in the boxes (glsl/defaultwall.glsl). Catwalks have
// air above them and tall lintels are walls, so both stay.
#define TRIM_FACES 900
#define TRIM_BOXES 500
#define TRIM_SHADER 30           // boxes the shaders have room for
#define TRIM_HIGH 66             // what is higher is a wall

float tf_n, tr_n;
vector tf_lo[TRIM_FACES], tf_hi[TRIM_FACES];
float tf_area[TRIM_FACES], tf_set[TRIM_FACES];
vector tr_lo[TRIM_BOXES], tr_hi[TRIM_BOXES];
float tr_area[TRIM_BOXES];
float tr_all[TRIM_BOXES];        // the tops of things go too, not only their sides
float tr_pool[TRIM_BOXES];       // what is under water: there while the hero is in it
float tr_wet, tr_over;

float Trim_Rock(vector p)
{
	return pointcontents(p) == CONTENT_SOLID;
}

// Is it the side of a hole in the ceiling, for a lamp or the like? (With rock behind it, and
// other sides near: over a door in a high room the wall goes on.)
float Trim_Hole(vector p, vector up)
{
	float k;
	vector side = crossproduct(up, '0 0 1'), at = p + up * 2;
	for (k = 8; k <= 48; k += 20)
		if (!Trim_Rock(p - up * k))
			return FALSE;
	traceline(at, at + up * 110, MOVE_NOMONSTERS, world);
	if (trace_fraction >= 1)
		return FALSE;
	traceline(at, at + side * 110, MOVE_NOMONSTERS, world);
	if (trace_fraction >= 1)
		return FALSE;
	traceline(at, at - side * 110, MOVE_NOMONSTERS, world);
	return trace_fraction < 1;
}

// The faces
void Trim_Faces()
{
	entity e = spawn();
	setmodelindex(e, 1);
	float s, i, n;
	tf_n = 0;
	for (s = 0; tf_n < TRIM_FACES; s++)
	{
		n = getsurfacenumpoints(e, s);
		if (n < 3)
			break;
		vector up = getsurfacenormal(e, s);
		if (fabs(up_z) > 0.3)
			continue;
		vector lo = '99999 99999 99999', hi = '-99999 -99999 -99999', p, top = '0 0 0', low = '0 0 0';
		float tops = 0, lows = 0;
		for (i = 0; i < n; i++)
		{
			p = getsurfacepoint(e, s, i);
			lo = [min(lo_x, p_x), min(lo_y, p_y), min(lo_z, p_z)];
			hi = [max(hi_x, p_x), max(hi_y, p_y), max(hi_z, p_z)];
		}
		if (hi_z - lo_z > TRIM_HIGH && (hi_z - lo_z > 200 || !Trim_Hole((lo + hi) * 0.5, up)))
			continue;
		for (i = 0; i < n; i++)
		{
			p = getsurfacepoint(e, s, i);
			if (p_z > hi_z - 1)
			{
				top += p;
				tops++;
			}
			if (p_z < lo_z + 1)
			{
				low += p;
				lows++;
			}
		}
		if (!Trim_Rock(top * (1 / tops) + up * 2 + '0 0 3') || Trim_Rock(low * (1 / lows) - up * 3 - '0 0 3'))
			continue;
		i = Area_At((lo + hi) * 0.5 + up * 2);
		if (i < 0)
			continue;
		tf_lo[tf_n] = lo;
		tf_hi[tf_n] = hi;
		tf_area[tf_n] = i;
		tf_n++;
	}
	remove(e);
}

// Is there a spot in here where the ceiling is higher than this? (2 = nothing but rock)
float Trim_Higher(vector lo, vector hi, float z, float area)
{
	float x, y, air = FALSE;
	for (x = floor(lo_x / 16) * 16 + 8; x < hi_x; x += 16)
		for (y = floor(lo_y / 16) * 16 + 8; y < hi_y; y += 16)
			if (x > lo_x && y > lo_y && !Trim_Rock([x, y, z - 5]))
			{
				if (!Trim_Rock([x, y, z + 5]))
					return TRUE;
				if (Area_At([x, y, z - 5]) == area)
					air = TRUE;
			}
	return air ? FALSE : 2;
}

// Make it as wide as the ceiling, so that the walls end at one height all round
void Trim_Grow(float b)
{
	float side, n;
	vector lo = tr_lo[b], hi = tr_hi[b], a, c;
	for (side = 0; side < 4; side++)
		for (n = 0; n < 24; n++)
		{
			a = lo;
			c = hi;
			if (side == 0) { a_x = lo_x - 16; c_x = lo_x; }
			if (side == 1) { a_x = hi_x; c_x = hi_x + 16; }
			if (side == 2) { a_y = lo_y - 16; c_y = lo_y; }
			if (side == 3) { a_y = hi_y; c_y = hi_y + 16; }
			if (Trim_Higher(a, c, hi_z, tr_area[b]))
				break;
			lo = [min(lo_x, a_x), min(lo_y, a_y), lo_z];
			hi = [max(hi_x, c_x), max(hi_y, c_y), hi_z];
		}
	tr_lo[b] = lo;
	tr_hi[b] = hi;
}

// Is anything in here dry that lies lower than the water? (2 is never the answer)
float Pool_Dry(vector lo, vector hi, float z)
{
	float x, y, d;
	for (x = floor(lo_x / 16) * 16 + 8; x < hi_x; x += 16)
		for (y = floor(lo_y / 16) * 16 + 8; y < hi_y; y += 16)
			if (x > lo_x && y > lo_y)
				for (d = 4; z - d > lo_z; d += 32)
					if (pointcontents([x, y, z - d]) == CONTENT_EMPTY)
						return TRUE;
	return FALSE;
}

// The water, slime and lava of the level, for what lies under it
void Pool_Faces()
{
	entity e = spawn();
	setmodelindex(e, 1);
	float s, i, n;
	tf_n = 0;
	for (s = 0; tf_n < TRIM_FACES; s++)
	{
		n = getsurfacenumpoints(e, s);
		if (n < 3)
			break;
		vector up = getsurfacenormal(e, s), p, lo = '99999 99999 99999', hi = '-99999 -99999 -99999';
		if (up_z < 0.9)
			continue;
		string t = getsurfacetexture(e, s);
		if (substring(t, 0, 1) != "*" || substring(t, 0, 5) == "*tele")
			continue;
		for (i = 0; i < n; i++)
		{
			p = getsurfacepoint(e, s, i);
			lo = [min(lo_x, p_x), min(lo_y, p_y), p_z];
			hi = [max(hi_x, p_x), max(hi_y, p_y), p_z];
		}
		p = (lo + hi) * 0.5;
		i = Area_At(p + '0 0 4');
		if (i < 0 || pointcontents(p - '0 0 4') > CONTENT_WATER)
			continue;
		traceline(p - '0 0 4', p - '0 0 600', MOVE_NOMONSTERS, world);
		lo_z = trace_endpos_z - 40;            // (it may be deeper in the corners)
		tf_lo[tf_n] = lo;
		tf_hi[tf_n] = hi;
		tf_area[tf_n] = i;
		tf_n++;
	}
	remove(e);
}

float Trim_Mid(float f, float axis)
{
	vector m = (tf_lo[f] + tf_hi[f]) * 0.5;
	return axis ? m_y : m_x;
}

void Trim_Add(float area, vector lo, vector hi, float all)
{
	if (tr_n >= TRIM_BOXES)
		return;
	tr_area[tr_n] = area;
	tr_lo[tr_n] = lo;
	tr_hi[tr_n] = hi;
	tr_pool[tr_n] = FALSE;
	tr_all[tr_n++] = all;
}

// Put the faces of each ceiling together, or those of each pool
void Trim_Lots(float pool)
{
	float i, j, k, s, sets = 0, axis, side;
	vector a, b, lo, hi;
	// Those of one area that go up to the same height
	for (i = 0; i < tf_n; i++)
	{
		a = tf_hi[i];
		tf_set[i] = -1;
		for (j = 0; j < i && tf_set[i] < 0; j++)
		{
			b = tf_hi[j];
			if (tf_area[j] == tf_area[i] && fabs(b_z - a_z) < 1)
				tf_set[i] = tf_set[j];
		}
		if (tf_set[i] < 0)
			tf_set[i] = sets++;
	}
	// One box for each lot, or cut in two where the ceiling is higher in between
	for (s = 0; s < sets && tr_n < TRIM_BOXES; s++)
	{
		lo = '99999 99999 99999';
		hi = '-99999 -99999 -99999';
		k = 0;
		for (i = 0; i < tf_n; i++)
			if (tf_set[i] == s)
			{
				a = tf_lo[i];
				b = tf_hi[i];
				lo = [min(lo_x, a_x), min(lo_y, a_y), min(lo_z, a_z)];
				hi = [max(hi_x, b_x), max(hi_y, b_y), max(hi_z, b_z)];
				tr_area[tr_n] = tf_area[i];
				k++;
			}
		lo -= '2 2 0';
		hi += '2 2 0';
		if (k > 1 && (pool ? Pool_Dry(lo, hi, hi_z) : Trim_Higher(lo, hi, hi_z, tr_area[tr_n])) == TRUE)
		{
			float best = 999999999, best_axis = 0, best_at = 0;
			for (axis = 0; axis < 2; axis++)
				for (i = 0; i < tf_n; i++)
				{
					if (tf_set[i] != s)
						continue;
					float at = Trim_Mid(i, axis) + 0.1, size = 0, both = 0;
					for (side = 0; side < 2; side++)
					{
						lo = '99999 99999 0';
						hi = '-99999 -99999 0';
						for (j = 0; j < tf_n; j++)
							if (tf_set[j] == s && (Trim_Mid(j, axis) > at) == side)
							{
								a = tf_lo[j];
								b = tf_hi[j];
								lo = [min(lo_x, a_x), min(lo_y, a_y), 0];
								hi = [max(hi_x, b_x), max(hi_y, b_y), 0];
							}
						if (hi_x >= lo_x)
							both++;
						size += (hi_x - lo_x + 16) * (hi_y - lo_y + 16);
					}
					if (both == 2 && size < best)
					{
						best = size;
						best_axis = axis;
						best_at = at;
					}
				}
			if (best < 999999999)
			{
				for (i = 0; i < tf_n; i++)
					if (tf_set[i] == s && Trim_Mid(i, best_axis) > best_at)
						tf_set[i] = sets;
				sets++;
				s--;
				continue;
			}
		}
		tr_lo[tr_n] = lo;
		tr_hi[tr_n] = hi;
		tr_all[tr_n] = tr_pool[tr_n] = pool;
		if (pool)
			tr_hi[tr_n] = hi - '0 0 1';
		else
			Trim_Grow(tr_n);
		dprint(sprintf("trim: %s area %g, %g faces, %v to %v\n", pool ? "pool" : "", tr_area[tr_n], k, tr_lo[tr_n], tr_hi[tr_n]));
		tr_n++;
	}
}

// Arches: where one bends in from the wall, all of the bend goes, not half of it
void Trim_Ribs()
{
	entity e = spawn();
	setmodelindex(e, 1);
	float s, i, n, pass, half;
	vector a, b;
	for (pass = 0; pass < 2; pass++)
		for (s = 0; ; s++)
		{
			n = getsurfacenumpoints(e, s);
			if (n < 3)
				break;
			vector up = getsurfacenormal(e, s), lo = '99999 99999 99999', hi = '-99999 -99999 -99999', p;
			if (up_z > -0.3 || up_z < -0.95)
				continue;
			for (i = 0; i < n; i++)
			{
				p = getsurfacepoint(e, s, i);
				lo = [min(lo_x, p_x), min(lo_y, p_y), min(lo_z, p_z)];
				hi = [max(hi_x, p_x), max(hi_y, p_y), max(hi_z, p_z)];
			}
			// It is an arch if there is air beside it, and not a ceiling that slopes
			vector side = normalize(crossproduct(up, '0 0 1'));
			p = (lo + hi) * 0.5;
			half = (fabs(side_x) * (hi_x - lo_x) + fabs(side_y) * (hi_y - lo_y)) * 0.5 + 6;
			if (Trim_Rock(p + side * half + '0 0 6') && Trim_Rock(p - side * half + '0 0 6'))
				continue;
			float area = Area_At(p + up * 3);
			for (i = 0; i < tr_n; i++)
			{
				a = tr_lo[i];
				b = tr_hi[i];
				if (!tr_pool[i] && tr_area[i] == area && p_x >= a_x && p_x <= b_x && p_y >= a_y && p_y <= b_y && hi_z >= a_z - 1 && hi_z <= b_z + 1 && lo_z < a_z && b_z - lo_z <= 80)
				{
					a_z = lo_z;
					tr_lo[i] = a;
				}
			}
		}
	remove(e);
}

// What hangs from those: frames so near the ceiling that nobody can stand on them, and the
// lower ends of braces
void Trim_Rest()
{
	entity e = spawn();
	setmodelindex(e, 1);
	float s, i, n, k, area, boxes = tr_n;
	for (s = 0; ; s++)
	{
		n = getsurfacenumpoints(e, s);
		if (n < 3)
			break;
		vector up = getsurfacenormal(e, s);
		if (up_z < 0.9 && fabs(up_z) > 0.3)
			continue;
		vector lo = '99999 99999 99999', hi = '-99999 -99999 -99999', p, a, b;
		for (i = 0; i < n; i++)
		{
			p = getsurfacepoint(e, s, i);
			lo = [min(lo_x, p_x), min(lo_y, p_y), min(lo_z, p_z)];
			hi = [max(hi_x, p_x), max(hi_y, p_y), max(hi_z, p_z)];
		}
		p = (lo + hi) * 0.5;
		if (up_z < 0.9)
		{
			if (hi_z - lo_z > 40 || Trim_Rock(p - up * 3 - [0, 0, p_z - lo_z + 3]))
				continue;
			p += up;
			p_z = hi_z + 2;
		}
		area = Area_At(p + up * 2);
		for (i = 0; i < boxes; i++)
		{
			a = tr_lo[i];
			b = tr_hi[i];
			if (!tr_pool[i] && tr_area[i] == area && p_x >= a_x && p_x <= b_x && p_y >= a_y && p_y <= b_y && p_z > a_z && p_z < b_z)
				break;
		}
		if (i >= boxes)
			continue;
		if (up_z >= 0.9)
		{
			for (k = 4; k <= 48; k += 4)
				if (!Trim_Rock(p - [0, 0, k]))
					break;
			if (k > 48)
				continue;              // it stands on something
			lo_z -= k;
		}
		else if (!Trim_Rock(p - up * 3))
			continue;
		Trim_Add(area, lo - '2 2 0', hi + '2 2 0', up_z >= 0.9);
	}
	remove(e);
}

// The upper parts of posts and arches that stand free: a narrow face up to the ceiling with air
// on both sides, which begins above the floor. The post goes down to there.
void Trim_Posts()
{
	entity e = spawn();
	setmodelindex(e, 1);
	float s, i, n, half, k, found = 0;
	for (s = 0; ; s++)
	{
		n = getsurfacenumpoints(e, s);
		if (n < 3)
			break;
		vector up = getsurfacenormal(e, s), lo = '99999 99999 99999', hi = '-99999 -99999 -99999', p, side, at;
		if (fabs(up_z) > 0.1)
			continue;
		for (i = 0; i < n; i++)
		{
			p = getsurfacepoint(e, s, i);
			lo = [min(lo_x, p_x), min(lo_y, p_y), min(lo_z, p_z)];
			hi = [max(hi_x, p_x), max(hi_y, p_y), max(hi_z, p_z)];
		}
		side = crossproduct(up, '0 0 1');
		half = (fabs(side_x) * (hi_x - lo_x) + fabs(side_y) * (hi_y - lo_y)) * 0.5;
		if (half > 36 || hi_z - lo_z > 136)
			continue;
		p = (lo + hi) * 0.5;
		if (Trim_Rock(p + side * (half + 6) - up * 4) || Trim_Rock(p - side * (half + 6) - up * 4) || !Trim_Rock(p - up * 4))
			continue;
		at = [p_x, p_y, hi_z + 3] + up * 2;
		if (!Trim_Rock(at))
			continue;
		at = [p_x, p_y, lo_z + 2] - up * 4;
		for (k = -1; k <= 1; k += 2)
		{
			traceline(at + side * (half + 6) * k, at + side * (half + 6) * k - '0 0 26', MOVE_NOMONSTERS, world);
			if (trace_fraction < 1)
				break;
		}
		if (k < 2)
			continue;
		for (k = 4; k < 72 && Trim_Rock(p - up * (k + 4)); )
			k += 4;
		if (k >= 68)
			continue;                  // a pillar, not a post
		at = up * -k;
		lo = [min(lo_x, lo_x + at_x), min(lo_y, lo_y + at_y), lo_z];
		hi = [max(hi_x, hi_x + at_x), max(hi_y, hi_y + at_y), hi_z];
		i = Area_At(p + up * 2);
		if (i < 0)
			continue;
		found++;
		Trim_Add(i, lo - '2 2 0', hi + '2 2 0', FALSE);
	}
	remove(e);
	dprint(sprintf("trim: %g posts\n", found));
}

void Trim_Init()
{
	float i, j, n;
	vector a, b, c, d;
	tf_n = tr_n = 0;
	tr_ready = TRUE;
	if (mapname == TOWER_MAP)
		return;                    // (built to be seen from up here: nothing hangs in the way)
	for (i = 0; i < area_wells; i++)       // (frames under a hole in the ceiling)
		Trim_Add(well_of[i], well_lo[i], well_hi[i], TRUE);
	Pool_Faces();
	Trim_Lots(TRUE);
	n = tr_n;
	Trim_Faces();
	Trim_Lots(FALSE);
	Trim_Ribs();
	Trim_Rest();
	Trim_Posts();
	// Those that lie wholly in another one aren't needed
	for (i = n; i < tr_n; i++)
		for (j = n; j < tr_n; j++)
		{
			a = tr_lo[i];
			b = tr_hi[i];
			c = tr_lo[j];
			d = tr_hi[j];
			if (i == j || tr_area[i] != tr_area[j] || (tr_all[i] && !tr_all[j]))
				continue;
			if (a_x < c_x || a_y < c_y || a_z < c_z || b_x > d_x || b_y > d_y || b_z > d_z)
				continue;
			tr_n--;
			tr_lo[i] = tr_lo[tr_n];
			tr_hi[i] = tr_hi[tr_n];
			tr_area[i] = tr_area[tr_n];
			tr_all[i] = tr_all[tr_n];
			i--;
			break;
		}
	dprint(sprintf("trim: %g boxes\n", tr_n));
}

// Is this spot, on a face, left out?
float Trim_Gone(vector p)
{
	float i;
	for (i = 0; i < tr_n; i++)
	{
		vector a = tr_lo[i], b = tr_hi[i];
		if (tr_pool[i])
			continue;
		if (p_x >= a_x && p_y >= a_y && p_z > a_z + 0.1 && p_x <= b_x && p_y <= b_y && p_z <= b_z + 1)
			return TRUE;
	}
	return FALSE;
}

// The boxes of the areas in sight, those near the hero first
void Trim_Update()
{
	float i, n = 0, pass, need = 0;
	if (!tr_ready)
		Trim_Init();
	// Under water: there while the hero is in it, and the water can be seen through then
	float wet = (pointcontents(player_org) <= CONTENT_WATER && pointcontents(player_org) >= CONTENT_LAVA);
	if (wet != tr_wet)
	{
		tr_wet = wet;
		cvar_set("qdc_area_wet", ftos(wet));
	}
	// The nearest first
	for (pass = 0; pass < 5; pass++)
		for (i = 0; i < tr_n; i++)
		{
			vector a = tr_lo[i], b = tr_hi[i];
			if (area_in[tr_area[i]] <= 0 || (tr_pool[i] && wet))
				continue;
			float far = max(a_x - player_org_x, player_org_x - b_x, a_y - player_org_y, player_org_y - b_y);
			if (bound(0, floor(far / 150 + 1), 4) != pass)
				continue;
			need += pass < 4;
			if (n >= TRIM_SHADER)
				continue;
			// (both ends in one number, for a shader can only look at 64 cvars)
			vector v = [Box_Pack(a_x, b_x), Box_Pack(a_y, b_y), Box_Pack(a_z, b_z)];
			if (tr_all[i])
				v_x = -v_x;
			Storeys_Send(TRIM_FIRST + n, sprintf("qdc_trim%d", n), sprintf("%d %d %d", v_x, v_y, v_z));
			n++;
		}
	Storeys_Send(TRIM_LAST, "qdc_trims", ftos(n));
	if (need > TRIM_SHADER && need > tr_over)
	{
		tr_over = need;
		dprint(sprintf("trim: %g boxes near %v, room for %g\n", need, player_org, TRIM_SHADER));
	}
}
