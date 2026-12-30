// combat.qc
// Damage, knockback, hit stop and death.

.float last_hurt;

float Named_Guarded(entity e);
float Graft_Damage(entity targ, entity attacker, float damage);
vector BoxNearest(entity e, vector p);
void Graft_Struck(entity p, entity attacker);
float Graft_Rise(entity p);
void Nem_Remember(entity m, entity p, float damage, float fire, float cold, float pois);
float Nem_Takes(entity e, entity p, float damage, float fire, float cold, float heavy);
float Nem_Deals(entity e, float damage);
float Has_Part(entity p, float k);
.float st_set;               // sets this hero wears all of, 1 bit each (sets.qc)
void Leg_Kill(entity p, entity victim);
float Leg_Strikes(entity e, entity p, float damage);      // legends.qc
void Leg_Fare(entity p);

// This much armour stops half of a blow here
float Armour_Half() { return 20 + 3 * Threat(); }

// Life steal, and everything else that turns blows into health. However hard and however
// often you hit, all of it together gives back no more than this share of your health in
// a second. What isn't used is saved up for one second and no longer.
#define LEECH_SECOND 0.04
.float leech_left, leech_time;
void Leech_Heal(entity p, float n)
{
	float most = p.max_health * LEECH_SECOND;
	p.leech_left = min(most, p.leech_left + (time - p.leech_time) * most);
	p.leech_time = time;
	if (p.health <= 0 || p.health >= p.max_health)
		return;
	n = min(n, p.leech_left);
	p.leech_left -= n;
	Hero_Heal(p, n);
}

void Leech(entity p, float dealt)
{
	float k = p.st_leech;
	if (p.haste_kind == HASTE_BLOOD && time < p.haste_until)
		k += Sk(p, 10);          // Red Thirst
	if (k > 0 && p.health > 0)
		Leech_Heal(p, dealt * k / 100);
}

// Lifeline: some of what a Voidcaller does to monsters goes to whoever needs
// it most.
.float line_next;
void Lifeline(entity p, float dealt)
{
	entity q, best = world;
	float low = 0.995;
	for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
		if (q.health > 0 && q.max_health > 0 && q.health / q.max_health < low && vlen(q.origin - p.origin) < 800)
		{
			low = q.health / q.max_health;
			best = q;
		}
	if (!best)
		return;
	Leech_Heal(best, dealt * Sk(p, 10) / 100);
	if (time > p.line_next)
	{
		p.line_next = time + 0.35;
		pointparticles(particleeffectnum("qdc.heal"), best.origin, '0 0 30', 6);
	}
}

.float ward_until, ward;       // Last Light: % less damage

// How much of this gets through to somebody: 1 = all of it.
float Res_Through(entity p, float kind)
{
	switch (kind)
	{
	case RES_FIRE: return 1 - p.st_rfire / 100;
	case RES_COLD: return 1 - p.st_rcold / 100;
	case RES_POIS: return 1 - p.st_rpois / 100;
	case RES_STORM: return 1 - p.st_rstorm / 100;
	}
	return 1;
}

