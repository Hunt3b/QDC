// fell.qc
// The high ground north of the graves. (If you would rather walk up there and
// see for yourself, stop reading here. Really.)
//
//
//
//
//
//
// The Weathering is where a falconer puts his birds out to sit on their blocks
// and look at the sky. This one is two hundred years old, has very good
// manners, and has been flying things at worlds. What sleeps under Hallowmere
// is not the master of anything: it is what he let off the glove. The marines
// weren't lost. They were following him.
//
// The map is drawn by tools/fell.py, everybody in it by tools/make_fell.py.
// Listening Post 4 and the Mews are built like the levels (tools/plans.py).

#define FOLK_KESH 10         // a sergeant with one name left to cross out
#define FOLK_PERRIN 11       // the boy who sweeps the mews

// The way up opens once you have been as far as Marrowby, or the whole way down.
float Fell_Open() { return (deeds & (DEED_MARROW | DEED_FELL)) || run_num > 0; }
float Fell_Both() { return (deeds & DEED_POST) && (deeds & DEED_MEWS); }

// Coming out of one of the two houses by its far door
void Fell_Cleared()
{
	if (place_num == PLACE_POST)
		Deeds_Set(deeds | DEED_POST);
	if (place_num == PLACE_MEWS)
		Deeds_Set(deeds | DEED_MEWS);
	if (place_num == PLACE_COLD)
		Deeds_Set(deeds | DEED_COLD);
	if (place_num == PLACE_UNDER)
		Deeds_Set(deeds | DEED_UNDER);
	if (place_num == PLACE_HALLS)
		Deeds_Set(deeds | DEED_HALLS);
}

// ---------------------------------------------------------------------------
// The hooded ones cannot see. They hear: running a long way off, walking when
// you are near, and any weapon from right across a room. Stand quite still, and
// not too close, and they lose you.
// ---------------------------------------------------------------------------
.float hood_heard;
float hood_told;

float Hood_Hears(entity p, float d)
{
	float v = vlen([p.velocity_x, p.velocity_y, 0]);
	if (d < 92 || time < p.attack_finished + 0.3)
		return d < 760;
	return d < ((v > 210) ? 640 : ((v > 30) ? 400 : 0));
}

// While it is after somebody: TRUE once it has stopped hearing them.
float Hood_Lost()
{
	if (!self.hood_heard || Hood_Hears(self.enemy, vlen(self.enemy.origin - self.origin)))
		self.hood_heard = time;
	if (time < self.hood_heard + 1.7)
		return FALSE;
	self.hood_heard = 0;
	if (!hood_told)
	{
		hood_told = TRUE;
		Team_Print("It has lost you\n\nIt can't see. Nobody was ever going to let it see.");
	}
	return TRUE;
}

void Hood_Melee(float f)
{
	if (f >= 2 && f <= 4)
		walkmove(self.angles_y, 5);
	if (f == 2)
		sound(self, CHAN_WEAPON, "qdc/jess.ogg", 0.7, ATTN_NORM);
	if (f == 4)
	{
		Mon_Hit(54, 17, 120);
		sound(self, CHAN_WEAPON, "demon/dhit2.wav", 0.8, ATTN_NORM);
	}
	if (f == 6 && self.qdc_elite)
		Mon_Hit(54, 12, 60);
}

// ---------------------------------------------------------------------------
// Gates. count 0: in Hallowmere, behind the hill of the old dead. 1: at the
// top of the moor.
// ---------------------------------------------------------------------------
.entity leaf_l, leaf_r;

float Gate_May() { return self.count ? Fell_Both() : Fell_Open(); }

void Gate_Swing(float k)
{
	self.leaf_l.angles = [0, 270 + 84 * k, 0];
	self.leaf_r.angles = [0, 90 - 84 * k, 0];
}

void FGate_Think()
{
	entity p;
	self.nextthink = time + 0.2;
	if (!Gate_May())
	{
		p = Player_Near(self.origin, 130);
		if (p && time > self.pain_finished)
		{
			self.pain_finished = time + 6;
			sound(self, CHAN_VOICE, "doors/medtry.wav", 0.8, ATTN_NORM);
			centerprint(p, self.count ? "The gate is shut\n\nA card on it, in a neat hand:\n\"When you have seen my houses. Both, if you would.\"" : "The gate is chained\n\nThe chain is new. Nobody in town will say who bought it.");
		}
		return;
	}
	if (!self.trap_state)
	{
		// Somebody has already been. It opens as you come up to it.
		p = Player_Near(self.origin, 420);
		if (!p || !p.qdc_class)
			return;
		self.trap_state = 1;
		self.m_f = 0;
		self.leaf_l.solid = self.leaf_r.solid = SOLID_NOT;
		setorigin(self.leaf_l, self.leaf_l.origin);
		setorigin(self.leaf_r, self.leaf_r.origin);
		sound(self, CHAN_VOICE, "doors/meduse.wav", 1, 0.5);
		sound(self, CHAN_BODY, "qdc/whistle.ogg", 0.6, 0.3);
	}
	self.nextthink = time + 0.05;
	self.m_f += 1;
	Gate_Swing(1 - pow(1 - min(1, self.m_f / 34), 2));
	if (self.m_f >= 34)
		self.nextthink = 0;
}

