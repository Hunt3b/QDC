// pans.qc
// Where the sea was. (The map is drawn by tools/pans.py, the people in it by
// tools/make_deep.py; what they answer when they are asked is src/csqc/lore.qc.)
//
//
//
//
//
//
// One of the wrecks at the deep end isn't one. She has grown, and she wears what
// fits. The fight is over what she is wearing:
//   in her hull she feels half of it, and she has its guns: she turns side-on, and
//     there are rings on the floor in rows where the shot will come down
//   she stamps with the front four: the ring goes a long way, and it stuns
//   claws, close to; and she digs, and comes up under somebody
//   twice the hull gives out, and she runs for another. There are three about.
//     Break them before she gets there and she has to go on without

#define FOLK_MARL 32
#define FOLK_OAKUM 33
#define FOLK_NONNA 34

#define MD_RISE 0
#define MD_WALK 1
#define MD_SNAP 2
#define MD_STOMP 3
#define MD_BROAD 4
#define MD_DIG 5
#define MD_UNDER 6
#define MD_ERUPT 7
#define MD_BREAK 8
#define MD_RUN 9
#define MD_DRESS 10
#define MD_DIE 11
#define MD_HEALTH 2900
#define MD_ROOM 830          // how far from the middle she goes

.float md_bare;              // without
.float md_lost;              // how many hulls she has gone through
.float md_side;
void HulkLair_Think();

// ---------------------------------------------------------------------------
// The spare ones
// ---------------------------------------------------------------------------
void Hulk_Fall()
{
	self.frame += 1;
	self.nextthink = time + 0.1;
	if (self.frame >= 8)
	{
		setmodel(self, "");
		self.nextthink = 0;
	}
}

void Hulk_Die(entity attacker, float overkill, float heavy)
{
	sound(self, CHAN_AUTO, "qdc/rubble.ogg", 1, ATTN_NONE);
	Debris_Throw(self.origin + '0 0 60', '110 60 40', 22, '0.7 0.6 0.45', '0 0 1', 240);
	Trap_Puff("qdc.dust", self.origin + '0 0 30', 110);
	Team_Shake(self.origin, 1200, 0.6);
	self.classname = "hulk_down";
	self.solid = SOLID_NOT;
	self.takedamage = DAMAGE_NO;
	self.clickable = FALSE;
	self.think = Hulk_Fall;
	self.nextthink = time + 0.1;
	Loot_Spawn(LOOT_GOLD, self.origin + '0 0 16', 60);
	if (boss && boss.md_bare)
		Team_Print("She saw that");
}

void Hulk_Pain(entity attacker, float damage)
{
	sound(self, CHAN_BODY, "qdc/creak.ogg", 0.7, ATTN_NORM);
	particle(self.origin + [crandom() * 60, crandom() * 40, 40], '0 0 2', 100, 14);
}

void Hulk_Put(entity e, vector o, float yaw)
{
	e.classname = "breakable";
	e.netname = "An empty hull";
	e.nm_title = "It would fit somebody";
	setmodel(e, "progs/qdc_hulk.mdl");
	e.solid = SOLID_BBOX;
	e.movetype = MOVETYPE_NONE;
	e.pvsflags = PVSF_IGNOREPVS;
	e.qdc_solidprop = TRUE;
	e.angles = [0, yaw, 0];
	setsize(e, '-78 -78 -24', '78 78 70');
	setorigin(e, o);
	e.health = e.max_health = 620 * autocvar_qdc_enemy_health * Threat_Health(Threat()) / Threat_Health(1) * (0.6 + 0.4 * max(1, party_size));
	e.takedamage = DAMAGE_AIM;
	e.clickable = TRUE;
	e.th_die = Hulk_Die;
	e.th_pain = Hulk_Pain;
	e.md_side = 1;           // one of these
	e.qdc_tint = e.colormod = '1 1 1';
}

entity Hulk_Nearest(vector o)
{
	entity e, best = world;
	float d = 99999;
	for (e = find(world, classname, "breakable"); e; e = find(e, classname, "breakable"))
		if (e.md_side && FlatDist(e.origin, o) < d)
		{
			best = e;
			d = FlatDist(e.origin, o);
		}
	return best;
}

