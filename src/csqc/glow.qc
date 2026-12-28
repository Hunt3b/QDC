// glow.qc
// The light that scenery gives off: lamps, candles, crystals. The server only
// says where the scenery is; which pieces shine, and how, is decided here.
// Only the nearest few are lit, because a level has dozens of them.

#define GLOW_KINDS 29
var float autocvar_qdc_glow = 8;      // lit at the same time (fewer is faster)
#define GLOW_SEEN 160        // pieces known in this level

float glow_model[GLOW_KINDS];
float glow_reach[GLOW_KINDS];
float glow_up[GLOW_KINDS];         // how high the light sits
float glow_flicker[GLOW_KINDS];
vector glow_color[GLOW_KINDS];
float glow_ready;

float glow_n, glow_at, glow_look;
vector glow_org[GLOW_SEEN];
float glow_kind[GLOW_SEEN];
float glow_near[GLOW_SEEN];
float glow_size[GLOW_SEEN];

void Glow_Is(float i, string mdl, float reach, float up, float flicker, vector c)
{
	glow_model[i] = getmodelindex(strcat("progs/qdc_", mdl, ".mdl"));
	glow_reach[i] = reach;
	glow_up[i] = up;
	glow_flicker[i] = flicker;
	glow_color[i] = c;
}

void Glow_Setup()
{
	glow_ready = TRUE;
	Glow_Is(0, "worklamp", 250, 60, 0, '1 0.95 0.8');
	Glow_Is(1, "candles", 210, 62, 1, '1 0.62 0.28');
	Glow_Is(2, "altar", 210, 52, 1, '1 0.45 0.22');
	Glow_Is(3, "crystal", 220, 40, 0.4, '0.6 0.3 1');
	Glow_Is(4, "sigil", 190, 26, 0.5, '0.9 0.28 0.1');
	Glow_Is(5, "servers", 130, 44, 0, '0.3 0.5 0.8');
	Glow_Is(6, "idol", 130, 44, 0.4, '0.8 0.4 0.15');
	Glow_Is(7, "statue", 110, 70, 0, '0.25 0.5 0.7');
	Glow_Is(8, "heart", 150, 34, 0, '0.9 0.15 0.1');
	Glow_Is(9, "reactor", 330, 56, 0.6, '0.4 1 0.35');
	Glow_Is(10, "slab", 170, 66, 0.3, '1 0.92 0.75');
	Glow_Is(11, "watcher", 130, 60, 0.3, '0.6 0.35 1');
	Glow_Is(12, "monolith", 150, 50, 0.6, '0.55 0.25 1');
	Glow_Is(13, "lonedoor", 140, 12, 0.2, '0.85 0.8 1');
	Glow_Is(14, "orrery", 260, 60, 0.3, '0.65 0.4 1');
	Glow_Is(15, "obelisk", 170, 34, 0.4, '0.6 0.3 1');
	Glow_Is(16, "roast", 300, 22, 1, '1 0.5 0.16');
	Glow_Is(17, "cauldron", 260, 16, 1, '1 0.46 0.14');
	Glow_Is(18, "feast", 230, 52, 1, '1 0.6 0.26');
	Glow_Is(19, "totem", 180, 30, 1, '1 0.42 0.18');
	Glow_Is(20, "kneeler", 130, 34, 1, '1 0.6 0.28');
	for (float i = 1; i <= 3; i++)          // what fell from the sky
		Glow_Is(21 + i, strcat("meteor", ftos(i)), 330, 58, 0, '1 0.36 0.2');
	Glow_Is(25, "firebowl", 340, 66, 1, '1 0.58 0.22');
	Glow_Is(26, "campfire", 200, 22, 0.6, '1 0.42 0.14');
	Glow_Is(27, "beacon", 190, 86, 0.9, '1 0.16 0.08');
	Glow_Is(28, "eggs", 200, 26, 0.5, '1 0.48 0.14');
	Glow_Is(21, "sconce", 290, 20, 1, '1 0.56 0.22');
}

void Fire_Is(float i, float m);       // fire.qc
void Fire_Found();
// Look through what the server has told us about, a little every frame.
void Glow_Look()
{
	float last = getentity(0, GE_MAXENTS), i, k, stop = glow_look + 400;
	for (i = glow_look; i < stop; i++)
	{
		if (i >= last)
		{
			glow_n = glow_at;
			Fire_Found();
			glow_at = 0;
			glow_look = 1;
			return;
		}
		if (!(float)getentity(i, GE_ACTIVE))
			continue;
		float m = getentity(i, GE_MODELINDEX);
		Fire_Is(i, m);
		for (k = 0; k < GLOW_KINDS; k++)
			if (m == glow_model[k] && glow_at < GLOW_SEEN && !(k == 21 && (float)getentity(i, GE_FRAME)))      // (those were lit when the map was made)
			{
				glow_org[glow_at] = (vector)getentity(i, GE_ORIGIN) + [0, 0, glow_up[k]];
				glow_size[glow_at] = 1;
				if (k == 21)          // away from its wall, or that would get no light
				{
					glow_size[glow_at] = (float)getentity(i, GE_SCALE) / 1.6;
					makevectors((vector)getentity(i, GE_ANGLES));
					glow_org[glow_at] += v_forward * 34;
				}
				glow_kind[glow_at] = k;
				glow_at++;
			}
	}
	glow_look = i;
}

void Glow_Draw()
{
	float i, k, n, best;
	if (!glow_ready)
		Glow_Setup();
	Glow_Look();
	for (i = 0; i < glow_n; i++)
	{
		vector d = glow_org[i] - player_org;
		d_z = 0;
		glow_near[i] = vlen(d);
	}
	for (n = 0; n < autocvar_qdc_glow; n++)
	{
		best = -1;
		for (i = 0; i < glow_n; i++)
			if (glow_near[i] < 900 && (best < 0 || glow_near[i] < glow_near[best]))
				best = i;
		if (best < 0)
			return;
		k = glow_kind[best];
		float s = 1;
		vector lamp = glow_org[best];
		float gl_phase = (lamp_x + lamp_y) % 6.28;      // each at its own time, whatever its place in the list
		if (glow_flicker[k])
			s += glow_flicker[k] * (0.045 * sin(time * 5.1 + gl_phase) + 0.03 * sin(time * 8.7 + gl_phase * 2));
		else if (k == 8)
			s = 0.75 + 0.5 * pow(max(0, sin(time * 6.3)), 3);       // the heart
		else if (k > 21)
			s = 0.8 + 0.3 * sin(time * 1.9 + gl_phase);             // breathing
		// Fade in from far away, so that none of them pops
		s *= bound(0, (900 - glow_near[best]) / 200, 1);
		vector shine = glow_color[k] * s * ((k == 21) ? 1.1 : 1.5);
		if (Place_North(getstatf(STAT_QDC_LEVEL)))
			shine = shine * 0.5;                 // snow is bright enough by itself
		if (!Shadow_Lamp(glow_org[best], glow_reach[k] * glow_size[best] * (0.8 + 0.2 * s), shine))
			dynamiclight_add(glow_org[best], glow_reach[k] * glow_size[best] * (0.8 + 0.2 * s), shine);
		glow_near[best] = 9999;
	}
}
