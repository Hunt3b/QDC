// deep.qc
// The people of the mine and the people of the Pans, and how each of them fights.
// Bodies: tools/make_deep.py.
//
//   Delver      a pick, and no patience: hops in and swings twice
//   Powderman   keeps away and throws what he has. Kill him and the rest goes off
//   Ironclad    slow, and a boiler plate in front. Stamps: that ring stuns
//   Cured one   kept in salt since the sea went. What it touches gets thirsty
//   Flenser     a harpoon with a line on it. It doesn't want to come to you

void Player_Daze(entity p, float secs);
entity Stomp(entity by, vector o, float dmg, float far, float secs);

float Deep_One(float t) { return t >= MON_DELVER && t <= MON_FLENSER; }

void Deep_Setup(entity e, float t)
{
	switch (t)
	{
	case MON_DELVER:
		Gore_Set(e, "knight", BLOOD_RED);
		e.health = 125; e.m_speed = 11; e.m_melee = 48; e.m_far = 210; e.m_near = 90; e.m_cool = 3; e.m_flinch = 0.45;
		Mon_Sounds(e, "qdc/dwarf1.ogg", "qdc/dwarf2.ogg", "qdc/dwarf3.ogg", "");
		break;
	case MON_POWDER:
		Gore_Set(e, "knight", BLOOD_RED);
		e.health = 95; e.m_speed = 9; e.m_far = 480; e.m_cool = 3.2; e.m_flinch = 0.5;
		Mon_Sounds(e, "qdc/dwarf1.ogg", "qdc/dwarf2.ogg", "qdc/dwarf3.ogg", "");
		break;
	case MON_IRONCLAD:
		Gore_Set(e, "hellknight", BLOOD_RED);
		e.health = 390; e.m_speed = 6; e.m_melee = 58; e.m_far = 190; e.m_near = 0; e.m_cool = 5; e.m_flinch = 0.05;
		e.m_heavybody = 0.2;
		Mon_Sounds(e, "qdc/dwarf1.ogg", "hknight/pain1.wav", "qdc/dwarf3.ogg", "");
		break;
	case MON_CURED:
		Gore_Set(e, "zombie", BLOOD_RED);
		e.health = 135; e.m_speed = 8; e.m_melee = 46; e.m_flinch = 0.35;
		Mon_Sounds(e, "zombie/z_idle.wav", "zombie/z_pain.wav", "zombie/z_fall.wav", "");
		break;
	case MON_FLENSER:
		Gore_Set(e, "zombie", BLOOD_RED);
		e.health = 170; e.m_speed = 7; e.m_melee = 52; e.m_far = 470; e.m_near = 130; e.m_cool = 3.8; e.m_flinch = 0.2;
		e.m_heavybody = 0.6;
		Mon_Sounds(e, "zombie/z_idle.wav", "zombie/z_pain.wav", "zombie/z_fall.wav", "");
		break;
	}
}

float Deep_Melee(float t, float f)
{
	entity p = self.enemy;
	float whole = p.health;
	switch (t)
	{
	case MON_DELVER:
		if (f == 1 || f == 4) { Mon_Face(); sound(self, CHAN_WEAPON, "knight/sword2.wav", 0.8, ATTN_NORM); }
		if (f == 3 || f == 6) Mon_Hit(50, 13, 110);
		walkmove(self.angles_y, 4);
		return TRUE;
	case MON_IRONCLAD:
		if (f == 2) sound(self, CHAN_WEAPON, "hknight/slash1.wav", 1, ATTN_NORM);
		if (f == 5) { Mon_Hit(64, 24, 380); sound(self, CHAN_WEAPON, "hknight/hit.wav", 1, ATTN_NORM); }
		return TRUE;
	case MON_CURED:
		if (f == 3 || f == 6)
		{
			Mon_Hit(48, 11, 60);
			sound(self, CHAN_WEAPON, "zombie/z_shot1.wav", 0.7, ATTN_NORM);
			if (p.classname == "player" && p.health < whole)
			{
				p.stamina = max(0, p.stamina - p.stam_max * 0.3);
				particle(p.origin, '0 0 1', 14, 16);
			}
		}
		walkmove(self.angles_y, 4);
		return TRUE;
	case MON_FLENSER:
		if (f == 2) sound(self, CHAN_WEAPON, "knight/sword1.wav", 1, ATTN_NORM);
		if (f == 5) Mon_Hit(60, 20, 150);
		return TRUE;
	}
	return FALSE;
}

