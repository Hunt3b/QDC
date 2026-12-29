// far.qc
// A place that isn't on the signposts. (If you would rather find it yourself,
// stop reading here.)
//
//
//
//
//
//
// The Ebb: the bottom of a sea that went out one night and left everything
// lying. Three lamps in the country around Hallowmere used to guide ships that
// have no business being so far inland. Light all three and the drowned
// chapel's pool begins to turn; step in.
// The map is drawn by tools/far.py, its people by tools/make_far.py.

#define BEAM_SEGS 7
#define Beam_Reach(i) (40 * pow(1.5, i))

.float beam_on, beam_yaw, beam_rate, beam_dmg, beam_side, beam_arms, beam_z, beam_far, beam_hit;
.float lure_hid;

float Mon_AudienceAt(vector o, float r) { return Player_Near(o, r) != world; }

// ---------------------------------------------------------------------------
// A beam of light, turning about whoever owns it. Seven wedges, each half as
// long again as the last, so that together they are one.
// ---------------------------------------------------------------------------
void Beam_Seg()
{
	entity b = self.owner;
	self.nextthink = time + 0.05;
	if (b.classname != "beam")
	{
		remove(self);
		return;
	}
	float r = Beam_Reach(self.count);
	setorigin(self, b.origin);
	self.angles = [0, b.beam_yaw + self.m_f * 180, 0];
	self.avelocity = [0, b.beam_rate, 0];
	self.velocity = b.owner.velocity;
	self.alpha = (b.beam_on && self.m_f < b.beam_arms && r < b.beam_far) ? 0.42 - self.count * 0.035 : 0.004;
}

void Beam_Burn(entity e)
{
	vector to = FlatDir(self.origin, e.origin);
	float d = FlatDist(self.origin, e.origin), i, a;
	if (d < 24 || d > self.beam_far || time < e.beam_hit || fabs(e.origin_z - self.origin_z) > 110)
		return;
	for (i = 0; i < self.beam_arms; i++)
	{
		a = anglemod(vectoyaw(to) - self.beam_yaw - i * 180);
		if (a > 180)
			a -= 360;
		if (fabs(a) > 4 + 900 / d)
			continue;
		traceline(self.origin + '0 0 26', e.origin + '0 0 10', MOVE_NOMONSTERS, self);
		if (trace_fraction < 1 || Hall_Cover(self.origin, e.origin))
			continue;                    // something is in the way
		e.beam_hit = time + (self.beam_side ? 0.5 : 0.9);
		particle(e.origin + '0 0 10', '0 0 2', 254, 40);
		if (self.beam_side)
		{
			Fx_Apply(e, self.owner, 6 * item_power, 0, 0, FALSE);
			if (e != boss)
				e.stun_until = max(e.stun_until, time + 0.25);
			T_Damage(e, self.owner, self.beam_dmg + self.owner.st_dmg * 0.8, to, 60, 0, FALSE);
		}
		else
			BW_Hit(e, self.beam_dmg, 200);
		return;
	}
}

void Beam_Turn()
{
	entity e, nx, w = self.owner;
	string c = self.beam_side ? "enemy" : "player";
	self.nextthink = time + 0.05;
	if (w.beam != self || (self.beam_side && (w.health <= 0 || !(w.st_set & pow(2, SET_KEEPER)))))
	{
		if (w.beam == self)
			w.beam = world;
		self.classname = "beam_out";
		self.think = SUB_Remove;
		self.nextthink = time + 0.3;
		return;
	}
	setorigin(self, w.origin + [0, 0, self.beam_z]);
	self.beam_yaw = anglemod(self.beam_yaw + self.beam_rate * 0.05);
	if (!self.beam_on || !self.beam_dmg)
		return;
	for (e = find(world, classname, c); e; e = nx)
	{
		nx = find(e, classname, c);
		if (e.health > 0 && e.takedamage)
			Beam_Burn(e);
	}
}

