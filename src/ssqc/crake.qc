// crake.qc
// The roof of the tower: Doctor Crake, and what he has made. The models are by
// tools/make_crake.py; the scene at the start, the rain and the lightning far off are
// drawn by csqc/crake.qc, by the clock (SCENE_* in shared/qdc_shared.qh).
//
// It is sewn together from the same parts that heroes cut off named monsters (shared/grafts.qc),
// and each does for it what it does for them, until it is torn off. One goes with every fifth
// of its health:
//   0  whole      Butcher's Saw: a blade that flies out and comes back. Hunter's Eyes: it sees
//                 where you are going, and aims there. Shambler Arm: lightning. Vore Legs: pods
//   1  no saw     it has picked that arm up, and hits with it: far round, and far out
//   2  no eyes    it aims at where you are. What was under them is live: a beam that hunts
//   3  no arms    no lightning either. It runs people down, and throws pods
//   4  no legs    of the vore's, and one of its own. The Furnace Heart has nothing left to hide
//                 behind: it hops, and what is near it burns
// Four parts of it were nobody else's: the Thunder Fist, the Lightning Rod (once the lid is off
// it calls bolts down on everybody, whatever else is going on), the Storm Heart (it goes off, far
// round, from the first loss on) and the Spare Hands. When it is dead every hero may cut one of
// these out of it, and they are found nowhere else.
//
// The doctor runs about the whole time and can't be hurt, only stunned for a while. Now and
// then he makes for one of the coils to give it more of what woke it. Stop him.

#define MADE_HEALTH 7600

#define MST_LIE 1                 // on the table
#define MST_WAIT 2                // up, and nobody here
#define MST_WALK 3
#define MST_SLAM 4
#define MST_SWING 5
#define MST_STAMP 6
#define MST_BEAM 7
#define MST_BOLTS 8
#define MST_CHARGE 9
#define MST_HOP 10
#define MST_LOSE 11
#define MST_TIRED 12
#define MST_DIE 13
#define MST_ROAR 14
#define MST_SAW 15
#define MST_PODS 16
#define MST_BURST 17              // the storm heart goes off
#define MADE_BURST 255            // how far

#define CRK_IDLE 1               // before the fight
#define CRK_SCENE 2
#define CRK_RUN 3
#define CRK_COIL 4               // on his way to one
#define CRK_FEED 5               // at it
#define CRK_STUN 6
#define CRK_COWER 7
#define CRK_WAKE 8               // it is over
#define CRK_DONE 9

.float md_flash;
.float md_rod;                     // when the rod on its head calls the next bolts
.float md_stage, md_fed, md_said;
.float crk_until, crk_coil, crk_safe, crk_line, crk_stop;
.vector crk_to;
.float bs_burn;
.float md_took;                    // a hero who has had a piece of it
entity crake, made, made_lair, made_table;
float scene_bolted, scene_up, scene_done;

void Made_Think();
void Crake_Pay();
void Made_Set(float mode) { BW_Set(mode, 0); }

// key: which of qdc/sound/qdc/crake_*.ogg (tools/make_crake_voice.py)
#define CRAKE_LINES "s1 s2 s3 s4 r0 r1 r2 r3 r4 r5 r6 r7 r8 l1 l2 l3 l4 h0 h1 h2 h3 h4 c1 c2 b1 e0 e1 e2 e3 e4 d0 d1"
void Crake_Voice(string key)
{
	if (crake)
		sound(crake, CHAN_VOICE, strcat("qdc/crake_", key, ".ogg"), 1, 0.15);
}
void Crake_Say(string key, string line, float secs)
{
	if (!crake)
		return;
	Say_At(crake, "Doctor Crake", line, secs);
	Crake_Voice(key);
}

string Made_Model(float stage) { return strcat("progs/qdc_made", ftos(stage), ".mdl"); }
void Made_Size(entity e) { setsize(e, '-32 -32 -24', '32 32 64'); }

// Everybody's screen: a bolt from up there to here, and a white sky (csqc/crake.qc)
void Tower_Bolt(vector o, float big)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		Evt_Begin(EVT_TOWER);
		WriteByte(MSG_MULTICAST, 2);
		WriteCoord(MSG_MULTICAST, o_x);
		WriteCoord(MSG_MULTICAST, o_y);
		WriteCoord(MSG_MULTICAST, o_z);
		WriteByte(MSG_MULTICAST, big);
		Evt_End(p);
	}
}

// ---------------------------------------------------------------------------
// What comes off
// ---------------------------------------------------------------------------
void Bit_Think()
{
	self.nextthink = time + 0.1;
	if ((self.flags & FL_ONGROUND) && self.velocity != '0 0 0')
	{
		self.velocity = self.avelocity = '0 0 0';
		sound(self, CHAN_BODY, "zombie/z_miss.wav", 1, 0.6);
		particle(self.origin, '0 0 2', 73, 40);
	}
	if (random() < 0.05)
		particle(self.origin + '0 0 8', '0 0 2', 225, 8);
}

void Bit_Throw(float n, vector o, vector way)
{
	entity e = spawn();
	e.classname = "gib";
	setmodel(e, strcat("progs/qdc_bit", ftos(n), ".mdl"));
	setsize(e, '-8 -8 -8', '8 8 8');
	setorigin(e, o);
	e.count = n;
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_TOSS;
	e.velocity = way + '0 0 260';
	e.avelocity = [0, 240, 0];
	e.angles_y = random() * 360;
	e.think = Bit_Think;
	e.nextthink = time + 0.1;
	Blood_Kind(BLOOD_RED, o, '0 0 1', 120);
}

// The head, last. It rolls, and lies there looking
void Head_Think()
{
	self.nextthink = time + 0.05;
	if (self.flags & FL_ONGROUND)
	{
		self.velocity = self.velocity * 0.93;
		if (vlen(self.velocity) < 20)
		{
			self.velocity = '0 0 0';
			self.frame = 8;
			self.nextthink = 0;
			return;
		}
	}
	self.frame = floor(time * 14) % 8;
}

// ---------------------------------------------------------------------------
// The masterpiece
// ---------------------------------------------------------------------------
float Made_Stage(entity e)
{
	return bound(0, floor((1 - e.health / e.max_health) * 5), 4);
}

void Made_Roar(float loud)
{
	sound(self, CHAN_VOICE, "qdc/roar.ogg", 1, loud);
}

// Everybody round this spot who hasn't jumped
#define MADE_HARDER 1.12
void Made_Hit(entity p, float dmg, float knock) { BW_Hit(p, dmg * MADE_HARDER, knock); }
void Made_Quake(vector o, float dmg, float r, float ring)
{
	HF_Slam(o, dmg * MADE_HARDER, r);
	if (ring)
		Bell_Ring(self, o + '0 0 4', dmg * 0.7, ring);
}

