// traps.qc
// Environmental traps. They hurt everything, enemies included, so luring a
// crowd across a trap is a real tactic. Those that work by the clock sleep
// until a hero is near.
//
// Nearly all of them wait for somebody, and show very little until then: a few
// holes in the floor, a flagstone a shade too high, dust from above.
//
//   qdc_trap_spikes  little holes in the floor. Tread there and it clicks, and
//                    half a second later spikes shoot up, hurting and launching
//                    anything standing on it. Be in the air and you're safe.
//   qdc_trap_blade   a blade spinning low over the floor. Jump over it or
//                    time your way past. Some lie in their slot until you come.
//   qdc_trap_spit    a face in the wall that spits fireballs when somebody
//                    crosses its line of sight or treads on its floor plate,
//                    or a slot in the wall that shoots bolts, always by plate.
//   qdc_trap_crush   two spiked slabs hidden in the walls of a passage. The
//                    plate between them is what sets them off: keep moving,
//                    or jump over it.
//   qdc_trap_vents   a row of grates that breathe fire one after the other.
//   qdc_trap_fence   lightning between two coils, on and off.
//   qdc_trap_snap    a mouth in the floor. Going near is enough.
//   qdc_trap_lash    a tentacle that comes up out of a pit at whoever passes.
//   qdc_trap_fall    a bad piece of roof. Dust trickles; then it all comes down.
//   qdc_trap_roll    a plate, and a boulder bigger than you at the end of the hall.
//   qdc_trap_gas     a plate, and a green cloud that stays.
//   qdc_trap_grave   old bones on the floor. Their friends are under it.
//
// src/ssqc/generate.qc decides where they go.

var float autocvar_qdc_spike_damage = 28;
var float autocvar_qdc_blade_damage = 22;
var float autocvar_qdc_fireball_damage = 22;
var float autocvar_qdc_crush_damage = 62;
var float autocvar_qdc_flame_damage = 12;
var float autocvar_qdc_fence_damage = 24;
var float autocvar_qdc_snap_damage = 42;
var float autocvar_qdc_lash_damage = 26;
var float autocvar_qdc_dart_damage = 13;
var float autocvar_qdc_fall_damage = 40;
var float autocvar_qdc_roll_damage = 58;
var float autocvar_qdc_gas_damage = 3;

.float wait;                 // seconds between volleys
.float trap_bolts;           // a slot with bolts in it, not a face

// ---------------------------------------------------------------------------
// Spike floor
// ---------------------------------------------------------------------------

void Trap_Puff(string what, vector org, float n)
{
	pointparticles(particleeffectnum(what), org, '0 0 0', n);
}

// The hero whose foot is on this piece of floor. half: how far it reaches each way.
entity Trap_Foot(vector org, vector half)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && (p.flags & FL_ONGROUND) && fabs(p.origin_x - org_x) < half_x && fabs(p.origin_y - org_y) < half_y
			&& fabs(p.origin_z + p.mins_z - org_z) < 16)
			return p;
	return world;
}

#define SPIKES_REST 0
#define SPIKES_WARN 1
#define SPIKES_UP 2

.entity spike_chain;     // the visible spikes belonging to a trap
.float spike_rise;       // 0 = hidden under the floor, 1 = fully out

void Spikes_Move(float rise)
{
	entity s;
	for (s = self.spike_chain; s; s = s.spike_chain)
		setorigin(s, [s.origin_x, s.origin_y, self.origin_z - 40 + rise * 52]);
}

void Spikes_Hit()
{
	vector half = self.qdc_size * 0.5;
	entity e = findradius(self.origin, vlen(half) + 24);
	while (e)
	{
		if (e.takedamage && e.health > 0 && time > e.trap_hurt_time
			&& fabs(e.origin_x - self.origin_x) < half_x + 12
			&& fabs(e.origin_y - self.origin_y) < half_y + 12
			&& (e.flags & FL_ONGROUND)
			&& e.origin_z + e.mins_z < self.origin_z + 16)
		{
			e.trap_hurt_time = time + 0.6;
			e.velocity_z = 0;
			T_Damage(e, self, autocvar_qdc_spike_damage, '0 0 1', 380, 0.05, FALSE);
			e.velocity = e.velocity + [crandom() * 80, crandom() * 80, 0];
		}
		e = e.chain;
	}
}

void Spikes_Think()
{
	self.nextthink = time + 0.05;

	if (self.trap_state == SPIKES_REST)
	{
		if (self.spike_rise > 0)
		{
			self.spike_rise = max(0, self.spike_rise - 0.15);
			Spikes_Move(self.spike_rise);
		}
		if (time >= self.attack_finished && Trap_Foot(self.origin, self.qdc_size * 0.5))
		{
			self.trap_state = SPIKES_WARN;
			self.attack_finished = time + 0.5;
			sound(self, CHAN_VOICE, "qdc/tread.ogg", 1, ATTN_NORM);
		}
		return;
	}

	if (self.trap_state == SPIKES_WARN)
	{
		// Dust puffs out of the holes: your cue to move or jump.
		particle(self.origin + [crandom() * self.qdc_size_x * 0.5, crandom() * self.qdc_size_y * 0.5, 2], '0 0 2', 8, 6);
		self.spike_rise = 0.12 + 0.05 * sin(time * 60);
		Spikes_Move(self.spike_rise);
		if (time >= self.attack_finished)
		{
			self.trap_state = SPIKES_UP;
			self.attack_finished = time + 0.7;
			sound(self, CHAN_WEAPON, "weapons/ax1.wav", 1, ATTN_NORM);
			sound(self, CHAN_VOICE, "weapons/tink1.wav", 1, ATTN_NORM);
			self.spike_rise = 1;
			Spikes_Move(1);
			Spikes_Hit();
		}
		return;
	}

	// Up: anything that lands on it while it's up gets hurt too.
	Spikes_Hit();
	if (time >= self.attack_finished)
	{
		self.trap_state = SPIKES_REST;
		self.attack_finished = time + 1.1;
	}
}

