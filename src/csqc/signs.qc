// signs.qc
// Telling good from bad in the middle of a fight. Everything here has one rule:
//   green and gold, rising, with crosses and arrows    something good for a hero
//   red, flat on the floor, with a ring closing in     get off that spot
// And monsters that are after somebody while your view doesn't show them are drawn in
// red over whatever hides them. The server says what and where (ssqc/rules.qc).

var float autocvar_qdc_signs = 1;       // "Good and bad effects"
var float autocvar_qdc_xray = 1;        // "Monsters behind walls"

float shape_ready;
void Signs_Init()
{
	shape_ready = TRUE;
	shaderforname("qdc_flat", "{\ncull disable\nsort additive\npolygonoffset\n{\nmap $whiteimage\nrgbgen vertex\nalphagen vertex\nblendfunc blend\n}\n}");
	shaderforname("qdc_beam", "{\ncull disable\nsort additive\n{\nmap $whiteimage\nrgbgen vertex\nalphagen vertex\nblendfunc gl_src_alpha gl_one\n}\n}");
	shaderforname("qdc_xray", "{\n{\nmap $whiteimage\nrgbgen entity\n}\n}");
	shaderforname("qdc_outline", "{\nnomipmaps\nprogram qdc_outline\n{\nmap $rt:qdc_hunt\nrgbgen vertex\nalphagen vertex\nblendfunc blend\n}\n}");
	precache_model("progs/qdc_medkit.mdl");
	precache_model("progs/qdc_nailbox.mdl");
	precache_model("progs/qdc_rocketbox.mdl");
	precache_model("progs/qdc_shotgun.mdl");
	precache_pic("gfx/qdc/item26.tga");
	string pics = "up down same cross no inf";
	float i, n = tokenize(pics);
	for (i = 0; i < n; i++)
		precache_pic(strcat("gfx/qdc/ic_", argv(i), ".tga"));
}

// A band between two circles on the floor (r1 = 0 for a full disc)
#define FLAT_N 32
void Flat_Ring(vector o, float r1, float r2, vector rgb, float a1, float a2)
{
	float i;
	vector was = '1 0 0', d;
	for (i = 1; i <= FLAT_N; i++)
	{
		float an = i * 2 * M_PI / FLAT_N;
		d = [cos(an), sin(an), 0];
		R_BeginPolygon("qdc_flat", 0);
		R_PolygonVertex(o + was * r2, '0 0 0', rgb, a2);
		R_PolygonVertex(o + d * r2, '0 0 0', rgb, a2);
		R_PolygonVertex(o + d * r1, '0 0 0', rgb, a1);
		R_PolygonVertex(o + was * r1, '0 0 0', rgb, a1);
		R_EndPolygon();
		was = d;
	}
}

// Light standing on the floor, facing the camera
void Flat_Beam(vector o, float wide, float high, vector rgb, float a)
{
	vector rt = normalize(crossproduct(o - cam_origin, '0 0 1')) * wide, up = [0, 0, high];
	float s;
	for (s = -1; s <= 1; s += 2)
	{
		R_BeginPolygon("qdc_beam", 0);
		R_PolygonVertex(o, '0 0 0', rgb, a);
		R_PolygonVertex(o + rt * s, '0 0 0', rgb, 0);
		R_PolygonVertex(o + rt * s * 0.6 + up, '0 0 0', rgb, 0);
		R_PolygonVertex(o + up, '0 0 0', rgb, 0);
		R_EndPolygon();
	}
}

// ---------------------------------------------------------------------------
// Marks on the floor
// ---------------------------------------------------------------------------
#define MK_MAX 128
float mk_kind[MK_MAX], mk_r[MK_MAX], mk_from[MK_MAX], mk_till[MK_MAX];
vector mk_org[MK_MAX];
float mk_next;
void Mark_Read()
{
	float i = mk_next, k = readbyte();
	vector o;
	mk_next = (mk_next + 1) % MK_MAX;
	o_x = readcoord();
	o_y = readcoord();
	o_z = readcoord();
	mk_kind[i] = k;
	mk_org[i] = o + '0 0 1';
	mk_r[i] = readshort();
	mk_from[i] = time;
	mk_till[i] = time + readbyte() / 20;
}