// ---------------------------------------------------------------------------
// The Meridian
// ---------------------------------------------------------------------------
void MD_Clip(float on)
{
	self.solid = on ? SOLID_CORPSE : SOLID_NOT;
	self.takedamage = on ? DAMAGE_AIM : DAMAGE_NO;
	self.clickable = on;
	setorigin(self, self.origin);
}

float MD_Turn(vector to, float rate)
{
	float turn = vectoyaw(to - self.origin) - self.angles_y;
	while (turn > 180) turn -= 360;
	while (turn < -180) turn += 360;
	self.angles_y += bound(-rate, turn, rate);
	return turn;
}

// Over the ground, round what is standing about, and never out of the ring
float MD_Step(vector d, float sp)
{
	vector o = self.origin + d * sp, c = self.bw_lair.origin;
	entity e;
	if (FlatDist(o, c) > MD_ROOM)
		o = c + FlatDir(c, o) * MD_ROOM;
	for (e = find(world, classname, "breakable"); e; e = find(e, classname, "breakable"))
		if (e.md_side && FlatDist(e.origin, o) < 150)
			o = e.origin + FlatDir(e.origin, o) * 150;
	setorigin(self, [o_x, o_y, c_z]);
	return FlatDist(self.origin, o);
}

void MD_Dress(float on)
{
	self.md_bare = !on;
	self.dk_plate = on ? 0.5 : 0;
	setmodel(self, on ? "progs/qdc_meridian.mdl" : "progs/qdc_meridian0.mdl");
	setsize(self, '-74 -74 -24', '74 74 120');
}

void MD_Home()
{
	entity p, l = self.bw_lair;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = 0;
	l.health = min(1, self.health / self.max_health + 0.4);
	l.think = HulkLair_Think;
	l.nextthink = time + 6;
	l.md_lost = self.md_lost;
	boss = world;
	remove(self);
}

void MD_Brood(float want)
{
	entity e;
	float n = 0, i;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e != self && e.health > 0 && FlatDist(e.origin, self.origin) < 1400)
			n++;
	for (i = 0; i < want && n < 9; i++)
	{
		vector at = BW_Spot(self.origin, 170 + random() * 130);
		if (Spot_Occupied(at))
			continue;
		e = Mon_Create((random() < 0.3) ? MON_CURED : MON_CRAB, at, 0, TRUE);
		Mon_Lesser(e);
		monsters_total += 1;
		n++;
	}
}

// Shot, falling where the ring is
void MD_Ball_Think()
{
	if (time < self.attack_finished)
	{
		self.nextthink = time + 0.05;
		return;
	}
	entity by = self.owner;
	if (by != boss)
		by = world;
	te_explosion(self.qdc_pos);
	sound(self, CHAN_AUTO, "weapons/r_exp3.wav", 0.9, 0.5);
	Stomp_Under(by, self.qdc_pos, self.mi_damage, self.mi_radius, 0, 260);
	Patch_Leave(by, self.qdc_pos + '0 0 10', 0, 6, 3);
	remove(self);
}

void MD_Ball(vector from, vector to, float delay, float dmg)
{
	entity m = spawn();
	m.owner = self;
	m.classname = "boom";
	m.solid = SOLID_NOT;
	m.movetype = MOVETYPE_TOSS;
	setmodel(m, "progs/qdc_boulder.mdl");
	m.scale = 0.5;
	setorigin(m, from);
	float grav = cvar("sv_gravity");
	m.velocity = [(to_x - from_x) / delay, (to_y - from_y) / delay, (to_z - from_z) / delay + 0.5 * grav * delay];
	m.avelocity = '300 200 0';
	m.qdc_pos = to;
	m.mi_damage = dmg;
	m.mi_radius = 88;
	m.attack_finished = time + delay;
	m.think = MD_Ball_Think;
	m.nextthink = time + 0.05;
	Mark(MARK_FIRE, to - '0 0 20', 88, delay);
}