// Deal damage. dir is the flat direction of the blow (attacker -> target).
// knockback is speed in units per second. stop is hit stop duration.
float Beast_Shield(entity e, entity by, float heavy);      // beasts.qc
void Crake_Hit(entity e, entity attacker, float damage);
.float crk_mode;
float Night_More(entity e);        // clock.qc
.float pace;
float Boss_Pace(entity e, float damage);       // party.qc
void T_Damage(entity targ, entity attacker, float damage, vector dir, float knockback, float stop, float heavy)
{
	float kind = hit_kind;
	hit_kind = 0;
	if (!targ.takedamage || time < targ.protect_until || (targ.flags & FL_GODMODE))
		return;
	if (targ.classname == "brawler")
		return;                  // that is between them and somebody's fists (tavern.qc)
	if (targ.crk_mode)
	{
		Crake_Hit(targ, attacker, damage);        // (he can't be killed, only stopped: crake.qc)
		return;
	}
	if (targ.hz_core)
	{
		// One link of a long thing. A blast that catches many links at once
		// counts in full only the first time.
		entity core = targ.hz_core;
		if (attacker.classname != "player")
			return;
		if (core.hz_hittime != time)
		{
			core.hz_hittime = time;
			core.hz_hits = 0;
		}
		core.hz_hits += 1;
		Blood_Kind(BLOOD_GREEN, targ.origin + '0 0 12' - dir * 8, dir, 12);
		T_Damage(core, attacker, damage * ((core.hz_hits > 1) ? 0.15 : 0.8), dir, 0, 0, heavy);
		return;
	}

	// A burn or poison ticking: no blow, just health draining away.
	if (dmg_dot)
	{
		if (targ.pace)
			damage = Boss_Pace(targ, damage);
		targ.health = targ.health - ((targ.classname == "enemy") ? damage / Night_More(targ) : damage);
		if (targ.classname == "player")
			targ.last_hurt = time;
		if (targ.health <= 0 && !Graft_Rise(targ))
		{
			dmg_dot = FALSE;
			targ.takedamage = DAMAGE_NO;
			entity ds = self;
			self = targ;
			self.th_die(attacker, 0, FALSE);
			self = ds;
			dmg_dot = TRUE;
		}
		return;
	}

	// Elements. Put the globals away first: whatever dies may set off others.
	float fire = hit_fire, cold = hit_cold, pois = hit_pois, hv = hit_heavy;
	vector carried = [fire, cold, pois];
	Hit_Clear();
	if (attacker == targ || (attacker.classname == "player" && targ.classname == "player"))
		fire = cold = pois = 0;
	damage += fire + cold;
	// Blasts are fire, unless they are something else
	if (targ.classname == "player" && attacker != targ)
	{
		if (!kind)
			kind = fire ? RES_FIRE : (cold ? RES_COLD : (pois ? RES_POIS : (dmg_explosive ? RES_FIRE : 0)));
		damage = damage * Res_Through(targ, kind);
	}
	float drink = 0;
	if (attacker.classname == "enemy")
	{
		if (time < attacker.fx_pois_until)
			damage = damage * 0.75;          // poisoned: weaker blows
		if (attacker.nm_mods && targ.classname == "player")
		{
			if (attacker.nm_mods & NM_FIRE) fire = 6;
			if (attacker.nm_mods & NM_COLD) cold = 1;
			if (attacker.nm_mods & NM_POIS) pois = 6;
			if (attacker.nm_mods & NM_VAMP)
				drink = damage * (attacker.nemesis ? 2 : 4);      // (a nemesis has health enough)
		}
	}
	if (attacker.nemesis && targ.classname == "player")
		damage = Nem_Deals(attacker, damage);
	if (targ.nemesis)
		damage = Nem_Takes(targ, attacker, damage, fire, cold, heavy);
	if (damage >= 0)
		damage = Graft_Damage(targ, attacker, damage);
	if (damage < 0)
	{
		Hit_Elements(carried_x, carried_y, carried_z, hv);
		return;                 // it went past
	}
	if (drink && attacker.health > 0)
		attacker.health = min(attacker.max_health, attacker.health + drink);
	if (targ.nm_mods && Named_Guarded(targ))
		damage = damage * 0.2;
	if (targ.dk_plate)
		damage = damage * ((time < targ.dk_split) ? 1.35 : targ.dk_plate);      // see mine.qc and pans.qc

	// Difficulty: scale what monsters and traps do to players.
	if (targ.classname == "player" && attacker != targ)
		damage = damage * autocvar_qdc_enemy_damage * Threat_Damage(Threat()) * Party_Damage() * ((attacker == boss && boss) ? BOSS_BITE : 1);   // later levels bite harder
	if (targ.classname == "player" && attacker.classname == "enemy")
		damage = damage * Night_More(attacker);
	if (targ.classname == "enemy" && attacker.classname == "player")
	{
		damage = damage / Night_More(targ);
		if (time < targ.cry_until)
			damage = damage * (1 + targ.cry_dmg / 100);
		if (attacker.qdc_class == CLASS_VOIDCALLER && attacker.sk[6] && time < max(targ.fx_cold_until, targ.fx_frozen_until))
			damage = damage * (1 + Sk(attacker, 6) / 100);
	}

	if (attacker.classname == "player" && targ.classname == "enemy" && (attacker.st_rune || attacker.st_set))
		damage = Rune_Strikes(targ, attacker, damage, heavy);
	if (attacker.classname == "player" && targ.classname == "enemy" && attacker.st_leg >= LP_GLASS)
		damage = Leg_Strikes(targ, attacker, damage);
	if (targ.classname == "player" && (targ.st_leg & LP_GLASS) && attacker != targ)
		damage = damage * GLASS_MORE;
	if (targ.classname == "player" && attacker != targ && (targ.st_rune || targ.st_set))
	{
		damage = Rune_Takes(targ, attacker, damage);
		if (damage < 0)
		{
			Hit_Elements(carried_x, carried_y, carried_z, hv);
			return;
		}
	}

	if (targ.dr_kind)
		damage = damage * Drink_Takes(targ);
	if (time < targ.ward_until)
		damage = damage * (1 - targ.ward / 100);
	if (time < targ.oath_until)
		damage = damage * (1 - targ.oath / 100);

	if (Beast_Shield(targ, attacker, heavy))
		damage = damage * 0.12;

	// Armour blocks a share of every hit. On the first level 5 blocks 20%, 10 blocks 33%
	// and 20 blocks 50%. Deeper down it takes more to block as much.
	if (targ.st_armor > 0)
		damage = max(1, damage * Armour_Half() / (Armour_Half() + targ.st_armor));

	// Crates, barrels and walls: no blood, no knockback.
	if (targ.qdc_solidprop)
	{
		targ.colormod = '3 3 3';
		targ.flash_until = time + 0.09;
		targ.health = targ.health - damage;
		entity os = self;
		self = targ;
		if (self.health <= 0)
		{
			self.takedamage = DAMAGE_NO;
			self.th_die(attacker, -self.health, heavy);
		}
		else if (self.th_pain)
			self.th_pain(attacker, damage);
		self = os;
		Hit_Elements(carried_x, carried_y, carried_z, hv);
		return;
	}

	if (targ.pace && attacker.classname == "player")
		damage = Boss_Pace(targ, damage);
	if (attacker.classname == "player" && attacker.qdc_class == CLASS_VOIDCALLER && attacker.sk[10] && targ.classname == "enemy")
		Lifeline(attacker, min(damage, targ.health));
	targ.health = targ.health - damage;
	if (attacker.classname == "player" && targ.classname == "enemy")
		Nem_Remember(targ, attacker, damage, fire, cold, pois);

	// Last Breath: a killing blow doesn't, once in a while.
	if (targ.health <= 0 && (targ.st_leg & LP_REVIVE) && time > targ.leg_revive && targ.classname == "player")
	{
		targ.leg_revive = time + 120;
		targ.health = ceil(targ.max_health * 0.4);
		targ.protect_until = time + 2;
		centerprint(targ, "You cheat death");
		sound(targ, CHAN_AUTO, "misc/secret.wav", 1, ATTN_NORM);
		Glory(targ.origin, 45);
	}
	if (targ.health <= 0 && (targ.st_leg & LP_COIN) && targ.classname == "player")
		Leg_Fare(targ);
	if (targ.health <= 0)
		Graft_Rise(targ);
	if (targ.health > 0 && (fire || cold || pois))
		Fx_Apply(targ, attacker, fire, cold, pois, hv);

	// Flash the struck entity white so you can see what you hit.
	targ.colormod = '6 6 6';
	targ.flash_until = time + 0.09;

	// Blood where the blow landed.
	Blood_Kind(targ.blood, targ.origin + '0 0 12' - dir * 8, dir, heavy ? 20 : 10);

	// Knockback: push away and a little up so it leaves the ground.
	vector kick = dir * knockback + '0 0 1' * (knockback * 0.35);

	// Freeze both sides for a moment.
	if (stop > 0)
	{
		HitStop(targ, stop);
		if (attacker != targ && attacker.takedamage)
			HitStop(attacker, stop * 0.8);
	}

	if (targ.m_heavybody)
		kick = kick * targ.m_heavybody;     // big monsters barely budge
	if (targ.classname == "player" && Has_Part(targ, PT_WINGS))
		kick = kick * 2;
	if (targ.classname == "player" && Has_Part(targ, PT_SHELL))
		kick = kick * 0.1;

	if (targ.hitstop_until > time && targ.classname != "player")
		targ.hitstop_vel = targ.hitstop_vel + kick;
	else
	{
		targ.velocity = targ.velocity + kick;
		// Never so hard, or from so many blasts at once, that a hero sails over a
		// wall into a part of the level that is still locked.
		if (targ.classname == "player")
		{
			vector flat = [targ.velocity_x, targ.velocity_y, 0];
			if (vlen(flat) > 420)
				flat = normalize(flat) * 420;
			targ.velocity = [flat_x, flat_y, min(targ.velocity_z, 260)];
		}
		targ.flags = targ.flags - (targ.flags & FL_ONGROUND);
	}

	entity oself = self;
	self = targ;
	if (self.health <= 0)
	{
		float overkill = -self.health;
		self.takedamage = DAMAGE_NO;
		if (self.th_die)
			self.th_die(attacker, overkill, heavy);
	}
	else
	{
		if (self.th_pain)
			self.th_pain(attacker, damage);
	}
	self = oself;

	// Skin of the Furnace: attackers burn.
	if (targ.classname == "player" && (targ.st_leg & LP_THORNS) && attacker.classname == "enemy" && attacker.health > 0)
		Fx_Apply(attacker, targ, 14 * item_power, 0, 0, FALSE);
	if (targ.classname == "player" && targ.gr_pack)
		Graft_Struck(targ, attacker);
	// Barbed gear, and An Eye for an Eye
	float back = targ.st_thorn + ((time < targ.oath_until) ? targ.oath_back : 0);
	if (targ.classname == "player" && back && attacker.classname == "enemy" && attacker.health > 0 && attacker.takedamage && time > targ.thorn_time
		&& vlen(BoxNearest(attacker, targ.origin) - targ.origin) < 80)
	{
		targ.thorn_time = time + 0.3;
		T_Damage(attacker, targ, back, FlatDir(targ.origin, attacker.origin), 0, 0, FALSE);
	}
	Hit_Elements(carried_x, carried_y, carried_z, hv);
}

