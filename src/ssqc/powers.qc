// powers.qc
// The strange attacks. Any monster can be given one (it gets a new name, a
// colour, and a glow that builds up before it lets go), and so can a hero's
// weapon. Both use the same code, so whatever is done to you, you can do back.
//
// To add one: give it a number, a name and colour below, and a case in
// Power_Cast. "by" is who casts it, "at" the spot it is aimed at, "dmg" about
// what one hit should do.

// (The numbers, PW_*, are in defs.qc.)

entity Gen_Piece(string name, vector org);
float AngleDiff(float a, float b);
void ParticleSplat(vector o);

string Power_Prefix(float p)
{
	switch (p)
	{
	case PW_TRIPLE: return "Grenadier";
	case PW_CLUSTER: return "Cluster";
	case PW_SPIRAL: return "Whirling";
	case PW_RING: return "Ringing";
	case PW_METEOR: return "Starfall";
	case PW_SPIKES: return "Rending";
	case PW_SKULLS: return "Skullcaller";
	case PW_FROST: return "Frostbound";
	case PW_PLAGUE: return "Festering";
	case PW_WEB: return "Arcing";
	case PW_SAW: return "Sawtooth";
	case PW_VORTEX: return "Devouring";
	case PW_MINES: return "Minelayer";
	case PW_LASER: return "Blinding";
	case PW_CHARGE: return "Molten";
	case PW_BROOD: return "Brood";
	case PW_POD: return "Voretouched";
	case PW_THUNDER: return "Thundering";
	case PW_FAN: return "Hellfire";
	case PW_SIEGE: return "Siege";
	case PW_HOMING: return "Seeking";
	}
	return "Ricochet";
}

// What it says on a weapon that has it
string Power_Text(float p, float launcher)
{
	if (launcher)
	{
		switch (p)
		{
		case PW_TRIPLE: return "Fires three at once";
		case PW_CLUSTER: return "Shots burst into six more";
		case PW_HOMING: return "Shots seek out enemies";
		case PW_VORTEX: return "Drags enemies in, then explodes";
		case PW_PLAGUE: return "Leaves pools of poison";
		case PW_FROST: return "Freezes whatever it doesn't kill";
		case PW_BOUNCE: return "Bounces on and explodes three times";
		}
	}
	switch (p)
	{
	case PW_RING: return "Heavy attacks throw a ring of fire";
	case PW_METEOR: return "Heavy attacks call down meteors";
	case PW_SPIKES: return "Heavy attacks tear spikes from the floor";
	case PW_SAW: return "Heavy attacks throw a saw blade";
	case PW_VORTEX: return "Heavy attacks open a vortex";
	case PW_SPIRAL: return "Heavy attacks loose a spiral of nails";
	case PW_THUNDER: return "Heavy attacks send lightning walking";
	case PW_CLUSTER: return "Heavy attacks throw a cluster bomb";
	case PW_FAN: return "Heavy attacks breathe hellfire";
	}
	return "Heavy attacks do something terrible";
}

vector Power_Tint(float p)
{
	switch (p)
	{
	case PW_TRIPLE: case PW_CLUSTER: case PW_SIEGE: case PW_MINES: return '1.7 1.3 0.6';
	case PW_RING: case PW_METEOR: case PW_CHARGE: case PW_FAN: case PW_SKULLS: return '2 0.8 0.45';
	case PW_FROST: return '0.6 1.1 2';
	case PW_PLAGUE: case PW_BROOD: return '0.7 1.7 0.55';
	case PW_WEB: case PW_THUNDER: case PW_LASER: return '1 1.3 2.1';
	case PW_VORTEX: case PW_POD: return '1.4 0.6 1.9';
	}
	return '1.5 1.5 1.6';
}

float Power_Glow(float p)      // particle colour of the wind-up
{
	vector t = Power_Tint(p);
	if (t_z > 1.8 && t_x < 1.2) return (p == PW_FROST) ? 44 : 225;
	if (t_z > 1.8) return 145;
	if (t_y > 1.6) return 56;
	if (t_x > 1.6) return 234;
	return 15;
}

// Which powers suit which level: simple ones first.
float Mut_Random()
{
	float r = floor(random() * PW_COUNT) + 1;
	if (level_num == 1 && !run_num)
	{
		tokenize("1 2 3 4 6 11 13 1 2 19 15 9");
		r = stof(argv(floor(random() * 12)));
	}
	return r;
}

// ---------------------------------------------------------------------------
// Things a power leaves in the world
// ---------------------------------------------------------------------------
.float pw_side;            // 1 = a hero's, hurts monsters; 0 = the other way round
.float pw_until, pw_a, pw_b, pw_hit;
.vector pw_from, pw_to;

entity Power_Thing(entity by, vector org, float dmg, void() f, float delay)
{
	entity e = spawn();
	e.classname = "power";
	e.owner = by;
	e.pw_side = (by.classname == "player");
	e.mi_damage = dmg;
	e.think = f;
	e.nextthink = time + delay;
	e.pw_from = org;
	setorigin(e, org);
	return e;
}

float Power_ByAlive()
{
	return (self.owner.classname == (self.pw_side ? "player" : "enemy") && self.owner.health > 0);
}

// Who gets the credit. Its caster may be long dead.
entity Power_By()
{
	if (self.owner.classname == "player" || self.owner.classname == "enemy")
		return self.owner;
	return world;
}

// Nearest foe of whoever owns self.
entity Power_Foe(vector org, float range)
{
	entity e, best = world;
	string c = self.pw_side ? "enemy" : "player";
	for (e = find(world, classname, c); e; e = find(e, classname, c))
	{
		if (e.health <= 0 || !e.takedamage)
			continue;
		float d = FlatDist(e.origin, org);
		if (d < range && fabs(e.origin_z - org_z) < 120)
		{
			best = e;
			range = d;
		}
	}
	return best;
}