// All the guns down one side: rows of rings, marching away from her
void MD_Volley(float row, float side)
{
	float i;
	makevectors([0, self.angles_y, 0]);
	vector fw = v_forward, rt = v_right * side, c = self.bw_lair.origin;
	for (i = -2; i <= 2; i++)
	{
		vector from = self.origin - fw * (70 + i * 38) + rt * 90 + '0 0 90';
		vector to = self.origin + rt * (230 + row * 170) - fw * (30 + i * 165) + fw * ((row & 1) ? 82 : 0);
		to_z = c_z;
		if (FlatDist(to, c) > 960)
			continue;
		particle(from, rt * 6, 100, 24);
		MD_Ball(from, to, 1.1 + row * 0.22, 24);
	}
	sound(self, CHAN_WEAPON, "weapons/r_exp3.wav", 1, 0.3);
	Team_Shake(self.origin, 1200, 0.4);
}

void MD_Choose(entity t, float d)
{
	float r = random(), ph = BW_Phase();
	makevectors([0, self.angles_y, 0]);
	float ahead = FlatDir(self.origin, t.origin) * v_forward;
	if (time > self.dr_air)
	{
		BW_Set(MD_DIG, 0);
		return;
	}
	if (d < 215 && ahead > 0.35 && r < 0.6)
	{
		BW_Set(MD_SNAP, 0);
		return;
	}
	if (time > self.stomp_next && (d < 420 || r < 0.5))
	{
		self.stomp_next = time + 10 - ph;
		BW_Set(MD_STOMP, 0);
		return;
	}
	if (!self.md_bare && d > 160)
	{
		BW_Set(MD_BROAD, 0);
		return;
	}
	if (time > self.bw_call)
	{
		self.bw_call = time + 22;
		sound(self, CHAN_VOICE, "qdc/yetihurt.ogg", 1, 0.2);
		MD_Brood(1 + party_size);
	}
	BW_Set((d < 240) ? MD_SNAP : MD_WALK, 0);
	if (self.bw_mode == MD_WALK)
		self.bw_next = time + 1.2;
}