// Map entity. Keys: qdc_size "width depth" of the holes (default 128 128).
void qdc_trap_spikes()
{
	if (!self.qdc_size_x)
		self.qdc_size = '128 128 0';
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.classname = "trap_spikes";

	// A grid of spikes, one every 32 units.
	float x, y;
	entity last = self;
	for (x = -self.qdc_size_x / 2 + 16; x < self.qdc_size_x / 2; x += 32)
		for (y = -self.qdc_size_y / 2 + 16; y < self.qdc_size_y / 2; y += 32)
		{
			entity s = spawn();
			s.classname = "spike";
			setmodel(s, "progs/spike.mdl");
			s.angles = '90 0 0';     // point straight up (models use + pitch for up)
			s.scale = 4;
			s.colormod = '1.8 1.7 1.6';
			setorigin(s, self.origin + [x + crandom() * 4, y + crandom() * 4, -40]);
			last.spike_chain = s;
			last = s;
		}

	self.attack_finished = time + 1 + random() * 2;
	self.think = Spikes_Think;
	self.nextthink = time + 0.1;
}

// ---------------------------------------------------------------------------
// Spinning blade
// ---------------------------------------------------------------------------

// Smallest difference between two angles, in degrees (0..180).
float AngleDiff(float a, float b)
{
	float d = anglemod(a - b);
	if (d > 180)
		d = 360 - d;
	return d;
}

.float trap_z;              // where it stands when it is out
#define BLADE_DOWN 34
#define BLADE_ARM 100       // from the hub to the tips
#define BLADE_WARN 0.9      // from the tread to the first turn
#define BLADE_OUT 3.2       // how long it turns
#define BLADE_REST 7        // how long it lies still afterwards

// It lies in its slot until somebody treads near. A ring lights up on the floor, it
// rises, turns a few times and goes down again, and then it is safe to cross for a
// while. It cuts monsters far worse than heroes, so it can be put to use.
// trap_state: 1 hidden, 2 coming up, 3 out, 4 going down
float Blade_Hidden()
{
	switch (self.trap_state)
	{
	case 1:
		if (time < self.attack_finished || !Player_Near(self.origin, 118))
			return TRUE;
		self.trap_state = 2;
		self.effects = 0;
		self.count = BLADE_DOWN;
		sound(self, CHAN_VOICE, "qdc/tread.ogg", 1, ATTN_NORM);
		Mark(MARK_BLADE, [self.origin_x, self.origin_y, self.trap_z + 2], BLADE_ARM + 14, BLADE_WARN + BLADE_OUT);
		break;
	case 2:
		self.count -= BLADE_DOWN / BLADE_WARN * 0.05;
		particle(self.origin + [crandom() * 60, crandom() * 60, self.count + 3], '0 0 2', 12, 10);
		self.avelocity = [0, self.speed * 0.5 * (1 - self.count / BLADE_DOWN), 0];
		if (self.count <= 0)
		{
			self.count = 0;
			self.trap_state = 3;
			self.avelocity = [0, self.speed, 0];
			self.attack_finished = time + BLADE_OUT;
			sound(self, CHAN_WEAPON, "ogre/ogsawatk1.wav", 0.8, ATTN_NORM);
		}
		break;
	case 3:
		if (time > self.attack_finished)
			self.trap_state = 4;
		break;
	case 4:
		self.count += 2;
		if (self.count >= BLADE_DOWN)
		{
			self.trap_state = 1;
			self.effects = EF_NODRAW;
			self.avelocity = '0 0 0';
			self.attack_finished = time + BLADE_REST;
		}
	}
	setorigin(self, [self.origin_x, self.origin_y, self.trap_z - self.count]);
	return self.trap_state != 3;
}

void Blade_Think()
{
	self.nextthink = time + 0.05;
	if (Blade_Hidden())
		return;

	// Sparks off the tips as they scrape round, so you notice it moving
	if (random() < 0.5)
	{
		makevectors([0, self.angles_y, 0]);
		vector tip = self.origin + v_forward * (random() < 0.5 ? BLADE_ARM : -BLADE_ARM) + '0 0 6';
		particle(tip, '0 0 30', 234, 3);
	}
	entity e = findradius(self.origin, BLADE_ARM + 24), nx;
	while (e)
	{
		nx = e.chain;
		if (e.takedamage && e.health > 0 && time > e.trap_hurt_time
			&& e.origin_z + e.mins_z < self.origin_z + 24      // jump and it passes under you
			&& e.origin_z + e.maxs_z > self.origin_z)
		{
			float d = FlatDist(e.origin, self.origin);
			if (d < BLADE_ARM + 16)
			{
				float a = vectoyaw(e.origin - self.origin);
				// Tolerance: the body's width at this distance, plus how far
				// the blade turns per check.
				float tol = 57.3 * 22 / max(d, 22) + 14;
				if (AngleDiff(a, self.angles_y) < tol || AngleDiff(a, self.angles_y + 180) < tol)
				{
					e.trap_hurt_time = time + 0.5;
					// Knocked along the direction the blade is sweeping.
					vector sweep = FlatDir('0 0 0', [-sin(a * (M_PI / 180)), cos(a * (M_PI / 180)), 0]);
					T_Damage(e, self, autocvar_qdc_blade_damage * ((e.classname == "player") ? 1 : 4), sweep, 300, 0.05, TRUE);
					sound(self, CHAN_WEAPON, "player/axhit2.wav", 1, ATTN_NORM);
				}
			}
		}
		e = nx;
	}
}

// Map entity (a brush model, built around the map's origin). Keys:
//   origin   where the blade's hub sits on the floor
//   speed    degrees per second (default 220)
void qdc_trap_blade()
{
	self.classname = "trap_blade";
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NOCLIP;
	setmodel(self, self.model);
	if (!self.speed)
		self.speed = 220;
	self.colormod = '1.7 1.5 1.35';
	self.trap_z = self.origin_z;
	self.trap_state = 1;
	self.effects = EF_NODRAW;
	setorigin(self, self.origin - [0, 0, BLADE_DOWN]);
	self.think = Blade_Think;
	self.nextthink = time + 0.5;
}

// ---------------------------------------------------------------------------
// Things the newer traps share
// ---------------------------------------------------------------------------
#define TRAP_WAKE 850