void Power_HurtOne(entity e, vector from, float dmg, float knock, float up)
{
	entity by = Power_By();
	Hit_Elements(self.mi_fire, self.mi_cold, self.mi_pois, self.pw_side);
	hit_kind = self.mi_kind;
	T_Damage(e, by, dmg, FlatDir(from, e.origin), knock, 0.03, FALSE);
	Hit_Clear();
	if (up && e.health > 0 && !e.qdc_solidprop && e != boss)
		e.velocity_z = max(e.velocity_z, up * (e.m_heavybody ? e.m_heavybody : 1));
	if (self.pw_side && by)
	{
		by.qdc_hitcount += 1;
		by.qdc_hitpow = 0.3;
	}
}

// Hurt every foe near a line. again = seconds before the same one is hurt
// again. low: jumping over it works. Returns how many.
float Power_Line(vector a, vector b, float wide, float dmg, float knock, float up, float again, float low)
{
	entity e, nx;
	float n = 0, len = vlen(b - a), pass;
	vector dir = len ? normalize(b - a) : '0 0 0';
	for (pass = 0; pass < (self.pw_side ? 2 : 1); pass++)
	{
		string c = self.pw_side ? (pass ? "breakable" : "enemy") : "player";
		for (e = find(world, classname, c); e; e = nx)
		{
			nx = find(e, classname, c);
			if (e.health <= 0 || !e.takedamage || time < e.trap_hurt_time)
				continue;
			vector c2 = (e.absmin + e.absmax) * 0.5;
			vector p = a + dir * bound(0, (c2 - a) * dir, len);
			vector q = BoxNearest(e, p);
			if (FlatDist(q, p) > wide || fabs(q_z - p_z) > 50)
				continue;
			if (low && e.absmin_z > p_z + 14)
				continue;
			traceline(p + '0 0 12', c2, MOVE_NOMONSTERS, e);
			if (trace_fraction < 1 && trace_ent != e)
				continue;
			e.trap_hurt_time = time + again;
			Power_HurtOne(e, p, dmg, knock, up);
			n++;
		}
	}
	return n;
}

// The floor under a point (or the point itself if there is none).
vector Power_Floor(vector o)
{
	traceline(o + '0 0 20', o - '0 0 120', MOVE_NOMONSTERS, world);
	return (trace_fraction < 1) ? trace_endpos + '0 0 2' : o;
}

// --- spiral of nails ---
void Spiral_Think()
{
	if (time > self.pw_until || !Power_ByAlive())
	{
		remove(self);
		return;
	}
	self.nextthink = time + 0.09;
	self.pw_a += 0.37;
	float i;
	vector o = self.owner.origin + '0 0 8';
	for (i = 0; i < 3; i++)
	{
		float a = self.pw_a + i * 2.094;
		vector d = [cos(a), sin(a), 0];
		entity m = Missile_Fire(self.owner, o + d * 12, d * (self.pw_side ? 420 : 215), "progs/qdc_slug.mdl", self.mi_damage);
		Missile_Iron(m);
		m.effects = 0;
		m.scale = 0.75;
		m.nextthink = time + 2.6;
	}
	if (random() < 0.4)
		sound(self.owner, CHAN_WEAPON, "weapons/rocket1i.wav", 0.6, ATTN_NORM);
}

// --- rocks from the sky ---
void Rock_Think() { remove(self); }
void Power_Rock(entity by, vector o, float dmg, float delay)
{
	o = Power_Floor(o);
	Boom_Later(o + '0 0 18', by, dmg, 105, delay, TRUE);
	entity r = spawn();
	setmodel(r, "progs/lavaball.mdl");
	r.solid = SOLID_NOT;
	r.movetype = MOVETYPE_NOCLIP;
	r.scale = 1.1;
	r.effects = EF_DIMLIGHT;
	r.avelocity = '200 300 100';
	r.velocity = '60 90 -520';
	setorigin(r, o - r.velocity * delay);
	r.think = Rock_Think;
	r.nextthink = time + delay;
}

// --- spikes along the floor ---
void Claw_Think()
{
	self.nextthink = time + 0.05;
	self.pw_a += 0.05;
	float h = (self.pw_a < 0.35) ? 1 : 1 - (self.pw_a - 0.35) * 5;
	if (h <= 0)
	{
		remove(self);
		return;
	}
	setorigin(self, self.pw_from + [0, 0, -34 + h * 44]);
}
void SpikeLine_Think()
{
	vector d = self.pw_to, side = [-d_y, d_x, 0];
	vector next = self.origin + d * 40;
	traceline(self.origin + '0 0 16', next + '0 0 16', MOVE_NOMONSTERS, self);
	self.pw_a -= 1;
	if (trace_fraction < 1 || self.pw_a < 0)
	{
		remove(self);
		return;
	}
	self.nextthink = time + 0.1;
	vector f = Power_Floor(next);
	setorigin(self, [next_x, next_y, f_z]);
	if (FlatDist(f, next) > 1 || Contents_At(f - '0 0 12') != CONTENT_EMPTY)
		return;          // it crosses pits unseen
	float i;
	for (i = -2; i <= 2; i++)
	{
		entity s = spawn();
		setmodel(s, "progs/spike.mdl");
		s.scale = 6 - fabs(i);
		s.angles = [75 + random() * 30, random() * 360, 0];
		s.effects = i ? EF_FULLBRIGHT : EF_DIMLIGHT;
		s.colormod = self.pw_side ? '0.7 0.9 1.4' : '1.4 0.7 0.5';
		s.pw_from = f + side * i * 13 + d * crandom() * 12;
		s.think = Claw_Think;
		s.nextthink = time + 0.02;
		setorigin(s, s.pw_from - '0 0 34');
	}
	particle(f, '0 0 8', 234, 16);
	if (self.pw_hit % 2 == 0)
		sound(self, CHAN_AUTO, "weapons/tink1.wav", 0.9, ATTN_NORM);
	self.pw_hit += 1;
	Power_Line(f, f, 42, self.mi_damage, 60, 260, 0.5, TRUE);
}
void Power_Spikes(entity by, vector dir, float dmg, float n)
{
	vector o = by.origin + [0, 0, by.mins_z + 2];
	entity e = Power_Thing(by, o + dir * 10, dmg, SpikeLine_Think, 0.05);
	e.pw_to = dir;
	e.pw_a = n;
}