entity Beam_Make(entity who, float z, float arms, float far, float rate, float dmg, float side)
{
	entity b = spawn(), s;
	float i, j;
	b.classname = "beam";
	b.owner = who;
	b.beam_z = z;
	b.beam_arms = arms;
	b.beam_far = far;
	b.beam_rate = rate;
	b.beam_dmg = dmg;
	b.beam_side = side;
	b.beam_on = TRUE;
	setorigin(b, who.origin + [0, 0, z]);
	b.think = Beam_Turn;
	b.nextthink = time + 0.05;
	who.beam = b;
	for (j = 0; j < (side ? 1 : 2); j++)
		for (i = 0; i < BEAM_SEGS && Beam_Reach(i) < far; i++)
		{
			s = spawn();
			s.classname = "beam_seg";
			s.owner = b;
			s.count = i;
			s.m_f = j;
			s.solid = SOLID_NOT;
			s.movetype = MOVETYPE_NOCLIP;
			setmodel(s, "progs/qdc_beam.mdl");
			setsize(s, '0 0 0', '0 0 0');
			setorigin(s, b.origin);
			s.scale = pow(1.5, i);
			s.pvsflags = PVSF_IGNOREPVS;
			s.effects = EF_FULLBRIGHT | EF_ADDITIVE | EF_NOSHADOW | ((i == 2 && !j) ? EF_DIMLIGHT : 0);
			s.alpha = 0.004;
			s.think = Beam_Seg;
			s.nextthink = time + 0.05;
		}
	return b;
}

// ---------------------------------------------------------------------------
// Who lives here
// ---------------------------------------------------------------------------
// The angler waits under the sand with only its light above it.
void Lure_Hide(entity e)
{
	e.lure_hid = TRUE;
	e.clickable = FALSE;
	setmodel(e, (e.qdc_mon == MON_WETHER) ? "progs/qdc_wetherlie.mdl" : "progs/qdc_lurelight.mdl");
	if (e.qdc_mon == MON_LURE)
		e.effects = e.effects | EF_DIMLIGHT;
	else
		e.frame = 0;
	Mon_Size(e);
}

void Wether_Up();            // clints.qc
void Lure_Up()
{
	self.lure_hid = FALSE;
	self.clickable = TRUE;
	self.effects = self.effects - (self.effects & EF_DIMLIGHT);
	if (self.qdc_elite)
		self.effects = self.effects | EF_DIMLIGHT;
	setmodel(self, Mon_Model(self.qdc_mon));
	Mon_Size(self);
	Debris_Throw(self.origin, '30 30 10', 8, '0.7 0.65 0.5', '0 0 260', 0);
	if (self.qdc_mon == MON_WETHER)
	{
		Wether_Up();
		return;
	}
	particle(self.origin - '0 0 16', '0 0 6', 100, 90);
	particle(self.origin - '0 0 16', '0 0 9', 109, 60);
	sound(self, CHAN_VOICE, "demon/djump.wav", 1, ATTN_NORM);
	self.m_next = time;                  // and straight at you
}

float Far_Melee(float t, float f)
{
	if (t == MON_HAND)
	{
		if (f >= 2 && f <= 5) walkmove(self.angles_y, 4);
		if (f == 3) sound(self, CHAN_WEAPON, "knight/sword2.wav", 0.9, ATTN_NORM);
		if (f == 4)
		{
			// The hook goes in, and he pulls
			entity p = self.enemy;
			float was = p.health;
			Mon_Hit(60, 14, 0);
			if (p.health < was)
				p.velocity = FlatDir(p.origin, self.origin) * 190 + '0 0 90';
		}
		return TRUE;
	}
	if (t == MON_LURE)
	{
		if (f == 4)
		{
			Mon_Hit(52, 21, 90);
			sound(self, CHAN_WEAPON, "demon/dhit2.wav", 0.9, ATTN_NORM);
		}
		return TRUE;
	}
	if (t == MON_PLUMB)
	{
		if (f == 5)
		{
			Mon_Hit(64, 25, 320);
			sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, ATTN_NORM);
			makevectors([0, self.angles_y, 0]);
			vector gr = self.origin + v_forward * 60 - '0 0 20';
			particle(gr, '0 0 4', 100, 60);
			Boom_Later(gr, self, Mon_Dmg(10), 96, 0.05, FALSE);
		}
		return TRUE;
	}
	return FALSE;
}

float Far_Shoot(float t, float f)
{
	entity m;
	float i;
	if (t == MON_HAND)
	{
		// He has been breathing it for a long time. Cold, and it slows you.
		if (f < 4) Mon_Face();
		if (f == 4)
		{
			sound(self, CHAN_WEAPON, "misc/h2ohit1.wav", 0.8, ATTN_NORM);
			for (i = 0; i < 4; i++)
			{
				m = Mon_Shoot('16 0 22', self.enemy.origin, 230 + i * 34, "progs/w_spike.mdl", 5, crandom() * 9);
				m.scale = 1.7;
				m.mi_cold = 3;
				m.count = 44;
				m.noise = "wizard/hit.wav";
			}
		}
		return TRUE;
	}
	if (t == MON_PLUMB)
	{
		// A line on the ground, and then a harpoon along it.
		if (f == 0)
			sound(self, CHAN_WEAPON, "weapons/rocket1i.wav", 0.5, ATTN_NORM);
		if (f < 4)
		{
			Mon_Face();
			self.m_aim = self.enemy.origin;
		}
		vector dir = FlatDir(self.origin, self.m_aim);
		if (f < 6)
			for (i = 1; i < 11; i++)
				particle(self.origin + dir * i * 46 - '0 0 18', '0 0 0.6', 251, 3);
		if (f == 6)
		{
			sound(self, CHAN_WEAPON, "weapons/grenade.wav", 1, ATTN_NORM);
			self.angles_y = vectoyaw(dir);
			m = Mon_Shoot('44 20 12', self.origin + dir * 500 + '0 0 6', 640, "progs/qdc_harpoon.mdl", 27, 0);
			m.mi_heavy = TRUE;
			m.scale = 1;
			m.noise = "weapons/tink1.wav";
		}
		return TRUE;
	}
	return FALSE;
}