void MD_Think()
{
	entity p, t = self.enemy, e;
	float d, f, ph = BW_Phase(), i;
	vector o, c = self.bw_lair.origin;
	self.nextthink = time + 0.1;
	self.hitstop_until = 0;
	self.velocity = '0 0 0';
	Flash_Update(self);
	if (self.bw_mode == MD_DIE)
	{
		self.m_f += 1;
		self.frame = 57 + min(11, floor(self.m_f / 3));
		if (self.m_f == 20 || self.m_f == 31)
		{
			Team_Shake(self.origin, 1600, 1);
			sound(self, CHAN_WEAPON, "qdc/rubble.ogg", 1, 0.2);
			particle(self.origin, '0 0 5', 100, 255);
		}
		if (self.m_f > 46)
		{
			Boss_Gone_Hall(self.bw_lair);
			self.think = SUB_Null;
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
	if (!t || t.health <= 0 || t.classname != "player" || FlatDist(t.origin, c) > self.bw_lair.height + 200 || (self.bw_mode == MD_WALK && random() < 0.02))
	{
		t = world;
		d = 99999;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && FlatDist(p.origin, c) < self.bw_lair.height + 200 && vlen(p.origin - self.origin) * (0.6 + random()) < d)
			{
				t = p;
				d = vlen(p.origin - self.origin);
			}
		self.enemy = self.goalentity = t;
	}
	if (!t)
	{
		if (!self.bw_last_seen)
			self.bw_last_seen = time;
		if (time > self.bw_last_seen + 5 && (self.bw_mode == MD_WALK || self.bw_mode == MD_RUN))
			MD_Home();
		else if (self.bw_mode == MD_WALK)
			self.frame = 9 + (floor(time * 10) & 7);
		if (self.bw_mode == MD_WALK || self.bw_mode == MD_RUN)
			return;
		t = self.bw_lair;
	}
	else
		self.bw_last_seen = 0;
	d = FlatDist(self.origin, t.origin);
	self.m_f += 1;
	f = self.m_f;

	// What she has on gives way
	if (!self.md_bare && self.bw_mode != MD_RISE && self.bw_mode < MD_DIG && self.health < self.max_health * ((self.md_lost == 0) ? 0.64 : ((self.md_lost == 1) ? 0.32 : 0)))
	{
		self.md_lost += 1;
		BW_Set(MD_BREAK, 0);
		return;
	}

	switch (self.bw_mode)
	{
	case MD_RISE:
		self.frame = 1 + min(7, floor(f / 2));
		if (f == 1)
		{
			sound(self, CHAN_WEAPON, "qdc/rubble.ogg", 1, 0.1);
			Team_Shake(self.origin, 1500, 1);
		}
		if (f == 9)
			sound(self, CHAN_VOICE, "qdc/yeti.ogg", 1, 0);
		particle(self.origin + [crandom() * 120, crandom() * 90, -10], '0 0 4', 111, 40);
		if (f >= 18)
		{
			self.bw_next = time + 0.4;
			BW_Set(MD_WALK, 0);
			MD_Clip(TRUE);
		}
		return;

	case MD_WALK:
		self.frame = 17 + f % 8;
		i = MD_Turn(t.origin, 6 + ph + self.md_bare * 3);
		if (f % 4 == 0)
			sound(self, CHAN_BODY, "player/land2.wav", 0.9, 0.5);
		if (d > 170 && fabs(i) < 60)
		{
			makevectors([0, self.angles_y, 0]);
			MD_Step(v_forward, (8.5 + ph * 1.5 + self.md_bare * 5) * autocvar_qdc_enemy_speed);
		}
		if (time > self.bw_next && (d < 260 || f > 12))
			MD_Choose(t, d);
		return;

	case MD_SNAP:
		// One claw, and then the other one
		i = (f - 1) % 10;
		self.frame = 25 + min(7, floor(i * 0.85));
		if (i < 4)
		{
			MD_Turn(t.origin, 10);
			makevectors([0, self.angles_y, 0]);
			self.dr_to = self.origin + v_forward * 175;
		}
		if (i == 3)
			Mark(MARK_FIRE, self.dr_to - '0 0 22', 128, 0.4);
		if (i == 6)
		{
			sound(self, CHAN_WEAPON, "demon/dhit2.wav", 1, 0.3);
			sound(self, CHAN_BODY, "knight/sword1.wav", 1, 0.4);
			particle(self.dr_to - '0 0 14', '0 0 5', 111, 90);
			Stomp_Under(self, self.dr_to, 28, 132, 0, 460);
		}
		if (f >= 10 * min(3, 1 + (ph > 1) + self.md_bare))
		{
			self.bw_next = time + 0.7;
			BW_Set(MD_WALK, 0);
		}
		return;

	case MD_STOMP:
		i = (f - 1) % 15;
		self.frame = 33 + min(7, floor(i * 0.62));
		if (i == 0)
		{
			sound(self, CHAN_VOICE, "qdc/yetihurt.ogg", 1, 0.2);
			Mark(MARK_STORM, self.origin - '0 0 22', 250, 1.1);
		}
		if (i == 11)
		{
			Stomp_Under(self, self.origin, 30, 250, 1.5, 420);
			Stomp(self, self.origin, 22, 1150, 1.5);
		}
		if (f >= 15 * min(3, ph))
		{
			self.bw_next = time + 0.9;
			BW_Set(MD_WALK, 0);
		}
		return;

	case MD_BROAD:
		// Side-on first. Whoever is on the other side of her has all day
		if (!self.count)
		{
			self.frame = 17 + f % 8;
			if (f == 1)
			{
				makevectors([0, self.angles_y, 0]);
				self.md_side = ((t.origin - self.origin) * v_right > 0) ? 1 : -1;
			}
			o = self.origin + (t.origin - self.origin);
			i = MD_Turn(self.origin + '1 0 0' * cos((vectoyaw(o - self.origin) + 90 * self.md_side) * M_PI / 180) * 100 + '0 1 0' * sin((vectoyaw(o - self.origin) + 90 * self.md_side) * M_PI / 180) * 100, 13);
			if (fabs(i) < 12 || f > 14)
			{
				self.count = 1;
				self.m_f = 0;
				sound(self, CHAN_VOICE, "qdc/creak.ogg", 1, 0.2);
			}
			return;
		}
		self.frame = 41 + min(7, floor(f / 2) % 8);
		if (f == 4 || f == 9 || f == 14 || (f == 19 && ph >= 2) || (f == 24 && ph >= 3))
			MD_Volley(floor(f / 5), self.md_side);
		if (f >= 20 + ph * 4)
		{
			self.count = 0;
			self.bw_next = time + 0.8;
			BW_Set(MD_WALK, 0);
		}
		return;

	case MD_DIG:
		self.frame = 49 + min(7, floor(f / 1.5));
		particle(self.origin + [crandom() * 110, crandom() * 90, -14], '0 0 6', 111, 60);
		if (f == 1)
			sound(self, CHAN_WEAPON, "qdc/rubble.ogg", 1, 0.2);
		if (f == 6)
			MD_Clip(FALSE);
		if (f > 6)
			setorigin(self, self.origin - '0 0 42');
		if (f >= 13)
		{
			self.dr_lanes = ph;
			setorigin(self, [self.origin_x, self.origin_y, c_z - 300]);
			self.effects |= EF_NODRAW;
			BW_Set(MD_UNDER, 0);
		}
		return;

	case MD_UNDER:
		// The ground humps up where she is
		o = [self.origin_x, self.origin_y, c_z];
		i = FlatDist(o, t.origin);
		if (i > 30)
			o = o + FlatDir(o, t.origin) * min(i, 62);
		if (FlatDist(o, c) > MD_ROOM)
			o = c + FlatDir(c, o) * MD_ROOM;
		setorigin(self, [o_x, o_y, c_z - 300]);
		particle(o + [crandom() * 40, crandom() * 40, -16], '0 0 5', 111, 50);
		particle(o + [crandom() * 60, crandom() * 60, -16], '0 0 3', 100, 30);
		if (f % 6 == 1)
		{
			sound(self, CHAN_BODY, "qdc/tread.ogg", 1, 0.2);
			Team_Shake(o, 500, 0.25);
		}
		if ((i < 60 && f > 8) || f > 34)
		{
			self.dr_to = o;
			Mark(MARK_FIRE, o - '0 0 22', 205, 1.05);
			BW_Set(MD_ERUPT, 0);
		}
		return;

	case MD_ERUPT:
		if (f < 10)
		{
			particle(self.dr_to + [crandom() * 120, crandom() * 120, -16], '0 0 7', 111, 40);
			return;
		}
		if (f == 10)
		{
			self.effects &= ~EF_NODRAW;
			setorigin(self, self.dr_to);
			MD_Turn(t.origin, 360);
			Stomp_Under(self, self.dr_to, 34, 210, 1, 620);
			Stomp(self, self.dr_to, 20, 760, 1.2);
			sound(self, CHAN_VOICE, "qdc/yeti.ogg", 1, 0.1);
			// Brine comes up after her, and stands
			for (i = 0; i < 7; i++)
				Patch_Leave(self, self.dr_to + [cos(i * 0.9) * 150, sin(i * 0.9) * 150, 10], 0, 9, 9);
		}
		self.frame = 1 + min(7, (f - 10) * 2);
		if (f >= 15)
		{
			self.dr_lanes -= 1;
			if (self.dr_lanes > 0 && random() < 0.75)
			{
				BW_Set(MD_DIG, 0);
				self.m_f = 3;
				return;
			}
			MD_Clip(TRUE);
			self.dr_air = time + 25 - ph * 2;
			self.bw_next = time + 1.6;            // out of breath
			BW_Set(MD_WALK, 0);
		}
		return;

	case MD_BREAK:
		if (f == 1)
		{
			MD_Dress(FALSE);
			self.count = 0;
			sound(self, CHAN_VOICE, "qdc/yetidie.ogg", 1, 0);
			sound(self, CHAN_WEAPON, "qdc/icebreak.ogg", 1, 0.1);
			Debris_Throw(self.origin + '-60 0 90', '120 70 50', 26, '0.7 0.6 0.45', '0 0 1', 380);
			Trap_Puff("qdc.dust", self.origin + '0 0 60', 130);
			Team_Shake(self.origin, 1600, 1);
			Team_Print((self.md_lost == 1) ? "Her hull has gone to pieces\n\nand she is looking at the empty ones" : "That's another one\n\nDon't let her get to the next");
		}
		self.frame = 9 + f % 8;
		if (f >= 12)
			BW_Set(MD_RUN, 0);
		return;

	case MD_RUN:
		e = Hulk_Nearest(self.origin);
		self.frame = 17 + (f * 2) % 8;
		if (!e || f > 110)
		{
			if (!e)
				Team_Print("There is nothing left out here that fits\n\nNow she is angry, and she can feel it");
			self.stomp_next = 0;
			self.bw_next = time;
			BW_Set(MD_WALK, 0);
			return;
		}
		MD_Turn(e.origin, 14);
		makevectors([0, self.angles_y, 0]);
		particle(self.origin - '0 0 20', '0 0 2', 111, 20);
		o = self.origin + v_forward * 17;
		if (FlatDist(o, e.origin) < 175)
		{
			self.dr_to = e.origin;
			self.goalentity = e;
			BW_Set(MD_DRESS, 0);
			return;
		}
		MD_Step(v_forward, 17);
		if (f % 3 == 0)
			sound(self, CHAN_BODY, "player/land2.wav", 1, 0.4);
		// Anybody in the way
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && time > p.puff_next && FlatDist(p.origin, self.origin) < 110)
			{
				p.puff_next = time + 1;
				BW_Hit(p, 18, 520);
			}
		return;

	case MD_DRESS:
		// Getting into it takes a moment, and she has to turn her back
		self.frame = 49 + min(5, floor(f / 3));
		if (f == 2)
			sound(self, CHAN_VOICE, "qdc/creak.ogg", 1, 0.1);
		e = Hulk_Nearest(self.dr_to);
		if (!e || FlatDist(e.origin, self.dr_to) > 8)
		{
			BW_Set(MD_RUN, 0);            // somebody broke it
			return;
		}
		if (f >= 22)
		{
			setorigin(self, [e.origin_x, e.origin_y, c_z]);
			self.angles_y = e.angles_y;
			remove(e);
			MD_Dress(TRUE);
			MD_Clip(TRUE);
			self.health = min(self.max_health, self.health + self.max_health * 0.03);
			Team_Print("It fits");
			Stomp_Under(self, self.origin, 20, 190, 0.8, 520);
			Stomp(self, self.origin, 18, 800, 1.2);
			self.bw_next = time + 0.8;
			BW_Set(MD_WALK, 0);
		}
		return;
	}
}