void Made_Part()
{
	float s = self.md_stage;
	vector right;
	makevectors([0, self.angles_y, 0]);
	right = v_right;
	vector at = self.origin + '0 0 110';
	switch (s)
	{
	case 1:
		// The left one. It doesn't stay on the floor long
		Blood_Kind(BLOOD_RED, at - right * 44, '0 0 1', 160);
		Team_Print("The Butcher's Saw comes off\n\nIt picks it up by the other end");
		Crake_Say("l1", "The arm! That was the GOOD arm!", 3);
		break;
	case 2:
		Bit_Throw(2, at + '0 0 70', v_forward * -120 + right * 100);
		Bit_Throw(3, at + '0 0 50' + v_forward * 30, v_forward * 130);
		Team_Print("The Hunter's Eyes come off, and the lid of its head\n\nIt can't see where you are going now. What was under them is live");
		Crake_Say("l2", "Mind the brain! I only had the one!", 3);
		break;
	case 3:
		Bit_Throw(4, at + right * 44, right * 220);
		Bit_Throw(1, at + right * 60 - '0 0 40', right * 200 + v_forward * 160);
		Team_Print("The Shambler Arm comes off, and the lightning with it\n\nIt puts its head down");
		Crake_Say("l3", "It doesn't need arms! Arms are a fashion!", 3);
		break;
	case 4:
		Bit_Throw(5, self.origin + '0 0 30' - right * 24, right * -240);
		Bit_Throw(6, at + '0 0 10' - v_forward * 30, v_forward * -200 + right * 60);
		Team_Print("The Vore Legs come off, and one of its own\n\nIts Furnace Heart is all it has. Keep away from it");
		Crake_Say("l4", "Hop, my darling! HOP!", 3);
		break;
	}
	setmodel(self, Made_Model(s));
	Made_Size(self);
}

// How far past the first heroes to come here they are: 0 to 1, as the dragon counts it
float Made_Proud() { return bound(0, (Threat() - 7) / 8, 1); }

float Made_Choose(float d)
{
	float r = random();
	self.count += 1;
	switch (self.md_stage)
	{
	case 0:
		// Something from each part in turn, so that everybody has seen what they are about to lose
		if (d < 130 && r < 0.5) return MST_SLAM;
		switch (self.count % 5)
		{
		case 0: return MST_STAMP;
		case 1: return MST_SAW;
		case 2: return MST_SLAM;
		case 3: return MST_BOLTS;
		}
		return MST_PODS;
	case 1:
		if (d < 190 && r < 0.65) return MST_SWING;
		if (self.count % 5 == 2) return MST_BURST;
		return (r < 0.25) ? MST_STAMP : ((r < 0.5) ? MST_SLAM : ((r < 0.75) ? MST_BOLTS : MST_PODS));
	case 2:
		if (self.count % 5 == 2) return MST_BURST;
		if (d < 150 && r < 0.35) return MST_SWING;
		return (self.count & 1) ? MST_BEAM : ((r < 0.65) ? MST_BOLTS : MST_PODS);
	case 3:
		if (self.count % 4 == 2) return MST_BURST;
		if (r < 0.28) return MST_PODS;
		return (d < 110 && r < 0.6) ? MST_SLAM : MST_CHARGE;
	}
	return (self.count % 4 == 2) ? MST_BURST : MST_HOP;
}

// Where it thinks somebody will be. It needs its eyes for that
vector Made_Lead(entity t, float secs)
{
	vector v = [t.velocity_x, t.velocity_y, 0];
	return t.origin + ((self.md_stage < 2) ? v * secs : '0 0 0');
}

void Made_Next(float rest)
{
	self.ag_loosed = 0;
	self.bw_next = time + rest * ((time < self.md_fed) ? 0.5 : 0.85) * (1 - 0.4 * Made_Proud());
	// Now and then it doesn't stop at one, and more often the less there is left of it
	if (random() < 0.1 + 0.05 * self.md_stage + 0.1 * Made_Proud())
		self.bw_next = time;
	Made_Set(MST_WALK);
}

entity Made_Target()
{
	entity p, t = world;
	float d = 99999, q;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && p.qdc_class && fabs(p.origin_x - made_lair.origin_x) < 640 && fabs(p.origin_y - made_lair.origin_y) < 700 && fabs(p.origin_z - made_lair.origin_z) < 200)
		{
			q = vlen(p.origin - self.origin) * (0.6 + random());
			if (q < d)
			{
				t = p;
				d = q;
			}
		}
	return t;
}

// The table and the mast stand in the middle of everything. This is the ground they
// take up, for something as wide as the monster, from the middle of the table
// (-276 to 168 along x, and 94 to either side)

// Does the way from a to b cross it?
float Table_Between(vector a, vector b)
{
	float t0 = 0, t1 = 1, u, v, i, p, w, lo, hi;
	a -= made_lair.origin;
	b -= made_lair.origin;
	for (i = 0; i < 2; i++)
	{
		p = i ? a_y : a_x;
		w = (i ? b_y : b_x) - p;
		lo = (i ? -94 : -276) + 1;
		hi = (i ? 94 : 168) - 1;
		if (fabs(w) < 0.01)
		{
			if (p <= lo || p >= hi)
				return FALSE;
			continue;
		}
		u = (lo - p) / w;
		v = (hi - p) / w;
		t0 = max(t0, min(u, v));
		t1 = min(t1, max(u, v));
	}
	return t0 < t1;
}

// Where to walk to, to get at somebody: straight there, or by a corner of the table
vector Table_Round(vector from, vector to)
{
	vector c, best = to, o = made_lair.origin;
	float i, d, far = 99999;
	// (somebody up on it: the nearer side will do, and an arm reaches)
	if (to_x > o_x - 276 && to_x < o_x + 168 && fabs(to_y - o_y) < 94)
		best_y = to_y = o_y + ((from_y > o_y) ? 95 : -95);
	if (!Table_Between(from, to))
		return to;
	for (i = 0; i < 4; i++)
	{
		c = [o_x + ((i & 1) ? 168 : -276), o_y + ((i & 2) ? 94 : -94), from_z];
		if (vlen(c - from) < 14)
			continue;
		d = vlen(c - from) + vlen([to_x - c_x, to_y - c_y, 0]);
		if (Table_Between(from, c))
			d += 2000;
		if (Table_Between(c, to))
			d += 300;
		if (d < far)
		{
			far = d;
			best = c;
		}
	}
	return best;
}

// One stride of the monster's
void Made_Stride(vector to, float dist)
{
	float yaw = vectoyaw(Table_Round(self.origin, to) - self.origin);
	self.ideal_yaw = yaw;
	changeyaw();
	if (!walkmove(yaw, dist) && !walkmove(yaw + 40, dist) && !walkmove(yaw - 40, dist) && !walkmove(yaw + 80, dist))
		walkmove(yaw - 80, dist);
}

// Everybody is dead. It stands by its table, and stitches a little
void Made_Home()
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = 0;
	boss = world;
	self.takedamage = DAMAGE_NO;
	self.health = min(self.health + self.max_health * 0.15, self.max_health * (1 - self.md_stage * 0.2) - 1);
	self.enemy = self.goalentity = world;
	self.velocity = '0 0 0';
	setorigin(self, made_lair.origin + '0 -130 0');
	Bars_Set("roof", TRUE);
	Made_Set(MST_WAIT);
	if (crake)
		crake.crk_until = 0;
}

