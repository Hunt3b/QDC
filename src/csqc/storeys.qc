// storeys.qc
// Levels with rooms above rooms. Seen from up here the upper ones would hide the lower ones,
// so they are taken off like the roof of a doll's house: everything from the lowest floor up
// that hides something near the hero, all across the view (glsl/defaultwall.glsl). What still
// stands in the way after that is a wall, and those open round the hero as they always do.
//
// It works on any level. The map says it has storeys with "_qdc_storeys" "1" in its
// worldspawn; the one from Quake itself (src/ssqc/classic.qc) can't, so it is known by name.
#define ST_NONE 3000             // nothing to take off
#define ST_LOW 72                // lower than this over the hero's floor it isn't a storey
#define ST_WAYS 16               // directions looked in, a few each frame
#define ST_EACH 4

float storeys;                   // this level has them
float st_low[ST_WAYS], st_at[ST_WAYS];      // each way: the lowest floor in the way, and since when
float st_next, st_cut, st_sent;
float st_wall;                   // when a wall last hid something near the hero

void Storeys_Init()
{
	float i;
	string k;
	storeys = (mapname == "e1m1");
	getentitytoken(0);
	if (getentitytoken() == "{")
		for (i = 0; i < 40 && (k = getentitytoken()) != "}" && k != ""; i++)
			if (getentitytoken() == "1" && k == "_qdc_storeys")
				storeys = TRUE;
	st_cut = ST_NONE;
	for (i = 0; i < ST_WAYS; i++)
		st_low[i] = ST_NONE;
	st_sent = storeys ? ST_NONE : 0;
	cvar_set("qdc_cut_storeys", ftos(st_sent));
}

// How high something is over the hero's floor, as the wall shader counts
float Storeys_High(vector p) { return p_z - cam_focus_z + 24; }

// From the camera to a spot, past everything that would be drawn on the way there. A look
// that starts in solid rock goes on until it comes out, and then stops at the next floor or
// wall that faces us, which is just what can be seen. all: go by the level as it was built,
// or else by what is left of it. What comes back is TRUE if something hides the spot; for
// the whole level st_floor is the lowest floor in the way, and st_side the lowest wall.
float st_floor, st_side;
float Storeys_Hidden(vector p, float all)
{
	vector from = cam_origin, dir = normalize(p - from);
	float i, high;
	st_floor = st_side = ST_NONE;
	for (i = 0; i < 12; i++)
	{
		traceline(from, p, MOVE_NOMONSTERS, world);
		if (trace_fraction >= 1 || trace_allsolid)
			break;
		high = Storeys_High(trace_endpos);
		if (trace_plane_normal * dir < 0)
		{
			if (!all && !Camera_Storey(trace_endpos))
				return TRUE;
			if (trace_plane_normal_z > 0.7 && high > ST_LOW)
				st_floor = min(st_floor, high);
			else
				st_side = min(st_side, high);
		}
		from = trace_endpos + dir * 3;
		if ((p - from) * dir < 4)
			break;
	}
	return all && min(st_floor, st_side) < ST_NONE;
}

// Around the hero, wherever they could walk to in a straight line
void Storeys_Look(float n)
{
	float a = (n + 0.5) / ST_WAYS * 2 * M_PI, i, far, low = ST_NONE;
	vector d = [cos(a), sin(a), 0], from = player_org, p;
	traceline(from, from + d * 340, MOVE_NOMONSTERS, world);
	far = trace_fraction * 340 - 12;
	for (i = 0; i < 4; i++)
	{
		p = from + d * min(far, i * 105 + 12);
		Storeys_Hidden(p, TRUE);
		if (st_side < st_cut && i < 3)
			st_wall = time;
		low = min(low, st_floor);
		if (i * 105 > far)
			break;
	}
	// It comes off at once, and is put back when it hasn't been in the way for a while
	if (low <= st_low[n] || time > st_at[n] + 0.7 || st_at[n] > time)
	{
		st_low[n] = low;
		st_at[n] = time;
	}
}

void Storeys_Update()
{
	float i, to = ST_NONE;
	if (!storeys)
		return;
	if (cam_first)
		st_cut = ST_NONE;
	else
	{
		for (i = 0; i < ST_EACH; i++)
		{
			st_next = (st_next + 5) % ST_WAYS;
			Storeys_Look(st_next);
		}
		for (i = 0; i < ST_WAYS; i++)
			to = min(to, st_low[i]);
		if (to < ST_NONE)
			to = max(ST_LOW, to - 6);
		// Down from the top, and back up the same way, quickly
		if (to < st_cut)
			st_cut = max(to, min(st_cut, 500) - frametime * 1400);
		else if (to > st_cut)
			st_cut = (st_cut > 500) ? to : min(to, st_cut + frametime * 900);
	}
	if (fabs(st_cut - st_sent) < 0.5)
		return;
	st_sent = st_cut;
	cvar_set("qdc_cut_storeys", sprintf("%.1f", st_cut));
}