void MD_Pain(entity attacker, float damage)
{
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 3.5;
	sound(self, CHAN_VOICE, self.md_bare ? "qdc/yetihurt.ogg" : "qdc/creak.ogg", 0.9, 0.4);
}

void MD_Die(entity attacker, float overkill, float heavy)
{
	vector o = self.origin;
	self.bw_mode = MD_DIE;
	self.m_f = 0;
	self.clickable = FALSE;
	self.solid = SOLID_NOT;
	self.takedamage = DAMAGE_NO;
	self.effects = 0;
	self.nextthink = time + 0.1;
	o_z = self.bw_lair.origin_z;
	setorigin(self, o);
	sound(self, CHAN_VOICE, "qdc/yetidie.ogg", 1, ATTN_NONE);
	Lair_Spoils(attacker, o, 8, Boss_First(PLACE_PANS));
	Epic_Drop(o + '0 -60 16', Boss_First(PLACE_PANS) ? 0.5 : 0.15);
	Loot_Spawn(LOOT_GOLD, o + '60 0 16', 500);
	Graft_Boss(o + '-70 -40 16', self.netname);
	Team_Print("The Meridian is dead\n\nThere are forty years of ships in her.\nOne of the bells in there is still ringing");
	Quest_Boss(PLACE_PANS);
}

