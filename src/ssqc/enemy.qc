// enemy.qc
// The phase 1 enemy: a grave knight (uses Quake's knight model and sounds).
// It runs at you, winds up a sword swing you can read from above, and
// staggers when you hit it hard.

// Animation frames in progs/knight.mdl
#define KN_STAND1    0   // 9 frames
#define KN_RUN1      9   // 8 frames
#define KN_PAIN1     28  // 3 frames
#define KN_PAINB1    31  // 11 frames (big stagger)
#define KN_ATTACK1   42  // 11 frames (wind-up, swing, recover)
#define KN_DEATH1    76  // 10 frames
#define KN_DEATHB1   86  // 11 frames

void enemy_run();
void enemy_stand();

// Find the nearest living player this enemy can see.
entity Enemy_FindTarget()
{
	entity p = find(world, classname, "player");
	entity best = world;
	float bestdist = 1400;
	while (p)
	{
		if (p.health > 0 && p.takedamage)
		{
			float d = vlen(p.origin - self.origin);
			if (d < bestdist)
			{
				traceline(self.origin + '0 0 20', p.origin + '0 0 20', TRUE, self);
				if (trace_fraction == 1)
				{
					best = p;
					bestdist = d;
				}
			}
		}
		p = find(p, classname, "player");
	}
	return best;
}

float Enemy_Common()
{
	Flash_Update(self);
	if (HitStop_Frozen())
		return TRUE;
	return FALSE;
}

void Enemy_FaceEnemy()
{
	self.ideal_yaw = vectoyaw(self.enemy.origin - self.origin);
	changeyaw();
}

// ---------------------------------------------------------------------------
// Idle
// ---------------------------------------------------------------------------
void enemy_stand()
{
	if (Enemy_Common())
		return;
	self.nextthink = time + 0.1;

	self.frame = self.frame + 1;
	if (self.frame < KN_STAND1 || self.frame > KN_STAND1 + 8)
		self.frame = KN_STAND1;

	entity t = Enemy_FindTarget();
	if (t)
	{
		self.enemy = t;
		self.goalentity = t;
		if (random() < 0.5)
			sound(self, CHAN_VOICE, "knight/ksight.wav", 1, ATTN_NORM);
		self.think = enemy_run;
		self.frame = KN_RUN1;
	}
}

// ---------------------------------------------------------------------------
// Attack: frames 0-3 are the wind-up (readable warning), 4-6 the swing.
// ---------------------------------------------------------------------------
void enemy_attack()
{
	if (Enemy_Common())
		return;
	self.nextthink = time + 0.075;

	float f = self.frame - KN_ATTACK1;

	if (self.enemy.health <= 0)
	{
		self.think = enemy_run;
		self.frame = KN_RUN1;
		return;
	}

	if (f < 6)
		Enemy_FaceEnemy();
	if (f >= 3 && f <= 6)
		walkmove(self.angles_y, 4);

	if (f == 4)
		sound(self, CHAN_WEAPON, (random() < 0.5) ? "knight/sword1.wav" : "knight/sword2.wav", 1, ATTN_NORM);

	// The swing connects on frames 5-6, once per attack.
	if (f >= 5 && f <= 6 && !self.attack_state)
	{
		vector to = self.enemy.origin - self.origin;
		makevectors(self.angles);
		vector flat = FlatDir(self.origin, self.enemy.origin);
		vector fwd = v_forward;
		fwd_z = 0;
		fwd = normalize(fwd);
		if (FlatDist(self.origin, self.enemy.origin) < 84 && fabs(to_z) < 64 && flat * fwd > 0.3)
		{
			self.attack_state = TRUE;
			float dmg = autocvar_qdc_enemy_damage * (0.8 + random() * 0.4);
			T_Damage(self.enemy, self, dmg, flat, 160, 0.04, FALSE);
		}
	}

	self.frame = self.frame + 1;
	if (self.frame > KN_ATTACK1 + 10)
	{
		self.think = enemy_run;
		self.frame = KN_RUN1;
	}
}

// ---------------------------------------------------------------------------
// Chase
// ---------------------------------------------------------------------------
void enemy_run()
{
	if (Enemy_Common())
		return;
	self.nextthink = time + 0.1;

	// Lost the target? Look for another one, or go idle.
	if (!self.enemy || self.enemy.health <= 0 || !self.enemy.takedamage)
	{
		entity t = Enemy_FindTarget();
		if (!t)
		{
			self.enemy = world;
			self.goalentity = world;
			self.think = enemy_stand;
			self.frame = KN_STAND1;
			return;
		}
		self.enemy = t;
		self.goalentity = t;
	}

	self.frame = self.frame + 1;
	if (self.frame < KN_RUN1 || self.frame > KN_RUN1 + 7)
		self.frame = KN_RUN1;

	if (random() < 0.01)
		sound(self, CHAN_VOICE, "knight/idle.wav", 1, ATTN_IDLE);

	float d = FlatDist(self.origin, self.enemy.origin);
	if (d < 72 && fabs(self.enemy.origin_z - self.origin_z) < 64)
	{
		self.think = enemy_attack;
		self.frame = KN_ATTACK1;
		self.attack_state = FALSE;
		Enemy_FaceEnemy();
		return;
	}

	Enemy_FaceEnemy();
	movetogoal(autocvar_qdc_enemy_speed);
}

// ---------------------------------------------------------------------------
// Pain: short flinch for normal hits, a long stagger for heavy ones.
// ---------------------------------------------------------------------------
void enemy_pain_anim()
{
	if (Enemy_Common())
		return;
	self.nextthink = time + 0.07;
	self.frame = self.frame + 1;
	if (self.frame > self.anim_end)
	{
		self.think = enemy_run;
		self.frame = KN_RUN1;
	}
}