// --- a ring rolling outwards ---
.float pw_stun;               // seconds, for whoever the ring catches: stomp.qc
void Player_Daze(entity p, float secs);
.float pw_told;
void Mark(float kind, vector o, float r, float secs);
void Wave_Think()
{
	self.nextthink = time + 0.05;
	if (!self.pw_side && !self.pw_told)
	{
		self.pw_told = TRUE;
		Mark(self.pw_stun ? MARK_DAZE : MARK_WAVE, self.origin - [0, 0, 20], self.pw_b, (self.pw_b - self.pw_a) / WAVE_SPEED);
	}
	self.pw_a += WAVE_SPEED * 0.05;
	float r = self.pw_a, i, n = self.pw_side ? 40 : 14;       // the ring itself is drawn by the client
	if (r > self.pw_b)
	{
		remove(self);
		return;
	}
	for (i = 0; i < n; i++)
	{
		float a = (i + random()) * 6.283 / n;
		particle(self.origin + [cos(a) * r, sin(a) * r, -18], '0 0 3', self.pw_stun ? 111 : (self.mi_cold ? 44 : 234), 7);
	}
	entity e, nx;
	string c = self.pw_side ? "enemy" : "player";
	for (e = find(world, classname, c); e; e = nx)
	{
		nx = find(e, classname, c);
		if (e.health <= 0 || !e.takedamage || e.pw_hit == self.pw_until)
			continue;
		float d = FlatDist(e.origin, self.origin);
		if (fabs(d - r) > 20 || e.absmin_z > self.origin_z - 6 || fabs(e.origin_z - self.origin_z) > 70)
			continue;
		traceline(self.origin, e.origin, MOVE_NOMONSTERS, e);
		if (trace_fraction < 1)
			continue;
		e.pw_hit = self.pw_until;
		Power_HurtOne(e, self.origin, self.mi_damage, 120, 0);
		if (self.pw_stun)
			Player_Daze(e, self.pw_stun);
	}
}

// --- lightning between monsters ---
void Web_Think()
{
	if (time > self.pw_until || (!self.pw_a && !Power_ByAlive()))
	{
		remove(self);
		return;
	}
	self.nextthink = time + 0.12;
	entity e;
	vector a = self.owner.origin + '0 0 16', b = self.pw_to;
	float n = 0, i;
	if (self.enemy)
	{
		// between two living monsters
		e = self.enemy;
		if (e.classname != "enemy" || e.health <= 0)
		{
			remove(self);
			return;
		}
		b = e.origin + '0 0 16';
	}
	else
		a = self.pw_from;       // between two points
	traceline(a, b, MOVE_NOMONSTERS, self.owner);
	b = trace_endpos;
	if (time < self.pw_b)
	{
		for (i = 0; i < 6; i++)
			particle(a + (b - a) * random(), '0 0 0', 225, 2);
		return;
	}
	te_lightning2(self, a, b);
	if (random() < 0.12)
		sound(self, CHAN_AUTO, "weapons/lstart.wav", 0.6, ATTN_NORM);
	n = Power_Line(a, b, 22, self.mi_damage, 50, 0, 0.45, FALSE);
}

// --- saw blade ---
void Saw_Think()
{
	self.nextthink = time + 0.05;
	float back = (time > self.pw_until);
	if (back)
	{
		if (!Power_ByAlive() || time > self.pw_until + 2.5)
		{
			remove(self);
			return;
		}
		vector h = self.owner.origin - self.origin;
		if (vlen(h) < 40)
		{
			remove(self);
			return;
		}
		self.velocity = normalize(h) * self.pw_b;
	}
	else
	{
		traceline(self.origin, self.origin + self.velocity * 0.1, MOVE_NOMONSTERS, self);
		if (trace_fraction < 1)
		{
			self.pw_until = time;
			particle(self.origin, '0 0 2', 234, 20);
			sound(self, CHAN_AUTO, "weapons/tink1.wav", 1, ATTN_NORM);
		}
	}
	if (random() < 0.3)
		particle(self.origin + randomvec() * 20, '0 0 1', 234, 2);
	if (Power_Line(self.origin, self.origin, 40, self.mi_damage, 90, 0, 0.35, FALSE))
		sound(self, CHAN_AUTO, "player/axhit2.wav", 1, ATTN_NORM);
}
void Power_Saw(entity by, vector dir, float dmg, float sp, float far)
{
	entity e = Power_Thing(by, by.origin + '0 0 6' + dir * 20, dmg, Saw_Think, 0.05);
	entity b = Gen_Piece("blade", e.origin);
	if (b.model != "")
	{
		e.model = b.model;
		setmodel(e, e.model);
		e.scale = 0.42;
	}
	else
		setmodel(e, "progs/spike.mdl");
	remove(b);
	setorigin(e, e.origin);
	e.movetype = MOVETYPE_NOCLIP;
	e.colormod = '2.4 2 1.6';
	e.effects = EF_DIMLIGHT;
	e.avelocity = '0 1100 0';
	e.velocity = dir * sp;
	e.pw_b = sp;
	e.pw_until = time + far / sp;
	sound(by, CHAN_WEAPON, "ogre/ogsawatk1.wav", 1, ATTN_NORM);
}

