// horrors.qc
// The boss of the last level is different every time. One time in eight it is
// the Furnace God (boss.qc). Otherwise a horror is put together on the spot:
//
//   the Colossus     a giant with other monsters growing out of its shoulders
//   the Procession   a long worm made of monsters following each other
//   the Watcher      an enormous eye hanging in the air, with smaller things around it
//   the Choir        rings of heads and torsos turning about a mouth
//   the Broodmother  a crab the size of a house with her children on her back
//   the Hanging Tree what it says, and what hangs from it is still moving
//   the Carrion Heap mouths, arms and eyes growing out of one slope of flesh
//
// Its parts, colours, name and four attacks (from powers.qc) are all rolled.
// The thing you hit is "boss", a box on the floor; everything you see is
// spread around it by Horror_Pose, twenty times a second.

#define HZ_COLOSSUS 1
#define HZ_SNAKE 2
#define HZ_WATCHER 3
#define HZ_CHOIR 4
#define HZ_CRAB 5
#define HZ_TREE 6
#define HZ_HEAP 7

.entity hz_next;            // parts, in a list from the boss
.vector hz_at;              // where it sits: forwards, right, up
.vector hz_turn;            // its angles, added to the boss's
.float hz_first, hz_count, hz_rate;   // its animation
.float hz_orbit;            // degrees a second it travels around the boss
.float hz_bob;              // how far it moves up and down
.float hz_seed;
.float hz_seg;              // a link of the worm: how far behind the head
.float hz_attf, hz_attn;    // frames of the big body when it attacks
.float hz_act;              // when that began
.float hz_speed, hz_hop, hz_hopnext;
.vector hz_home, hz_goal, hz_hopfrom;
.float hz_p1, hz_p2, hz_p3, hz_p4;
.float hz_lift;                                // off the floor, or under it: halls.qc
.float hz_lost, hz_spit, hz_call, hz_wrath;

.float stomp_at;
.float gt_mode, gt_next;     // what it does with the whole hall: halls.qc
#define HZ_PATH 200
vector hz_path[HZ_PATH];
float hz_pathn;

float hzm_first, hzm_count;
string Horror_Model(float k)
{
	hzm_first = 0;
	hzm_count = 1;
	switch (k)
	{
	case 1: hzm_count = 8; return "progs/soldier.mdl";
	case 2: hzm_count = 9; return "progs/knight.mdl";
	case 3: hzm_count = 9; return "progs/hknight.mdl";
	case 4: hzm_count = 9; return "progs/ogre.mdl";
	case 5: hzm_count = 13; return "progs/demon.mdl";
	case 6: hzm_count = 17; return "progs/shambler.mdl";
	case 7: hzm_count = 15; return "progs/zombie.mdl";
	case 8: hzm_count = 15; return "progs/wizard.mdl";
	case 9: hzm_first = 23; hzm_count = 12; return "progs/shalrath.mdl";
	case 10: hzm_count = 7; return "progs/enforcer.mdl";
	case 11: hzm_count = 8; return "progs/qdc_husk.mdl";
	case 12: hzm_count = 8; return "progs/qdc_marine.mdl";
	case 13: hzm_count = 8; return "progs/qdc_floater.mdl";
	}
	hzm_count = 8;
	return "progs/qdc_crab.mdl";
}

vector Horror_Tint()
{
	float r = floor(random() * 7);
	if (r == 0) return '1.5 0.6 0.55';
	if (r == 1) return '0.65 1.25 0.7';
	if (r == 2) return '0.75 0.75 1.6';
	if (r == 3) return '1.4 1.2 0.6';
	if (r == 4) return '1.2 0.65 1.4';
	if (r == 5) return '0.8 1.2 1.3';
	return '1.1 1 0.95';
}