void HulkLair_Think()
{
	self.nextthink = time + 0.2;
	entity p = Player_Near(self.origin, 330), e;
	// Poke it from a long way off and she will still notice
	if (self.owner && self.owner.health < self.owner.max_health)
		p = Player_Near(self.origin, 1400);
	if (!p || !p.qdc_class || boss)
		return;
	e = spawn();
	boss = e;
	e.classname = "enemy";
	e.netname = "The Meridian";
	e.bw_lair = self;
	e.qdc_mon = MON_CRAB;
	self.angles_y = self.owner.angles_y;
	remove(self.owner);
	self.owner = world;
	Gore_Set(e, "horror", BLOOD_RED);
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NOCLIP;
	e.flags = FL_MONSTER;
	e.pvsflags = PVSF_IGNOREPVS;
	e.takedamage = DAMAGE_NO;
	e.health = MD_HEALTH * BOSS_TOUGH * autocvar_qdc_enemy_health * Threat_Health(Threat()) / Threat_Health(1);
	Boss_ReadyFor(e, 0.65);
	e.max_health = e.health;
	if (self.health)
		e.health = e.max_health * self.health;
	e.md_lost = self.md_lost;
	e.m_heavybody = 0.001;
	e.xp_base = 760;
	e.enemy = e.goalentity = p;
	e.th_pain = MD_Pain;
	e.th_die = MD_Die;
	e.colormod = e.qdc_tint = '1 1 1';
	e.dr_air = time + 24;
	e.bw_call = time + 18;
	e.stomp_next = time + 7;
	entity oself = self;
	self = e;
	setorigin(self, self.bw_lair.origin);
	self.angles_y = self.bw_lair.angles_y;
	MD_Dress(TRUE);
	BW_Set(MD_RISE, 0);
	self.think = MD_Think;
	self.nextthink = time + 0.1;
	Boss_Tell();
	self = oself;
	Team_Print("THE MERIDIAN\n\nOut of Lastwater, forty years overdue");
	self.think = SUB_Null;
	self.nextthink = 0;
}

