// mine.qc
// The Long Want. Dwarves dug it, for what is in the walls, and never saw a reason
// to stop. Three floors: the Adit, the Drifts, and at the bottom the Forge, where
// the one who is owed everything sits counting.
//
// Gem veins stand in the walls of all of it: click one, or hit it, till it gives.
//
// The fight at the bottom is with the room as much as with him:
//   four great props hold the roof up. Get him to run into one: it comes down on
//     him, his plate splits, and for a while he feels everything
//   his hammer: a ring on the floor where it is going to land
//   he stamps: jump that, or see stars
//   he runs at you in a straight line and doesn't turn
//   twice he goes up on the gantry and has the furnaces opened: iron runs down the
//     floor in lanes while his people throw things. Then he jumps back down

// ---------------------------------------------------------------------------
// Veins
// ---------------------------------------------------------------------------
void Quest_Vein(entity p);
void Quest_Boss(float place);
void Boss_Gone_Hall(entity lair);
void Lair_Spoils(entity attacker, vector o, float n, float first);
float Boss_First(float place);

void Vein_Die(entity attacker, float overkill, float heavy)
{
	vector o = self.origin;
	sound(self, CHAN_AUTO, "qdc/icebreak.ogg", 0.9, ATTN_NORM);
	particle(o + '0 0 20', '0 0 5', 145, 90);
	Debris_Throw(o + '0 0 24', '20 20 16', 8, self.qdc_tint, '0 0 1', 140);
	float r = random();
	loot_by = attacker;
	makevectors([0, self.angles_y, 0]);
	vector at = o + v_forward * 44 + '0 0 14';
	if (r < self.ch_gems)
		Loot_Drop(Gem_Random(0.12 + min(0.3, Threat() * 0.03)), at);
	else if (r < 0.75)
		Loot_Spawn(LOOT_GOLD, at, 25 + floor(random() * 30));
	loot_by = world;
	Quest_Vein(attacker);
	self.solid = SOLID_NOT;
	setmodel(self, "progs/qdc_vein0.mdl");
	self.takedamage = DAMAGE_NO;
	self.clickable = FALSE;
	self.effects = 0;
	self.abslight = 0.12;
	self.classname = "vein_dug";
	self.think = SUB_Null;
	self.nextthink = 0;
}

void Vein_Pain(entity attacker, float damage)
{
	sound(self, CHAN_BODY, (random() < 0.5) ? "weapons/tink1.wav" : "weapons/ric1.wav", 0.8, ATTN_NORM);
	particle(self.origin + '0 0 24', '0 0 2', 145, 14);
}

// ch_gems: how likely it is to be a good one
void qdc_vein()
{
	self.classname = "breakable";
	if (Wood_Gone(self))
	{
		remove(self);
		return;
	}
	float k = 1 + floor(random() * 4);
	setmodel(self, "progs/qdc_vein.mdl");
	self.qdc_tint = (k == 1) ? '1.7 0.5 0.5' : ((k == 2) ? '0.5 0.8 1.9' : ((k == 3) ? '0.5 1.6 0.6' : '1.5 0.6 1.8'));
	self.colormod = self.qdc_tint;
	self.solid = SOLID_BBOX;
	self.movetype = MOVETYPE_NONE;
	self.pvsflags = PVSF_IGNOREPVS;
	setsize(self, '-20 -20 0', '20 20 46');
	setorigin(self, self.origin);
	self.qdc_solidprop = TRUE;
	self.health = self.max_health = 40 * Threat_Health(Threat());
	self.takedamage = DAMAGE_AIM;
	self.clickable = TRUE;
	self.netname = "Gem vein";
	self.nm_title = "Break it open";
	self.th_die = Vein_Die;
	self.th_pain = Vein_Pain;
	self.drawflags = 6;
	self.abslight = 0.5;
	self.effects = EF_DIMLIGHT;
	if (!self.ch_gems)
		self.ch_gems = 0.3;
}