void Light_Update(entity e);
.entity trap_plate;

float Trap_Asleep()
{
	return !Player_Near(self.origin, TRAP_WAKE);
}

// Hurt one thing, at most every `again` seconds.
void Trap_Hurt(entity e, float dmg, vector dir, float knock, float again, float fire)
{
	if (!e.takedamage || e.health <= 0 || time < e.trap_hurt_time || e.qdc_solidprop)
		return;
	e.trap_hurt_time = time + again;
	Hit_Elements(fire, 0, 0, FALSE);
	hit_kind = self.mi_kind;
	T_Damage(e, self, dmg, dir, knock, 0.05, knock > 200);
	Hit_Clear();
}

entity Trap_Model(string mdl, vector org, float yaw)
{
	entity e = spawn();
	e.classname = "trappart";
	setmodel(e, mdl);
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NONE;
	e.angles = [0, yaw, 0];
	e.pvsflags = PVSF_IGNOREPVS;
	setorigin(e, org);
	Light_Update(e);
	return e;
}

// ---------------------------------------------------------------------------
// Floor plates. A hero's foot sets off everything whose trap_plate this is.
// ---------------------------------------------------------------------------
.void() plate_go;
.float delay;                // the second of a pair fires a little later

void Plate_Think()
{
	Think_In(0.05);
	entity p, hit = world;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && (p.flags & FL_ONGROUND) && fabs(p.origin_x - self.origin_x) < 36 && fabs(p.origin_y - self.origin_y) < 36 && fabs(p.origin_z + p.mins_z - self.origin_z) < 18)
			hit = p;
	if (!hit)
	{
		if (self.frame && time > self.attack_finished)
			self.frame = 0;
		if (!Player_Near(self.origin, 500))
			Think_In(0.3);
		return;
	}
	if (self.frame)
		return;
	self.frame = 1;
	self.attack_finished = time + 1;
	sound(self, CHAN_VOICE, "qdc/tread.ogg", 1, ATTN_NORM);
	entity e, oself = self;
	for (e = findentity(world, trap_plate, oself); e; e = findentity(e, trap_plate, oself))
	{
		self = e;
		if (e.plate_go)
			e.plate_go();
	}
	self = oself;
}

entity Plate_Make(vector org)
{
	// A flagstone that stands a finger's breadth too high: its frame is in the floor
	entity e = Trap_Model("progs/qdc_plate.mdl", org - '0 0 3.6', 0);
	e.alpha = 0.6;                       // it takes on the colour of the floor
	e.colormod = '1.2 1.05 0.9';
	e.think = Plate_Think;
	e.nextthink = time + 0.5;
	return e;
}

// ---------------------------------------------------------------------------
// Fireballs from the wall
// ---------------------------------------------------------------------------
void Fireball_Fly()
{
	Think_In(0.05);
	particle(self.origin, self.velocity * -0.02 + randomvec() * 2, 234, 7);
	self.angles += '20 35 0';
	if (time > self.attack_finished)
		remove(self);
}

// Five bolts at once out of a slot, fanned out
void Spit_Bolts()
{
	float i;
	makevectors([0, self.angles_y, 0]);
	vector f = v_forward, r = v_right;
	for (i = -2; i <= 2; i++)
	{
		entity m = Missile_Fire(self, self.origin + f * 14 + r * i * 6 + '0 0 28', f * 520 + r * (i * 34 + crandom() * 12), "progs/qdc_slug.mdl", autocvar_qdc_dart_damage);
		Missile_Iron(m);
		m.mi_pois = (level_num == 3) ? 3 : 0;
	}
	sound(self, CHAN_WEAPON, "qdc/crossbow.ogg", 1, ATTN_NORM);
}

void Spit_Fire()
{
	if (self.trap_bolts)
	{
		Spit_Bolts();
		return;
	}
	makevectors([0, self.angles_y, 0]);
	vector org = self.origin + v_forward * 24 + '0 0 38';
	entity m = Missile_Fire(self, org, v_forward * 330 + v_right * crandom() * 14, "progs/lavaball.mdl", autocvar_qdc_fireball_damage);
	m.scale = 1.1;
	m.colormod = '2 1.3 0.7';
	m.effects = EF_FULLBRIGHT | EF_DIMLIGHT;
	m.mi_fire = 5;
	m.mi_knock = 160;
	m.count = 234;
	m.noise = "weapons/r_exp3.wav";
	m.think = Fireball_Fly;
	m.nextthink = time + 0.05;
	m.attack_finished = time + 6;
	sound(self, CHAN_WEAPON, "boss1/throw.wav", 0.9, ATTN_NORM);
	particle(org, v_forward * 6, 234, 30);
}

// Is a hero in front of it, or about to be?
float Spit_Sees()
{
	entity p;
	makevectors([0, self.angles_y, 0]);
	vector f = v_forward, r = v_right;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		vector d = p.origin - self.origin;
		if (p.health <= 0 || d * f < 30 || d * f > 760 || fabs((d + p.velocity * 0.3) * r) > 44 || d_z > 90 || d_z < -40)
			continue;
		traceline(self.origin + f * 20 + '0 0 38', p.origin, MOVE_NOMONSTERS, self);
		if (trace_fraction == 1)
			return TRUE;
	}
	return FALSE;
}

void Spit_Think()
{
	// trap_state: 0 watching, 1 glowing, 2 and up shots left + 1
	if (self.trap_state == 0)
	{
		if (!Spit_Sees())
		{
			Think_In(Trap_Asleep() ? 0.5 : 0.1);
			return;
		}
		self.trap_state = 1;
		self.count = 6;
	}
	if (self.trap_state == 1)
	{
		// It clears its throat first.
		makevectors([0, self.angles_y, 0]);
		if (!self.trap_bolts)
			particle(self.origin + v_forward * 16 + '0 0 38', v_forward * 2 + '0 0 1', 234, 8);
		self.count -= 1;
		Think_In(0.07);
		if (self.count <= 0)
			self.trap_state = 1 + self.qdc_kind;
		return;
	}
	Spit_Fire();
	self.trap_state -= 1;
	if (self.trap_state > 1)
	{
		Think_In(0.32);
		return;
	}
	self.trap_state = 0;
	Think_In(self.trap_plate ? 0.5 : self.wait);
	if (self.trap_plate)
	{
		self.think = SUB_Null;           // until somebody treads on the plate again
		self.pain_finished = time + 0.8;
	}
}