string Horror_Name(float k)
{
	string a, b = "";
	a = strcat(
		substring("Gor Ul  Nyx Yog Vho Xet Mor Azh Sha Kth Ol  Dro ", floor(random() * 12) * 4, 3),
		substring("ghast gaur  thulu rimmogsothat'loth azzar oghra ", floor(random() * 8) * 6, 6));
	a = strreplace(" ", "", a);
	switch (k)
	{
	case HZ_COLOSSUS: b = (random() < 0.5) ? "of Many Hands" : "the Stitched"; break;
	case HZ_SNAKE: b = (random() < 0.5) ? "the Procession" : "Who Goes in File"; break;
	case HZ_WATCHER: b = (random() < 0.5) ? "the Unblinking" : "Who Saw the Stars Fall"; break;
	case HZ_CHOIR: b = (random() < 0.5) ? "the Choir" : "of a Hundred Mouths"; break;
	case HZ_CRAB: b = (random() < 0.5) ? "the Broodmother" : "Mother of Claws"; break;
	case HZ_TREE: b = (random() < 0.5) ? "the Hanging Tree" : "the Red Orchard"; break;
	case HZ_HEAP: b = (random() < 0.5) ? "the Carrion Heap" : "Who Is Never Full"; break;
	default: return "The Furnace God";
	}
	return strcat(a, " ", b);
}

// ---------------------------------------------------------------------------
// Parts
// ---------------------------------------------------------------------------
entity Horror_Part(string mdl, float first, float count, vector at, vector turn, float sc)
{
	entity e = spawn();
	e.classname = "horrorpart";
	setmodel(e, mdl);
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NONE;
	e.pvsflags = PVSF_IGNOREPVS;
	e.hz_at = at;
	e.hz_turn = turn;
	e.hz_first = first;
	e.hz_count = count;
	e.hz_rate = 7 + random() * 3;
	e.hz_seed = random() * 50;
	e.scale = sc;
	e.colormod = e.qdc_tint = boss.qdc_tint;
	e.owner = boss;
	e.drawflags = 6;            // lit a little from within, or nobody would see it
	e.abslight = 0.32;
	e.hz_next = boss.hz_next;
	boss.hz_next = e;
	return e;
}

entity Horror_Body(float k, vector at, vector turn, float sc)
{
	string m = Horror_Model(k);
	return Horror_Part(m, hzm_first, hzm_count, at, turn, sc);
}

entity Horror_Tentacle(vector at, float yaw, float lean, float sc)
{
	return Horror_Part("progs/qdc_tentacle.mdl", 0, 16, at, [lean, yaw, 0], sc);
}

float Rnd_Beast() { return 1 + floor(random() * 14); }

