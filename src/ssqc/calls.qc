// calls.qc
// Things that come to you. Now and then, out in the country, something happens to
// everybody at once, wherever they are. Never more than two in a trip, and never
// while there is a boss about.
//
//   the visit   something very big goes over, comes back, and is carrying something
//   the dark    somebody has taken the light, and has it on them
//   the wards   (in a town that has some) they go out
//
// Nothing here is in the maps. qdc_calls remembers how many there have been on this
// trip (qdc_trip), so that going down a hole and back up doesn't bring another.
// For testing: qt_call 1 to 3 brings that one, soon.

#define CALL_VISIT 1
#define CALL_DARK 2
#define CALL_WARDS 3
#define CALL_TAG 900          // .qu_tag of whoever came with one

float call_kind, call_step, call_next, call_until, call_frame;
float call_mon;               // who it brings
entity call_what;             // the big one, the one with the light, or the chest
float call_soon;              // no sooner than this

float Call_Left()
{
	entity e;
	float n = 0;
	for (e = findfloat(world, qu_tag, CALL_TAG); e; e = findfloat(e, qu_tag, CALL_TAG))
		if (e.classname == "enemy" && e.health > 0)
			n++;
	return n;
}

// Somebody it could happen to. town: only those in the town, or only those who aren't (-1: all)
entity Call_Who(float town)
{
	entity p, who = world;
	float n = 0;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class && p.health > 0 && !p.deadflag && (town < 0 || (In_Town(p.origin) ? 1 : 0) == town) && random() * ++n < 1)
			who = p;
	return who;
}

// Room for somebody to stand, between near and far of o and in sight of it. '0 0 0': none
vector Call_Room(vector o, float near, float far, float half)
{
	float n, a, d;
	vector at;
	for (n = 0; n < 24; n++)
	{
		a = random() * 6.28;
		d = near + random() * (far - near);
		at = o + [cos(a) * d, sin(a) * d, 30];
		traceline(at, at - '0 0 160', MOVE_NOMONSTERS, world);
		if (trace_startsolid || trace_fraction == 1)
			continue;
		at = trace_endpos + '0 0 26';
		if (Shuffle_Room(at, o + '0 0 20', half) && !Spot_Occupied(at))
			return at;
	}
	return '0 0 0';
}

// elite: 0 small, 1 elite, 2 one with a name
entity Call_Monster(entity p, float mon, float elite, float near)
{
	vector at = Call_Room(p.origin, near, near + 240, 26);
	if (at == '0 0 0')
		return world;
	entity e = Mon_Create(mon, at, elite == 1, TRUE);
	e.qu_tag = CALL_TAG;
	if (!elite)
		Mon_Lesser(e);
	else if (elite == 2)
		Named_Make(e, 99);
	Mon_Alert(e, p, FALSE);
	particle(at, '0 0 3', 73, 40);
	return e;
}

void Call_Over()
{
	call_kind = 0;
	call_next = time + 420 + random() * 300;
}

// ---------------------------------------------------------------------------
// The visit
// ---------------------------------------------------------------------------
#define VISIT_UP 260
.float vs_lanes, vs_z;
.vector vs_from, vs_dir;

void Visit_Lane(entity t)
{
	vector to = t.origin + t.velocity * 0.4;
	float a = random() * 6.283;
	self.vs_dir = (FlatDist(self.origin, to) > 300) ? FlatDir(self.origin, to) : [cos(a), sin(a), 0];
	self.vs_z = t.origin_z;
	self.vs_from = to - self.vs_dir * 900;
	self.vs_from_z = t.origin_z + VISIT_UP;
	self.count = 0;
	self.m_f = 0;
}

void Visit_Drop(vector near)
{
	vector o = Call_Room(near, 90, 260, 30);
	if (o == '0 0 0')
		o = Call_Room(near, 40, 500, 24);
	if (o == '0 0 0')
		return;
	ev_rare = RARITY_ACCURSED;
	ev_gold = 130 + floor(random() * 80);
	wood_skip = TRUE;
	call_what = Shuffle_Spawn(o - '0 0 26', Event_Chest);
	wood_skip = FALSE;
	te_explosion(o);
	particle(o, '0 0 5', 100, 160);
	sound(call_what, CHAN_BODY, "weapons/r_exp3.wav", 1, 0.3);
	Team_Shake(o, 900, 0.6);
	Team_Print("It was carrying something\n\nIt isn't now");
}