void Spit_Go()
{
	if (self.think == Spit_Think || time < self.pain_finished)
		return;
	self.trap_state = 1;
	self.count = 4;
	self.think = Spit_Think;
	Think_In(0.05 + self.delay);
}

// Keys: qdc_kind = shots in a row, wait = seconds between, trap_plate, trap_bolts
void qdc_trap_spit()
{
	self.classname = "trap_spit";
	setmodel(self, self.trap_bolts ? "progs/qdc_slit.mdl" : strcat("progs/qdc_spit", ftos(Place_Cave(level_num) ? 2 : bound(1, level_num, 4)), ".mdl"));
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.pvsflags = PVSF_IGNOREPVS;
	setorigin(self, self.origin);
	Light_Update(self);
	self.plate_go = Spit_Go;
	if (!self.trap_plate)
	{
		self.think = Spit_Think;
		Think_In(1 + random() * 3);
	}
}

// ---------------------------------------------------------------------------
// Crushing walls
// ---------------------------------------------------------------------------
#define CRUSH_OUT 78         // the slab's face, from the middle, when hidden
#define CRUSH_IN 7
#define CRUSH_TIME 0.17

.entity crush_a;
.entity crush_b;
.vector crush_dir;           // across the passage

void Crush_Set(float d)
{
	setorigin(self.crush_a, self.origin - self.crush_dir * d);
	setorigin(self.crush_b, self.origin + self.crush_dir * d);
	// Walls near the camera are cut away, and the slabs would give themselves up.
	self.crush_a.effects = self.crush_b.effects = (d >= CRUSH_OUT) ? EF_NODRAW : 0;
}

void Crush_Hit(float dmg)
{
	vector along = [fabs(self.crush_dir_y), fabs(self.crush_dir_x), 0];
	entity e, nx;
	for (e = findradius(self.origin, 120); e; e = nx)
	{
		nx = e.chain;
		if (!e.takedamage || e.health <= 0 || e == self)
			continue;
		vector d = e.origin - self.origin;
		float a = d * along;
		if (fabs(a) > 60 || fabs(d * self.crush_dir) > 74 || d_z > 110)
			continue;
		if (a < 0)
			along = along * -1;
		Trap_Hurt(e, (e.classname == "player") ? dmg : dmg * 5, along, 330, 1.2, 0);
		// Whatever is left of it is squeezed out.
		if (e.health > 0)
			e.velocity = along * 340 + '0 0 60';
		if (a < 0)
			along = along * -1;
	}
}

void Crush_Think()
{
	if (self.trap_state == 1)
	{
		// Rumbling: this is when to jump clear.
		Crush_Set(CRUSH_OUT - 3 + crandom() * 2);
		particle(self.origin + self.crush_dir * (random() < 0.5 ? 60 : -60) + [crandom() * 40, crandom() * 40, 60 + random() * 40], '0 0 -3', 12, 12);
		Think_In(0.05);
		if (time < self.attack_finished)
			return;
		self.trap_state = 2;
		self.count = 0;
		sound(self, CHAN_WEAPON, "doors/stndr1.wav", 1, ATTN_NORM);
	}
	if (self.trap_state == 2)
	{
		self.count += 0.05 / CRUSH_TIME;
		Crush_Set(CRUSH_OUT + (CRUSH_IN - CRUSH_OUT) * min(1, self.count * self.count));
		if (self.count > 0.6)
			Crush_Hit(autocvar_qdc_crush_damage);
		Think_In(0.05);
		if (self.count < 1)
			return;
		Crush_Set(CRUSH_IN);
		self.trap_state = 3;
		self.attack_finished = time + 0.9;
		sound(self, CHAN_VOICE, "weapons/r_exp3.wav", 1, ATTN_NORM);
		particle(self.origin + '0 0 40', '0 0 1', 12, 120);
		entity p;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (vlen(p.origin - self.origin) < 420)
			{
				p.qdc_hitcount += 1;
				p.qdc_hitpow = 0.6;
			}
		return;
	}
	if (self.trap_state == 3)
	{
		Crush_Hit(autocvar_qdc_crush_damage * 0.5);
		Think_In(0.05);
		if (time > self.attack_finished)
		{
			self.trap_state = 4;
			self.count = CRUSH_IN;
			sound(self, CHAN_WEAPON, "doors/stndr1.wav", 0.7, ATTN_NORM);
		}
		return;
	}
	// Slowly back into the walls
	self.count += 2.6;
	Crush_Set(min(self.count, CRUSH_OUT));
	Think_In(0.05);
	if (self.count >= CRUSH_OUT)
	{
		self.trap_state = 0;
		self.think = SUB_Null;
	}
}

void Crush_Go()
{
	if (self.trap_state)
		return;
	self.trap_state = 1;
	self.attack_finished = time + 0.8;
	self.think = Crush_Think;
	Think_In(0.05);
	sound(self, CHAN_VOICE, "qdc/rubble.ogg", 1, ATTN_NORM);
}

// self.angles_y: 0 when the slabs close along x, 90 along y.
void qdc_trap_crush()
{
	self.classname = "trap_crush";
	self.solid = SOLID_NOT;
	self.crush_dir = (self.angles_y) ? '0 1 0' : '1 0 0';
	self.crush_a = Trap_Model("progs/qdc_press.mdl", self.origin, self.angles_y);
	self.crush_b = Trap_Model("progs/qdc_press.mdl", self.origin, self.angles_y + 180);
	self.angles = '0 0 0';
	Crush_Set(CRUSH_OUT);
	self.trap_plate = Plate_Make(self.origin);
	self.plate_go = Crush_Go;
}

// ---------------------------------------------------------------------------
// Fire from the floor
// ---------------------------------------------------------------------------
#define VENT_N 4
#define VENT_GAP 62

.entity vent_part[VENT_N];
.float vent_n;
.vector trap_along;

