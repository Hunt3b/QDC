// madness.qc
// What the last level does to you. None of it is real: it is all drawn here, on
// your own screen, and nobody else sees the same thing.
//   - the walls crawl, all the time (defaultwall.glsl reads qdc_madness)
//   - every half a minute or so it takes hold for a few seconds: figures that
//     look like you stand round about, words, eyes in the dark, whispers, and
//     the floor leans
// "Madness effects" on the settings screen turns it off.
//
// Also here: the name of the place you walk into (tools/plans.py names them).

var float autocvar_qdc_insane = 1;

float mad_level;             // 0 to 1
float mad_since, mad_until, mad_next;
float mad_did;               // the whisper has been heard
string mad_word;
float mad_seed;

#define SHADES 5
vector mad_org[SHADES];
float mad_on[SHADES];        // how solid it is
entity mad_ent;

float frac(float x) { return x - floor(x); }
float Mad_Rand(float i) { return frac(sin(mad_seed * 12.9898 + i * 78.233) * 43758.5453); }

string Mad_Words(float i)
{
	switch (i)
	{
	case 0: return "you never left the outpost";
	case 1: return "count them again";
	case 2: return "that was not a door";
	case 3: return "it has your voice now";
	case 4: return "you have been here before";
	case 5: return "do not look up";
	case 6: return "there is no fourth level";
	case 7: return "they are all kneeling to you";
	case 8: return "who is holding the mouse";
	case 9: return "it opened its eyes when you did";
	case 10: return "the light is hungry";
	}
	return "turn around";
}

void Mad_Begin()
{
	float i;
	mad_seed = random() * 100;
	mad_since = time;
	mad_until = time + 6 + random() * 3.5;
	mad_next = mad_until + 22 + random() * 26;
	mad_word = Mad_Words(floor(random() * 12));
	mad_did = FALSE;
	for (i = 0; i < SHADES; i++)
	{
		float a = (i + random() * 0.7) * 360 / SHADES;
		makevectors([0, a, 0]);
		vector o = player_org + v_forward * (210 + random() * 130);
		float k = Grid_AtPoint(o);
		mad_on[i] = -1;
		if (Grid_Solid(k) || k == '~' || Grid_Height(k))
			continue;
		mad_org[i] = [o_x, o_y, 24];
		mad_on[i] = 0;
	}
}

// Before the scene is drawn
// Everything leans a little. As soon as the camera is in its place.
void Mad_Lean()
{
	if (cam_first || mad_level <= 0.35)
		return;
	vector a = (vector)getproperty(VF_ANGLES);
	a_z = (mad_level - 0.35) * 6.5 * sin(time * 0.55 + mad_seed);
	setproperty(VF_ANGLES, a);
}

