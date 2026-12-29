// beasts.qc
// What lives in the snow and what serves in the burnt castle: how each of them
// fights. Their numbers are in monsters.qc with everybody else's; the bodies are
// made by tools/make_north.py and tools/make_castle.py.
//
//   Whelp       small and quick, always several. Leaps.
//   Yeti        throws what is lying about: ice, by the armful
//   Bloodmane   jumps on you, and the ground gives. Quicker the more it is hurt
//   Rimed one   a ranger who froze on watch. Comes to bits when it dies: stand back
//   Macer       lunges, and brings it down. It's the ground that gets you
//   Bulwark     nothing from the front gets past that shield but a heavy blow
//   Censer      throws coals. The floor stays lit
//   Wyrmling    breathes, a little

void Team_Shake(vector o, float far, float pow);
void Debris_Throw(vector org, vector size, float n, vector col, vector dir, float force);

void Wether_Setup(entity e);        // clints.qc
float Wether_Melee(float f);
float Wether_Shoot(float f);
float Beast_Leaps(float t) { return (t == MON_WHELP || t == MON_BLOODMANE || t == MON_MACER); }
float Beast_Slow(float t) { return (t == MON_YETI || t == MON_BLOODMANE || t == MON_BULWARK || t == MON_WETHER); }

void Beast_Setup(entity e, float t)
{
	if (Deep_One(t))
		Deep_Setup(e, t);
	if (t == MON_WETHER)
		Wether_Setup(e);
	switch (t)
	{
	case MON_WHELP:
		Gore_Set(e, "fiend", BLOOD_RED);
		e.health = 60; e.m_speed = 12; e.m_melee = 42; e.m_far = 250; e.m_near = 90; e.m_cool = 2.8;
		Mon_Sounds(e, "qdc/whelp.ogg", "qdc/yetihurt.ogg", "qdc/yetihurt.ogg", "");
		break;
	case MON_YETI:
		Gore_Set(e, "shambler", BLOOD_RED);
		e.health = 330; e.m_speed = 7; e.m_melee = 60; e.m_far = 520; e.m_near = 130; e.m_cool = 4; e.m_flinch = 0.12;
		e.m_heavybody = 0.25;
		Mon_Sounds(e, "qdc/yeti.ogg", "qdc/yetihurt.ogg", "qdc/yetidie.ogg", "");
		break;
	case MON_BLOODMANE:
		Gore_Set(e, "shambler", BLOOD_RED);
		e.health = 430; e.m_speed = 8; e.m_melee = 64; e.m_far = 330; e.m_near = 130; e.m_cool = 4.4; e.m_flinch = 0.06;
		e.m_heavybody = 0.2;
		Mon_Sounds(e, "qdc/yeti.ogg", "qdc/yetihurt.ogg", "qdc/yetidie.ogg", "");
		break;
	case MON_RIMED:
		Gore_Set(e, "soldier", BLOOD_RED);
		e.health = 105; e.m_speed = 6; e.m_far = 520; e.m_cool = 2.7; e.m_flinch = 0.3;
		Mon_Sounds(e, "zombie/z_idle.wav", "weapons/tink1.wav", "qdc/icebreak.ogg", "");
		break;
	case MON_MACER:
		Gore_Set(e, "knight", BLOOD_RED);
		e.health = 160; e.m_speed = 9; e.m_melee = 50; e.m_far = 240; e.m_near = 110; e.m_cool = 3.4; e.m_flinch = 0.4;
		e.m_heavybody = 0.7;
		Mon_Sounds(e, "knight/ksight.wav", "knight/khurt.wav", "knight/kdeath.wav", "");
		break;
	case MON_BULWARK:
		Gore_Set(e, "hellknight", BLOOD_RED);
		e.health = 260; e.m_speed = 6; e.m_melee = 54; e.m_flinch = 0.1;
		e.m_heavybody = 0.3;
		Mon_Sounds(e, "hknight/sight1.wav", "hknight/pain1.wav", "hknight/death1.wav", "");
		break;
	case MON_CENSER:
		Gore_Set(e, "knight", BLOOD_RED);
		e.health = 140; e.m_speed = 7; e.m_melee = 52; e.m_far = 460; e.m_near = 100; e.m_cool = 3.6;
		Mon_Sounds(e, "hknight/sight1.wav", "hknight/pain1.wav", "hknight/death1.wav", "");
		break;
	case MON_WYRMLING:
		Gore_Set(e, "fiend", BLOOD_RED);
		e.health = 120; e.m_speed = 9; e.m_far = 270; e.m_cool = 2.8; e.m_flinch = 0.5;
		Mon_Sounds(e, "qdc/whelp.ogg", "qdc/roarhurt.ogg", "qdc/roarhurt.ogg", "");
		break;
	}
}

