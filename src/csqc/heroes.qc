// heroes.qc
// The heroes. The server only says where they are, what they hold and when a
// swing starts (Hero_Send in ssqc/skills.qc); the bodies, the weapons and all
// their movement are drawn here, at the screen's own rate.
//
// A hero is a chest-and-arms model on top of a legs model, so they can run
// one way while they swing another. heroanims.qc (written by
// tools/make_heroes.py) says where both hands are in every frame, and that is
// where the weapons go.

float ranger_ok;       // ranger.qc has made models out of the original ranger
#define MASK_QDC 4    // our own draw mask, for everything the server doesn't draw itself

// What the server's stand-in model is showing: its frame number is a state.
#define HS_OK     0
#define HS_FROZEN 1      // hit stop: hold the swing where it is
#define HS_AIR    2
#define HS_PAIN   3
#define HS_DEAD   4
#define HS_DASH   5

// Leg frames
#define LEG_STAND 0
#define LEG_RUN   1
#define LEG_AIR   13
#define LEG_STEP  14      // 14 right foot forward, 15 left, 16 low and wide
#define LEG_DASH  17
#define LEG_DIE   18

.float hv_ent, hv_class, hv_swing, hv_hand, hv_time;
.float hv_main, hv_mainlook, hv_off, hv_offlook, hv_found;
.float hv_k;                    // how far through the swing: 0 to 1, and on
.float hv_rested;               // the swing began from standing, not from the one before
.float hv_spin, hv_blades, hv_nblade;
.float hv_dead, hv_painat, hv_state, hv_phase, hv_seen, hv_yaw, hv_legyaw, hv_airk, hv_runk;
.vector hv_vel, hv_was;
.vector hv_at;                  // roughly where they are, however far away
.float hv_buffs;                // BUFF_*: what is helping them just now
.float hv_health, hv_level;      // out of 100, and what they have learned
.float hv_grafts;               // what has been sewn onto them, packed (shared/grafts.qc)
void Graft_Hero(entity body, float pack, float bones, float sc, float a, float inview, vector hand);

string Weapon_Model(float b)
{
	switch (b)
	{
	case 1: return "progs/qdc_cleaver.mdl";
	case 2: return "progs/qdc_sword.mdl";
	case 3: return "progs/qdc_axe.mdl";
	case 4: return "progs/qdc_mace.mdl";
	case 5: return "progs/qdc_staff.mdl";
	case 6: return "progs/qdc_caster.mdl";
	case 13: return "progs/qdc_hellblade.mdl";
	case 14: return "progs/qdc_stormrod.mdl";
	case 15: return "progs/qdc_repeater.mdl";
	case 16: return "progs/qdc_glauncher.mdl";
	case 17: return "progs/qdc_nailgun.mdl";
	case 18: return "progs/qdc_rlauncher.mdl";
	case FOUND_SHOTGUN: return "progs/qdc_shotgun.mdl";
	case 40: return "progs/qdc_runeaxe.mdl";
	case 41: return "progs/qdc_runesword.mdl";
	case 42: return "progs/qdc_runestaff.mdl";
	case 43: return "progs/qdc_whalebow.mdl";
	}
	return "";
}

// How far the end of a weapon is from the hand
float Weapon_Length(float b)
{
	if (b == 13) return 56;
	if (b == 41) return 50;
	if (b == 2) return 43;
	if (b == 3 || b == 4 || b == 40) return 36;
	return 32;
}

// "look" is the rarity, plus 4 for fire, 8 for cold, 12 for poison.
vector Weapon_Tint(float look)
{
	float r = look % 4, el = floor(look / 4);
	vector v = '1 1 1';
	if (r == 1) v = '0.85 0.98 1.3';
	if (r == 2) v = '1.2 0.82 1.35';
	if (r == 3) v = '1.55 1.2 0.65';
	if (el == 1) v = [v_x * 1.5, v_y * 0.85, v_z * 0.5];
	if (el == 2) v = [v_x * 0.6, v_y * 1.0, v_z * 1.6];
	if (el == 3) v = [v_x * 0.75, v_y * 1.2, v_z * 0.7];
	return v;
}

vector Weapon_Glow(float look)
{
	float el = floor(look / 4);
	if (el == 1) return '1 0.42 0.1';
	if (el == 2) return '0.3 0.6 1';
	if (el == 3) return '0.4 0.75 0.25';
	if ((look % 4) == 3) return '1 0.7 0.25';
	return '0.55 0.6 0.7';
}

