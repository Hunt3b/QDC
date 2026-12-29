// missiles.qc
// Everything that flies or explodes, for both players and monsters:
// bolts, spit, nails, grenades, homing pods, explosions and lightning.

float Power_Burst(float mod);
entity Leg_Nearest(vector org, float range);

.float mi_damage;       // damage on a direct hit
.float mi_pierce;       // how many more targets it can pass through
.float mi_heavy;        // counts as a heavy hit (big knockback, gibs)
.float mi_knock;
.float mi_leech;        // percent of damage returned to the shooter
.entity mi_last;        // last thing a piercing missile hit

float IsAlly(entity a, entity b)
{
	// Players never hurt players (friendly fire is off), monsters never
	// hurt monsters with their own attacks. Traps don't care.
	if (substring(a.classname, 0, 5) == "trap_") return FALSE;
	if (a.classname == "player") return b.classname == "player";
	return b.classname == "enemy";
}

// Nearest point of e's box to p: big monsters and walls are hit at their edge.
vector BoxNearest(entity e, vector p)
{
	vector lo = e.origin + e.mins, hi = e.origin + e.maxs;
	return [bound(lo_x, p_x, hi_x), bound(lo_y, p_y, hi_y), bound(lo_z, p_z, hi_z)];
}

float CanSee(vector from, entity e)
{
	traceline(from, (e.absmin + e.absmax) * 0.5, MOVE_NOMONSTERS, self);
	return (trace_fraction == 1 || trace_ent == e);
}

// Can a and b hit each other with what they hold in their hands, as far as
// height goes? They have to stand on about the same level: nobody reaches up
// onto a ledge, down from a bridge or through a floor. A ramp or a staircase
// between them is fine, and so is a jump.
float Melee_Level(entity a, entity b)
{
	vector ao = a.origin, bo = BoxNearest(b, a.origin);
	float over = min(ao_z + a.maxs_z, b.origin_z + b.maxs_z) - max(ao_z + a.mins_z, b.origin_z + b.mins_z);
	if (a == boss || b == boss || a.qdc_riding || b.qdc_riding)
		return over > -70;
	if ((a.flags & FL_FLY) || (b.flags & FL_FLY))
	{
		if (over < -36)              // things in the air come within reach now and then
			return FALSE;
	}
	else if (over < 12)
	{
		if (over < -44)
			return FALSE;
		// Is the ground half way between them half way up as well?
		vector m = (ao + b.origin) * 0.5;
		traceline(m + '0 0 40', m - '0 0 80', MOVE_NOMONSTERS, a);
		if (fabs(trace_endpos_z - (ao_z + a.mins_z + b.origin_z + b.mins_z) * 0.5) > 14)
			return FALSE;
	}
	// Nothing solid in between
	ao_z += 12;
	bo_z = bound(b.origin_z + b.mins_z + 6, ao_z, b.origin_z + b.maxs_z - 6);
	traceline(ao, bo, MOVE_NOMONSTERS, a);
	return trace_fraction == 1 || trace_ent == b || (b.owner && trace_ent == b.owner) || CanSee(ao, b);   // (its owner: a loose panel is part of a door)
}

// Explosion damage. Elements set with Hit_Elements reach everything it hits.
// (T_Damage keeps them set until Hit_Clear.)
// Falls off to half at the edge. Players take a third of
// their own blasts and none from a friend's.
void T_RadiusDamage(vector org, entity attacker, float damage, float radius, entity ignore)
{
	entity e = findradius(org, radius + 160);
	entity nxt;
	while (e)
	{
		nxt = e.chain;
		if (e.takedamage && e != ignore)
		{
			vector np = BoxNearest(e, org);
			float d = vlen(np - org);
			if (d < radius && CanSee(org, e))
			{
				float dmg = damage * (1 - 0.5 * d / radius);
				if (attacker.classname == "player" && e.classname == "player")
					dmg = (e == attacker) ? dmg * 0.33 : 0;
				if (attacker.classname == "enemy" && e.classname == "enemy")
					dmg = dmg * 0.5;    // monsters do blow each other up a little
				if (dmg > 0)
				{
					dmg_explosive = TRUE;
					T_Damage(e, attacker, dmg, FlatDir(org, e.origin), 420, 0, TRUE);
					dmg_explosive = FALSE;
				}
			}
		}
		e = nxt;
	}
}

