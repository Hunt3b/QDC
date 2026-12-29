// bellwether.qc
// What the Tithewood is afraid of. For as long as you are only passing through
// it follows: a bell somewhere to one side, the fog closing in, and a thing with
// antlers standing between two trees that isn't there when you look again.
//
// It keeps the Fold, on the straight road south. Go in and it comes.
//
//   it lowers its head and charges; side-step, and if it hits a tree it is
//   stunned and open
//   it tolls the bell in its ribs: a ring runs out over the ground, jump it
//   it calls the flock
//   close to it, it rakes
//   below half its health it walks into the fog, and comes out somewhere else
//   twice it goes into the fog and sends the whole flock across the Fold, wall to wall.
//   There are gaps between them

#define BW_COME 0
#define BW_HUNT 1
#define BW_AIM 2
#define BW_CHARGE 3
#define BW_DAZED 4
#define BW_TOLL 5
#define BW_RAKE 6
#define BW_FADE 7
#define BW_DIE 8
#define BW_STAMPEDE 9

.float bw_last_seen;
.float bw_mode, bw_next, bw_until, bw_call, bw_fade;
.vector bw_dir, bw_last;
.entity bw_lair;
.float bw_went;              // how many times it has done the big thing (the Keeper too)
float dread;                 // 0 to 1: how thick the fog is (the client draws it)
float dread_want;
float omen_next, omens;

#define BW_HEALTH 5200

void Lair_Think();
void Deeds_Set(float d);
void Debris_Throw(vector org, vector size, float n, vector tint, vector dir, float kind);

// Everybody near it feels it
void Team_Shake(vector o, float far, float pow)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (vlen(p.origin - o) < far)
		{
			p.qdc_hitcount += 1;
			p.qdc_hitpow = pow;
		}
}

void Bell_Toll(entity e, float att)
{
	sound(e, CHAN_VOICE, "qdc/bell.ogg", 1, att);
}

entity bell_last;
void Bell_Ring(entity e, vector o, float dmg, float far)
{
	entity w = spawn();
	w.classname = "ring";
	w.owner = e;
	setorigin(w, o);
	w.pw_a = 40;
	w.pw_b = far;
	w.pw_until = time + random() * 0.01;     // tells one ring from another
	bell_last = w;
	w.mi_damage = dmg;
	w.think = Wave_Think;
	w.nextthink = time + 0.05;
}

void BW_Set(float mode, float secs)
{
	self.bw_mode = mode;
	self.bw_until = time + secs;
	self.m_f = 0;
}

float BW_Phase() { return (self.health < self.max_health * 0.25) ? 3 : ((self.health < self.max_health * 0.55) ? 2 : 1); }

// Somewhere it fits, about this far from o and still in the Fold
vector BW_Spot(vector o, float r)
{
	float i, a;
	for (i = 0; i < 30; i++)
	{
		a = random() * 6.283;
		vector at = o + [cos(a) * r, sin(a) * r, 8];
		if (vlen(at - self.bw_lair.origin) > self.bw_lair.height - 60)
			continue;
		at_z = self.bw_lair.origin_z + 8;
		tracebox(at, self.mins, self.maxs, at - '0 0 30', MOVE_NORMAL, self);
		if (!trace_startsolid && trace_fraction < 1)
			return trace_endpos;
	}
	return self.bw_lair.origin;
}

void BW_Home()
{
	// Everybody is dead or gone. It goes back to waiting, and licks its wounds.
	entity p, l = self.bw_lair;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = 0;
	l.health = min(1, self.health / self.max_health + 0.4);
	l.think = Lair_Think;
	l.nextthink = time + 6;
	dread_want = 0.35;
	boss = world;
	remove(self);
}

void BW_Hit(entity t, float dmg, float knock)
{
	T_Damage(t, self, dmg * Threat_Blow(Threat()), FlatDir(self.origin, t.origin), knock, 0.06, FALSE);
}