entity FGate_Leaf(float side)
{
	entity e = spawn();
	setmodel(e, "progs/qdc_leaf.mdl");
	e.solid = SOLID_BBOX;
	e.movetype = MOVETYPE_NONE;
	e.pvsflags = PVSF_IGNOREPVS;
	if (side < 0)
		setsize(e, '0 -5 0', '62 5 112');
	else
		setsize(e, '-62 -5 0', '0 5 112');
	setorigin(e, self.origin + [side * 62, 0, 0]);
	return e;
}

void qdc_fellgate()
{
	precache_model("progs/qdc_leaf.mdl");
	self.classname = "fellgate";
	self.solid = SOLID_NOT;
	self.leaf_l = FGate_Leaf(-1);
	self.leaf_r = FGate_Leaf(1);
	Gate_Swing(0);
	self.think = FGate_Think;
	self.nextthink = time + 1;
}

// ---------------------------------------------------------------------------
// Three stones that were birds before he had any. Each has a bell on it.
// ---------------------------------------------------------------------------
float hawks_rung;
entity haggard;
vector haggard_at;

void Hawk_Ring()
{
	self.nextthink = time + 0.08;
	self.m_f += 1;
	self.frame = self.m_f % 8;
	if (self.m_f > 30)
	{
		self.frame = 0;
		self.nextthink = 0;
	}
}

void Hawk_Think()
{
	entity p = Player_Near(self.origin, 62), e;
	self.nextthink = time + 0.1;
	if (!p || !p.qdc_class || boss)
	{
		self.count = 0;
		return;
	}
	self.count += 1;
	if (self.count < 8)
		return;
	hawks_rung += 1;
	sound(self, CHAN_VOICE, "qdc/jess.ogg", 1, 0.2);
	sound(self, CHAN_BODY, "qdc/bell.ogg", 0.5, 0.4);
	self.m_f = 0;
	self.think = Hawk_Ring;
	if (hawks_rung == 1)
		Team_Print("The stone bird's bell rings\n\nA long way over the hill, another one answers it");
	if (hawks_rung == 2)
		Team_Print("A second bell\n\nEverything on the moor has stopped to listen");
	if (hawks_rung < 3)
		return;
	if (deeds & DEED_HAGGARD)
	{
		Team_Print("The third bell\n\nNothing comes. There was only ever the one that got away.");
		return;
	}
	vector o = Mon_FreeSpot(p.origin, 210, p);
	if (o == '0 0 0')
		o = p.origin + '0 0 8';
	e = Mon_Create(MON_HOOD, o, 0, TRUE);
	Named_Make(e, 18);
	e.scale = 2;
	Mon_Size(e);
	setorigin(e, e.origin + '0 0 20');
	e.health = e.max_health = e.health * 1.7;
	monsters_total += 1;
	haggard = e;
	haggard_at = o;
	sound(e, CHAN_AUTO, "shambler/ssight.wav", 1, 0);
	Mon_Alert(e, p, FALSE);
}

// Map entity. Key: count (1 to 3).
void qdc_hawkbell()
{
	precache_model("progs/qdc_stonehawk.mdl");
	setmodel(self, "progs/qdc_stonehawk.mdl");
	self.scale = 1.5;
	self.angles = '0 270 0';
	self.solid = SOLID_NOT;
	self.count = 0;
	self.think = Hawk_Think;
	self.nextthink = time + 1;
}

// ---------------------------------------------------------------------------
// He likes to see how it is getting on. Anywhere at all: at the far end of a
// room, under a tree, and not there when you look again.
// ---------------------------------------------------------------------------
float gent_next, gents;

void Gent_Fade()
{
	entity p = Player_Near(self.origin, 1400);
	self.nextthink = time + 0.1;
	self.m_f += 1;
	self.frame = floor(self.m_f / 2) % 8;
	if (p)
		self.angles_y = vectoyaw(p.origin - self.origin);
	if (p && FlatDist(p.origin, self.origin) < 170)
		self.m_f = max(self.m_f, 40);
	self.alpha = bound(0.01, min(self.m_f / 8, (52 - self.m_f) / 12), 0.9);
	if (self.m_f >= 52)
		remove(self);
}

void Gent_Frame()
{
	if (!gent_next)
	{
		// Not everywhere, and never twice in a place built out of rooms
		gent_next = time + 60 + random() * 120;
		if (level_num && random() < 0.55)
			gent_next = time + 999999;
	}
	if (time < gent_next || boss || place_num == PLACE_TOWN || place_num == PLACE_MARROW || place_num == PLACE_FAR || (deeds & DEED_VAIL))
		return;
	gent_next = time + 2;
	entity p = find(world, classname, "player"), e;
	if (!p || !p.qdc_class || p.health <= 0)
		return;
	float i, a;
	for (i = 0; i < 16; i++)
	{
		a = 0.2 + random() * 2.75;               // above you on the screen
		vector o = p.origin + [cos(a) * 340, sin(a) * 250, 30];
		traceline(p.origin + '0 0 20', o, MOVE_NOMONSTERS, p);
		if (trace_fraction < 1)
			continue;
		tracebox(o, '-20 -20 0', '20 20 50', o - '0 0 110', MOVE_NOMONSTERS, p);
		if (trace_startsolid || trace_fraction == 1 || fabs(trace_endpos_z - p.origin_z + 24) > 40 || Contents_At(trace_endpos + '0 0 3') != CONTENT_EMPTY)
			continue;
		e = spawn();
		e.classname = "gentleman";
		setmodel(e, "progs/qdc_austringer.mdl");
		e.solid = SOLID_NOT;
		e.movetype = MOVETYPE_NONE;
		e.pvsflags = PVSF_IGNOREPVS;
		setorigin(e, trace_endpos + '0 0 24');
		e.alpha = 0.01;
		e.scale = 1.15;
		e.think = Gent_Fade;
		e.nextthink = time + 0.1;
		sound(e, CHAN_VOICE, "qdc/jess.ogg", 0.8, 0.4);
		gent_next = time + (level_num ? 999999 : 150 + random() * 120);
		gents += 1;
		if (gents == 1 && place_num == PLACE_FELL)
			Team_Print("You are being watched\n\nA gentleman in a grey coat. He lifts his hat.");
		return;
	}
}

