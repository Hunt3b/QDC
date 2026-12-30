// water.qc
// Lakes, pools and streams (qdc/glsl/qdc_water.glsl draws them). Two things are settled
// here: whether what stands round the water is mirrored in it, and the rings that spread
// from whoever wades.
//   qdc_water   1 = simple, 2 = full, with mirrors

var float autocvar_qdc_water = 2;

#define RIPS 4
vector rip_at[RIPS];             // where, and in z since when
float water_mirror;              // the engine draws the mirrored picture
float rip_next, rip_out;         // which one goes next; how many are still spreading

// A mirror costs the whole scene over again, for every height there is water at. In the
// open country that is one. The levels below are put together from many small pieces, and
// each would want its own, so their water has another name and never has it.
// The engine sorts water by its height while it reads a map, and only if there are mirrors
// by then. So they can be put out at any time, but come on with the next place you go to.
// The shaders go by qdc_watermode and by nothing else: the engine reads them all again when
// it changes, and it must never have to do that twice in a row.
float water_ready, water_was;
void Water_Mode()
{
	float want = (autocvar_qdc_water > 1 && water_ready) ? 2 : 1;
	if (want == water_was)
		return;
	water_was = want;
	localcmd(sprintf("qdc_watermode %g\n", want));       // (not in the middle of a picture)
}

// Leaving: the next map is about to be read
void Water_Leave()
{
	float want = (autocvar_qdc_water > 1) ? 2 : 1;
	cvar_set("r_portalrecursion", "1");
	if (cvar("qdc_watermode") != want)
		cvar_set("qdc_watermode", ftos(want));
}

// Where the water with mirrors is, in squares. The engine makes the mirrored picture even
// when all the water is behind you, unless it is told not to.
#define POOLS 256
#define POOL_SQUARE 512
vector pool_lo[POOLS], pool_hi[POOLS];
float pool_n;
void Water_Find()
{
	if (!water_ready)
		return;
	entity w = spawn();
	setmodel(w, strcat("maps/", mapname, ".bsp"));
	float s, i, k, n;
	vector a, b;
	pool_n = 0;
	for (s = 0; (n = getsurfacenumpoints(w, s)) > 0; s++)
	{
		string t = getsurfacetexture(w, s);
		// (the engine puts a word of its own after the name)
		if (substring(t, 0, 10) != "*vil_marsh" && substring(t, 0, 13) != "*water_clints")
			continue;
		a = getsurfacenormal(w, s);
		if (a_z < 0.9)
			continue;
		vector lo = getsurfacepoint(w, s, 0), hi = lo;
		for (i = 1; i < n; i++)
		{
			vector q = getsurfacepoint(w, s, i);
			lo = [min(lo_x, q_x), min(lo_y, q_y), min(lo_z, q_z)];
			hi = [max(hi_x, q_x), max(hi_y, q_y), max(hi_z, q_z)];
		}
		// (a square is known by where its first piece begins)
		for (k = 0; k < pool_n; k++)
		{
			a = pool_lo[k];
			if (floor(a_x / POOL_SQUARE) == floor(lo_x / POOL_SQUARE) && floor(a_y / POOL_SQUARE) == floor(lo_y / POOL_SQUARE) && fabs(a_z - lo_z) < 64)
				break;
		}
		if (k == pool_n)
		{
			if (k == POOLS)
			{
				pool_n = -1;                 // too many: take it that there is always some
				return;
			}
			pool_n++;
			pool_lo[k] = lo;
			pool_hi[k] = hi;
			continue;
		}
		a = pool_lo[k];
		b = pool_hi[k];
		// (its lower corner stays in the square, so that the next piece finds it)
		pool_lo[k] = [min(a_x, lo_x), min(a_y, lo_y), min(a_z, lo_z)];
		pool_hi[k] = [max(b_x, hi_x), max(b_y, hi_y), max(b_z, hi_z)];
	}
	remove(w);
	dprint(sprintf("water: %g squares, %g surfaces looked at\n", pool_n, s));
}