// ---------------------------------------------------------------------------
// Corpses: they stay on the floor and can be hacked apart.
// ---------------------------------------------------------------------------

void Corpse_Die(entity attacker, float overkill, float heavy)
{
	GibExplode(self, self.noise, FlatDir(attacker.origin, self.origin), heavy ? 380 : 240);
}

void Corpse_Pain(entity attacker, float damage)
{
	// Taking hits but not destroyed yet: just bleed.
}

void Corpse_Think()
{
	Flash_Update(self);
	if (HitStop_Frozen())
		return;
	self.nextthink = time + 0.1;
}

// Turn a dying entity into a corpse that can still be gibbed.
// headmodel is stored in .noise for when it bursts.
void MakeCorpse(entity e, string headmodel)
{
	e.classname = "corpse";
	e.noise = headmodel;
	e.health = autocvar_qdc_corpse_health;
	e.takedamage = DAMAGE_YES;
	e.solid = SOLID_TRIGGER;        // can be hit, doesn't block movement
	setsize(e, '-16 -16 -24', '16 16 -8');
	e.movetype = MOVETYPE_TOSS;
	e.th_pain = Corpse_Pain;
	e.th_die = Corpse_Die;
	e.think = Corpse_Think;
	e.nextthink = time + 0.1;
}