void HulkLair_Dress()
{
	float i;
	entity e;
	vector o = self.origin;
	traceline(o, o - '0 0 200', MOVE_NOMONSTERS, self);
	setorigin(self, [o_x, o_y, trace_endpos_z + 24]);
	e = spawn();
	Hulk_Put(e, self.origin, 200);
	e.md_side = 0;
	e.th_die = Hulk_Die;
	e.netname = "A wreck";
	e.nm_title = "";
	e.health = e.max_health = 100000;
	self.owner = e;
	for (i = 0; i < 3; i++)
	{
		e = spawn();
		Hulk_Put(e, self.origin + [cos(i * 2.094 + 0.6) * 640, sin(i * 2.094 + 0.6) * 640, 0], i * 120 + 40);
	}
	self.think = HulkLair_Think;
	self.nextthink = time + 1;
}

// Map entity. height: how far the deep end goes
void qdc_hulklair()
{
	self.classname = "hulklair";
	self.solid = SOLID_NOT;
	self.think = HulkLair_Dress;
	self.nextthink = time + 1;
}

// ---------------------------------------------------------------------------
// Lastwater
// ---------------------------------------------------------------------------
string Pans_Name(float k)
{
	switch (k)
	{
	case FOLK_MARL: return "Harbourmistress Marl";
	case FOLK_OAKUM: return "Tam Oakum, Caulker";
	case FOLK_NONNA: return "Nonna Brack";
	case FOLK_TIDE: return "The Tide-Waiter";
	case FOLK_GUARD: return "Coastguard";
	case FOLK_MAID: return "Netmender";
	}
	return "Salter";
}