// ---------------------------------------------------------------------------
// The Keeper
//   turns the light: get behind something
//   swings the anchor close by, and throws it and hauls it back
//   sounds the horn: rings over the ground, and the crew comes up
//   puts the light out, and lights it again somewhere else
//   twice goes back up to the lamp. It turns over the whole place, and the sea comes in
//   to look: get behind something, and jump. Then the Keeper comes down
// ---------------------------------------------------------------------------
#define KP_COME 0
#define KP_HUNT 1
#define KP_SWING 2
#define KP_CAST 3
#define KP_BEAM 4
#define KP_HORN 5
#define KP_DARK 6
#define KP_DIE 7
#define KP_TOWER 8
#define KP_LEAP 9
#define KP_HEALTH 6600

.float kp_last, kp_told, bs_beam;
void KLair_Think();

void KP_Home()
{
	entity p, l = self.bw_lair;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = 0;
	l.health = min(1, self.health / self.max_health + 0.4);
	l.think = KLair_Think;
	l.nextthink = time + 6;
	dread_want = 0.3;
	self.beam = self.bw_lair.beam = world;
	boss = world;
	remove(self);
}

// The anchor, out and back
void KP_Anchor()
{
	entity p, k = self.owner;
	self.nextthink = time + 0.05;
	self.m_f += 1;
	if (k.health <= 0 || k.classname != "enemy" || self.m_f > 60)
	{
		remove(self);
		return;
	}
	if (self.m_f == 13)
	{
		sound(self, CHAN_WEAPON, "weapons/tink1.wav", 1, 0.5);
		self.velocity = '0 0 0';
		Team_Shake(self.origin, 260, 0.4);
	}
	if (self.m_f > 18)
	{
		self.velocity = FlatDir(self.origin, k.origin) * 620;
		if (FlatDist(self.origin, k.origin) < 60)
		{
			remove(self);
			return;
		}
	}
	float i, n = floor(FlatDist(self.origin, k.origin) / 26);
	for (i = 1; i < n; i++)                  // the chain
		particle(k.origin + (self.origin - k.origin) * (i / n), '0 0 0', 6, 2);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && p.takedamage && FlatDist(p.origin, self.origin) < 50 && time > p.bw_next)
		{
			p.bw_next = time + 0.8;
			entity oself = self;
			self = k;
			BW_Hit(p, 30, 0);
			self = oself;
			p.velocity = self.velocity * 0.6 + '0 0 160';
		}
}

void KP_Throw(vector dir)
{
	entity a = spawn();
	a.owner = self;
	a.classname = "kp_anchor";
	a.solid = SOLID_NOT;
	a.movetype = MOVETYPE_NOCLIP;
	setmodel(a, "progs/qdc_anchor.mdl");
	setsize(a, '0 0 0', '0 0 0');
	setorigin(a, self.origin + dir * 40 - '0 0 10');
	a.angles = [0, vectoyaw(dir), 0];
	a.avelocity = '0 500 0';
	a.scale = 0.6;
	a.pvsflags = PVSF_IGNOREPVS;
	a.velocity = dir * 660;
	a.think = KP_Anchor;
	a.nextthink = time + 0.05;
}

void KP_Crew()
{
	entity e;
	float n = 0, i, want = 2 + party_size;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e != self && e.health > 0 && vlen(e.origin - self.origin) < 900)
			n++;
	for (i = 0; i < want && n < 8; i++)
	{
		vector at = BW_Spot(self.enemy.origin, 260 + random() * 80);
		if (Spot_Occupied(at))
			continue;
		e = Mon_Create((random() < 0.75) ? MON_HAND : MON_LURE, at, 0, TRUE);
		Mon_Lesser(e);
		particle(at - '0 0 20', '0 0 6', 100, 80);
		monsters_total += 1;
		n++;
	}
}

