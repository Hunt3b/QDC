// storeys.qc
// Levels with rooms above rooms, as the client sees them (shared/areas.qc says what an area
// is, and src/ssqc/sight.qc who sees into which). The areas come out of the dark and go back
// into it here, and the shaders are told which boxes there are (glsl/defaultwall.glsl).
// Floors and walls aren't cut open in these levels (only what hangs from a ceiling is left out:
// trim.qc), so a hero can be under a catwalk or behind a wall:
// they get a green outline then, as everywhere (Cover_Hides in signs.qc).
#define AREA_SHADER 10           // boxes the shaders have room for

float area_in[AREA_MAX];         // how far each area has come out of the dark
#define TRIM_FIRST (AREA_SHADER + 5)      // (the areas, how far out of the dark, how many)
#define TRIM_LAST (TRIM_FIRST + 30)
string area_sent[60];            // what the shaders were last told (trim.qc uses the rest)
void Trim_Update();              // trim.qc
float Trim_Gone(vector p);
float tr_ready;
float area_begun;

void Storeys_Init()
{
	float i;
	Areas_Init();
	registercvar("qdc_areas", "0");
	cvar_set("qdc_areas", "0");
	for (i = 0; i < AREA_SHADER; i++)
	{
		registercvar(sprintf("qdc_area%d", i), "0 0 0");
	}
	for (i = 0; i < 4; i++)
		registercvar(sprintf("qdc_areain%d", i), "0 0 0");
	for (i = 0; i < 30; i++)
	{
		registercvar(sprintf("qdc_trim%d", i), "0 0 0");
	}
	registercvar("qdc_trims", "0");
	registercvar("qdc_area_wet", "0");
	cvar_set("qdc_area_wet", "0");
	cvar_set("qdc_trims", "0");
	area_begun = tr_ready = 0;
}

float area_dim[12];
float Box_Pack(float lo, float hi)
{
	return bound(0, floor(lo) + 1024, 4095) + bound(0, ceil(hi) + 1024, 4095) * 4096;
}

void Storeys_Send(float n, string name, string v)
{
	if (area_sent[n] == v)
		return;
	if (area_sent[n])
		strunzone(area_sent[n]);
	area_sent[n] = strzone(v);
	cvar_set(name, v);
}

// Is this spot in an area the hero doesn't see into?
float Area_Hidden(vector p)
{
	if (!areas_n || cam_first)
		return FALSE;
	float a = Area_At(p), bits = getstatf(STAT_QDC_AREAS);
	return a >= 0 && bits && !(bits & pow(2, a));
}

void Storeys_Update()
{
	float bits = getstatf(STAT_QDC_AREAS), i, n = 0, own, pass, a;
	if (!areas_n)
		return;
	if (cam_first || !bits)
	{
		Storeys_Send(AREA_SHADER, "qdc_areas", "0");
		Storeys_Send(TRIM_LAST, "qdc_trims", "0");
		return;
	}
	for (i = 0; i < areas_n; i++)
		area_in[i] = bound(0, area_in[i] + ((bits & pow(2, i)) ? 1 : -1) * (area_begun ? frametime * 4 : 1), 1);
	area_begun = TRUE;
	own = Area_At(player_org);
	// Their own area first, in case there isn't room for all of them
	for (pass = 0; pass < 2; pass++)
		for (i = 0; i < area_boxes && n < AREA_SHADER; i++)
		{
			a = area_of[i];
			if ((a == own) == pass || area_in[a] <= 0)
				continue;
			vector lo = area_lo[i], hi = area_hi[i];
			// (both ends in one number: a shader can only look at 64 cvars)
			Storeys_Send(n, sprintf("qdc_area%d", n), sprintf("%d %d %d", Box_Pack(lo_x, hi_x), Box_Pack(lo_y, hi_y), Box_Pack(lo_z, hi_z)));
			area_dim[n] = area_in[a];
			n++;
		}
	for (i = 0; i < 4; i++)
		Storeys_Send(AREA_SHADER + 1 + i, sprintf("qdc_areain%d", i), sprintf("%.2f %.2f %.2f", area_dim[i * 3], area_dim[i * 3 + 1], area_dim[i * 3 + 2]));
	Storeys_Send(AREA_SHADER, "qdc_areas", ftos(n));
	Trim_Update();
}

// Does something that is drawn stand between the camera and this spot? A look that starts in
// solid rock goes on until it comes out, and then stops at the next floor or wall that faces
// us: just what can be seen. Ceilings, and the backs of walls, can't.
float Storeys_Covered(vector p)
{
	vector from = cam_origin, dir = normalize(p - from);
	float i;
	for (i = 0; i < 12; i++)
	{
		traceline(from, p, MOVE_NOMONSTERS, world);
		if (trace_fraction >= 1 || trace_allsolid)
			return FALSE;
		// (the way out of the rock is reported too, with rock in front of it, and rock under a
		// piece of sky isn't drawn either)
		vector front = trace_endpos + trace_plane_normal * 2;
		float in = pointcontents(front);
		if (trace_plane_normal * dir < 0 && in != CONTENT_SOLID && in != CONTENT_SKY && !Area_Hidden(front) && !Trim_Gone(trace_endpos))
			return TRUE;
		from = trace_endpos + dir * 3;
		if ((p - from) * dir < 4)
			return FALSE;
	}
	return FALSE;
}