void Visit_Think()
{
	entity e, nx, p;
	vector q, o;
	float i;
	self.nextthink = time + 0.1;
	self.m_f += 1;
	if (level_ending)
	{
		self.velocity = '0 0 0';
		return;
	}
	if (self.count == 2)
	{
		// Up, and off
		self.frame = 56 + self.m_f % 12;
		if (self.m_f % 6 == 1)
			sound(self, CHAN_WEAPON, "qdc/wing.ogg", 1, 0.2);
		self.velocity = self.vs_dir * 900 + '0 0 260';
		if (self.m_f > 40)
			remove(self);
		return;
	}
	if (!self.count)
	{
		// Round to where the lane starts
		self.frame = 56 + self.m_f % 12;
		q = self.vs_from - self.origin;
		if (self.m_f % 6 == 1)
			sound(self, CHAN_WEAPON, "qdc/wing.ogg", 1, 0.2);
		if (vlen(q) > 90 && self.m_f < 50)
		{
			self.velocity = normalize(q) * min(1150, vlen(q) * 5);
			self.angles_y = vectoyaw(q);
			return;
		}
		self.count = 1;
		self.m_f = 0;
		self.velocity = '0 0 0';
		self.angles_y = vectoyaw(self.vs_dir);
		for (i = 300; i < 1650; i += 150)
		{
			o = self.vs_from + self.vs_dir * i;
			Mark(MARK_FIRE, [o_x, o_y, self.vs_z - 22], 84, 1.2 + i / 900);
		}
		sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 1, 0);
		return;
	}
	self.frame = 68 + self.m_f % 12;
	self.angles_y = vectoyaw(self.vs_dir);
	if (self.m_f < 10)
		return;
	if (self.m_f == 10)
		sound(self, CHAN_WEAPON, "qdc/breath.ogg", 1, 0);
	self.velocity = self.vs_dir * 860;
	o = self.origin + self.vs_dir * 150;
	q = o + self.vs_dir * 190;
	q_z = self.vs_z;
	if (!In_Town(q))
	{
		Puff(self, o - '0 0 20', self.vs_dir * 560 + '0 0 -560' + randomvec() * 60, 0, 0, 0.55, 0.9);
		for (e = findradius(q, 130); e; e = nx)
		{
			nx = e.chain;
			if (!e.takedamage || e.health <= 0 || time < e.puff_next || FlatDist(e.origin, q) > 84)
				continue;
			e.puff_next = time + 0.6;
			Hit_Elements(6, 0, 0, FALSE);
			if (e.classname == "player")
				DR_Hit(e, 20 + 4 * DR_Proud(), 120);
			else if (e.classname == "enemy" && !e.qu_tag)
				T_Damage(e, self, e.max_health * 0.4, self.vs_dir, 60, 0, FALSE);
			Hit_Clear();
		}
		if (DR_Proud() > 0.3 && self.m_f % 2)
			Patch_Leave(self, q, 6, 0, 3 + 3 * DR_Proud());      // it burns for a while where it has been
	}
	if (self.m_f < 28)
		return;
	p = Call_Who(0);
	if (--self.vs_lanes > 0 && p)
	{
		Visit_Lane(p);
		return;
	}
	if (p)
		Visit_Drop(p.origin);
	self.count = 2;
	self.m_f = 0;
}

void Visit_Begin(entity p)
{
	entity e = spawn();
	float a = random() * 6.28;
	e.classname = "visitor";
	setmodel(e, "progs/qdc_dragon.mdl");
	setsize(e, '0 0 0', '0 0 0');
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NOCLIP;
	e.pvsflags = PVSF_IGNOREPVS;
	setorigin(e, p.origin + [cos(a) * 1700, sin(a) * 1700, VISIT_UP + 160]);
	e.vs_lanes = 3 + (party_size > 2) + rint(DR_Proud() * 2);
	e.think = Visit_Think;
	e.nextthink = time + 0.1;
	call_what = e;
	entity oself = self;
	self = e;
	Visit_Lane(p);
	self = oself;
}