// ---------------------------------------------------------------------------
// Putting one together. "boss" is already where it will stand.
// ---------------------------------------------------------------------------
void Horror_Build(entity b, float k)
{
	float i, n, a, big;
	entity e;
	b.hz_attf = -1;
	b.hz_speed = 75;
	float girth = 74;
	switch (k)
	{
	case HZ_COLOSSUS:
		// One huge body...
		big = floor(random() * 4);
		if (big == 0)      { e = Horror_Part("progs/demon.mdl", 13, 6, '0 0 60', '0 0 0', 3.6); b.hz_attf = 54; b.hz_attn = 15; n = 105; }
		else if (big == 1) { e = Horror_Part("progs/ogre.mdl", 9, 8, '0 0 58', '0 0 0', 3.5); b.hz_attf = 47; b.hz_attn = 14; n = 125; }
		else if (big == 2) { e = Horror_Part("progs/shambler.mdl", 17, 12, '0 0 44', '0 0 0', 2.8); b.hz_attf = 45; b.hz_attn = 10; n = 165; }
		else               { e = Horror_Part("progs/zombie.mdl", 16, 19, '0 0 72', '0 0 0', 4); b.hz_attf = 53; b.hz_attn = 13; n = 130; }
		e.hz_kind = 1;       // the body that plays the attack
		// ...with a pair of others growing from the shoulders and one from the back
		big = Rnd_Beast();
		for (i = -1; i <= 1; i += 2)
		{
			Horror_Body(big, [-10, i * 62, n], [0, i * -28, i * 22], 1.5);
			Horror_Tentacle([-28, i * 40, n - 40], i * -90, 58, 0.95);
			Horror_Tentacle([-34, i * 22, n - 20], i * -140, 42, 0.8);
		}
		if (random() < 0.6)
			Horror_Part("progs/qdc_maw.mdl", 0, 8, [54, 0, n - 48], '-14 0 0', 1.4);
		else
			Horror_Part("progs/qdc_eye.mdl", 0, 8, [40, 0, n - 34], '-20 0 0', 1.3);
		Horror_Body(Rnd_Beast(), [-30, 0, n + 30], '0 180 0', 1.3);
		b.hz_hopnext = time + 9;
		break;

	case HZ_SNAKE:
		b.hz_speed = 165;
		girth = 44;
		e = Horror_Part("progs/qdc_maw.mdl", 0, 8, '34 0 48', '0 0 0', 1.9);
		e.hz_kind = 2;
		for (i = -1; i <= 1; i += 2)
			Horror_Part("progs/qdc_eye.mdl", 0, 8, [16, i * 34, 82], [-10, i * -14, 0], 0.7);
		n = 11 + floor(random() * 3);
		big = Rnd_Beast();
		a = Rnd_Beast();
		for (i = 1; i <= n; i++)
		{
			float s = 2.5 - 1.5 * i / n;
			e = Horror_Body((i % 2) ? big : a, [0, 0, 24 * s - 24], '0 0 0', s);
			if (random() < 0.3)
				big = Rnd_Beast();
			e.hz_seg = 8 + i * 11;
			e.classname = "enemy";
			e.netname = b.netname;
			e.hz_core = b;
			e.solid = SOLID_CORPSE;
			setsize(e, [-17 * s, -17 * s, -24], [17 * s, 17 * s, 50 * s]);
			e.takedamage = DAMAGE_AIM;
			e.clickable = TRUE;
			e.health = e.max_health = 1000;
			e.m_heavybody = 0.001;
			e.flags = FL_MONSTER;
		}
		break;

	case HZ_WATCHER:
		b.hz_speed = 95;
		girth = 60;
		e = Horror_Part("progs/qdc_eye.mdl", 0, 8, '0 0 112', '6 0 0', 3.1);
		e.hz_kind = 3;
		e.hz_bob = 9;
		for (i = 0; i < 7; i++)
		{
			e = Horror_Tentacle([-24 + 20 * cos(i * 0.9), 34 * sin(i * 0.9), 82], i * 51, 172 - random() * 24, 0.75 + random() * 0.4);
			e.hz_bob = 9;
		}
		big = random() < 0.5;
		n = 4 + floor(random() * 3);
		a = (random() < 0.5) ? 8 : 13;
		for (i = 0; i < n; i++)
		{
			if (big) e = Horror_Part("progs/qdc_eye.mdl", 0, 8, [104, 0, 70], '0 0 0', 0.65);
			else e = Horror_Body(a, [108, 0, 70], '0 0 0', 1.1);
			e.hz_orbit = 48;
			e.hz_seed = i * 360 / n;
			e.hz_bob = 14;
		}
		break;

	case HZ_CHOIR:
		b.hz_speed = 42;
		girth = 66;
		e = Horror_Part("progs/qdc_maw.mdl", 0, 8, '16 0 74', '-28 0 0', 2.2);
		e.hz_kind = 2;
		Horror_Part("progs/qdc_maw.mdl", 0, 8, '-16 0 74', '-28 180 0', 2.2);
		for (i = 0; i < 3; i++)
		{
			float ringn = 8 - i, w = 52 - i * 14;
			for (a = 0; a < ringn; a++)
			{
				string hd;
				float hk = floor(random() * 6);
				hd = (hk == 0) ? "h_guard" : ((hk == 1) ? "h_zombie" : ((hk == 2) ? "h_ogre" : ((hk == 3) ? "h_demon" : ((hk == 4) ? "h_hellkn" : "h_player"))));
				e = Horror_Part(strcat("progs/", hd, ".mdl"), 0, 1, [64 + 22 * (i == 1) - i * 6, 0, 12 + i * w], '0 0 0', 2.1);
				e.hz_orbit = (i % 2) ? -56 : 44;
				e.hz_seed = a * 360 / ringn;
				e.hz_bob = 5;
			}
		}
		for (i = 0; i < 4; i++)
			Horror_Body(7, [cos(i * 1.57) * 36, sin(i * 1.57) * 36, 20], [0, i * 90, 0], 1.7);
		break;

	case HZ_CRAB:
		b.hz_speed = 120;
		girth = 84;
		e = Horror_Part("progs/qdc_crab.mdl", 8, 8, '0 0 62', '0 0 0', 3.6);
		e.hz_kind = 1;
		b.hz_attf = 16;
		b.hz_attn = 8;
		big = Rnd_Beast();
		for (i = 0; i < 6; i++)
		{
			a = i * 60 * M_PI / 180;
			Horror_Body((random() < 0.4) ? Rnd_Beast() : big, [-20 + cos(a) * 34, sin(a) * 34, 118 - fabs(cos(a)) * 6], [0, i * 60, 0], 0.9);
		}
		Horror_Part("progs/qdc_maw.mdl", 0, 8, '-26 0 112', '-78 0 0', 1.5);
		b.hz_hopnext = time + 7;
		break;

	case HZ_TREE:
		b.hz_speed = 46;
		girth = 62;
		e = Horror_Part("progs/qdc_treant.mdl", 8, 8, '0 0 54', '0 0 0', 3.2);
		e.hz_kind = 1;
		b.hz_attf = 16;
		b.hz_attn = 8;
		for (i = 0; i < 6; i++)
		{
			// Upside down, and still alive
			e = Horror_Body((random() < 0.5) ? 7 : 1 + floor(random() * 4), [94, 0, 118 + random() * 26], '180 0 0', 0.85);
			e.hz_orbit = 9;
			e.hz_seed = i * 60 + random() * 16;
			e.hz_bob = 6;
		}
		for (i = 0; i < 5; i++)
			Horror_Tentacle([cos(i * 1.257) * 78, sin(i * 1.257) * 78, -24], i * 72, 12, 0.8);
		break;

	default:
		b.hz_speed = 58;
		girth = 82;
		// A slope of bodies, then mouths, arms and eyes all over it
		for (i = 0; i < 9; i++)
		{
			a = i * 40 * M_PI / 180;
			Horror_Body(Rnd_Beast(), [cos(a) * 58, sin(a) * 58, 14 + random() * 14], [-24 - random() * 40, i * 40, crandom() * 30], 1.5 + random() * 0.5);
		}
		Horror_Part("progs/tarbaby.mdl", 0, 25, '0 0 36', '0 0 0', 5);
		for (i = 0; i < 3; i++)
		{
			a = (i * 120 + crandom() * 25) * M_PI / 180;
			e = Horror_Part("progs/qdc_maw.mdl", 0, 8, [cos(a) * 46, sin(a) * 46, 70], [-34, a * 180 / M_PI, 0], 1.4 + random() * 0.5);
		e.hz_kind = i ? 0 : 2;
		}
		for (i = 0; i < 6; i++)
		{
			a = (i * 60 + 30) * M_PI / 180;
			Horror_Tentacle([cos(a) * 34, sin(a) * 34, 74], i * 60 + 30, 30 + random() * 30, 0.7 + random() * 0.6);
		}
		e = Horror_Part("progs/qdc_eye.mdl", 0, 8, '6 0 132', '-10 0 0', 1.7);
		e.hz_kind = 3;
		break;
	}
	setsize(b, [-girth, -girth, -24], [girth, girth, 150]);

	// Its four attacks, all different
	float p[4];
	for (i = 0; i < 4; i++)
	{
		float ok;
		do
		{
			ok = TRUE;
			p[i] = 1 + floor(random() * PW_COUNT);
			if (p[i] == PW_CHARGE || p[i] == PW_WEB || p[i] == PW_BROOD)
				ok = FALSE;
			for (n = 0; n < i; n++)
				if (p[n] == p[i])
					ok = FALSE;
		} while (!ok);
	}
	if (k == HZ_WATCHER) p[0] = PW_LASER;
	if (k == HZ_CHOIR) p[0] = PW_SPIRAL;
	b.hz_p1 = p[0]; b.hz_p2 = p[1]; b.hz_p3 = p[2]; b.hz_p4 = p[3];
}


