// ash.qc
// The country the dragon came to: a town, a castle, and what is on top of it.
// (See for yourself first. It is a long way round, but you will know it when
// you are there.)
//
//
//
//
//
//
// The dragon isn't hungry and isn't angry. It wears a collar it has outgrown,
// and it does one field at a time and looks up after each. The lord of Vambrace
// knew whose it was: his family used to lend them the mews.
//
// The map is drawn by tools/ash.py, everybody in it by tools/make_castle.py.
// Below Vambrace and Vambrace itself are built like the levels (tools/plans.py).

// ---------------------------------------------------------------------------
// Hot oil
// ---------------------------------------------------------------------------
void Oil_Splash(entity by, vector o, float dmg, float r)
{
	entity e, nx;
	float i, a, d;
	traceline(o + '0 0 20', o - '0 0 200', MOVE_NOMONSTERS, by);
	o = trace_endpos + '0 0 4';
	sound(by, CHAN_WEAPON, "misc/h2ohit1.wav", 1, ATTN_NORM);
	sound(by, CHAN_BODY, "player/slimbrn2.wav", 1, ATTN_NORM);
	particle(o + '0 0 10', '0 0 6', 234, 160);
	for (e = findradius(o, r + 60); e; e = nx)
	{
		nx = e.chain;
		if (!e.takedamage || e.health <= 0 || e.qdc_solidprop || FlatDist(e.origin, o) > r || fabs(e.origin_z + e.mins_z - o_z) > 60 || time < e.trap_hurt_time)
			continue;
		e.trap_hurt_time = time + 0.5;
		Hit_Elements(5, 0, 0, FALSE);
		T_Damage(e, by, dmg * ((e.classname == "player") ? 1 : 3), FlatDir(o, e.origin), 60, 0.05, FALSE);
		Hit_Clear();
	}
	for (i = 0; i < 7; i++)
	{
		a = i * 1.047;
		d = i ? r * 0.62 : 0;
		Patch_Leave(by, o + [cos(a) * d, sin(a) * d, 12], 5, 0, 4.5 + random());
	}
}

void Oil_Think()
{
	self.nextthink = time + 0.1;
	if (!self.trap_state)
	{
		if (Trap_Foot(self.origin, '58 58 0'))
		{
			self.trap_state = 1;
			sound(self, CHAN_VOICE, "qdc/oil.ogg", 1, ATTN_NORM);
			Mark(MARK_FIRE, self.origin + '0 0 2', 92, 0.85);
			return;
		}
		if (!Player_Near(self.origin, 480))
			self.nextthink = time + 0.4;
		else if (random() < 0.12)
			particle(self.origin + '0 0 185', '0 0 2', 234, 3);
		return;
	}
	self.trap_state += 1;
	self.enemy.frame = min(9, self.trap_state - 1);
	if (self.trap_state > 5 && self.trap_state < 11)
		particle(self.origin + [crandom() * 12, crandom() * 12, 140], '0 0 -14', 234, 30);
	if (self.trap_state == 10)
		Oil_Splash(self, self.origin, 27, 88);
	if (self.trap_state > 10)
	{
		self.think = SUB_Null;
		self.nextthink = 0;
	}
}

void qdc_trap_oil()
{
	self.classname = "trap_oil";
	self.netname = "hot oil";
	self.solid = SOLID_NOT;
	setorigin(self, self.origin);
	self.enemy = Trap_Model("progs/qdc_oilpot.mdl", self.origin, random() * 360);
	self.think = Oil_Think;
	self.nextthink = time + 1 + random();
}