void Visit_Frame()
{
	entity p;
	if (!call_step)
	{
		p = Call_Who(0);
		if (!p)
		{
			Call_Over();
			return;
		}
		sound(p, CHAN_AUTO, "qdc/roar.ogg", 0.6, 0);
		Team_Shake(p.origin, 1200, 0.4);
		Team_Print("Every bird goes up at once\n\nKeep moving");
		call_step = 1;
		call_until = time + 3.5;
		return;
	}
	if (call_step == 1)
	{
		if (time < call_until)
			return;
		p = Call_Who(0);
		if (!p)
		{
			Call_Over();
			return;
		}
		Visit_Begin(p);
		call_step = 2;
		return;
	}
	if (!find(world, classname, "visitor"))
		Call_Over();
}

// ---------------------------------------------------------------------------
// The dark
// ---------------------------------------------------------------------------
void Dark_Step(float n)
{
	Clock_Dark(bound(0, n, 7) / 12);
}

void Dark_Frame()
{
	entity p = Call_Who(0), e;
	float i;
	if (call_step <= 7)
	{
		// It goes a little at a time
		if (!call_step)
		{
			for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
				stuffcmd(e, "play qdc/whisper2.ogg\n");
			Team_Print("Somebody is taking the light");
		}
		Dark_Step(call_step);
		call_step++;
		if (call_step == 8)
		{
			call_next = time + 1;
			call_until = time + 170;
			call_what = world;
		}
		return;
	}
	if (call_step < 100)
	{
		if (time >= call_next && p)
		{
			// They come in lots; whoever has it comes with the third
			call_next = time + 9;
			for (i = 0; i < 2 + party_size && Call_Left() < 7 + party_size * 2; i++)
				Call_Monster(p, call_mon, 0, 260);
			call_step++;
			if (call_step >= 11 && !call_what)
			{
				e = Call_Monster(p, call_mon, 2, 330);
				if (e)
				{
					e.effects |= EF_BRIGHTLIGHT;
					call_what = e;
					Team_Print("There it is\n\nThat one has it");
					sound(e, CHAN_VOICE, "qdc/nemesis.ogg", 1, 0.2);
				}
			}
			if (call_what)
				call_next = time + 14;
		}
		if ((call_what && (call_what.classname != "enemy" || call_what.health <= 0)) || time > call_until)
		{
			if (time <= call_until)
			{
				Team_Print("It lets go of it");
				for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
					if (e.qdc_class)
						Xp_Give(e, 90 * Threat_Xp(Threat(), tier_num));
			}
			call_what = world;
			call_step = 100;
		}
		return;
	}
	call_step++;
	Dark_Step(108 - call_step);
	if (call_step >= 108)
		Call_Over();
}

// ---------------------------------------------------------------------------
// The wards
// ---------------------------------------------------------------------------
float Wards_Out() { return call_kind == CALL_WARDS && call_step > 0; }

// For the people of the town: what to run from
entity Wards_Near(vector o)
{
	entity e, best = world;
	float d = 300;
	if (!Wards_Out())
		return world;
	for (e = findfloat(world, qu_tag, CALL_TAG); e; e = findfloat(e, qu_tag, CALL_TAG))
		if (e.classname == "enemy" && e.health > 0 && FlatDist(e.origin, o) < d)
		{
			d = FlatDist(e.origin, o);
			best = e;
		}
	return best;
}

void Wards_Thanks()
{
	entity p, f, who = world;
	float n = 0;
	for (f = find(world, classname, "townsfolk"); f; f = find(f, classname, "townsfolk"))
		if (f.qdc_kind != FOLK_ARCHER && f.qdc_kind != FOLK_PRINCE && random() * ++n < 1)
			who = f;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (!p.qdc_class)
			continue;
		Xp_Give(p, 200 * Threat_Xp(Threat(), tier_num));
		p.qdc_gold += 60 + floor(random() * 40);
		sound(p, CHAN_AUTO, "misc/secret.wav", 0.7, ATTN_NORM);
		if (!who)
			continue;
		Prize_Make(p, Folk_Name(who.qdc_kind), Folk_Who(who.qdc_kind), place_num, place_num, TRUE, 1 + floor(random() * 9000));
		if (p.health > 0)
			Prize_Open(p);
	}
	Save_Soon();
}