void Mad_Update()
{
	float on = (autocvar_qdc_insane && getstatf(STAT_QDC_LEVEL) == 4 && getstatf(STAT_HEALTH) > 0);
	float want = 0;
	if (on)
	{
		if (time > mad_next || mad_next > time + 120)
		{
			if (mad_next && mad_next < time + 120)
				Mad_Begin();
			else
				mad_next = time + 12;            // let them settle in first
		}
		want = 0.3;
		if (time < mad_until)
			want = 1;
		else if (getstatf(STAT_QDC_BOSSHP) > 0)
			want = 0.55;
	}
	mad_level += (want - mad_level) * min(1, frametime * 1.1);
	if (mad_level < 0.004)
		mad_level = 0;
	if (fabs(cvar("qdc_madness") - mad_level) > 0.003 || (!mad_level && cvar("qdc_madness")))
		cvar_set("qdc_madness", ftos(mad_level));
	if (!mad_level)
		return;

	if (time > mad_until)
		return;
	if (!mad_did && time > mad_since + 0.8)
	{
		mad_did = TRUE;
		localsound(strcat("qdc/whisper", ftos(1 + floor(random() * 4)), ".ogg"), CHAN_AUTO, 0.75);
	}
	float c = getstatf(STAT_QDC_CLASS), i;
	if (!mad_ent)
		mad_ent = spawn();
	for (i = 0; i < SHADES && c; i++)
	{
		if (mad_on[i] < 0)
			continue;
		vector d = player_org - mad_org[i];
		d_z = 0;
		if (vlen(d) < 120)                       // gone when you get there
		{
			mad_on[i] = -1;
			continue;
		}
		float left = min(time - mad_since - i * 0.35, mad_until - time);
		mad_on[i] = bound(0, left / 0.9, 1);
		if (!mad_on[i])
			continue;
		entity e = mad_ent;
		setmodel(e, Hero_Model(c, ""));
		e.frame = Hero_Local(c, Hero_Set(c, 0, 0) + floor(time * 4 + i * 3) % HA_STANDN);
		e.origin = mad_org[i];
		e.angles = [0, vectoyaw(d), 0];
		// now and then one of them jerks its head round to somewhere else
		if (frac(time * 0.7 + Mad_Rand(i)) < 0.06)
			e.angles_y += 90;
		e.colormod = '0.34 0.2 0.5';
		e.alpha = mad_on[i] * 0.88;
		e.drawflags = 0;
		e.abslight = 0;
		e.effects = 0;
		addentity(e);
	}
}

// Over the scene, under the status bar
void Mad_Draw(float w, float h, float u)
{
	float k = bound(0, (mad_level - 0.4) / 0.6, 1), i;
	if (k <= 0 || time > mad_until)
		return;
	// Pairs of eyes, out where the light doesn't reach
	for (i = 0; i < 9; i++)
	{
		float t = time * 0.35 + i * 1.7, blink = frac(t), g = floor(t);
		float a = frac(sin(g * 3.1 + i * 7.7 + mad_seed) * 917.3) * 6.283;
		if (blink > 0.8)
			continue;
		vector p = [w / 2 + cos(a) * w * 0.43, h * 0.46 + sin(a) * h * 0.38, 0];
		float s = (16 + 12 * frac(sin(i * 5.3) * 71.7)) * u, open = min(1, min(blink, 0.8 - blink) * 9);
		drawpic(p - [s, s * 0.5 * open, 0], Gfx("eyes"), [s * 2, s * open, 0], '1 1 1', 0.75 * k, 0);
	}
	// and a few words
	float fs = 15 * u, n = strlen(mad_word), age = time - mad_since - 0.8;
	float len = Text_Width(mad_word, FALSE, [fs, fs, 0]);
	if (age > 0 && len)
	{
		vector o = [(w - len) / 2, h * (0.2 + 0.5 * Mad_Rand(1) * 0.5), 0];
		float al = bound(0, age, 1) * bound(0, mad_until - time, 1) * (0.85 + 0.15 * sin(time * 9));
		for (i = 0; i < n; i++)
		{
			string ch = substring(mad_word, i, 1);
			vector j = [crandom(), crandom() + 3 * sin(time * 2 + i * 0.7), 0] * u;
			if (random() < 0.985)
				Text_Draw(o + j, ch, [fs, fs, 0], '0.95 0.72 1', al, 0);
			o_x += Text_Width(ch, FALSE, [fs, fs, 0]);
		}
	}
}

// --- where am I --------------------------------------------------------------
float place_now;
void Place_Check()
{
	if (!Place_Random(getstatf(STAT_QDC_LEVEL)) || mm_loaded != 1)
	{
		place_now = 0;
		return;
	}
	float x = floor((player_org_x - gd_ox) / CELL_UNITS), y = floor((player_org_y - gd_oy) / CELL_UNITS);
	float p = (x >= 0 && y >= 0 && x < cw && y < ch) ? cell_place[y * cw + x] : 0;
	if (p != 'c' && p && p != place_now)
	{
		place_now = p;
		if (place_name[Place_Slot(p)] != "")
			Notice_Add(place_name[Place_Slot(p)], TRUE);
	}
}