void BW_Flock()
{
	entity e;
	float n = 0, i, want = 3 + party_size;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e != self && e.health > 0 && vlen(e.origin - self.origin) < 900)
			n++;
	for (i = 0; i < want && n < 9; i++)
	{
		vector at = BW_Spot(self.enemy.origin, 300 + random() * 80);
		if (Spot_Occupied(at))
			continue;
		e = Mon_Create((random() < 0.8) ? MON_LAMB : MON_HANGER, at, 0, TRUE);
		Mon_Lesser(e);
		monsters_total += 1;
		n++;
	}
}

// One of the flock. They don't stop for anything
void Flock_Think()
{
	entity p, b = self.owner, oself = self;
	self.nextthink = time + 0.05;
	self.m_f += 1;
	if (self.m_f == 1)
		self.velocity = self.bw_dir * 640;
	self.frame = 8 + self.m_f % 8;
	self.alpha = bound(0.05, min(self.m_f / 5, (self.attack_finished - time) * 4), 1);
	if (time > self.attack_finished || b.classname != "enemy" || b.health <= 0)
	{
		remove(self);
		return;
	}
	if (self.m_f % 3 == 0)
		particle(self.origin - '0 0 16', '0 0 2', 100, 8);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && p.takedamage && time > p.bw_next && FlatDist(p.origin, self.origin) < 46 && fabs(p.origin_z - self.origin_z) < 80)
		{
			p.bw_next = time + 1.2;
			self = b;
			BW_Hit(p, 22, 380);
			self = oself;
			Player_Daze(p, 0.9);
		}
}

// All of them, from one side to the other, but for two gaps
#define FLOCK_WIDE 150
void BW_Drive(entity t)
{
	vector c = self.bw_lair.origin, d, side, o, from;
	float r = self.bw_lair.height, n = floor(r / FLOCK_WIDE), i, j, half, a, gap, gap2;
	entity e;
	a = (floor(random() * 4) + 0.5) * 90 * M_PI / 180;
	d = [cos(a), sin(a), 0];
	side = [-d_y, d_x, 0];
	// One gap a lane or two from whoever it is after, and one anywhere
	gap = bound(-n, rint((t.origin - c) * side / FLOCK_WIDE) + ((random() < 0.5) ? 1 : -1) * (1 + (random() < 0.5)), n);
	gap2 = floor(random() * (2 * n + 1)) - n;
	for (i = -n; i <= n; i++)
	{
		if (i == gap || i == gap2)
			continue;
		half = sqrt(max(0, r * r - i * i * FLOCK_WIDE * FLOCK_WIDE));
		if (half < 150)
			continue;
		o = c + side * i * FLOCK_WIDE;
		for (j = 70 - half; j < half; j += 140)
		{
			traceline(o + d * j + '0 0 50', o + d * j - '0 0 90', MOVE_NOMONSTERS, self);
			if (!trace_startsolid && trace_fraction < 1)
				Mark(MARK_FIRE, trace_endpos + '0 0 2', 66, 1.7);
		}
		for (j = 0; j < 2; j++)
		{
			from = o - d * (half + 60 + j * 90) + side * crandom() * 24;
			e = spawn();
			e.classname = "flock";
			e.owner = self;
			e.solid = SOLID_NOT;
			e.movetype = MOVETYPE_NOCLIP;
			setmodel(e, "progs/qdc_lamb.mdl");
			setsize(e, '0 0 0', '0 0 0');
			setorigin(e, from + '0 0 24');
			e.angles = [0, vectoyaw(d), 0];
			e.scale = 1.7;
			e.alpha = 0.01;
			e.pvsflags = PVSF_IGNOREPVS;
			e.colormod = '1.7 1.8 2';
			e.effects = EF_FULLBRIGHT;
			e.bw_dir = d;
			e.attack_finished = time + 1.6 + (half * 2 + 160) / 640;
			e.think = Flock_Think;
			e.nextthink = time + 1.6;
		}
	}
	Bell_Toll(self, 0);
	sound(self, CHAN_BODY, "qdc/bleat.ogg", 1, ATTN_NONE);
}

