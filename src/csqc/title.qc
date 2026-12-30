// title.qc
// The title screen: a map of its own (qdc_title, from tools/porch.py) that nobody
// walks about in. Old Charcoal Joss rocks on his porch over the black water behind
// Marrowby, a soldier sits on the step sharpening an axe, and the camera lies out on
// the water like a boat. The people, trees and pictures come from tools/make_title.py
// and tools/make_logo.py, the sounds from tools/make_sounds.py.
//
// Quake's sense of a map stays: the server runs it with everybody frozen
// (src/ssqc/title.qc), so starting a game from here is only a change of level, and
// friends who have joined already come along.

#define TI_JOSS '-44 46 72'         // the soles of his boots are 24 below
#define TI_SOLDIER '62 2 58'
#define TI_LAMP '4 34 65'

#define TI_FLIES 34
#define TI_TREES 11
vector ti_tree[TI_TREES] = {'520 390 0', '-420 330 0', '905 470 0', '112 640 0', '860 330 0', '-640 120 0', '-130 760 0', '980 720 0', '150 900 0', '-560 700 0', '740 260 0'};
vector ti_treeis[TI_TREES] = {'1 1 40', '2 1.05 200', '2 1.1 130', '1 1.15 280', '1 1.2 10', '1 1.1 90', '2 1.0 330', '2 1.25 60', '1 1.3 170', '2 1.1 250', '1 0.8 300'};     // which, how big, turned how far

entity ti_ent, ti_dragon;
vector ti_fires[2];
float ti_firesat[2];
void Title_Thing(string mdl, vector o, float yaw, float sc, float t, float n, vector tint)
{
	entity e = ti_ent;
	if (!e)
		e = ti_ent = spawn();
	setmodel(e, mdl);
	e.origin = o;
	e.angles = [0, yaw, 0];
	e.scale = sc;
	// t: how far through its movement, 0 to 1; n: how many frames that has
	float f = (t - floor(t)) * n;
	e.frame = floor(f) % n;
	e.frame2 = (e.frame + 1) % n;
	e.lerpfrac = f - floor(f);
	e.colormod = tint;
	addentity(e);
}

void Title_Quad(string sh, vector a, vector b, vector c, vector d, vector rgb, float alpha)
{
	R_BeginPolygon(sh, 0);
	R_PolygonVertex(a, '0 1 0', rgb, alpha);
	R_PolygonVertex(b, '0 0 0', rgb, alpha);
	R_PolygonVertex(c, '1 0 0', rgb, alpha);
	R_PolygonVertex(d, '1 1 0', rgb, alpha);
	R_EndPolygon();
}

// A light with no edges, always turned to the camera
void Title_Halo(vector o, float size, vector rgb, float alpha)
{
	vector r = v_right * size, u = v_up * size;
	Title_Quad("qdc_halo", o - r - u, o - r + u, o + r + u, o + r - u, rgb, alpha);
}

void Title_Mist(float z, float a, float k)
{
	float t = cltime, i, x, y;
	for (i = 0; i < 24; i++)
	{
		x = (i % 6) * 340 - 1000;
		y = floor(i / 6) * 260 - 60;
		vector sc = [t * 0.006 * (1 + k) + k * 0.3, t * 0.002 - k * 0.6, 0];
		float a0 = a * bound(0.12, (y + 60) / 420, 1), a1 = a * bound(0.12, (y + 320) / 420, 1);
		if (i >= 18)
			a1 = 0;                                                  // no hard edge at the far end
		R_BeginPolygon("qdc_mist", 0);
		R_PolygonVertex([x, y, z], [x / 700, y / 420, 0] + sc, '0.22 0.33 0.38', a0);
		R_PolygonVertex([x, y + 260, z], [x / 700, (y + 260) / 420, 0] + sc, '0.22 0.33 0.38', a1);
		R_PolygonVertex([x + 340, y + 260, z], [(x + 340) / 700, (y + 260) / 420, 0] + sc, '0.22 0.33 0.38', a1);
		R_PolygonVertex([x + 340, y, z], [(x + 340) / 700, y / 420, 0] + sc, '0.22 0.33 0.38', a0);
		R_EndPolygon();
	}
}

// ---------------------------------------------------------------------------

// What moves and what can be heard. Everything the two of them do comes round on the
// clock (the chair in 4.2 seconds, the axe in 12), so their sounds hang on that too;
// the rest happens when it likes.

#define TI_ROCK 4.2
#define TI_HONE 12
#define TI_MOON '576 1400 218'

string ti_plops[3] = {"title/plop1.ogg", "title/plop2.ogg", "title/plop3.ogg"};
vector ti_rings[3];             // where on the water, and in z when
float ti_ring;
float ti_bed, ti_beds;          // the night itself, one stretch laid over the end of the last
float ti_strokes, ti_rocks;
float ti_frogs, ti_owls, ti_fish, ti_eyes, ti_bats, ti_over_moon;     // when each comes next
vector ti_lairs[6] = {'292 300 10', '430 370 12', '210 500 14', '520 470 12', '395 300 8', '262 420 16'};
vector ti_eyesat;
float ti_eyesfor;
vector ti_swim, ti_swimto;      // something under the surface, going from one to the other
float ti_swims;
float ti_way;                   // which way the dragon goes this time
#define TI_FALLS 2
float ti_fall[TI_FALLS];        // when each of these comes down
vector ti_fallto[TI_FALLS];     // and where, on the edge of the world
float ti_felt[TI_FALLS];        // it has been heard
float ti_gone;                  // when something was chosen
float ti_hush;                  // it has been heard, this time
float ti_loud;                  // how far the music has come up

void Title_Why();
void Title_Init()
{
	float i;
	registercvar("qdc_why", "");
	registercvar("qdc_paste", "");
	Title_Why();
	registercvar("qdc_ring0", "0 0 0");
	registercvar("qdc_ring1", "0 0 0");
	registercvar("qdc_ring2", "0 0 0");
	for (i = 1; i <= 3; i++)
	{
		precache_sound(sprintf("title/plop%d.ogg", i));
		precache_sound(sprintf("title/hone%d.ogg", i));
		precache_sound(sprintf("title/frog%d.ogg", i));
	}
	precache_sound("title/rock1.ogg");
	precache_sound("title/rock2.ogg");
	precache_sound("title/owl.ogg");
	precache_sound("title/night.ogg");
	precache_sound("qdc/roar.ogg");
	precache_sound("qdc/wing.ogg");
	precache_sound("ambience/thunder1.wav");
	precache_model("progs/qdc_dragon.mdl");
}

void Title_Ring(vector o, float what)
{
	ti_rings[ti_ring] = [o_x, o_y, cltime];
	ti_ring = (ti_ring + 1) % 3;
	if (what)
		pointsound([o_x, o_y, 0], ti_plops[what - 1], 0.35 + 0.15 * what, 0.8);
}