// Every so often he whistles, and everything of his lies down in the heather.
float whistle_next;
void Fell_Frame()
{
	entity e;
	if (haggard)
	{
		if (haggard.classname == "enemy" && haggard.health > 0)
			haggard_at = haggard.origin;
		else
		{
			haggard = world;
			Deeds_Set(deeds | DEED_HAGGARD);
			e = Leg_Create(39);
			Loot_Drop(e, haggard_at + '0 0 16');
			Loot_Item(haggard_at + '40 0 16', RARITY_ACCURSED);
			Loot_Drop(Gem_Random(0.6), haggard_at + '-40 0 16');
			Team_Print("The haggard is dead\n\nThere is a line round her, wound and wound.\nThe other end of it was never tied to anything.");
		}
	}
	if (!whistle_next)
		whistle_next = time + 40 + random() * 40;
	if (time < whistle_next || boss)
		return;
	whistle_next = time + 70 + random() * 70;
	e = find(world, classname, "player");
	if (!e || !e.qdc_class)
		return;
	sound(e, CHAN_AUTO, "qdc/whistle.ogg", 0.7, 0);
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e.qdc_mon == MON_HOOD && e.health > 0)
			e.stun_until = max(e.stun_until, time + 2.6);
}

// ---------------------------------------------------------------------------
// The Austringer
//   sends her down on you: get out of the ring on the ground
//   swings the lure close by
//   throws a fan of quills
//   whistles something up
//   is not where he was, and is behind you
// At half his health he takes the hood off her, stands back, and watches. When
// she is dead he stops being polite.
// ---------------------------------------------------------------------------
#define AG_COME 0
#define AG_WALK 1
#define AG_LURE 2
#define AG_CAST 3
#define AG_QUILL 4
#define AG_WHISTLE 5
#define AG_STEP 6
#define AG_WATCH 7
#define AG_DIE 8
#define AG_HEALTH 7400

#define GY_ROUND 0           // round and round overhead
#define GY_MARK 1            // she has seen you
#define GY_STOOP 2
#define GY_DOWN 3            // on the ground: now
#define GY_RISE 4
#define GY_DIE 5

.float ag_loosed;
.entity ag_bird;
void FLair_Think();

// One stoop on a place: a ring closing on it, a shadow, and then her.
void Stoop_Think()
{
	float i, a, r;
	entity p, by = self.owner;
	self.nextthink = time + 0.05;
	self.m_f += 1;
	if (by.health <= 0 || by.classname != "enemy")
	{
		remove(self);
		return;
	}
	if (self.m_f < 20)
	{
		r = 150 - self.m_f * 3.4;
		for (i = 0; i < 14; i++)
		{
			a = i * 0.4488 + self.m_f * 0.12;
			particle(self.qdc_pos + [cos(a) * r, sin(a) * r, 2], '0 0 0.4', 251, 2);
		}
		return;
	}
	if (self.m_f == 20)
	{
		// From behind the sun
		setmodel(self, "progs/qdc_gyre.mdl");
		setsize(self, '0 0 0', '0 0 0');
		self.alpha = 1;
		self.angles = [0, vectoyaw(self.movedir), 0];
		setorigin(self, self.qdc_pos - self.movedir * 460 + '0 0 330');
		self.velocity = (self.qdc_pos + '0 0 26' - self.origin) * 2.86;       // seven of these thinks
		sound(self, CHAN_VOICE, "demon/djump.wav", 1, 0.4);
	}
	self.frame = 8 + self.m_f % 4;
	if (self.m_f == 27)
	{
		self.velocity = self.movedir * 700 + '0 0 420';
		sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, 0.5);
		particle(self.qdc_pos, '0 0 5', 100, 120);
		Team_Shake(self.qdc_pos, 340, 0.5);
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && FlatDist(p.origin, self.qdc_pos) < 88 && fabs(p.origin_z - self.qdc_pos_z) < 90)
			{
				entity oself = self;
				self = by;
				BW_Hit(p, 31, 340);
				self = oself;
			}
	}
	if (self.m_f > 27)
		self.frame = self.m_f % 8;
	if (self.m_f > 46)
		remove(self);
}