void BW_Choose(float d)
{
	float r = random(), ph = BW_Phase();
	if (self.bw_went < ph - 1)
	{
		self.bw_went = ph - 1;
		BW_Set(BW_STAMPEDE, 0);
		return;
	}
	if (d < 100 && r < 0.6)
	{
		BW_Set(BW_RAKE, 0);
		return;
	}
	if (ph >= 2 && r < 0.34)
	{
		BW_Set(BW_FADE, 1.5);
		sound(self, CHAN_VOICE, "qdc/bleat.ogg", 1, 0.4);
		return;
	}
	if (time > self.bw_call && r < 0.62)
	{
		self.bw_call = time + 17 - ph * 2;
		BW_Set(BW_TOLL, 0);
		self.bw_fade = 1;            // this one calls the flock
		return;
	}
	if (r < 0.74 || d > 330)
	{
		BW_Set(BW_AIM, (ph == 3) ? 0.55 : 0.8);
		sound(self, CHAN_VOICE, "qdc/bleat.ogg", 1, 0.5);
		return;
	}
	BW_Set(BW_TOLL, 0);
	self.bw_fade = 0;
}

void BW_Think()
{
	entity p, t = self.enemy;
	float d, f, ph = BW_Phase(), i;
	self.nextthink = time + 0.1;
	self.hitstop_until = 0;
	Flash_Update(self);
	if (self.bw_mode == BW_DIE)
	{
		self.m_f += 1;
		self.frame = 28 + min(9, floor(self.m_f / 2));
		self.velocity = '0 0 0';
		if (self.m_f % 5 == 0)
			Blood_Kind(BLOOD_RED, self.origin + [crandom() * 40, crandom() * 30, 40 + random() * 60], randomvec(), 40);
		if (self.m_f == 24)
			Bell_Toll(self, 0);
		if (self.m_f > 34)
		{
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				p.qdc_bossstat = 0;
			boss = world;
			dread_want = 0;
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
		if (!self.bw_last_seen)
			self.bw_last_seen = time;
		if (time > self.bw_last_seen + 3)
			BW_Home();
		return;
	}
	self.bw_last_seen = 0;
	d = FlatDist(self.origin, t.origin) - 40;
	self.m_f += 1;
	f = self.m_f;
	dread_want = (ph == 1) ? 0.55 : ((ph == 2) ? 0.8 : 1);
	switch (self.bw_mode)
	{
	case BW_COME:
		self.frame = f % 8;
		Mon_Face();
		self.alpha = bound(0.05, f / 14, 1);
		if (f == 12)
			Bell_Toll(self, 0);
		if (f > 24)
		{
			self.alpha = 0;                    // solid
			self.takedamage = DAMAGE_AIM;
			self.bw_next = time + 0.6;
			BW_Set(BW_HUNT, 0);
		}
		return;

	case BW_HUNT:
		self.frame = 8 + f % 8;
		self.yaw_speed = 34;
		Mon_Face();
		if (f % 4 == 0)
			sound(self, CHAN_BODY, "player/land.wav", 0.8, ATTN_NORM);
		if (d > 40)
			movetogoal(9 + ph * 2);
		if (time > self.bw_next && self.takedamage)
			BW_Choose(d);
		return;

	case BW_AIM:
		// Head down, pawing. It has made up its mind where you are.
		self.frame = 16 + min(3, floor(f / 2));
		self.velocity = '0 0 0';
		if (time < self.bw_until - 0.22)
		{
			self.yaw_speed = 60;
			Mon_Face();
			self.bw_dir = FlatDir(self.origin, t.origin);
		}
		for (i = 1; i < 9; i++)
			particle(self.origin + self.bw_dir * i * 55 - '0 0 18', '0 0 1', 251, 3);
		if (time >= self.bw_until)
		{
			BW_Set(BW_CHARGE, 1.15);
			self.count = 0;
			self.bw_last = self.origin - self.bw_dir * 60;
			sound(self, CHAN_WEAPON, "shambler/melee1.wav", 1, 0.5);
		}
		return;

	case BW_CHARGE:
		self.frame = 8 + (f * 2) % 8;
		self.nextthink = time + 0.05;
		self.angles_y = vectoyaw(self.bw_dir);
		self.flags = self.flags - (self.flags & FL_ONGROUND);
		self.velocity = self.bw_dir * (560 + ph * 60) + '0 0 -30';
		particle(self.origin - '0 0 16', self.bw_dir * -4 + '0 0 2', 100, 12);
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && p.takedamage && FlatDist(BoxNearest(self, p.origin), p.origin) < 40 && time > p.bw_next)
			{
				p.bw_next = time + 1.2;
				BW_Hit(p, 34, 460);
			}
		if (f > 3 && vlen(self.origin - self.bw_last) < 9)
		{
			// a tree, or a hurdle post
			self.velocity = '0 0 0';
			sound(self, CHAN_AUTO, "weapons/r_exp3.wav", 0.8, 0.5);
			Debris_Throw(self.origin + self.bw_dir * 50 + '0 0 40', '20 20 30', 10, '0.6 0.5 0.4', self.bw_dir * -160, 0);
			Team_Shake(self.origin, 700, 0.8);
			BW_Set(BW_DAZED, 2.3);
			return;
		}
		self.bw_last = self.origin;
		if (time >= self.bw_until || vlen(self.origin - self.bw_lair.origin) > self.bw_lair.height + 60)
		{
			self.velocity = self.bw_dir * 100;
			self.bw_next = time + 1.3 - ph * 0.3;
			BW_Set((ph == 3 && self.count < 1 && random() < 0.6) ? BW_AIM : BW_HUNT, 0.45);
			self.count += 1;
		}
		return;

	case BW_DAZED:
		self.frame = 24 + floor(f / 4) % 4;
		self.velocity = [0, 0, self.velocity_z];
		particle(self.origin + [crandom() * 30, crandom() * 30, 100], '0 0 1', 111, 4);
		if (time >= self.bw_until)
		{
			self.bw_next = time + 0.4;
			BW_Set(BW_HUNT, 0);
		}
		return;

	case BW_TOLL:
		self.frame = 16 + min(7, floor(f / 2));
		self.velocity = [0, 0, self.velocity_z];
		Mon_Face();
		if (f < 8)
			particle(self.origin + '0 0 70' + randomvec() * 30, '0 0 0', 111, 8);
		if (f == 8 || (ph >= 2 && f == 14) || (ph == 3 && f == 20))
		{
			Bell_Toll(self, 0.4);
			Team_Shake(self.origin, 600, 0.5);
			Bell_Ring(self, self.origin, Mon_Dmg(17) * Threat_Blow(Threat()), 460);
			if (ph >= 2 && f == 2 + ph * 6)
				bell_last.pw_stun = 0.9;          // the last one you hear with your knees
			if (f == 8 && self.bw_fade)
				BW_Flock();
		}
		if (f >= 8 + ph * 6)
		{
			self.bw_next = time + 1.5 - ph * 0.3;
			BW_Set(BW_HUNT, 0);
		}
		return;

	case BW_RAKE:
		self.frame = 16 + min(7, f);
		if (f < 4)
			Mon_Face();
		if (f == 5)
		{
			makevectors([0, self.angles_y, 0]);
			sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, ATTN_NORM);
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && FlatDist(BoxNearest(self, p.origin), p.origin) < 84 && FlatDir(self.origin, p.origin) * v_forward > 0.2)
					BW_Hit(p, 27, 300);
		}
		if (f >= 9)
		{
			self.bw_next = time + 0.9 - ph * 0.2;
			BW_Set(BW_HUNT, 0);
		}
		return;

	case BW_STAMPEDE:
		self.frame = f % 8;
		self.velocity = '0 0 0';
		if (f <= 8)
			self.alpha = max(0.02, 1 - f / 7);
		if (f == 8)
		{
			self.takedamage = DAMAGE_NO;
			self.solid = SOLID_NOT;
			self.clickable = FALSE;
			Fx_Clear(self);
			setorigin(self, self.origin);
			self.count = ph + 1;
			Team_Print("It walks into the fog\n\nand the whole flock comes the other way");
		}
		if (f >= 12 && (f - 12) % 26 == 0 && self.count > 0)
		{
			BW_Drive(t);
			self.count -= 1;
		}
		if (!self.count && f > 12 && (f - 12) % 26 == 25)
		{
			// Out again as it does from the fog, below
			BW_Set(BW_FADE, 0);
			self.m_f = 16;
		}
		return;

	case BW_FADE:
		self.frame = f % 8;
		self.velocity = '0 0 0';
		if (f < 8)
		{
			self.alpha = max(0.02, 1 - f / 7);
			particle(self.origin + [crandom() * 40, crandom() * 40, random() * 90], '0 0 1', 6 + floor(random() * 4), 20);
			return;
		}
		if (f == 8)
		{
			self.takedamage = DAMAGE_NO;
			self.solid = SOLID_NOT;
			self.clickable = FALSE;
			setorigin(self, self.origin);
			return;
		}
		if (f == 18)
		{
			vector at = BW_Spot(t.origin, 340);
			self.solid = SOLID_SLIDEBOX;
			setorigin(self, at);
			self.bw_dir = FlatDir(at, t.origin);
			self.angles_y = vectoyaw(self.bw_dir);
			sound(self, CHAN_VOICE, "qdc/bleat.ogg", 1, 0.5);
			self.alpha = 0.4;
			self.takedamage = DAMAGE_AIM;
			self.clickable = TRUE;
			return;
		}
		if (f > 20)
		{
			self.alpha = 0;
			BW_Set(BW_AIM, 0.6);
			self.count = 0;
		}
		return;
	}
}