string Hero_Class(float c)
{
	if (c == 1) return "warden";
	if (c == 2) return "hexblade";
	if (c == 3) return "voidcaller";
	if (c == 4) return "stalker";
	return "wanderer";
}

// part: "" for chest and arms, "_l" for legs, "_a" for forearms alone.
// The ones in data/ have the original ranger in them (ranger.qc).
string Hero_Model(float c, string part)
{
	if (ranger_ok)
		return strcat("data/qdc_", Hero_Class(c), part, ".iqm");
	return strcat("progs/qdc_", Hero_Class(c), part, ".mdl");
}

// First frame of the set of moves for what is in the hands.
float Hero_Set(float c, float main, float off)
{
	if (c == 3) return HA_STAFF;
	if (c == 4) return HA_GUN;
	if (off) return HA_DUAL;
	if (main == 3 || main == 13 || main == 40 || main == 41) return HA_TWO;
	return HA_ONE;
}

// Models only carry the sets their class uses.
float Hero_Local(float c, float f)
{
	if (f < HA_ONE)
		return f;
	if (c == 3) return f - (HA_STAFF - HA_ONE);
	if (c == 4) return f - (HA_GUN - HA_ONE);
	return f;
}

// First person: the hero's own arms and weapons are drawn in front of the eyes.
// hv_view is set meanwhile, and places are measured from the eye: x ahead,
// y left, z up.
float hv_view;
vector Hero_ViewPoint(vector p)
{
	return hv_view ? cam_origin + cam_fwd * p_x - cam_right * p_y + cam_up * p_z : p;
}

void Hero_ViewEnt(entity e, vector fwd, vector up)
{
	e.renderflags = hv_view ? RF_DEPTHHACK : 0;
	if (!hv_view)
		return;
	e.origin = Hero_ViewPoint(e.origin);
	e.angles = vectoangles(Hero_ViewPoint(fwd) - cam_origin, Hero_ViewPoint(up) - cam_origin);
}

// Draw a model for this frame only.
entity hv_tmp;
void Hero_Part(string mdl, vector o, vector ang, float sc, vector tint, float a)
{
	entity e = hv_tmp;
	if (!e)
		e = hv_tmp = spawn();
	setmodel(e, mdl);
	e.scale = sc;
	e.origin = o;
	e.angles = ang;
	e.colormod = tint;
	e.alpha = a;
	e.effects = EF_FULLBRIGHT;
	addentity(e);
}

entity hv_body;
float hv_who;                  // whose parts are being drawn in the world, 0 = nobody's (a screen)
void Cover_Part(float who, entity from);       // signs.qc
void Cover_Stood(float who, vector o);
float hv_show;                 // on the character screen: no world, so no light but their own
void Hero_Half(string mdl, float fa, float fb, float lf, vector o, float yaw, float sc, vector tint, float a)
{
	entity e = hv_body;
	if (!e)
		e = hv_body = spawn();
	setmodel(e, mdl);
	e.frame = fa;
	e.frame2 = fb;
	e.lerpfrac = lf;
	e.origin = o;
	e.angles = [0, yaw, 0];
	e.scale = sc;
	e.colormod = tint * 0.62;
	e.alpha = a;
	e.drawflags = 6;          // add some light of their own: heroes must never be lost in the dark
	e.abslight = 0.12;
	if (hv_show)
	{
		e.colormod = tint * 1.5;
		e.abslight = 1;
	}
	Hero_ViewEnt(e, [cos(yaw * M_PI / 180), sin(yaw * M_PI / 180), 0], '0 0 1');
	addentity(e);
	if (hv_who)
		Cover_Part(hv_who, e);
}

// Where a hand's weapon is between two frames, turned to face yaw.
vector hw_org, hw_fwd, hw_left;
void Hero_Hand(float hand, float fa, float fb, float lf, float yaw, float sc)
{
	float i = fa * 2 + hand, j = fb * 2 + hand, c = cos(yaw * M_PI / 180), s = sin(yaw * M_PI / 180);
	vector o = ha_org[i] * (1 - lf) + ha_org[j] * lf;
	vector f = normalize(ha_fwd[i] * (1 - lf) + ha_fwd[j] * lf);
	vector l = ha_left[i] * (1 - lf) + ha_left[j] * lf;
	hw_org = [o_x * c - o_y * s, o_x * s + o_y * c, o_z] * sc;
	hw_fwd = [f_x * c - f_y * s, f_x * s + f_y * c, f_z];
	hw_left = [l_x * c - l_y * s, l_x * s + l_y * c, l_z];
}