// ---------------------------------------------------------------------------
// Moving
// ---------------------------------------------------------------------------
void Horror_Pose(entity b)
{
	entity e;
	float yaw = b.angles_y, t = time, lift = 0, i;
	vector f = [cos(yaw * M_PI / 180), sin(yaw * M_PI / 180), 0], r = [f_y, -f_x, 0];
	if (b.hz_hop)
	{
		float k = bound(0, 1 - (b.hz_hop - time) / 1.15, 1);
		lift = 260 * 4 * k * (1 - k);
	}
	lift += b.hz_lift;
	float hurt = time < b.hz_lost, away = fabs(b.hz_lift) > 280;
	for (e = b.hz_next; e; e = e.hz_next)
	{
		vector at = e.hz_at;
		float ph = t * e.hz_rate + e.hz_seed;
		if (e.hz_kind == 1 && b.hz_act && t - b.hz_act < b.hz_attn * 0.09)
			e.frame = b.hz_attf + min(b.hz_attn - 1, floor((t - b.hz_act) / 0.09));
		else if ((e.hz_kind == 2 || e.hz_kind == 3) && b.hz_act && t - b.hz_act < 0.7)
			e.frame = 8 + min(7, floor((t - b.hz_act) / 0.09));
		else
			e.frame = e.hz_first + floor(ph) % e.hz_count;
		float up = at_z + lift + (e.hz_bob ? e.hz_bob * sin(t * 1.7 + e.hz_seed) : 0);
		if (e.hz_seg)
		{
			// Follow the track the head has left
			i = max(0, hz_pathn - e.hz_seg);
			vector o = hz_path[i % HZ_PATH], ahead = hz_path[min(hz_pathn - 1, i + 6) % HZ_PATH];
			e.angles = [0, vectoyaw(ahead - o) + 9 * sin(t * 5 + e.hz_seg * 0.3), 0];
			setorigin(e, o + [0, 0, up + 5 * sin(t * 4 - e.hz_seg * 0.12)]);
		}
		else if (e.hz_orbit)
		{
			float a = e.hz_seed + t * e.hz_orbit, ar = a * M_PI / 180;
			setorigin(e, b.origin + [cos(ar) * at_x, sin(ar) * at_x, up]);
			e.angles = e.hz_turn + [0, a, 0];
		}
		else
		{
			setorigin(e, b.origin + f * at_x + r * at_y + [0, 0, up]);
			e.angles = e.hz_turn + [0, yaw, 0];
		}
		e.alpha = away ? 0.01 : 0;
		e.colormod = hurt ? '3 2.4 2.2' : ((b.bs_mode == BS_SHOCK) ? '0.8 1.4 2.6' : e.qdc_tint);
		if (e.hz_core)
		{
			e.fx_burn_until = e.fx_pois_until = e.fx_cold_until = 0;
			e.health = max(1, b.health);
			e.max_health = b.max_health;
			e.velocity = '0 0 0';
		}
	}
}