void Marks_Draw()
{
	float i;
	for (i = 0; i < MK_MAX; i++)
	{
		if (time > mk_till[i] || mk_from[i] > time)
			continue;
		float whole = mk_till[i] - mk_from[i], left = mk_till[i] - time, k = 1 - left / whole, r = mk_r[i];
		float in = bound(0, (time - mk_from[i]) * 8, 1), out = bound(0, left * 5, 1), a = in * out;
		vector o = mk_org[i], c = '1 0.13 0.03';
		if (mk_kind[i] == MARK_GOOD)
		{
			c = '0.25 1 0.45';
			Flat_Ring(o, 0, r, c, 0.05 * a, 0.16 * a);
			Flat_Ring(o, r - 5, r, c, 0.9 * a, 0.9 * a);
			continue;
		}
		if (mk_kind[i] == MARK_WAVE || mk_kind[i] == MARK_DAZE)
		{
			// Where it is now. Yellow: that one stuns
			float w = max(12, r - left * WAVE_SPEED);
			if (mk_kind[i] == MARK_DAZE)
				c = '1 0.72 0.08';
			Flat_Ring(o, max(0, w - 60), w - 4, c, 0, 0.3 * a);
			Flat_Ring(o, w - 7, w + 9, '0 0 0', 0.5 * a, 0.5 * a);
			Flat_Ring(o, w - 4, w + 6, c, a, a);
			continue;
		}
		if (mk_kind[i] == MARK_PULL)
			c = '1 0.1 0.35';
		// A black edge, so that it shows on any floor
		Flat_Ring(o, r - 9, r + 3, '0 0 0', 0.55 * a, 0.55 * a);
		Flat_Ring(o, r - 6, r, c, a, a);
		if (mk_kind[i] == MARK_FIRE || mk_kind[i] == MARK_STORM)
		{
			// It fills up from the edge inwards: when it is full, it comes down
			float r1 = r * (1 - k);
			Flat_Ring(o, 0, r, c, 0.06 * a, 0.1 * a);
			Flat_Ring(o, r1, r - 6, c, 0.2 * a, 0.3 * a);
		}
		else if (mk_kind[i] == MARK_PULL)
		{
			float j, s;
			Flat_Ring(o, 0, r, c, 0.3 * a, 0.08 * a);
			for (j = 0; j < 3; j++)                   // rings running inwards
			{
				s = 1 - (time * 0.9 + j / 3) % 1;
				Flat_Ring(o, max(0, r * s - 4), r * s, c, 0.6 * a * (1 - s), 0.6 * a * (1 - s) + 0.1 * a);
			}
		}
		else
			Flat_Ring(o, 0, r, c, 0.1 * a, 0.26 * a * (0.8 + 0.2 * sin(time * 9)));
	}
}

// ---------------------------------------------------------------------------
// Something good happened to a hero
// ---------------------------------------------------------------------------
#define SG_MAX 16
#define SG_TIME 1.5
float sg_kind[SG_MAX], sg_ent[SG_MAX], sg_n[SG_MAX], sg_from[SG_MAX];
float sg_next;
void Sign_Read()
{
	float k = readbyte(), e = readshort(), n = readshort(), i;
	// The same again a moment later: add it to the one that is still rising
	for (i = 0; i < SG_MAX; i++)
		if (sg_kind[i] == k && sg_ent[i] == e && time < sg_from[i] + 0.5 && time >= sg_from[i])
		{
			sg_n[i] += n;
			return;
		}
	i = sg_next;
	sg_next = (sg_next + 1) % SG_MAX;
	sg_kind[i] = k;
	sg_ent[i] = e;
	sg_n[i] = n;
	sg_from[i] = time;
}

vector Sign_Org(float e)
{
	if (e == player_localentnum)
		return player_org;
	return (vector)getentity(e, GE_ORIGIN);
}

void Signs_World()
{
	float i;
	if (!autocvar_qdc_signs)
		return;
	for (i = 0; i < SG_MAX; i++)
	{
		float t = time - sg_from[i];
		if (!sg_from[i] || t < 0 || t > 0.9 || (sg_ent[i] != player_localentnum && !(float)getentity(sg_ent[i], GE_ACTIVE)))
			continue;
		// A ring that opens under their feet, and light going up
		float small = (sg_kind[i] == SIGN_HEAL && sg_n[i] < getstatf(STAT_QDC_MAXHP) * 0.12);
		float k = t / 0.9, r = (small ? 18 : 26) + (small ? 12 : 44) * sqrt(k), a = (1 - k) * (small ? 0.5 : 1);
		vector c = (sg_kind[i] == SIGN_BUFF) ? '1 0.78 0.2' : '0.2 1 0.4', o = Sign_Org(sg_ent[i]) - '0 0 22';
		Flat_Ring(o, r - 6, r, c, 0.2 * a, 0.95 * a);
		if (!small && !cam_first)
			Flat_Beam(o, 26, 90 + 30 * k, c, 0.5 * a);
	}
}

