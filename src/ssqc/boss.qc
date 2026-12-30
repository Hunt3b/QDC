// boss.qc
// The thing in the lava at the end of level 4 (uses Quake's Chthon model).
//
//   Always   the ground erupts under anyone standing right next to it
//   Phase 1  throws lava balls; each marks the floor where it will land
//   Phase 2  (below 66% health) also raises fire pillars around the arena and calls fiends
//   Phase 3  (below 33%) faster, throws three at a time
//
// Three storm pylons stand around the arena. Each works once: it chains the
// boss with lightning for a big hit and leaves it stunned and open.

void SUB_UseTargets(entity from, entity activator);
void Use_All(string tn, entity activator);

var float autocvar_qdc_boss_health = 11000;
var float autocvar_qdc_boss = 0;      // testing: 1-8 picks which boss

void Evt_Begin(float type);
void Evt_End(entity p);
void Horror_Wake(float k);
void Delve_Sizes(entity b);
void Delve_Spoils(vector o);
string Horror_Name(float k);
void Graft_Boss(vector org, string whose);

.float bs_phase, bs_next, bs_mode, bs_pillar, bs_close;
#define BS_HIDDEN 0
#define BS_RISE 1
#define BS_IDLE 2
#define BS_THROW 3
#define BS_SHOCK 4
#define BS_DIE 5

// Its name for everyone's screen, sent again now and then for late joiners
void Boss_Tell()
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		Evt_Begin(EVT_BOSS);
		WriteString(MSG_MULTICAST, boss.netname);
		Evt_End(p);
	}
}

// It has finished dying: the way out opens.
void Boss_Gone()
{
	entity p;
	SUB_UseTargets(self, self.enemy);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = 0;
	boss = world;
	remove(self);
}

entity Boss_PickTarget()
{
	entity best = world, p;
	float n = 0;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && vlen(p.origin - self.origin) < 1100)
		{
			n++;
			if (random() * n < 1)
				best = p;
		}
	return best;
}

// A ring on the floor where something is about to land.
void Mark_Think()
{
	self.nextthink = time + 0.1;
	float i, a;
	for (i = 0; i < 6; i++)
	{
		a = i * 1.047 + time * 3;
		particle(self.origin + [cos(a) * self.mi_radius * 0.6, sin(a) * self.mi_radius * 0.6, 4], '0 0 1', 234, 4);
	}
	if (time < self.attack_finished)
		return;
	if (self.qdc_kind == 1)     // fire pillar
	{
		Explode(self.origin + '0 0 24', self.owner, 34, self.mi_radius, self.owner);
		te_lavasplash(self.origin - '0 0 20');
	}
	remove(self);
}

void Boss_Mark(vector org, float radius, float delay, float pillar)
{
	entity m = spawn();
	m.classname = "mark";
	m.owner = boss;
	setorigin(m, org);
	m.mi_radius = radius;
	m.qdc_kind = pillar;
	m.attack_finished = time + delay;
	m.think = Mark_Think;
	m.nextthink = time + 0.05;
}

void Boss_BallTouch();
void Boss_Throw(float side)
{
	entity t = Boss_PickTarget();
	if (!t)
		return;
	float n = (self.bs_phase >= 3) ? 3 : 1;
	float i;
	makevectors([0, self.angles_y, 0]);
	vector org = self.origin + v_forward * 100 + v_right * side * 100 + '0 0 200';
	sound(self, CHAN_WEAPON, "boss1/throw.wav", 1, ATTN_NONE);
	for (i = 0; i < n; i++)
	{
		vector at = t.origin + t.velocity * (0.5 + random() * 0.4);
		if (i) at = t.origin + [crandom() * 200, crandom() * 200, 0];
		entity m = Grenade_Lob(self, org, at, 40, 120, 3);
		// A slow, high lob with the landing spot marked.
		float ft = 1.15;
		m.velocity = [(at_x - org_x) / ft, (at_y - org_y) / ft, (at_z - 20 - org_z) / ft + 400 * ft];
		setmodel(m, "progs/lavaball.mdl");
		setsize(m, '0 0 0', '0 0 0');
		m.scale = 1.6;
		m.effects = EF_DIMLIGHT;
		m.touch = Boss_BallTouch;
		traceline(at, at - '0 0 200', MOVE_NOMONSTERS, self);
		Boss_Mark(trace_endpos, 100, ft, 0);
	}
}

void Boss_BallTouch()
{
	if (other == self.owner)
		return;
	Grenade_Explode();
}