void Vents_Think()
{
	// Cold until somebody treads on one. Then one grate after the other, from
	// the far end towards them, each lit for a second.
	Think_In(0.1);
	float i, period = 1.4 + self.vent_n * 0.55, cold = (level_num == PLACE_COLD || level_num == PLACE_LARDER);
	if (!self.trap_state)
	{
		if (time < self.attack_finished)
			return;
		vector half = '44 44 0' + self.trap_along * (self.vent_n - 1) * VENT_GAP * 0.5;
		entity p = Trap_Foot(self.origin, half);
		if (!p)
		{
			if (Trap_Asleep())
				Think_In(0.5);
			return;
		}
		self.trap_state = ((p.origin - self.origin) * self.trap_along > 0) ? 1 : 2;
		self.count = -0.4;
		sound(self, CHAN_WEAPON, "qdc/hiss.ogg", 0.8, ATTN_NORM);
	}
	self.count += 0.1;
	float t = self.count;
	if (t > period)
	{
		self.trap_state = 0;
		self.attack_finished = time + 0.8;
		return;
	}
	for (i = 0; i < self.vent_n; i++)
	{
		entity v = self.vent_part[(self.trap_state == 1) ? i : self.vent_n - 1 - i];
		float on = t - i * 0.55;
		if (on > -0.4 && on < 0)
		{
			particle(v.origin + '0 0 4', '0 0 3', cold ? 44 : 234, 6);       // it hisses first
			continue;
		}
		if (on < 0 || on > 1.0)
			continue;
		if (cold)
		{
			// The mountain breathes out
			if (on < 0.1)
				sound(v, CHAN_VOICE, "qdc/hiss.ogg", 0.7, ATTN_NORM);
			particle(v.origin + '0 0 6', '0 0 22', 44, 50);
			particle(v.origin + '0 0 30', '0 0 26', 254, 26);
			entity a, b;
			for (a = findradius(v.origin + '0 0 30', 80); a; a = b)
			{
				b = a.chain;
				if (fabs(a.origin_x - v.origin_x) < 40 && fabs(a.origin_y - v.origin_y) < 40 && a.origin_z + a.mins_z < v.origin_z + 70 && a.takedamage && a.health > 0 && !a.qdc_solidprop && time > a.trap_hurt_time)
				{
					a.trap_hurt_time = time + 0.5;
					Hit_Elements(0, 1, 0, TRUE);
					T_Damage(a, self, autocvar_qdc_flame_damage * 1.3, '0 0 1', 40, 0, FALSE);
					Hit_Clear();
				}
			}
			continue;
		}
		if (on < 0.1)
			sound(v, CHAN_VOICE, "weapons/rocket1i.wav", 0.7, ATTN_NORM);
		particle(v.origin + '0 0 6', '0 0 26', 234, 40);
		particle(v.origin + '0 0 30', '0 0 30', 110, 24);
		entity f = spawn();
		setmodel(f, "progs/flame2.mdl");
		f.effects = EF_FULLBRIGHT | EF_DIMLIGHT;
		f.scale = 1.4 + random() * 0.7;
		f.movetype = MOVETYPE_NOCLIP;
		f.velocity = [crandom() * 30, crandom() * 30, 190];
		f.pvsflags = PVSF_IGNOREPVS;
		setorigin(f, v.origin + '0 0 8');
		f.think = SUB_Remove;
		f.nextthink = time + 0.32;
		entity e, nx;
		for (e = findradius(v.origin + '0 0 30', 80); e; e = nx)
		{
			nx = e.chain;
			if (fabs(e.origin_x - v.origin_x) < 40 && fabs(e.origin_y - v.origin_y) < 40 && e.origin_z + e.mins_z < v.origin_z + 70)
				Trap_Hurt(e, autocvar_qdc_flame_damage, '0 0 1', 60, 0.5, 7);
		}
	}
}

// angles_y: 0 for a row along x, 90 along y; height: how many
void qdc_trap_vents()
{
	self.classname = "trap_vents";
	vector d = self.angles_y ? '0 1 0' : '1 0 0';
	self.angles = '0 0 0';
	float i;
	self.trap_along = d;
	self.vent_n = self.height ? min(self.height, VENT_N) : VENT_N;
	for (i = 0; i < self.vent_n; i++)
		self.vent_part[i] = Trap_Model("progs/qdc_vent.mdl", self.origin + d * ((i - (self.vent_n - 1) / 2) * VENT_GAP) - '0 0 1.4', 0);
	self.think = Vents_Think;
	Think_In(1 + random() * 2);
}

// ---------------------------------------------------------------------------
// Lightning fence
// ---------------------------------------------------------------------------
void Fence_Think()
{
	Think_In(0.1);
	if (Trap_Asleep())
	{
		Think_In(0.5);
		return;
	}
	// Dead iron until somebody is nearly through.
	if (self.count <= 0)
	{
		if (!Player_Near(self.origin, 120))
			return;
		sound(self, CHAN_WEAPON, "qdc/hiss.ogg", 0.5, ATTN_NORM);
		self.count = 0.7;
	}
	self.count += 0.1;
	float t = self.count;
	if (t > 2.7)
	{
		self.count = 0;
		return;
	}
	vector a = self.vent_part[0].origin + '0 0 56', b = self.vent_part[1].origin + '0 0 56';
	if (t < 1.4)
	{
		// Charging: sparks crawl up the coils faster and faster.
		if (random() < t)
			particle((random() < 0.5) ? a : b, randomvec() * 3, 44, 10);
		return;
	}
	if (t < 1.51)
		sound(self, CHAN_VOICE, "weapons/lstart.wav", 1, ATTN_NORM);
	te_lightning2(self, a, b);
	te_lightning2(self.vent_part[0], a - '0 0 34', b - '0 0 34');
	vector d = normalize(b - a);
	float len = vlen(b - a);
	entity e, nx;
	for (e = findradius(self.origin, len * 0.5 + 40); e; e = nx)
	{
		nx = e.chain;
		vector r = e.origin - a;
		float along = r * d;
		vector off = r - d * along;
		off_z = 0;
		if (along < 0 || along > len || vlen(off) > 24)
			continue;
		if (vlen(off) < 1)
			off = [d_y, -d_x, 0];
		self.mi_kind = RES_STORM;
		Trap_Hurt(e, autocvar_qdc_fence_damage, normalize(off), 260, 0.5, 0);
	}
}

