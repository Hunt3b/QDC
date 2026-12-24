// traps.qc
// Environmental traps. They hurt everything, enemies included, so luring a
// crowd across a trap is a real tactic. Those that work by the clock sleep
// until a hero is near.
//
//   qdc_trap_spikes  a grate in the floor. It clicks and puffs dust as a
//                    warning, then spikes shoot up, hurting and launching
//                    anything standing on it. Be in the air and you're safe.
//   qdc_trap_blade   a blade spinning low over the floor. Jump over it or
//                    time your way past.
//   qdc_trap_spit    a face in the wall that spits fireballs across the room,
//                    by the clock or when somebody treads on its floor plate.
//   qdc_trap_crush   two spiked slabs hidden in the walls of a passage. The
//                    plate between them is what sets them off: keep moving,
//                    or jump over it.
//   qdc_trap_vents   a row of grates that breathe fire one after the other.
//   qdc_trap_fence   lightning between two coils, on and off.
//   qdc_trap_snap    a mouth in the floor. Going near is enough.
//   qdc_trap_lash    a tentacle that hits what it can reach.
//
// src/ssqc/generate.qc decides where they go.

var float autocvar_qdc_spike_damage = 28;
var float autocvar_qdc_blade_damage = 32;
var float autocvar_qdc_fireball_damage = 22;
var float autocvar_qdc_crush_damage = 62;
var float autocvar_qdc_flame_damage = 12;
var float autocvar_qdc_fence_damage = 24;
var float autocvar_qdc_snap_damage = 42;
var float autocvar_qdc_lash_damage = 26;

// ---------------------------------------------------------------------------
// Spike floor
// ---------------------------------------------------------------------------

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
		if (time >= self.attack_finished)
		{
			self.trap_state = SPIKES_WARN;
			self.attack_finished = time + 0.7;
			sound(self, CHAN_VOICE, "weapons/tink1.wav", 1, ATTN_NORM);
		}
		return;
	}

	if (self.trap_state == SPIKES_WARN)
	{
		// Dust puffs out of the grate: your cue to move or jump.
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
		self.attack_finished = time + 2 + random() * 1.5;
	}
}

// Map entity. Keys: qdc_size "width depth" of the grate (default 128 128).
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

void Blade_Think()
{
	self.nextthink = time + 0.05;
	float arm = 100;   // blade length from the hub

	// Sparks off the tips as they scrape round, so you notice it moving
	if (random() < 0.5)
	{
		makevectors([0, self.angles_y, 0]);
		vector tip = self.origin + v_forward * (random() < 0.5 ? arm : -arm) + '0 0 6';
		particle(tip, '0 0 30', 234, 3);
	}
	entity e = findradius(self.origin, arm + 24);
	while (e)
	{
		if (e.takedamage && e.health > 0 && time > e.trap_hurt_time
			&& e.origin_z + e.mins_z < self.origin_z + 24      // jump and it passes under you
			&& e.origin_z + e.maxs_z > self.origin_z)
		{
			float d = FlatDist(e.origin, self.origin);
			if (d < arm + 16)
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
					T_Damage(e, self, autocvar_qdc_blade_damage, sweep, 420, 0.05, TRUE);
					sound(self, CHAN_WEAPON, "player/axhit2.wav", 1, ATTN_NORM);
				}
			}
		}
		e = e.chain;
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
	self.avelocity = [0, self.speed, 0];
	self.colormod = '2.4 2.1 1.8';   // polished metal: easy to spot from above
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
.float wait;                 // seconds between volleys
.float delay;                // the second of a pair fires a little later

void Plate_Think()
{
	Think_In(0.05);
	entity p, hit = world;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && (p.flags & FL_ONGROUND) && fabs(p.origin_x - self.origin_x) < 36 && fabs(p.origin_y - self.origin_y) < 36 && fabs(p.origin_z + p.mins_z - self.origin_z) < 14)
			hit = p;
	if (!hit)
	{
		if (self.frame && time > self.attack_finished)
			self.frame = 0;
		if (!Player_Near(self.origin, 500))
			Think_In(0.3);
		else if (!self.frame && random() < 0.12)
			particle(self.origin + [crandom() * 24, crandom() * 24, 3], '0 0 1.5', 232 + random() * 3, 2);
		return;
	}
	if (self.frame)
		return;
	self.frame = 1;
	self.attack_finished = time + 1;
	sound(self, CHAN_VOICE, "buttons/switch21.wav", 1, ATTN_NORM);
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
	entity e = Trap_Model("progs/qdc_plate.mdl", org, 0);
	e.abslight += 0.12;
	e.colormod = '1.7 0.75 0.6';        // only these glow red and smoulder: nothing else on a floor is a plate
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

void Spit_Fire()
{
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

void Spit_Think()
{
	// trap_state: 0 waiting for its time, 1 glowing, 2 and up shots left + 1
	if (self.trap_state == 0)
	{
		if (Trap_Asleep())
		{
			Think_In(0.4 + random() * 0.3);
			return;
		}
		self.trap_state = 1;
		self.count = 8;
	}
	if (self.trap_state == 1)
	{
		// It clears its throat first.
		makevectors([0, self.angles_y, 0]);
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

// Keys: qdc_kind = shots in a row, wait = seconds between, trap_plate
void qdc_trap_spit()
{
	self.classname = "trap_spit";
	setmodel(self, strcat("progs/qdc_spit", ftos(Place_Cave(level_num) ? 2 : bound(1, level_num, 4)), ".mdl"));
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.pvsflags = PVSF_IGNOREPVS;
	setorigin(self, self.origin);
	Light_Update(self);
	self.abslight += 0.08;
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
	sound(self, CHAN_VOICE, "doors/medtry.wav", 1, ATTN_NORM);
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

void Vents_Think()
{
	// One grate after the other, each lit for a second, with a moment's rest at the end.
	Think_In(0.1);
	if (Trap_Asleep())
	{
		Think_In(0.5);
		return;
	}
	self.count += 0.1;
	float i, period = 1.4 + self.vent_n * 0.55;
	float t = self.count % period;
	for (i = 0; i < self.vent_n; i++)
	{
		entity v = self.vent_part[i];
		float on = t - i * 0.55;
		if (on > -0.4 && on < 0)
		{
			particle(v.origin + '0 0 4', '0 0 3', 234, 6);       // it hisses first
			continue;
		}
		if (on < 0 || on > 1.0)
			continue;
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
	self.vent_n = self.height ? min(self.height, VENT_N) : VENT_N;
	for (i = 0; i < self.vent_n; i++)
		self.vent_part[i] = Trap_Model("progs/qdc_vent.mdl", self.origin + d * ((i - (self.vent_n - 1) / 2) * VENT_GAP), 0);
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
	self.count += 0.1;
	float t = self.count % 2.7;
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
	self.count = random() * 2;
	self.think = Fence_Think;
	Think_In(1);
}

// ---------------------------------------------------------------------------
// The mouth in the floor
// ---------------------------------------------------------------------------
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
	}
}

void qdc_trap_snap()
{
	self.classname = "trap_snap";
	setmodel(self, "progs/qdc_snap.mdl");
	self.solid = SOLID_NOT;
	self.pvsflags = PVSF_IGNOREPVS;
	setorigin(self, self.origin);
	Light_Update(self);
	self.think = Snap_Think;
	Think_In(1);
}

// ---------------------------------------------------------------------------
// The tentacle
// ---------------------------------------------------------------------------
#define LASH_REACH 125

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
	setorigin(self, self.origin);
	Light_Update(self);
	self.think = Lash_Think;
	Think_In(1);
}