// ---------------------------------------------------------------------------
// The props that hold the roof up
// ---------------------------------------------------------------------------
void Prop_Rubble()
{
	self.frame += 1;
	if (self.frame < 7)
	{
		self.nextthink = time + 0.07;
		return;
	}
	self.think = SUB_Null;
	self.nextthink = 0;
}

void Prop_Fall(entity e)
{
	float i;
	e.classname = "prop_down";
	e.solid = SOLID_NOT;
	setorigin(e, e.origin);
	sound(e, CHAN_AUTO, "qdc/rubble.ogg", 1, ATTN_NONE);
	sound(e, CHAN_BODY, "weapons/r_exp3.wav", 1, ATTN_NONE);
	Debris_Throw(e.origin + '0 0 60', '40 40 80', 16, '0.6 0.5 0.42', '0 0 1', 260);
	Trap_Puff("qdc.dust", e.origin + '0 0 40', 60);
	Team_Shake(e.origin, 1500, 1);
	for (i = 0; i < 5; i++)
		Power_Rock(boss ? boss : world, e.origin + [crandom() * 210, crandom() * 210, 0], 22, 0.7 + random() * 0.7);
	e.think = Prop_Rubble;
	e.nextthink = time + 0.07;
}

void qdc_mineprop()
{
	self.classname = "mineprop";
	setmodel(self, "progs/qdc_mineprop.mdl");
	self.solid = SOLID_BBOX;
	self.movetype = MOVETYPE_NONE;
	self.pvsflags = PVSF_IGNOREPVS;
	setsize(self, '-34 -34 0', '34 34 150');
	setorigin(self, self.origin);
	Light_Update(self);
}

// ---------------------------------------------------------------------------
// Hadrak
// ---------------------------------------------------------------------------
#define DK_COME 0
#define DK_WALK 1
#define DK_SLAM 2
#define DK_STOMP 3
#define DK_AIM 4
#define DK_CHARGE 5
#define DK_CRACKED 6
#define DK_KEGS 7
#define DK_UP 8
#define DK_POUR 9
#define DK_DOWN 10
#define DK_DIE 11
#define DK_HEALTH 5000
#define DK_ROOM 800            // how far the floor goes from the middle

.float dk_went, dk_run;
.vector dk_to;
void KingLair_Think();

float DK_PropsLeft()
{
	entity e;
	float n = 0;
	for (e = find(world, classname, "mineprop"); e; e = find(e, classname, "mineprop"))
		n++;
	return n;
}

void DK_Folk(float n)
{
	entity e;
	float i, have = 0;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e != self && e.health > 0)
			have++;
	for (i = 0; i < n && have < 9; i++)
	{
		vector at = BW_Spot(self.bw_lair.origin, 420 + random() * 260);
		if (Spot_Occupied(at))
			continue;
		e = Mon_Create((i == 0 && BW_Phase() == 3) ? MON_IRONCLAD : ((random() < 0.4) ? MON_POWDER : MON_DELVER), at, 0, TRUE);
		Mon_Lesser(e);
		monsters_total += 1;
		have++;
	}
}

void DK_Home()
{
	entity p, l = self.bw_lair;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = 0;
	l.health = min(1, self.health / self.max_health + 0.4);
	l.think = KingLair_Think;
	l.nextthink = time + 6;
	boss = world;
	remove(self);
}

void DK_Choose(entity t, float d)
{
	float r = random(), ph = BW_Phase();
	if (self.dk_went < ph - 1)
	{
		self.dk_went = ph - 1;
		BW_Set(DK_UP, 0);
		return;
	}
	if (d < 150 && r < 0.5)
	{
		BW_Set(DK_SLAM, 0);
		return;
	}
	if (time > self.bw_call && r < 0.7)
	{
		self.bw_call = time + 24 - ph * 3;
		BW_Set(DK_KEGS, 0);
		return;
	}
	if (r < 0.62 && time > self.stomp_next)
	{
		self.stomp_next = time + 8;
		BW_Set(DK_STOMP, 0);
		return;
	}
	if (d > 170)
	{
		BW_Set(DK_AIM, 0);
		sound(self, CHAN_VOICE, "qdc/king1.ogg", 1, 0.3);
		return;
	}
	BW_Set(DK_SLAM, 0);
}