entity hv_wep;
float hv_dim;                  // on the title screen: weapons lit by what is there, this strongly
void Hero_Weapon(float base, float look, float hand, float fa, float fb, float lf, vector o, float yaw, float sc, float a)
{
	string mdl = Weapon_Model(base);
	if (mdl == "")
		return;
	if (getstatf(STAT_QDC_TAVERN) && !hv_dim && (hv_view || (o_x > TAVERN_X1 && o_x < TAVERN_X2 && o_y > TAVERN_Y1 && o_y < TAVERN_Y2)))
		return;                 // Osric is looking after it
	Hero_Hand(hand, fa, fb, lf, yaw, sc);
	entity e = hv_wep;
	if (!e)
		e = hv_wep = spawn();
	setmodel(e, mdl);
	e.origin = o + hw_org;
	e.angles = vectoangles(hw_fwd, crossproduct(hw_fwd, hw_left));
	e.scale = sc * 1.08;
	e.colormod = Weapon_Tint(look) * (hv_dim ? hv_dim : 0.85);
	e.alpha = a;
	e.effects = hv_dim ? 0 : EF_FULLBRIGHT;
	e.drawflags = hv_dim ? 6 : 0;
	e.abslight = hv_dim ? 0.3 : 0;
	Hero_ViewEnt(e, hw_fwd, crossproduct(hw_fwd, hw_left));
	addentity(e);
	if (hv_who)
		Cover_Part(hv_who, e);
	if (look >= 3)
		dynamiclight_add(Hero_ViewPoint(o + hw_org + hw_fwd * 24), 70 + 12 * sin(time * 9), Weapon_Glow(look) * 0.7);
}

float hp_a, hp_b, hp_lf;          // the pose: from this frame, to this one, this far
void Pose(float a, float b, float lf)
{
	hp_a = a;
	hp_b = b;
	hp_lf = bound(0, lf, 1);
}

float Smooth(float a, float b, float x)
{
	x = bound(0, (x - a) / (b - a), 1);
	return x * x * (3 - 2 * x);
}

// Frames of the swing in progress
float hs_first, hs_count;
void Hero_SwingFrames(entity e, float set)
{
	hs_first = set + HA_STANDN + HA_RUNN;
	hs_count = HA_QUICKN;
	if (e.hv_hand == 2) hs_first += HA_QUICKN;
	if (e.hv_hand == 3) { hs_first += HA_QUICKN * 2; hs_count = HA_HEAVYN; }
	if (e.hv_hand == 4) { hs_first = HA_LAUNCH; hs_count = HA_LAUNCHN; }
	if (e.hv_hand == 5) { hs_first = HA_CAST; hs_count = HA_CASTN; }
}

void Hero_SwingPose(entity e, float k, float rest)
{
	float p = bound(0, k, 1) * (hs_count - 1);
	if (k < 0.16 && e.hv_rested && e.hv_hand <= 3)
		Pose(rest, hs_first + ceil(0.16 * (hs_count - 1)), k / 0.16);      // straight from standing into the wind-up
	else if (k > 1)
		Pose(hs_first + hs_count - 1, rest, Smooth(1.12, 1.7, k));
	else
		Pose(hs_first + floor(p), hs_first + min(hs_count - 1, floor(p) + 1), p - floor(p));
}

// A smear of light behind a weapon that is moving fast.
void Hero_Trail(entity e, float hand, float len, vector tint, vector o, float yaw, float sc)
{
	float i, n = 9, a, k;
	vector ta, tb, pa = '0 0 0', pb = '0 0 0', col = tint;
	float pw = 0;
	for (i = 0; i < n; i++)
	{
		k = e.hv_k - i * 0.02;
		if (k < 0.2 || k > 0.62)
		{
			pw = 0;
			continue;
		}
		float p = k * (hs_count - 1);
		Hero_Hand(hand, hs_first + floor(p), hs_first + min(hs_count - 1, floor(p) + 1), p - floor(p), yaw, sc);
		ta = Hero_ViewPoint(o + hw_org + hw_fwd * len * 0.45 * sc);
		tb = Hero_ViewPoint(o + hw_org + hw_fwd * len * 1.06 * sc);
		a = (1 - i / n) * 0.5;
		if (pw)
		{
			R_BeginPolygon("qdc_trail", 1);
			R_PolygonVertex(pa, '0 0 0', col, 0);
			R_PolygonVertex(pb, '1 0 0', col, pw);
			R_PolygonVertex(tb, '1 1 0', col, a);
			R_PolygonVertex(ta, '0 1 0', col, 0);
			R_EndPolygon();
			R_BeginPolygon("qdc_trail", 1);
			R_PolygonVertex(ta, '0 1 0', col, 0);
			R_PolygonVertex(tb, '1 1 0', col, a);
			R_PolygonVertex(pb, '1 0 0', col, pw);
			R_PolygonVertex(pa, '0 0 0', col, 0);
			R_EndPolygon();
		}
		pa = ta;
		pb = tb;
		pw = a;
	}
}