void KP_Light(float on, float arms, float rate)
{
	entity b = self.beam;
	if (!b)
		b = Beam_Make(self, 14, 1, 700, 0, 32, 0);
	b.beam_on = on;
	b.beam_arms = arms;
	b.beam_rate = rate;
	b.beam_dmg = 32;
}

void KP_Choose(float d)
{
	float r = random(), ph = BW_Phase();
	if (self.bw_went < ph - 1)
	{
		self.bw_went = ph - 1;
		BW_Set(KP_TOWER, 0);
		return;
	}
	if (d < 110 && r < 0.5)
	{
		BW_Set(KP_SWING, 0);
		return;
	}
	if (time > self.bs_beam)
	{
		self.bs_beam = time + 15 - ph * 2;
		BW_Set(KP_BEAM, 0);
		return;
	}
	if (time > self.bw_call && r < 0.6)
	{
		self.bw_call = time + 19 - ph * 2;
		BW_Set(KP_HORN, 0);
		return;
	}
	if (ph >= 2 && r < 0.4)
	{
		BW_Set(KP_DARK, 0);
		return;
	}
	BW_Set(KP_CAST, 0);
}

void KP_Think()
{
	entity p, t = self.enemy;
	float d, f, ph = BW_Phase(), i;
	vector o;
	self.nextthink = time + 0.1;
	self.hitstop_until = 0;
	Flash_Update(self);
	if (self.bw_mode == KP_DIE)
	{
		self.m_f += 1;
		self.frame = 28 + min(9, floor(self.m_f / 3));
		self.velocity = '0 0 0';
		if (self.m_f % 4 == 0)
			Blood_Kind(BLOOD_RED, self.origin + [crandom() * 40, crandom() * 30, 20 + random() * 70], randomvec(), 40);
		if (self.m_f == 30)
			sound(self, CHAN_AUTO, "qdc/horn.ogg", 1, 0);
		if (self.m_f > 40)
		{
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				p.qdc_bossstat = 0;
			boss = world;
			dread_want = 0;
			particle(self.origin + '0 0 40', '0 0 8', 254, 250);
			GibExplode(self, "", '0 0 1', 300);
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
	if (!t || t.health <= 0 || t.classname != "player" || vlen(t.origin - self.bw_lair.origin) > self.bw_lair.height + 260 || random() < 0.01)
	{
		t = world;
		d = 99999;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && vlen(p.origin - self.bw_lair.origin) < self.bw_lair.height + 260 && vlen(p.origin - self.origin) * (0.6 + random()) < d)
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
		if (time > self.kp_last + 3)
			KP_Home();
		return;
	}
	self.kp_last = 0;
	d = FlatDist(self.origin, t.origin) - 40;
	self.m_f += 1;
	f = self.m_f;
	switch (self.bw_mode)
	{
	case KP_COME:
		self.frame = f % 8;
		Mon_Face();
		self.alpha = bound(0.05, f / 14, 1);
		if (f > 22)
		{
			self.alpha = 0;
			self.takedamage = DAMAGE_AIM;
			self.bw_next = time + 0.8;
			self.bs_beam = time + 3;
			BW_Set(KP_HUNT, 0);
		}
		return;

	case KP_HUNT:
		self.frame = 8 + f % 8;
		self.yaw_speed = 30;
		Mon_Face();
		if (f % 4 == 0)
			sound(self, CHAN_BODY, "player/land.wav", 0.9, ATTN_NORM);
		if (d > 50)
			movetogoal(7 + ph * 1.5);
		if (time > self.bw_next)
			KP_Choose(d);
		return;

	case KP_SWING:
		// All the way round, at the height of your chest: jump, or be elsewhere
		self.frame = 16 + min(7, floor(f * 0.8));
		self.velocity = [0, 0, self.velocity_z];
		if (f < 5)
			Mon_Face();
		if (f < 6)
			for (i = 0; i < 18; i++)
				particle(self.origin + [cos(i * 0.349) * 128, sin(i * 0.349) * 128, -20], '0 0 0.5', 251, 2);
		if (f == 6)
		{
			sound(self, CHAN_WEAPON, "hknight/slash1.wav", 1, 0.6);
			Team_Shake(self.origin, 300, 0.4);
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && FlatDist(BoxNearest(self, p.origin), p.origin) < 106 && p.absmin_z < self.origin_z - 4)
					BW_Hit(p, 30, 380);
		}
		if (f >= 10)
		{
			self.bw_next = time + 0.9 - ph * 0.2;
			BW_Set(KP_HUNT, 0);
		}
		return;

	case KP_CAST:
		self.frame = 16 + min(7, floor(f * 0.7));
		self.velocity = [0, 0, self.velocity_z];
		if (f < 6)
		{
			self.yaw_speed = 60;
			Mon_Face();
			self.bw_dir = FlatDir(self.origin, t.origin + t.velocity * 0.2);
		}
		if (f < 8)
			for (i = 1; i < 10; i++)
				particle(self.origin + self.bw_dir * i * 46 - '0 0 18', '0 0 0.6', 251, 3);
		if (f == 8)
		{
			sound(self, CHAN_WEAPON, "ogre/ogsawatk1.wav", 0.5, 0.6);
			KP_Throw(self.bw_dir);
		}
		if (f == 12 && ph == 3)
			KP_Throw(FlatDir(self.origin, t.origin));
		if (f >= 24)
		{
			self.bw_next = time + 0.9 - ph * 0.2;
			BW_Set(KP_HUNT, 0);
		}
		return;

	case KP_BEAM:
		self.frame = f % 8;
		self.velocity = [0, 0, self.velocity_z];
		if (f == 1)
		{
			// It starts pointing away from you
			KP_Light(TRUE, 1, 0);
			self.beam.beam_dmg = 0;
			self.beam.beam_yaw = vectoyaw(FlatDir(self.origin, t.origin)) + 180;
			self.count = (random() < 0.5) ? 1 : -1;
			sound(self, CHAN_VOICE, "qdc/beam.ogg", 1, 0.3);
			if (!self.kp_told)
			{
				self.kp_told = TRUE;
				Team_Print("The light turns\n\nget behind something");
			}
		}
		if (f == 9)
			KP_Light(TRUE, (ph == 3) ? 2 : 1, self.count * (62 + ph * 8));
		if (f == 40 && ph >= 2)
			KP_Light(TRUE, (ph == 3) ? 2 : 1, -self.beam.beam_rate);       // and back
		self.angles_y = self.beam.beam_yaw;
		if (f >= ((ph >= 2) ? 78 : 62))
		{
			KP_Light(FALSE, 1, 0);
			self.bw_next = time + 1.2 - ph * 0.3;
			BW_Set(KP_HUNT, 0);
		}
		return;

	case KP_HORN:
		self.frame = 16 + min(7, floor(f / 3));
		self.velocity = [0, 0, self.velocity_z];
		Mon_Face();
		if (f == 1)
			sound(self, CHAN_VOICE, "qdc/horn.ogg", 1, 0);
		if (f == 9)
			KP_Crew();
		if (f == 9 || f == 15 || (ph >= 2 && f == 21))
		{
			Team_Shake(self.origin, 600, 0.5);
			Bell_Ring(self, self.origin, Mon_Dmg(17) * Threat_Blow(Threat()), 480);
		}
		if (f >= 26)
		{
			self.bw_next = time + 1.3 - ph * 0.3;
			BW_Set(KP_HUNT, 0);
		}
		return;

	case KP_TOWER:
		self.frame = f % 8;
		self.velocity = '0 0 0';
		if (f < 7)
		{
			self.alpha = max(0.02, 1 - f / 6);
			return;
		}
		if (f == 7)
		{
			self.takedamage = DAMAGE_NO;
			self.solid = SOLID_NOT;
			self.clickable = FALSE;
			Fx_Clear(self);
			setorigin(self, self.origin);
			Beam_Make(self.bw_lair, 84, 2, 1050, 0, 0, 0).beam_yaw = vectoyaw(FlatDir(self.bw_lair.origin, t.origin)) + 90;
			self.count = (random() < 0.5) ? 1 : -1;
			dread_want = 0.8;
			sound(self, CHAN_VOICE, "qdc/horn.ogg", 1, 0);
			Team_Print("The lamp is lit again, up there\n\nand the sea has seen it. Get behind something, and jump");
			return;
		}
		if (f == 24)
		{
			self.bw_lair.beam.beam_dmg = 20;
			self.bw_lair.beam.beam_rate = self.count * (22 + ph * 5);
		}
		if (f == 70)
			self.bw_lair.beam.beam_rate = -self.bw_lair.beam.beam_rate;
		if (f > 24 && f < 110 && f % 28 == 0)
		{
			// The tide: a long way across, and it takes your feet
			o = BW_Spot(self.bw_lair.origin, self.bw_lair.height * 0.65);
			particle(o, '0 0 6', 44, 200);
			sound(self, CHAN_BODY, "misc/h2ohit1.wav", 1, 0);
			Bell_Ring(self, o, 9, self.bw_lair.height * 1.7);
			bell_last.pw_stun = 0.9;
			bell_last.mi_cold = 1;
		}
		if (f >= 118)
		{
			self.bw_lair.beam = world;
			self.qdc_pos = BW_Spot(t.origin, 40);
			Mark(MARK_FIRE, self.qdc_pos - '0 0 22', 210, 1.4);
			BW_Set(KP_LEAP, 0);
		}
		return;

	case KP_LEAP:
		self.velocity = '0 0 0';
		if (f == 10)
		{
			self.movetype = MOVETYPE_NOCLIP;
			setorigin(self, self.qdc_pos + '0 0 500');
			self.alpha = 0;
			self.angles_y = vectoyaw(FlatDir(self.origin, t.origin));
		}
		if (f >= 10 && f < 14)
			self.velocity = '0 0 -1250';
		if (f >= 14)
		{
			self.movetype = MOVETYPE_STEP;
			self.solid = SOLID_SLIDEBOX;
			setorigin(self, self.qdc_pos);
			self.takedamage = DAMAGE_AIM;
			self.clickable = TRUE;
			dread_want = 0.45;
			te_explosion(self.origin);
			Stomp_Under(self, self.origin, 22, 210, 1.2, 480);
			Stomp(self, self.origin, 11, 620, 1.1);
			self.bw_next = time + 1.6;
			BW_Set(KP_HUNT, 0);
		}
		return;

	case KP_DARK:
		self.frame = f % 8;
		self.velocity = '0 0 0';
		if (f == 1)
		{
			sound(self, CHAN_VOICE, "qdc/beam.ogg", 1, 0);
			dread_want = 1;
		}
		if (f < 7)
		{
			self.alpha = max(0.02, 1 - f / 6);
			return;
		}
		if (f == 7)
		{
			self.takedamage = DAMAGE_NO;
			self.solid = SOLID_NOT;
			self.clickable = FALSE;
			setorigin(self, self.origin);
			return;
		}
		if (f == 20)
		{
			setorigin(self, BW_Spot(t.origin, 300));
			self.solid = SOLID_SLIDEBOX;
			setorigin(self, self.origin);
			self.angles_y = vectoyaw(FlatDir(self.origin, t.origin));
			self.alpha = 0.4;
			self.takedamage = DAMAGE_AIM;
			self.clickable = TRUE;
			dread_want = 0.45;
			particle(self.origin + '0 0 60', '0 0 4', 254, 160);
			return;
		}
		if (f > 22)
		{
			self.alpha = 0;
			self.bs_beam = 0;
			BW_Set((random() < 0.5) ? KP_CAST : KP_BEAM, 0);
			if (self.bw_mode == KP_BEAM)
				self.bs_beam = time + 13;
		}
		return;
	}
}