// angles_y: 0 for a fence along x, 90 along y; height: half its length
void qdc_trap_fence()
{
	self.classname = "trap_fence";
	vector d = self.angles_y ? '0 1 0' : '1 0 0';
	self.angles = '0 0 0';
	float i;
	for (i = 0; i < 2; i++)
	{
		entity e = Trap_Model("progs/qdc_coil.mdl", self.origin + d * (self.height * (i ? 1 : -1)), 0);
		setsize(e, '-9 -9 0', '9 9 60');
		e.solid = SOLID_BBOX;
		setorigin(e, e.origin);
		self.vent_part[i] = e;
	}
	self.think = Fence_Think;
	Think_In(1);
}

// ---------------------------------------------------------------------------
// The mouth in the floor
// ---------------------------------------------------------------------------
// Shut and sunk: a pucker in the floor
void Snap_Hide()
{
	setorigin(self, [self.origin_x, self.origin_y, self.trap_z - 6.6]);
	self.scale = 0.7;
	self.colormod = '0.5 0.5 0.5';
}

void Snap_Think()
{
	Think_In(0.1);
	entity e, nx;
	if (self.trap_state == 0)
	{
		if (time < self.attack_finished)
			return;
		for (e = findradius(self.origin, 90); e; e = e.chain)
			if (e.takedamage && e.health > 0 && !e.qdc_solidprop && FlatDist(e.origin, self.origin) < 50 && e.origin_z + e.mins_z < self.origin_z + 30)
				break;
		if (!e)
		{
			if (Trap_Asleep())
				Think_In(0.5);
			return;
		}
		self.trap_state = 1;
		setorigin(self, [self.origin_x, self.origin_y, self.trap_z]);
		self.scale = 1;
		self.colormod = '1 1 1';
		sound(self, CHAN_VOICE, "demon/dland2.wav", 1, ATTN_NORM);
	}
	self.frame += 1;
	if (self.frame < 4)
		return;                    // gaping
	Think_In(0.05);
	if (self.frame == 6)
	{
		sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, ATTN_NORM);
		for (e = findradius(self.origin, 110); e; e = nx)
		{
			nx = e.chain;
			if (FlatDist(e.origin, self.origin) < 52 && e.origin_z + e.mins_z < self.origin_z + 34)
			{
				Trap_Hurt(e, autocvar_qdc_snap_damage * ((e.classname == "player") ? 1 : 3), FlatDir(self.origin, e.origin), 260, 0.8, 0);
				Blood_Spray(self.origin + '0 0 20', '0 0 1', 30);
			}
		}
	}
	if (self.frame >= 7)
		Think_In(0.12);
	if (self.frame >= 10)
	{
		self.frame = 0;
		self.trap_state = 0;
		self.attack_finished = time + 1.4;
		Snap_Hide();
	}
}

void qdc_trap_snap()
{
	self.classname = "trap_snap";
	setmodel(self, "progs/qdc_snap.mdl");
	self.solid = SOLID_NOT;
	self.pvsflags = PVSF_IGNOREPVS;
	self.trap_z = self.origin_z;
	Snap_Hide();
	Light_Update(self);
	self.think = Snap_Think;
	Think_In(1);
}

// ---------------------------------------------------------------------------
// The tentacle
// ---------------------------------------------------------------------------
#define LASH_REACH 125
#define LASH_DOWN 95

// It lies in the deep until somebody comes by. TRUE while it isn't up.
float Lash_Hidden()
{
	entity p = Player_Near(self.origin, 165);
	if (p)
		self.pain_finished = time + 3.5;
	float want = (time < self.pain_finished) ? 0 : LASH_DOWN;
	if (self.count == want)
		return want;
	if (self.count == LASH_DOWN)
	{
		self.effects = 0;
		sound(self, CHAN_WEAPON, "misc/h2ohit1.wav", 1, ATTN_NORM);
		particle([self.origin_x, self.origin_y, self.trap_z + 8], '0 0 6', 73, 60);
	}
	self.count = want ? min(want, self.count + 8) : max(0, self.count - 24);
	if (self.count == LASH_DOWN)
		self.effects = EF_NODRAW;
	setorigin(self, [self.origin_x, self.origin_y, self.trap_z - self.count]);
	return TRUE;
}

void Lash_Think()
{
	Think_In(0.1);
	if (self.trap_state)
	{
		self.frame += 1;
		if (self.frame == 20)
		{
			sound(self, CHAN_WEAPON, "weapons/ax1.wav", 1, ATTN_NORM);
			makevectors([0, self.angles_y, 0]);
			vector f = v_forward;
			entity e, nx;
			for (e = findradius(self.origin, LASH_REACH + 30); e; e = nx)
			{
				nx = e.chain;
				if (FlatDist(e.origin, self.origin) < LASH_REACH && FlatDir(self.origin, e.origin) * f > 0.6)
					Trap_Hurt(e, autocvar_qdc_lash_damage, f, 380, 0.5, 0);
			}
		}
		if (self.frame >= 23)
		{
			self.trap_state = 0;
			self.frame = 0;
			self.attack_finished = time + 1.1;
		}
		return;
	}
	if (Lash_Hidden())
	{
		if (Trap_Asleep())
			Think_In(0.5);
		return;
	}
	self.frame = (self.frame + 1) % 16;
	if (time < self.attack_finished)
		return;
	entity p = Player_Near(self.origin, LASH_REACH);
	if (!p)
	{
		if (Trap_Asleep())
			Think_In(0.5);
		return;
	}
	self.angles_y = vectoyaw(p.origin - self.origin);
	self.trap_state = 1;
	self.frame = 16;
	sound(self, CHAN_VOICE, "blob/sight1.wav", 0.8, ATTN_NORM);
}

