// crake.qc
// Doctor Crake's tower, as far as it is only something to look at (ssqc/tower.qc, ssqc/crake.qc).
//   the lift     The platform stands still. The walls of the shaft are brush models, 256 high
//                (rings() in tools/tower.py), and are drawn as far up or down as the server says
//                the lift has come. The camera looks more from the side there
//   the storm    rain, lightning a long way off, and bolts close by
//   the scene    the camera, the black bars and the doctor's words when it all begins. Which
//                shot it is goes by the clock (SCENE_* in shared/qdc_shared.qh)

#define LIFT_PITCH 37
#define RAIN 170                       // on the climb; the fight has RAIN_ROOF
#define RAIN_ROOF 460
#define SPLASHES 64
#define ROOF_MID '400 1024 1764'
#define ROOF_HALF 620
#define RAIN_WIDE 1000
#define RAIN_HIGH 560
#define CRAKE_MID '400 1084 1790'        // the middle of the table

var float cam_tilt = 50;                // how steeply the camera looks down now (camera.qc)
float lift_h, lift_time;
entity lift_ring;
float dark_at, dark_out, dark_hold, dark_in;      // going black, and back
float bolt_at, bolt_big, bolt_seed;
vector bolt_org;
float storm_at, storm_next, storm_dist, storm_rolled, storm_seed, storm_lit, storm_wet;
vector storm_org;                       // where in the clouds it struck
float scene_was;

float Scene_T()
{
	float s = getstatf(STAT_QDC_SCENE);
	return s ? max(0.001, time - s) : 0;
}

void Tower_Read()
{
	float k = readbyte();
	if (k == 1)
	{
		dark_at = time;
		dark_out = readbyte() / 20;
		dark_hold = readbyte() / 20;
		dark_in = readbyte() / 20;
		return;
	}
	bolt_org_x = readcoord();
	bolt_org_y = readcoord();
	bolt_org_z = readcoord();
	bolt_big = readbyte();
	bolt_at = time;
	bolt_seed = random() * 100;
}

// ---------------------------------------------------------------------------
// The lift
// ---------------------------------------------------------------------------
float Lift_On() { return getstatf(STAT_QDC_LIFTH) > 0 && mapname == TOWER_MAP && Area_At(player_org + '0 0 22') == TOWER_LIFT; }

void Lift_Piece(float n, vector o)
{
	setmodel(lift_ring, strcat("*", ftos(n)));
	setorigin(lift_ring, o);
	addentity(lift_ring);
}

void Lift_Draw()
{
	if (!Lift_On())
	{
		lift_time = 0;
		return;
	}
	float v = getstatf(STAT_QDC_LIFTV), is = getstatf(STAT_QDC_LIFTH) + v * bound(0, time - getstatf(STAT_QDC_LIFTT), 0.3), k;
	// Along with it, and evened out, or it would go in steps
	if (!lift_time || fabs(is - lift_h) > 200)
		lift_h = is;
	else
	{
		lift_h += v * frametime;
		lift_h += (is - lift_h) * min(1, frametime * 4);
	}
	lift_time = time;
	if (!lift_ring)
	{
		lift_ring = spawn();
		lift_ring.drawmask = 0;
	}
	float door = getstatf(STAT_QDC_LIFTDOOR), kind = door % 8, at = door ? floor(door / 8) : -1000;
	for (k = floor((lift_h - 720) / 256); k <= ceil((lift_h + 600) / 256); k++)
	{
		float z = k * 256 - lift_h;
		vector o = [0, 0, z];
		if (k != at || !kind)
			Lift_Piece(1, o);
		else
		{
			float open = bound(0, (240 - z) / 70, 1) * 149;
			Lift_Piece(1 + kind, o);
			if (kind == RING_NORTH || kind == RING_ALL)
				Lift_Piece(6, o + [0, 0, open]);
			if (kind == RING_SIDES || kind == RING_ALL)
				Lift_Piece(7, o + [0, 0, open]);
			if (kind == RING_OUT)
				Lift_Piece(8, o + [0, 0, open]);
			dynamiclight_add([LIFT_X, 960, z + 110], 330, '1.3 0.42 0.2');
		}
		// The lamps go by
		if (z > -300 && z < 420)
		{
			dynamiclight_add([LIFT_X - 230, 960, z + 128], 210, '0.9 0.62 0.32');
			dynamiclight_add([LIFT_X + 230, 960, z + 128], 210, '0.9 0.62 0.32');
		}
	}
}