void Stoop_At(entity by, vector o, float late)
{
	entity e = spawn();
	e.owner = by;
	e.classname = "stoop";
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NOCLIP;
	e.pvsflags = PVSF_IGNOREPVS;
	traceline(o + '0 0 20', o - '0 0 100', MOVE_NOMONSTERS, by);
	e.qdc_pos = trace_endpos;
	e.movedir = FlatDir(by.origin, o);
	e.scale = 1.1;
	e.m_f = -late * 20;
	setorigin(e, e.qdc_pos);
	e.think = Stoop_Think;
	e.nextthink = time + 0.05;
}

void AG_Home()
{
	entity p, l = self.bw_lair;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = 0;
	l.health = min(1, self.health / self.max_health + 0.4);
	l.think = FLair_Think;
	l.nextthink = time + 6;
	dread_want = 0.2;
	if (self.ag_bird && self.ag_bird.classname == "enemy")
		remove(self.ag_bird);
	boss = world;
	remove(self);
}

void AG_Call(float want)
{
	entity e;
	float n = 0, i;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e != self && e.health > 0 && vlen(e.origin - self.origin) < 1000)
			n++;
	for (i = 0; i < want && n < 8; i++)
	{
		vector at = BW_Spot(self.enemy.origin, 270 + random() * 90);
		if (Spot_Occupied(at))
			continue;
		e = Mon_Create(MON_HOOD, at, 0, TRUE);
		Mon_Lesser(e);
		monsters_total += 1;
		n++;
	}
}

// ------------------------------------------------------------------ the bird
void GY_Think()
{
	entity a = self.owner, p, t;
	float f, i, q;
	self.nextthink = time + 0.05;
	self.hitstop_until = 0;
	Flash_Update(self);
	self.m_f += 1;
	f = self.m_f;
	if (self.bw_mode == GY_DIE)
	{
		self.frame = 12 + f % 4;
		self.angles_z += 6;
		if (f % 4 == 0)
			Blood_Kind(BLOOD_RED, self.origin + [crandom() * 40, crandom() * 40, 10], randomvec(), 40);
		if (f > 26)
		{
			particle(self.origin, '0 0 6', 6, 200);
			GibExplode(self, "", '0 0 1', 320);
		}
		return;
	}
	if (a.health <= 0 || a.classname != "enemy")
	{
		remove(self);
		return;
	}
	t = a.enemy;
	if (!t)
		return;
	switch (self.bw_mode)
	{
	case GY_ROUND:
		self.frame = floor(f / 2) % 8;
		q = time * 1.5;
		vector o = a.bw_lair.origin + [cos(q) * 300, sin(q) * 300, 96 + sin(time * 2) * 12];
		self.velocity = (o - self.origin) * 4;
		if (vlen(self.velocity) > 620)
			self.velocity = normalize(self.velocity) * 620;
		self.angles = [0, vectoyaw(self.velocity), 0];
		if (f > 46)
			BW_Set(GY_MARK, 0);
		return;

	case GY_MARK:
		self.frame = floor(f / 2) % 8;
		self.velocity = '0 0 10';
		self.angles_y = vectoyaw(t.origin - self.origin);
		if (f == 1)
			sound(self, CHAN_VOICE, "wizard/wsight.wav", 1, 0.4);
		if (f < 12)
		{
			self.bw_dir = FlatDir(self.origin, t.origin + t.velocity * 0.25);
			self.qdc_pos = t.origin;
		}
		for (i = 1; i < 14; i++)                   // straight along this
			particle([self.origin_x, self.origin_y, self.qdc_pos_z - 18] + self.bw_dir * i * 46, '0 0 0.6', 251, 2);
		if (f >= 17)
		{
			sound(self, CHAN_VOICE, "demon/djump.wav", 1, 0.4);
			BW_Set(GY_STOOP, 0);
		}
		return;

	case GY_STOOP:
		self.frame = 8 + f % 4;
		self.velocity = self.bw_dir * 760 + [0, 0, (self.qdc_pos_z + 14 - self.origin_z) * 7];
		self.angles = [0, vectoyaw(self.bw_dir), 0];
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && time > p.bw_next && FlatDist(p.origin, self.origin) < 62 && fabs(p.origin_z - self.origin_z) < 64)
			{
				p.bw_next = time + 0.8;
				BW_Hit(p, 29, 420);
			}
		traceline(self.origin, self.origin + self.bw_dir * 70, MOVE_NOMONSTERS, self);
		if (f >= 17 || trace_fraction < 1 || vlen(self.origin + self.bw_dir * 60 - a.bw_lair.origin) > a.bw_lair.height + 30)
		{
			Team_Shake(self.origin, 260, 0.4);
			particle(self.origin - '0 0 10', '0 0 4', 100, 90);
			self.velocity = '0 0 0';
			self.count += 1;
			// Every other time, or against a rock, she ends up in the grass
			BW_Set((trace_fraction < 1 || self.count % 2 == 0) ? GY_DOWN : GY_RISE, 0);
			if (self.bw_mode == GY_DOWN)
				Stomp(a, [self.origin_x, self.origin_y, self.qdc_pos_z], 7, 330, 0.9);       // jump that
		}
		return;

	case GY_DOWN:
		self.frame = 12 + floor(f / 2) % 4;
		self.velocity = [0, 0, (self.qdc_pos_z + 6 - self.origin_z) * 6];
		if (f == 1)
			sound(self, CHAN_VOICE, "demon/dpain1.wav", 1, 0.5);
		if (f >= 46)
			BW_Set(GY_RISE, 0);
		return;

	case GY_RISE:
		self.frame = floor(f / 2) % 8;
		self.velocity = [0, 0, 150];
		if (f >= 12)
			BW_Set(GY_ROUND, 0);
		return;
	}
}