// How fast it runs right now
float Beast_Pace()
{
	if (self.qdc_mon == MON_BLOODMANE)
		return 1 + 0.45 * (1 - bound(0, self.health / self.max_health, 1));
	return 1;
}

// ---------------------------------------------------------------------------
// The shield. TRUE if this blow lands on it.
// ---------------------------------------------------------------------------
.float shield_down;
float Beast_Shield(entity e, entity by, float heavy)
{
	if (e.qdc_mon != MON_BULWARK || e.health <= 0 || by.classname != "player" || time < e.shield_down || time < e.fx_frozen_until || time < e.stun_until)
		return FALSE;
	makevectors([0, e.angles_y, 0]);
	vector to = FlatDir(e.origin, by.origin);
	if (to * v_forward < 0.45)
		return FALSE;
	particle(e.origin + v_forward * 26 + '0 0 14', v_forward * 3, 111, 12);
	if (heavy)
	{
		// The arm behind it isn't as good as the iron
		e.shield_down = time + 3;
		e.stun_until = max(e.stun_until, time + 0.8);
		sound(e, CHAN_BODY, "hknight/hit.wav", 1, ATTN_NORM);
		return FALSE;
	}
	sound(e, CHAN_BODY, (random() < 0.5) ? "weapons/tink1.wav" : "weapons/ric1.wav", 0.9, ATTN_NORM);
	return TRUE;
}

// ---------------------------------------------------------------------------
// Things in the air
// ---------------------------------------------------------------------------

void Explode_Cold(vector org, entity by, float damage, float radius)
{
	particle(org, '0 0 2', 44, 60);
	T_RadiusDamage(org, by, damage, radius, world);
	Team_Shake(org, 300, 0.3);
}

// Ice that has been thrown, and what comes off it
void Ice_Touch()
{
	if (other == self.owner || other.solid == SOLID_TRIGGER)
		return;
	float i;
	sound(self, CHAN_AUTO, "qdc/icebreak.ogg", 0.8, ATTN_NORM);
	particle(self.origin + '0 0 8', '0 0 4', 44, 90);
	Debris_Throw(self.origin + '0 0 8', '14 14 8', 6, '0.7 0.95 1.35', '0 0 1', 130);
	Hit_Elements(0, 1, 0, FALSE);
	Explode_Cold(self.origin + '0 0 6', self.owner, self.mi_splash, self.mi_radius);
	Hit_Clear();
	for (i = 0; i < self.count; i++)
	{
		float a = i * 6.283 / self.count + time;
		vector d = [cos(a), sin(a), 0];
		traceline(self.origin + '0 0 14', self.origin + d * 26 + '0 0 14', MOVE_NOMONSTERS, self);
		if (trace_fraction < 1)
			continue;
		entity m = Missile_Fire(self.owner, self.origin + d * 14 + '0 0 14', d * 330, "progs/qdc_shard.mdl", self.mi_splash * 0.4);
		m.mi_cold = 1;
		m.scale = 0.8;
		m.count = 44;
		m.nextthink = time + 0.9;
	}
	remove(self);
}

