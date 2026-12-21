// traps.qc
// Environmental traps. They hurt everything, enemies included, so luring a
// crowd across a spike floor is a real tactic. Both traps can be jumped.
//
//   qdc_trap_spikes  a grate in the floor. It clicks and puffs dust as a
//                    warning, then spikes shoot up, hurting and launching
//                    anything standing on it. Be in the air and you're safe.
//   qdc_trap_blade   a blade spinning low over the floor. Jump over it or
//                    time your way past.

var float autocvar_qdc_spike_damage = 28;
var float autocvar_qdc_blade_damage = 32;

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
//   qdc_pos  where the blade's hub sits on the floor
//   speed    degrees per second (default 220)
void qdc_trap_blade()
{
	self.classname = "trap_blade";
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NOCLIP;
	setmodel(self, self.model);
	setorigin(self, self.qdc_pos);
	if (!self.speed)
		self.speed = 220;
	self.avelocity = [0, self.speed, 0];
	self.colormod = '2.4 2.1 1.8';   // polished metal: easy to spot from above
	self.think = Blade_Think;
	self.nextthink = time + 0.5;
}