// It lies there from the moment the level starts, before anybody has come in. What it takes to
// kill is settled when it gets up, by who is on the roof then. What it has lost stays lost.
void Made_Strength(entity e)
{
	float left = e.max_health ? e.health / e.max_health : 1;
	e.health = MADE_HEALTH * BOSS_TOUGH * autocvar_qdc_enemy_health * Threat_Health(Threat()) / Threat_Health(1);
	Boss_Ready(e);
	e.max_health = e.health;
	e.health *= left;
}

void Made_Begin()
{
	entity p;
	boss = self;
	Made_Strength(self);
	self.takedamage = DAMAGE_AIM;
	self.clickable = TRUE;
	self.solid = SOLID_SLIDEBOX;
	self.movetype = MOVETYPE_STEP;
	self.kp_last = 0;
	Bars_Set("roof", FALSE);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = bound(0.001, self.health / self.max_health, 1);
	Boss_Tell();
	storm_want = 1;
	checkpoint = find(world, targetname, "arena");       // (the way back in is barred)
	self.bw_next = time + 1;
	Made_Set(MST_ROAR);
	if (crake && crake.crk_mode < CRK_RUN)
	{
		crake.crk_mode = CRK_RUN;
		crake.crk_line = 0;
		crake.md_said = time + 3.5;
		crake.takedamage = DAMAGE_AIM;
		crake.clickable = TRUE;
		crake.crk_coil = time + 14;
	}
}

// There are no lives to lose up here, but whoever falls stays down for a while if there is
// somebody left to fight on. When nobody is, it goes back to its table and mends (Made_Home)
#define MADE_DOWN 9
.float md_down;
void Made_Fallen()
{
	entity p, up = Made_Target();
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health > 0)
			p.md_down = FALSE;
		else if (!up || self.health <= 0)
			p.respawn_time = min(p.respawn_time, time + 2.5);
		else if (!p.md_down)
		{
			p.md_down = TRUE;
			p.respawn_time = time + MADE_DOWN;
			Team_Print(strcat(p.netname, " is down\n\nHold out until they are on their feet"));
		}
	}
}