string Pans_Line(float k, float n)
{
	if (k == FOLK_MARL)
		switch (n % 6)
		{
		case 0: return "Welcome to Lastwater. Mooring is fourpence. I know. It's still fourpence.";
		case 1: return "It went out on a Tuesday. All of it, in an hour, like somebody had pulled a plug. We stood on the quay and waved.";
		case 2: return "Everybody here is waiting for it to come back. I only ask that they do it tidily.";
		case 3: return "East is the deep end. Forty ships went aground out there. I have thirty-nine wrecks on my list, and I have counted them twice.";
		case 4: return "The ones walking about out there drowned, and then dried. They come in when it's damp. Be kind, but be quick.";
		default: return "If you find the harbour bell, it's mine. I want to ring it and see what happens. No. No, I don't.";
		}
	if (k == FOLK_OAKUM)
		switch (n % 6)
		{
		case 0: return "Mind your head. That's the keel. I sleep under a boat I built to sleep on top of.";
		case 1: return "There's a sound a hull makes when it's empty, and there's one it makes when it isn't. Knock before you go in.";
		case 2: return "They're good hulls, those out east. You'd be surprised who'd want one.";
		case 3: return "A wooden thing'll take any amount of beating if there's somebody inside holding it together. Get it off them, and then hit them.";
		case 4: return "Lost my hammer. Lost my anvil. How do you lose an anvil? On this? It's flat for ninety miles.";
		default: return "When she turns side-on to you, be on the other side.";
		}
	if (k == FOLK_NONNA)
		switch (n % 6)
		{
		case 0: return "I had four boys on the Four Sisters. They still come by. They stand outside. I leave the lamp on.";
		case 1: return "Salt keeps anything, dear. That's what's wrong with it.";
		case 2: return "The flensers were working on the big fish when the water went. Nobody told them to stop.";
		case 3: return "Eat something. It's fish. It's always going to be fish.";
		case 4: return "That red in the pools is only weed. I tell the children that.";
		default: return "You want to put some fat on that. It cracks, the skin, out here, and then things get in.";
		}
	if (k == FOLK_TIDE)
		switch (n % 5)
		{
		case 0: return "Any minute now.";
		case 1: return "My father waited for it, and he had it come in twice a day. Spoilt, he was.";
		case 2: return "I put my ear to the ground at night. It's down there. It's walking about.";
		case 3: return "There was a moon that went with it. You'll have noticed we've only the one, now.";
		default: return "Shh. ...No. That was me.";
		}
	switch (k * 10 + n % 6)
	{
	case 10: return "We rake it, we bag it, we sell it to the March. They used to put it on things. Now they put it across doorways.";
	case 11: return "Two kinds of person come out here. Them that lost something, and them that owe for it.";
	case 12: return "Don't dig where it's pink.";
	case 13: return "My boots stand up by themselves. It's the salt. It's mostly the salt.";
	case 14: return "There's a stair going down, north of the big bones. We kept the winter fish in there. We don't now.";
	case 15: return "You can see for ninety miles, and there's still something behind you.";
	case 20: return "I mend nets. Don't ask what for. It's this or go and stand with my father.";
	case 21: return "Flat, isn't it? You get used to it. Then you go anywhere else and it feels like being followed.";
	case 22: return "The strangers in green put a pole in the ground and it said there was water a mile down. Then it said please.";
	case 23: return "If one of the wrecks wasn't there yesterday, walk round it.";
	case 24: return "Brine in a cut, and it's a week. Brine in a mouth, and you're one of them.";
	case 25: return "You smell of rain. Do you know that? People will follow you about.";
	case 40: return "Watching the coast. It's over there. No, it's there. It moves.";
	case 41: return "Nothing to report. It's horrible.";
	case 42: return "They walk at night, the dried ones. In line. Like they were hauling something.";
	case 43: return "Post the stones against the wind, she says. It's not the wind I'm watching.";
	case 44: return "Big claw marks by the east posts this morning. Harbourmistress says a crab. How big's a crab?";
	case 45: return "Halt. Sorry. You're the first one this week with a pulse.";
	}
	return "Low tide.";
}