entity Ice_Lob(entity from, vector org, vector to, float dmg, float radius, float pieces)
{
	entity m = Grenade_Lob(from, org, to, dmg, radius, 3);
	setmodel(m, "progs/qdc_boulder.mdl");
	setsize(m, '0 0 0', '0 0 0');
	m.colormod = '0.75 1.1 1.7';
	m.abslight = 0.45;
	m.scale = 0.34;
	m.count = pieces;
	m.touch = Ice_Touch;
	m.think = SUB_Remove;
	return m;
}

entity Shard_Shoot(vector ofs, vector at, float sp, float dmg, float yaw)
{
	entity m = Mon_Shoot(ofs, at, sp, "progs/qdc_shard.mdl", dmg, yaw);
	m.mi_cold = 1;
	m.count = 44;
	m.abslight = 0.5;
	m.noise = "weapons/tink1.wav";
	return m;
}

// One breath's worth of fire. It grows and is gone.
void Puff_Think()
{
	self.nextthink = time + 0.05;
	self.scale = self.scale * 1.13;
	self.alpha = bound(0.05, (self.attack_finished - time) * 3, 1);
	particle(self.origin, '0 0 1', 234, 4);
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && p.takedamage && time > p.puff_next && vlen(p.origin - self.origin) < 26 + self.scale * 24)
		{
			p.puff_next = time + 0.3;
			Hit_Elements(self.mi_fire, 0, 0, FALSE);
			T_Damage(p, self.owner, self.mi_damage, FlatDir(self.origin, p.origin), 20, 0, FALSE);
			Hit_Clear();
		}
	traceline(self.origin, self.origin + self.velocity * 0.05, MOVE_NOMONSTERS, self);
	if (trace_fraction < 1)
	{
		if (random() < 0.25)
			Patch_Leave(self.owner, self.origin, self.mi_fire, 0, 2.5);
		self.attack_finished = min(self.attack_finished, time + 0.1);
		self.velocity = self.velocity * 0.1;
	}
	if (time > self.attack_finished)
		remove(self);
}

entity Puff(entity by, vector org, vector vel, float dmg, float fire, float secs, float size)
{
	entity m = spawn();
	m.owner = by;
	m.classname = "puff";
	m.solid = SOLID_NOT;
	m.movetype = MOVETYPE_NOCLIP;
	m.pvsflags = PVSF_IGNOREPVS;
	setmodel(m, "progs/lavaball.mdl");
	m.scale = size;
	m.avelocity = randomvec() * 400;
	m.velocity = vel;
	m.effects = EF_FULLBRIGHT;
	m.mi_damage = dmg;
	m.mi_fire = fire;
	m.attack_finished = time + secs;
	setorigin(m, org);
	m.think = Puff_Think;
	m.nextthink = time + 0.05;
	return m;
}

// A coal out of the censer: where it lands stays lit
void Coal_Touch()
{
	if (other == self.owner || other.solid == SOLID_TRIGGER)
		return;
	Hit_Elements(4, 0, 0, FALSE);
	Explode(self.origin + '0 0 6', self.owner, self.mi_splash, self.mi_radius, world);
	Hit_Clear();
	Patch_Leave(self.owner, self.origin + '0 0 10', 5, 0, 5);
	remove(self);
}