void Signs_Hud(float w, float h, float u)
{
	float i, j;
	if (!autocvar_qdc_signs)
		return;
	for (i = 0; i < SG_MAX; i++)
	{
		float t = time - sg_from[i], k = t / SG_TIME;
		if (!sg_from[i] || t < 0 || k > 1 || (sg_ent[i] != player_localentnum && !(float)getentity(sg_ent[i], GE_ACTIVE)))
			continue;
		vector p = project(Sign_Org(sg_ent[i]) + '0 0 34');
		if (cam_first && sg_ent[i] == player_localentnum)
			p = [w / 2, h * 0.7, 1];
		if (p_z <= 0)
			continue;
		float a = bound(0, (1 - k) * 3, 1), small = (sg_kind[i] == SIGN_HEAL && sg_n[i] < getstatf(STAT_QDC_MAXHP) * 0.12);
		float sz = (small ? 7 : 11) * u;
		p_y -= (10 + 26 * k) * u;
		if (sg_kind[i] == SIGN_BUFF)
		{
			for (j = 0; j < 3; j++)              // arrows pointing up
				drawpic([p_x - sz * 0.6 + (j - 1) * sz * 1.5, p_y - (j == 1) * 5 * u, 0], Gfx("ic_up"), [sz * 1.2, sz * 1.2, 0], '1 0.8 0.25', a, 0);
			continue;
		}
		string s = (sg_kind[i] == SIGN_RAISE) ? "BACK UP" : strcat("+", ftos(sg_n[i]));
		float tw = Text_Width(s, FALSE, [sz, sz, 0]);
		drawpic([p_x - tw / 2 - sz * 1.3, p_y - sz * 0.1, 0], Gfx("ic_cross"), [sz * 1.2, sz * 1.2, 0], '0.3 1 0.45', a, 0);
		Text_Draw([p_x - tw / 2, p_y, 0], s, [sz, sz, 0], '0.35 1 0.5', a, 0);
	}
}

// ---------------------------------------------------------------------------
// Heroes who are down and waiting (ssqc/rules.qc)
// ---------------------------------------------------------------------------
#define DN_MAX 8
float dn_ent[DN_MAX], dn_left[DN_MAX], dn_got[DN_MAX], dn_at[DN_MAX];
vector dn_org[DN_MAX];
void Down_Read()
{
	float e = readshort(), left = readbyte(), got = readbyte() / 200, i, j = 0;
	vector o;
	o_x = readcoord();
	o_y = readcoord();
	o_z = readcoord();
	for (i = 0; i < DN_MAX; i++)
	{
		if (dn_ent[i] == e)
		{
			j = i;
			break;
		}
		if (!dn_ent[i] || time > dn_at[i] + 2)
			j = i;
	}
	dn_ent[j] = left ? e : 0;
	dn_left[j] = left;
	dn_got[j] = got;
	dn_org[j] = o;
	dn_at[j] = time;
}

float Down_Find(float e)
{
	float i;
	for (i = 0; i < DN_MAX; i++)
		if (dn_ent[i] == e && e && time < dn_at[i] + 1.2 && time >= dn_at[i] - 0.1)
			return i;
	return -1;
}

void Down_World()
{
	float i, a = 0.75 + 0.25 * sin(time * 5);
	for (i = 0; i < DN_MAX; i++)
		if (Down_Find(dn_ent[i]) == i)
		{
			vector o = dn_org[i] - '0 0 22';
			Flat_Ring(o, 90, 96, '0.25 1 0.45', a, a);
			Flat_Ring(o, 0, 96 * dn_got[i], '0.25 1 0.45', 0.35, 0.35);
			if (!cam_first)
				Flat_Beam(o, 40, 190, '0.25 1 0.45', 0.55 * a);
		}
}