// Over the gate, with somebody up there to see to it. It goes on as long as
// you stand about under it.
void Oilgate_Think()
{
	entity p = Player_Near(self.origin - '0 0 130', 210);
	float i;
	self.nextthink = time + 0.1;
	if (self.trap_state)
	{
		self.trap_state += 1;
		if (self.trap_state > 9 && self.trap_state < 14)
			for (i = -1; i <= 1; i++)
				particle(self.origin + [i * 130 + crandom() * 20, crandom() * 20, -20], '0 0 -14', 234, 30);
		if (self.trap_state == 13)
			for (i = -1; i <= 1; i++)
				Oil_Splash(self, self.origin + [i * 130, 0, -100], 30, 84);
		if (self.trap_state > 70)
			self.trap_state = 0;
		return;
	}
	if (!p || !p.qdc_class)
		return;
	self.trap_state = 1;
	sound(self, CHAN_VOICE, "qdc/oil.ogg", 1, 0.5);
	for (i = -1; i <= 1; i++)
		Mark(MARK_FIRE, self.origin + [i * 130, 0, -158], 88, 1.2);
	if (!self.count)
		centerprint(p, "Something is bubbling, overhead");
	self.count = 1;
}

void qdc_oilgate()
{
	self.classname = "trap_oil";
	self.netname = "hot oil";
	self.solid = SOLID_NOT;
	setorigin(self, self.origin);
	self.think = Oilgate_Think;
	self.nextthink = time + 2;
}

// ---------------------------------------------------------------------------
// The great door. Barred, until somebody has come up from below and opened it.
// ---------------------------------------------------------------------------
float Keep_Open() { return (deeds & (DEED_UNDER | DEED_HALLS)) != 0; }

void Keepdoor_Think()
{
	entity p = Player_Near(self.origin, 110);
	self.nextthink = time + 0.2;
	if (Keep_Open())
	{
		self.leaf_l.angles = '0 354 0';
		self.leaf_r.angles = '0 6 0';
		self.leaf_l.solid = self.leaf_r.solid = SOLID_NOT;
		setorigin(self.leaf_l, self.leaf_l.origin);
		setorigin(self.leaf_r, self.leaf_r.origin);
		self.nextthink = 0;
		return;
	}
	if (p && time > self.pain_finished)
	{
		self.pain_finished = time + 6;
		sound(self, CHAN_VOICE, "doors/medtry.wav", 0.8, ATTN_NORM);
		centerprint(p, "Barred, from the inside\n\nThere is a stair by the east wall, going down.\nWhatever goes down in a castle comes up in it.");
	}
}

void qdc_keepdoor()
{
	precache_model("progs/qdc_leaf.mdl");
	self.classname = "keepdoor";
	self.solid = SOLID_NOT;
	setorigin(self, self.origin - '0 0 28');
	self.leaf_l = FGate_Leaf(-1);
	self.leaf_r = FGate_Leaf(1);
	self.leaf_l.angles = '0 270 0';
	self.leaf_r.angles = '0 90 0';
	self.think = Keepdoor_Think;
	self.nextthink = time + 1;
}

// ---------------------------------------------------------------------------
// The dragon
//   breathes: it draws breath first, and then it can only turn its neck. Run
//     round it, or get behind one of the stumps
//   bites in front, sweeps with the tail behind, stamps (a ring: jump)
//   roars, and the small ones come
//   goes up, and burns the floor in lanes; comes down where the ring is, and has
//     to fold its wings: that is the time to hit it
//   Against strong heroes (DR_Proud) it does more of all this, and sooner: breathes twice,
//     bites twice, burns more lanes, and the floor goes out in a ring where it lands
// ---------------------------------------------------------------------------
#define DR_COME 0
#define DR_WALK 1
#define DR_FIRE 2
#define DR_BITE 3
#define DR_TAIL 4
#define DR_STAMP 5
#define DR_ROAR 6
#define DR_RISE 7
#define DR_LANE 8
#define DR_DOWN 9
#define DR_FOLD 10
#define DR_CALLED 11
#define DR_DIE 12
#define DR_HEALTH 9800
#define DR_IN 560            // on the ground it stays inside the ring of stumps
#define DR_UP 250

// How sure of itself it is: 0 for the first who climb up there, 1 for heroes of level 30 and more.
// It leaves less time between one thing and the next, and has more to do in each.
float DR_Proud() { return bound(0, (Threat() - 8) / 8, 1); }
void DR_Hit(entity p, float dmg, float knock) { BW_Hit(p, dmg * (1 + 0.25 * DR_Proud()), knock); }