void KP_Pain(entity attacker, float damage)
{
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 2.4;
	sound(self, CHAN_BODY, "zombie/z_pain.wav", 1, 0.5);
}

void KP_Die(entity attacker, float overkill, float heavy)
{
	entity e, nx;
	float i;
	vector o = self.origin;
	self.beam = self.bw_lair.beam = world;   // the light goes out
	self.bw_mode = KP_DIE;
	self.m_f = 0;
	self.alpha = 0;
	self.clickable = FALSE;
	self.solid = SOLID_NOT;
	self.takedamage = DAMAGE_NO;
	self.velocity = '0 0 0';
	self.nextthink = time + 0.1;
	Fx_Clear(self);
	if (attacker.classname == "player")
		attacker.qdc_kills += 1;
	Xp_Kill(self);
	for (e = find(world, classname, "enemy"); e; e = nx)
	{
		nx = find(e, classname, "enemy");
		if (e != self && vlen(e.origin - o) < 1000)
		{
			dmg_explosive = TRUE;
			T_Damage(e, world, 5000, '0 0 1', 200, 0, TRUE);
			dmg_explosive = FALSE;
		}
	}
	for (i = 0; i < 5; i++)
		Loot_EnemyDrop(o + [crandom() * 90, crandom() * 90, 10], 1, 0);
	Boss_SetPiece(o + '0 -50 16', SET_KEEPER, !(deeds & DEED_KEEPER));
	Boss_Prize(o + '40 0 16', !(deeds & DEED_KEEPER));
	Loot_Drop(Gem_Random(0.6), o + '0 30 16');
	Graft_Boss(o + '-60 -40 16', "The Keeper");
	Letter_Drop(o + '0 -90 16', 2);
	Team_Print((deeds & DEED_KEEPER) ? "The Keeper is dead\n\nagain" : "The Keeper is dead\n\nFar out, you hear the sea turn round");
	Deeds_Set(deeds | DEED_KEEPER);
}