string Hero_NameOf(float e);        // team.qc
void Down_Hud(float w, float h, float u)
{
	float i, me = Down_Find(player_localentnum), fs = 8 * u;
	string s;
	if (me >= 0)
	{
		s = strcat("A friend has ", ftos(dn_left[me]), " seconds to reach you");
		if (dn_got[me] > 0)
			s = "Hold on: they are getting you up";
		Text_Draw([(w - Text_Width(s, FALSE, [10 * u, 10 * u, 0])) / 2, h / 2 - 66 * u, 0], s, [10 * u, 10 * u, 0], '0.45 1 0.55', 1, 0);
	}
	for (i = 0; i < DN_MAX; i++)
	{
		if (Down_Find(dn_ent[i]) != i || i == me)
			continue;
		vector p = project(dn_org[i] + '0 0 40');
		float off = (p_z <= 0 || p_x < 20 * u || p_x > w - 20 * u || p_y < 40 * u || p_y > h - 70 * u);
		s = strcat("Help ", Hero_NameOf(dn_ent[i]), "  ", ftos(dn_left[i]));
		if (off)
		{
			// Off the screen: at its edge, on the way there
			vector to = dn_org[i] - player_org, d = [to_x, -to_y, 0];
			if (cam_first || cam_yaw != 90)
			{
				makevectors(cam_first ? (vector)getproperty(VF_ANGLES) : [0, cam_yaw, 0]);
				d = [to * v_right, -(to * v_forward), 0];
			}
			d = normalize(d);
			float k = min((w / 2 - 50 * u) / max(0.01, fabs(d_x)), (h / 2 - 80 * u) / max(0.01, fabs(d_y)));
			p = [w / 2, h / 2 - 20 * u, 0] + d * k;
			s = strcat(s, "  ", ftos(rint(vlen(to) / 40)), " m");
		}
		float tw = Text_Width(s, FALSE, [fs, fs, 0]);
		p_x = bound(tw / 2 + (off ? 126 : 14) * u, p_x, w - tw / 2 - 14 * u);     // (the left edge has words of its own)
		p_y -= 14 * u;
		drawfill([p_x - tw / 2 - 5 * u, p_y - 3 * u, 0], [tw + 10 * u, fs + 7 * u, 0], (dn_left[i] < 16) ? '0.5 0.06 0.02' : '0.02 0.22 0.08', 0.85, 0);
		Text_Draw([p_x - tw / 2, p_y, 0], s, [fs, fs, 0], '1 1 0.95', 1, 0);
		if (dn_got[i] > 0)
			drawfill([p_x - tw / 2 - 5 * u, p_y + fs + 4 * u, 0], [(tw + 10 * u) * dn_got[i], 3 * u, 0], '0.35 1 0.5', 1, 0);
	}
}

// ---------------------------------------------------------------------------
// Monsters you can't see
// ---------------------------------------------------------------------------
#define HT_MAX 24
float ht_ent[HT_MAX], ht_a[HT_MAX];
float ht_f[HT_MAX], ht_fwas[HT_MAX], ht_fat[HT_MAX], ht_flong[HT_MAX];   // from which frame to which, since when, for how long
float ht_n, ht_at;
entity ht_draw;
void Hunters_Read()
{
	float i, was[HT_MAX], wasa[HT_MAX], wf[HT_MAX], wfw[HT_MAX], wfa[HT_MAX], wfl[HT_MAX], wasn = ht_n, j, e;
	for (i = 0; i < wasn; i++)
	{
		was[i] = ht_ent[i];
		wasa[i] = ht_a[i];
		wf[i] = ht_f[i];
		wfw[i] = ht_fwas[i];
		wfa[i] = ht_fat[i];
		wfl[i] = ht_flong[i];
	}
	ht_n = min(HT_MAX, readbyte());
	for (i = 0; i < ht_n; i++)
	{
		e = readshort();
		ht_ent[i] = e;
		ht_a[i] = ht_fwas[i] = ht_fat[i] = ht_flong[i] = 0;
		ht_f[i] = -1;
		for (j = 0; j < wasn; j++)
			if (was[j] == e)
			{
				ht_a[i] = wasa[j];
				ht_f[i] = wf[j];
				ht_fwas[i] = wfw[j];
				ht_fat[i] = wfa[j];
				ht_flong[i] = wfl[j];
			}
	}
	ht_at = time;
}