.float dr_again;
.float dr_lanes, dr_air, dr_called, dr_yaw;
.vector dr_to;
.entity dr_parts;
void DLair_Think();

void DR_Clip(float on)
{
	entity e;
	self.solid = on ? SOLID_CORPSE : SOLID_NOT;
	self.takedamage = on ? DAMAGE_AIM : DAMAGE_NO;
	self.clickable = on;
	setorigin(self, self.origin);
	for (e = self.dr_parts; e; e = e.dr_parts)
	{
		e.solid = on ? SOLID_CORPSE : SOLID_NOT;
		e.takedamage = on ? DAMAGE_AIM : DAMAGE_NO;
		e.clickable = on;
		setorigin(e, e.origin);
	}
}

// Neck and tail: hit those and it feels it
void DR_Part(entity b, float at, float half, float up)
{
	entity e = spawn();
	e.classname = "enemy";
	e.netname = b.netname;
	e.hz_core = b;
	e.solid = SOLID_NOT;
	setsize(e, [-half, -half, -24], [half, half, up]);
	e.clickable = TRUE;
	e.health = e.max_health = 1000;
	e.m_heavybody = 0.001;
	e.flags = FL_MONSTER;
	e.blood = BLOOD_RED;
	e.pvsflags = PVSF_IGNOREPVS;
	e.m_far = at;
	e.owner = b;
	e.think = SUB_Null;
	e.dr_parts = b.dr_parts;
	b.dr_parts = e;
}

void DR_Carry()
{
	entity e;
	makevectors([0, self.angles_y, 0]);
	vector f = v_forward;
	for (e = self.dr_parts; e; e = e.dr_parts)
	{
		setorigin(e, self.origin + f * e.m_far);
		e.fx_burn_until = e.fx_pois_until = e.fx_cold_until = 0;
		e.health = max(1, self.health);
		e.max_health = self.max_health;
	}
}

float DR_Turn(vector to, float rate)
{
	float turn = vectoyaw(to - self.origin) - self.angles_y;
	while (turn > 180) turn -= 360;
	while (turn < -180) turn += 360;
	self.angles_y += bound(-rate, turn, rate);
	return turn;
}

void DR_Step(vector d, float sp)
{
	vector o = self.origin + d * sp;
	vector c = self.bw_lair.origin;
	if (FlatDist(o, c) > DR_IN)
		o = c + FlatDir(c, o) * DR_IN;
	setorigin(self, [o_x, o_y, c_z]);
}

// Everybody within r who is on the side of it given by `side` (1 front, -1 behind, 0 all round)
void DR_Around(float r, float side, float dmg, float knock, float jump)
{
	entity p;
	makevectors([0, self.angles_y, 0]);
	vector f = v_forward;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0 || !p.takedamage || FlatDist(p.origin, self.origin) > r || (side && FlatDir(self.origin, p.origin) * f * side < 0.3))
			continue;
		if (jump && !(p.flags & FL_ONGROUND))
			continue;
		DR_Hit(p, dmg, knock);
	}
}

void DR_Whelps(float want)
{
	entity e;
	float n = 0, i;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e != self && !e.hz_core && e.health > 0)
			n++;
	for (i = 0; i < want && n < 8 + 3 * DR_Proud(); i++)
	{
		float a = random() * 6.283;
		vector o = self.bw_lair.origin + [cos(a) * 900, sin(a) * 900, 10];
		tracebox(o, VEC_HULL_MIN, '16 16 40', o - '0 0 60', MOVE_NORMAL, self);
		if (trace_startsolid || trace_fraction == 1 || Spot_Occupied(trace_endpos))
			continue;
		e = Mon_Create(MON_WYRMLING, trace_endpos, 0, TRUE);
		Mon_Lesser(e);
		monsters_total += 1;
		n++;
	}
}