void Made_Think()
{
	entity p, e, t = self.enemy;
	float f, d, i, fed = (time < self.md_fed);
	vector o;
	self.nextthink = time + 0.1;
	self.hitstop_until = 0;
	Flash_Update(self);
	if (self.bw_mode > MST_WAIT)
		Made_Fallen();
	self.m_f += 1;
	f = self.m_f;

	if (self.bw_mode == MST_LIE)
	{
		self.frame = 54;
		if (scene_bolted)
			self.frame = 54 + (random() < 0.4);
		if (scene_up)
			self.frame = 56 + min(9, floor((time - scene_up) * 4.5));
		return;
	}
	if (self.bw_mode == MST_DIE)
	{
		self.velocity = '0 0 0';
		self.frame = 28 + min(9, floor(f / 4));
		if (f < 40 && f % 4 == 1)
		{
			o = self.origin + [crandom() * 40, crandom() * 40, 20 + random() * 110];
			te_lightning1(self, o, o + randomvec() * 90);
			Blood_Kind(BLOOD_RED, o, randomvec(), 50);
			sound(self, CHAN_AUTO, "shambler/sboom.wav", 0.6, 0.5);
		}
		if (f == 30)
		{
			Tower_Bolt(self.origin, TRUE);
			Team_Shake(self.origin, 1500, 0.9);
			p = spawn();
			p.classname = "gib";
			setmodel(p, "progs/qdc_madehead.mdl");
			setsize(p, '-6 -6 -6', '6 6 6');
			setorigin(p, self.origin + '0 0 60');
			p.movetype = MOVETYPE_BOUNCE;
			p.solid = SOLID_NOT;
			p.velocity = [crandom() * 120, -200, 340];
			p.think = Head_Think;
			p.nextthink = time + 0.05;
			for (i = 0; i < 6; i++)
				Gib_Piece(self, i, self.origin + '0 0 50', randomvec(), 300);
		}
		if (f == 40)
		{
			boss = world;
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				p.qdc_bossstat = 0;
			Bars_Set("roof", TRUE);
			storm_want = 0.12;
		}
		if (f == 60)
			MakeCorpse(self, "");
		return;
	}
	if (self.bw_mode == MST_WAIT)
	{
		self.frame = floor(time * 6) % 8;
		if (f > 40)
		{
			t = Made_Target();
			if (t && vlen(t.origin - self.origin) < 330)
			{
				self.enemy = self.goalentity = t;
				Crake_Say("b1", "Back again? He's kept you a place!", 3);
				Made_Begin();
			}
		}
		return;
	}

	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = bound(0.001, self.health / self.max_health, 1);
	if (time > self.bs_pillar)
	{
		self.bs_pillar = time + 6;
		Boss_Tell();
	}
	if (!t || t.health <= 0 || t.classname != "player" || (self.bw_mode == MST_WALK && random() < 0.02))
		t = self.enemy = self.goalentity = Made_Target();
	if (!t)
	{
		if (!self.kp_last)
			self.kp_last = time;
		self.frame = floor(time * 8) % 8;
		self.velocity = [0, 0, self.velocity_z];
		if (time > self.kp_last + 4)
			Made_Home();
		return;
	}
	self.kp_last = 0;
	if (fed)
	{
		o = self.origin + [crandom() * 36, crandom() * 36, random() * 150];
		if (f % 3 == 0)
			te_lightning1(self, o, o + randomvec() * 60);
		self.effects = self.effects | EF_DIMLIGHT;
	}
	else
		self.effects = self.effects - (self.effects & EF_DIMLIGHT);
	d = FlatDist(self.origin, t.origin) - 32;
	makevectors([0, self.angles_y, 0]);

	// The heart. The ring of sparks on the floor is as far as it reaches
	if (self.md_stage == 4 && self.bw_mode != MST_LOSE && self.bw_mode != MST_TIRED)       // (when it has to sit down, it is their turn)
	{
		for (i = 0; i < 3; i++)
		{
			o = randomvec();
			o_z = 0;
			particle(self.origin + normalize(o) * 105 - '0 0 20', '0 0 1.2', 234, 5);
		}
		if (time > self.bs_burn)
		{
			self.bs_burn = time + 0.5;
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && FlatDist(p.origin, self.origin) < 105 && fabs(p.origin_z - self.origin_z) < 90)
					Fx_Apply(p, self, 5 * Threat_Blow(Threat()), 0, 0, FALSE);
		}
	}

	// The rod on its head, once the lid is off: whatever else it does, the sky comes down
	if (self.md_stage >= 2 && self.bw_mode != MST_LOSE && self.bw_mode != MST_TIRED && time > self.md_rod)
	{
		if (self.md_rod)
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0)
					Bolt_Later(self, p.origin + [p.velocity_x, p.velocity_y, 0] * 0.3 * (random() < 0.5), 16, 72, 1);
		self.md_rod = time + ((self.md_stage == 4) ? 3.6 : 4.4) - 0.9 * Made_Proud() + random();
	}

	// Another fifth of it gone: whatever it was doing, something has come off
	if (self.bw_mode != MST_LOSE && self.bw_mode != MST_HOP && Made_Stage(self) > self.md_stage)
	{
		self.md_stage += 1;
		Made_Set(MST_LOSE);
		return;
	}

	switch (self.bw_mode)
	{
	case MST_ROAR:
		self.frame = 46 + min(7, floor(f / 3));
		if (f == 1)
		{
			Made_Roar(0);
			Team_Shake(self.origin, 1200, 0.5);
		}
		if (f > 14)
			Made_Next(0.4);
		return;

	case MST_LOSE:
		self.velocity = [0, 0, self.velocity_z];
		self.frame = 24 + min(3, floor(f / 3)) - (f > 12);
		self.st_armor = 60;
		if (f == 1)
		{
			sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 1, 0);
			Team_Shake(self.origin, 900, 0.6);
		}
		if (f == 4)
			Made_Part();
		if (f > 4 && f % 2)
			Blood_Kind(BLOOD_RED, self.origin + [crandom() * 40, crandom() * 40, 60 + random() * 80], randomvec(), 30);
		if (f > 18)
		{
			self.st_armor = 0;
			Made_Roar(0.2);
			Made_Next(0.5);
		}
		return;

	case MST_TIRED:
		self.velocity = [0, 0, self.velocity_z];
		self.frame = 24 + (floor(f / 3) & 1);
		if (f % 3 == 0)
			particle(self.origin + [crandom() * 24, crandom() * 24, 170], '0 0 1', 111, 6);
		if (f > 22)
			Made_Next(0.3);
		return;

	case MST_WALK:
		self.frame = 8 + floor(f * 0.8) % 8;
		self.yaw_speed = 30;
		if (floor(f * 0.8) % 4 == 0 && floor((f - 1) * 0.8) % 4 != 0)
			sound(self, CHAN_BODY, "qdc/tread.ogg", 0.8, 0.5);
		if (d > 70)
			Made_Stride(t.origin, (8.5 + self.md_stage + fed * 5) * autocvar_qdc_enemy_speed);
		else
			Mon_Face();
		if (time > self.bw_next)
		{
			f = Made_Choose(d);
			if (f == MST_CHARGE && Table_Between(self.origin, t.origin))
				self.bw_next = time + 0.3;       // (round the table first)
			else
				Made_Set(f);
		}
		return;

	case MST_SLAM:
		// Both fists, or the arm it is holding, or its own chest. The ring says where
		self.velocity = [0, 0, self.velocity_z];
		self.frame = 16 + min(7, floor(f * 0.62));
		if (f == 1)
		{
			d = (self.md_stage == 1) ? 150 : 96;
			self.bw_dir = self.origin + FlatDir(self.origin, Made_Lead(t, 0.45)) * min(d, FlatDist(self.origin, Made_Lead(t, 0.45))) - '0 0 22';
			self.angles_y = vectoyaw(self.bw_dir - self.origin);
			Mark(MARK_FIRE, self.bw_dir, 130, 0.8);
			Made_Roar(0.5);
		}
		if (f == 9)
			Made_Quake(self.bw_dir, 28, 132, 0);
		if (f >= 15)
			Made_Next(1);
		return;

	case MST_SWING:
		self.velocity = [0, 0, self.velocity_z];
		self.frame = 38 + min(7, floor(f * 0.7));
		if (f < 4)
			Mon_Face();
		if (f == 1)
			Mark(MARK_BLADE, self.origin - '0 0 22', 195, 0.6);
		if (f == 7)
		{
			sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, 0.4);
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && FlatDist(p.origin, self.origin) < 200 && FlatDir(self.origin, p.origin) * v_forward > -0.2 && fabs(p.origin_z - self.origin_z) < 90)
					Made_Hit(p, 23, 460);
		}
		if (f >= 13)
			Made_Next(0.8);
		return;

	case MST_STAMP:
		// Jump over it
		self.velocity = [0, 0, self.velocity_z];
		self.frame = 46 + min(7, floor(f * 0.62));
		if (f == 1)
			Mark(MARK_WAVE, self.origin - '0 0 22', 90, 0.8);
		if (f == 9 || (f == 16 && (fed || self.md_stage)))
			Made_Quake(self.origin - '0 0 22', 21, 92, 560);
		if (f >= 20)
			Made_Next(0.9);
		return;

	case MST_BEAM:
		// From the place where the top of its head was. It turns after you, not as fast as you run
		self.velocity = [0, 0, self.velocity_z];
		self.frame = 16 + min(3, floor(f / 3));
		if (f == 1)
			sound(self, CHAN_VOICE, "shambler/sattck1.wav", 1, 0.3);
		if (f < 9)
		{
			self.bw_dir = FlatDir(self.origin, t.origin);
			self.angles_y = vectoyaw(self.bw_dir);
			for (i = 1; i < 14; i++)
				particle(self.origin + self.bw_dir * i * 50 - '0 0 18', '0 0 1', 225, 3);
			return;
		}
		if (f < 34)
		{
			float now = vectoyaw(self.bw_dir), turn = anglemod(vectoyaw(t.origin - self.origin) - now + 180) - 180;
			now += bound(-5.5, turn, 5.5);
			self.bw_dir = [cos(now * M_PI / 180), sin(now * M_PI / 180), 0];
			self.angles_y = now;
			vector low = self.origin + '0 0 6';
			traceline(low, low + self.bw_dir * 1000, MOVE_NOMONSTERS, self);
			o = trace_endpos;
			te_lightning2(self, self.origin + '0 0 175', o);
			particle(o, '0 0 2', 225, 10);
			if (f % 5 == 3)
				sound(self, CHAN_WEAPON, "shambler/sboom.wav", 1, 0.4);
			if (Beam_Hurt(low, o, 34, 11, RES_STORM) && f < 20)
				self.m_f = 20;       // once it has got somebody it hasn't long to go
			return;
		}
		Made_Next(1);
		return;

	case MST_BOLTS:
		self.velocity = [0, 0, self.velocity_z];
		self.frame = 46 + min(3, floor(f / 2));
		if (f == 1)
			Made_Roar(0.3);
		if (f % 8 == 3 && f < 28)
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0)
				{
					Bolt_Later(self, Made_Lead(p, 0.45), 21, 74, 0.8);
					Bolt_Later(self, p.origin + [crandom() * 200, crandom() * 200, 0], 21, 74, 0.95);
				}
		if (f > 30)
			Made_Next(1);
		return;

	case MST_SAW:
		// The line says where, and it comes back the same way
		self.velocity = [0, 0, self.velocity_z];
		self.frame = 16 + min(7, floor(f * 0.62));
		if (f < 9)
		{
			if (f < 7)
			{
				self.bw_dir = FlatDir(self.origin, Made_Lead(t, 0.4));
				self.angles_y = vectoyaw(self.bw_dir);
			}
			for (i = 1; i < 14; i++)
				particle(self.origin + self.bw_dir * i * 42 - '0 0 18', '0 0 0.6', 251, 3);
			if (f == 1)
				sound(self, CHAN_WEAPON, "ogre/ogdrag.wav", 1, 0.4);
			return;
		}
		if (f == 9)
		{
			e = Power_Thing(self, self.origin + self.bw_dir * 40, 21 * Threat_Blow(Threat()), Saw_Think, 0.05);
			setmodel(e, "progs/qdc_sawdisc.mdl");
			setorigin(e, self.origin + self.bw_dir * 40);
			e.scale = 1.5;
			e.movetype = MOVETYPE_NOCLIP;
			e.effects = EF_DIMLIGHT;
			e.angles = [0, self.angles_y, 0];
			e.avelocity = '900 0 0';
			e.pw_b = 460;
			e.velocity = self.bw_dir * 460;
			e.pw_until = time + 1.15;
			sound(self, CHAN_WEAPON, "ogre/ogsawatk1.wav", 1, 0.4);
		}
		if (f >= 16)
			Made_Next(0.9);
		return;

	case MST_BURST:
		// Everything it was given, out through its belly. Get away from it, and then jump
		self.velocity = [0, 0, self.velocity_z];
		self.frame = (f < 15) ? 24 + (f & 1) : 16 + min(7, floor((f - 14) * 0.8));
		if (f == 1)
		{
			Mark(MARK_STORM, self.origin - '0 0 22', MADE_BURST, 1.5);
			sound(self, CHAN_VOICE, "shambler/sattck1.wav", 1, 0.3);
			Made_Roar(0.3);
		}
		if (f < 15)
		{
			o = randomvec();
			o_z = 0;
			o = self.origin + normalize(o) * MADE_BURST;
			te_lightning1(self, o - '0 0 16', self.origin + '0 0 60');
			return;
		}
		if (f == 15)
		{
			sound(self, CHAN_WEAPON, "shambler/sboom.wav", 1, 0.2);
			Team_Shake(self.origin, 1200, 0.7);
			for (i = 0; i < 6; i++)
				te_lightning2(self, self.origin + '0 0 40', self.origin + [cos(i * 1.047) * MADE_BURST, sin(i * 1.047) * MADE_BURST, -16]);
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && FlatDist(p.origin, self.origin) < MADE_BURST && fabs(p.origin_z - self.origin_z) < 120)
				{
					hit_kind = RES_STORM;
					Made_Hit(p, 33, 480);
				}
			Bell_Ring(self, self.origin - '0 0 18', 16, 620);
		}
		if (f >= 21)
			Made_Next(0.8);
		return;

	case MST_PODS:
		// From the legs on its back. They can be shot, or led into a wall
		self.velocity = [0, 0, self.velocity_z];
		self.frame = 46 + min(3, floor(f / 3));
		Mon_Face();
		if (f == 1)
			sound(self, CHAN_VOICE, "shalrath/attack.wav", 1, 0.4);
		if (f == 9 || f == 13)
		{
			sound(self, CHAN_WEAPON, "shalrath/attack2.wav", 1, 0.4);
			e = Mon_Shoot([0, (f == 9) ? 46 : -46, 30], t.origin, 210, "progs/v_spike.mdl", 18, (f == 9) ? -30 : 30);
			e.mi_splash = 24;
			e.mi_radius = 80;
			e.mi_home = 0.26;
			Shot_Make(e, "Spiked pod");
			e.enemy = t;
			e.attack_finished = time + 4.5;
			e.think = Missile_Home;
			e.nextthink = time + 0.3;
			e.avelocity = '300 300 300';
			e.effects = EF_DIMLIGHT | EF_RED;
		}
		if (f >= 18)
			Made_Next(1);
		return;

	case MST_CHARGE:
		if (f < 9)
		{
			self.velocity = [0, 0, self.velocity_z];
			self.frame = 24 + (f & 1);
			self.bw_dir = FlatDir(self.origin, t.origin);
			self.angles_y = vectoyaw(self.bw_dir);
			for (i = 1; i < 14; i++)
				particle(self.origin + self.bw_dir * i * 50 - '0 0 18', '0 0 0.6', 251, 3);
			if (f == 1)
				Made_Roar(0.2);
			return;
		}
		self.frame = 8 + f % 8;
		for (i = 0; i < 4; i++)
			if (!walkmove(vectoyaw(self.bw_dir), 11 + fed * 4))
			{
				Made_Quake(self.origin + self.bw_dir * 30 - '0 0 20', 18, 110, 0);
				sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 1, 0.3);
				Made_Set(MST_TIRED);
				return;
			}
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && time > p.bw_next && FlatDist(p.origin, self.origin) < 74 && fabs(p.origin_z - self.origin_z) < 80)
			{
				p.bw_next = time + 0.8;
				Made_Hit(p, 28, 520);
			}
		if (f > 26)
			Made_Next(0.8);
		return;

	case MST_HOP:
		// Three of them, or five if it has been fed. The mark is where it lands
		d = f % 12;
		if (d == 1)
		{
			self.bw_dir = t.origin + t.velocity * 0.3;
			o = made_lair.origin;
			self.bw_dir = [bound(o_x - 540, self.bw_dir_x, o_x + 540), bound(o_y - 580, self.bw_dir_y, o_y + 460), self.origin_z];
			if (self.bw_dir_x > o_x - 276 && self.bw_dir_x < o_x + 168 && fabs(self.bw_dir_y - o_y) < 94)
				self.bw_dir_y = o_y + ((self.bw_dir_y > o_y) ? 98 : -98);       // (not on the table)
			self.bw_dir = Table_Round(self.origin, self.bw_dir);       // (nor over it)
			self.bw_dir_z = self.origin_z;
			Mark(MARK_FIRE, self.bw_dir - '0 0 22', 130, 1);
			self.angles_y = vectoyaw(self.bw_dir - self.origin);
			self.frame = 46;
		}
		if (d == 4)
		{
			sound(self, CHAN_VOICE, "demon/djump.wav", 1, 0.4);
			self.flags = self.flags - (self.flags & FL_ONGROUND);
			setorigin(self, self.origin + '0 0 1');
			self.velocity = (self.bw_dir - self.origin) * (1 / 0.62);
			self.velocity_z = 250;
			self.ag_loosed = 0;
		}
		if (d > 4)
			self.frame = 48 + min(3, d - 5);
		if (d > 5 && (self.flags & FL_ONGROUND) && !self.ag_loosed)
		{
			self.ag_loosed = 1;
			self.velocity = '0 0 0';
			Made_Quake(self.origin - '0 0 20', 24, 132, (f > 24) ? 420 : 0);
			self.frame = 52;
		}
		if (d == 11 && f > (fed ? 58 : 34))
			Made_Set(MST_TIRED);
		return;
	}
	Made_Next(0.5);
}