// One lane of iron across the floor, along y
void Pour_Think();
void DK_Lane(float x, float delay)
{
	float y;
	vector c = self.bw_lair.origin;
	for (y = -DK_ROOM + 60; y < DK_ROOM; y += 125)
	{
		vector o = c + [x, y, -20];
		if (Contents_At(o + '0 0 26') != CONTENT_EMPTY || FlatDist(o, c) > DK_ROOM)
			continue;
		Mark(MARK_FIRE, o, 68, delay);
	}
	entity e = spawn();
	e.owner = self;
	setorigin(e, c + [x, DK_ROOM, 0]);
	e.think = Pour_Think;
	e.nextthink = time + delay;
	e.count = 0;
}

void Pour_Think()
{
	entity k = self.owner, p;
	vector c = k.bw_lair.origin;
	self.nextthink = time + 0.05;
	if (k != boss || k.health <= 0)
	{
		remove(self);
		return;
	}
	if (!self.count)
		sound(self, CHAN_AUTO, "qdc/breath.ogg", 1, 0.4);
	self.count += 1;
	self.origin_y -= 75;
	setorigin(self, self.origin);
	if (self.origin_y < c_y - DK_ROOM)
	{
		remove(self);
		return;
	}
	vector o = [self.origin_x, self.origin_y, c_z - 10];
	if (FlatDist(o, c) > DK_ROOM)
		return;
	particle(o, '0 0 5', 234, 40);
	if (self.count % 2)
		Patch_Leave(k, o + '0 0 6', 7, 0, 4.5);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && p.takedamage && time > p.puff_next && fabs(p.origin_x - o_x) < 62 && fabs(p.origin_y - o_y) < 90)
		{
			p.puff_next = time + 0.8;
			entity oself = self;
			self = k;
			Hit_Elements(7, 0, 0, FALSE);
			BW_Hit(p, 26, 160);
			Hit_Clear();
			self = oself;
		}
}