void BW_Pain(entity attacker, float damage)
{
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 2.2;
	sound(self, CHAN_BODY, "shambler/shurt2.wav", 0.9, 0.6);
}

void BW_Die(entity attacker, float overkill, float heavy)
{
	entity e, nx;
	float i;
	vector o = self.origin;
	self.bw_mode = BW_DIE;
	self.m_f = 0;
	self.alpha = 0;
	self.clickable = FALSE;
	self.solid = SOLID_NOT;
	self.takedamage = DAMAGE_NO;
	self.velocity = '0 0 0';
	self.nextthink = time + 0.1;
	Fx_Clear(self);
	self.bw_lair.wood_id = 0;            // gone, for as long as the wood remembers
	if (attacker.classname == "player")
		attacker.qdc_kills += 1;
	Xp_Kill(self);
	sound(self, CHAN_VOICE, "qdc/bleat.ogg", 1, 0);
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
	Boss_SetPiece(o + '0 -50 16', SET_SHEPHERD, !(deeds & DEED_BELL));
	Boss_Prize(o + '40 0 16', !(deeds & DEED_BELL));
	Loot_Drop(Gem_Random(0.6), o + '0 30 16');
	Graft_Boss(o + '-60 -40 16', "The Bellwether");
	Team_Print((deeds & DEED_BELL) ? "The Bellwether is dead\n\nagain" : "The Bellwether is dead\n\nThe road south is open. For once\nthere is no bell anywhere.");
	Deeds_Set(deeds | DEED_BELL);
}