// One corner of the picture of wings: which beat, which of the two that fly
void Title_Wing(vector o, vector size, float beat, float which, float back, float alpha)
{
	float u = (floor(beat) % 4) / 4, u1 = u + 0.25, v = which / 2;
	if (back)
	{
		u = u1;
		u1 -= 0.25;
	}
	R_BeginPolygon("qdc_wings", 0);
	R_PolygonVertex(o + [-size_x, 0, -size_z], [u, v + 0.5, 0], '0.012 0.018 0.03', alpha);
	R_PolygonVertex(o + [-size_x, 0, size_z], [u, v, 0], '0.012 0.018 0.03', alpha);
	R_PolygonVertex(o + [size_x, 0, size_z], [u1, v, 0], '0.012 0.018 0.03', alpha);
	R_PolygonVertex(o + [size_x, 0, -size_z], [u1, v + 0.5, 0], '0.012 0.018 0.03', alpha);
	R_EndPolygon();
}

// Something has come over from the castle country, and it is having a look round. The
// model from the game, a long way off and against the light: nothing but its shape.
vector Title_DragonAt(float way, float k)
{
	if (way == 1)                                                // round and round, over the far shore
		return [390 + 150 * cos(k * 0.36 + 0.3), 1150 + 150 * sin(k * 0.36 + 0.3), 160 + 24 * sin(k * 0.31)];
	if (way == 2)                                                // from behind the house, up and to the right
		return [120 + k * 58, 1180 - k * 14, 118 + k * 7];
	return TI_MOON + [(5.5 - k) * 74 - 60, -260, -52 + 10 * sin(k * 0.7) + (k - 6.5) * 3];      // across the moon
}

void Title_Dragon()
{
	float k = ti_bed ? cltime - ti_over_moon : 0;
	if (k <= 0 || k > 17)
		return;
	vector o = Title_DragonAt(ti_way, k), to = Title_DragonAt(ti_way, k + 0.1) - o;
	entity e = ti_dragon;
	if (!e)
		e = ti_dragon = spawn();
	setmodel(e, "progs/qdc_dragon.mdl");
	e.origin = o;
	e.scale = 0.5;
	// it beats a while, and then it sails
	float beat = cltime * 9 * ((k % 5.4 > 3.9) ? 0 : 1) + ((k % 5.4 > 3.9) ? 4 : 0);
	e.frame = 56 + floor(beat % 12);
	e.frame2 = 56 + floor((beat + 1) % 12);
	e.lerpfrac = beat - floor(beat);
	vector a = vectoangles(to);
	e.angles = [0, a_y, (ti_way == 1) ? -24 : 7 * sin(k * 0.8)];
	e.colormod = '0.02 0.03 0.05';
	e.abslight = 0.03;
	e.drawflags = 7;
	addentity(e);
}

// The stars that fall: a line across the sky, and then a flash behind the trees
vector Title_FallAt(float i)
{
	return [i ? 430 + random() * 260 : 330 + random() * 160, 1300, 34 + random() * 22];
}

#define TI_FALLTIME 1.7
void Title_Falls()
{
	float i, k, a, j;
	vector to, o, back;
	if (!ti_bed)
		return;
	for (i = 0; i < TI_FALLS; i++)
	{
		k = cltime - ti_fall[i];
		if (k <= 0)
			continue;
		to = ti_fallto[i];
		back = normalize([(i ? -0.62 : 0.7), 0, 1]);                 // where it came from
		if (k < TI_FALLTIME)
		{
			o = to + back * 560 * (1 - k / TI_FALLTIME);
			a = min(1, k * 2);
			for (j = 0; j < 34; j++)                                 // its tail, thinner and redder
				Title_Halo(o + back * j * (3 + j * 0.05), 13 - j * 0.3, [1, 0.62 - j * 0.014, 0.3 - j * 0.008], a * (0.42 - j * 0.012));
			Title_Halo(o, 7, '1 0.95 0.8', a);
			Title_Halo(o, 42, '1 0.5 0.18', a * 0.55);
			continue;
		}
		k -= TI_FALLTIME;
		if (!ti_felt[i])
		{
			ti_felt[i] = 1;
			ti_fires[i] = to;
			ti_firesat[i] = cltime;
		}
		if (ti_felt[i] == 1 && k > 1.1)                              // it is that far away
		{
			ti_felt[i] = 2;
			localsound("ambience/thunder1.wav", CHAN_AUTO, 0.26);
		}
		if (k > 3)
		{
			ti_fall[i] = cltime + 9 + random() * 20;
			ti_fallto[i] = Title_FallAt(i);
			ti_felt[i] = 0;
		}
	}
	// where they came down it goes on burning for a while
	for (i = 0; i < TI_FALLS; i++)
	{
		k = cltime - ti_firesat[i];
		if (!ti_firesat[i] || k > 14)
			continue;
		to = ti_fires[i];
		a = pow(max(0, 1 - k / 0.9), 2);                             // the flash
		if (k > 0.12 && k < 0.2)
			a = a * 0.45;
		if (a > 0)
		{
			Title_Halo(to + '0 0 70', 520, '0.8 0.36 0.16', a * 0.28);
			Title_Halo(to + '0 0 34', 220, '0.6 0.2 0.08', a * 0.5);
			Title_Halo(to + '0 0 26', 90, '0.6 0.2 0.08', a * 0.8);
			Title_Halo(to + '0 0 26', 52, '0.55 0.5 0.45', a);
			dynamiclight_add([to_x * 0.5, 480, 330], 1100, '1.5 1.0 0.62' * a);
			dynamiclight_add([to_x * 0.3 + 60, -200, 260], 620, '0.75 0.5 0.32' * a);
		}
		a = (1 - k / 14) * (0.8 + 0.2 * sin(cltime * 9 + i));
		Title_Halo(to - '0 0 8', 74, '1 0.4 0.1', a * 0.5);
		Title_Halo(to + [0, 0, 30 + k * 4], 60 + k * 5, '0.34 0.22 0.16', a * 0.24);
	}
}