// The light a hero carries. It hangs above and a little behind, so that they
// and everything around them throw shadows outward (shadows.qc).
float light_flick;
void Hero_Light(entity e, vector o, float state)
{
	vector c = '2 1 0.5';
	if (e.hv_class == 2) c = '3 0.5 0.5';
	else if (e.hv_class == 3) c = '0.55 0.55 3';
	float lv = getstatf(STAT_QDC_LEVEL);
	if (Place_North(lv))
		c = (c + '0.5 0.5 0.6') * ((lv == PLACE_RIME) ? 0.42 : 0.62);         // snow throws it all back
	light_flick = 7 + 2.5 * sin(time * 5.3) + 1.5 * sin(time * 8.9);      // it breathes; it doesn't flicker
	float mine = (e.hv_ent == player_localentnum);
	if (autocvar_qdc_shadows > 1 && mine && state != HS_DEAD && !cam_first
		&& Shadow_Lamp(o + '-54 40 112', 320 + light_flick, c * 0.52))
		return;
	dynamiclight_add(o, 205 + light_flick, c);
}

float Turn_To(float from, float to, float amount)
{
	float d = anglemod(to - from + 180) - 180;
	return from + d * bound(0, amount, 1);
}

// A thin ring on the floor under whoever has something helping them.
void Hero_Aura(entity e, vector o)
{
	vector c = '0 0 0';
	if (e.hv_buffs & BUFF_CRY) c = '1.3 0.6 0.15';
	if (e.hv_buffs & BUFF_PACK) c = '0.45 1 0.35';
	if (e.hv_buffs & BUFF_BLOOD) c = '1.3 0.12 0.08';
	if (e.hv_buffs & BUFF_OATH) c = '1 0.9 0.6';
	if (c == '0 0 0' || (cam_first && e.hv_ent == player_localentnum))
		return;
	Hero_Part("progs/qdc_ring.mdl", o - '0 0 21', [0, time * 40, 0], 1.9 + 0.1 * sin(time * 4), c, 0.42);
}