void GY_Pain(entity attacker, float damage)
{
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 1.6;
	sound(self, CHAN_BODY, "wizard/wpain.wav", 1, 0.6);
}

void GY_Die(entity attacker, float overkill, float heavy)
{
	entity a = self.owner;
	self.bw_mode = GY_DIE;
	self.m_f = 0;
	self.solid = SOLID_NOT;
	self.takedamage = DAMAGE_NO;
	self.clickable = FALSE;
	self.velocity = '0 0 -40';
	self.nextthink = time + 0.05;
	Fx_Clear(self);
	Xp_Kill(self);
	a.takedamage = DAMAGE_AIM;
	a.clickable = TRUE;
	entity oself = self;
	self = a;
	BW_Set(AG_STEP, 0);
	self = oself;
	dread_want = 0.8;
	Team_Print("Gyre is dead\n\n\"Oh,\" he says. \"I had her from the egg.\"");
}

void GY_Loose()
{
	entity e = spawn();
	e.classname = "enemy";
	e.netname = "Gyre";
	e.owner = self;
	e.qdc_mon = MON_FIEND;
	setmodel(e, "progs/qdc_gyre.mdl");
	setsize(e, '-30 -30 -34', '30 30 26');
	Gore_Set(e, "horror", BLOOD_RED);
	e.solid = SOLID_SLIDEBOX;
	e.movetype = MOVETYPE_FLY;
	e.flags = FL_MONSTER | FL_FLY;
	e.pvsflags = PVSF_IGNOREPVS;
	e.takedamage = DAMAGE_AIM;
	e.clickable = TRUE;
	e.health = e.max_health = self.max_health * 0.3;
	e.m_heavybody = 0.001;
	e.scale = 1.25;
	e.xp_base = 120;
	e.enemy = self.enemy;
	e.th_pain = GY_Pain;
	e.th_die = GY_Die;
	e.colormod = e.qdc_tint = '1 1 1';
	setorigin(e, self.origin + '0 0 120');
	e.think = GY_Think;
	e.nextthink = time + 0.1;
	self.ag_bird = e;
	sound(e, CHAN_AUTO, "shalrath/sight.wav", 1, 0);
}

// ---------------------------------------------------------------- and the man
void AG_Choose(float d)
{
	float r = random(), ph = BW_Phase();
	if (d < 120 && r < 0.6)
		BW_Set(AG_LURE, 0);
	else if (time > self.bw_call && r < 0.75)
	{
		self.bw_call = time + 20 - ph * 2;
		BW_Set(AG_WHISTLE, 0);
	}
	else if (r < 0.52 && !self.ag_loosed)
		BW_Set(AG_CAST, 0);
	else if (r < 0.8)
		BW_Set(AG_QUILL, 0);
	else
		BW_Set(AG_STEP, 0);
}

void AG_Fan(float n, float wide)
{
	float i;
	entity m;
	sound(self, CHAN_WEAPON, "weapons/ric1.wav", 0.6, ATTN_NORM);
	for (i = 0; i < n; i++)
	{
		if (n > 5 && i == floor(self.count % n))
			continue;                            // he leaves a gap. It's only fair
		m = Mon_Shoot('20 -8 10', self.origin + self.bw_dir * 300, 360, "progs/qdc_quill.mdl", 12, (i - (n - 1) / 2) * wide);
		m.scale = 1.1;
		m.mi_pois = 2;
		m.noise = "weapons/tink1.wav";
	}
}