void Title_Life()
{
	float t = cltime, i, k, a;
	vector o;
	if (!ti_bed)
	{
		localcmd("music qdc_title\n");
		ti_frogs = t + 5;
		ti_fish = t + 9;
		ti_owls = t + 21;
		ti_eyes = t + 14;
		ti_bats = t + 17;
		ti_swims = t + 34;
		ti_over_moon = t + 7;
		ti_fall[0] = t + 10.3;
		ti_fall[1] = t + 19;
		for (i = 0; i < TI_FALLS; i++)
			ti_fallto[i] = Title_FallAt(i);
		ti_strokes = floor(t / 1.5);
		ti_rocks = floor(t / TI_ROCK * 2);
	}
	ti_loud = ti_gone ? 1 - bound(0, (t - ti_gone) / 0.8, 1) : bound(0, ti_loud + frametime / 3, 1);
	if (fabs(cvar("musicvolume") - autocvar_qdc_music * ti_loud) > 0.004)
		cvar_set("musicvolume", ftos(autocvar_qdc_music * ti_loud));
	if (t >= ti_bed)
	{
		ti_bed = t + 24;                                        // 26 long, two of them fading
		ti_beds++;
		localsound("title/night.ogg", 5 + ti_beds % 2, 0.42);
	}

	// The chair
	k = floor(t / TI_ROCK * 2);
	if (k != ti_rocks)
	{
		ti_rocks = k;
		pointsound('-44 46 50', (k % 2) ? "title/rock2.ogg" : "title/rock1.ogg", 0.22 + 0.1 * random(), 0.8);
	}
	// The axe: six strokes, then he looks at it
	k = floor(t / 1.5);
	if (k != ti_strokes)
	{
		ti_strokes = k;
		if (k % 8 < 6)
			pointsound(TI_SOLDIER, sprintf("title/hone%d.ogg", 1 + floor(random() * 2.99)), 0.30 + 0.12 * random(), 0.8);
	}
	if (k % 8 < 6)
	{
		a = (t % 1.5) / 0.82;                                    // how far along the edge the stone is
		makevectors('0 236 0');
		for (i = 0; i < 9; i++)
		{
			float h1 = (i * 0.61803 + k * 0.37) % 1, h2 = (i * 0.75488 + k * 0.71) % 1, born = 0.12 + h1 * 0.75, age = (a - born) * 0.82;
			if (age < 0 || age > 0.16 + h2 * 0.25)
				continue;
			o = TI_SOLDIER + v_forward * 18.5 + v_right * (9.6 + 10.6 * born) + '0 0 -3.5';
			o += v_right * age * (30 + 50 * h2) + v_forward * age * (50 * h1 - 5) + [0, 0, 26 * h1 * age - 150 * age * age];
			makevectors(getproperty(VF_ANGLES));
			Title_Halo(o, 0.5, '1 0.85 0.5', 1);
			Title_Halo(o, 2.6, '1 0.45 0.12', 0.5);
			makevectors('0 236 0');
		}
		makevectors(getproperty(VF_ANGLES));
	}
	// Smoke from the pipe, and moths at the lantern
	a = sin(t / TI_ROCK * 6.28318);
	for (i = 0; i < 9; i++)
	{
		k = (t * 0.16 + i / 9) % 1;
		o = [-37 + a * 3 * (1 - k) + 6 * sin(t * 0.5 + i * 1.7) * k + 9 * k, 38 - 4 * k, 91 + 44 * k - 6 * k * k];
		Title_Halo(o, 2 + 13 * k, '0.42 0.46 0.5', 0.28 * (1 - k) * min(1, k * 8));
	}
	for (i = 0; i < 3; i++)
	{
		o = TI_LAMP + [(9 + 4 * i) * sin(t * (2.1 + i * 0.7) + i), 8 * sin(t * (2.9 + i * 0.4) + i * 2), 9 + 7 * sin(t * (3.7 - i * 0.6))];
		Title_Halo(o, 0.8, '1 0.8 0.5', 0.9);
	}

	// In the water
	if (t > ti_fish)
	{
		ti_fish = t + 7 + random() * 14;
		Title_Ring([150 + random() * 170, random() * 300 - 40, 0], 1 + (random() < 0.4));
	}
	if (t > ti_swims)
	{
		if (!ti_swim)
		{
			ti_swim = [440, 40 + random() * 160, 0];
			ti_swimto = [130 + random() * 50, -90 - random() * 90, 0];
			ti_eyesfor = 5;
		}
		k = --ti_eyesfor;
		Title_Ring(ti_swim + (ti_swimto - ti_swim) * (1 - k / 4), k ? 0 : 3);
		ti_swims = t + 1.6;
		if (k <= 0)
		{
			ti_swim = '0 0 0';
			ti_swims = t + 50 + random() * 50;
			ti_frogs = max(ti_frogs, t + 7);                      // and nobody says anything for a while
		}
	}
	for (i = 0; i < 3; i++)
	{
		o = ti_rings[i];
		cvar_set(sprintf("qdc_ring%d", i), sprintf("%.1f %.1f %.2f", o_x, o_y, o_z ? min(9, t - o_z) : 0));
	}

	// In the trees
	if (t > ti_frogs)
	{
		ti_frogs = t + 4 + random() * 9;
		pointsound([random() * 900 - 300, 100 + random() * 500, 0], sprintf("title/frog%d.ogg", 1 + floor(random() * 2.99)), 0.25 + 0.3 * random(), 0.7);
	}
	if (t > ti_owls)
	{
		ti_owls = t + 38 + random() * 50;
		pointsound('700 500 120', "title/owl.ogg", 0.5, 0.5);
	}
	if (t > ti_eyes)
	{
		if (t > ti_eyes + 7)
		{
			ti_eyes = t + 14 + random() * 26;
			ti_eyesat = '0 0 0';
		}
		else
		{
			if (!ti_eyesat)
				ti_eyesat = ti_lairs[floor(random() * 5.99)] + [random() * 30 - 15, random() * 30 - 15, random() * 8];
			k = t - ti_eyes;
			a = min(1, k) * min(1, 7 - k) * ((k % 2.6 > 2.45) ? 0 : 1);        // they blink
			makevectors(getproperty(VF_ANGLES));
			for (i = -1; i <= 1; i += 2)
			{
				o = ti_eyesat + v_right * i * 2.6;
				Title_Halo(o, 2, '1 0.7 0.2', a);
				Title_Halo(o, 9, '0.9 0.3 0.05', a * 0.5);
			}
		}
	}

	// And over it all
	k = t - ti_bats;
	if (k > 11)
		ti_bats = t + 9 + random() * 25;
	else if (k > 0)
		for (i = 0; i < 6; i++)
		{
			a = k - i * 0.35 - (i % 3) * 0.2;
			o = [980 - a * 105 + 26 * sin(a * 2.1 + i * 2), 1180 + i * 12, 226 + 34 * sin(a * 0.9 + i) + 16 * sin(a * 3.3 + i * 1.3)];
			Title_Wing(o, '15 0 15', a * 13 + i, 0, FALSE, 1);
		}
	k = t - ti_over_moon;
	if (k > 17)
	{
		ti_over_moon = t + 16 + random() * 16;
		ti_way = (ti_way + 1) % 3;
	}
	else if (k > 0)
	{
		if (k < 5 && !ti_hush)
		{
			ti_hush = TRUE;
			localsound((ti_way == 1) ? "qdc/roar.ogg" : "qdc/wing.ogg", CHAN_AUTO, (ti_way == 1) ? 0.16 : 0.22);
		}
		ti_frogs = max(ti_frogs, t + 5);
		ti_owls = max(ti_owls, t + 9);
	}
	else
		ti_hush = FALSE;
}