void Explode(vector org, entity attacker, float damage, float radius, entity ignore)
{
	te_explosion(org);
	T_RadiusDamage(org, attacker, damage, radius, ignore);
	// Shake the camera of everyone nearby.
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (vlen(p.origin - org) < 500)
		{
			p.qdc_hitcount += 1;
			p.qdc_hitpow = 0.6;
		}
}

void Missile_Remove()
{
	self.solid = SOLID_NOT;
	self.touch = SUB_Null;
	self.think = SUB_Remove;
	self.nextthink = time + 0.01;
	self.velocity = '0 0 0';
	self.clickable = FALSE;
	self.takedamage = DAMAGE_NO;
}

void Missile_Burst(entity direct)
{
	if (self.mi_splash)
	{
		if (self.mi_mod && Power_Burst(self.mi_mod))
		{
			Missile_Remove();
			return;
		}
		Hit_Elements(self.mi_fire, self.mi_cold, self.mi_pois, self.mi_heavy);
		Explode(self.origin - normalize(self.velocity) * 8, self.owner, self.mi_splash, self.mi_radius, direct);
		Hit_Clear();
	}
	Missile_Remove();
}

void Missile_Touch()
{
	if (other == self.owner || (self.mi_last && other == self.mi_last) || other.solid == SOLID_TRIGGER)
		return;
	if (pointcontents(self.origin) == CONTENT_SKY)
	{
		remove(self);
		return;
	}
	vector dir = normalize(self.velocity);
	if (other.takedamage && !IsAlly(self.owner, other))
	{
		vector flat = FlatDir('0 0 0', dir);
		Hit_Elements(self.mi_fire, self.mi_cold, self.mi_pois, self.mi_heavy);
		T_Damage(other, self.owner, self.mi_damage, flat, self.mi_knock, self.mi_heavy ? 0.05 : 0, self.mi_heavy);
		Hit_Clear();
		if (self.owner.classname == "player")
		{
			self.owner.qdc_hitcount += 1;
			self.owner.qdc_hitpow = self.mi_heavy ? 0.6 : 0.15;
			if (self.mi_leech)
				Leech(self.owner, self.mi_damage);
		}
		if (self.mi_pierce > 0 && !self.mi_splash)
		{
			// Keep flying through the body.
			self.mi_pierce -= 1;
			self.mi_last = other;
			setorigin(self, self.origin + dir * 12);
			return;
		}
		Missile_Burst(other);
		return;
	}
	if (!self.mi_splash)
	{
		particle(self.origin, dir * -2, self.count, 12);
		if (self.noise)
			sound(self, CHAN_BODY, self.noise, 0.5, ATTN_NORM);
	}
	Missile_Burst(world);
}

// Spiked balls and mines can be shot before they get to you. mi_shoot marks
// them. TRUE if a hero's shot went by within r of self since the last look;
// the shot is spent.
.float mi_shoot;
float Shot_Down(float r)
{
	entity m;
	for (m = find(world, classname, "missile"); m; m = find(m, classname, "missile"))
	{
		if (m.owner.classname != "player" || m.solid == SOLID_NOT || m == self)
			continue;
		vector v = m.velocity * 0.1, d = self.origin - m.origin;
		float back = bound(-1, (d * v) / max(1, v * v), 0.2);        // where on its way it was nearest
		d = m.origin + v * back - self.origin;
		if (fabs(d_z) > 48 || vlen([d_x, d_y, 0]) > r)
			continue;
		entity oself = self;
		self.owner = m.owner;        // whoever it hurts now, they get the credit
		self = m;
		Missile_Burst(oself);
		self = oself;
		return TRUE;
	}
	return FALSE;
}

// The same for lightning, blasts and anything else that hurts.
void Shot_Die(entity attacker, float overkill, float heavy)
{
	if (attacker.classname != "player")
	{
		self.health = 1;
		self.takedamage = DAMAGE_YES;
		return;
	}
	self.clickable = FALSE;
	self.owner = attacker;
	self.mi_shoot = 2;               // it goes off at its next thought
	self.nextthink = time + 0.05;
}