void Water_Wade(vector feet);  // water.qc
float Hero_Predraw()
{
	entity e = self;
	if (!(float)getentity(e.hv_ent, GE_ACTIVE) || (float)getentity(e.hv_ent, GE_MODELINDEX) != getmodelindex("progs/qdc_hero.mdl"))
		return PREDRAW_NEXT;
	vector o = (vector)getentity(e.hv_ent, GE_ORIGIN), an = (vector)getentity(e.hv_ent, GE_ANGLES), tint = (vector)getentity(e.hv_ent, GE_COLORMOD);
	float state = (float)getentity(e.hv_ent, GE_FRAME), sc = (float)getentity(e.hv_ent, GE_SCALE);
	if (e.hv_ent == player_localentnum)
		o = player_org;
	Water_Wade(o - '0 0 24');
	if (!sc)
		sc = 1;
	if (tint == '0 0 0')
		tint = '1 1 1';

	// How are they moving?
	float dt = bound(0.001, time - e.hv_seen, 0.1);
	vector moved = o - e.hv_was;
	if (time - e.hv_seen > 0.3 || vlen(moved) > 120)
	{
		moved = '0 0 0';
		e.hv_vel = '0 0 0';
		e.hv_yaw = an_y;
		e.hv_legyaw = an_y;
	}
	if (time != e.hv_seen)
	{
		e.hv_vel += (moved * (1 / dt) - e.hv_vel) * min(1, dt * 14);
		e.hv_was = o;
		e.hv_seen = time;
	}
	else
		dt = 0;
	vector v = e.hv_vel;
	v_z = 0;
	float speed = vlen(v);
	if (state != e.hv_state)
	{
		if (state == HS_DEAD) e.hv_dead = time;
		if (state == HS_PAIN) e.hv_painat = time;
		e.hv_state = state;
	}
	float running = (speed > 34 && state != HS_DEAD);
	e.hv_runk = bound(0, e.hv_runk + (running ? dt : -dt) * 8, 1);
	e.hv_airk = bound(0, e.hv_airk + ((state == HS_AIR) ? dt : -dt) * 9, 1);
	if (state != HS_FROZEN)
		e.hv_k += dt / max(0.05, e.hv_time);

	float spinning = (time < e.hv_spin && state != HS_DEAD);
	float swinging = (e.hv_k < 1 && state != HS_DEAD);
	float yaw = spinning ? time * 1100 : Turn_To(e.hv_yaw, an_y, dt * (swinging ? 30 : 16));
	e.hv_yaw = yaw;

	// Legs: which way do they run? Backwards is a way too.
	float back = 1, to = yaw;
	if (running)
	{
		to = vectoyaw(v);
		if (!spinning)
		{
			float d = anglemod(to - yaw + 180) - 180;
			if (fabs(d) > 105)
			{
				back = -1;
				to += 180;
				d = anglemod(to - yaw + 180) - 180;
			}
			to = yaw + bound(-75, d, 75);
		}
	}
	else if (spinning)
		to = e.hv_legyaw;
	e.hv_legyaw = Turn_To(e.hv_legyaw, to, dt * 14);
	e.hv_phase += speed * dt * back / 84;          // one full stride every 84 units
	e.hv_phase -= floor(e.hv_phase);

	float set = Hero_Set(e.hv_class, e.hv_main, e.hv_off);
	float rp = e.hv_phase * HA_RUNN, rest, dual = (e.hv_off > 0);
	float ri = floor(rp);
	Hero_SwingFrames(e, set);

	// Upper half
	if (e.hv_runk > 0.5)
		rest = set + HA_STANDN + ri % HA_RUNN;
	else
		rest = set + floor(time * 6) % HA_STANDN;
	if (state == HS_DEAD)
	{
		float dk = bound(0, (time - e.hv_dead) / 0.9, 1) * (HA_DIEN - 1);
		Pose(HA_DIE + floor(dk), HA_DIE + min(HA_DIEN - 1, floor(dk) + 1), dk - floor(dk));
	}
	else if (spinning)
		Pose(HA_SPIN, HA_SPIN, 0);
	else if (state == HS_DASH)
		Pose(HA_DASH, HA_DASH, 0);
	else if (e.hv_k < 1.7)
		Hero_SwingPose(e, e.hv_k, rest);
	else if (time < e.hv_painat + 0.3)
	{
		float pk = (time - e.hv_painat) / 0.3 * (HA_PAINN - 1);
		Pose(HA_PAIN + floor(pk), HA_PAIN + min(HA_PAINN - 1, floor(pk) + 1), pk - floor(pk));
	}
	else if (e.hv_runk >= 1)
		Pose(rest, set + HA_STANDN + (ri + 1) % HA_RUNN, rp - ri);
	else if (e.hv_runk > 0)
		Pose(set + floor(time * 6) % HA_STANDN, set + HA_STANDN + ri % HA_RUNN, e.hv_runk);
	else
		Pose(rest, set + (floor(time * 6) + 1) % HA_STANDN, time * 6 - floor(time * 6));

	// Lower half
	float la = LEG_STAND, lb = LEG_STAND, lf = 0, drop = 0;
	if (state == HS_DEAD)
	{
		lf = bound(0, (time - e.hv_dead) / 0.9, 1) * (HA_DIEN - 1);
		la = LEG_DIE + floor(lf);
		lb = LEG_DIE + min(HA_DIEN - 1, floor(lf) + 1);
		lf -= floor(lf);
	}
	else if (e.hv_airk > 0)
	{
		la = running ? LEG_RUN + floor(e.hv_phase * HA_LEGRUNN) : LEG_STAND;
		lb = LEG_AIR;
		lf = e.hv_airk;
	}
	else if (state == HS_DASH)
		la = lb = LEG_DASH;
	else if (running)
	{
		lf = e.hv_phase * HA_LEGRUNN;
		la = LEG_RUN + floor(lf) % HA_LEGRUNN;
		lb = LEG_RUN + (floor(lf) + 1) % HA_LEGRUNN;
		lf -= floor(lf);
		if (e.hv_runk < 1)
			la = LEG_STAND, lf = e.hv_runk;
	}
	else if (e.hv_k < 1.7)
	{
		// Step into the swing.
		lb = LEG_STEP + ((e.hv_hand >= 3) ? 2 : e.hv_hand - 1);
		if (e.hv_hand == 1 && !dual && set != HA_GUN)
			lb = LEG_STEP;
		lf = Smooth(0.12, 0.34, e.hv_k) * (1 - Smooth(0.7, 1.4, e.hv_k)) * ((set == HA_GUN || e.hv_hand >= 4) ? 0.55 : 1);
		drop = ha_drop[lb - LEG_STEP + ((e.hv_class == 3) ? 4 : 0) + (ranger_ok ? 8 : 0)] * lf;
	}
	float bob = (running && state != HS_AIR) ? fabs(sin(e.hv_phase * M_PI * 2)) * 1.6 - 0.8 : 0;
	o_z -= drop * sc;

	// Their own light falls on them first: ease it off where it's bright already.
	vector li = getlight(o);
	tint *= bound(0.4, 150 / max(1, max(li_x, li_y, li_z)), 1.1);
	if (e.hv_class == 3)
		tint = [tint_x * 1.2, tint_y, tint_z * 0.85];      // their own light is blue
	float ba = 1;
	if (state != HS_DEAD)
	{
		// What is helping them shows on them, a little.
		float bb = 0.5 + 0.5 * sin(time * 5);
		float calm = (tint_x < 3);       // not in the white of a blow
		if (calm && (e.hv_buffs & BUFF_OATH)) tint = tint * 0.8 + '0.42 0.4 0.32' * (0.7 + bb * 0.5);
		if (calm && (e.hv_buffs & BUFF_CRY)) tint = tint + '0.3 0.14 0' * bb;
		if (calm && (e.hv_buffs & BUFF_BLOOD)) tint = [tint_x * 1.25 + 0.25 * bb, tint_y * 0.7, tint_z * 0.7];
		if (e.hv_buffs & BUFF_SHROUD)
		{
			ba = (e.hv_ent == player_localentnum) ? 0.34 + 0.06 * bb : 0.22;
			tint = tint * 0.7;
		}
		Hero_Aura(e, o);
	}
	hv_who = e.hv_ent;
	Cover_Stood(hv_who, o);
	string top = Hero_Model(e.hv_class, ""), low = Hero_Model(e.hv_class, "_l");
	vector uo = o + [0, 0, bob * sc];
	float i, r, a;
	vector d2;
	if ((state == HS_DASH || spinning) && !(cam_first && e.hv_ent == player_localentnum))
	{
		// Afterimages
		for (i = 1; i <= 3 && !spinning; i++)
		{
			d2 = o - normalize(v) * 16 * i;
			Hero_Half(low, la, lb, lf, d2, e.hv_legyaw, sc, tint, 0.45 - i * 0.12);
			Hero_Half(top, Hero_Local(e.hv_class, hp_a), Hero_Local(e.hv_class, hp_b), hp_lf, d2, yaw, sc, tint, 0.45 - i * 0.12);
		}
	}
	if (cam_first && e.hv_ent == player_localentnum)
	{
		// Our own eyes: arms and weapons in front of us, swaying as we walk.
		hv_view = TRUE;
		sc = 1;
		tint = [min(tint_x, 1.3), min(tint_y, 1.3), min(tint_z, 1.3)];      // no white flash in your face
		yaw = spinning ? time * 1100 : 0;
		uo = (e.hv_class == 4) ? '11 -1 -22' : '7 0 -17';         // where the chest hangs from the eye
		if (ranger_ok)
			uo += (e.hv_class == 4) ? '5 0 0' : '5 0 -4';             // he has thicker arms
		uo += [0, sin(e.hv_phase * M_PI * 2) * 0.8 * e.hv_runk, fabs(cos(e.hv_phase * M_PI * 2)) * 0.9 * e.hv_runk];
	}
	else
		Hero_Half(low, la, lb, lf, o, e.hv_legyaw, sc, tint, ba);
	Hero_Half(hv_view ? Hero_Model(e.hv_class, "_a") : top, Hero_Local(e.hv_class, hp_a), Hero_Local(e.hv_class, hp_b), hp_lf, uo, yaw, sc, tint, ba);

	if (e.hv_grafts)
	{
		Hero_Hand(1, hp_a, hp_b, hp_lf, yaw, sc);
		Graft_Hero(hv_body, e.hv_grafts, ranger_ok, sc, ba, hv_view, Hero_ViewPoint(uo + hw_org));
	}
	if (e.hv_hand == 4 && e.hv_k < 1.4)            // the launcher off their back
		Hero_Weapon(e.hv_found, 0, 0, hp_a, hp_b, hp_lf, uo, yaw, sc, 1);
	else
	{
		Hero_Weapon(e.hv_main, e.hv_mainlook, 0, hp_a, hp_b, hp_lf, uo, yaw, sc, ba);
		if (e.hv_off)
			Hero_Weapon(e.hv_off, e.hv_offlook, 1, hp_a, hp_b, hp_lf, uo, yaw, sc, ba);
		if (swinging && !spinning && !getstatf(STAT_QDC_TAVERN) && e.hv_hand <= 3 && e.hv_class != 4 && e.hv_class != 3)
		{
			if (e.hv_hand != 2 || !dual)
				Hero_Trail(e, 0, Weapon_Length(e.hv_main), Weapon_Glow(e.hv_mainlook), uo, yaw, sc);
			if (dual && e.hv_hand >= 2)
				Hero_Trail(e, 1, Weapon_Length(e.hv_off), Weapon_Glow(e.hv_offlook), uo, yaw, sc);
		}
	}
	if (spinning)
	{
		// The weapons smear into a ring.
		for (i = 1; i < 6; i++)
		{
			a = yaw - i * 14;
			Hero_Weapon(e.hv_main, e.hv_mainlook % 4 % 3, 0, HA_SPIN, HA_SPIN, 0, uo, a, sc, 0.7 - i * 0.12);
			if (e.hv_off)
				Hero_Weapon(e.hv_off, e.hv_offlook % 4 % 3, 1, HA_SPIN, HA_SPIN, 0, uo, a, sc, 0.7 - i * 0.12);
		}
	}
	hv_view = FALSE;
	hv_who = 0;
	Hero_Light(e, o, state);
	if (time < e.hv_blades && state != HS_DEAD)
	{
		r = 74 + 14 * sin(time * 2.1);
		float grow = min(1, (e.hv_blades - time) * 2);
		for (i = 0; i < e.hv_nblade; i++)
		{
			a = time * 260 + i * 360 / e.hv_nblade;
			d2 = [cos(a * M_PI / 180), sin(a * M_PI / 180), 0];
			Hero_Part("progs/qdc_sword.mdl", o + d2 * r + [0, 0, 4 + 5 * sin(time * 3 + i)], [0, a + 72, 0], 1.5 * grow, '2.6 1.1 0.35', 1);
		}
		dynamiclight_add(o, 220, '1.4 0.5 0.15');
	}
	return PREDRAW_NEXT;
}