void AG_Think()
{
	entity p, t = self.enemy;
	float d, f, ph = BW_Phase(), i;
	self.nextthink = time + 0.1;
	self.hitstop_until = 0;
	Flash_Update(self);
	if (self.bw_mode == AG_DIE)
	{
		self.m_f += 1;
		f = self.m_f;
		self.frame = 28 + min(9, floor(f / 4));
		self.velocity = '0 0 0';
		if (f == 22)
			Team_Print("\"Oh, well struck.\"\n\n\"You have a very good hand,\" he says. \"Do be careful who notices it.\"");
		if (f == 60)
		{
			sound(self, CHAN_AUTO, "qdc/whistle.ogg", 1, 0);
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				p.qdc_bossstat = 0;
			boss = world;
			dread_want = 0;
		}
		self.alpha = bound(0.01, (84 - f) / 24, 1);
		if (f % 3 == 0 && f > 50)
			particle(self.origin + [crandom() * 14, crandom() * 14, random() * 40], '0 0 2', 6, 14);
		if (f > 84)
		{
			particle(self.origin, '0 0 5', 6, 180);
			Team_Print("There is nobody in the coat\n\nThe whistle came from further north than there is.");
			remove(self);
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
	if (!t || t.health <= 0 || t.classname != "player" || vlen(t.origin - self.bw_lair.origin) > self.bw_lair.height + 260 || random() < 0.01)
	{
		t = world;
		d = 99999;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && vlen(p.origin - self.bw_lair.origin) < self.bw_lair.height + 260 && vlen(p.origin - self.origin) * (0.6 + random()) < d)
			{
				t = p;
				d = vlen(p.origin - self.origin);
			}
		self.enemy = self.goalentity = t;
	}
	if (!t)
	{
		if (!self.kp_last)
			self.kp_last = time;
		if (time > self.kp_last + 3)
			AG_Home();
		return;
	}
	self.kp_last = 0;
	d = FlatDist(self.origin, t.origin) - 24;
	self.m_f += 1;
	f = self.m_f;
	switch (self.bw_mode)
	{
	case AG_COME:
		// He gives you time to get your breath
		self.frame = f % 8;
		Mon_Face();
		self.alpha = bound(0.05, f / 14, 1);
		if (f == 26)
			Team_Print("He lifts his hat\n\n\"Forty-one of them came all this way to shout at me,\" he says.\n\"And you just came for a walk. How nice.\"");
		if (f > 52)
		{
			self.alpha = 0;
			self.takedamage = DAMAGE_AIM;
			self.bw_next = time + 0.4;
			BW_Set(AG_CAST, 0);
		}
		return;

	case AG_WALK:
		// He doesn't hurry
		self.frame = 8 + f % 8;
		self.yaw_speed = 40;
		Mon_Face();
		if (d > 90)
			movetogoal(5 + ph * 2);
		if (!self.ag_loosed && self.health < self.max_health * 0.5)
		{
			BW_Set(AG_WATCH, 0);
			return;
		}
		if (time > self.bw_next)
			AG_Choose(d);
		return;

	case AG_LURE:
		self.frame = 16 + min(7, floor(f * 0.7));
		self.velocity = [0, 0, self.velocity_z];
		if (f < 6)
			Mon_Face();
		if (f < 7)
			for (i = 0; i < 20; i++)
				particle(self.origin + [cos(i * 0.314) * 134, sin(i * 0.314) * 134, -20], '0 0 0.5', 251, 2);
		if (f == 7 || (ph == 3 && f == 12))
		{
			sound(self, CHAN_WEAPON, "knight/sword2.wav", 1, 0.6);
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && FlatDist(p.origin, self.origin) < 138 && p.absmin_z < self.origin_z)
				{
					BW_Hit(p, 27, 0);
					p.velocity = FlatDir(p.origin, self.origin) * 260 + '0 0 170';      // to him, not away
				}
		}
		if (f >= ((ph == 3) ? 16 : 11))
		{
			self.bw_next = time + 1 - ph * 0.2;
			BW_Set(AG_WALK, 0);
		}
		return;

	case AG_CAST:
		self.frame = 16 + min(5, f);
		self.velocity = [0, 0, self.velocity_z];
		Mon_Face();
		if (f == 2)
			sound(self, CHAN_VOICE, "qdc/jess.ogg", 1, 0.3);
		if (f == 4)
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && vlen(p.origin - self.origin) < 1100)
					Stoop_At(self, p.origin, 0);
		if (f == 13 || (f == 22 && ph >= 2))
			Stoop_At(self, t.origin + t.velocity * 0.7, 0);
		if (f >= ((ph >= 2) ? 30 : 22))
		{
			self.bw_next = time + 1.1 - ph * 0.2;
			BW_Set(AG_WALK, 0);
		}
		return;

	case AG_QUILL:
		self.frame = 16 + min(7, floor(f * 0.8));
		self.velocity = [0, 0, self.velocity_z];
		if (f < 5)
		{
			Mon_Face();
			self.bw_dir = FlatDir(self.origin, t.origin);
		}
		if (f == 1)
			self.count = floor(random() * 9);
		if (f == 6)
			AG_Fan(9, 11);
		if (f == 11 && ph >= 2)
		{
			self.bw_dir = FlatDir(self.origin, t.origin);
			self.count = floor(random() * 9);
			AG_Fan(9, 11);
		}
		if (f >= ((ph >= 2) ? 17 : 12))
		{
			self.bw_next = time + 0.8 - ph * 0.15;
			BW_Set(AG_WALK, 0);
		}
		return;

	case AG_WHISTLE:
		self.frame = f % 8;
		self.velocity = [0, 0, self.velocity_z];
		Mon_Face();
		if (f == 2)
			sound(self, CHAN_VOICE, "qdc/whistle.ogg", 1, 0);
		if (f == 13)
			AG_Call(2 + party_size);
		if (f >= 18)
		{
			self.bw_next = time + 0.8;
			BW_Set(AG_WALK, 0);
		}
		return;

	case AG_STEP:
		self.frame = f % 8;
		self.velocity = '0 0 0';
		if (f < 7)
		{
			self.alpha = max(0.02, 1 - f / 6);
			return;
		}
		if (f == 7)
		{
			self.takedamage = DAMAGE_NO;
			self.solid = SOLID_NOT;
			self.clickable = FALSE;
			setorigin(self, self.origin);
			sound(self, CHAN_BODY, "qdc/jess.ogg", 1, 0.3);
			return;
		}
		if (f == 15)
		{
			setorigin(self, BW_Spot(t.origin, 150));
			self.solid = SOLID_SLIDEBOX;
			setorigin(self, self.origin);
			self.angles_y = vectoyaw(FlatDir(self.origin, t.origin));
			self.alpha = 0.4;
			self.takedamage = DAMAGE_AIM;
			self.clickable = TRUE;
			particle(self.origin + '0 0 20', '0 0 3', 6, 90);
			return;
		}
		if (f > 18)
		{
			self.alpha = 0;
			BW_Set((d < 130) ? AG_LURE : AG_QUILL, 0);
		}
		return;

	case AG_WATCH:
		// He takes the hood off her
		self.velocity = [0, 0, self.velocity_z];
		Mon_Face();
		self.frame = (f < 20) ? 16 + min(5, floor(f / 3)) : floor(f / 2) % 8;
		if (f == 1)
		{
			self.ag_loosed = TRUE;
			self.takedamage = DAMAGE_NO;
			self.clickable = FALSE;
			Fx_Clear(self);
			dread_want = 0.6;
			sound(self, CHAN_VOICE, "qdc/whistle.ogg", 1, 0);
			Team_Print("He takes the hood off her\n\nand stands back, so as not to be in your way");
		}
		if (f == 16)
			GY_Loose();
		if (f > 40 && f % 90 == 0)
			AG_Call(1 + party_size);
		if (f > 30 && (!self.ag_bird || self.ag_bird.classname != "enemy"))
		{
			self.takedamage = DAMAGE_AIM;
			self.clickable = TRUE;
			BW_Set(AG_STEP, 0);
		}
		return;
	}
}