void Shot_Make(entity e, string name)
{
	e.mi_shoot = 1;
	e.netname = name;
	e.takedamage = DAMAGE_YES;
	e.health = e.max_health = 1;
	e.qdc_solidprop = TRUE;
	e.clickable = TRUE;
	e.th_die = Shot_Die;
}

void Missile_Home()
{
	self.nextthink = time + 0.1;
	if (self.mi_shoot && (self.mi_shoot == 2 || Shot_Down(20)))
	{
		self.clickable = FALSE;
		particle(self.origin, '0 0 1', 234, 40);
		Missile_Burst(world);
		return;
	}
	// A hero's shot finds somebody else if its target dies first.
	if (self.owner.classname == "player" && (!self.enemy || self.enemy.health <= 0) && time < self.attack_finished)
	{
		self.enemy = Leg_Nearest(self.origin, 380);
		if (!self.enemy)
			return;
	}
	if (time > self.attack_finished || self.enemy.health <= 0)
	{
		Missile_Burst(world);
		return;
	}
	float sp = vlen(self.velocity);
	vector want = normalize(self.enemy.origin + '0 0 8' - self.origin);
	self.velocity = normalize(normalize(self.velocity) + want * self.mi_home) * sp;
	self.angles = vectoangles(self.velocity);
}

// Iron out of a crossbow or a gun: soot and sparks behind it (qdc.slug in
// qdc/particles/qdc.cfg), and sparks and a clang where it stops.
void Missile_Iron(entity m)
{
	m.traileffectnum = particleeffectnum("qdc.slug");
	m.count = 235;
	m.noise = "weapons/tink1.wav";
	m.drawflags = 6;
	m.abslight = 0.7;            // never lost in the dark
	m.scale = 0.8;
}

// Fire something in a straight line. Returns it so the caller can add extras.
entity Missile_Fire(entity from, vector org, vector vel, string mdl, float damage)
{
	entity m = spawn();
	m.owner = from;
	m.classname = "missile";
	m.movetype = MOVETYPE_FLYMISSILE;
	if (from.classname == "player")
		m.dimension_hit = from.dimension_hit;        // past friends, if the rules say so
	m.solid = SOLID_BBOX;
	setmodel(m, mdl);
	setsize(m, '0 0 0', '0 0 0');
	setorigin(m, org);
	m.velocity = vel;
	m.angles = vectoangles(vel);
	m.touch = Missile_Touch;
	m.mi_damage = damage;
	m.mi_knock = 90;
	m.count = 0;
	m.think = SUB_Remove;
	m.nextthink = time + 5;
	return m;
}

// ---------------------------------------------------------------------------
// Grenades: lobbed so they land where they were aimed, then bounce.
// ---------------------------------------------------------------------------
void Grenade_Explode()
{
	if (self.mi_mod && Power_Burst(self.mi_mod))
	{
		Missile_Remove();
		return;
	}
	Hit_Elements(self.mi_fire, self.mi_cold, self.mi_pois, TRUE);
	Explode(self.origin + '0 0 6', self.owner, self.mi_splash, self.mi_radius, world);
	Hit_Clear();
	Missile_Remove();
}

void Grenade_Touch()
{
	if (other == self.owner || other.solid == SOLID_TRIGGER)
		return;
	if (other.takedamage && !IsAlly(self.owner, other))
	{
		Grenade_Explode();
		return;
	}
	if (vlen(self.velocity) > 60)
		sound(self, CHAN_BODY, "weapons/bounce.wav", 0.8, ATTN_NORM);
	self.velocity = self.velocity * 0.75;
	if (vlen(self.velocity) < 40)
		self.avelocity = '0 0 0';
}

entity Grenade_Lob(entity from, vector org, vector to, float damage, float radius, float fuse)
{
	entity m = spawn();
	m.owner = from;
	m.classname = "missile";
	m.movetype = MOVETYPE_BOUNCE;
	if (from.classname == "player")
		m.dimension_hit = from.dimension_hit;
	m.solid = SOLID_BBOX;
	setmodel(m, "progs/grenade.mdl");
	setsize(m, '0 0 0', '0 0 0');
	setorigin(m, org);
	// Pick a flight time, then the exact launch speed that lands on target.
	float t = bound(0.45, FlatDist(org, to) / 380, 1.1);
	m.velocity = [(to_x - org_x) / t, (to_y - org_y) / t, (to_z - org_z) / t + 400 * t];
	m.avelocity = '300 300 300';
	m.scale = 1.4;
	m.touch = Grenade_Touch;
	m.mi_splash = damage;
	m.mi_radius = radius;
	m.think = Grenade_Explode;
	m.nextthink = time + fuse;
	return m;
}