// Where a hero is, near or far.
vector Hero_Where(entity e)
{
	if (e.hv_ent == player_localentnum)
		return player_org;
	return (float)getentity(e.hv_ent, GE_ACTIVE) ? (vector)getentity(e.hv_ent, GE_ORIGIN) : e.hv_at;
}

void Hero_Update(float isnew)
{
	self.hv_ent = readshort();
	self.hv_class = readbyte();
	self.hv_main = readbyte();
	self.hv_mainlook = readbyte();
	self.hv_off = readbyte();
	self.hv_offlook = readbyte();
	self.hv_found = readbyte();
	float n = readbyte();
	self.hv_hand = readbyte();
	self.hv_time = readbyte() / 50;
	if (n != self.hv_swing || isnew)
	{
		self.hv_swing = n;
		self.hv_rested = (self.hv_k > 1.15);
		self.hv_k = isnew ? 10 : 0;
	}
	self.hv_spin = time + readbyte() / 25;
	self.hv_blades = time + readbyte() / 20;
	self.hv_nblade = readbyte();
	self.hv_grafts = readshort();
	self.hv_health = readbyte();
	self.hv_level = readbyte();
	self.hv_buffs = readbyte();
	self.hv_at_x = readshort();
	self.hv_at_y = readshort();
	if (isnew)
	{
		self.classname = "heroview";
		self.drawmask = MASK_QDC;
		self.predraw = Hero_Predraw;
	}
}