// The line: it has you, or it hasn't
void Harpoon_Touch()
{
	if (other == self.owner || other.solid == SOLID_TRIGGER)
		return;
	entity by = self.owner;
	if (other.classname == "player" && other.takedamage && by.health > 0)
	{
		T_Damage(other, by, self.mi_damage, normalize(self.velocity), 0, 0.05, FALSE);
		if (other.health > 0)
		{
			vector d = FlatDir(other.origin, by.origin);
			other.velocity = d * min(620, FlatDist(other.origin, by.origin) * 2.4) + '0 0 190';
			other.flags -= other.flags & FL_ONGROUND;
			particle(other.origin, d * 4, 73, 20);
			sound(other, CHAN_AUTO, "player/axhit1.wav", 1, ATTN_NORM);
			by.m_next = time;                // and now it can reach you
		}
	}
	else
		sound(self, CHAN_AUTO, "weapons/tink1.wav", 0.8, ATTN_NORM);
	remove(self);
}

void Harpoon_Fly()
{
	self.nextthink = time + 0.05;
	if (time > self.attack_finished || self.owner.health <= 0)
	{
		remove(self);
		return;
	}
	float i;
	vector a = self.owner.origin + '0 0 14';
	for (i = 1; i < 5; i++)
		particle(a + (self.origin - a) * (i / 5 + random() * 0.15), '0 0 0', 14, 1);
}

float Deep_Shoot(float t, float f)
{
	entity m;
	vector o;
	float i;
	switch (t)
	{
	case MON_POWDER:
		if (f < 5) { Mon_Face(); self.m_aim = self.enemy.origin + self.enemy.velocity * 0.5; }
		if (f == 1) sound(self, CHAN_VOICE, "qdc/hiss.ogg", 0.7, ATTN_NORM);
		if (f == 5)
		{
			m = Grenade_Lob(self, self.origin + '0 0 34', self.m_aim, 24 * (self.qdc_elite ? 1.3 : 1), 105, 1.7);
			setmodel(m, "progs/qdc_keg.mdl");
			setsize(m, '0 0 0', '0 0 0');
			m.effects = EF_DIMLIGHT;
		}
		return TRUE;
	case MON_IRONCLAD:
		// Up on one foot
		if (f == 1)
		{
			sound(self, CHAN_VOICE, "qdc/dwarf1.ogg", 1, ATTN_NORM);
			Mark(MARK_STORM, self.origin - '0 0 22', 90, 0.6);
		}
		if (f == 6)
		{
			o = self.origin;
			m = Stomp(self, o, 0, self.qdc_elite ? 330 : 240, 0.9);
			m.mi_damage = Mon_Dmg(12);
		}
		return TRUE;
	case MON_FLENSER:
		if (f < 4)
		{
			Mon_Face();
			self.m_aim = self.enemy.origin + '0 0 4';
			o = FlatDir(self.origin, self.m_aim);
			for (i = 1; i < 11; i++)
				particle(self.origin + o * i * 46 - '0 0 18', '0 0 0.6', 251, 3);
		}
		if (f == 5)
		{
			o = self.origin + '0 0 14';
			sound(self, CHAN_WEAPON, "qdc/crossbow.ogg", 1, ATTN_NORM);
			m = Missile_Fire(self, o + normalize(self.m_aim - o) * 26, normalize(self.m_aim - o) * 640, "progs/qdc_harpoon.mdl", Mon_Dmg(15));
			m.touch = Harpoon_Touch;
			m.think = Harpoon_Fly;
			m.nextthink = time + 0.05;
			m.attack_finished = time + 0.85;
		}
		return TRUE;
	}
	return FALSE;
}

// What he hadn't thrown yet
void Deep_Dies(entity e)
{
	if (e.qdc_mon != MON_POWDER)
		return;
	entity oself = self;
	self = e;
	entity m = Boom_Later(e.origin, e, Mon_Dmg(20), 110, 0.8, TRUE);
	self = oself;
	setmodel(m, "progs/qdc_keg.mdl");
	sound(m, CHAN_VOICE, "qdc/hiss.ogg", 1, ATTN_NORM);
}