void Horror_Move(entity b, entity t)
{
	vector to, d;
	float sp = b.hz_speed * ((b.bs_phase >= 3) ? 1.35 : 1), dt = 0.05;
	if (time < b.fx_cold_until)
		sp = sp * 0.75;
	float reach = 9.2 * QDC_TILE;
	if (b.hz_hop)
	{
		float k = bound(0, 1 - (b.hz_hop - time) / 1.15, 1);
		setorigin(b, b.hz_hopfrom + (b.hz_goal - b.hz_hopfrom) * k);
		if (time < b.hz_hop)
			return;
		b.hz_hop = 0;
		b.solid = SOLID_CORPSE;
		setorigin(b, b.hz_goal);
		Skill_Ring(b.origin, 250, 73, 24);
		te_explosion(b.origin);
		sound(b, CHAN_BODY, "weapons/r_exp3.wav", 1, ATTN_NONE);
		T_RadiusDamage(b.origin, b, 46, 210, b);
		b.bs_next = max(b.bs_next, time + 0.8);
		return;
	}
	if (b.hz_kind == HZ_SNAKE)
	{
		// Round and round, then straight at somebody
		if (!b.hz_goal || FlatDist(b.origin, b.hz_goal) < 60 || time > b.hz_hopnext)
		{
			if (t && random() < 0.45)
				b.hz_goal = t.origin + FlatDir(b.origin, t.origin) * 200;
			else
				b.hz_goal = b.hz_home + [crandom() * reach, crandom() * reach, 0];
			b.hz_hopnext = time + 4;
		}
		to = b.hz_goal;
	}
	else if (!t)
		return;
	else if (b.hz_kind == HZ_WATCHER)
	{
		// Keeps its distance, drifting sideways
		d = FlatDir(t.origin, b.origin);
		to = t.origin + d * 320 + [-d_y, d_x, 0] * 150 * ((floor(time / 7) % 2) ? 1 : -1);
	}
	else
	{
		if (FlatDist(b.origin, t.origin) < b.maxs_x + 30)
			return;
		to = t.origin;
	}
	to_x = bound(b.hz_home_x - reach, to_x, b.hz_home_x + reach);
	to_y = bound(b.hz_home_y - reach, to_y, b.hz_home_y + reach);
	d = FlatDir(b.origin, to);
	if (b.hz_kind == HZ_SNAKE)
	{
		// It can only turn so fast
		float want = AngleDiff(vectoyaw(d), b.angles_y), turn = 7;
		b.angles_y = b.angles_y + bound(-turn, want, turn);
		d = [cos(b.angles_y * M_PI / 180), sin(b.angles_y * M_PI / 180), 0];
	}
	if (FlatDist(b.origin, to) > 8)
		setorigin(b, b.origin + d * sp * dt * ((b.hz_act && time - b.hz_act < 0.9 && b.hz_kind != HZ_SNAKE) ? 0.3 : 1));
}