void Made_Pain(entity attacker, float damage)
{
	// It is always being hit by somebody. White from every blow, there would be nothing else to see
	if (time < self.md_flash)
	{
		self.colormod = Fx_Tint(self);
		self.flash_until = 0;
	}
	else
	{
		self.colormod = '1.7 1.6 1.5';
		self.md_flash = time + 0.45;
	}
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 2.6;
	sound(self, CHAN_BODY, "qdc/roarhurt.ogg", 0.7, 0.6);
}

float Piece_Near(vector at)
{
	entity e;
	for (e = find(world, classname, "carcass"); e; e = find(e, classname, "carcass"))
		if (FlatDist(e.origin, at) < 80)
			return TRUE;
	return FALSE;
}

// The four parts that were its own, round where it fell. They are as good as what any boss
// leaves, and one is all that a hero gets. When everybody has had theirs, the rest is no use to anybody
void Made_Pieces(vector o)
{
	float i, g = Part_Grade() + 2;
	entity e;
	vector at, c = made_lair.origin;
	// What was borrowed is spoilt. These four are its own, and nothing else has them
	for (i = 0; i < 4; i++)
	{
		at = o + [cos(i * 1.5708 + 0.785) * 95, sin(i * 1.5708 + 0.785) * 95, 0];
		// Not over the edge, and not on the table
		at = [bound(c_x - 520, at_x, c_x + 520), bound(c_y - 560, at_y, c_y + 440), c_z];
		if (at_x > c_x - 276 && at_x < c_x + 168 && fabs(at_y - c_y) < 94)
			at_y = c_y + ((at_y > c_y) ? 100 : -100);
		// Nor on top of another: which one is meant would be anybody's guess
		float tries = 0, way = (at_x > c_x) ? -90 : 90;
		while (tries < 6 && Piece_Near(at))
		{
			at_x += way;
			tries++;
		}
		e = Carcass_Make(at, PT_FIST + i, g, "The Masterpiece");
		e.md_piece = TRUE;
	}
}