// How steeply the camera looks down
void Crake_Tilt()
{
	float want = Lift_On() ? LIFT_PITCH : autocvar_qdc_cam_pitch;
	if (fabs(want - cam_tilt) < 0.05 || vlen(player_org - cam_was) > 200)
		cam_tilt = want;
	else
		cam_tilt += (want - cam_tilt) * min(1, frametime * 3);
}

// ---------------------------------------------------------------------------
// The scene on the roof
// ---------------------------------------------------------------------------
vector Scene_Look(vector eye, vector at)
{
	vector a = vectoangles(at - eye);
	a_x = -a_x;                       // (the engine's pitch is the other way round)
	if (a_x < -180) a_x += 360;
	if (a_x > 180) a_x -= 360;
	return a;
}

// After the ordinary camera has been set: another one, while the scene goes on
void Scene_Camera()
{
	float t = Scene_T(), k;
	if (!t || (cam_first && t > SCENE_BACK))
		return;
	vector m = CRAKE_MID, eye, at, ang;
	if (t < 4)
	{
		// Him, over the thing under the sheet
		k = t / 4;
		eye = m + [10 + 30 * k, -262 + 40 * k, 44 + 8 * k];
		at = m + [84, -80, 26];
	}
	else if (t < SCENE_BOLT)
	{
		// The table, the mast, and what is over them
		k = (t - 4) / (SCENE_BOLT - 4);
		eye = m + [330 - 150 * k, -300 - 40 * k, 60 + 130 * k];
		at = m + [-60, 20, 90 - 50 * k];
	}
	else if (t < SCENE_UP)
	{
		// Its face
		k = (t - SCENE_BOLT) / (SCENE_UP - SCENE_BOLT);
		eye = m + [-40 - 20 * k, -140 + 30 * k, 120 - 20 * k];
		at = m + [-80, 0, 0];
	}
	else
	{
		// All of it, from about where they are standing
		k = bound(0, (t - SCENE_UP) / (SCENE_BACK - SCENE_UP), 1);
		eye = m + [70 - 60 * k, -330 - 60 * k, 20 + 30 * k];
		at = m + [-10, 0, 50 + 60 * k];
	}
	ang = Scene_Look(eye, at);
	if (t > SCENE_BACK)
	{
		k = bound(0, (t - SCENE_BACK) / (SCENE_END - SCENE_BACK), 1);
		k = k * k * (3 - 2 * k);
		vector to = (vector)getproperty(VF_ANGLES);
		eye += (cam_origin - eye) * k;
		ang_x += (to_x - ang_x) * k;
		ang_y += (anglemod(to_y - ang_y + 180) - 180) * k;
	}
	if (shake && autocvar_qdc_shake)
		eye += [crandom(), crandom(), crandom()] * shake * 5 * autocvar_qdc_shake;
	ang_z = 0;
	cam_origin = eye;
	setproperty(VF_ORIGIN, eye);
	setproperty(VF_ANGLES, ang);
	setproperty(VF_MINDIST, 6);
}

// How much of the great storm there is: none on the climb, all of it in the fight
float Storm_Roof() { return bound(0, (getstatf(STAT_QDC_STORM) - 0.35) / 0.4, 1); }

string Scene_Line(float t)
{
	if (t > 0.4 && t < 4.1) return "Eleven years! Eleven years they wrote to me about the SMELL!";
	if (t > 4.2 && t < SCENE_BOLT) return "Well, now LOOK at him! Come on! Come DOWN! One more! Just ONE!";
	if (t > 8.2 && t < 9.2) return "...";
	if (t > 9.6 && t < 11) return "It's alive.";
	if (t > 11 && t < 13.6) return "It's ALIVE! IT'S ALIVE!";
	return "";
}