// ---------------------------------------------------------------------------
// Player lightning: jumps from target to target.
// ---------------------------------------------------------------------------
.float zap_mark;
float zap_count;

float Storm_ValidTarget(entity e)
{
	return (e.takedamage && e.health > 0 && e.clickable && e.zap_mark != zap_count);
}

// Best target near the aim direction: the locked one, or the closest in a cone.
entity Storm_FindFirst(entity p, vector dir, float range)
{
	entity t = p.cursor_trace_ent;
	if (t && t.takedamage && t.clickable && t.health > 0 && FlatDist(p.origin, BoxNearest(t, p.origin)) < range + 40)
		return t;
	entity best = world;
	float bestscore = 0;
	entity e = findradius(p.origin, range);
	while (e)
	{
		if (Storm_ValidTarget(e))
		{
			float a = FlatDir(p.origin, e.origin) * dir;
			float d = FlatDist(p.origin, e.origin);
			float score = a * 400 - d * 0.5;
			if (e.classname != "enemy")
				score -= 150;
			if (a > 0.8 && (!best || score > bestscore) && CanSee(p.origin + '0 0 10', e))
			{
				best = e;
				bestscore = score;
			}
		}
		e = e.chain;
	}
	return best;
}

void Storm_Cast(entity p, vector dir, float damage, float jumps, float heavy)
{
	zap_count += 1;
	// From the end of the staff, unless that's inside a wall.
	vector from = p.origin + '0 0 16' + dir * 40 + [dir_y, -dir_x, 0] * 7;
	traceline(p.origin + '0 0 16', from, MOVE_NOMONSTERS, p);
	from = trace_endpos;
	entity src = p.hero_view ? p.hero_view : p;
	entity t = Storm_FindFirst(p, dir, p.qdc_range + 40);
	entity oself = self;
	self = p;
	sound(p, CHAN_WEAPON, "shambler/sboom.wav", heavy ? 1 : 0.6, ATTN_NORM);
	if (!t)
	{
		traceline(from, from + dir * p.qdc_range, MOVE_NOMONSTERS, p);
		te_lightning1(p, from, trace_endpos);
		particle(trace_endpos, '0 0 1', 225, 20);
		self = oself;
		return;
	}
	float left = jumps;
	float dealt = 0, link = 1;       // each jump carries less
	while (t)
	{
		vector at = (t.absmin + t.absmax) * 0.5;
		te_lightning1(src, from, at);
		particle(at, '0 0 2', 225, 24);
		t.zap_mark = zap_count;
		vector push = FlatDir(from, at);
		entity hit = t;
		vector next_from = at;
		// Look for the next link before the damage (it may remove the target).
		entity nxt = world;
		if (left > 0)
		{
			float bd = 230;
			entity e = findradius(at, bd);
			while (e)
			{
				if (e.classname == "enemy" && Storm_ValidTarget(e))
				{
					float d = vlen(e.origin - at);
					if (d < bd)
					{
						traceline(at, e.origin, MOVE_NOMONSTERS, hit);
						if (trace_fraction == 1)
						{
							bd = d;
							nxt = e;
						}
					}
				}
				e = e.chain;
			}
		}
		Hit_Elements(p.st_fire * link, p.st_cold * link, p.st_pois * link, heavy);
		T_Damage(hit, p, damage, push, heavy ? 260 : 70, heavy ? 0.06 : 0, heavy);
		Hit_Clear();
		dealt += damage;
		if (heavy && p.st_explode && link == 1)
			Explode(at, p, p.st_explode, 120, world);
		damage = damage * 0.75;
		link = link * 0.75;
		left -= 1;
		src = hit;
		from = next_from;
		t = nxt;
	}
	if (p.st_leech)
		Leech(p, dealt);
	p.qdc_hitcount += 1;
	p.qdc_hitpow = heavy ? 0.7 : 0.25;
	self = oself;
}