float Piece_Refused(entity p, entity c)
{
	if (!c.md_piece || !p.md_took)
		return FALSE;
	centerprint(p, "One piece of it is enough\n\nLeave the rest for the others");
	return TRUE;
}

void Piece_Taken(entity p)
{
	entity e;
	p.md_took = TRUE;
	for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
		if (e.qdc_class && !e.md_took)
			return;
	for (e = find(world, classname, "carcass"); e; e = find(e, classname, "carcass"))
		if (e.md_piece)
		{
			Blood_Kind(BLOOD_RED, e.origin + '0 0 10', '0 0 1', 40);
			e.think = SUB_Remove;
			e.nextthink = time + 0.1;
		}
}

void Made_Die(entity attacker, float overkill, float heavy)
{
	float i;
	vector o = self.origin;
	// (a blow that was far too hard doesn't leave it with parts it should have lost)
	self.md_stage = 4;
	setmodel(self, Made_Model(4));
	Made_Size(self);
	Fx_Clear(self);
	Made_Set(MST_DIE);
	self.clickable = FALSE;
	self.solid = SOLID_NOT;
	self.takedamage = DAMAGE_NO;
	self.effects = 0;
	self.nextthink = time + 0.1;
	sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 1, 0);
	if (attacker.classname == "player")
		attacker.qdc_kills += 1;
	Xp_Kill(self);
	for (i = 0; i < 4; i++)
		Loot_EnemyDrop(o + [crandom() * 90, crandom() * 90, 10], 1, 0);
	Made_Pieces(o);
	Team_Print("THE MASTERPIECE IS DEAD\n\nFour parts of it were its own. Hold $carve$: one each");
	if (crake)
	{
		crake.crk_mode = CRK_WAKE;
		crake.crk_until = time;
		crake.crk_line = 0;
		crake.clickable = FALSE;
		crake.takedamage = DAMAGE_NO;
	}
}

// ---------------------------------------------------------------------------
// The doctor
// ---------------------------------------------------------------------------
void Crake_Hit(entity e, entity attacker, float damage)
{
	if (attacker.classname != "player" || time < e.crk_safe || e.crk_mode < CRK_RUN || e.crk_mode >= CRK_WAKE)
		return;
	if (e.crk_mode == CRK_FEED || e.crk_mode == CRK_COIL)
		Team_Print("He lets go of the coil");
	e.crk_mode = CRK_STUN;
	e.crk_until = time + 4.5;
	e.crk_safe = time + 8;                 // up again, and nobody catches him twice running
	e.crk_coil = max(e.crk_coil, time + 13);
	e.velocity = '0 0 0';
	sound(e, CHAN_BODY, "player/pain4.wav", 1, 0.6);
	particle(e.origin + '0 0 30', '0 0 2', 111, 30);
	entity oself = self;
	self = e;
	switch (floor(random() * 5))
	{
	case 0: Crake_Say("h0", "Ow! Not the head! I'm still using it!", 2.6); break;
	case 1: Crake_Say("h1", "Oh, look. Birds.", 2.6); break;
	case 2: Crake_Say("h2", "You have struck a DOCTOR!", 2.6); break;
	case 3: Crake_Say("h3", "Nurse! Nurse! ...I sacked the nurse.", 2.6); break;
	case 4: Crake_Say("h4", "Seven. The answer is seven.", 2.6); break;
	}
	self = oself;
}

// The nth coil on the roof
entity Crake_Coil(float n)
{
	entity e;
	for (e = find(world, classname, "bigcoil"); e; e = find(e, classname, "bigcoil"))
		if (e.origin_z > TOWER_TOP - 20 && e.count == n)
			return e;
	return world;
}

void Crake_Somewhere()
{
	float i, a, d, best = -1;
	entity p;
	vector o;
	self.crk_to = self.origin;
	for (i = 0; i < 12; i++)
	{
		a = random() * 6.283;
		o = made_lair.origin + [cos(a) * (240 + random() * 250), sin(a) * (240 + random() * 230) - 40, 0];
		d = vlen(o - self.origin) * 0.4;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0)
				d = min(d, vlen(o - p.origin));
		tracebox(self.origin + '0 0 4', self.mins, self.maxs, [o_x, o_y, self.origin_z + 4], MOVE_NOMONSTERS, self);
		if (trace_fraction < 1)
			d *= 0.3;
		if (d > best)
		{
			best = d;
			self.crk_to = o;
		}
	}
	self.crk_until = time + 2.6;
}

// Ten times a second. TRUE = there
float Crake_Run(float fast)
{
	vector way = self.crk_to - self.origin;
	way_z = 0;
	self.frame = 8 + floor(time * 14) % 8;
	if (vlen(way) < 34)
		return TRUE;
	self.angles_y = vectoyaw(way);
	if (!walkmove(self.angles_y, fast) && !walkmove(self.angles_y + 50, fast) && !walkmove(self.angles_y - 50, fast) && !walkmove(self.angles_y + 100, fast))
		self.crk_until = min(self.crk_until, time + 0.2);
	return FALSE;
}

string Crake_Rave(float n)
{
	switch (n % 9)
	{
	case 0: return "It's alive! Did I say? It's ALIVE!";
	case 1: return "They laughed at me in Emberley! They'll laugh DIFFERENTLY now!";
	case 2: return "Careful, he's delicate! He's mostly THREAD!";
	case 3: return "Do you know how long it takes to match a pair of KNEES?";
	case 4: return "Hit them with the other one! The OTHER one!";
	case 5: return "The stitching holds! I SAID it would hold!";
	case 6: return "I haven't slept since the harvest! I don't know WHICH harvest!";
	case 7: return "Somebody write this down! SOMEBODY WRITE THIS DOWN!";
	}
	return "Oh, he's cross! Look at him! He's got my temper!";
}