// ---------------------------------------------------------------------------
// The Fold
// ---------------------------------------------------------------------------
void Lair_Think()
{
	self.nextthink = time + 0.2;
	entity p = Player_Near(self.origin, self.height - 90), e;
	if (!p || !p.qdc_class || boss)
		return;
	e = spawn();
	boss = e;
	e.classname = "enemy";
	e.netname = "The Bellwether";
	e.bw_lair = self;
	e.qdc_mon = MON_WOSE;
	setmodel(e, "progs/qdc_bellwether.mdl");
	setsize(e, '-32 -32 -24', '32 32 64');
	Gore_Set(e, "horror", BLOOD_RED);
	e.solid = SOLID_SLIDEBOX;
	e.movetype = MOVETYPE_STEP;
	e.flags = FL_MONSTER;
	e.pvsflags = PVSF_IGNOREPVS;
	e.takedamage = DAMAGE_NO;
	e.clickable = TRUE;
	e.health = BW_HEALTH * BOSS_TOUGH * autocvar_qdc_enemy_health * Threat_Health(Threat()) / Threat_Health(1);
	Party_Ready(e);
	e.max_health = e.health;
	if (self.health)
		e.health = e.max_health * self.health;
	e.m_heavybody = 0.001;
	e.scale = 1;
	e.xp_base = 260;
	e.enemy = e.goalentity = p;
	e.th_pain = BW_Pain;
	e.th_die = BW_Die;
	e.colormod = e.qdc_tint = '1 1 1';
	e.bw_call = time + 9;
	entity oself = self;
	self = e;
	setorigin(self, self.bw_lair.origin);
	setorigin(self, BW_Spot(p.origin, 330));
	droptofloor();
	self.angles_y = vectoyaw(p.origin - self.origin);
	BW_Set(BW_COME, 0);
	self.think = BW_Think;
	self.nextthink = time + 0.1;
	Boss_Tell();
	self = oself;
	Bell_Toll(e, 0);
	Team_Print("THE BELLWETHER\n\nThe flock has come home to be counted");
	self.think = SUB_Null;
	self.nextthink = 0;
}