void Title_Scene(float w, float h)
{
	float t = cltime, i, k;
	screen_size = [w, h, 0];
	clearscene();
	// Out on the water, lifting a little, and leaning after the pointer
	vector lean = [cursor_pos_x / w - 0.5, cursor_pos_y / h - 0.5, 0];
	player_org = [0, 40, 72];
	cam_origin = [74 + 7 * sin(t * 0.11) + lean_x * 9, -352 + 6 * sin(t * 0.07), 66 + 2.2 * sin(t * 0.43) - lean_y * 4];
	vector at = [44, 60, 95];
	if (se_glide > 0)                                                   // back and up, till the landing is in front of us
	{
		k = se_glide * se_glide * (3 - 2 * se_glide);
		cam_origin = cam_origin * (1 - k) + (SE_EYE + [5 * sin(t * 0.11) + lean_x * 7, 0, 1.4 * sin(t * 0.43) - lean_y * 3]) * k;
		at = at * (1 - k) + SE_LOOK * k;
	}
	vector ang = vectoangles(at - cam_origin);
	ang_x = -ang_x;
	ang_z = 0.35 * sin(t * 0.31);
	cam_first = FALSE;
	setproperty(VF_ORIGIN, cam_origin);
	setproperty(VF_ANGLES, ang);
	Camera_Lens(37);
	setproperty(VF_MINDIST, 8);
	Camera_SendCut(0, 0);
	setproperty(VF_DRAWCROSSHAIR, FALSE);
	setproperty(VF_DRAWENGINESBAR, FALSE);
	makevectors(ang);

	// Night, painted a long way off
	Title_Quad("qdc_night", '-1400 1420 -4', '-1400 1420 796', '1400 1420 796', '1400 1420 -4', '1 1 1', 1);

	Shadow_Frame();
	float flick = 1 + 0.05 * sin(t * 7.3) + 0.04 * sin(t * 12.7 + 1) + 0.05 * sin(t * 3.1);
	if (!Shadow_Lamp(TI_LAMP + '0 -2 15', 250 * flick, '1.5 0.86 0.38' * flick))
		dynamiclight_add(TI_LAMP + '0 -2 15', 250 * flick, '1.5 0.86 0.38' * flick);
	dynamiclight_add('70 -96 92', 240, '1.05 0.86 0.68');               // and a little from the water, or the soldier is only a shape
	dynamiclight_add('330 -230 200', 520, '0.30 0.44 0.75');              // the moon, on this side of them
	Shadow_Done();

	Title_Thing("title/joss.iqm", TI_JOSS, 292, 1, t / TI_ROCK, 40, '1 1 1');
	if (ranger_ok)
	{
		Title_Thing("data/qdc_porch_l.iqm", TI_SOLDIER, 236, 1, t / TI_HONE, 180, '1 1 1');
		Title_Thing("data/qdc_porch.iqm", TI_SOLDIER, 236, 1, t / TI_HONE, 180, '1 1 1');
	}
	else
		Title_Thing("title/ranger.iqm", TI_SOLDIER, 236, 1, t / TI_HONE, 180, '1 1 1');
	Title_Thing("title/lantern.iqm", TI_LAMP, 20, 1, 0, 1, '1 1 1');
	Title_Thing("title/skiff.iqm", [186 + 2 * sin(t * 0.21), 74 + 3 * sin(t * 0.17), 1.2 + 1.1 * sin(t * 0.8)], 196 + 3 * sin(t * 0.13), 1, 0, 1, '1 1 1');
	for (i = 0; i < TI_TREES; i++)
	{
		vector q = ti_treeis[i];
		Title_Thing((q_x == 1) ? "title/cypress1.iqm" : "title/cypress2.iqm", ti_tree[i], q_z, q_y, t / 9 + i * 0.37, 48, '0.8 0.95 1.1');
	}

	Sel_Scene();
	Title_Falls();
	Title_Dragon();
	Title_Mist(7, 0.5, 0);
	Title_Mist(19, 0.4, 1);
	Title_Halo(TI_LAMP + '0 -5 7', 11 * flick, '1 0.72 0.34', 0.6);
	Title_Halo(TI_LAMP + '0 -3 9', 86 * flick, '1 0.55 0.2', 0.32);
	Title_Halo('-140 108 104', 90, '1 0.5 0.18', 0.16);

	// Fireflies: each has a round of its own, and lights up now and then on it
	for (i = 0; i < TI_FLIES; i++)
	{
		float h1 = (i * 0.61803) % 1, h2 = (i * 0.75488) % 1, h3 = (i * 0.56984) % 1;
		vector o = [h1 * 900 - 300, h2 * 520 - 120, 12 + h3 * h3 * 90];
		o += [60 * sin(t * (0.10 + h2 * 0.12) + i) + 14 * sin(t * 0.9 + i * 2), 40 * sin(t * (0.09 + h3 * 0.1) + i * 3), 12 * sin(t * (0.3 + h1 * 0.4) + i)];
		k = pow(max(0, sin(t * (0.5 + h3 * 0.5) + i * 2.3)), 4);
		if (k < 0.02 || (o_x < 90 && o_y > -10))
			continue;
		Title_Halo(o, 1.6, '0.9 1 0.45', k);
		Title_Halo(o, 11, '0.5 0.8 0.2', k * 0.4);
	}
	Title_Life();
	setproperty(VF_VIEWENTITY, 0);
	renderscene();
	makevectors(ang);
	SetListener(cam_origin, v_forward, v_right, v_up);
}

// ---------------------------------------------------------------------------

// The menu, small, in the lower right corner
#define TM_CONTINUE 1
#define TM_NEW 2
#define TM_HOST 3
#define TM_JOIN 4
#define TM_SETTINGS 5
#define TM_QUIT 6
#define TM_BACK 7
#define TM_CONNECT 8
#define TM_PLAY 9
#define TM_HERO 10
#define TM_DELETE 11
#define TM_CREATE 12
#define TM_REALLY 13
#define TM_KEEP 14
#define TM_RENAME 15
#define TM_NAMED 16
#define TM_PASTE 17
#define TM_LEAVE 18

// ti_page (select.qc): the title is 0, the heroes 3. Hosting and joining go back to the heroes.
float ti_pick, ti_over;         // the line the arrow keys are on, and the one under the pointer
float ti_many;                  // how many lines
float ti_what[10];
string ti_saved;                // where the campaign on this computer has got to
float ti_looked;
string ti_room, ti_typed, ti_said;

// We were brought back here: src/menu says why in the cvar qdc_why.
string ti_why, ti_why2;
void Title_Why()
{
	string s = cvar_string("qdc_why"), kind, whom, more;
	if (s == "")
		return;
	tokenizebyseparator(s, "|");
	kind = argv(0);
	whom = argv(1);
	more = argv(2);
	cvar_set("qdc_why", "");
	if (kind == "lost")
		ti_why = "The game you were in has ended, or the connection to it was lost";
	else
	{
		if (substring(whom, 0, 1) == "/")
			whom = substring(whom, 1, -1);
		ti_page = 2;                       // to correct it, or to try again
		ti_typed = strzone(whom);
		if (kind != "join")
			return;
		ti_why = strzone(strcat("No answer from ", whom));
		ti_why2 = "Check the name, and that your friend's game is still open. If the name is right, try their address.";
	}
	// The engine's own reason, where it says more than that it gave up
	if (more != "" && strstrofs(more, "giving up", 0) < 0 && strstrofs(more, "Unable to connect", 0) < 0 && strstrofs(more, "Server disconnected", 0) < 0)
		ti_why2 = strzone(more);
}

string Level_Title(float n);    // hud.qc
string Class_Title(float c);