void Horror_Hop(entity b, entity t)
{
	b.hz_hop = time + 1.15;
	b.hz_hopnext = time + 8 + random() * 5;
	b.hz_hopfrom = b.origin;
	b.hz_goal = t.origin;
	float reach = 9 * QDC_TILE;
	b.hz_goal_x = bound(b.hz_home_x - reach, b.hz_goal_x, b.hz_home_x + reach);
	b.hz_goal_y = bound(b.hz_home_y - reach, b.hz_goal_y, b.hz_home_y + reach);
	b.hz_goal_z = b.hz_home_z;
	b.solid = SOLID_TRIGGER;
	sound(b, CHAN_VOICE, "demon/djump.wav", 1, ATTN_NONE);
	Boss_Mark(b.hz_goal - '0 0 24', 190, 1.15, 0);
	Boss_Mark(b.hz_goal - '0 0 24', 100, 1.15, 0);
}

void Horror_Call(entity b)
{
	// A few of its kind from the corners.
	float i, n = 3 + b.bs_phase, k;
	for (i = 0; i < n; i++)
	{
		vector o = b.hz_home + [((i & 1) ? 1 : -1) * 8 * QDC_TILE, ((i & 2) ? 1 : -1) * (6 + random() * 3) * QDC_TILE, 6];
		if (Spot_Occupied(o))
			continue;
		k = (b.hz_kind == HZ_CRAB) ? MON_CRAB : ((b.hz_kind == HZ_TREE || b.hz_kind == HZ_HEAP) ? MON_HUSK : ((b.hz_kind == HZ_WATCHER) ? MON_FLOATER : ((random() < 0.5) ? MON_KNIGHT : MON_FIEND)));
		entity e = Mon_Create(k, o, 0, TRUE);
		if (k != MON_FIEND)
			Mon_Lesser(e);
		monsters_total += 1;
	}
}