void qdc_lair()
{
	precache_model("progs/qdc_bellwether.mdl");
	precache_sound("qdc/bell.ogg");
	precache_sound("qdc/bleat.ogg");
	self.classname = "lair";
	self.solid = SOLID_NOT;
	if (Wood_Gone(self))
		return;
	self.think = Lair_Think;
	self.nextthink = time + 2;
	dread = dread_want = 0.3;
}

// ---------------------------------------------------------------------------
// It lets itself be seen
// ---------------------------------------------------------------------------
void Omen_Fade()
{
	self.nextthink = time + 0.1;
	self.m_f += 1;
	self.frame = floor(self.m_f / 2) % 8;
	entity p = Player_Near(self.origin, 1400);
	if (p)
		self.angles_y = vectoyaw(p.origin - self.origin);
	self.alpha = (self.m_f < 8) ? self.m_f / 10 : bound(0, (38 - self.m_f) / 14, 0.8);
	if (p && FlatDist(p.origin, self.origin) < 230)
		self.m_f = max(self.m_f, 26);        // it doesn't let you come close
	if (self.m_f >= 38)
	{
		dread_want = 0.3;
		remove(self);
	}
	if (self.alpha <= 0)
		self.alpha = 0.01;
}

void Omen_Think()
{
	self.nextthink = time + 0.4;
	entity p = Player_Near(self.origin, 260), l = find(world, classname, "lair");
	float i, a;
	if (!p || boss || time < omen_next || !l || !l.wood_id || (deeds & DEED_BELL && random() < 0.95))
		return;
	for (i = 0; i < 24; i++)
	{
		// To one side, or up ahead, where the camera can see it
		a = 0.2 + random() * 2.75;
		vector o = p.origin + [cos(a) * 330, sin(a) * 260, 90];
		tracebox(o, '-24 -24 0', '24 24 40', o - '0 0 160', MOVE_NOMONSTERS, p);
		if (trace_startsolid || trace_fraction == 1 || trace_endpos_z > p.origin_z + 90)
			continue;
		entity e = spawn();
		setmodel(e, "progs/qdc_bellwether.mdl");
		e.solid = SOLID_NOT;
		e.movetype = MOVETYPE_NONE;
		e.pvsflags = PVSF_IGNOREPVS;
		setorigin(e, trace_endpos + '0 0 22');
		e.colormod = '0.35 0.4 0.42';
		e.alpha = 0.01;
		e.angles_y = vectoyaw(p.origin - e.origin);
		e.think = Omen_Fade;
		e.nextthink = time + 0.4;
		Bell_Toll(e, 0.3);
		dread_want = 0.75;
		omen_next = time + 45 + random() * 30;
		omens += 1;
		if (omens == 1)
			Team_Print("A bell, somewhere to one side.\n\nThere are no sheep in this wood.");
		remove(self);
		return;
	}
}

void qdc_omen()
{
	self.shuffle = SHUFFLE_OMEN;
	self.solid = SOLID_NOT;
	self.think = Omen_Think;
	self.nextthink = time + 12 + random();
}

// The fog comes and goes slowly.
void Dread_Frame()
{
	dread += bound(-frametime * 0.12, dread_want - dread, frametime * 0.3);
}