// --- vortex ---
// The ones monsters open: how far they reach, how hard they pull, how long before they
// start to, and how long before any monster may open another.
#define VORTEX_R 165
#define VORTEX_PULL 48
#define VORTEX_WARN 0.9
#define VORTEX_REST 14
float vortex_next;
void Vortex_Think()
{
	float left = self.pw_until - time, i;
	if (left <= 0)
	{
		Hit_Elements(self.mi_fire, self.mi_cold, self.mi_pois, TRUE);
		Explode(self.origin, Power_By(), self.mi_damage, 125, world);
		Hit_Clear();
		remove(self);
		return;
	}
	self.nextthink = time + 0.1;
	float r = self.pw_side ? 230 : VORTEX_R;
	if (time < self.pw_a)
	{
		// An enemy's opens slowly: time to get out of the ring
		self.scale = 1 - (self.pw_a - time) / VORTEX_WARN * 0.7;
		return;
	}
	for (i = 0; i < 20; i++)
	{
		float a = random() * 6.283, d = 60 + random() * (r - 60);
		vector dir = [cos(a), sin(a), 0];
		particle(self.origin + dir * d + [0, 0, crandom() * 14], dir * -9 + [-dir_y, dir_x, 0] * 5, 145, 9);
	}
	entity e, nx;
	string c = self.pw_side ? "enemy" : "player";
	for (e = find(world, classname, c); e; e = nx)
	{
		nx = find(e, classname, c);
		float fd = FlatDist(e.origin, self.origin);
		if (e.health <= 0 || !e.takedamage || e == boss || fd > r || fabs(e.origin_z - self.origin_z) > 90)
			continue;
		traceline(self.origin + '0 0 10', e.origin, MOVE_NOMONSTERS, e);
		if (trace_fraction < 1)
			continue;
		vector pull = FlatDir(e.origin, self.origin);
		if (self.pw_side)
		{
			// Monsters are carried a step at a time.
			if (fd > 34)
			{
				entity oself = self;
				self = e;
				walkmove(vectoyaw(pull), 15 * (e.m_heavybody ? max(0.3, e.m_heavybody) : 1));
				self = oself;
			}
		}
		else if (fd > 20)
			e.velocity = e.velocity * 0.8 + pull * VORTEX_PULL + [0, 0, e.velocity_z * 0.2];      // you can walk out of it, or run
	}
}
void Power_Vortex(entity by, vector at, float dmg, float secs)
{
	entity e = Power_Thing(by, Power_Floor(at) + '0 0 18', dmg, Vortex_Think, 0.05);
	e.pw_until = time + secs;
	setmodel(e, "progs/lavaball.mdl");
	e.scale = 1;
	if (!e.pw_side)
	{
		e.pw_a = time + VORTEX_WARN;
		e.pw_until = e.pw_a + secs;
		e.scale = 0.3;
		vortex_next = time + VORTEX_REST;
		Mark(MARK_PULL, e.origin - '0 0 16', VORTEX_R, VORTEX_WARN + secs);
	}
	e.colormod = '1.6 0.4 3';
	e.effects = EF_BLUE | EF_RED | EF_FULLBRIGHT;
	e.movetype = MOVETYPE_NOCLIP;
	e.avelocity = '300 500 200';
	sound(e, CHAN_AUTO, "misc/power.wav", 1, ATTN_NORM);
}

// --- mines ---
void Mine_Think()
{
	self.nextthink = time + 0.1;
	if (self.mi_shoot && !self.pw_a && (self.mi_shoot == 2 || Shot_Down(17)))
	{
		// Shot: it goes off there and then, under whoever stands by it.
		self.clickable = FALSE;
		self.takedamage = DAMAGE_NO;
		Explode(self.origin + '0 0 8', self.owner, self.mi_damage * 1.5, 100, self);
		remove(self);
		return;
	}
	if (self.pw_a)
	{
		self.takedamage = DAMAGE_NO;
		Explode(self.origin + '0 0 8', Power_By(), self.mi_damage, 100, self);
		remove(self);
		return;
	}
	self.colormod = ((time * 3) % 1 < 0.5) ? '3 0.6 0.4' : '1 0.7 0.5';
	if (time > self.pw_until)
	{
		self.pw_a = 1;
		return;
	}
	if (time > self.pw_b && Power_Foe(self.origin, 62))
	{
		sound(self, CHAN_AUTO, "weapons/tink1.wav", 1, ATTN_NORM);
		self.colormod = '5 1 0.5';
		self.pw_a = 1;
		self.nextthink = time + 0.4;
	}
}
void Power_Mine(entity by, vector to, float dmg)
{
	entity e = Power_Thing(by, by.origin + '0 0 10', dmg, Mine_Think, 0.5);
	setmodel(e, "progs/grenade.mdl");
	setsize(e, '-2 -2 -2', '2 2 2');
	setorigin(e, e.origin);
	e.scale = 1.1;
	if (by.classname == "enemy")
		Shot_Make(e, "Mine");
	e.movetype = MOVETYPE_TOSS;
	e.solid = SOLID_TRIGGER;
	e.velocity = [(to_x - e.origin_x) / 0.7, (to_y - e.origin_y) / 0.7, 300];
	e.pw_b = time + 1;
	e.pw_until = time + 11 + random() * 3;
}

// --- sweeping beam ---
void Laser_Think()
{
	if (time > self.pw_until || !Power_ByAlive())
	{
		remove(self);
		return;
	}
	self.nextthink = time + 0.08;
	float t = 1 - (self.pw_until - time) / 2.4;
	float a = (self.pw_a + self.pw_b * bound(0, (t - 0.22) / 0.78, 1)) * M_PI / 180, i;
	vector o = self.owner.origin + '0 0 10', d = [cos(a), sin(a), 0];
	traceline(o, o + d * 440, MOVE_NOMONSTERS, self.owner);
	vector end = trace_endpos;
	if (t < 0.22)
	{
		for (i = 0; i < 12; i++)
			particle(o + (end - o) * (i / 12), '0 0 0', 250, 2);
		return;
	}
	te_lightning2(self, o, end);
	particle(end, d * -3, 234, 8);
	Power_Line(o, end, 18, self.mi_damage, 40, 0, 0.4, FALSE);
}

