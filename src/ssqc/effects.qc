// effects.qc
// Burning, freezing and poison, for monsters and heroes alike, plus the
// patches of fire and poison left on the floor.
//
//   Fire    burns for 3 seconds
//   Cold    slows for 2.5 seconds; heavy blows can freeze ordinary monsters
//           solid, and a frozen one shatters when it dies
//   Poison  works for 5 seconds, builds up with more hits, and weakens the
//           victim's own blows by a quarter

void T_Damage(entity targ, entity attacker, float damage, vector dir, float knockback, float stop, float heavy);
void Explode(vector org, entity attacker, float damage, float radius, entity ignore);

// The colour something should be right now, given what it is suffering from.
vector Fx_Tint(entity e)
{
	vector v = e.qdc_tint;
	float burn = (time < e.fx_burn_until), cold = (time < e.fx_cold_until), pois = (time < e.fx_pois_until);
	if (time < e.fx_frozen_until)
		return '0.55 1.1 2.4';
	if (!burn && !cold && !pois)
		return v;
	if (v == '0 0 0')
		v = '1 1 1';
	if (cold) v = [v_x * 0.55, v_y * 0.85, v_z * 1.8];
	if (burn) v = [v_x * 1.9, v_y * 0.9, v_z * 0.45];
	if (pois) v = [v_x * 0.6, v_y * 1.6, v_z * 0.5];
	return v;
}

// Set the elements the next blows carry, then clear them again.
void Hit_Elements(float fire, float cold, float pois, float heavy)
{
	hit_fire = fire;
	hit_cold = cold;
	hit_pois = pois;
	hit_heavy = heavy;
}
void Hit_Clear() { Hit_Elements(0, 0, 0, 0); }
float Res_Through(entity p, float kind);       // combat.qc

void Fx_Apply(entity t, entity by, float fire, float cold, float pois, float heavy)
{
	if (t.health <= 0 || t.qdc_solidprop || time < t.protect_until)
		return;
	if (t.classname == "player")
	{
		fire = fire * Res_Through(t, RES_FIRE);
		pois = pois * Res_Through(t, RES_POIS);
	}
	if (fire)
	{
		t.fx_burn = (time < t.fx_burn_until) ? max(t.fx_burn, fire) : fire;
		t.fx_burn_until = time + 3;
		t.fx_by = by;
	}
	if (cold)
	{
		t.fx_cold_until = max(t.fx_cold_until, time + 2.5 * ((t.classname == "player") ? Res_Through(t, RES_COLD) : 1));
		// Only ordinary monsters freeze solid.
		if (t.classname == "enemy" && !t.qdc_elite && t != boss && time > t.fx_frozen_until + 2 && random() < (heavy ? 0.65 : 0.1))
		{
			t.fx_frozen_until = time + 1.6;
			sound(t, CHAN_BODY, "weapons/tink1.wav", 1, ATTN_NORM);
			particle(t.origin, '0 0 2', 44, 40);
		}
	}
	if (pois)
	{
		t.fx_pois = (time < t.fx_pois_until) ? min(t.fx_pois + pois * 0.5, pois * 3) : pois;
		t.fx_pois_until = time + 5;
		t.fx_by = by;
	}
}

void Fx_Dot(entity t, float dmg)
{
	entity by = t.fx_by;
	if (by.health <= 0 || (by.classname != "player" && by.classname != "enemy"))
		by = world;
	dmg_dot = TRUE;
	T_Damage(t, by, dmg, '0 0 0', 0, 0, FALSE);
	dmg_dot = FALSE;
}

void Fx_TickOne(entity e, float hurt)
{
	float burn = (time < e.fx_burn_until), cold = (time < e.fx_cold_until), pois = (time < e.fx_pois_until);
	if (burn) particle(e.origin + [crandom() * 12, crandom() * 12, crandom() * 16], '0 0 3', 234, 6);
	if (cold) particle(e.origin + [crandom() * 14, crandom() * 14, crandom() * 20], '0 0 -0.5', 44, 3);
	if (pois) particle(e.origin + [crandom() * 14, crandom() * 14, crandom() * 16], '0 0 1.5', 56, 4);
	if (!e.flash_until)
		e.colormod = Fx_Tint(e);
	if (e.classname == "player")
		e.qdc_movespeed = (time < e.daze_until) ? 0 : e.st_move * (cold ? 0.62 : 1) * ((time < e.haste_until) ? 1 + e.haste_move / 100 : 1) * ((time < e.shroud_until) ? 1.2 : 1) * Drink_Move(e);
	if (!hurt || e.health <= 0 || !e.takedamage)
		return;
	if (burn) Fx_Dot(e, e.fx_burn * 0.5);
	if (pois && e.health > 0) Fx_Dot(e, e.fx_pois * 0.35);
}