// ---------------------------------------------------------------------------
// Blows. TRUE if this was one of ours.
// ---------------------------------------------------------------------------
float Beast_Melee(float t, float f)
{
	vector gr;
	if (Deep_One(t))
		return Deep_Melee(t, f);
	if (t == MON_WETHER)
		return Wether_Melee(f);
	switch (t)
	{
	case MON_WHELP:
		if (f == 3 || f == 6) { Mon_Hit(44, 9, 50); sound(self, CHAN_WEAPON, "demon/dhit2.wav", 0.6, ATTN_NORM); }
		walkmove(self.angles_y, 4);
		return TRUE;
	case MON_YETI:
		if (f == 4 || f == 7)
		{
			Mon_Face();
			Mon_Hit(68, 16, 170);
			sound(self, CHAN_WEAPON, "shambler/smack.wav", 0.8, ATTN_NORM);
		}
		if (f == 5) walkmove(self.angles_y, 10);
		return TRUE;
	case MON_BLOODMANE:
		if (f == 4 || f == 6)
		{
			entity meal = self.enemy;
			float whole = meal.health;
			Mon_Face();
			Mon_Hit(70, 17, 150);
			sound(self, CHAN_WEAPON, "demon/dhit2.wav", 1, ATTN_NORM);
			if (meal.health < whole)
				self.health = min(self.max_health, self.health + self.max_health * 0.05);
		}
		walkmove(self.angles_y, 4);
		return TRUE;
	case MON_MACER:
		if (f >= 2 && f <= 4) walkmove(self.angles_y, 5);
		if (f == 3) sound(self, CHAN_WEAPON, "knight/sword2.wav", 1, ATTN_NORM);
		if (f == 5)
		{
			Mon_Hit(54, 20, 240);
			sound(self, CHAN_WEAPON, "shambler/smack.wav", 0.8, ATTN_NORM);
			makevectors([0, self.angles_y, 0]);
			gr = self.origin + v_forward * 44 - '0 0 20';
			particle(gr, '0 0 4', 100, 40);
			Boom_Later(gr, self, Mon_Dmg(7), 80, 0.05, FALSE);
		}
		return TRUE;
	case MON_BULWARK:
		if (f == 2) sound(self, CHAN_WEAPON, "hknight/slash1.wav", 1, ATTN_NORM);
		if (f == 4) { walkmove(self.angles_y, 12); Mon_Hit(58, 12, 430); sound(self, CHAN_WEAPON, "hknight/hit.wav", 1, ATTN_NORM); }
		if (f == 6) { self.shield_down = max(self.shield_down, time + 0.5); Mon_Hit(60, 17, 90); }
		return TRUE;
	case MON_CENSER:
		if (f == 2) sound(self, CHAN_WEAPON, "knight/sword1.wav", 1, ATTN_NORM);
		if (f == 4 || f == 6)
		{
			Hit_Elements(4, 0, 0, FALSE);
			Mon_Hit(58, 10, 120);
			Hit_Clear();
			particle(self.origin + '0 0 20', '0 0 2', 234, 20);
		}
		return TRUE;
	}
	return FALSE;
}