// Over the finished picture: the dark, the lightning, the bars and what he says
void Crake_Over(float w, float h)
{
	float a = 0, t = Scene_T(), u = h / 400, d, b;
	if (storm_at && time < storm_at + 0.5)
	{
		d = time - storm_at;
		a = max(0, 0.34 - d * 1.6) + ((d > 0.16) ? max(0, 0.26 - (d - 0.16) * 1.2) : 0);
		a *= 0.75 - storm_dist * 0.4;
		if (!t && Storm_Roof())
			a *= 0.3;                   // (it lights the roof itself instead, and the rings stay clear)
	}
	if (bolt_at && time < bolt_at + 0.7)
		a = max(a, max(0, 0.75 - (time - bolt_at) * 1.6) * (bolt_big ? 1 : 0.4));
	if (a > 0)
		drawfill('0 0 0', [w, h, 0], '0.62 0.74 1', a * 0.8, 1);
	if (t)
	{
		b = h * 0.115 * bound(0, min(t * 2.5, (SCENE_END - t) * 1.6), 1);
		drawfill('0 0 0', [w, b, 0], '0 0 0', 1, 0);
		drawfill([0, h - b, 0], [w, b, 0], '0 0 0', 1, 0);
		string s = Scene_Line(t);
		if (s != "")
		{
			d = Text_Width(s, FALSE, [12 * u, 12 * u, 0]);
			Text_Draw([(w - d) / 2, h - b + (b - 12 * u) / 2, 0], s, [12 * u, 12 * u, 0], '0.96 0.88 0.7', 1, 0);
		}
		s = "jump to skip";
		if (t > 1.5 && t < SCENE_BACK)
			Text_Draw([w - Text_Width(s, FALSE, [7 * u, 7 * u, 0]) - 8 * u, 6 * u, 0], s, [7 * u, 7 * u, 0], '0.6 0.6 0.6', 0.7, 0);
	}
	if (dark_at)
	{
		d = time - dark_at;
		if (d < dark_out)
			a = d / max(0.01, dark_out);
		else if (d < dark_out + dark_hold)
			a = 1;
		else
			a = 1 - (d - dark_out - dark_hold) / max(0.01, dark_in);
		if (a <= 0)
			dark_at = 0;
		else
			drawfill('0 0 0', [w, h, 0], '0 0 0', min(1, a), 0);
	}
}

// ---------------------------------------------------------------------------
// The weather
// ---------------------------------------------------------------------------
void Rain_Draw(float much)
{
	float i, n = rint(RAIN * much + (RAIN_ROOF - RAIN) * Storm_Roof()), t = time % 1000, roof = Storm_Roof();
	vector eye = (vector)getproperty(VF_ORIGIN), mid = player_org;
	if (Scene_T())
		mid = CRAKE_MID;
	makevectors(getproperty(VF_ANGLES));
	vector fall = '-90 -30 -980', side = normalize(crossproduct(v_forward, fall)) * (0.55 + 0.3 * roof), line = fall * (0.034 + 0.018 * roof);
	vector c = '0.5 0.6 0.78' * (1 + 0.25 * roof + storm_lit * 0.8);
	if (cam_first)
		side *= 0.4;
	for (i = 0; i < n; i++)
	{
		float h1 = (i * 0.61803) % 1, h2 = (i * 0.75488) % 1, h3 = (i * 0.56984) % 1, sp = 0.85 + h2 * 0.4;
		vector o;
		o_x = Air_Wrap(h1 * RAIN_WIDE + fall_x * sp * t - mid_x, RAIN_WIDE) - RAIN_WIDE / 2;
		o_y = Air_Wrap(h2 * RAIN_WIDE + fall_y * sp * t - mid_y, RAIN_WIDE) - RAIN_WIDE / 2;
		o_z = Air_Wrap(h3 * RAIN_HIGH + fall_z * sp * t, RAIN_HIGH);
		float a = 0.42 * bound(0, (RAIN_WIDE / 2 - max(fabs(o_x), fabs(o_y))) / 120, 1);
		o += [mid_x, mid_y, mid_z - 30];
		if (a < 0.02 || vlen(o - eye) < 60)
			continue;
		R_BeginPolygon("qdc_trail", 1);
		R_PolygonVertex(o - side, '0 0 0', c, 0);
		R_PolygonVertex(o + side, '1 0 0', c, 0);
		R_PolygonVertex(o + side + line, '1 1 0', c, a);
		R_PolygonVertex(o - side + line, '0 1 0', c, a);
		R_EndPolygon();
	}
}