void Crake_Think()
{
	entity e;
	float t;
	self.nextthink = time + 0.1;
	self.hitstop_until = 0;
	switch (self.crk_mode)
	{
	case CRK_IDLE:
		self.frame = floor(time * 9) % 8;
		return;

	case CRK_SCENE:
		// (what he says there is written by csqc/crake.qc)
		t = time - scene_since;
		if ((t > 0.4 && self.crk_line == 0) || (t > 4.2 && self.crk_line == 1) || (t > 9.6 && self.crk_line == 2) || (t > 11.1 && self.crk_line == 3))
		{
			self.crk_line += 1;
			Crake_Voice(strcat("s", ftos(self.crk_line)));
		}
		self.frame = ((t > 3.4 && t < SCENE_BOLT) || t > SCENE_UP) ? 16 + floor(time * 9) % 8 : floor(time * 9) % 8;
		if (t > SCENE_BOLT && t < SCENE_UP - 0.6)
			self.frame = 32 + floor(time * 9) % 8;
		return;

	case CRK_RUN:
		if (!boss)
		{
			self.frame = floor(time * 9) % 8;
			return;
		}
		if (time > self.md_said)
		{
			self.md_said = time + 9 + random() * 5;
			Crake_Say(strcat("r", ftos(self.crk_line % 9)), Crake_Rave(self.crk_line), 3.2);
			self.crk_line += 1;
		}
		if (time > self.crk_coil)
		{
			e = Crake_Coil(floor(random() * 4));
			if (e)
			{
				self.enemy = e;
				self.crk_to = e.origin + normalize(made_lair.origin - e.origin) * 78;
				self.crk_mode = CRK_COIL;
				self.crk_until = time + 6;
				self.crk_stop = time + 6;
				Crake_Say("c1", "More! He wants MORE!", 2.5);
				Team_Print("He is making for a coil\n\nStop him");
				return;
			}
		}
		if (time > self.crk_until || Crake_Run(21))
			Crake_Somewhere();
		return;

	case CRK_COIL:
		if (Crake_Run(17))
		{
			self.crk_mode = CRK_FEED;
			self.crk_until = time + 3.2;
			self.angles_y = vectoyaw(made.origin - self.origin);
			sound(self, CHAN_VOICE, "shambler/sattck1.wav", 1, 0.3);
		}
		else if (time > self.crk_stop)
		{
			self.crk_mode = CRK_RUN;               // (somebody is standing in the way)
			self.crk_coil = time + 6;
		}
		return;

	case CRK_FEED:
		self.frame = 16 + floor(time * 12) % 8;
		if (!boss)
		{
			self.crk_mode = CRK_RUN;
			return;
		}
		e = self.enemy;
		te_lightning1(e, e.origin + '0 0 124', self.origin + '0 0 44');
		if (time > self.crk_until - 1.2)
			te_lightning2(self, self.origin + '0 0 46', made.origin + '0 0 120');
		if (time < self.crk_until)
			return;
		made.md_fed = time + 9;
		made.health = min(made.health + made.max_health * 0.03, made.max_health * (1 - made.md_stage * 0.2) - 1);
		sound(made, CHAN_AUTO, "ambience/thunder1.wav", 1, 0);
		Tower_Bolt(made.origin, TRUE);
		Team_Print("It has had more of what woke it");
		Crake_Say("c2", "YES! Look at his little FACE!", 3);
		self.crk_mode = CRK_RUN;
		self.crk_coil = time + 20 + random() * 6;
		self.crk_until = 0;
		return;

	case CRK_STUN:
		self.frame = 24 + floor(time * 8) % 8;
		self.velocity = [0, 0, self.velocity_z];
		for (t = 0; t < 3; t++)
			particle(self.origin + [cos(time * 7 + t * 2.09) * 15, sin(time * 7 + t * 2.09) * 15, 40], '0 0 0', 111, 2);
		if (time > self.crk_until)
		{
			self.crk_mode = CRK_RUN;
			self.crk_until = 0;
		}
		return;

	case CRK_WAKE:
		// It lets go of him, too
		self.velocity = [0, 0, self.velocity_z];
		t = time - self.crk_until;
		if (t < 5.5)
			self.frame = (t < 2) ? 24 + floor(time * 8) % 8 : 32 + floor(time * 5) % 8;
		else
			self.frame = floor(time * 5) % 8;
		if (t < 4 && random() < 0.7)
			particle(self.origin + [crandom() * 12, crandom() * 12, 30 + random() * 20], '0 0 3', 145, 12);       // purple, and up
		if (t > 4.5)
		{
			e = Player_Near(self.origin, 900);
			if (e)
				self.angles_y = vectoyaw(e.origin - self.origin);
		}
		if (self.crk_line == 0 && t > 5.6)
			Crake_Say("e0", "Ow. ...Where am I? Why is it raining? Why am I holding a spanner?", 4.4);
		else if (self.crk_line == 1 && t > 10.4)
			Crake_Say("e1", "There was a letter. A black seal, and no name on it. I opened it, and after that there was only the sewing.", 5.6);
		else if (self.crk_line == 2 && t > 16.4)
			Crake_Say("e2", "That was a curse, that was. Eleven years of it! I'm a tooth doctor!", 5);
		else if (self.crk_line == 3 && t > 21.8)
		{
			Crake_Say("e3", "Here. All of this was for him. Take it, please. I don't want to know what it does.", 5.5);
			Crake_Pay();
		}
		else if (self.crk_line == 4 && t > 28)
		{
			Crake_Say("e4", "I'm going to go downstairs and be sorry for a while.", 4.5);
			self.crk_mode = CRK_DONE;
			Use_All("won", world);
			Team_Print("The way out is open");
		}
		else
			return;
		self.crk_line += 1;
		return;

	case CRK_DONE:
		self.frame = floor(time * 5) % 8;
		if (time > self.md_said && Player_Near(self.origin, 130))
		{
			self.md_said = time + 9;
			Crake_Say((self.crk_line & 1) ? "d1" : "d0", (self.crk_line & 1) ? "Is that ear one of mine? No. No, don't tell me." : "If you have any trouble with your teeth, I'm very good. I was very good.", 4.5);
			self.crk_line += 1;
		}
		return;
	}
}

float Made_Bite(entity by)
{
	if (!made || !made.takedamage)
		return FALSE;
	T_Damage(made, by, made.max_health * 0.19, '0 0 0', 0, 0, FALSE);
	return TRUE;
}

// What he owes them
void Crake_Pay()
{
	vector o = self.origin;
	Glory(o, 80);
	sound(self, CHAN_AUTO, "misc/secret.wav", 1, ATTN_NONE);
	// The first time it is something to remember. After that, what any boss leaves
	float first = !Marks_Have(MARKS_CRAKE);
	Marks_Set(MARKS_CRAKE);
	Boss_Prize(o + '-40 -40 16', first);
	if (first)
		Loot_Item(o + '40 -40 16', RARITY_LEGENDARY);
	Loot_Drop(Gem_Random(0.7), o + '0 -60 16');
	Rune_Drop(o + '-60 0 16', first ? 1 : 0.3);
	Epic_Drop(o + '60 0 16', first ? 0.5 : 0.1);
	Save_Soon();
}