// --- a burning trail behind a leap ---
void Blaze_Think()
{
	if (time > self.pw_until || !Power_ByAlive())
	{
		remove(self);
		return;
	}
	self.nextthink = time + 0.08;
	Patch_Leave(self.owner, self.owner.origin, self.mi_damage, 0, 3.5);
}

// --- lightning that walks ---
void Walk_Think()
{
	float i;
	vector p = Power_Floor(self.pw_from + self.pw_to * self.pw_a);
	if (!self.pw_hit)
	{
		// mark, then strike
		for (i = 0; i < 10; i++)
			particle(p + [cos(i * 0.63) * 38, sin(i * 0.63) * 38, 0], '0 0 2', 225, 4);
		self.pw_hit = 1;
		self.nextthink = time + 0.34;
		return;
	}
	self.pw_hit = 0;
	te_lightning1(self, p + '0 0 260', p);
	sound(self, CHAN_AUTO, "shambler/sboom.wav", 0.7, ATTN_NORM);
	setorigin(self, p);
	Power_Line(p + '0 0 10', p + '0 0 10', 44, self.mi_damage, 60, 0, 0.15, FALSE);
	self.pw_a += 1;
	vector q = self.pw_from + self.pw_to * self.pw_a;
	traceline(p + '0 0 20', [q_x, q_y, p_z + 20], MOVE_NOMONSTERS, self);
	if (self.pw_a >= self.pw_b || trace_fraction < 1)
	{
		remove(self);
		return;
	}
	self.nextthink = time + 0.06;
}

// --- volleys ---
void Volley_Think()
{
	if (self.pw_a <= 0 || !Power_ByAlive())
	{
		remove(self);
		return;
	}
	self.pw_a -= 1;
	entity by = self.owner, m;
	float i;
	vector at = by.enemy ? by.enemy.origin : self.pw_to;
	if (self.pw_side)
		at = self.pw_to;
	vector o = by.origin + '0 0 14';
	float yaw = vectoyaw(at - o);
	if (self.pw_b == PW_SIEGE)
	{
		self.nextthink = time + 0.35;
		yaw += crandom() * 7;
		vector d = [cos(yaw * M_PI / 180), sin(yaw * M_PI / 180), 0];
		m = Missile_Fire(by, o + d * 20, d * 330, "progs/missile.mdl", self.mi_damage);
		m.mi_splash = self.mi_damage;
		m.mi_radius = 95;
		sound(by, CHAN_WEAPON, "weapons/sgun1.wav", 1, ATTN_NORM);
		return;
	}
	self.nextthink = time + 0.45;
	sound(by, CHAN_WEAPON, "hknight/attack1.wav", 1, ATTN_NORM);
	for (i = -3; i <= 3; i++)
	{
		// every other fan is shifted, so you weave
		float a = (yaw + (i + ((self.pw_a & 1) ? 0.5 : 0)) * 13) * M_PI / 180;
		vector fd = [cos(a), sin(a), 0];
		m = Missile_Fire(by, o + fd * 18, fd * (self.pw_side ? 420 : 270), "progs/k_spike.mdl", self.mi_damage);
		m.effects = i ? EF_FULLBRIGHT : EF_DIMLIGHT;
		m.mi_fire = self.mi_fire;
		m.count = 234;
	}
}

// ---------------------------------------------------------------------------
// What a grenade or rocket with a twist does when it goes off (called from
// missiles.qc, self is the missile).
// ---------------------------------------------------------------------------
// TRUE = instead of its own explosion.
float Power_Burst(float mod)
{
	entity by = self.owner, m;
	vector o = self.origin - normalize(self.velocity) * 10 + '0 0 8';
	float i, dmg = self.mi_splash;
	if (by.classname != "player" && by.classname != "enemy")
		return FALSE;
	if (mod == PW_CLUSTER)
		for (i = 0; i < 6; i++)
		{
			float a = i * 1.047 + random() * 0.6;
			m = Grenade_Lob(by, o, o + [cos(a) * 120, sin(a) * 120, -20], dmg * 0.45, 90, 0.75 + random() * 0.5);
			m.velocity = [cos(a) * (120 + random() * 90), sin(a) * (120 + random() * 90), 180 + random() * 120];
			m.scale = 0.9;
			m.mi_fire = self.mi_fire;
			m.mi_cold = self.mi_cold;
			m.mi_pois = self.mi_pois;
		}
	if (mod == PW_PLAGUE)
		for (i = 0; i < 6; i++)
			Patch_Leave(by, o + (i ? [cos(i * 1.257) * 52, sin(i * 1.257) * 52, 0] : '0 0 0'), 0, max(5, self.mi_pois), 6);
	if (mod == PW_VORTEX)
	{
		Power_Vortex(by, o, dmg, 1.5);
		return TRUE;
	}
	if (mod == PW_BROOD && by.classname == "enemy")
	{
		vector s = Mon_FreeSpot(o, 24, by);
		if (s == '0 0 0')
			s = Mon_FreeSpot(o, 60, by);
		if (s != '0 0 0' && Named_Followers(by) < 5)
		{
			m = Mon_Create(Named_Follower(by.qdc_mon), s, 0, TRUE);
			Mon_Lesser(m);
			m.nm_boss = by;
			m.qdc_group = by.qdc_group;
			m.qdc_tint = Power_Tint(PW_BROOD);
			m.colormod = m.qdc_tint;
		}
		ParticleSplat(o);
		return TRUE;
	}
	if (mod == PW_BOUNCE && self.pw_a > 0)
	{
		m = Grenade_Lob(by, o, o + [crandom() * 130, crandom() * 130, 0], dmg * 0.85, self.mi_radius, 0.7);
		m.mi_mod = PW_BOUNCE;
		m.pw_a = self.pw_a - 1;
		entity oself = self;
		self = m;
		m.enemy = Leg_Nearest(o, 300);
		self = oself;
		if (m.enemy)
		{
			vector to = m.enemy.origin;
			m.velocity = [(to_x - o_x) / 0.6, (to_y - o_y) / 0.6, 260];
		}
	}
	return FALSE;
}