float Beast_Shoot(float t, float f)
{
	entity m;
	float i;
	vector at = self.enemy.origin + '0 0 4';
	if (Deep_One(t))
		return Deep_Shoot(t, f);
	if (t == MON_WETHER)
		return Wether_Shoot(f);
	switch (t)
	{
	case MON_YETI:
		if (f < 5) { Mon_Face(); self.m_aim = self.enemy.origin + self.enemy.velocity * 0.4; }
		if (f == 1) sound(self, CHAN_VOICE, "qdc/yetihurt.ogg", 0.8, ATTN_NORM);
		if (f == 5)
		{
			sound(self, CHAN_WEAPON, "weapons/grenade.wav", 0.8, ATTN_NORM);
			Ice_Lob(self, self.origin + '0 0 62', self.m_aim, 25 * (self.qdc_elite ? 1.3 : 1), 96, self.qdc_elite ? 7 : 0);
		}
		return TRUE;
	case MON_RIMED:
		if (f < 3) { Mon_Face(); self.m_aim = at; }
		if (f >= 3 && f <= 5)
		{
			sound(self, CHAN_WEAPON, "weapons/spike2.wav", 0.8, ATTN_NORM);
			m = Shard_Shoot('24 6 12', self.m_aim, 410, 8, (f - 4) * 8);
			m.scale = 0.6;
		}
		return TRUE;
	case MON_CENSER:
		if (f < 4) Mon_Face();
		if (f == 4 || (f == 6 && self.qdc_elite))
		{
			sound(self, CHAN_WEAPON, "hknight/attack1.wav", 0.8, ATTN_NORM);
			m = Grenade_Lob(self, self.origin + '0 0 34', self.enemy.origin + self.enemy.velocity * 0.45, 15 * (self.qdc_elite ? 1.3 : 1), 80, 3);
			setmodel(m, "progs/lavaball.mdl");
			setsize(m, '0 0 0', '0 0 0');
			m.scale = 0.7;
			m.effects = EF_DIMLIGHT;
			m.touch = Coal_Touch;
			m.think = SUB_Remove;
		}
		return TRUE;
	case MON_WYRMLING:
		if (f < 2)
		{
			Mon_Face();
			self.m_aim = at;
			particle(self.origin + '0 0 10', '0 0 2', 234, 10);
		}
		if (f == 1) sound(self, CHAN_WEAPON, "qdc/breath.ogg", 0.5, ATTN_NORM);
		if (f >= 2)
		{
			makevectors([0, self.angles_y, 0]);
			vector org = self.origin + v_forward * 34 + '0 0 6';
			vector d = normalize(self.m_aim + (at - self.m_aim) * (f - 2) * 0.12 - org);
			for (i = 0; i < 2; i++)
				Puff(self, org, (d + randomvec() * 0.1) * (330 + random() * 60), Mon_Dmg(4), 3, 0.62, 0.3);
		}
		return TRUE;
	}
	return FALSE;
}

// It has come down again
void Beast_Lands()
{
	if (self.qdc_mon == MON_BLOODMANE)
	{
		vector gr = self.origin - '0 0 20';
		sound(self, CHAN_BODY, "shambler/smack.wav", 1, ATTN_NORM);
		particle(gr, '0 0 5', 100, 100);
		particle(gr, '0 0 3', 44, 60);
		Boom_Later(gr, self, Mon_Dmg(17), 130, 0.05, FALSE);
		Team_Shake(gr, 300, 0.35);
	}
	if (self.qdc_mon == MON_MACER && self.enemy.health > 0 && FlatDist(self.origin, self.enemy.origin) < 100)
		Mon_StartAttack(1, 18, 6, 0.09);         // and the mace comes after
}

// A rimed one goes to pieces, a moment after it has fallen
void Rime_Burst()
{
	float i;
	sound(self, CHAN_AUTO, "qdc/icebreak.ogg", 0.8, ATTN_NORM);
	particle(self.origin, '0 0 3', 44, 70);
	entity by = self.owner;
	if (by.classname != "enemy" && by.classname != "dying")
		by = self;
	for (i = 0; i < 6; i++)
	{
		float a = i * 1.047 + self.angles_y;
		vector d = [cos(a), sin(a), 0];
		entity m = Missile_Fire(by, self.origin + d * 12 + '0 0 16', d * 300, "progs/qdc_shard.mdl", self.mi_damage);
		m.mi_cold = 1;
		m.scale = 0.6;
		m.count = 44;
		m.nextthink = time + 0.55;
	}
	remove(self);
}

void Beast_Dies(entity e)
{
	if (Deep_One(e.qdc_mon))
		Deep_Dies(e);
	if (e.qdc_mon != MON_RIMED)
		return;
	entity m = spawn(), oself = self;
	m.classname = "enemy_ice";
	m.owner = e;
	m.angles_y = random() * 360;
	setorigin(m, e.origin);
	self = e;
	m.mi_damage = Mon_Dmg(7);
	self = oself;
	m.think = Rime_Burst;
	m.nextthink = time + 0.55;
	Mark(MARK_STORM, e.origin - '0 0 22', 60, 0.55);
}