void DK_Think()
{
	entity p, t = self.enemy, e;
	float d, f, ph = BW_Phase(), i;
	vector o, c = self.bw_lair.origin;
	self.nextthink = time + 0.1;
	self.hitstop_until = 0;
	Flash_Update(self);
	if (self.bw_mode == DK_DIE)
	{
		self.m_f += 1;
		self.frame = 56 + min(11, floor(self.m_f / 2));
		self.velocity = '0 0 0';
		if (self.m_f == 22)
		{
			sound(self, CHAN_AUTO, "qdc/coins.ogg", 1, ATTN_NONE);
			Team_Shake(self.origin, 1400, 0.8);
		}
		if (self.m_f > 40)
		{
			Boss_Gone_Hall(self.bw_lair);
			self.think = SUB_Null;
			self.nextthink = 0;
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
	if (!t || t.health <= 0 || t.classname != "player" || FlatDist(t.origin, c) > 1150 || random() < 0.008)
	{
		t = world;
		d = 99999;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && FlatDist(p.origin, c) < 1150 && vlen(p.origin - self.origin) * (0.6 + random()) < d)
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
		if (time > self.bw_last_seen + 4 && self.bw_mode != DK_UP && self.bw_mode != DK_POUR && self.bw_mode != DK_DOWN)
			DK_Home();
		return;
	}
	self.bw_last_seen = 0;
	d = FlatDist(self.origin, t.origin) - 44;
	self.m_f += 1;
	f = self.m_f;
	// Open: his plate glows where it has come apart
	self.colormod = (time < self.dk_split) ? '1.9 0.9 0.6' : '1 1 1';
	if (time < self.dk_split && random() < 0.5)
		particle(self.origin + [crandom() * 24, crandom() * 24, 20 + random() * 50], '0 0 1', 234, 5);

	switch (self.bw_mode)
	{
	case DK_COME:
		self.frame = f % 8;
		Mon_Face();
		if (f == 6)
		{
			sound(self, CHAN_VOICE, "qdc/king2.ogg", 1, ATTN_NONE);
			Team_Shake(self.origin, 1400, 0.5);
		}
		if (f >= 16)
		{
			self.takedamage = DAMAGE_AIM;
			self.bw_next = time + 0.4;
			BW_Set(DK_WALK, 0);
		}
		return;

	case DK_WALK:
		self.frame = 8 + f % 8;
		Mon_Face();
		if (f % 4 == 0)
			sound(self, CHAN_BODY, "player/land2.wav", 0.7, ATTN_NORM);
		if (d > 20)
			movetogoal((7 + ph * 1.5) * autocvar_qdc_enemy_speed);
		if (time > self.bw_next && (d < 170 || f > 9))
			DK_Choose(t, d);
		return;

	case DK_SLAM:
		// The hammer: one, and in the later rounds one more, and one more
		i = (f - 1) % 11;
		self.frame = 16 + min(7, floor(i * 0.75));
		if (i < 4)
		{
			Mon_Face();
			self.dk_to = self.origin + FlatDir(self.origin, t.origin) * bound(60, d + 44, 170);
		}
		if (i == 4)
			Mark(MARK_FIRE, self.dk_to - '0 0 22', 105, 0.35);
		if (i == 5)
			sound(self, CHAN_WEAPON, "hknight/slash1.wav", 1, 0.5);
		if (i == 7)
		{
			o = self.dk_to;
			Stomp_Under(self, o, 26, 108, 0.7, 380);
			sound(self, CHAN_WEAPON, "weapons/r_exp3.wav", 1, 0.3);
			particle(o - '0 0 14', '0 0 6', 234, 90);
			particle(o - '0 0 14', '0 0 4', 100, 120);
			Team_Shake(o, 700, 0.6);
			if (ph >= 2)
				Patch_Leave(self, o, 6, 0, 4);
		}
		if (f >= 11 * min(3, ph))
		{
			self.bw_next = time + 0.8;
			BW_Set(DK_WALK, 0);
		}
		return;

	case DK_STOMP:
		self.frame = 24 + min(7, floor(((f - 1) % 14) * 0.6));
		if (f == 1)
		{
			sound(self, CHAN_VOICE, "qdc/king1.ogg", 1, 0.3);
			Mark(MARK_STORM, self.origin - '0 0 22', 200, 1);
		}
		if (f == 10 || (f == 24 && ph >= 2) || (f == 38 && ph >= 3))
		{
			Stomp_Under(self, self.origin, 26, 150, 1.4, 360);
			Stomp(self, self.origin, 20, 950, 1.4);
			// It shakes something loose
			for (i = 0; i < 2 + ph; i++)
				Power_Rock(self, BW_Spot(t.origin, 40 + random() * 200), 18, 0.8 + random() * 0.8);
		}
		if (f >= 14 * min(3, ph))
		{
			self.bw_next = time + 0.8;
			BW_Set(DK_WALK, 0);
		}
		return;

	case DK_AIM:
		self.frame = 32 + (f & 1);
		if (f < 8)
			Mon_Face();
		self.bw_dir = FlatDir(self.origin, t.origin);
		makevectors([0, self.angles_y, 0]);
		for (i = 1; i < 14; i++)
			particle(self.origin + v_forward * i * 55 - '0 0 18', '0 0 0.6', 234, 3);
		if (f >= 11)
		{
			self.bw_dir = v_forward;
			self.dk_run = 1 + (ph == 3);
			BW_Set(DK_CHARGE, 0);
			sound(self, CHAN_VOICE, "qdc/king2.ogg", 1, 0.3);
		}
		return;

	case DK_CHARGE:
		self.nextthink = time + 0.05;
		self.frame = 34 + floor(f / 2) % 6;
		self.angles_y = vectoyaw(self.bw_dir);
		o = self.origin + self.bw_dir * 24;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && p.pw_hit != self.bw_until && FlatDist(p.origin, self.origin) < 74)
			{
				p.pw_hit = self.bw_until;
				BW_Hit(p, 32, 620);
				Player_Daze(p, 0.8);
			}
		// A prop, a wall, or he runs out of breath
		for (e = find(world, classname, "mineprop"); e; e = find(e, classname, "mineprop"))
			if (FlatDist(e.origin, o) < 84)
			{
				Prop_Fall(e);
				self.dk_split = time + 9;
				BW_Set(DK_CRACKED, 0);
				T_Damage(self, t, self.max_health * 0.05, '0 0 0', 0, 0, TRUE);
				if (self.health > 0 && !self.count)
				{
					self.count = 1;
					Team_Print("His plate has split\n\nThat's what the props are for");
				}
				return;
			}
		if (f % 5 == 0)
			sound(self, CHAN_BODY, "player/land2.wav", 1, 0.5);
		particle(self.origin - '0 0 20', '0 0 2', 100, 12);
		tracebox(self.origin + '0 0 4', self.mins, self.maxs, o + '0 0 4', MOVE_NOMONSTERS, self);
		if (trace_fraction < 1 || f > 34 || FlatDist(o, c) > DK_ROOM)
		{
			if (trace_fraction < 1 || FlatDist(o, c) > DK_ROOM)
			{
				Team_Shake(self.origin, 900, 0.5);
				sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, 0.3);
			}
			self.dk_run -= 1;
			self.bw_next = time + 0.6;
			BW_Set((self.dk_run > 0) ? DK_AIM : DK_WALK, 0);
			return;
		}
		setorigin(self, trace_endpos - '0 0 4');
		return;

	case DK_CRACKED:
		self.frame = 40 + f % 8;
		if (f >= 32)
		{
			self.bw_next = time + 0.4;
			BW_Set(DK_WALK, 0);
		}
		return;

	case DK_KEGS:
		self.frame = 48 + min(7, floor(f / 2));
		if (f < 5)
			Mon_Face();
		if (f == 2)
			sound(self, CHAN_VOICE, "qdc/king1.ogg", 1, 0.2);
		if (f == 8)
			DK_Folk(2 + party_size);
		if (f >= 8 && f < 11 + ph * 2 && f % 2 == 0)
		{
			e = Grenade_Lob(self, self.origin + '0 0 90', t.origin + t.velocity * 0.6 + [crandom() * 130, crandom() * 130, 0], 0, 120, 1.9);
			e.mi_splash = 26 * Threat_Damage(Threat()) / Threat_Damage(1);
			setmodel(e, "progs/qdc_keg.mdl");
			setsize(e, '0 0 0', '0 0 0');
			e.scale = 1.5;
			e.effects = EF_DIMLIGHT;
		}
		if (f >= 20)
		{
			self.bw_next = time + 0.6;
			BW_Set(DK_WALK, 0);
		}
		return;

	case DK_UP:
		// Up on the gantry, where nobody can owe him anything
		self.frame = 24 + min(7, f);
		if (f == 3)
		{
			sound(self, CHAN_VOICE, "qdc/king2.ogg", 1, ATTN_NONE);
			self.solid = SOLID_NOT;
			self.takedamage = DAMAGE_NO;
			self.clickable = FALSE;
			self.movetype = MOVETYPE_NOCLIP;
			setorigin(self, self.origin);
			Stomp(self, self.origin, 14, 420, 0.8);
		}
		if (f >= 3)
		{
			self.velocity = '0 0 620';
			self.alpha = bound(0.02, 1 - (f - 5) * 0.2, 1);
		}
		if (f >= 11)
		{
			self.velocity = '0 0 0';
			self.dk_run = 2 + ph;              // how many times the iron comes down
			Team_Print("\"OPEN THE TAPS\"");
			DK_Folk(1 + party_size);
			BW_Set(DK_POUR, 0);
		}
		return;

	case DK_POUR:
		self.frame = f % 8;
		self.velocity = '0 0 0';
		if (f % 32 == 5)
		{
			// Every other lane, and then the ones between
			for (i = -5; i <= 5; i++)
				if (((i + self.dk_run) & 1) && fabs(i * 125) < DK_ROOM)
					DK_Lane(i * 125, 1.5 + 0.06 * (i + 5));
			self.dk_run -= 1;
		}
		if (f % 9 == 0)
			Power_Rock(self, t.origin + [crandom() * 160, crandom() * 160, 0], 18, 1);
		if (self.dk_run <= 0 && f % 32 == 28)
		{
			self.dk_to = [t.origin_x, t.origin_y, c_z + 2];
			if (FlatDist(self.dk_to, c) > DK_ROOM - 180)
				self.dk_to = c + FlatDir(c, self.dk_to) * (DK_ROOM - 180);
			for (e = find(world, classname, "mineprop"); e; e = find(e, classname, "mineprop"))
				if (FlatDist(e.origin, self.dk_to) < 110)
					self.dk_to = e.origin + FlatDir(e.origin, c) * 120 + '0 0 26';
			Mark(MARK_FIRE, self.dk_to - '0 0 22', 240, 1.3);
			BW_Set(DK_DOWN, 0);
		}
		return;

	case DK_DOWN:
		if (f == 8)
		{
			setorigin(self, self.dk_to + '0 0 520');
			self.velocity = '0 0 -1040';
			self.alpha = 1;
			self.frame = 30;
			sound(self, CHAN_VOICE, "qdc/king1.ogg", 1, ATTN_NONE);
		}
		if (f >= 13)
		{
			self.velocity = '0 0 0';
			self.movetype = MOVETYPE_STEP;
			self.solid = SOLID_SLIDEBOX;
			self.takedamage = DAMAGE_AIM;
			self.clickable = TRUE;
			setorigin(self, self.dk_to);
			droptofloor();
			Stomp_Under(self, self.origin, 36, 240, 1.6, 560);
			Stomp(self, self.origin, 22, 1000, 1.4);
			te_explosion(self.origin);
			self.bw_next = time + 1.2;
			BW_Set(DK_WALK, 0);
		}
		return;
	}
}