// Until somebody comes, the lamp at the top of the tower goes round by itself.
void KLair_Think()
{
	self.nextthink = time + 0.2;
	if (!self.beam)
		Beam_Make(self, 84, 2, 700, 26, 0, 0);
	entity p = Player_Near(self.origin, self.height - 80), e;
	if (!p || !p.qdc_class || boss)
		return;
	self.beam = world;
	e = spawn();
	boss = e;
	e.classname = "enemy";
	e.netname = "The Keeper";
	e.bw_lair = self;
	e.qdc_mon = MON_PLUMB;
	setmodel(e, "progs/qdc_keeper.mdl");
	setsize(e, '-32 -32 -24', '32 32 64');
	Gore_Set(e, "horror", BLOOD_RED);
	e.solid = SOLID_SLIDEBOX;
	e.movetype = MOVETYPE_STEP;
	e.flags = FL_MONSTER;
	e.pvsflags = PVSF_IGNOREPVS;
	e.takedamage = DAMAGE_NO;
	e.clickable = TRUE;
	e.health = KP_HEALTH * BOSS_TOUGH * autocvar_qdc_enemy_health * Threat_Health(Threat()) / Threat_Health(1);
	Boss_ReadyFor(e, 0.55);
	e.max_health = e.health;
	if (self.health)
		e.health = e.max_health * self.health;
	e.m_heavybody = 0.001;
	e.scale = 0.9;
	e.xp_base = 340;
	e.enemy = e.goalentity = p;
	e.th_pain = KP_Pain;
	e.th_die = KP_Die;
	e.colormod = e.qdc_tint = '1 1 1';
	e.bw_call = time + 11;
	entity oself = self;
	self = e;
	setorigin(self, self.bw_lair.origin);
	setorigin(self, BW_Spot(p.origin, 330));
	droptofloor();
	self.angles_y = vectoyaw(p.origin - self.origin);
	BW_Set(KP_COME, 0);
	self.think = KP_Think;
	self.nextthink = time + 0.1;
	dread_want = 0.45;
	Boss_Tell();
	self = oself;
	sound(e, CHAN_VOICE, "qdc/horn.ogg", 1, 0);
	Team_Print("THE KEEPER\n\nThe light has come down from the tower");
	self.think = SUB_Null;
	self.nextthink = 0;
}