void AG_Pain(entity attacker, float damage)
{
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 3;
	sound(self, CHAN_BODY, "player/pain3.wav", 0.6, 0.6);
}

void AG_Die(entity attacker, float overkill, float heavy)
{
	entity e, nx;
	float i;
	vector o = self.origin;
	self.bw_mode = AG_DIE;
	self.m_f = 0;
	self.alpha = 0;
	self.clickable = FALSE;
	self.solid = SOLID_NOT;
	self.takedamage = DAMAGE_NO;
	self.velocity = '0 0 0';
	self.nextthink = time + 0.1;
	Fx_Clear(self);
	if (attacker.classname == "player")
		attacker.qdc_kills += 1;
	Xp_Kill(self);
	for (e = find(world, classname, "enemy"); e; e = nx)
	{
		nx = find(e, classname, "enemy");
		if (e != self && vlen(e.origin - o) < 1100)
		{
			dmg_explosive = TRUE;
			T_Damage(e, world, 5000, '0 0 1', 200, 0, TRUE);
			dmg_explosive = FALSE;
		}
	}
	for (i = 0; i < 6; i++)
		Loot_EnemyDrop(o + [crandom() * 90, crandom() * 90, 10], 1, 0);
	Boss_SetPiece(o + '0 -50 16', SET_HARNESS, !(deeds & DEED_VAIL));
	Boss_Prize(o + '40 0 16', !(deeds & DEED_VAIL));
	Loot_Drop(Gem_Random(0.6), o + '0 30 16');
	Graft_Boss(o + '-60 -40 16', "The Austringer");
	Deeds_Set(deeds | DEED_VAIL);
}

void FLair_Think()
{
	self.nextthink = time + 0.2;
	entity p = Player_Near(self.origin, self.height - 160), e;
	if (!p || !p.qdc_class || boss || !Fell_Both() || (deeds & DEED_VAIL))
		return;
	e = spawn();
	boss = e;
	e.classname = "enemy";
	e.netname = "The Austringer";
	e.bw_lair = self;
	e.qdc_mon = MON_CARVER;
	setmodel(e, "progs/qdc_austringer.mdl");
	setsize(e, '-22 -22 -24', '22 22 48');
	Gore_Set(e, "horror", BLOOD_RED);
	e.solid = SOLID_SLIDEBOX;
	e.movetype = MOVETYPE_STEP;
	e.flags = FL_MONSTER;
	e.pvsflags = PVSF_IGNOREPVS;
	e.takedamage = DAMAGE_NO;
	e.clickable = TRUE;
	e.health = AG_HEALTH * 0.75 * BOSS_TOUGH * autocvar_qdc_enemy_health * Threat_Health(Threat()) / Threat_Health(1);     // (he is out of reach half the time)
	Boss_ReadyFor(e, 0.55);
	e.max_health = e.health;
	if (self.health)
		e.health = e.max_health * self.health;
	if (self.health && self.health < 0.5)
		e.health = e.max_health * 0.52;              // she comes back too
	e.m_heavybody = 0.001;
	e.scale = 1.7;
	e.xp_base = 420;
	e.enemy = e.goalentity = p;
	e.th_pain = AG_Pain;
	e.th_die = AG_Die;
	e.colormod = e.qdc_tint = '1 1 1';
	e.bw_call = time + 16;
	entity oself = self;
	self = e;
	setorigin(self, self.bw_lair.origin + '0 120 0');
	droptofloor();
	self.angles_y = vectoyaw(p.origin - self.origin);
	BW_Set(AG_COME, 0);
	self.think = AG_Think;
	self.nextthink = time + 0.1;
	dread_want = 0.3;
	Boss_Tell();
	self = oself;
	sound(e, CHAN_VOICE, "qdc/whistle.ogg", 1, 0);
	Team_Print("THE AUSTRINGER\n\nMr Edric Vail, of nowhere in particular");
	self.think = SUB_Null;
	self.nextthink = 0;
}