// Is it sky that a line has run into here? (It counts as solid like any wall, so the only way
// to know is to look at what is painted on it. That is slow, and the same places come up all
// the time, so the answers are kept.)
#define SKY_KEPT 512
vector sky_at[SKY_KEPT];
float sky_is[SKY_KEPT];      // 0 = not asked yet, 1 = no, 2 = yes
float Sky_At(vector o)
{
	vector c = [floor(o_x / 32), floor(o_y / 32), floor(o_z / 32) + 0.5];
	float k = c_x * 7 + c_y * 31 + (c_z - 0.5) * 131;
	k = k - floor(k / SKY_KEPT) * SKY_KEPT;
	if (!sky_is[k] || sky_at[k] != c)
	{
		string t = getsurfacetexture(world, getsurfacenearpoint(world, o));
		sky_at[k] = c;
		sky_is[k] = 1 + (substring(t, 0, 3) == "sky");
	}
	return sky_is[k] == 2;
}

// Does something stand between this spot and the camera? That is
// something on the near side of it.
float Hunter_Covered(vector o)
{
	traceline(o, cam_origin, MOVE_NOMONSTERS, world);
	// In the open the camera hangs above the sky, and in a cave above the roof. Neither is
	// drawn from up there, so what is hit from below hides nothing.
	if (trace_fraction >= 1 || trace_startsolid || (!cam_first && trace_plane_normal_z <= -0.3))
		return FALSE;
	// The same for the sky that stands round the edge of the open country
	return cam_first || !Sky_At(trace_endpos);
}

// Is one of them this near?
float Hunters_Near(float far)
{
	float i;
	if (time > ht_at + 1 || ht_at > time + 1)
		return FALSE;
	for (i = 0; i < ht_n; i++)
		if ((float)getentity(ht_ent[i], GE_ACTIVE) && vlen((vector)getentity(ht_ent[i], GE_ORIGIN) - player_org) < far)
			return TRUE;
	return FALSE;
}

// A monster is hidden when neither its middle nor its head can be seen. One that is only
// out of the hero's sight, or in the dark, isn't: just what stands behind something.
float Hunter_Hidden(vector o)
{
	if (areas_n && !cam_first)
	{
		// Only what the hero could see from where they stand: not through a wall or a floor
		vector eye = player_org + '0 0 22';
		traceline(eye, o + '0 0 22', MOVE_NOMONSTERS, world);
		if (trace_fraction < 1)
			traceline(eye, o, MOVE_NOMONSTERS, world);
		return trace_fraction >= 1 && Storeys_Covered(o) && Storeys_Covered(o + '0 0 26');
	}
	return Hunter_Covered(o) && Hunter_Covered(o + '0 0 26');
}

// They are drawn by themselves into a picture as large as the screen, and only the edge
// of what is in it goes over the view (glsl/qdc_outline.glsl). Between placing the camera
// and putting anything else in the view: project() and unproject() go by the size of the
// picture drawn last, and that has to be the real one.
float ht_shown;

// Heroes that something stands in front of, in green, in every level: the player's own and their
// friends, also when no line runs between the two. Through a hero's own eyes only the friends.
// Each part of them is kept as it was drawn (Hero_Predraw), and drawn again here in the next frame.
#define COVER_MAX 40
entity cv_part[COVER_MAX];
float cv_n, cv_who[COVER_MAX];
float cv_a[64];                  // by player: how much of the outline there is
vector cv_was[64];
void Cover_Part(float who, entity from)
{
	if ((cam_first && who == player_localentnum) || cv_n >= COVER_MAX || who > 63 || from.alpha < 0.2)
		return;
	if (!cv_part[cv_n])
		cv_part[cv_n] = spawn();
	entity e = cv_part[cv_n];
	e.modelindex = from.modelindex;
	e.origin = from.origin;
	e.angles = from.angles;
	e.frame = from.frame;
	e.frame2 = from.frame2;
	e.lerpfrac = from.lerpfrac;
	e.scale = from.scale;
	cv_who[cv_n++] = who;
}
void Cover_Stood(float who, vector o)
{
	if (who < 64)
		cv_was[who] = o;
}
float Cover_Hides(vector o)
{
	if (areas_n && !cam_first)
		return Area_Hidden(o) || Storeys_Covered(o) || Storeys_Covered(o + '0 0 24');
	return Hunter_Covered(o) && Hunter_Covered(o + '0 0 26');
}
float Cover_Watch()
{
	float i, any = 0, seen = 0;
	vector o;
	for (i = 0; i < cv_n; i++)
	{
		float n = cv_who[i];
		if (n != seen)
		{
			seen = n;
			o = (n == player_localentnum) ? player_org : (vector)getentity(n, GE_ORIGIN);
			cv_a[n] = bound(0, cv_a[n] + (Cover_Hides(o) ? 1 : -1) * frametime * 5, 1);
			cv_was[n] = o - cv_was[n];                 // how far they came since then
			if (vlen(cv_was[n]) > 60)
				cv_was[n] = '0 0 0';
		}
		any += cv_a[n] > 0;
	}
	return any;
}
void Cover_Draw()
{
	float i;
	for (i = 0; i < cv_n; i++)
		if (cv_a[cv_who[i]] > 0)
		{
			entity e = cv_part[i];
			e.origin += cv_was[cv_who[i]];
			e.forceshader = shaderforname("qdc_xray");
			e.colormod = '0 1 0' * cv_a[cv_who[i]];
			addentity(e);
		}
}