void Boss_Pillars()
{
	entity p;
	float i;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0)
			continue;
		traceline(p.origin, p.origin - '0 0 200', MOVE_NOMONSTERS, p);
		Boss_Mark(trace_endpos, 80, 1.1, 1);
		for (i = 0; i < 3; i++)
		{
			vector o = p.origin + [crandom() * 260, crandom() * 260, 40];
			traceline(o, o - '0 0 300', MOVE_NOMONSTERS, p);
			if (Contents_At(trace_endpos + '0 0 4') == CONTENT_EMPTY)
				Boss_Mark(trace_endpos, 80, 1.2 + random() * 0.6, 1);
		}
	}
}

void Boss_CallFiends()
{
	// Uses the ambush spots marked for the boss fight.
	Use_All((self.bs_phase == 2) ? "boss_wave1" : "boss_wave2", self);
}

.float gt_next, gt_mode;
void Hall_Done(entity b);
.vector gt_home, hz_home;
float Furnace_Turn(entity b, entity t);       // halls.qc
void Boss_Think()
{
	Flash_Update(self);
	self.hitstop_until = 0;
	self.velocity = '0 0 0';
	self.nextthink = time + 0.1;
	self.m_f += 1;
	float f = self.m_f;

	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = bound(0.001, self.health / self.max_health, 1);

	if (self.bs_mode == BS_RISE)
	{
		self.frame = min(f, 16);
		if (f == 1 || f == 8)
			te_lavasplash(self.origin);
		if (f >= 17)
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
		self.frame = 48 + min(floor(f / 2), 8);
		if (f % 3 == 0)
			te_explosion(self.origin + [crandom() * 100, crandom() * 100, 40 + random() * 200]);
		if (f == 20)
		{
			te_lavasplash(self.origin);
			Boss_Gone();
		}
		return;
	}

	entity t = Boss_PickTarget();
	if (t)
	{
		self.ideal_yaw = vectoyaw(t.origin - self.origin);
		self.yaw_speed = 14;
		changeyaw();
	}

	if (self.bs_mode == BS_SHOCK)
	{
		self.frame = 80 + (f % 10);
		if (f >= 32)
		{
			self.bs_mode = BS_IDLE;
			self.m_f = 0;
			self.bs_next = time + 0.6;
		}
		return;
	}

	if (Furnace_Turn(self, t))
		return;

	// Phase changes
	float frac = self.health / self.max_health;
	float want = (frac < 0.33) ? 3 : ((frac < 0.66) ? 2 : 1);
	if (want > self.bs_phase)
	{
		self.bs_phase = want;
		sound(self, CHAN_VOICE, "boss1/sight1.wav", 1, ATTN_NONE);
		Boss_CallFiends();
		self.gt_next = min(self.gt_next, time + 1.5);
	}

	if (self.bs_mode == BS_THROW)
	{
		self.frame = 57 + min(f, 22);
		if (f == 8) Boss_Throw(1);
		if (f == 19) Boss_Throw(-1);
		if (f >= 22)
		{
			self.bs_mode = BS_IDLE;
			self.m_f = 0;
			self.bs_next = time + ((self.bs_phase >= 3) ? 0.3 : 1);
		}
		return;
	}

	// Idle sway between attacks
	self.frame = 17 + (f % 31);
	if (!t)
		return;
	if (self.bs_phase >= 2 && time > self.bs_pillar)
	{
		self.bs_pillar = time + ((self.bs_phase >= 3) ? 4.5 : 6.5);
		Boss_Pillars();
	}
	// Stand at its feet and the floor under you erupts: hit, then step aside.
	if (time > self.bs_close)
	{
		self.bs_close = time + ((self.bs_phase >= 3) ? 2 : 3);
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && FlatDist(p.origin, self.origin) < 280)
			{
				traceline(p.origin, p.origin - '0 0 200', MOVE_NOMONSTERS, p);
				Boss_Mark(trace_endpos, 90, 0.9, 1);
			}
	}
	if (time > self.bs_next)
	{
		self.bs_mode = BS_THROW;
		self.m_f = 0;
	}
}

void Boss_Pain(entity attacker, float damage)
{
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 2.5;
	sound(self, CHAN_VOICE, "boss1/pain.wav", 0.7, ATTN_NONE);
}

