// crake.qc
// Doctor Crake's tower, as far as it is only something to look at (ssqc/tower.qc, ssqc/crake.qc).
//   the lift     The platform stands still. The walls of the shaft are brush models, 256 high
//                (rings() in tools/tower.py), and are drawn as far up or down as the server says
//                the lift has come. The camera looks more from the side there
//   the storm    rain, lightning a long way off, and bolts close by
//   the scene    the camera, the black bars and the doctor's words when it all begins. Which
//                shot it is goes by the clock (SCENE_* in shared/qdc_shared.qh)

#define LIFT_PITCH 37
#define RAIN 170
#define RAIN_WIDE 1000
#define RAIN_HIGH 560
#define CRAKE_MID '400 1084 1790'        // the middle of the table

var float cam_tilt = 50;                // how steeply the camera looks down now (camera.qc)
float lift_h, lift_time;
entity lift_ring;
float dark_at, dark_out, dark_hold, dark_in;      // going black, and back
float bolt_at, bolt_big, bolt_seed;
vector bolt_org;
float storm_at, storm_next, storm_dist, storm_rolled;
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
	float i, n = rint(RAIN * much), t = time % 1000;
	vector eye = (vector)getproperty(VF_ORIGIN), mid = player_org;
	if (Scene_T())
		mid = CRAKE_MID;
	makevectors(getproperty(VF_ANGLES));
	vector fall = '-90 -30 -980', side = normalize(crossproduct(v_forward, fall)) * 0.55, line = fall * 0.034;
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
		R_PolygonVertex(o - side, '0 0 0', '0.5 0.6 0.78', 0);
		R_PolygonVertex(o + side, '1 0 0', '0.5 0.6 0.78', 0);
		R_PolygonVertex(o + side + line, '1 1 0', '0.5 0.6 0.78', a);
		R_PolygonVertex(o - side + line, '0 1 0', '0.5 0.6 0.78', a);
		R_EndPolygon();
	}
}

// From the clouds to here, by a crooked way, and a few of them side by side
void Bolt_Draw()
{
	float age = time - bolt_at, i, j, w;
	if (!bolt_at || age > 0.55)
		return;
	float a = max(0, 1 - age / 0.55);
	dynamiclight_add(bolt_org + '0 0 60', 900 * a, '1.6 2 3');
	makevectors(getproperty(VF_ANGLES));
	for (j = 0; j < (bolt_big ? 4 : 1); j++)
	{
		vector p = bolt_org, q;
		for (i = 1; i <= 16; i++)
		{
			float s = bolt_seed + i * 3.7 + j * 11.3 + floor(age * 18) * 5;
			q = bolt_org + [sin(s * 1.7) * 26 + j * sin(s * 0.13) * i * 5, cos(s * 2.3) * 26, i * 62];
			w = (j ? 2.4 : 7) * (0.5 + a * 0.5);
			R_BeginPolygon("qdc_trail", 1);
			R_PolygonVertex(p - v_right * w, '0 0 0', '1.2 1.5 2.2', a);
			R_PolygonVertex(p + v_right * w, '1 0 0', '1.2 1.5 2.2', a);
			R_PolygonVertex(q + v_right * w, '1 1 0', '1.2 1.5 2.2', a);
			R_PolygonVertex(q - v_right * w, '0 1 0', '1.2 1.5 2.2', a);
			R_EndPolygon();
			p = q;
		}
	}
}

// Before the scene is drawn. (After the camera, in main.qc)
void Crake_Draw()
{
	if (mapname != TOWER_MAP)
		return;
	Lift_Draw();
	float bad = getstatf(STAT_QDC_STORM), t = Scene_T();
	if (bad > 0.02)
	{
		if (bad > 0.15)
			Rain_Draw(bad);
		// Far off, and then the sound of it
		if (time > storm_next)
		{
			if (storm_next)
			{
				storm_at = time;
				storm_dist = random();
				storm_rolled = FALSE;
			}
			storm_next = time + (3 + random() * 9) / (0.35 + bad);
		}
		if (storm_at && !storm_rolled && time > storm_at + 0.2 + storm_dist * 1.6)
		{
			storm_rolled = TRUE;
			localsound("ambience/thunder1.wav", CHAN_AUTO, 0.35 + 0.5 * bad * (1 - storm_dist));
		}
	}
	Bolt_Draw();
	if (t && !scene_was)
		set_open = inv_open = sk_open = sheet_open = FALSE;
	scene_was = t;
}