// Called every server frame from StartFrame.
float fx_next, fx_count;
void Fx_Frame()
{
	if (time < fx_next)
		return;
	fx_next = time + 0.125;
	fx_count = (fx_count + 1) % 4;       // damage lands twice a second
	entity e, nx;
	for (e = find(world, classname, "enemy"); e; e = nx)
	{
		nx = find(e, classname, "enemy");
		if (e.fx_burn_until + e.fx_cold_until + e.fx_pois_until)
		{
			Fx_TickOne(e, !fx_count);
			if (time > e.fx_burn_until && time > e.fx_cold_until && time > e.fx_pois_until)
				e.fx_burn_until = e.fx_cold_until = e.fx_pois_until = 0;
		}
	}
	for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
		if (e.health > 0)
			Fx_TickOne(e, !fx_count);
}

void Fx_Clear(entity e)
{
	e.fx_burn_until = e.fx_cold_until = e.fx_pois_until = e.fx_frozen_until = 0;
}

// ---------------------------------------------------------------------------
// Fire and poison on the floor. Left by heroes it hurts monsters, left by
// monsters it hurts heroes.
// ---------------------------------------------------------------------------
float Has_Part(entity p, float k);
void Patch_Think()
{
	if (time > self.attack_finished)
	{
		remove(self);
		return;
	}
	self.nextthink = time + 0.2;
	float i;
	for (i = 0; i < 3; i++)
		particle(self.origin + [crandom() * 26, crandom() * 26, 2], self.mi_pois ? '0 0 0.8' : '0 0 2.5', self.mi_pois ? 56 : 234, 5);
	string who = self.count ? "enemy" : "player";
	entity e = findradius(self.origin, 60), nx;
	while (e)
	{
		nx = e.chain;
		if (e.classname == who && e.takedamage && FlatDist(e.origin, self.origin) < 38 + (self.count ? e.maxs_x - 16 : 0) && e.origin_z - self.origin_z < 50)
			if (!Has_Part(e, PT_WINGS) || random() < 0.3)
				Fx_Apply(e, self.owner, self.mi_fire, 0, self.mi_pois, FALSE);
		e = nx;
	}
}

void Patch_Leave(entity by, vector org, float fire, float pois, float life)
{
	traceline(org, org - '0 0 60', MOVE_NOMONSTERS, by);
	if (trace_fraction == 1 || Contents_At(trace_endpos + '0 0 3') != CONTENT_EMPTY)
		return;
	entity m = spawn();
	m.classname = "patch";
	m.owner = by;
	m.count = (by.classname == "player");
	m.mi_fire = fire;
	m.mi_pois = pois;
	m.attack_finished = time + life;
	m.think = Patch_Think;
	m.nextthink = time + 0.05;
	setorigin(m, trace_endpos + '0 0 3');
}

// An explosion a moment from now. With a mark, a ring shows where.
void Boom_Think()
{
	if (time < self.attack_finished)
	{
		self.nextthink = time + 0.1;
		float a = time * 5, i;
		if (self.count)
			for (i = 0; i < 6; i++)
				particle(self.origin + [cos(a + i * 1.05) * self.mi_radius * 0.6, sin(a + i * 1.05) * self.mi_radius * 0.6, -18], '0 0 1', 234, 4);
		return;
	}
	entity by = self.owner;
	if (by.classname != "player" && by.classname != "enemy")
		by = world;
	Hit_Elements(self.mi_fire, self.mi_cold, self.mi_pois, FALSE);
	Explode(self.origin, by, self.mi_splash, self.mi_radius, self.enemy);
	Hit_Clear();
	remove(self);
}

entity Boom_Later(vector org, entity by, float damage, float radius, float delay, float mark)
{
	entity m = spawn();
	m.classname = "boom";
	m.owner = by;
	m.mi_splash = damage;
	m.mi_radius = radius;
	m.count = mark;
	m.attack_finished = time + delay;
	m.think = Boom_Think;
	m.nextthink = time + 0.05;
	setorigin(m, org);
	if (mark && delay > 0.3 && by.classname != "player")
		Mark(MARK_FIRE, org - '0 0 16', radius, delay);
	return m;
}

// A ring of frost around someone.
void Frost_Nova(entity by, float radius, float cold)
{
	float i;
	for (i = 0; i < 20; i++)
	{
		vector d = [cos(i * 0.314), sin(i * 0.314), 0];
		particle(by.origin + d * 20 - '0 0 10', d * 10, 44, 8);
		particle(by.origin + d * radius * 0.7 - '0 0 10', d * 4, 44, 8);
	}
	sound(by, CHAN_AUTO, "hknight/hit.wav", 1, ATTN_NORM);
	entity e = findradius(by.origin, radius), nx;
	while (e)
	{
		nx = e.chain;
		if (e.classname == "enemy" && e.takedamage)
			Fx_Apply(e, by, 0, cold, 0, TRUE);
		e = nx;
	}
}