void ParticleSplat(vector o)
{
	particle(o, '0 0 4', 56, 60);
	sound(self, CHAN_AUTO, "blob/death1.wav", 1, ATTN_NORM);
}

// ---------------------------------------------------------------------------
// Letting go
// ---------------------------------------------------------------------------
float wave_count;
void Power_Cast(entity by, float p, vector at, float dmg)
{
	float i, mine = (by.classname == "player");
	vector org = by.origin + '0 0 12', dir = FlatDir(by.origin, at), to;
	entity m;
	float yaw = vectoyaw(dir), a;
	at = [at_x, at_y, min(at_z, org_z + 60)];

	switch (p)
	{
	case PW_TRIPLE:
		sound(by, CHAN_WEAPON, "weapons/grenade.wav", 1, ATTN_NORM);
		for (i = -1; i <= 1; i++)
		{
			to = at + [-dir_y, dir_x, 0] * i * 95 + dir * (i ? 0 : 20);
			Grenade_Lob(by, org, to, dmg * 1.9, 105, 1.4 + i * 0.12);
		}
		break;

	case PW_CLUSTER:
	case PW_PLAGUE:
	case PW_BROOD:
		sound(by, CHAN_WEAPON, "weapons/grenade.wav", 1, ATTN_NORM);
		for (i = 0; i < ((p == PW_BROOD) ? 2 : 1); i++)
		{
			m = Grenade_Lob(by, org, at + [crandom(), crandom(), 0] * (i ? 130 : 20), (p == PW_BROOD) ? 1 : dmg * 1.7, (p == PW_BROOD) ? 20 : 105, 1.25);
			m.mi_mod = p;
			m.scale = 2;
			if (p != PW_CLUSTER)
			{
				setmodel(m, "progs/zom_gib.mdl");
				setsize(m, '0 0 0', '0 0 0');
				m.colormod = '0.5 2 0.4';
			}
			m.mi_pois = (p == PW_PLAGUE) ? 6 : 0;
		}
		break;

	case PW_SPIRAL:
		m = Power_Thing(by, org, dmg * 0.6, Spiral_Think, 0.02);
		m.pw_a = random() * 6;
		m.pw_until = time + (mine ? 0.9 : 2.2);
		break;

	case PW_RING:
		sound(by, CHAN_WEAPON, "hknight/attack1.wav", 1, ATTN_NORM);
		a = random() * 360;
		if (!mine) a = yaw + ((random() < 0.5) ? 1 : -1) * (25 + random() * 40);     // the gap is near you
		for (i = 0; i < 24; i++)
		{
			float deg = i * 15;
			if (!mine && AngleDiff(deg, a) < 26)
				continue;
			to = [cos(deg * M_PI / 180), sin(deg * M_PI / 180), 0];
			m = Missile_Fire(by, org + to * 14, to * (mine ? 380 : 230), "progs/k_spike.mdl", dmg);
			m.effects = (i % 6) ? EF_FULLBRIGHT : EF_DIMLIGHT;
			m.count = 234;
			m.mi_fire = mine ? 6 : 0;
		}
		break;

	case PW_METEOR:
		sound(by, CHAN_WEAPON, "boss1/throw.wav", 1, ATTN_NORM);
		for (i = 0; i < 6; i++)
		{
			to = i ? at + [crandom() * 190, crandom() * 190, 0] : at;
			traceline(at + '0 0 20', to + '0 0 20', MOVE_NOMONSTERS, by);
			Power_Rock(by, trace_endpos - '0 0 20', dmg * 2, (mine ? 0.5 : 1.35) + i * 0.16);
		}
		break;

	case PW_SPIKES:
		for (i = -1; i <= 1; i++)
		{
			if (i && !mine && level_num < 3)
				continue;
			a = (yaw + i * 24) * M_PI / 180;
			Power_Spikes(by, [cos(a), sin(a), 0], dmg * 1.4, mine ? 8 : 12);
		}
		break;

	case PW_SKULLS:
		sound(by, CHAN_WEAPON, "hknight/attack1.wav", 1, ATTN_NORM);
		for (i = -1; i <= 1; i++)
		{
			a = (yaw + i * 45) * M_PI / 180;
			m = Missile_Fire(by, org + '0 0 6', [cos(a) * 190, sin(a) * 190, 0], "progs/lavaball.mdl", dmg * 0.9);
			m.scale = 0.45;
			m.effects = EF_DIMLIGHT;
			m.mi_home = 0.14;
			m.mi_fire = 4;
			m.count = 234;
			m.enemy = by.enemy;
			m.attack_finished = time + 3.6;
			m.think = Missile_Home;
			m.nextthink = time + 0.2;
		}
		break;

	case PW_FROST:
		sound(by, CHAN_WEAPON, "hknight/hit.wav", 1, ATTN_NORM);
		wave_count += 1;
		m = Power_Thing(by, by.origin + [0, 0, by.mins_z + 24], dmg, Wave_Think, 0.02);
		m.mi_cold = 8;
		m.pw_a = 20;
		m.pw_b = 300;
		m.pw_until = wave_count;
		break;

	case PW_WEB:
	{
		entity e;
		float n = 0;
		for (e = find(world, classname, "enemy"); e && n < 4; e = find(e, classname, "enemy"))
			if (e != by && e != boss && e.health > 0 && e.enemy && vlen(e.origin - by.origin) < 480)
			{
				m = Power_Thing(by, org, dmg * 0.8, Web_Think, 0.02);
				m.enemy = e;
				m.mi_kind = RES_STORM;
				m.pw_b = time + 0.7;
				m.pw_until = time + 3.6;
				n++;
			}
		if (n < 2)
			for (i = 0; i < 3; i++)
			{
				// Alone, it strings a triangle around you instead.
				m = Power_Thing(by, at + [cos(i * 2.09) * 130, sin(i * 2.09) * 130, 8], dmg * 0.8, Web_Think, 0.02);
				m.mi_kind = RES_STORM;
				m.pw_to = at + [cos(i * 2.09 + 2.09) * 130, sin(i * 2.09 + 2.09) * 130, 8];
				m.pw_a = 1;
				m.pw_b = time + 0.9;
				m.pw_until = time + 3.4;
			}
		sound(by, CHAN_WEAPON, "weapons/lstart.wav", 1, ATTN_NORM);
		break;
	}

	case PW_SAW:
		if (!mine && level_num > 2)
		{
			Power_Saw(by, normalize(dir + [-dir_y, dir_x, 0] * 0.35), dmg * 1.3, 300, 400);
			Power_Saw(by, normalize(dir - [-dir_y, dir_x, 0] * 0.35), dmg * 1.3, 300, 400);
		}
		else
			Power_Saw(by, dir, dmg * 1.4, mine ? 460 : 310, 420);
		break;

	case PW_VORTEX:
		Power_Vortex(by, at, dmg * (mine ? 2.5 : 2.6), mine ? 1.2 : 1.9);
		break;

	case PW_MINES:
		sound(by, CHAN_WEAPON, "weapons/grenade.wav", 1, ATTN_NORM);
		for (i = 0; i < 5; i++)
			Power_Mine(by, at + [crandom() * 200, crandom() * 200, 0], dmg * 1.9);
		break;

	case PW_LASER:
		sound(by, CHAN_WEAPON, "misc/power.wav", 1, ATTN_NORM);
		m = Power_Thing(by, org, dmg * 1.1, Laser_Think, 0.02);
		m.pw_b = (random() < 0.5) ? 100 : -100;
		m.pw_a = yaw - m.pw_b * 0.5;
		m.pw_until = time + 2.4;
		break;

	case PW_CHARGE:
		m = Power_Thing(by, org, 9, Blaze_Think, 0.05);
		m.pw_until = time + 0.9;
		sound(by, CHAN_VOICE, "demon/djump.wav", 1, ATTN_NORM);
		break;

	case PW_POD:
		sound(by, CHAN_WEAPON, "shalrath/attack2.wav", 1, ATTN_NORM);
		for (i = -1; i <= 1; i += 2)
		{
			a = (yaw + i * 35) * M_PI / 180;
			m = Missile_Fire(by, org + '0 0 10', [cos(a) * 215, sin(a) * 215, 0], "progs/v_spike.mdl", dmg);
			m.mi_splash = dmg * 1.5;
			m.mi_radius = 85;
			m.mi_home = 0.24;
			m.scale = 0.7;
			if (by.classname == "enemy")
				Shot_Make(m, "Spiked pod");
			m.enemy = by.enemy;
			m.attack_finished = time + 4.5;
			m.think = Missile_Home;
			m.nextthink = time + 0.2;
			m.avelocity = '300 300 300';
			m.effects = EF_DIMLIGHT | EF_RED;
		}
		break;

	case PW_THUNDER:
		m = Power_Thing(by, org + dir * 40, dmg * 1.5, Walk_Think, 0.05);
		m.mi_kind = RES_STORM;
		m.pw_to = dir * 58;
		m.pw_b = 8;
		break;

	case PW_FAN:
	case PW_SIEGE:
		m = Power_Thing(by, org, (p == PW_SIEGE) ? dmg * 1.6 : dmg * 0.9, Volley_Think, 0.02);
		m.pw_a = mine ? 2 : 3;
		m.pw_b = p;
		m.pw_to = at;
		m.mi_fire = mine ? 8 : 0;
		break;
	}
}