// ---------------------------------------------------------------------------
// The scene
// ---------------------------------------------------------------------------
void Crake_Scene()
{
	entity p;
	float n = 0;
	scene_since = time;
	scene_bolted = scene_up = scene_done = 0;
	storm_want = 0.7;
	Bars_Set("roof", FALSE);
	crake.crk_mode = CRK_SCENE;
	crake.crk_line = 0;
	crake.angles_y = 270;
	// Everybody is there for it, wherever they had got to
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && p.qdc_class)
		{
			Tower_Put(p, made_lair.origin + [(n % 4) * 60 - 90, -270 - floor(n / 4) * 60, 4]);
			p.protect_until = time + SCENE_END + 1;
			p.angles = '0 90 0';
			p.fixangle = TRUE;
			n++;
		}
}

void Scene_Bolt()
{
	entity p;
	scene_bolted = TRUE;
	Tower_Bolt(made.origin + '0 0 20', TRUE);
	sound(made, CHAN_AUTO, "ambience/thunder1.wav", 1, ATTN_NONE);
	sound(made, CHAN_WEAPON, "shambler/sboom.wav", 1, ATTN_NONE);
	Team_Shake(made.origin, 1500, 0.9);
	particle(made.origin + '0 0 20', '0 0 6', 225, 250);
	storm_want = 1;
	for (p = find(world, classname, "bigcoil"); p; p = find(p, classname, "bigcoil"))
		if (p.origin_z > TOWER_TOP - 20)
			te_lightning2(p, p.origin + '0 0 124', made.origin + '0 0 30');
}

void Scene_Up()
{
	scene_up = time;
	if (made_table)
		made_table.frame = 1;
	sound(made, CHAN_VOICE, "qdc/breath.ogg", 1, 0);
	sound(made, CHAN_BODY, "doors/stndr1.wav", 1, 0);
}

// It is on its feet, beside the table. Everybody may move
void Scene_End()
{
	entity p;
	if (!scene_bolted)
		Scene_Bolt();
	if (!scene_up)
		Scene_Up();
	scene_since = 0;
	scene_done = TRUE;
	setorigin(made, made_lair.origin + '0 -84 0');       // (clear of the table: it is 32 wide, and the table 44)
	made.angles_y = 270;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.protect_until = min(p.protect_until, time + 1.2);
	entity oself = self;
	self = made;
	self.enemy = self.goalentity = Made_Target();
	droptofloor();
	Made_Begin();
	self = oself;
	Team_Print("THE MASTERPIECE\n\nHe can't be killed, but he can be stopped.\nThe other one can be taken apart");
}

// Every frame, from Tower_Frame
void Crake_Frame()
{
	entity p;
	if (!scene_since)
		return;
	float t = time - scene_since;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (Area_At(p.origin) != TOWER_OUT)
			continue;
		p.velocity_x = p.velocity_y = 0;
		p.attack_finished = max(p.attack_finished, time + 0.2);
		p.protect_until = max(p.protect_until, time + 0.5);
		if (p.button2 && t > 1.2 && clienttype(p) == CLIENTTYPE_REAL)
		{
			Scene_End();                       // (somebody has seen it)
			return;
		}
	}
	if (t > SCENE_BOLT && !scene_bolted)
		Scene_Bolt();
	if (t > SCENE_UP && !scene_up)
		Scene_Up();
	if (t > SCENE_END)
		Scene_End();
}

void CLair_Think()
{
	self.nextthink = time + 0.2;
	entity p = Player_Near(self.origin, 430);
	if (!p || !p.qdc_class || boss || p.health <= 0)
		return;
	self.nextthink = 0;
	Crake_Scene();
}

void CLair_Fill()
{
	entity e, oself = self;
	// The table (a model that lies along x, with the head to the west)
	made_table = e = spawn();
	e.classname = "worktable";
	setmodel(e, "progs/qdc_worktable.mdl");
	setsize(e, '-132 -44 -24', '132 44 10');
	e.solid = SOLID_BBOX;
	e.pvsflags = PVSF_IGNOREPVS;
	e.abslight = 0.4;
	setorigin(e, self.origin);

	made = e = spawn();
	e.classname = "enemy";
	e.netname = "The Masterpiece";
	e.bw_lair = self;
	e.qdc_mon = MON_YETI;
	setmodel(e, Made_Model(0));
	Made_Size(e);
	Gore_Set(e, "horror", BLOOD_RED);
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NONE;
	e.flags = FL_MONSTER;
	e.pvsflags = PVSF_IGNOREPVS;
	e.takedamage = DAMAGE_NO;
	Made_Strength(e);
	e.m_heavybody = 0.001;
	e.xp_base = 520;
	e.th_pain = Made_Pain;
	e.th_die = Made_Die;
	e.colormod = e.qdc_tint = '1 1 1';
	setorigin(e, self.origin);
	e.bw_mode = MST_LIE;
	e.frame = 54;
	e.think = Made_Think;
	e.nextthink = time + 0.1;

	crake = e = spawn();
	e.classname = "enemy";
	e.netname = "Doctor Crake";
	setmodel(e, "progs/qdc_crake.mdl");
	setsize(e, '-16 -16 -24', '16 16 40');
	Gore_Set(e, "horror", BLOOD_RED);
	e.solid = SOLID_SLIDEBOX;
	e.movetype = MOVETYPE_STEP;
	e.flags = FL_MONSTER;
	e.pvsflags = PVSF_IGNOREPVS;
	e.takedamage = DAMAGE_NO;
	e.health = e.max_health = 1000;
	e.scale = 1.15;
	e.colormod = e.qdc_tint = '1 1 1';
	e.m_heavybody = 0.001;
	e.crk_mode = CRK_IDLE;
	setorigin(e, self.origin + '100 -92 4');
	e.angles_y = 270;
	e.think = Crake_Think;
	e.nextthink = time + 0.2;
	self = e;
	droptofloor();
	self = oself;
	self.think = CLair_Think;
	self.nextthink = time + 0.5;
}

// Map entity: the middle of the roof, where the table is
void qdc_crakelair()
{
	float i;
	for (i = 0; i <= 4; i++)
	{
		precache_model(Made_Model(i));
		precache_model(strcat("progs/qdc_bit", ftos(i + 1), ".mdl"));
		precache_model("progs/qdc_bit6.mdl");
		precache_model("progs/qdc_sawdisc.mdl");
		precache_model("progs/v_spike.mdl");
	}
	precache_model("progs/qdc_madehead.mdl");
	precache_model("progs/qdc_worktable.mdl");
	precache_model("progs/qdc_crake.mdl");
	precache_sound("plats/plat1.wav");
	precache_sound("shalrath/attack.wav");
	precache_sound("shalrath/attack2.wav");
	precache_sound("ogre/ogdrag.wav");
	precache_sound("ogre/ogsawatk1.wav");
	precache_sound("plats/plat2.wav");
	precache_sound("doors/runetry.wav");
	precache_sound("doors/drclos4.wav");
	precache_sound("player/pain4.wav");
	precache_sound("zombie/z_miss.wav");
	float n = tokenize(CRAKE_LINES);
	for (i = 0; i < n; i++)
		precache_sound(strcat("qdc/crake_", argv(i), ".ogg"));
	made_lair = self;
	crake = made = made_table = world;
	scene_bolted = scene_up = scene_done = 0;
	self.classname = "crakelair";
	self.solid = SOLID_NOT;
	self.think = CLair_Fill;
	self.nextthink = time + 0.6;
}
