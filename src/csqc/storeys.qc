// storeys.qc
// Levels with rooms above rooms, as the client sees them (shared/areas.qc says what an area
// is, and src/ssqc/sight.qc who sees into which). The areas come out of the dark and go back
// into it here, and the shaders are told which boxes there are (glsl/defaultwall.glsl).
// Nothing is cut open in these levels, so a hero can be under a catwalk or behind a wall:
// they get a green outline then (Hunters_View in signs.qc).
#define AREA_SHADER 10           // boxes the shaders have room for

float area_in[AREA_MAX];         // how far each area has come out of the dark
string area_sent[AREA_SHADER * 2 + 1];
float area_begun;

void Storeys_Init()
{
	float i;
	Areas_Init();
	registercvar("qdc_areas", "0");
	cvar_set("qdc_areas", "0");
	for (i = 0; i < AREA_SHADER; i++)
	{
		registercvar(sprintf("qdc_area_lo%d", i), "0 0 0");
		registercvar(sprintf("qdc_area_hi%d", i), "0 0 0");
	}
	area_begun = 0;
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
		Storeys_Send(AREA_SHADER * 2, "qdc_areas", "0");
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
			Storeys_Send(n * 2, sprintf("qdc_area_lo%d", n), sprintf("%.3f %d %d", lo_x + 0.9 * area_in[a], lo_y, lo_z));
			Storeys_Send(n * 2 + 1, sprintf("qdc_area_hi%d", n), sprintf("%d %d %d", hi_x, hi_y, hi_z));
			n++;
		}
	Storeys_Send(AREA_SHADER * 2, "qdc_areas", ftos(n));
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
		if (trace_plane_normal * dir < 0 && in != CONTENT_SOLID && in != CONTENT_SKY && !Area_Hidden(front))
			return TRUE;
		from = trace_endpos + dir * 3;
		if ((p - from) * dir < 4)
			return FALSE;
	}
	return FALSE;
}