void Hunters_View()
{
	float i, f, any = 0, green = Cover_Watch(), red = autocvar_qdc_xray && time <= ht_at + 1 && ht_at <= time + 1;
	ht_shown = FALSE;
	for (i = 0; i < ht_n && red; i++)
	{
		if (!(float)getentity(ht_ent[i], GE_ACTIVE))
			continue;
		// It fades in and out, so that nothing flickers at the edge of a wall
		ht_a[i] = bound(0, ht_a[i] + (Hunter_Hidden((vector)getentity(ht_ent[i], GE_ORIGIN)) ? 1 : -1) * frametime * 4, 1);
		any += (ht_a[i] > 0);
		// The engine moves a model smoothly from frame to frame, so its edge has to as well
		f = (float)getentity(ht_ent[i], GE_FRAME);
		if (f != ht_f[i])
		{
			ht_fwas[i] = (ht_f[i] < 0) ? f : ht_f[i];
			ht_flong[i] = bound(0.01, time - ht_fat[i], 0.3);
			ht_f[i] = f;
			ht_fat[i] = time;
		}
	}
	if (!any && !green)
	{
		cv_n = 0;
		return;
	}
	if (!ht_draw)
		ht_draw = spawn();

	vector eye = (vector)getproperty(VF_ORIGIN), ang = (vector)getproperty(VF_ANGLES), fov = (vector)getproperty(VF_FOV);
	vector scr = (vector)getproperty(VF_SCREENPSIZE);
	float near = (float)getproperty(VF_MINDIST);
	scr_z = 0;
	ht_shown = TRUE;
	setproperty(VF_RT_DESTCOLOUR, "qdc_hunt", 1f, scr);
	setproperty(VF_RT_DEPTH, "qdc_hunt_d", 5f, scr);
	setproperty(VF_DRAWWORLD, 0);
	setproperty(VF_MIN, '0 0 0');
	setproperty(VF_SIZE, scr);
	drawfill('0 0 0', scr, '0 0 0', 1, 0);
	entity e = ht_draw;
	e.forceshader = shaderforname("qdc_xray");
	Cover_Draw();
	cv_n = 0;
	for (i = 0; i < ht_n && red; i++)
	{
		float n = ht_ent[i];
		if (ht_a[i] <= 0 || !(float)getentity(n, GE_ACTIVE))
			continue;
		e.modelindex = (float)getentity(n, GE_MODELINDEX);
		if (!e.modelindex)
			continue;
		e.origin = (vector)getentity(n, GE_ORIGIN);
		e.angles = (vector)getentity(n, GE_ANGLES);
		e.frame = ht_f[i];
		e.frame2 = ht_fwas[i];
		e.lerpfrac = bound(0, 1 - (time - ht_fat[i]) / ht_flong[i], 1);
		e.skin = (float)getentity(n, GE_SKIN);
		e.scale = (float)getentity(n, GE_SCALE);
		e.colormod = '1 0 0' * ht_a[i];
		addentity(e);
	}
	renderscene();
	setproperty(VF_RT_DEPTH, "");
	setproperty(VF_RT_DESTCOLOUR, "");

	// The camera as it was
	clearscene();
	setproperty(VF_MINDIST, near);
	setproperty(VF_FOV, fov);
	setproperty(VF_ORIGIN, eye);
	setproperty(VF_ANGLES, ang);
	setproperty(VF_DRAWCROSSHAIR, FALSE);
	setproperty(VF_DRAWENGINESBAR, FALSE);
}

void Hunters_Edge(float w, float h)
{
	vector scr = (vector)getproperty(VF_SCREENPSIZE);
	if (ht_shown)
		drawpic('0 0 0', "qdc_outline", [w, h, 0], '1 1 1', max(1.5, scr_y / 480) / 10, 0);
}

void Signs_Draw()
{
	Marks_Draw();
	Signs_World();
	Down_World();
}