void DK_Pain(entity attacker, float damage)
{
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 3;
	sound(self, CHAN_VOICE, (time < self.dk_split) ? "qdc/king3.ogg" : "hknight/hit.wav", 0.9, 0.5);
}

void DK_Die(entity attacker, float overkill, float heavy)
{
	vector o = self.origin;
	self.bw_mode = DK_DIE;
	self.m_f = 0;
	self.clickable = FALSE;
	self.solid = SOLID_NOT;
	self.takedamage = DAMAGE_NO;
	self.effects = 0;
	self.alpha = 1;
	self.colormod = '1 1 1';
	self.nextthink = time + 0.1;
	sound(self, CHAN_VOICE, "qdc/king3.ogg", 1, ATTN_NONE);
	Lair_Spoils(attacker, o, 6, Boss_First(PLACE_MINE));
	Epic_Drop(o + '0 -50 16', Boss_First(PLACE_MINE) ? 0.5 : 0.15);
	float i;
	for (i = 0; i < 3; i++)
		Loot_Drop(Gem_Random(0.5), o + [i * 30 - 30, 60, 16]);
	Loot_Spawn(LOOT_GOLD, o + '50 0 16', 400);
	Graft_Boss(o + '-60 -40 16', self.netname);
	Team_Print("Hadrak Nine-Debts is dead\n\nHe was owed for the hill, the road, the snow and\nthe light. It's all in a book. You're in it");
	Quest_Boss(PLACE_MINE);
}