// Where the drops land on the roof: a small ring each, gone in no time
void Splash_Draw(float much)
{
	float i, j, t = time % 1000;
	for (i = 0; i < SPLASHES * much; i++)
	{
		float k = t / 0.34 + i * 0.61803, n = floor(k), f = k - n;
		float h1 = (n * 0.75488 + i * 0.32471) % 1, h2 = (n * 0.56984 + i * 0.68233) % 1;
		vector o = [player_org_x + (h1 - 0.5) * 900, player_org_y + (h2 - 0.5) * 800, 1764 + 4], p, q, d;
		if (fabs(o_x - 400) > ROOF_HALF || fabs(o_y - 1024) > ROOF_HALF)
			continue;
		float r = 1.5 + f * 7, a = 0.34 * (1 - f);
		p = o + [r, 0, 0];
		for (j = 1; j <= 5; j++)
		{
			d = [cos(j * 1.25664), sin(j * 1.25664), 0];
			q = o + d * r;
			R_BeginPolygon("qdc_trail", 1);
			R_PolygonVertex(p, '0 0 0', '0.6 0.7 0.88', a);
			R_PolygonVertex(q, '1 0 0', '0.6 0.7 0.88', a);
			R_PolygonVertex(o + (q - o) * 0.72, '1 1 0', '0.6 0.7 0.88', 0);
			R_PolygonVertex(o + (p - o) * 0.72, '0 1 0', '0.6 0.7 0.88', 0);
			R_EndPolygon();
			p = q;
		}
	}
}

float Cloud_Edge(float i, float j) { return (max(fabs(i), fabs(j)) >= 5) ? 0 : 1; }

// One corner of a sheet of cloud. Lightning lights it up from inside, most where it struck
void Cloud_Corner(vector o, vector sc, vector c, float a)
{
	float lit = storm_lit * (0.25 + 1.1 * max(0, 1 - vlen(o - storm_org) / 900));
	R_PolygonVertex(o, [o_x / 760, o_y / 760, 0] + sc, c + '0.42 0.5 0.7' * lit, a);
}

// Round the tower, under the edge of the roof: that is what the camera sees of the sky from up here
void Cloud_Sea(float much)
{
	float i, j, k, t = cltime;
	vector o, u;
	for (k = 0; k < 2; k++)
	{
		vector sc = [t * (0.02 + k * 0.013), t * (0.009 - k * 0.016), 0] + '0.37 0.61 0' * k;
		vector c = k ? '0.15 0.17 0.23' : '0.08 0.095 0.14';
		for (i = -5; i < 5; i++)
			for (j = -5; j < 5; j++)
			{
				if (i >= -2 && i < 2 && j >= -2 && j < 2)
					continue;                   // (the tower itself)
				o = ROOF_MID + [i * 270, j * 270, -250 + k * 110];
				R_BeginPolygon("qdc_mist", 0);
				u = o;               Cloud_Corner(u, sc, c, much * 0.9 * Cloud_Edge(i, j));
				u = o + '270 0 0';   Cloud_Corner(u, sc, c, much * 0.9 * Cloud_Edge(i + 1, j));
				u = o + '270 270 0'; Cloud_Corner(u, sc, c, much * 0.9 * Cloud_Edge(i + 1, j + 1));
				u = o + '0 270 0';   Cloud_Corner(u, sc, c, much * 0.9 * Cloud_Edge(i, j + 1));
				R_EndPolygon();
			}
	}
}

// Overhead, for the scene and through the hero's own eyes: a low roof of cloud, down to the horizon
vector Dome_At(float i, float j)
{
	float r = i * 190, p = j * 6.2832 / 18;
	return ROOF_MID + [cos(p) * r, sin(p) * r, 900 - 1050 * (i / 7) * (i / 7)];
}
void Cloud_Dome(float much)
{
	float i, j, k, t = cltime;
	for (k = 0; k < 2; k++)
	{
		vector sc = [t * (0.03 + k * 0.02), t * (0.012 - k * 0.02), 0] + '0.21 0.47 0' * k;
		vector c = k ? '0.17 0.19 0.26' : '0.07 0.085 0.13';
		for (i = 0; i < 7; i++)
			for (j = 0; j < 18; j++)
			{
				R_BeginPolygon("qdc_mist", 0);
				Cloud_Corner(Dome_At(i, j), sc, c, much);
				Cloud_Corner(Dome_At(i + 1, j), sc, c, much);
				Cloud_Corner(Dome_At(i + 1, j + 1), sc, c, much);
				Cloud_Corner(Dome_At(i, j + 1), sc, c, much);
				R_EndPolygon();
			}
	}
}

// From the clouds to here, by a crooked way
void Bolt_Line(vector org, float seed, float age, float a, float j, float wide)
{
	float i, w = wide * (0.5 + a * 0.5);
	vector p = org, q;
	for (i = 1; i <= 16; i++)
	{
		float s = seed + i * 3.7 + j * 11.3 + floor(age * 18) * 5;
		q = org + [sin(s * 1.7) * 26 + j * sin(s * 0.13) * i * 5, cos(s * 2.3) * 26, i * 62];
		R_BeginPolygon("qdc_trail", 1);
		R_PolygonVertex(p - v_right * w, '0 0 0', '1.2 1.5 2.2', a);
		R_PolygonVertex(p + v_right * w, '1 0 0', '1.2 1.5 2.2', a);
		R_PolygonVertex(q + v_right * w, '1 1 0', '1.2 1.5 2.2', a);
		R_PolygonVertex(q - v_right * w, '0 1 0', '1.2 1.5 2.2', a);
		R_EndPolygon();
		p = q;
	}
}