void qdc_trap_lash()
{
	self.classname = "trap_lash";
	setmodel(self, "progs/qdc_tentacle.mdl");
	self.scale = 1.15;
	self.solid = SOLID_NOT;
	self.pvsflags = PVSF_IGNOREPVS;
	self.trap_z = self.origin_z;
	self.count = LASH_DOWN;
	self.effects = EF_NODRAW;
	setorigin(self, self.origin - [0, 0, LASH_DOWN]);
	Light_Update(self);
	self.think = Lash_Think;
	Think_In(1);
}

// ---------------------------------------------------------------------------
// The roof
// ---------------------------------------------------------------------------
#define FALL_N 5

// Everything under it, and the dust
void Fall_Land()
{
	entity e, nx;
	vector o = self.origin;
	for (e = findradius(o, 110); e; e = nx)
	{
		nx = e.chain;
		if (FlatDist(e.origin, o) < 48 && fabs(e.origin_z + e.mins_z - self.trap_z) < 40)
			Trap_Hurt(e, autocvar_qdc_fall_damage * ((e.classname == "player") ? 1 : 3), FlatDir(o, e.origin), 140, 0.7, 0);
	}
	Debris_Throw([o_x, o_y, self.trap_z + 16], '20 20 12', 3, '0.45 0.43 0.45', '0 0 0', 0);
	Trap_Puff("qdc.dust", [o_x, o_y, self.trap_z + 14], 12);
	sound(self, CHAN_AUTO, "weapons/r_exp3.wav", 0.5, ATTN_NORM);
	// It stays where it fell, half in the floor.
	self.velocity = self.avelocity = '0 0 0';
	self.movetype = MOVETYPE_NONE;
	setorigin(self, [o_x, o_y, self.trap_z - 3]);
	self.think = SUB_Null;
	self.nextthink = 0;
}

void Fall_Think()
{
	Think_In(0.1);
	if (self.trap_state == 0)
	{
		if (Trap_Foot(self.origin, '62 62 0'))
		{
			self.trap_state = 1;
			self.count = 6;
			Mark(MARK_FIRE, self.origin + '0 0 2', 84, 0.9);
			sound(self, CHAN_VOICE, "qdc/rubble.ogg", 1, ATTN_NORM);
			return;
		}
		// A little dust now and then is all that tells
		if (!Player_Near(self.origin, 480))
			Think_In(0.4);
		else if (random() < 0.09)
			Trap_Puff("qdc.dust", self.origin + [crandom() * 30, crandom() * 30, 120], 2);
		return;
	}
	Trap_Puff("qdc.dust", self.origin + [crandom() * 50, crandom() * 50, 150], 9);
	self.count -= 1;
	if (self.count > 0)
		return;
	float i;
	for (i = 0; i < FALL_N; i++)
	{
		float a = i * 1.26 + random(), d = i ? 34 + random() * 34 : 0;
		vector o = self.origin + [cos(a) * d, sin(a) * d, 0];
		traceline(self.origin + '0 0 30', o + '0 0 30', MOVE_NOMONSTERS, self);
		if (trace_fraction < 1)
			continue;
		entity r = Trap_Model("progs/qdc_boulder.mdl", o + '0 0 230', random() * 360);
		r.classname = "trap_rock";
		r.colormod = '1.25 1.05 0.85';
		r.scale = 0.22 + random() * 0.2;
		r.movetype = MOVETYPE_NOCLIP;
		r.avelocity = randomvec() * 300;
		r.trap_z = self.origin_z;
		float t = 0.24 + i * 0.07;
		r.velocity = [0, 0, -218 / t];
		r.think = Fall_Land;
		r.nextthink = time + t;
	}
	self.think = SUB_Null;
	self.nextthink = 0;
}

void qdc_trap_fall()
{
	self.classname = "trap_fall";
	self.solid = SOLID_NOT;
	setorigin(self, self.origin);
	self.think = Fall_Think;
	Think_In(1 + random());
}

// ---------------------------------------------------------------------------
// The boulder
// ---------------------------------------------------------------------------
#define ROLL_SPEED 300
#define ROLL_R 38

.vector roll_dir;

void Roll_Think()
{
	Think_In(0.05);
	entity e, nx, p;
	if (self.trap_state == 1)
	{
		// Out of the roof
		if (self.origin_z > self.trap_z + ROLL_R)
			return;
		self.trap_state = 2;
		setorigin(self, [self.origin_x, self.origin_y, self.trap_z + ROLL_R]);
		self.velocity = self.roll_dir * ROLL_SPEED;
		self.avelocity = [-57.3 * ROLL_SPEED / ROLL_R, 0, 0];
		sound(self, CHAN_VOICE, "qdc/boulder.ogg", 1, 0.6);
		sound(self, CHAN_WEAPON, "weapons/r_exp3.wav", 1, ATTN_NORM);
		Trap_Puff("qdc.dust", self.origin - '0 0 26', 30);
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (vlen(p.origin - self.origin) < 900)
			{
				p.qdc_hitcount += 1;
				p.qdc_hitpow = 0.5;
			}
	}
	Trap_Puff("qdc.dust", self.origin - '0 0 30' - self.roll_dir * 20, 3);
	for (e = findradius(self.origin, 130); e; e = nx)
	{
		nx = e.chain;
		if (!e.takedamage || e.health <= 0 || FlatDist(BoxNearest(e, self.origin), self.origin) > ROLL_R || e.origin_z + e.mins_z > self.origin_z + 30)
			continue;
		if (e.qdc_solidprop)
		{
			if (e.classname == "breakable")          // crates and urns don't stop it
				T_Damage(e, self, 200, self.roll_dir, 0, 0, TRUE);
			continue;
		}
		Trap_Hurt(e, autocvar_qdc_roll_damage * ((e.classname == "player") ? 1 : 4), self.roll_dir, 380, 1, 0);
	}
	// The end of the way
	traceline(self.origin, self.origin + self.roll_dir * (ROLL_R + 16), MOVE_NOMONSTERS, self);
	if (trace_fraction == 1 && time < self.attack_finished)
		return;
	sound(self, CHAN_VOICE, "qdc/rubble.ogg", 1, 0.6);
	sound(self, CHAN_WEAPON, "weapons/r_exp3.wav", 1, ATTN_NORM);
	Debris_Throw(self.origin, '40 40 40', 12, '0.45 0.43 0.45', self.roll_dir * -1, 120);
	Trap_Puff("qdc.dust", self.origin, 50);
	remove(self);
}