void KingLair_Think()
{
	self.nextthink = time + 0.2;
	entity p = Player_Near(self.origin, 640), e;
	if (!p || !p.qdc_class || boss)
		return;
	e = spawn();
	boss = e;
	e.classname = "enemy";
	e.netname = "Hadrak Nine-Debts";
	e.bw_lair = self;
	e.qdc_mon = MON_IRONCLAD;
	setmodel(e, "progs/qdc_dwarfking.mdl");
	setsize(e, '-32 -32 -24', '32 32 72');
	Gore_Set(e, "horror", BLOOD_RED);
	e.solid = SOLID_SLIDEBOX;
	e.movetype = MOVETYPE_STEP;
	e.flags = FL_MONSTER;
	e.pvsflags = PVSF_IGNOREPVS;
	e.takedamage = DAMAGE_NO;
	e.clickable = TRUE;
	e.health = DK_HEALTH * BOSS_TOUGH * autocvar_qdc_enemy_health * Threat_Health(Threat()) / Threat_Health(1);
	Party_Ready(e);
	e.max_health = e.health;
	if (self.health)
		e.health = e.max_health * self.health;
	e.m_heavybody = 0.001;
	e.xp_base = 520;
	e.enemy = e.goalentity = p;
	e.th_pain = DK_Pain;
	e.th_die = DK_Die;
	e.dk_plate = 0.5;
	e.colormod = e.qdc_tint = '1 1 1';
	e.bw_call = time + 14;
	e.stomp_next = time + 8;
	entity oself = self;
	self = e;
	setorigin(self, self.bw_lair.origin + '0 60 4');
	droptofloor();
	self.angles_y = vectoyaw(p.origin - self.origin);
	e.dk_went = BW_Phase() - 1;
	BW_Set(DK_COME, 0);
	self.think = DK_Think;
	self.nextthink = time + 0.1;
	Boss_Tell();
	self = oself;
	Team_Print("HADRAK NINE-DEBTS\n\n\"And what do YOU owe me?\"");
	self.think = SUB_Null;
	self.nextthink = 0;
}