// The ones that hit something here (a few side by side for the big one)
void Bolt_Draw()
{
	float age = time - bolt_at, j;
	if (!bolt_at || age > 0.55)
		return;
	float a = max(0, 1 - age / 0.55);
	dynamiclight_add(bolt_org + '0 0 60', 900 * a, '1.6 2 3');
	makevectors(getproperty(VF_ANGLES));
	for (j = 0; j < (bolt_big ? 4 : 1); j++)
		Bolt_Line(bolt_org, bolt_seed, age, a, j, j ? 2.4 : 7);
}

// Out in the clouds, never on the roof: what comes down on the roof hurts, and has a ring.
// Somewhere the camera can see, if there is such a place
void Storm_Strike()
{
	float i, p;
	vector s, scr = getproperty(VF_SCREENVSIZE);
	for (i = 0; i < 14; i++)
	{
		p = random() * 6.2832;
		storm_org = ROOF_MID + [cos(p), sin(p), 0] * (960 + random() * 160) - '0 0 230';
		s = project(storm_org + '0 0 200');
		if (s_z > 0 && s_z < 1 && s_x > scr_x * 0.05 && s_x < scr_x * 0.95 && s_y > 0 && s_y < scr_y * 0.8)
			break;
	}
	storm_at = time;
	storm_dist = random();
	storm_seed = random() * 100;
	storm_rolled = FALSE;
}

void Storm_Light(float roof)
{
	float d = time - storm_at;
	storm_lit = 0;
	if (!storm_at || d > 0.7)
		return;
	storm_lit = (max(0, 1 - d * 5) + ((d > 0.16) ? max(0, 0.9 - (d - 0.16) * 2.2) : 0)) * (1 - storm_dist * 0.4);
	if (roof <= 0 || storm_lit <= 0)
		return;
	vector to = normalize([storm_org_x - player_org_x, storm_org_y - player_org_y, 0]);
	dynamiclight_add(player_org + to * 380 + '0 0 420', 1300, '0.75 0.95 1.45' * storm_lit * roof);
	makevectors(getproperty(VF_ANGLES));
	Bolt_Line(storm_org, storm_seed, d, min(1, storm_lit) * roof, 0, 6);
	Bolt_Line(storm_org, storm_seed + 31, d, min(1, storm_lit) * roof * 0.6, 2, 2.4);
}

// Before the scene is drawn. (After the camera, in main.qc)
void Crake_Draw()
{
	if (mapname != TOWER_MAP)
		return;
	Lift_Draw();
	float bad = getstatf(STAT_QDC_STORM), t = Scene_T(), roof = Storm_Roof();
	if (bad > 0.02)
	{
		Storm_Light(roof);
		if (bad > 0.15)
			Rain_Draw(bad);
		if (roof > 0)
		{
			Splash_Draw(roof);
			Cloud_Sea(roof);
			if (cam_first || t)
				Cloud_Dome(roof);
		}
		// It lasts eight seconds and swells and fades, so one every four makes an even noise
		if (time > storm_wet || storm_wet > time + 5)
		{
			storm_wet = time + 4;
			localsound("qdc/rain.ogg", CHAN_AUTO, 0.15 + 0.45 * bad);
		}
		// Far off, and then the sound of it
		if (time > storm_next || storm_next > time + 40)
		{
			if (storm_next)
				Storm_Strike();
			storm_next = time + (3 + random() * (9 - 4 * roof)) / (0.35 + bad);
		}
		if (storm_at && !storm_rolled && time > storm_at + 0.15 + storm_dist * 1.6)
		{
			storm_rolled = TRUE;
			localsound((roof > 0.5 && storm_dist < 0.5) ? "qdc/thunder1.ogg" : "qdc/thunder2.ogg", CHAN_AUTO, 0.4 + 0.5 * bad * (1 - storm_dist * 0.6));
		}
	}
	Bolt_Draw();
	if (t && !scene_was)
		set_open = inv_open = sk_open = sheet_open = FALSE;
	scene_was = t;
}