void qdc_farlair()
{
	precache_model("progs/qdc_keeper.mdl");
	precache_model("progs/qdc_anchor.mdl");
	precache_model("progs/qdc_over.mdl");
	precache_sound("qdc/horn.ogg");
	precache_sound("qdc/beam.ogg");
	precache_sound("qdc/deep.ogg");
	self.classname = "farlair";
	self.solid = SOLID_NOT;
	self.think = KLair_Think;
	self.nextthink = time + 2;
	dread = dread_want = 0.3;
}

// ---------------------------------------------------------------------------
// It goes over. There is no water left for it to swim in.
// ---------------------------------------------------------------------------
float over_next, overs;
void Over_Think()
{
	self.nextthink = time + 0.1;
	self.m_f += 1;
	self.frame = floor(self.m_f / 2) % 16;
	self.alpha = 0.62 * bound(0.01, min(self.m_f / 25, (170 - self.m_f) / 25), 1);
	if (self.m_f >= 170)
	{
		dread_want = 0.3;
		remove(self);
	}
}

void Far_Frame()
{
	if (!over_next)
		over_next = time + 35;
	if (time < over_next || boss)
		return;
	entity p = find(world, classname, "player");
	if (!p || !p.qdc_class)
		return;
	over_next = time + 80 + random() * 60;
	float a = random() * 360;
	makevectors([0, a, 0]);
	entity e = spawn();
	e.classname = "over";
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NOCLIP;
	setmodel(e, "progs/qdc_over.mdl");
	setsize(e, '0 0 0', '0 0 0');
	setorigin(e, p.origin - v_forward * 1500 + v_right * crandom() * 120 + '0 0 215');
	e.angles = [0, a, 0];
	e.velocity = v_forward * 180;
	e.scale = 4;
	e.alpha = 0.01;
	e.pvsflags = PVSF_IGNOREPVS;
	e.effects = EF_NOSHADOW;
	e.colormod = '0.5 0.6 0.62';
	e.think = Over_Think;
	e.nextthink = time + 0.1;
	sound(e, CHAN_VOICE, "qdc/deep.ogg", 1, 0);
	dread_want = 0.7;
	overs++;
	if (overs == 1)
		Team_Print("Something goes over.\n\nThere is no water here for it to swim in.");
}