void DR_Choose(vector to, float d)
{
	float r = random(), ph = BW_Phase();
	makevectors([0, self.angles_y, 0]);
	float ahead = FlatDir(self.origin, to) * v_forward;
	if (self.dr_air < time)
	{
		self.dr_air = time + 42 - ph * 5 - 8 * DR_Proud();
		BW_Set(DR_RISE, 0);
		return;
	}
	if (d < 250 && ahead < 0.2 && r < 0.75)
	{
		BW_Set(DR_TAIL, 0);
		return;
	}
	if (d < 290 && ahead > 0.6 && r < 0.45)
	{
		BW_Set(DR_BITE, 0);
		return;
	}
	if (time > self.bw_call && r < 0.7)
	{
		self.bw_call = time + 26 - ph * 3;
		BW_Set(DR_ROAR, 0);
		return;
	}
	if (r < 0.62)
		BW_Set(DR_FIRE, 0);
	else
		BW_Set((d < 420) ? DR_STAMP : DR_FIRE, 0);
}

// Where the next lane runs: across the floor, through whoever it is after
void DR_NextLane(entity t)
{
	vector c = self.bw_lair.origin, to = t.origin + t.velocity * 0.4;
	float a = random() * 6.283;
	vector d = [cos(a), sin(a), 0];
	if (FlatDist(self.origin, to) > 300)
		d = FlatDir(self.origin, to);
	self.bw_dir = d;
	float back = (to - c) * d + 900;
	self.qdc_pos = to - d * back;
	self.qdc_pos_z = c_z + DR_UP;
	self.dr_to = to + d * (1800 - back);
	self.dr_to_z = c_z + DR_UP;
}

void DR_Home()
{
	entity p, l = self.bw_lair, e, nx;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = 0;
	l.health = min(1, self.health / self.max_health + 0.4);
	l.think = DLair_Think;
	l.nextthink = time + 6;
	for (e = self.dr_parts; e; e = nx)
	{
		nx = e.dr_parts;
		remove(e);
	}
	boss = world;
	remove(self);
}