void qdc_felllair()
{
	precache_model("progs/qdc_gyre.mdl");
	precache_model("progs/qdc_quill.mdl");
	precache_sound("player/pain3.wav");
	self.classname = "felllair";
	self.solid = SOLID_NOT;
	self.think = FLair_Think;
	self.nextthink = time + 2;
	dread = dread_want = 0.2;
	Deeds_Set(deeds | DEED_FELL);
}

// ---------------------------------------------------------------------------
// Whoever wears the whole harness has something of his on the wing (sets.qc).
// ---------------------------------------------------------------------------
void Shade_Think()
{
	entity p = self.owner, e;
	self.nextthink = time + 0.05;
	if (p.classname != "player" || p.health <= 0 || !(p.st_set & pow(2, SET_HARNESS)))
	{
		p.shade = world;
		remove(self);
		return;
	}
	self.m_f += 1;
	self.frame = floor(self.m_f / 2) % 8;
	e = self.enemy;
	if (e && (e.classname != "enemy" || e.health <= 0 || !e.takedamage || vlen(e.origin - p.origin) > 520))
		e = self.enemy = world;
	if (!e && time > self.pain_finished)
	{
		e = self.enemy = Leg_Nearest(p.origin + '0 0 10', 400);
		if (e)
			sound(self, CHAN_VOICE, "qdc/jess.ogg", 0.5, ATTN_NORM);
	}
	vector o;
	float a = time * 2.2 + num_for_edict(p);
	if (e)
		o = e.origin + '0 0 10';
	else
		o = p.origin + [cos(a) * 70, sin(a) * 70, 62];
	self.velocity = (o - self.origin) * (e ? 9 : 6);
	if (vlen(self.velocity) > 900)
		self.velocity = normalize(self.velocity) * 900;
	self.angles = [0, vectoyaw(self.velocity), 0];
	particle(self.origin, '0 0 0', 9, 1);
	if (e && vlen(self.origin - e.origin) < 44)
	{
		particle(e.origin, '0 0 3', 73, 20);
		if (e != boss)
			e.stun_until = max(e.stun_until, time + 0.5);
		T_Damage(e, p, 12 * item_power + p.st_dmg * 0.9, FlatDir(self.origin, e.origin), 140, 0, FALSE);
		self.enemy = world;
		self.pain_finished = time + 1.5;
	}
}

void Shade_Make(entity p)
{
	entity e = spawn();
	p.shade = e;
	e.owner = p;
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NOCLIP;
	setmodel(e, "progs/qdc_shadebird.mdl");
	setsize(e, '0 0 0', '0 0 0');
	setorigin(e, p.origin + '0 0 60');
	e.scale = 1.3;
	e.alpha = 0.6;
	e.effects = EF_FULLBRIGHT | EF_NOSHADOW;
	e.think = Shade_Think;
	e.nextthink = time + 0.05;
}

// ---------------------------------------------------------------------------
// What the two of them say without being asked
// ---------------------------------------------------------------------------
string Fell_Name(float k) { return (k == FOLK_PERRIN) ? "Perrin" : "Sergeant Kesh"; }

string Fell_Line(float k, float n)
{
	n = n % 6;
	if (k == FOLK_PERRIN)
	{
		if (deeds & DEED_VAIL)
			switch (n)
			{
			case 0: return "It's quiet. I keep waiting to be called.";
			case 1: return "I let the little ones go. They only walked in a circle and came back.";
			case 2: return "My tooth's loose. Look! It hasn't been loose since I was eleven.";
			case 3: return "He left his glove. He'd never leave his glove.";
			case 4: return "Did he say anything? He always says something nice.";
			default: return "Which way's home? Is it still there?";
			}
		switch (n)
		{
		case 0: return "Shh. They're not asleep. They're just being good.";
		case 1: return "If you stand ever so still they can't find you. That's how I do the sweeping.";
		case 2: return "You smell like downstairs. Did you wake the big one?";
		case 3: return "He said there'd be visitors. He puts the kettle on and then he goes out.";
		case 4: return "Three of the stones have got bells on. I'm not allowed to ring all three.";
		default: return "I'm eleven. I've been eleven for ages.";
		}
	}
	if (deeds & DEED_VAIL)
		switch (n)
		{
		case 0: return "I heard it go quiet. I thought that was me.";
		case 1: return "Then that's forty-one and one, and I can rub the slate clean.";
		case 2: return "Check the coat. Tell me there was somebody in the coat.";
		case 3: return "I have been hunting a man for nine years and I never once thought about the day after.";
		case 4: return "Somebody taught him. That's what I keep coming back to. Somebody held the glove first.";
		default: return "I'd salute, but I'd fall over.";
		}
	switch (n)
	{
	case 0: return "Friendly! Friendly. God. I'd forgotten what a face does.";
	case 1: return "Don't run up here. They're blind, not deaf.";
	case 2: return "We weren't lost. Everybody thinks we were lost.";
	case 3: return "The post's still transmitting. I didn't leave anything on.";
	case 4: return "If a man in a grey coat holds a door for you, do not go through it.";
	}
	return "Thirty-eight. I've crossed out thirty-eight.";
}