// height: how far he goes from here. target: what opens when he is dead
void qdc_kinglair()
{
	self.classname = "kinglair";
	self.solid = SOLID_NOT;
	self.think = KingLair_Think;
	self.nextthink = time + 2;
}

// ---------------------------------------------------------------------------
// The hall at the bottom, and what stands about in the rest of it
// ---------------------------------------------------------------------------
void Place_Forge(vector pit)
{
	float px = floor((pit_x - gd_ox) / QDC_TILE), py = floor((pit_y - gd_oy) / QDC_TILE), i, a;
	entity e;
	for (i = 0; i < 4; i++)
	{
		e = spawn();
		setorigin(e, pit + [((i & 1) ? 1 : -1) * 7 * QDC_TILE, ((i & 2) ? 1 : -1) * 6 * QDC_TILE, 0]);
		Gen_As(e, qdc_mineprop);
	}
	for (i = 0; i < 18; i++)
	{
		a = (i + 0.5) * 20;
		makevectors([0, a, 0]);
		if (v_forward_y < -0.9 || v_forward_y > 0.9)
			continue;
		Decor_Named((i % 3 == 0) ? "orecart" : ((i % 3 == 1) ? "goldpile" : "anvil"));
		Place_Put(rint(px + v_forward_x * 13), rint(py + v_forward_y * 13), (a + 180) % 360, '0 0 0', FALSE);
	}
}

// A vein or two in every room
void Put_Veins(float c)
{
	float i, n = 1 + (Rnd() < 0.45);
	for (i = 0; i < n; i++)
	{
		if (!Gen_WallSpot(c, 14, TRUE, 20))
			return;
		entity e = spawn();
		setorigin(e, Grid_Pos(spot_x, spot_y) + wall_dir * 12);
		e.angles = [0, wall_yaw, 0];
		Tile_Use(spot_x, spot_y, 0);
		Tile_Keep(spot_x, spot_y);
		tile_used[spot_y * gd_w + spot_x] = 2;
		e.ch_gems = 0.24;
		Gen_As(e, qdc_vein);
	}
}