void Boss_Die(entity attacker, float overkill, float heavy)
{
	self.enemy = attacker;
	self.bs_mode = BS_DIE;
	self.m_f = 0;
	self.clickable = FALSE;
	self.solid = SOLID_NOT;
	self.nextthink = time + 0.1;
	sound(self, CHAN_VOICE, "boss1/death.wav", 1, ATTN_NONE);
	if (attacker.classname == "player")
		attacker.qdc_kills += 1;
	Xp_Kill(self);
	// Everything it called dies with it.
	entity e, nx;
	for (e = find(world, classname, "enemy"); e; e = nx)
	{
		nx = find(e, classname, "enemy");
		if (e != self)
		{
			dmg_explosive = TRUE;
			T_Damage(e, world, 5000, '0 0 1', 200, 0, TRUE);
			dmg_explosive = FALSE;
		}
	}
	float i;
	if (self.hz_small)
	{
		Delve_Spoils(self.qdc_pos);
		Graft_Boss(self.qdc_pos + '0 -60 16', self.netname);
		return;
	}
	for (i = 0; i < 6; i++)
		Loot_EnemyDrop(self.qdc_pos + [crandom() * 120, crandom() * 60, 16], 1, 0);
	if (run_num)
		Epic_Drop(self.qdc_pos + '0 40 16', 0.1);
	// The first time the campaign is won there is always a legendary
	if (run_num)
		Boss_Prize(self.qdc_pos + '0 0 16', FALSE);
	else
	{
		Hoard_Rise(self.qdc_pos, HOARD_BOSS);
		Loot_Drop(Leg_Random(), self.qdc_pos + '0 0 16');
		Word_Drop(self.qdc_pos + '-50 0 16');
	}
	Loot_Drop(Gem_Random(0.6), self.qdc_pos + '0 0 16');
	Graft_Boss(self.qdc_pos + '0 -60 16', self.netname);
}

void Boss_Wake(entity activator)
{
	self.used = __NULL__;
	entity p;
	boss = self;
	self.classname = "enemy";
	self.netname = Horror_Name(self.hz_kind);
	self.movetype = MOVETYPE_NONE;
	self.pvsflags = PVSF_IGNOREPVS;
	if (self.hz_kind == HZ_FURNACE)
	{
		setmodel(self, "progs/boss.mdl");
		setsize(self, '-112 -112 -24', '112 112 256');
		self.solid = SOLID_SLIDEBOX;
		self.gt_home = self.origin;
		self.hz_home = self.origin + '0 0 80';          // the floor round the pit
		self.gt_next = time + 26;
	}
	self.flags = FL_MONSTER;
	self.health = autocvar_qdc_boss_health * BOSS_TOUGH * autocvar_qdc_enemy_health * Threat_Health(Threat()) / Threat_Health(3);
	if (delve_on)
		Delve_Sizes(self);
	Boss_Ready(self);
	self.max_health = self.health;
	self.m_heavybody = 0.001;
	self.xp_base = 400;
	self.takedamage = DAMAGE_NO;
	self.th_pain = Boss_Pain;
	self.th_die = Boss_Die;
	self.bs_phase = 1;
	self.bs_mode = BS_RISE;
	self.m_f = 0;
	self.angles_y = 270;
	self.think = Boss_Think;
	self.nextthink = time + 0.1;
	if (self.hz_kind != HZ_FURNACE)
		Horror_Wake(self.hz_kind);
	Boss_Tell();
	sound(self, CHAN_VOICE, "boss1/sight1.wav", 1, ATTN_NONE);
	sound(self, CHAN_BODY, "boss1/out1.wav", 1, ATTN_NONE);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		centerprint(p, strcat(self.netname, " wakes\n\nCharge the storm pylons to stun it\nThe hall is in this fight too, on both sides"));
}

// Map entity: qdc_pos = dry floor where its loot lands, target = what opens when it dies.
void qdc_boss()
{
	self.solid = SOLID_NOT;
	self.classname = "boss_waiting";
	self.used = Boss_Wake;
	monsters_total += 1;
}

// A storm pylon: press it (walk into it) to shock the boss. Works once.
void Pylon_Think()
{
	Think_In(0.1);
	if (self.qdc_kind)
		return;
	particle(self.origin + [crandom() * 10, crandom() * 10, 40 + random() * 50], '0 0 1', 225, 3);
	if (!boss || boss.bs_mode == BS_RISE || boss.bs_mode == BS_DIE || !boss.takedamage)
		return;
	entity e = findradius(self.origin, 84);
	while (e)
	{
		if (e.classname == "player" && e.health > 0)
		{
			self.qdc_kind = 1;
			self.colormod = '0.35 0.35 0.35';
			vector top = self.origin + '0 0 90';
			te_lightning3(self, top, boss.origin + '0 0 160');
			te_lightning3(boss, top, boss.origin + '0 0 80');
			sound(self, CHAN_AUTO, "misc/power.wav", 1, ATTN_NONE);
			sound(boss, CHAN_BODY, "boss1/pain.wav", 1, ATTN_NONE);
			if (boss.gt_mode)
				Hall_Done(boss);           // whatever it was doing with the hall, it stops
			boss.bs_mode = BS_SHOCK;
			boss.m_f = 0;
			T_Damage(boss, e, boss.max_health * 0.12, '0 0 0', 0, 0, TRUE);
			return;
		}
		e = e.chain;
	}
}

void qdc_pylon()
{
	setmodel(self, self.model);
	self.solid = SOLID_BSP;
	self.movetype = MOVETYPE_PUSH;
	self.classname = "pylon";
	self.think = Pylon_Think;
	Think_In(1);
}