// What a hero's weapon gives. Called with every heavy attack.
void Power_Heavy(entity p, float pw, vector dir)
{
	float k = 0.5;
	if (pw == PW_RING || pw == PW_SPIRAL) k = 0.35;
	if (pw == PW_SAW || pw == PW_VORTEX) k = 0.65;
	if (pw == PW_THUNDER) k = 0.7;
	entity t = p.qdc_hover ? edict_num(p.qdc_hover) : world;
	vector at = t ? t.origin : p.cursor_trace_endpos;
	if (FlatDist(at, p.origin) > 380 || at == '0 0 0')
		at = p.origin + dir * 260;
	Power_Cast(p, pw, at, p.st_dmg * k);
}

// ---------------------------------------------------------------------------
// Giving one to a monster
// ---------------------------------------------------------------------------
void Mut_Make(entity e, float p)
{
	if (!p)
		return;
	e.qdc_mutant = p;
	e.netname = strcat(Power_Prefix(p), " ", e.netname);
	if (e.qdc_elite < 2)
	{
		e.qdc_tint = Power_Tint(p);
		e.colormod = e.qdc_tint;
		if (!e.qdc_lesser)
		{
			e.health = e.health * 1.25;
			e.max_health = e.health;
			e.scale = max(e.scale, 1.12);
		}
	}
	else
		e.nm_title = strcat(e.nm_title, ", ", Power_Prefix(p));
	e.mut_next = time + 1 + random() * 1.5;
}

