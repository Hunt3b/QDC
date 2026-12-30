// trim.qc
// Beams, braces and arches that hang from a ceiling, in the levels of shared/areas.qc. The
// ceiling itself can't be seen from above, so they would float in the air over the room. They
// are looked up in the map itself when the level begins: every upright face that goes up to
// a ceiling, has air below it and isn't high. Those of one ceiling are put together into flat
// boxes, and the shaders leave out what is in the boxes (glsl/defaultwall.glsl). Catwalks have
// air above them and tall lintels are walls, so both stay.
#define TRIM_FACES 900
#define TRIM_BOXES 160
#define TRIM_SHADER 24           // boxes the shaders have room for
#define TRIM_HIGH 66             // what is higher is a wall

float tf_n, tr_n;
vector tf_lo[TRIM_FACES], tf_hi[TRIM_FACES];
float tf_area[TRIM_FACES], tf_set[TRIM_FACES];
vector tr_lo[TRIM_BOXES], tr_hi[TRIM_BOXES];
float tr_area[TRIM_BOXES];
float tr_all[TRIM_BOXES];        // the tops of things go too, not only their sides

float Trim_Rock(vector p)
{
	return pointcontents(p) == CONTENT_SOLID;
}

// The faces
void Trim_Faces()
{
	entity e = spawn();
	setmodelindex(e, 1);
	float s, i, n;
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
		if (hi_z - lo_z > TRIM_HIGH)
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
	tr_all[tr_n++] = all;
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
			if (tr_area[i] == area && p_x >= a_x && p_x <= b_x && p_y >= a_y && p_y <= b_y && p_z > a_z && p_z < b_z)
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

void Trim_Init()
{
	float i, j, k, s, sets = 0, axis, side;
	vector a, b, lo, hi;
	tf_n = tr_n = 0;
	tr_ready = TRUE;
	Trim_Faces();
	for (i = 0; i < area_wells; i++)       // (and frames under a hole in the ceiling)
		Trim_Add(well_of[i], well_lo[i], well_hi[i], TRUE);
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
		if (k > 1 && Trim_Higher(lo, hi, hi_z, tr_area[tr_n]) == TRUE)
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
		tr_all[tr_n] = FALSE;
		Trim_Grow(tr_n);
		dprint(sprintf("trim: area %g, %g faces, %v to %v\n", tr_area[tr_n], k, tr_lo[tr_n], tr_hi[tr_n]));
		tr_n++;
	}
	Trim_Rest();
	dprint(sprintf("trim: %g faces in %g boxes\n", tf_n, tr_n));
}

// Is this spot, on a face, left out?
float Trim_Gone(vector p)
{
	float i;
	for (i = 0; i < tr_n; i++)
	{
		vector a = tr_lo[i], b = tr_hi[i];
		if (p_x >= a_x && p_y >= a_y && p_z > a_z + 0.1 && p_x <= b_x && p_y <= b_y && p_z <= b_z + 1)
			return TRUE;
	}
	return FALSE;
}

float Trim_Pack(float lo, float hi)
{
	return bound(0, floor(lo) + 1024, 4095) + bound(0, ceil(hi) + 1024, 4095) * 4096;
}
// The boxes of the areas in sight, those near the hero first
void Trim_Update()
{
	float i, n = 0, pass;
	if (!tr_ready)
		Trim_Init();
	for (pass = 0; pass < 2; pass++)
		for (i = 0; i < tr_n && n < TRIM_SHADER; i++)
		{
			vector a = tr_lo[i], b = tr_hi[i];
			if (area_in[tr_area[i]] <= 0)
				continue;
			float near = (player_org_x > a_x - 500 && player_org_x < b_x + 500 && player_org_y > a_y - 500 && player_org_y < b_y + 500);
			if (near == pass)
				continue;
			// (both ends in one number, for a shader can only look at 64 cvars)
			vector v = [Trim_Pack(a_x, b_x), Trim_Pack(a_y, b_y), Trim_Pack(a_z, b_z)];
			if (tr_all[i])
				v_x = -v_x;
			Storeys_Send(TRIM_FIRST + n, sprintf("qdc_trim%d", n), sprintf("%d %d %d", v_x, v_y, v_z));
			n++;
		}
	Storeys_Send(TRIM_LAST, "qdc_trims", ftos(n));
}