// The saved campaign lies on the host's own computer, so it can be read here
void Title_Look()
{
	string all = File_All(SAVE_FILE), s;
	float n = 0;
	ti_looked = TRUE;
	while ((s = Block_Line(all, n++)) != "")
		if (substring(s, 0, 2) == "C|" && tokenizebyseparator(s, "|") > 3)
			ti_saved = strzone(strcat(Level_Title(stof(argv(1))), stof(argv(2)) ? strcat(", run ", ftos(stof(argv(2)) + 1)) : "", stof(argv(5)) ? strcat(", Nightmare ", argv(5)) : "", "    ", argv(3)));
}

string Title_Line(float k)
{
	switch (k)
	{
	case TM_CONTINUE: return "Continue";
	case TM_NEW: return ti_saved ? "New campaign" : "Begin";
	case TM_PLAY: return "Play";
	case TM_HERO: return "New hero";
	case TM_DELETE: return "Delete hero";
	case TM_RENAME: return "Rename hero";
	case TM_NAMED: return "Save name";
	case TM_CREATE: return "Create";
	case TM_REALLY: return "Yes, delete";
	case TM_KEEP: return "No, keep";
	case TM_HOST: return "Host co-op";
	case TM_JOIN: return "Join a friend";
	case TM_SETTINGS: return "Settings";
	case TM_QUIT: return "Quit";
	case TM_CONNECT: return "Join";
	case TM_PASTE: return "Paste";
	case TM_LEAVE: return "Back to the main menu";
	}
	return "Back";
}

void Title_Add(float k) { ti_what[ti_many++] = k; }
void Title_List()
{
	ti_many = 0;
	switch (ti_page)
	{
	case PG_TITLE:
		Title_Add(TM_PLAY);
		Title_Add(TM_SETTINGS);
		Title_Add(TM_QUIT);
		return;
	case PG_JOIN:
		Title_Add(TM_CONNECT);
		Title_Add(TM_PASTE);
		break;
	case PG_CREATE:
		Title_Add(TM_CREATE);
		break;
	case PG_RENAME:
		Title_Add(TM_NAMED);
		break;
	case PG_DELETE:
		Title_Add(TM_KEEP);
		Title_Add(TM_REALLY);
		return;
	case PG_HEROES:
		if (se_n)
		{
			if (ti_saved)
				Title_Add(TM_CONTINUE);
			Title_Add(TM_NEW);
			Title_Add(TM_HOST);
			Title_Add(TM_JOIN);
		}
		else
			Title_Add(TM_JOIN);             // a hero of theirs may be waiting there
		if (se_n < SE_MAKE)
			Title_Add(TM_HERO);
		if (se_n)
		{
			Title_Add(TM_RENAME);
			Title_Add(TM_DELETE);
		}
		break;
	case PG_HOST:
		if (ti_saved)
			Title_Add(TM_CONTINUE);
		Title_Add(TM_NEW);
	}
	Title_Add(TM_BACK);
}

void Title_Right(float x, float y, string s, float sz, vector rgb, float a)
{
	Text_Draw([x - Text_Width(s, FALSE, [sz, sz, 0]), y, 0], s, [sz, sz, 0], rgb, a, 0);
}

// From nothing at the left and the top to its full strength
void Title_Shade(float x0, float x1, float y0, float y1, float whole, float left, float right)
{
	R_BeginPolygon("qdc_shade", 0, 1);
	R_PolygonVertex([x0, y0, 0], '0 0 0', '0 0.01 0.02', left * whole);
	R_PolygonVertex([x1, y0, 0], '1 0 0', '0 0.01 0.02', right * whole);
	R_PolygonVertex([x1, y1, 0], '1 1 0', '0 0.01 0.02', right);
	R_PolygonVertex([x0, y1, 0], '0 1 0', '0 0.01 0.02', left);
	R_EndPolygon();
}

// Whoever is connected, by room name or by address: the first of them is the host.
// Returns how high the list is; at the bottom of it is y. (draw = FALSE only measures.)
#define TI_SEATS 4
string Title_Name(float i)
{
	string s = getplayerkeyvalue(i, "name");
	if (Name_Plain(s))
		return i ? strcat("Player ", ftos(i + 1)) : "Host";
	return s;
}

float Title_Crowd()
{
	float i, n = 0;
	for (i = 0; i < TI_SEATS; i++)
		if (getplayerkeyvalue(i, "name") != "")
			n++;
	return n;
}

float Title_Who(float right, float y, float u, float draw)
{
	float i, n = Title_Crowd(), here = getstatf(STAT_QDC_TALK), high = (n + 1) * 10 * u;
	if (!draw)
		return high;
	y -= high;
	Title_Right(right, y, sprintf("Connected: %g of %g", n, TI_SEATS), 6.6 * u, '0.8 0.78 0.7', 1);
	for (i = 0; i < TI_SEATS; i++)
	{
		string s = getplayerkeyvalue(i, "name");
		if (s == "")
			continue;
		y += 10 * u;
		float in = floor(here / pow(2, i)) % 2, fs;
		s = Title_Name(i);
		if (i == player_localnum)
			s = strcat(s, " (you)");
		else if (!in)
			s = strcat(s, ", still loading");
		else if (!i)
			s = strcat(s, " (host)");
		fs = Text_Fit(s, 7.6 * u, 150 * u);
		Title_Right(right, y, s, fs, in ? '1 0.86 0.62' : '0.6 0.6 0.58', 1);
	}
	return high;
}

// The lines of the menu themselves, and which of them the pointer is on
void Title_Lines(float right, float y, float sz, float row, float u)
{
	float i, a;
	for (i = 0; i < ti_many; i++)
	{
		string s = Title_Line(ti_what[i]);
		float wide = max(Text_Width(s, FALSE, [sz, sz, 0]), 60 * u);
		if (Inv_CursorIn([right - wide - 8 * u, y - 2 * u, 0], [wide + 16 * u, row, 0]))
		{
			ti_over = i;
			ti_pick = i;
		}
		a = (i == ti_pick);
		Title_Right(right, y, s, sz, a ? '1 0.78 0.36' : '0.84 0.82 0.76', 1);
		if (a)
			drawfill([right + 5 * u, y + 1 * u, 0], [2 * u, 10 * u, 0], '1 0.5 0.16', 0.7 + 0.3 * sin(cltime * 4), 0);
		y += row;
	}
}