float Stomp_Turn(entity b, float r, float far, float dmg, float every);
float Hall_Turn(entity b, entity t);       // halls.qc
void Horror_Think()
{
	entity p, t, b = self;
	self.nextthink = time + 0.05;
	self.hitstop_until = 0;
	self.velocity = '0 0 0';
	self.m_f += 1;
	Flash_Update(self);

	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = bound(0.001, self.health / self.max_health, 1);
	if (time > self.bs_pillar)
	{
		self.bs_pillar = time + 6;
		Boss_Tell();
	}
	if (self.health < self.hz_wrath - self.max_health * 0.002)
		self.hz_lost = time + 0.07;
	self.hz_wrath = self.health;

	// Leave a track for the worm's links
	if (self.hz_kind == HZ_SNAKE)
	{
		hz_path[hz_pathn % HZ_PATH] = self.origin;
		hz_pathn += 1;
	}

	if (self.bs_mode == BS_RISE)
	{
		// Up out of the floor
		self.hz_at = '0 0 0';
		Horror_Pose(self);
		for (p = self.hz_next; p; p = p.hz_next)
			setorigin(p, p.origin - [0, 0, 260 * (1 - min(1, self.m_f / 44))]);
		if (self.m_f % 9 == 0)
			te_lavasplash(self.origin - '0 0 24');
		if (self.m_f >= 46)
		{
			self.bs_mode = BS_IDLE;
			self.takedamage = DAMAGE_AIM;
			self.clickable = TRUE;
			self.bs_next = time + 0.8;
			self.m_f = 0;
		}
		return;
	}
	if (self.bs_mode == BS_DIE)
	{
		if (self.m_f == 1)
			for (p = self.hz_next; p; p = p.hz_next)
			{
				p.solid = SOLID_NOT;
				p.takedamage = DAMAGE_NO;
				p.clickable = FALSE;
				p.classname = "horrorpart";
			}
		Horror_Pose(self);
		// It comes apart, piece by piece.
		if (self.m_f % 5 == 0)
		{
			p = self.hz_next;
			if (p)
			{
				self.hz_next = p.hz_next;
				te_explosion(p.origin);
				Blood_Kind(BLOOD_GREEN, p.origin, '0 0 1', 60);
				Gore_Set(self, "horror", BLOOD_GREEN);
				float bit;
				for (bit = 0; bit < 4; bit++)
					Gib_Piece(self, bit, p.origin, randomvec(), 300);
				remove(p);
			}
			else
			{
				te_lavasplash(self.origin);
				Boss_Gone();
			}
		}
		return;
	}
	if (self.bs_mode == BS_SHOCK)
	{
		Horror_Pose(self);
		if (self.m_f % 4 == 0)
			te_lightning1(self, self.origin + [crandom() * 80, crandom() * 80, 170], self.origin + [crandom() * 80, crandom() * 80, 0]);
		if (self.m_f >= 66)
		{
			self.bs_mode = BS_IDLE;
			self.bs_next = time + 0.6;
		}
		return;
	}

	t = self.enemy;
	if (!t || t.health <= 0 || random() < 0.01)
		t = self.enemy = Boss_PickTarget();
	if (self.gt_mode && !self.stomp_at)
	{
		Hall_Turn(self, t);
		if (self.bs_mode != BS_DIE)
			Horror_Pose(self);
		return;
	}
	if (t && self.hz_kind != HZ_SNAKE && !self.hz_hop)
	{
		self.ideal_yaw = vectoyaw(t.origin - self.origin);
		self.yaw_speed = 5;
		changeyaw();
	}
	Horror_Move(self, t);
	Horror_Pose(self);

	float frac = self.health / self.max_health;
	float want = (frac < 0.33) ? 3 : ((frac < 0.66) ? 2 : 1);
	if (want > self.bs_phase)
	{
		self.bs_phase = want;
		sound(self, CHAN_VOICE, self.snd_sight, 1, ATTN_NONE);
		Skill_Ring(self.origin, 300, 73, 30);
		Horror_Call(self);
		self.gt_next = min(self.gt_next, time + 1.5);
	}
	if (!t || self.hz_hop)
		return;
	if (Hall_Turn(self, t))
		return;

	// Too close: the floor erupts under you, or it simply treads on you.
	if (time > self.bs_close)
	{
		self.bs_close = time + ((self.bs_phase >= 3) ? 1.8 : 2.6);
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && FlatDist(p.origin, self.origin) < self.maxs_x + 90)
			{
				self.hz_act = time;
				Boss_Mark(p.origin - '0 0 20', 90, 0.9, 1);
			}
	}
	if (self.bs_phase >= 2 - self.hz_small && Stomp_Turn(self, self.maxs_x + 100, 620, 16, 15 - self.bs_phase * 2))
		return;
	if (time > self.hz_spit)
	{
		// Touching it hurts, along its whole length
		self.hz_spit = time + 0.5;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		{
			if (p.health <= 0)
				continue;
			entity s;
			float hit = FlatDist(p.origin, self.origin) < self.maxs_x * 0.6;
			for (s = self.hz_next; s && !hit; s = s.hz_next)
				if (s.hz_seg && FlatDist(p.origin, s.origin) < s.maxs_x)
					hit = TRUE;
			if (hit)
				T_Damage(p, self, 11, FlatDir(self.origin, p.origin), 260, 0, FALSE);
		}
	}

	if (self.hz_hopnext && self.hz_kind != HZ_SNAKE && time > self.hz_hopnext && FlatDist(self.origin, t.origin) > 160)
	{
		Horror_Hop(self, t);
		return;
	}
	if (time > self.bs_next)
	{
		float r = floor(random() * ((self.bs_phase >= 2) ? 4 : 3)), pw;
		pw = (r == 0) ? self.hz_p1 : ((r == 1) ? self.hz_p2 : ((r == 2) ? self.hz_p3 : self.hz_p4));
		self.bs_next = time + 2.5 - self.bs_phase * 0.35 + random() * 0.6;
		self.hz_act = time;
		if (random() < 0.5)
			sound(self, CHAN_VOICE, self.snd_sight, 0.8, ATTN_NONE);
		Power_Cast(self, pw, t.origin, 15);
		if (self.bs_phase >= 3 && random() < 0.4)
			Power_Cast(self, (pw == self.hz_p2) ? self.hz_p3 : self.hz_p2, t.origin, 13);
	}
}

void Horror_Wake(float k)
{
	self.hz_home = self.origin;
	self.hz_kind = k;
	self.qdc_tint = Horror_Tint();
	setmodel(self, "progs/qdc_ring.mdl");       // the mark it leaves on the floor
	self.colormod = self.qdc_tint * 0.7;
	self.scale = (k == HZ_SNAKE) ? 3 : 5.4;
	self.alpha = 0.5;
	self.effects = EF_DIMLIGHT;
	Horror_Build(self, k);
	self.solid = SOLID_CORPSE;                  // heroes can walk under it (and regret it)
	self.movetype = MOVETYPE_NONE;
	float s = floor(random() * 4);
	self.snd_sight = (s == 0) ? "shambler/ssight.wav" : ((s == 1) ? "demon/sight2.wav" : ((s == 2) ? "boss1/sight1.wav" : "shalrath/sight.wav"));
	self.think = Horror_Think;
	self.nextthink = time + 0.05;
	self.bs_close = time + 4;
	self.gt_next = time + 24;
	float i;
	hz_pathn = 0;
	for (i = 0; i < HZ_PATH; i++)
		hz_path[i] = self.origin;
	self.angles_y = 270;
}