void Enemy_Pain(entity attacker, float damage)
{
	if (attacker.classname == "player")
	{
		self.enemy = attacker;
		self.goalentity = attacker;
	}

	if (time < self.pain_finished)
		return;

	sound(self, CHAN_VOICE, "knight/khurt.wav", 1, ATTN_NORM);

	if (damage >= 60)
	{
		// Big stagger: the reward for landing the heavy swing.
		self.frame = KN_PAINB1;
		self.anim_end = KN_PAINB1 + 10;
		self.pain_finished = time + 1.2;
	}
	else
	{
		self.frame = KN_PAIN1;
		self.anim_end = KN_PAIN1 + 2;
		self.pain_finished = time + 0.6;
	}
	self.think = enemy_pain_anim;
	self.nextthink = max(time + 0.07, self.hitstop_until);
}

// ---------------------------------------------------------------------------
// Death
// ---------------------------------------------------------------------------
void enemy_death_anim()
{
	if (Enemy_Common())
		return;
	self.nextthink = time + 0.08;
	if (self.frame < self.anim_end)
		self.frame = self.frame + 1;
	else
		MakeCorpse(self, "progs/h_knight.mdl");
}

void Enemy_Die(entity attacker, float overkill, float heavy)
{
	if (attacker.classname == "player")
		attacker.qdc_kills = attacker.qdc_kills + 1;

	vector dir = FlatDir(attacker.origin, self.origin);

	Loot_EnemyDrop(self.origin);

	if (overkill >= autocvar_qdc_gib_overkill)
	{
		GibExplode(self, "progs/h_knight.mdl", dir, heavy ? 560 : 380);
		return;
	}

	// A light kill: the body drops and stays.
	sound(self, CHAN_VOICE, "knight/kdeath.wav", 1, ATTN_NORM);
	self.classname = "dying";
	self.solid = SOLID_NOT;
	self.deadflag = DEAD_DYING;
	if (random() < 0.5)
	{
		self.frame = KN_DEATH1;
		self.anim_end = KN_DEATH1 + 9;
	}
	else
	{
		self.frame = KN_DEATHB1;
		self.anim_end = KN_DEATHB1 + 10;
	}
	self.think = enemy_death_anim;
	self.nextthink = max(time + 0.08, self.hitstop_until);
}

// ---------------------------------------------------------------------------
// Spawning
// ---------------------------------------------------------------------------
entity Enemy_Spawn(vector org)
{
	entity e = spawn();
	e.classname = "enemy";
	setmodel(e, "progs/knight.mdl");
	setsize(e, VEC_HULL_MIN, '16 16 40');
	setorigin(e, org);
	e.health = autocvar_qdc_enemy_health;
	e.max_health = e.health;
	e.takedamage = DAMAGE_AIM;
	e.solid = SOLID_SLIDEBOX;
	e.movetype = MOVETYPE_STEP;
	e.flags = FL_MONSTER;
	e.yaw_speed = 30;
	e.angles_y = random() * 360;
	e.th_pain = Enemy_Pain;
	e.th_die = Enemy_Die;
	e.frame = KN_STAND1;
	e.think = enemy_stand;
	e.nextthink = time + 0.1 + random() * 0.2;

	entity oself = self;
	self = e;
	droptofloor();
	self = oself;

	// Arrival effect so you can see where they come from.
	particle(e.origin, '0 0 3', 32, 80);
	sound(e, CHAN_VOICE, "knight/ksight.wav", 0.7, ATTN_NORM);
	return e;
}

// Is anything standing on this spot already?
float Spot_Occupied(vector org)
{
	entity e = findradius(org, 48);
	while (e)
	{
		if (e.solid == SOLID_SLIDEBOX || e.solid == SOLID_BBOX)
			return TRUE;
		e = e.chain;
	}
	return FALSE;
}

// Pick a spawn point, preferring ones away from players.
entity Pick_SpawnPoint(float mindist)
{
	entity s;
	float count = 0;
	for (s = find(world, classname, "qdc_enemy_spawn"); s; s = find(s, classname, "qdc_enemy_spawn"))
		count++;
	if (!count)
		return world;

	float tries;
	for (tries = 0; tries < 12; tries++)
	{
		float pick = floor(random() * count);
		s = find(world, classname, "qdc_enemy_spawn");
		while (pick > 0)
		{
			s = find(s, classname, "qdc_enemy_spawn");
			pick--;
		}

		float ok = !Spot_Occupied(s.origin);
		entity p;
		for (p = find(world, classname, "player"); p && ok; p = find(p, classname, "player"))
			if (vlen(p.origin - s.origin) < mindist)
				ok = FALSE;
		if (ok)
			return s;
	}
	return world;
}

// Called every server frame: keep the room topped up with enemies.
void Enemy_Director()
{
	if (time < next_spawn_check)
		return;
	next_spawn_check = time + 0.5;

	entity e;
	enemies_alive = 0;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		enemies_alive++;

	if (enemies_alive < autocvar_qdc_enemies)
	{
		entity s = Pick_SpawnPoint(320);
		if (!s)
			s = Pick_SpawnPoint(0);
		if (s)
		{
			Enemy_Spawn(s.origin);
			enemies_alive++;
			next_spawn_check = time + 1.2;
		}
	}
}

// Spawns a pack at once, to try out crowds (bound to F1).
void Enemy_Wave(float n)
{
	float i;
	for (i = 0; i < n; i++)
	{
		entity s = Pick_SpawnPoint(0);
		if (s)
			Enemy_Spawn(s.origin);
	}
}

// Map entity: a place where enemies appear.
void qdc_enemy_spawn()
{
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
}