void Title_Menu(float w, float h, float u)
{
	if (!ti_looked)
		Title_Look();
	Title_List();
	float sz = 9 * u, row = 14.5 * u, right = w - 22 * u;
	float top = h - 20 * u - ti_many * row, y = top;
	ti_over = -1;
	if (set_open)
		return;
	if (player_localnum > 0)
	{
		if (ti_page == PG_TITLE && se_n)
			ti_page = PG_HEROES;             // time to think again about whom to take
		// They may have had enough of it. No line is picked until the pointer is on it:
		// somebody who presses Enter out of impatience means to begin, not to leave.
		ti_many = 0;
		Title_Add(TM_LEAVE);
		ti_pick = -1;
		y = h - 20 * u - row;
		Title_Who(right, y - 28 * u, u, TRUE);
		Title_Right(right, y - 18 * u, "Waiting for your host to begin", sz, '1 0.82 0.55', 0.7 + 0.3 * sin(cltime * 2));
		Title_Lines(right, y, sz, row, u);
		return;
	}
	// Who is here: while hosting, and also when somebody came in by address without that
	float over = 0, crowd = (ti_page == PG_HOST || ((!ti_page || ti_page == PG_HEROES) && Title_Crowd() > 1));
	if (crowd)
		over = Title_Who(right, 0, u, FALSE);
	top -= over;
	// A shade under it, for the sake of the letters
	Title_Shade(w - 200 * u, w - 60 * u, top - 60 * u, top + 24 * u, 0, 0, 0.5);
	Title_Shade(w - 60 * u, w, top - 60 * u, top + 24 * u, 0, 0.5, 0.5);
	Title_Shade(w - 200 * u, w - 60 * u, top + 24 * u, h, 1, 0, 0.5);
	Title_Shade(w - 60 * u, w, top + 24 * u, h, 1, 0.5, 0.5);
	top += over;
	if (crowd)
		Title_Who(right, top - ((ti_page == 1) ? 42 : 8) * u, u, TRUE);
	if (ti_page == 1)
	{
		Title_Right(right, top - 33 * u, strcat("Room name: ", ti_room), 9 * u, '1 0.82 0.45', 1);
		Title_Right(right, top - 20 * u, "Copied. Send it to your friends, then begin.", 6.6 * u, '0.8 0.78 0.7', 1);
	}
	if (ti_page == 2)
	{
		Title_Right(right, top - 45 * u, "Room name, or address (Ctrl+V to paste)", 6.6 * u, '0.8 0.78 0.7', 1);
		vector bp = [right - 128 * u, top - 34 * u, 0], bs = [128 * u, 18 * u, 0];
		drawfill(bp - [u, u, 0], bs + [2 * u, 2 * u, 0], '0.55 0.33 0.16', 0.9, 0);
		drawfill(bp, bs, '0.03 0.03 0.04', 0.95, 0);
		string t = strcat(ti_typed, (floor(cltime * 2) % 2) ? "_" : " ");
		float fs = Text_Fit(t, 8.4 * u, 120 * u);
		Text_Draw(bp + [5 * u, 4.5 * u, 0], t, [fs, fs, 0], '1 0.95 0.82', 1, 0);
	}
	if (ti_what[0] == TM_CONTINUE && ti_page == PG_HEROES && !crowd)
	{
		Title_Right(right, top - 11 * u, ti_saved, 6.2 * u, '0.75 0.76 0.74', 1);
	}
	Title_Lines(right, y, sz, row, u);
	if (ti_why && !ti_gone)
	{
		float wy = top - over - ((ti_page == 2) ? 82 : ((ti_page == 1) ? 66 : 32)) * u, ws = Text_Fit(ti_why2, 6.6 * u, w - 40 * u);
		Title_Right(right, wy, ti_why, 8 * u, '1 0.6 0.35', 1);
		if (ti_why2)
			Title_Right(right, wy + 11 * u, ti_why2, ws, '0.88 0.84 0.76', 1);
	}
	if (ti_said)
		Title_Right(right, h - 13 * u, ti_said, 6 * u, '1 0.6 0.4', 1);
}

void Title_Do(float k)
{
	if (ti_gone)
		return;
	localsound("misc/menu2.wav");
	ti_said = __NULL__;
	ti_why = ti_why2 = __NULL__;
	if (k == TM_CONTINUE || k == TM_NEW || k == TM_CONNECT)
		Sel_Commit();
	if (k == TM_CONTINUE || k == TM_NEW)
		cvar_set("qdc_newgame", (k == TM_NEW) ? "1" : "0");
	switch (k)
	{
	case TM_CONTINUE:
	case TM_NEW:
		ti_gone = cltime;
		return;
	case TM_PLAY:
		Sel_Read();
		ti_page = PG_HEROES;
		ti_pick = 0;
		return;
	case TM_HERO:
		Sel_New();
		ti_page = PG_CREATE;
		ti_pick = 0;
		return;
	case TM_CREATE:
		if (Sel_Create())
		{
			ti_page = PG_HEROES;
			ti_pick = 0;
		}
		else
			ti_said = "Give them a name first";
		return;
	case TM_RENAME:
		se_typed = strzone(se_name[se_pick]);
		ti_page = PG_RENAME;
		ti_pick = 0;
		return;
	case TM_NAMED:
		if (Sel_Rename())
		{
			ti_page = PG_HEROES;
			ti_pick = 0;
		}
		else
			ti_said = (se_typed == "") ? "Give them a name first" : "It could not be saved";
		return;
	case TM_DELETE:
		ti_page = PG_DELETE;
		ti_pick = 0;
		return;
	case TM_REALLY:
		Sel_Delete();
		ti_page = PG_HEROES;
		ti_pick = 0;
		return;
	case TM_KEEP:
		ti_page = PG_HEROES;
		ti_pick = 0;
		return;
	case TM_HOST:
		if (!ti_room && substring(cvar_string("sv_public"), 0, 1) == "/" && strlen(cvar_string("sv_public")) > 1)
			ti_room = strzone(substring(cvar_string("sv_public"), 1, -1));      // Host co-op.bat has one
		if (!ti_room)
			ti_room = strzone(sprintf("qdc%d%d", 1000 + floor(random() * 8999), 1000 + floor(random() * 8999)));
		localcmd(strcat("sv_public /", ti_room, "\n"));
		clipboard_set(0, ti_room);
		ti_page = 1;
		ti_pick = 0;
		return;
	case TM_JOIN:
		ti_page = 2;
		ti_pick = 0;
		if (!ti_typed)
			ti_typed = "";
		return;
	case TM_CONNECT:
		if (ti_typed == "")
			return;
		// An address has a dot or a colon in it. Anything else is a room name, and
		// they all begin the same way, so the number is enough.
		if (ti_typed == ftos(stof(ti_typed)) || (strlen(ti_typed) > 5 && str2chr(ti_typed, 0) <= '9' && str2chr(ti_typed, 0) >= '0' && strstrofs(ti_typed, ".", 0) < 0 && strstrofs(ti_typed, ":", 0) < 0))
			ti_typed = strzone(strcat("qdc", ti_typed));
		localcmd(strcat("connect ", (strstrofs(ti_typed, ".", 0) < 0 && strstrofs(ti_typed, ":", 0) < 0 && substring(ti_typed, 0, 1) != "/") ? "/" : "", ti_typed, "\n"));
		return;
	case TM_PASTE:
		ti_said = "Nothing to paste. Copy the room name or address first.";     // till it comes
		localcmd("menu_cmd qdc_paste\n");
		return;
	case TM_LEAVE:
		localcmd("menu_cmd qdc_leave\n");          // the host is told by the engine
		return;
	case TM_SETTINGS:
		set_open = TRUE;
		return;
	case TM_QUIT:
		localcmd("quit force\n");
		return;
	case TM_BACK:
		if (ti_page == PG_HOST)
			localcmd("sv_public 0\n");
		ti_pick = 0;
		ti_page = (ti_page == PG_HEROES) ? PG_TITLE : PG_HEROES;
	}
}