// Is there a mirror in the picture? By this frame's camera
float Water_Near()
{
	if (water_was < 2)
		return FALSE;
	if (pool_n < 0)
		return TRUE;
	vector eye = getproperty(VF_ORIGIN);
	makevectors(getproperty(VF_ANGLES));
	float side_x = sqrt(1 + cam_lens_x * cam_lens_x), side_y = sqrt(1 + cam_lens_y * cam_lens_y);
	for (float k = 0; k < pool_n; k++)
	{
		vector o = (pool_lo[k] + pool_hi[k]) * 0.5 - eye;
		float r = vlen(pool_hi[k] - pool_lo[k]) * 0.5 + 24, ahead = o * v_forward;
		if (ahead > -r && fabs(o * v_right) < ahead * cam_lens_x + r * side_x && fabs(o * v_up) < ahead * cam_lens_y + r * side_y)
			return TRUE;
	}
	return FALSE;
}

// The moon, in the sky and in the water. qdc_moonway is the way to it. The camera looks north
// and down, so this one puts it in the lake a little below the hero. "0 0 0" is Quake's own
// sky, quick and with no moon (qdc/glsl/defaultsky.glsl); the Grike has a roof. How bright it is, 0 to 1, is qdc_moon.
#define MOON_WAY '-0.10 0.50 0.86'
void Moon_Way()
{
	registercvar("qdc_moon", "1");
	registercvar("qdc_moonway", "0 0 0");
	vector m = (mapname == "e1m1" || mapname == "qdc_grike") ? '0 0 0' : normalize(MOON_WAY);
	cvar_set("qdc_moonway", sprintf("%.4f %.4f %.4f", m_x, m_y, m_z));
}

void Water_Init()
{
	Moon_Way();
	registercvar("qdc_water", "2");
	registercvar("qdc_watermode", "2");
	for (float i = 0; i < RIPS; i++)
	{
		registercvar(sprintf("qdc_rip%d", i), "0 0 0");
		cvar_set(sprintf("qdc_rip%d", i), "0 0 0");
	}
	water_was = cvar("qdc_watermode");
	water_ready = (water_was > 1);
	water_mirror = TRUE;
	cvar_set("r_portalrecursion", "1");
	if (!title_on)
		Water_Find();
}

float Water_At(vector o)
{
	return gd_w ? (Grid_AtPoint(o) == 'w' && o_z < 0) : (pointcontents(o) == CONTENT_WATER);
}

void Water_Ring(vector o)
{
	rip_at[rip_next] = [o_x, o_y, cltime];
	rip_next = (rip_next + 1) % RIPS;
	rip_out = RIPS;
}

// Whatever walks calls this with where its feet are, once a frame
.vector rip_from;
.float rip_when;
void Water_Wade(vector feet)
{
	if (cltime < self.rip_when)
		return;
	self.rip_when = cltime + 0.3;
	float went = vlen([feet_x - self.rip_from_x, feet_y - self.rip_from_y, 0]);
	self.rip_from = feet;
	if (went > 12 && went < 300 && vlen(feet - player_org) < 800 && Water_At(feet + '0 0 3'))
		Water_Ring(feet);
}

// Once a frame, before the scene is drawn
void Water_Frame()
{
	Water_Mode();
	float on = (water_was < 2 || Water_Near());
	if (on != water_mirror)
	{
		water_mirror = on;
		cvar_set("r_portalrecursion", on ? "1" : "0");
	}
	if (!rip_out)
		return;
	rip_out = 0;
	for (float i = 0; i < RIPS; i++)
	{
		vector o = rip_at[i];
		float age = o_z ? cltime - o_z : 9;
		if (age > 2.6)
			{
			age = 0;
			rip_at[i] = '0 0 0';
		}
		else
			rip_out++;
		cvar_set(sprintf("qdc_rip%d", i), sprintf("%.1f %.1f %.3f", o_x, o_y, max(0, age)));
	}
}