void DR_Think()
{
	entity p, t = self.enemy;
	float d, f, ph = BW_Phase(), i, proud = DR_Proud();
	vector c = self.bw_lair.origin, o, q;
	self.nextthink = time + 0.1;
	self.hitstop_until = 0;
	self.velocity = '0 0 0';
	Flash_Update(self);
	if (self.bw_mode == DR_DIE)
	{
		self.m_f += 1;
		f = self.m_f;
		self.frame = 90 + min(13, floor(f / 3));
		if (f == 34)
		{
			Team_Shake(self.origin, 1600, 1);
			sound(self, CHAN_WEAPON, "weapons/r_exp3.wav", 1, 0.2);
			particle(self.origin, '0 0 5', 100, 255);
		}
		if (f == 60)
		{
			Boss_Gone_Hall(self.bw_lair);
			Team_Print((deeds & DEED_WYRM) ? "The dragon is dead\n\nagain. Somebody has a good many of them" : "The dragon is dead\n\nThere is a collar on it, and a ring on the collar.\nFrom a long way off, further than you can see,\nsomebody whistles for it. Twice. Then stops.");
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				stuffcmd(p, "play qdc/whistle.ogg\n");
			Deeds_Set(deeds | DEED_WYRM);
			self.nextthink = 0;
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
	if (!t || t.health <= 0 || t.classname != "player" || (self.bw_mode == DR_WALK && random() < 0.02))
	{
		t = world;
		d = 99999;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && FlatDist(p.origin, c) < self.bw_lair.height + 60 && vlen(p.origin - self.origin) * (0.6 + random()) < d)
			{
				t = p;
				d = vlen(p.origin - self.origin);
			}
		self.enemy = self.goalentity = t;
	}
	if (!t)
	{
		if (!self.kp_last)
			self.kp_last = time;
		self.frame = floor(time * 8) % 8;
		if (time > self.kp_last + 4)
			DR_Home();
		return;
	}
	self.kp_last = 0;
	d = FlatDist(self.origin, t.origin);
	self.m_f += 1;
	f = self.m_f;
	DR_Carry();
	switch (self.bw_mode)
	{
	case DR_COME:
		// Out of the north, round once, and down
		self.frame = 56 + f % 12;
		o = c + [cos(f * 0.12 + 1) * 820, sin(f * 0.12 + 1) * 820, DR_UP + 40];
		self.angles_y = vectoyaw(o - self.origin);
		self.movetype = MOVETYPE_NOCLIP;
		self.velocity = (o - self.origin) * 10;
		if (f % 6 == 1)
			sound(self, CHAN_WEAPON, "qdc/wing.ogg", 1, 0.2);
		if (f == 14)
			sound(self, CHAN_VOICE, "qdc/roar.ogg", 1, 0);
		if (f > 46)
		{
			self.dr_to = c + '0 120 0';
			BW_Set(DR_DOWN, 0);
		}
		return;

	case DR_WALK:
		self.frame = 8 + f % 8;
		if (f % 8 == 0)
		{
			sound(self, CHAN_BODY, "shambler/smack.wav", 0.5, 0.6);
			Team_Shake(self.origin, 500, 0.15);
		}
		if (!self.dr_called && self.health < self.max_health * 0.4)
		{
			self.dr_called = TRUE;
			BW_Set(DR_CALLED, 0);
			return;
		}
		DR_Turn(t.origin, 5 + ph + proud * 2);
		makevectors([0, self.angles_y, 0]);
		q = v_forward;
		if (d > 210)
			DR_Step(q, 9 + ph * 2 + proud * 3);
		if (time > self.bw_next)
			DR_Choose(t.origin, d);
		return;

	case DR_FIRE:
		if (f <= 11)
		{
			// Drawing breath. All of it goes one way after this
			self.frame = 16 + min(4, floor(f / 2));
			DR_Turn(t.origin, 7);
			if (f == 1)
				self.dr_again = (random() < proud * (ph - 1) * 0.45);
			if (f == 2 || f == 6)
				sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 0.7, 0.3);
			makevectors([0, self.angles_y, 0]);
			o = self.origin + v_forward * 190 + '0 0 50';
			q = randomvec() * 70;
			particle(o + q, q * -0.12, 234, 24);
			for (i = -2; i <= 2; i++)
			{
				makevectors([0, self.angles_y + i * 17, 0]);
				particle(self.origin + v_forward * (220 + random() * 420) - '0 0 18', '0 0 1', 234, 6);
			}
			return;
		}
		i = f - 11;
		self.frame = 21 + min(6, floor(i / 4));
		if (i == 1)
			sound(self, CHAN_WEAPON, "qdc/breath.ogg", 1, 0.2);
		if (i == 1)
			self.dr_yaw = (random() < 0.5) ? 1 : -1;
		// The neck goes from one side to the other
		makevectors([0, self.angles_y + 40 * cos(i / 26 * M_PI) * self.dr_yaw, 0]);
		o = self.origin + v_forward * 170 + '0 0 34';
		q = v_forward * 640 - '0 0 24';
		Puff(self, o, q + randomvec() * 40, 11 * (1 + 0.25 * proud), 6, 1.05, 0.75);
		Puff(self, o, q * 0.86 + randomvec() * 60, 11 * (1 + 0.25 * proud), 6, 1.05, 0.6);
		if (i % 3 == 0)
		{
			traceline(o, o + v_forward * (200 + random() * 330), MOVE_NOMONSTERS, self);
			Patch_Leave(self, trace_endpos, 6, 0, 3 + ph + proud * 2);
		}
		if (i >= 26 && self.dr_again)
		{
			// It has breath left, and brings its neck back the other way, after whoever ran round it
			self.dr_again = FALSE;
			self.m_f = 5;
			return;
		}
		if (i >= 26)
		{
			self.bw_next = time + (1.5 - ph * 0.3) * (1 - 0.4 * proud);
			BW_Set(DR_WALK, 0);
		}
		return;

	case DR_BITE:
		self.frame = 28 + min(7, floor(f * 0.7));
		if (f < 5)
		{
			DR_Turn(t.origin, 9);
			makevectors([0, self.angles_y, 0]);
			self.qdc_pos = self.origin + v_forward * 215;
		}
		if (f == 4)
			Mark(MARK_FIRE, self.qdc_pos - '0 0 22', 105, 0.45);
		if (f == 8)
		{
			sound(self, CHAN_WEAPON, "demon/dhit2.wav", 1, 0.3);
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && FlatDist(p.origin, self.qdc_pos) < 112)
					DR_Hit(p, 34, 300);
		}
		if (f >= 13)
		{
			if (random() < proud * 0.6 && d < 330)
			{
				BW_Set(DR_BITE, 0);             // and again, at whoever is there now
				return;
			}
			self.bw_next = time + 0.8 * (1 - 0.4 * proud);
			BW_Set(DR_WALK, 0);
		}
		return;

	case DR_TAIL:
		self.frame = 46 + min(9, floor(f * 0.75));
		if (f == 1)
			Mark(MARK_FIRE, self.origin - '0 0 22', 290, 0.7);
		if (f == 4)
			sound(self, CHAN_WEAPON, "qdc/wing.ogg", 1, 0.3);
		if (f == 7)
			DR_Around(300, -1, 28, 480, TRUE);
		if (f == 9)
			DR_Around(270, 0, 20, 420, TRUE);
		if (f >= 13)
		{
			self.bw_next = time + 0.7;
			BW_Set(DR_WALK, 0);
		}
		return;

	case DR_STAMP:
		self.frame = 110 + min(7, floor(f * 0.6));
		if (f == 2)
			sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 1, 0.3);
		if (f == 9 || (f == 21 && ph >= 2) || (f == 33 && ph >= 3))
		{
			makevectors([0, self.angles_y, 0]);
			q = self.origin + v_forward * 100;
			sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, 0.2);
			Team_Shake(self.origin, 1200, 0.7);
			particle(q - '0 0 16', '0 0 5', 100, 200);
			Stomp(self, q, 24, 900, 1.2);
			DR_Around(170, 0, 20, 300, FALSE);
		}
		if (f > 13 && ph >= 2 && f < 14 + (ph - 1) * 12)
			self.frame = 110 + min(7, floor(((f - 1) % 12) * 0.6));
		if (f >= 4 + ph * 12)
		{
			self.bw_next = time + 0.9;
			BW_Set(DR_WALK, 0);
		}
		return;

	case DR_ROAR:
		self.frame = 36 + min(9, floor(f / 2.6));
		if (f == 5)
		{
			sound(self, CHAN_VOICE, "qdc/roar.ogg", 1, 0);
			Team_Shake(self.origin, 1600, 0.8);
		}
		if (f == 14)
			DR_Whelps(2 + party_size + rint(proud * 2));
		if (f >= 27)
		{
			self.bw_next = time + 0.6;
			BW_Set(DR_WALK, 0);
		}
		return;

	case DR_CALLED:
		// Somebody whistles. It stops, and looks north, and then it is in a hurry
		self.frame = (f < 22) ? f % 8 : 36 + min(9, floor((f - 22) / 2.6));
		if (f == 1)
		{
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				stuffcmd(p, "play qdc/whistle.ogg\n");
			Team_Print("A long way off, somebody whistles\n\nand it looks up");
		}
		if (f < 22)
			DR_Turn(self.origin + '0 1000 0', 14);
		if (f == 26)
		{
			sound(self, CHAN_VOICE, "qdc/roar.ogg", 1, 0);
			Team_Shake(self.origin, 1600, 1);
		}
		if (f >= 48)
		{
			self.dr_air = 0;
			self.bw_next = time;
			BW_Set(DR_WALK, 0);
		}
		return;

	case DR_RISE:
		self.frame = 104 + min(5, floor(f / 2));
		if (f == 1)
		{
			sound(self, CHAN_WEAPON, "qdc/wing.ogg", 1, 0.2);
			DR_Around(260, 0, 10, 520, FALSE);
		}
		if (f == 6)
		{
			DR_Clip(FALSE);
			sound(self, CHAN_WEAPON, "qdc/wing.ogg", 1, 0.2);
		}
		if (f > 5)
			self.velocity = [0, 0, 420];
		if (f >= 12)
		{
			self.frame = 56;
			self.dr_lanes = 1 + ph + rint(proud * 1.4);
			DR_NextLane(t);
			BW_Set(DR_LANE, 0);
		}
		return;

	case DR_LANE:
		// Off to where the lane starts, along it, and off to the next
		if (!self.count)
		{
			self.frame = 56 + f % 12;
			q = self.qdc_pos - self.origin;
			if (f % 6 == 1)
				sound(self, CHAN_WEAPON, "qdc/wing.ogg", 1, 0.2);
			if (vlen(q) > 90 && f < 40)
			{
				self.velocity = normalize(q) * min(1150, vlen(q) * 5);
				self.angles_y = vectoyaw(q);
			}
			else
			{
				self.count = 1;
				self.m_f = 0;
				self.angles_y = vectoyaw(self.bw_dir);
				for (i = 200; i < 1650; i += 150)
				{
					o = self.qdc_pos + self.bw_dir * i;
					if (FlatDist(o, c) < 1250)
						Mark(MARK_FIRE, [o_x, o_y, c_z - 22], 84, 1 + i / 900);
				}
				sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 1, 0);
			}
			return;
		}
		self.frame = 68 + f % 12;
		self.angles_y = vectoyaw(self.bw_dir);
		if (f < 8)
			return;
		if (f == 8)
			sound(self, CHAN_WEAPON, "qdc/breath.ogg", 1, 0);
		self.velocity = self.bw_dir * 860;
		o = self.origin + self.bw_dir * 150;
		Puff(self, o - '0 0 20', self.bw_dir * 560 + '0 0 -560' + randomvec() * 60, 14, 6, 0.55, 0.9);
		q = o + self.bw_dir * 190;
		if (FlatDist(q, c) < 1290)
		{
			q_z = c_z;
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && time > p.puff_next && FlatDist(p.origin, q) < 84)
				{
					p.puff_next = time + 0.6;
					Hit_Elements(6, 0, 0, FALSE);
					DR_Hit(p, 24, 120);
					Hit_Clear();
				}
			particle(q - '0 0 10', '0 0 6', 234, 70);
			Patch_Leave(self, q, 6, 0, 4 + ph + proud * 2);
		}
		if ((self.dr_to - self.origin) * self.bw_dir < 0 || f > 34)
		{
			self.count = 0;
			self.dr_lanes -= 1;
			if (self.dr_lanes > 0)
			{
				DR_NextLane(t);
				BW_Set(DR_LANE, 0);
				return;
			}
			o = t.origin;
			if (FlatDist(o, c) > DR_IN - 60)
				o = c + FlatDir(c, o) * (DR_IN - 60);
			self.dr_to = [o_x, o_y, c_z];
			BW_Set(DR_DOWN, 0);
		}
		return;

	case DR_DOWN:
		q = self.dr_to + [0, 0, DR_UP] - self.origin;
		if (!self.count)
		{
			// Over the place first
			self.frame = 56 + f % 12;
			if (f % 6 == 1)
				sound(self, CHAN_WEAPON, "qdc/wing.ogg", 1, 0.2);
			self.velocity = normalize(q) * min(1000, vlen(q) * 5);
			if (vlen(q) > 60)
				self.angles_y = vectoyaw(q);
			if (vlen(q) < 60 || f > 40)
			{
				self.count = 1;
				self.m_f = 0;
				Mark(MARK_FIRE, self.dr_to - '0 0 22', 230, 1.1);
			}
			return;
		}
		self.frame = 80 + min(5, floor(f / 2));
		self.velocity = (self.dr_to - self.origin) * ((f < 5) ? 0.6 : 4);
		if (f >= 11)
		{
			self.velocity = '0 0 0';
			setorigin(self, self.dr_to);
			self.count = 0;
			DR_Clip(TRUE);
			sound(self, CHAN_WEAPON, "weapons/r_exp3.wav", 1, 0.2);
			particle(self.origin - '0 0 16', '0 0 6', 100, 255);
			Team_Shake(self.origin, 1400, 1);
			DR_Around(240, 0, 32, 520, FALSE);
			if (proud > 0.3)
				Stomp(self, self.origin, 18 + 8 * proud, 900, 1.2);      // the floor goes out in a ring: jump
			BW_Set(DR_FOLD, 0);
		}
		return;

	case DR_FOLD:
		// Its shirt over its head
		self.frame = (f < 8) ? 86 + (f & 3) : f % 8;
		if (f == 2)
			sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 0.7, 0.3);
		if (f >= 34 - ph * 3 - proud * 5)
		{
			self.bw_next = time + 0.3;
			BW_Set(DR_WALK, 0);
		}
		return;
	}
}