float Title_Digit(string s)
{
	float i;
	for (i = 0; i < strlen(s); i++)
		if (str2chr(s, i) >= '0' && str2chr(s, i) <= '9')
			return TRUE;
	return FALSE;
}

void Title_Type(string s)
{
	float i, c;
	string t = ti_typed;
	for (i = 0; i < strlen(s); i++)
	{
		c = str2chr(s, i);
		if ((c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '.' || c == ':' || c == '/' || c == '-' || c == '_' || c == '[' || c == ']')
			if (strlen(t) < 60)
				t = strcat(t, chr2str(c));
	}
	ti_typed = strzone(t);
}

// What was on the clipboard (from src/menu, which has made spaces of everything odd). People
// copy whole messages, so look for the word in it that is an address, or else a room name.
// It takes the place of what was there: that is mostly the one that didn't work.
void Title_Pasted()
{
	string s = cvar_string("qdc_paste"), was = ti_typed, t, best = "";
	float i, n, good, most = 0;
	cvar_set("qdc_paste", "");
	if (ti_page != PG_JOIN)
		return;
	n = tokenizebyseparator(s, " ");
	for (i = 0; i < n; i++)
	{
		ti_typed = "";
		Title_Type(argv(i));
		t = ti_typed;
		while (t != "" && strstrofs(".:-_", substring(t, -1, 1), 0) >= 0)
			t = substring(t, 0, strlen(t) - 1);
		if (t == "")
			continue;
		if (Title_Digit(t))
			good = (substring(t, 0, 3) == "qdc") ? 5 : ((strstrofs(t, ".", 0) >= 0) ? 4 : ((strstrofs(t, ":", 0) >= 0) ? 3 : 2));
		else
			good = (strstrofs(t, ".", 0) >= 0) ? 3 : 1;
		if (good > most)
		{
			most = good;
			best = t;
		}
	}
	ti_typed = (best == "") ? was : strzone(best);
	if (best != "")
	{
		ti_said = __NULL__;
		ti_pick = 0;                    // Enter joins
	}
}

// Keys and clicks. (Moving the pointer is as everywhere: input.qc.)
float Title_Key(float k, float c)
{
	if (k == K_LCTRL || k == K_RCTRL)
		ti_ctrl = TRUE;
	if (set_open)
	{
		if (k == K_MOUSE1 || k == K_MOUSE2)
		{
			if (key_wait && k != K_MOUSE1 && Set_Key(k))
				return TRUE;
			return Set_Click((k == K_MOUSE1) ? 1 : 2);
		}
		if (Set_Key(k))
			return TRUE;
		if (k == K_ESCAPE || Key_Act(k) == ACT_SETTINGS)
		{
			set_open = FALSE;
			Set_Save();
			return TRUE;
		}
		return FALSE;
	}
	if (k == K_MOUSE1)
	{
		if (ti_over >= 0)
			Title_Do(ti_what[ti_over]);
		else
			Sel_Click();
		return TRUE;
	}
	if (player_localnum > 0)
	{
		if (k == K_ESCAPE)
			Title_Do(TM_LEAVE);
		return Sel_Key(k, c) || k == K_ESCAPE;
	}
	if (k == K_ESCAPE)
	{
		if (ti_page)
			Title_Do((ti_page == PG_DELETE) ? TM_KEEP : TM_BACK);
		return TRUE;                    // Quake's own menu has nothing to add here
	}
	if (k == K_UPARROW || k == K_DOWNARROW)
	{
		ti_pick = (ti_pick + ((k == K_UPARROW) ? ti_many - 1 : 1)) % max(1, ti_many);
		localsound("misc/menu1.wav");
		return TRUE;
	}
	if (k == K_ENTER || k == K_KP_ENTER)
	{
		if (ti_pick < ti_many)
			Title_Do(ti_what[ti_pick]);
		return TRUE;
	}
	if (Sel_Key(k, c))
		return TRUE;
	if (ti_ctrl && (k == 'c' || k == 'x') && (ti_page == PG_JOIN || ti_page == PG_HOST))
	{
		string s = (ti_page == PG_HOST) ? ti_room : ti_typed;
		if (s != "")
			clipboard_set(0, s);
		if (k == 'x' && ti_page == PG_JOIN)
			ti_typed = "";
		return TRUE;
	}
	if (ti_page == 2)
	{
		if ((ti_ctrl && k == 'v') || k == K_INS)
		{
			Title_Do(TM_PASTE);
			return TRUE;
		}
		if (k == K_BACKSPACE)
			ti_typed = strzone(substring(ti_typed, 0, max(0, strlen(ti_typed) - 1)));
		else if (c >= 32 && c < 127)
			Title_Type(chr2str(c));
		else
			return FALSE;
		return TRUE;
	}
	return FALSE;
}

// Quake's own Q. The quad damage has its shape, so whoever has the original game has it
// as a model in their own files. It is read from there, laid flat and drawn in rust;
// nothing of it is in this project. Without the original there is our own Q (logo.tga).
#define TQ_MOST 900
int tq_n;                       // triangles, the furthest away first
vector *tq_at;                  // three corners each: across, up (both 0 to 1), towards us
float *tq_lit;                  // how light it is at each of them
float tq_tall;                  // how high it is for its width

int Tq_Int(int *b, int at)
{
	return Rg_Byte(b, at) | (Rg_Byte(b, at + 1) << 8) | (Rg_Byte(b, at + 2) << 16) | (Rg_Byte(b, at + 3) << 24);
}

void Title_Quake()
{
	int size, i, j, k, n;
	if (!ranger_ok)                     // it's their files that count, not somebody else's idea of them
		return;
	int *b = Rg_Read("progs/quaddama.mdl", size);
	if (!size)
		return;
	float *bf = (float*)b;
	vector sc = [bf[2], bf[3], bf[4]], org = [bf[5], bf[6], bf[7]];
	int skins = b[12], area = b[13] * b[14], nv = b[15], nt = b[16], at = 84;
	if (Rg_Byte(b, 0) != 'I' || Rg_Byte(b, 3) != 'O' || nt < 8 || nt > TQ_MOST || nv < 8)
	{
		memfree(b);
		return;
	}
	for (i = 0; i < skins; i++)
	{
		if (Tq_Int(b, at))
		{
			n = Tq_Int(b, at + 4);
			at += 8 + n * 4 + n * area;
		}
		else
			at += 4 + area;
	}
	at += nv * 12;
	int tri = at, fr = at + nt * 16;
	if (Tq_Int(b, fr))
		fr += 12 + 4 + Tq_Int(b, fr + 4) * 4 + 24;
	else
		fr += 28;
	if (fr + nv * 4 > size)
	{
		memfree(b);
		return;
	}
	vector *v = (vector*)memalloc(nv * 12);
	vector *no = (vector*)memalloc(nv * 12);
	vector lo = '9999 9999 9999', hi = '-9999 -9999 -9999', p, q, r, face;
	for (i = 0; i < nv; i++)
	{
		p = org + [Rg_Byte(b, fr + i * 4) * sc_x, Rg_Byte(b, fr + i * 4 + 1) * sc_y, Rg_Byte(b, fr + i * 4 + 2) * sc_z];
		v[i] = p;
		lo = [min(lo_x, p_x), min(lo_y, p_y), min(lo_z, p_z)];
		hi = [max(hi_x, p_x), max(hi_y, p_y), max(hi_z, p_z)];
	}
	// Its face is the way it is thinnest
	float along = (hi_x - lo_x < hi_y - lo_y), wide = along ? hi_y - lo_y : hi_x - lo_x, far;
	tq_tall = (hi_z - lo_z) / wide;
	for (i = 0; i < nv; i++)
	{
		p = v[i];
		v[i] = along ? [(p_y - lo_y) / wide, (p_z - lo_z) / wide, (p_x - lo_x) / wide] : [(hi_x - p_x) / wide, (p_z - lo_z) / wide, (p_y - lo_y) / wide];
	}
	tq_at = (vector*)memalloc(nt * 36);
	tq_lit = (float*)memalloc(nt * 12);
	float *deep = (float*)memalloc(nt * 4);
	int *which = (int*)memalloc(nt * 4);
	for (i = 0; i < nt; i++)
	{
		p = v[Tq_Int(b, tri + i * 16 + 4)];
		q = v[Tq_Int(b, tri + i * 16 + 8)];
		r = v[Tq_Int(b, tri + i * 16 + 12)];
		face = normalize(crossproduct(q - p, r - p));
		if (face_z < 0)
			face = face * -1;
		far = (p_z + q_z + r_z) / 3;
		for (j = 0; j < 3; j++)
		{
			k = Tq_Int(b, tri + i * 16 + 4 + j * 4);
			no[k] = no[k] + face * vlen(crossproduct(q - p, r - p));
		}
		for (j = i; j > 0 && deep[j - 1] > far; j--)
		{
			deep[j] = deep[j - 1];
			which[j] = which[j - 1];
		}
		deep[j] = far;
		which[j] = i;
	}
	for (i = 0; i < nt; i++)
	{
		n = tri + which[i] * 16 + 4;
		p = v[Tq_Int(b, n)];
		q = v[Tq_Int(b, n + 4)];
		r = v[Tq_Int(b, n + 8)];
		face = normalize(crossproduct(q - p, r - p));
		if (face_z < 0)
			face = face * -1;
		for (j = 0; j < 3; j++)
		{
			k = Tq_Int(b, n + j * 4);
			tq_at[i * 3 + j] = v[k];
			p = normalize(normalize(no[k]) + face * 1.4);
			tq_lit[i * 3 + j] = 0.30 + 1.15 * max(0, p * '-0.52 0.62 0.59') + 0.25 * max(0, p * '0.3 -0.9 0.3');
		}
	}
	tq_n = nt;
	memfree(deep);
	memfree(which);
	memfree(v);
	memfree(no);
	memfree(b);
}

void Title_QuakeDraw(vector p, float wide, vector off, vector rgb, float lit)
{
	int i, j;
	R_BeginPolygon("qdc_rust", 0, 1);
	for (i = 0; i < tq_n; i++)
	{
		for (j = i * 3; j < i * 3 + 3; j++)
		{
			vector a = tq_at[j], c = rgb;
			if (lit)
				c = c * tq_lit[j];
			R_PolygonVertex([p_x + a_x * wide, p_y + (tq_tall - a_y) * wide, 0] + off, [a_x * 0.8 + a_z * 0.5, 1 - a_y * 0.8 - a_z * 0.3, 0], c, 1);
		}
		R_EndPolygon();
	}
}

void Title_Logo(float w, float h, float u)
{
	float near = 1 - 0.54 * se_glide * se_glide * (3 - 2 * se_glide);     // smaller when the heroes are out
	vector sz = [h * 0.92, h * 0.46, 0] * near, p = [(w - sz_x) / 2, h * (0.035 - 0.03 * se_glide), 0];
	float t = cltime, i, from = 0, glow = 0.50 + 0.12 * sin(t * 1.1) + 0.06 * sin(t * 2.7);
	if (tq_n)
	{
		from = 0.372;                   // only the D and the C out of the picture
		float wide = sz_x * 0.30;
		if (tq_tall > 1.5)              // (its spike may go as far down as ours, and no further)
			wide = wide * 1.5 / tq_tall;
		vector o = [p_x + sz_x * 0.215 - wide / 2, p_y + sz_y * 0.19, 0];
		for (i = 0; i < 6; i++)
			Title_QuakeDraw(o, wide, [cos(i * 1.047), sin(i * 1.047) + 0.5, 0] * u * 1.1 * near, '0.03 0.02 0.015', FALSE);
		Title_QuakeDraw(o, wide, '0 0 0', '1 1 1', TRUE);
	}
	drawsubpic(p + [sz_x * from, 0, 0], [sz_x * (1 - from), sz_y, 0], "title/logo.tga", [from, 0, 0], [1 - from, 1, 0], '1 1 1', 1, 0);
	drawsubpic(p + [sz_x * from, 0, 0], [sz_x * (1 - from), sz_y, 0], "title/logo_glow.tga", [from, 0, 0], [1 - from, 1, 0], '1 1 1', glow, 1);
}

float ti_began, ti_sent;
float ti_here;                // the server knows that we have arrived
void Title_View(float w, float h)
{
	if (!ti_began)
	{
		ti_began = cltime;
		Title_Quake();
	}
	drawfill('0 0 0', [w, h, 0], '0 0 0', 1, 0);
	if (cvar_string("r_postprocshader") != "")
		cvar_set("r_postprocshader", "");
	Sel_Frame();
	Title_Scene(w, h);
	float u = h / 400;
	Text_Frame(h);
	Title_Logo(w, h, u);
	Sel_Draw(w, h, u);
	Title_Menu(w, h, u);
	Set_Draw(w, h, u);
	// Out of the dark, and into it again
	float dark = 1 - bound(0, (cltime - ti_began) / 2.5, 1);
	if (ti_gone)
	{
		dark = bound(0, (cltime - ti_gone) / 0.8, 1);
		if (dark >= 1 && !ti_sent)
		{
			ti_sent = TRUE;
			localcmd((ti_what[ti_pick] == TM_CONTINUE) ? "cmd qdc_title continue\n" : "cmd qdc_title new\n");
		}
	}
	if (dark > 0)
		drawfill('0 0 0', [w, h, 0], '0 0 0', dark, 0);
	// The map waits for whoever is still on their way in (ssqc/title.qc)
	if (ti_sent && cltime > ti_gone + 1.4)
		Title_Right(w - 22 * u, h - 24 * u, "Waiting for a friend to finish loading", 7.6 * u, '0.9 0.8 0.62', 1);
	if (!ti_here && player_localentnum)
	{
		ti_here = TRUE;
		localcmd("cmd qdc_title here\n");
	}
}