void Wards_Frame()
{
	entity p = Call_Who(1), e;
	float i;
	if (!call_step)
	{
		if (!p)
		{
			Call_Over();
			return;
		}
		for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
			stuffcmd(e, "play qdc/bell.ogg\n");
		Team_Print("Somebody is ringing the bell\n\nThe wards have gone out");
		call_step = 1;
		call_next = time + 5;
		call_until = 0;
		return;
	}
	if (!p)
	{
		// They have gone and left the town to it
		if (!call_until)
			call_until = time + 25;
		if (time > call_until)
		{
			Team_Print("The bell has stopped");
			Call_Over();
		}
		return;
	}
	call_until = 0;
	if (call_step <= 3 && (time > call_next || (call_step > 1 && Call_Left() <= 1 && time > call_soon)))
	{
		for (i = 0; i < 3 + call_step + party_size * 2; i++)
			Call_Monster(Call_Who(1), call_mon, 0, 280);
		if (call_step >= 2)
			Call_Monster(p, call_mon, call_step - 1, 330);
		if (call_step == 3)
			Team_Print("That's the last of them coming");
		call_step++;
		call_next = time + 35;
		call_soon = time + 4;       // (nothing counts as beaten before it is there)
		return;
	}
	if (call_step > 3 && time > call_soon && (!Call_Left() || time > call_next + 75))
	{
		// (whoever is still hiding somewhere, the wards see to)
		Team_Print("The wards come back on, one after another\n\nSo do the lamps");
		Call_Over();
		Wards_Thanks();
	}
}

// ---------------------------------------------------------------------------
// Whether, when and which
// ---------------------------------------------------------------------------
void Calls_Precache()
{
	if (Place_Kept(place_num))
		precache_model("progs/qdc_dragon.mdl");
}

float Call_Been()
{
	float c = cvar("qdc_calls"), trip = cvar("qdc_trip");
	return (floor(c / 10) == trip) ? c % 10 : 0;
}

void Calls_Pick()
{
	float test = cvar("sv_cheats") ? cvar("qt_call") : 0, been = Call_Been();
	entity p;
	call_next = time + 60 + random() * 60;
	if (boss)
		return;
	if (!test && random() > (been ? 0.1 : 0.3))
		return;
	if (been >= 2 && !test)
		return;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.shop || p.deadflag)
			return;
	float in = Call_Who(1) != world, out = Call_Who(0) != world, k;
	if (test)
		k = test;
	else if (in)
		k = CALL_WARDS;
	else
		k = (random() < 0.5) ? CALL_VISIT : CALL_DARK;
	if ((k == CALL_WARDS) ? !in : !out)
	{
		if (test)
			call_next = time + 2;
		return;
	}
	call_kind = k;
	call_step = 0;
	call_what = world;
	call_mon = Quest_Monsters(0);
	cvar_set("qdc_calls", ftos(cvar("qdc_trip") * 10 + been + 1));
}

void Calls_Frame()
{
	if (time < call_frame || level_ending || !Place_Kept(place_num))
		return;
	call_frame = time + 0.5;
	if (!call_next)
	{
		if (Call_Who(-1))
			call_next = time + (cvar("qt_call") ? 3 : 80 + random() * 60);
		return;
	}
	if (!call_kind)
	{
		if (time > call_next)
			Calls_Pick();
		return;
	}
	if (call_kind == CALL_VISIT)
		Visit_Frame();
	else if (call_kind == CALL_DARK)
		Dark_Frame();
	else
		Wards_Frame();
}

// For the map (quests.qc)
entity Call_Goal()
{
	if (call_what.classname == "chest")
		return call_what.clickable ? call_what : world;
	return (call_what.classname == "enemy" && call_what.health > 0) ? call_what : world;
}