// TRUE if it started winding up. Called from Mon_TryAttack.
float Mut_Try(float d)
{
	if (!self.qdc_mutant || time < self.mut_next || d > Mon_Sight(self.enemy))
		return FALSE;
	if (self.qdc_mutant == PW_VORTEX && time < vortex_next)
		return FALSE;
	if (self.nm_mount && self.qdc_mutant == PW_CHARGE)
		return FALSE;
	// Not every one of a pack at once.
	entity e;
	float n = 0;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e != self && e.m_state == MS_ATTACK && e.m_attack == 4 && e.enemy == self.enemy)
			n++;
	if (n >= (self.qdc_elite ? 3 : 2))
	{
		self.mut_next = time + 0.5;
		return FALSE;
	}
	self.mut_next = time + (self.qdc_lesser ? 9 : 5.5) * (0.8 + random() * 0.5) * (self.qdc_elite ? 0.75 : 1);
	vector f = '0 9 0';
	switch (self.qdc_mon)
	{
	case MON_KNIGHT: f = '42 11 0'; break;
	case MON_GRUNT: f = '81 9 0'; break;
	case MON_ENFORCER: f = '31 10 0'; break;
	case MON_DOG: f = '0 8 0'; break;
	case MON_ZOMBIE: f = '52 13 0'; break;
	case MON_OGRE: f = '61 6 0'; break;
	case MON_SCRAG: f = '29 13 0'; break;
	case MON_FIEND: f = '54 15 0'; break;
	case MON_SPAWN: f = '50 6 0'; break;
	case MON_VORE: f = '0 11 0'; break;
	case MON_SHAMBLER: f = '65 12 0'; break;
	case MON_HELLKNIGHT: f = '79 14 0'; break;
	}
	Mon_StartAttack(4, f_x, f_y, 1.1 / f_y);
	sound(self, CHAN_WEAPON, "weapons/lstart.wav", 0.8, ATTN_NORM);
	return TRUE;
}

// Each frame of the wind-up. A glow gathers, then it lets go.
void Mut_Frame(float f)
{
	float go = floor(self.fn_att * 0.62), i;
	if (f < go)
	{
		Mon_Face();
		float col = Power_Glow(self.qdc_mutant);
		for (i = 0; i < 4; i++)
		{
			vector r = randomvec() * 44;
			particle(self.origin + '0 0 16' + r, r * -0.14, col, 5);
		}
		self.colormod = self.qdc_tint * (1 + f * 0.22);
		self.effects = self.effects | EF_DIMLIGHT;
		self.m_aim = self.enemy.origin;
		return;
	}
	if (f > go)
		return;
	self.colormod = self.qdc_tint;
	if (!self.qdc_elite)
		self.effects = self.effects - (self.effects & EF_DIMLIGHT);
	float dmg = Mon_Dmg(13) * (1 + level_deep * 0.08);
	if (self.qdc_mutant == PW_CHARGE)
	{
		Power_Cast(self, PW_CHARGE, self.m_aim, dmg);
		Mon_Leap(430, 150);
		return;
	}
	Power_Cast(self, self.qdc_mutant, self.m_aim, dmg);
}

// ---------------------------------------------------------------------------
// Monsters riding monsters
// ---------------------------------------------------------------------------
float Seat_Height(float t)          // above the mount's own origin
{
	switch (t)
	{
	case MON_DOG: return 22;
	case MON_SPAWN: return 26;
	case MON_FIEND: return 26;
	case MON_OGRE: return 40;
	case MON_VORE: return 38;
	case MON_SHAMBLER:
	case MON_BLOODMANE: return 60;
	case MON_YETI: return 48;
	case MON_SCRAG: return 30;
	}
	return 34;
}

void Mount_Up(entity rider, entity mount)
{
	rider.nm_mount = mount;
	rider.qdc_riding = TRUE;
	rider.owner = mount;            // so they don't bump into each other
	rider.movetype = MOVETYPE_NONE;
	rider.scale = rider.scale * 0.9;
	setsize(rider, '-16 -16 -20', '16 16 34');
	rider.m_flinch = 0;
	setorigin(rider, mount.origin + [0, 0, Seat_Height(mount.qdc_mon) * mount.scale]);
	rider.nm_title = strcat("Riding a", (mount.qdc_mon == MON_OGRE) ? "n " : " ", Mon_Name(mount.qdc_mon));
	mount.nm_rider = rider;
}

void Mount_Off(entity rider)
{
	entity mount = rider.nm_mount;
	rider.nm_mount = world;
	rider.qdc_riding = FALSE;
	rider.owner = world;
	rider.nm_title = "";
	if (rider.health <= 0 || rider.classname != "enemy")
		return;
	rider.movetype = MOVETYPE_STEP;
	Mon_Size(rider);
	setorigin(rider, rider.origin + '0 0 4');
	rider.flags = rider.flags - (rider.flags & FL_ONGROUND);
	rider.velocity = [crandom() * 90, crandom() * 90, 190];
	if (!rider.enemy && mount.enemy)
		Mon_Alert(rider, mount.enemy, FALSE);
}

// Every server frame: riders stay in the saddle.
void Riders_Frame()
{
	entity e, m;
	for (e = findfloat(world, qdc_riding, TRUE); e; e = findfloat(e, qdc_riding, TRUE))
	{
		m = e.nm_mount;
		if (m.classname != "enemy" || m.health <= 0 || e.health <= 0 || e.classname != "enemy")
		{
			Mount_Off(e);
			continue;
		}
		makevectors([0, m.angles_y, 0]);
		setorigin(e, m.origin - v_forward * 4 + [0, 0, Seat_Height(m.qdc_mon) * m.scale]);
		if (e.enemy && !m.enemy) Mon_Alert(m, e.enemy, FALSE);
		if (m.enemy && !e.enemy) Mon_Alert(e, m.enemy, FALSE);
	}
}