void DR_Pain(entity attacker, float damage)
{
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 4;
	sound(self, CHAN_BODY, "qdc/roarhurt.ogg", 0.7, 0.4);
}

void DR_Die(entity attacker, float overkill, float heavy)
{
	entity e, nx;
	vector o = self.origin;
	self.bw_mode = DR_DIE;
	self.m_f = 0;
	self.nextthink = time + 0.1;
	self.velocity = '0 0 0';
	self.solid = SOLID_NOT;
	self.takedamage = DAMAGE_NO;
	self.clickable = FALSE;
	for (e = self.dr_parts; e; e = nx)
	{
		nx = e.dr_parts;
		remove(e);
	}
	self.dr_parts = world;
	setorigin(self, [o_x, o_y, self.bw_lair.origin_z]);
	sound(self, CHAN_VOICE, "qdc/roar.ogg", 1, 0);
	Lair_Spoils(attacker, o, 8, !(deeds & DEED_WYRM));
	Epic_Drop(o + '0 -50 16', (deeds & DEED_WYRM) ? 0.15 : 0.5);
	Letter_Drop([o_x, o_y - 150, self.bw_lair.origin_z], 1);
	Graft_Boss(o + '-60 -40 16', "The Dragon of Vambrace");
}

void DLair_Think()
{
	self.nextthink = time + 0.2;
	entity p = Player_Near(self.origin, self.height - 240), e;
	if (!p || !p.qdc_class || boss)
		return;
	e = spawn();
	boss = e;
	e.classname = "enemy";
	e.netname = "The Dragon of Vambrace";
	e.bw_lair = self;
	e.qdc_mon = MON_WYRMLING;
	setmodel(e, "progs/qdc_dragon.mdl");
	setsize(e, '-88 -88 -24', '88 88 130');
	Gore_Set(e, "horror", BLOOD_RED);
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NOCLIP;
	e.flags = FL_MONSTER;
	e.pvsflags = PVSF_IGNOREPVS;
	e.takedamage = DAMAGE_NO;
	e.health = DR_HEALTH * BOSS_TOUGH * autocvar_qdc_enemy_health * Threat_Health(Threat()) / Threat_Health(1);
	Boss_ReadyFor(e, 0.85);
	e.max_health = e.health;
	if (self.health)
		e.health = e.max_health * self.health;
	e.m_heavybody = 0.001;
	e.xp_base = 700;
	e.enemy = e.goalentity = p;
	e.th_pain = DR_Pain;
	e.th_die = DR_Die;
	e.colormod = e.qdc_tint = '1 1 1';
	e.dr_air = time + 34 - 10 * DR_Proud();
	e.bw_call = time + 26;
	setorigin(e, self.origin + '300 1500 420');
	DR_Part(e, 175, 46, 100);
	DR_Part(e, -140, 44, 60);
	entity oself = self;
	self = e;
	BW_Set(DR_COME, 0);
	self.think = DR_Think;
	self.nextthink = time + 0.1;
	Boss_Tell();
	self = oself;
	Team_Print("THE DRAGON OF VAMBRACE\n\nIt goes round once, to see what you are");
	self.think = SUB_Null;
	self.nextthink = 0;
}

// height: how far the floor goes
void qdc_dragonlair()
{
	precache_model("progs/qdc_dragon.mdl");
	self.classname = "dragonlair";
	self.solid = SOLID_NOT;
	Deeds_Set(deeds | DEED_HALLS);
	self.think = DLair_Think;
	self.nextthink = time + 2;
}