void Roll_Go()
{
	if (self.trap_state)
		return;
	self.trap_state = 1;             // there is only the one
	entity r = Trap_Model("progs/qdc_boulder.mdl", self.origin + '0 0 210', vectoyaw(self.roll_dir));
	r.classname = "trap_boulder";
	r.netname = "a boulder";
	r.colormod = '1.2 1.05 0.88';
	r.roll_dir = self.roll_dir;
	r.trap_z = self.origin_z;
	r.movetype = MOVETYPE_NOCLIP;
	r.velocity = '0 0 -420';
	r.trap_state = 1;
	r.attack_finished = time + 8;
	r.think = Roll_Think;
	r.nextthink = time + 0.05;
	sound(r, CHAN_AUTO, "qdc/rubble.ogg", 1, 0.6);
}

// Where the boulder comes down. roll_dir: which way it goes. trap_plate: what lets it go
void qdc_trap_roll()
{
	self.classname = "trap_roll";
	self.solid = SOLID_NOT;
	setorigin(self, self.origin);
	self.plate_go = Roll_Go;
}

// ---------------------------------------------------------------------------
// Gas
// ---------------------------------------------------------------------------
#define GAS_R 105

void Gas_Think()
{
	Think_In(0.1);
	float i, k = min(1, (time - self.pain_finished) / 0.7);
	if (time > self.attack_finished)
	{
		if (self.count)
		{
			remove(self);          // out of a chest: just the once
			return;
		}
		self.trap_state = 0;
		self.think = SUB_Null;
		self.nextthink = 0;
		return;
	}
	for (i = 0; i < 6; i++)
	{
		float a = random() * 6.283, d = sqrt(random()) * GAS_R * k;
		Trap_Puff("qdc.gas", self.origin + [cos(a) * d, sin(a) * d, 8 + random() * 34], 1);
	}
	entity e, nx;
	for (e = findradius(self.origin, GAS_R + 40); e; e = nx)
	{
		nx = e.chain;
		if (!e.takedamage || e.health <= 0 || e.qdc_solidprop || time < e.trap_hurt_time
			|| FlatDist(e.origin, self.origin) > GAS_R * k || fabs(e.origin_z - self.origin_z) > 70)
			continue;
		e.trap_hurt_time = time + 0.7;
		Hit_Elements(0, 0, 5, FALSE);
		T_Damage(e, self, autocvar_qdc_gas_damage, '0 0 1', 0, 0, FALSE);
		Hit_Clear();
	}
}

void Gas_Go()
{
	if (self.trap_state)
		return;
	self.trap_state = 1;
	self.pain_finished = time;
	self.attack_finished = time + 4.5;
	self.think = Gas_Think;
	Think_In(0.15);
	sound(self, CHAN_VOICE, "qdc/hiss.ogg", 1, ATTN_NORM);
}

void qdc_trap_gas()
{
	self.classname = "trap_gas";
	self.solid = SOLID_NOT;
	setorigin(self, self.origin);
	self.plate_go = Gas_Go;
}

// Once, here, now: from a chest
void Gas_Burst(vector org)
{
	entity e = spawn();
	setorigin(e, org);
	e.count = 1;
	entity oself = self;
	self = e;
	qdc_trap_gas();
	Gas_Go();
	self = oself;
}

// ---------------------------------------------------------------------------
// The grave
// ---------------------------------------------------------------------------
float Grave_Kind()
{
	float r = random();
	switch (level_num)
	{
	case 1: return (r < 0.6) ? MON_DOG : MON_GRUNT;
	case 2: return (r < 0.6) ? MON_ZOMBIE : MON_KNIGHT;
	case 3: return (r < 0.5) ? MON_ZOMBIE : MON_SPAWN;
	case PLACE_COLD:
	case PLACE_LARDER: return (r < 0.7) ? MON_RIMED : MON_WHELP;
	case PLACE_UNDER: return (r < 0.6) ? MON_ZOMBIE : MON_MACER;
	case PLACE_HALLS: return MON_MACER;
	case PLACE_MINE: return MON_DELVER;
	case PLACE_SALT: return MON_CURED;
	}
	return (r < 0.5) ? MON_ZOMBIE : MON_KNIGHT;
}

void Grave_Think()
{
	Think_In(0.15);
	if (self.trap_state == 0)
	{
		if (!Player_Near(self.origin, 100))
		{
			if (Trap_Asleep())
				Think_In(0.5);
			return;
		}
		self.trap_state = 1;
		self.count = 0;
		sound(self, CHAN_VOICE, "qdc/rubble.ogg", 1, ATTN_NORM);
		Trap_Puff("qdc.dust", self.origin + '0 0 8', 20);
		Think_In(0.5);
		return;
	}
	float n = 2 + min(2, party_size - 1) + (level_deep > 2);
	vector o = Mon_FreeSpot(self.origin + '0 0 14', 85, self);
	self.count += 1;
	if (o != '0 0 0')
	{
		entity e = Mon_Create(self.qdc_mon ? self.qdc_mon : Grave_Kind(), o, 0, FALSE);
		Mon_Lesser(e);
		Debris_Throw(o - '0 0 16', '14 14 6', 4, '0.35 0.28 0.22', '0 0 1', 60);
		Trap_Puff("qdc.dust", o - '0 0 10', 24);
		sound(e, CHAN_VOICE, e.snd_sight, 1, ATTN_NORM);
	}
	if (self.count >= n)
	{
		self.think = SUB_Null;
		self.nextthink = 0;
	}
}

void qdc_trap_grave()
{
	self.classname = "trap_grave";
	setmodel(self, "progs/qdc_bones.mdl");
	self.solid = SOLID_NOT;
	self.pvsflags = PVSF_IGNOREPVS;
	setsize(self, '-16 -16 -24', '16 16 32');     // how much room one of them needs
	setorigin(self, self.origin);
	Light_Update(self);
	self.think = Grave_Think;
	Think_In(1 + random());
}