// ---------------------------------------------------------------------------
// Above: three lamps, and what they are for
// ---------------------------------------------------------------------------
float Lamps_Lit() { return ((deeds & 4) ? 1 : 0) + ((deeds & 8) ? 1 : 0) + ((deeds & 16) ? 1 : 0); }

void Lamp_Think()
{
	float b = pow(2, self.count + 1), n, i, a;
	entity p;
	self.nextthink = time + 0.2;
	if (deeds & b)
	{
		if (!self.trap_state)
		{
			self.trap_state = TRUE;
			setmodel(self, "progs/qdc_lamplit.mdl");
			self.effects = EF_DIMLIGHT | EF_GREEN;
		}
		if (random() < 0.4)
			particle(self.origin + [crandom() * 4, crandom() * 4, 60], '0 0 2', 53, 3);
		return;
	}
	p = Player_Near(self.origin, 76);
	if (!p || !p.qdc_class)
	{
		self.m_f = 0;
		if (random() < 0.05)
			particle(self.origin + '0 0 58', '0 0 0.5', 53, 5);      // not quite dead
		return;
	}
	self.m_f += 1;
	for (i = 0; i < self.m_f * 2; i++)
	{
		a = random() * 6.283;
		particle(self.origin + [cos(a) * 30, sin(a) * 30, 20 + random() * 40], [cos(a) * -3, sin(a) * -3, 3], 53, 2);
	}
	if (self.m_f == 1)
		sound(self, CHAN_VOICE, "qdc/beam.ogg", 0.6, 1);
	if (self.m_f < 7)
		return;
	Deeds_Set(deeds | b);
	n = Lamps_Lit();
	sound(self, CHAN_AUTO, "misc/secret.wav", 1, ATTN_NONE);
	sound(self, CHAN_BODY, "qdc/horn.ogg", 0.8, 0);
	particle(self.origin + '0 0 58', '0 0 4', 53, 160);
	Team_Print((n == 1) ? "The green glass takes light\n\nA long way inland, a horn answers it" :
		((n == 2) ? "A second light\n\nYou can smell salt" : "Three lights, burning\n\nSouth-west, the water has begun to turn"));
	for (i = 0; i < 2 + party_size; i++)     // something else saw it
	{
		vector at = Mon_FreeSpot(self.origin, 170, p);
		if (at == '0 0 0' || Spot_Occupied(at))
			continue;
		entity e = Mon_Create(MON_HAND, at, 0, TRUE);
		particle(at - '0 0 20', '0 0 6', 44, 80);
		monsters_total += 1;
	}
}

// Map entity. Key: count (1 to 3).
void qdc_farlamp()
{
	precache_model("progs/qdc_lampdead.mdl");
	precache_model("progs/qdc_lamplit.mdl");
	precache_sound("qdc/horn.ogg");
	precache_sound("qdc/beam.ogg");
	self.classname = "farlamp";
	setmodel(self, "progs/qdc_lampdead.mdl");
	self.solid = SOLID_BBOX;
	setsize(self, '-12 -12 0', '12 12 70');
	setorigin(self, self.origin);
	self.think = Lamp_Think;
	self.nextthink = time + 1 + random() * 0.2;
}

void Whorl_Think()
{
	float i, a, r;
	self.nextthink = time + 0.1;
	if (Lamps_Lit() < 3)
	{
		self.nextthink = time + 1;
		return;
	}
	if (self.alpha < 1)
	{
		if (self.alpha < 0.05)
		{
			setmodel(self, "progs/qdc_whorl.mdl");
			self.avelocity = '0 -70 0';
		}
		self.alpha = min(1, self.alpha + 0.04);
	}
	if (!Mon_AudienceAt(self.origin, 1000))
		return;
	if (time > self.pain_finished)
	{
		self.pain_finished = time + 5.8;
		sound(self, CHAN_BODY, "qdc/whorl.ogg", 0.8, 1.2);
	}
	for (i = 0; i < 3; i++)
	{
		a = random() * 6.283;
		r = 60 + random() * 110;
		particle(self.origin + [cos(a) * r, sin(a) * r, 6], [sin(a) * 9 - cos(a) * 4, -cos(a) * 9 - sin(a) * 4, 1], 109, 3);
	}
}

// Map entity: it has been still for a long time.
void qdc_whorl()
{
	precache_model("progs/qdc_whorl.mdl");
	precache_sound("qdc/whorl.ogg");
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NOCLIP;
	self.scale = 2;
	self.alpha = 0.01;
	self.think = Whorl_Think;
	self.nextthink = time + 1;
}
