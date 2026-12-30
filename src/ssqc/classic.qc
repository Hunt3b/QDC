// classic.qc
// The slipgate in the fields outside Hallowmere works. It leads to the first level of
// Quake itself, The Slipgate Complex (e1m1), and that level's own slipgate leads back.
//
// The level is read from the player's id1 folder. Nothing of it is in QDC, and none of it
// may ever be put there. What is here is what a Quake level needs to run: its doors,
// lifts, buttons, triggers and secrets, written for heroes seen from above. Its soldiers
// and dogs are QDC's (monsters.qc), and what lies about in it is QDC's loot.
//
// It counts as open country (level_num 0): there are no lives to lose, whoever falls gets
// up again at the start, and the saved game says Hallowmere all the while (save.qc).

#define SLIP_MAP "e1m1"
// Where the gate stands in the fields: tools/town.py, "where they came through"
#define SLIP_GATE '2016 -1888 24'

float slip_size;               // of the level's file, 0 = this computer hasn't got it
.float slip_has;               // players: how big theirs is, as their client says; -1 = it isn't there
vector slip_spot;

float Slip_File()
{
	float h = search_begin(strcat("maps/", SLIP_MAP, ".bsp"), 0, TRUE), n = 0;
	if (h < 0)
		return 0;
	if (search_getsize(h) > 0)
		n = search_getfilesize(h, 0);
	search_end(h);
	return n;
}

// ---------------------------------------------------------------------------
// The gate in the fields
// ---------------------------------------------------------------------------

// Why nobody can go through, "" = they can. Everybody loads the level from their own
// files, so everybody must have it, and the same one.
entity Cl_Inside(vector lo, vector hi);
// Whoever plays on the host's own computer has the host's files
float Slip_Here(entity p)
{
	return strstrofs(strtolower(infokey(p, INFOKEY_P_IP)), "loopback", 0) >= 0;
}

string Slip_Shut()
{
	entity p;
	float i;
	if (!slip_size)
		return "It hums, but there is nothing behind it\n\nThe host's id1 folder has no e1m1 from Quake";
	// By slots: somebody who is still loading is not a "player" yet, and would be left behind
	for (i = 1; (p = edict_num(i)) && clienttype(p) != CLIENTTYPE_NOTACLIENT; i++)
	{
		if (clienttype(p) != CLIENTTYPE_REAL || (p.classname == "player" && Slip_Here(p)) || p.slip_has == slip_size)
			continue;
		if (p.classname != "player")
			return "Somebody is still on their way here\n\nIt will take everybody or nobody";
		if (!p.slip_has)
			return strcat("It is still looking at ", p.netname);
		return strcat("It won't take ", p.netname, (p.slip_has < 0) ? "\n\nTheir id1 folder has no e1m1 from Quake" : "\n\nTheir e1m1 is not the same as the host's.\nEverybody needs the same edition of Quake");
	}
	return "";
}

void Slip_Said(entity p, float n) { p.slip_has = (n > 0) ? n : -1; }

// ---------------------------------------------------------------------------
// It is switched off. The panel beside it turns it on, for whoever knows the word, and the
// marines wrote that down in their ship, further out to the south-east. Which word it is
// is decided once for a campaign. Once it is on it stays on, for everybody (qdc_marks).
// ---------------------------------------------------------------------------
#define SLIP_PANEL '2184 -1968 0'
#define SLIP_PAGE '3336 -3744 1'
#define SLIP_STYLE 40            // the light that comes out of it (tools/town.py)
float slip_try;
.float slip_calm;

float Slip_On() { return Marks_Have(MARKS_SLIP); }

string Slip_TheWord()
{
	float k = floor(cvar("qdc_marks") / 16384) & 7;
	if (!k)
	{
		k = 1 + floor(random() * 6.99);
		Marks_Set(k * 16384);
	}
	switch (k)
	{
	case 1: return "ANTHRACITE";
	case 2: return "NIGHTJAR";
	case 3: return "THRESHOLD";
	case 4: return "SEXTANT";
	case 5: return "TALLOW";
	case 6: return "LONGSHORE";
	}
	return "PALISADE";
}

// The film in the gate and its light, as they should be now
.string slip_model;
void Slip_Look()
{
	entity e;
	for (e = find(world, classname, "slipfilm"); e; e = find(e, classname, "slipfilm"))
	{
		setmodel(e, Slip_On() ? e.slip_model : "");
		setorigin(e, e.origin);
	}
	lightstyle(SLIP_STYLE, Slip_On() ? "m" : "a");
}

// Map entity (brushes): what is to be seen between the stones
void qdc_slipfilm()
{
	self.classname = "slipfilm";
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.pvsflags = PVSF_IGNOREPVS;
	self.slip_model = self.model;
	Slip_Look();
}

// What the panel says to somebody. said "" = they have only just walked up to it
void Slip_Tell(entity p, string said)
{
	Evt_Begin(EVT_PANEL);
	WriteString(MSG_MULTICAST, said);
	Evt_End(p);
}
void Slip_Panel(entity p, string said)
{
	if (Slip_On())
	{
		centerprint(p, "GATE 1: OPEN\n\nIt has nothing else to say");
		return;
	}
	sound(p, CHAN_ITEM, "buttons/switch21.wav", 0.8, ATTN_NORM);
	if (time > p.slip_calm)
	{
		// Nobody can type and fight
		p.slip_calm = time + 60;
		p.protect_until = max(p.protect_until, time + 12);
	}
	Slip_Tell(p, "GATE 1: STANDBY");
}

void Slip_Wake()
{
	entity e;
	Marks_Set(MARKS_SLIP);
	Slip_Look();
	e = find(world, classname, "slipgate");
	if (e)
	{
		sound(e, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NONE);
		te_teleport(e.origin + '0 0 40');
		particle(e.origin + '0 -10 50', '0 -3 1', 145, 200);
		e.pain_finished = time + 1.5;
	}
	Save_Soon();
}

// Somebody typed something at it
void Slip_Word(entity p, string s)
{
	entity e;
	for (e = find(world, classname, "chest"); e && !e.slip_panel; e = find(e, classname, "chest"))
		;
	if (!e || p.health <= 0 || !p.qdc_class || FlatDist(p.origin, e.origin) > 170 || Slip_On() || time < slip_try)
		return;
	slip_try = time + 0.4;
	if (strtoupper(s) != Slip_TheWord())
	{
		sound(e, CHAN_ITEM, "buttons/switch04.wav", 1, ATTN_NORM);
		Slip_Tell(p, "NOT TODAY'S WORD");
		return;
	}
	for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
		if (clienttype(e) == CLIENTTYPE_REAL)
			Slip_Tell(e, "");
	Team_Print("Something wakes up between the stones");
	Slip_Wake();
}

void Slip_Test(entity p, float n)
{
	if (place_num != PLACE_TOWN)
		return;
	if (n == 1)
		Slip_Wake();
	else if (n == 2)
		sprint(p, strcat(Slip_TheWord(), "\n"));
	else
	{
		cvar_set("qdc_marks", ftos(cvar("qdc_marks") - Marks_Have(MARKS_SLIP)));
		Slip_Look();
	}
}

void Slip_Furnish()
{
	precache_model("progs/qdc_console.mdl");
	precache_model("progs/qdc_page.mdl");
	precache_sound("buttons/switch21.wav");
	precache_sound("buttons/switch04.wav");
	entity e = spawn(), oself = self;
	if (came_from == PLACE_SLIP)
		Marks_Set(MARKS_SLIP);          // they can't have come out of one that is off
	e.classname = "chest";                  // (it is clicked on and walked up to like one)
	e.slip_panel = TRUE;
	e.netname = "Control Panel";
	e.nm_title = "Click to use it";
	e.solid = SOLID_BBOX;
	e.movetype = MOVETYPE_NONE;
	setmodel(e, "progs/qdc_console.mdl");
	setsize(e, '-22 -16 0', '22 16 46');
	setorigin(e, SLIP_PANEL);
	e.angles = '0 270 0';
	e.qdc_solidprop = TRUE;
	e.takedamage = DAMAGE_NO;
	e.clickable = TRUE;
	e.health = e.max_health = 1;
	e.abslight = 0.5;

	e = spawn();
	setorigin(e, SLIP_PAGE);
	e.angles = '0 20 0';
	e.message = strcat("Watch orders, on the back of a ration card\nCaptain has the gate shut down between watches. Nobody opens it on their own, nobody opens it for anybody who calls from the other side, whoever it sounds like.\nToday's word for the panel is ", Slip_TheWord(), ". Learn it and burn this.");
	self = e;
	qdc_note();
	self = oself;
	Slip_Look();
}

void Slip_Go()
{
	string s = Slip_Shut();              // somebody may have joined since it was asked
	if (s != "")
	{
		centerprint(leave_by, s);
		return;
	}
	Team_Print("Somewhere else entirely");
	te_teleport(leave_by.origin);
	sound(leave_by, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NONE);
	Level_Goto(PLACE_SLIP, FALSE, 1.2);
}

void Slip_GateThink()
{
	string s;
	if (level_ending)
		return;
	entity p = Cl_Inside(self.origin - '56 8 24', self.origin + '56 8 60');       // the shimmer between the stones
	if (!Slip_On())
	{
		self.nextthink = time + 0.1;
		if (p && time > self.pain_finished)
		{
			self.pain_finished = time + 5;
			centerprint(p, "Nothing happens\n\nThere is a panel beside it, with one light on");
		}
		return;
	}
	if (p && time > self.pain_finished && (s = Slip_Shut()) != "")
	{
		self.nextthink = time + 0.1;
		self.pain_finished = time + 4;
		centerprint(p, s);
		return;
	}
	self.nextthink = time + 0.05;
	if (!p || time < self.pain_finished)
		return;
	if (!p.qdc_class || boss)
	{
		self.pain_finished = time + 3;
		centerprint(p, boss ? "It will not let you go" : "Choose a class first:\nclick one of the cards, or press 1 to 4");
		return;
	}
	Leave_Offer(p, "somewhere else entirely", "", Slip_Go);
}

// Called in Hallowmere once the map is there. The map itself only has the stones.
void Slip_Gate()
{
	float i;
	entity e;
	vector o = SLIP_GATE;
	slip_size = Slip_File();
	Slip_Furnish();
	e = spawn();
	e.classname = "slipgate";
	setorigin(e, o);
	e.think = Slip_GateThink;
	e.nextthink = time + 2;
	for (i = 0; i < 4; i++)
	{
		e = spawn();
		setorigin(e, o + [(i - 1.5) * 52, -118, 0]);
		e.qdc_to = PLACE_SLIP;
		Gen_As(e, qdc_arrive);
	}
}

// ---------------------------------------------------------------------------
// Using things
// ---------------------------------------------------------------------------
.string killtarget;
.string map;
.float lip, dmg;

float Slip_In() { return place_num == PLACE_SLIP; }

void Cl_Fire(entity from, entity who)
{
	entity e, nx;
	dprint(sprintf("classic: %s at %v fires %s\n", from.classname, (from.absmin + from.absmax) * 0.5, from.target));
	if (from.message != "" && who.classname == "player")
	{
		centerprint(who, from.message);
		sound(who, CHAN_VOICE, "misc/talk.wav", 1, ATTN_NORM);
	}
	if (from.killtarget != "")
		for (e = find(world, targetname, from.killtarget); e; e = nx)
		{
			nx = find(e, targetname, from.killtarget);
			remove(e);
		}
	SUB_UseTargets(from, who);
}

// Which way it moves: "angle", with -1 for up and -2 for down
void Cl_MoveDir()
{
	if (self.angles == '0 -1 0')
		self.movedir = '0 0 1';
	else if (self.angles == '0 -2 0')
		self.movedir = '0 0 -1';
	else
	{
		makevectors(self.angles);
		self.movedir = v_forward;
	}
	self.angles = '0 0 0';
}

float Cl_Along(vector d, vector sz) { return fabs(d_x * sz_x + d_y * sz_y + d_z * sz_z); }

// Is a living hero in this box?
entity Cl_Inside(vector lo, vector hi)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && !p.deadflag && p.absmax_x > lo_x && p.absmin_x < hi_x && p.absmax_y > lo_y && p.absmin_y < hi_y && p.absmax_z > lo_z && p.absmin_z < hi_z)
			return p;
	return world;
}

// ---------------------------------------------------------------------------
// Things that move
// ---------------------------------------------------------------------------
#define CL_SHUT 0
#define CL_OPENING 1
#define CL_OPEN 2
#define CL_SHUTTING 3
.float cl_state;
.vector cl_a, cl_b, cl_c, cl_dest;       // shut, open, and halfway for the secret ones
.void() cl_done;
.float cl_set;                           // doors that touch move together
.float cl_hurt;

void Cl_Brush()
{
	self.solid = SOLID_BSP;
	self.movetype = MOVETYPE_PUSH;
	setmodel(self, self.model);
	setorigin(self, self.origin);
}

void Cl_Arrive()
{
	setorigin(self, self.cl_dest);
	dprint(sprintf("classic: %s at %v has moved\n", self.classname, (self.absmin + self.absmax) * 0.5));
	self.velocity = '0 0 0';
	self.think = SUB_Null;
	self.nextthink = 0;
	self.cl_done();
}

void Cl_Move(vector to, float sp, void() done)
{
	float d = vlen(to - self.origin);
	self.cl_dest = to;
	self.cl_done = done;
	self.think = Cl_Arrive;
	if (d < 1)
	{
		self.velocity = '0 0 0';
		Think_In(0.05);
		return;
	}
	self.velocity = normalize(to - self.origin) * sp;
	Think_In(max(0.05, d / sp));
}

// Somebody is in the way
void Cl_Squeeze(float n)
{
	if (time < self.cl_hurt || !other.takedamage)
		return;
	self.cl_hurt = time + 0.25;
	T_Damage(other, self, n, '0 0 0', 0, 0, FALSE);
}

void Cl_Precache(string a, string b)
{
	self.noise1 = a;
	self.noise2 = b;
	precache_sound(a);
	precache_sound(b);
}

// --- doors -----------------------------------------------------------------
void Cl_DoorShut();
void Cl_DoorIsShut() { self.cl_state = CL_SHUT; sound(self, CHAN_VOICE, self.noise1, 1, ATTN_NORM); }
void Cl_DoorIsOpen()
{
	self.cl_state = CL_OPEN;
	sound(self, CHAN_VOICE, self.noise1, 1, ATTN_NORM);
	if (self.wait < 0 || (self.spawnflags & 32))
		return;
	self.think = Cl_DoorShut;
	Think_In(self.wait);
}

void Cl_DoorShut()
{
	self.cl_state = CL_SHUTTING;
	sound(self, CHAN_VOICE, self.noise2, 1, ATTN_NORM);
	Cl_Move(self.cl_a, self.speed, Cl_DoorIsShut);
}

void Cl_DoorOpen()
{
	if (self.cl_state == CL_OPENING)
		return;
	if (self.cl_state == CL_OPEN)
	{
		if ((self.spawnflags & 32) || self.wait < 0)
			return;
		self.think = Cl_DoorShut;
		Think_In(self.wait);           // hold it a little longer
		return;
	}
	self.cl_state = CL_OPENING;
	sound(self, CHAN_VOICE, self.noise2, 1, ATTN_NORM);
	Cl_Move(self.cl_b, self.speed, Cl_DoorIsOpen);
}

void Cl_DoorUsed(entity activator)
{
	entity e, oself = self;
	float shut = ((self.spawnflags & 32) && self.cl_state == CL_OPEN);
	for (e = findfloat(world, cl_set, oself.cl_set); e; e = findfloat(e, cl_set, oself.cl_set))
	{
		self = e;
		self.message = "";
		if (shut) Cl_DoorShut();
		else Cl_DoorOpen();
	}
	self = oself;
	if (!shut && self.target != "")
		Cl_Fire(self, activator);
}

void Cl_DoorBlocked()
{
	Cl_Squeeze(self.dmg);
	if (self.wait >= 0)
	{
		if (self.cl_state == CL_SHUTTING)
			Cl_DoorOpen();
		else if (self.cl_state == CL_OPENING)
			Cl_DoorShut();
	}
}

// Opened by a blow or a shot
void Cl_ShotPain(entity attacker, float damage)
{
	self.health = self.max_health;
	self.colormod = '0 0 0';
	self.flash_until = 0;
	if (attacker.classname == "player")
	{
		dprint(sprintf("classic: %s at %v is hit\n", self.classname, (self.absmin + self.absmax) * 0.5));
		self.used(attacker);
	}
}
void Cl_ShotDie(entity attacker, float overkill, float heavy)
{
	self.takedamage = DAMAGE_YES;
	Cl_ShotPain(attacker, 0);
}
void Cl_Shootable()
{
	self.takedamage = DAMAGE_YES;
	self.qdc_solidprop = TRUE;
	self.health = self.max_health = 1;
	self.th_pain = Cl_ShotPain;
	self.th_die = Cl_ShotDie;
}

// What a click takes hold of. A door made of brushes says it is at 0 0 0, and heroes would
// turn that way to hit it: so there is a thing of its own in the middle of it.
void Cl_HandleUsed(entity activator)
{
	entity oself = self;
	self = self.owner;
	self.used(activator);
	self = oself;
}
void Cl_HandleThink()
{
	self.nextthink = time + 0.2;
	self.clickable = (self.owner.cl_state == CL_SHUT);
	self.takedamage = self.clickable ? DAMAGE_YES : DAMAGE_NO;
	// Some doors are five storeys high: keep it level with whoever is nearest
	entity p, best = world;
	vector o = self.origin;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && (!best || vlen(p.origin - o) < vlen(best.origin - o)))
			best = p;
	if (best)
		setorigin(self, [o_x, o_y, bound(self.owner.absmin_z + self.maxs_z, best.origin_z, self.owner.absmax_z - self.maxs_z)]);
}
void Cl_Handle(string name)
{
	entity e = spawn(), oself = self;
	e.classname = "handle";
	e.owner = self;
	e.netname = name;
	e.movetype = MOVETYPE_NONE;
	e.solid = SOLID_TRIGGER;
	setmodel(e, "progs/missile.mdl");     // (only things with a model can be clicked. Nobody sees it)
	e.alpha = 0.01;
	e.effects = EF_NOSHADOW;
	vector half = self.size * 0.5 + '2 2 0';
	half_z = min(half_z, 40);
	setorigin(e, Ent_Center(self));
	setsize(e, half * -1, half);
	e.used = Cl_HandleUsed;
	self = e;
	Cl_Shootable();
	self = oself;
	e.think = Cl_HandleThink;
	e.nextthink = time + 0.3;
}

// Watches over a set of doors: they open for whoever comes near
void Cl_FieldThink()
{
	entity p, d = self.owner;
	self.nextthink = time + 0.05;
	p = Cl_Inside(self.cl_a, self.cl_b);
	if (d.targetname != "" || d.max_health)
	{
		if (p && time > self.pain_finished && d.message != "" && d.cl_state == CL_SHUT)
		{
			self.pain_finished = time + 4;
			centerprint(p, d.message);
			sound(d, CHAN_ITEM, "misc/talk.wav", 1, ATTN_NORM);
		}
		return;
	}
	if (!p)
	{
		// Those who are after somebody can open doors too
		for (p = find(world, classname, "enemy"); p; p = find(p, classname, "enemy"))
			if (p.enemy && p.health > 0
				&& p.absmax_x > self.cl_a_x && p.absmin_x < self.cl_b_x && p.absmax_y > self.cl_a_y && p.absmin_y < self.cl_b_y && p.absmax_z > self.cl_a_z && p.absmin_z < self.cl_b_z)
				break;
	}
	if (!p)
		return;
	entity oself = self;
	self = d;
	Cl_DoorUsed(p);
	self = oself;
}

// Which doors belong together: those that touch, unless they say otherwise
void Cl_DoorsLink()
{
	entity a, b, f;
	float n = 0, more;
	for (a = find(world, classname, "func_door"); a; a = find(a, classname, "func_door"))
	{
		if (a.cl_set)
			continue;
		a.cl_set = ++n;
		f = spawn();
		f.classname = "doorfield";
		f.owner = a;
		f.cl_a = a.absmin;
		f.cl_b = a.absmax;
		for (more = !(a.spawnflags & 4); more; )
		{
			more = FALSE;
			for (b = find(world, classname, "func_door"); b; b = find(b, classname, "func_door"))
			{
				if (b.cl_set || (b.spawnflags & 4)
					|| b.absmin_x > f.cl_b_x || b.absmax_x < f.cl_a_x || b.absmin_y > f.cl_b_y || b.absmax_y < f.cl_a_y || b.absmin_z > f.cl_b_z || b.absmax_z < f.cl_a_z)
					continue;
				b.cl_set = n;
				f.cl_a = [min(f.cl_a_x, b.absmin_x), min(f.cl_a_y, b.absmin_y), min(f.cl_a_z, b.absmin_z)];
				f.cl_b = [max(f.cl_b_x, b.absmax_x), max(f.cl_b_y, b.absmax_y), max(f.cl_b_z, b.absmax_z)];
				if (a.targetname == "") a.targetname = b.targetname;
				if (a.message == "") a.message = b.message;
				more = TRUE;
			}
		}
		more = (a.targetname != "" || a.max_health) ? 24 : 60;
		f.cl_a -= [more, more, 8];
		f.cl_b += [more, more, 8];
		f.think = Cl_FieldThink;
		f.nextthink = time + 0.3;
	}
	remove(self);
}

float cl_linking;
void func_door()
{
	Cl_MoveDir();
	Cl_Brush();
	self.classname = "func_door";
	if (!self.speed) self.speed = 100;
	if (!self.wait) self.wait = 3;
	if (!self.lip) self.lip = 8;
	if (!self.dmg) self.dmg = 2;
	switch (self.sounds)
	{
	case 0: Cl_Precache("misc/null.wav", "misc/null.wav"); break;
	case 1: Cl_Precache("doors/drclos4.wav", "doors/doormv1.wav"); break;
	case 2: Cl_Precache("doors/hydro2.wav", "doors/hydro1.wav"); break;
	case 3: Cl_Precache("doors/stndr2.wav", "doors/stndr1.wav"); break;
	default: Cl_Precache("doors/ddoor2.wav", "doors/ddoor1.wav");
	}
	self.cl_a = self.origin;
	self.cl_b = self.origin + self.movedir * (Cl_Along(self.movedir, self.size) - self.lip);
	if (self.spawnflags & 1)
	{
		setorigin(self, self.cl_b);
		self.cl_b = self.cl_a;
		self.cl_a = self.origin;
	}
	self.used = Cl_DoorUsed;
	self.blocked = Cl_DoorBlocked;
	if (self.health)
		Cl_Shootable();
	if (!cl_linking)
	{
		cl_linking = TRUE;
		entity e = spawn();
		e.think = Cl_DoorsLink;
		e.nextthink = time + 0.2;
	}
}

// --- secret doors: a step aside, then out of the way -------------------------
void Cl_SecretBack3() { self.cl_state = CL_SHUT; sound(self, CHAN_VOICE, self.noise1, 1, ATTN_NORM); }
void Cl_SecretBack2() { sound(self, CHAN_VOICE, self.noise2, 1, ATTN_NORM); Cl_Move(self.cl_a, self.speed, Cl_SecretBack3); }
void Cl_SecretBack1() { self.think = Cl_SecretBack2; Think_In(1); }
void Cl_SecretBack() { self.cl_state = CL_SHUTTING; sound(self, CHAN_VOICE, self.noise2, 1, ATTN_NORM); Cl_Move(self.cl_c, self.speed, Cl_SecretBack1); }
void Cl_SecretOpen()
{
	self.cl_state = CL_OPEN;
	sound(self, CHAN_VOICE, self.noise1, 1, ATTN_NORM);
	if (self.spawnflags & 1)
		return;
	self.think = Cl_SecretBack;
	Think_In(self.wait);
}
void Cl_SecretGo2() { sound(self, CHAN_VOICE, self.noise2, 1, ATTN_NORM); Cl_Move(self.cl_b, self.speed, Cl_SecretOpen); }
void Cl_SecretGo1() { sound(self, CHAN_VOICE, self.noise1, 1, ATTN_NORM); self.think = Cl_SecretGo2; Think_In(1); }
void Cl_SecretUsed(entity activator)
{
	if (self.cl_state != CL_SHUT)
		return;
	self.cl_state = CL_OPENING;
	Cl_Fire(self, world);
	sound(self, CHAN_VOICE, self.noise2, 1, ATTN_NORM);
	Cl_Move(self.cl_c, self.speed, Cl_SecretGo1);
}
void Cl_SecretBlocked() { Cl_Squeeze(self.dmg); }

.float t_width, t_length;
void func_door_secret()
{
	vector a = self.angles;
	self.angles = '0 0 0';
	Cl_Brush();
	self.classname = "func_door_secret";
	makevectors(a);
	if (!self.dmg) self.dmg = 2;
	if (!self.wait) self.wait = 5;
	self.speed = 50;
	if (self.sounds == 1) Cl_Precache("doors/latch2.wav", "doors/winch2.wav");
	else if (self.sounds == 2) Cl_Precache("doors/airdoor2.wav", "doors/airdoor1.wav");
	else Cl_Precache("doors/basesec2.wav", "doors/basesec1.wav");
	float down = self.spawnflags & 4;
	if (!self.t_width) self.t_width = Cl_Along(down ? v_up : v_right, self.size);
	if (!self.t_length) self.t_length = Cl_Along(v_forward, self.size);
	self.cl_a = self.origin;
	self.cl_c = self.origin + (down ? v_up * -self.t_width : v_right * self.t_width * ((self.spawnflags & 2) ? -1 : 1));
	self.cl_b = self.cl_c + v_forward * self.t_length;
	self.used = Cl_SecretUsed;
	self.blocked = Cl_SecretBlocked;
	if ((self.targetname == "" && !(self.spawnflags & 8)) || (self.spawnflags & 16))
	{
		Cl_Shootable();
		Cl_Handle("Loose Panel");        // (from up here nobody would think of hitting a bare wall)
	}
}

// --- buttons: walk up to one ---------------------------------------------------
void Cl_ButtonIdle();
void Cl_ButtonBack()
{
	self.cl_state = CL_SHUT;
	self.trap_state = TRUE;              // somebody may still be leaning on it
	self.think = Cl_ButtonIdle;
	Think_In(0.1);
}
void Cl_ButtonOut() { self.frame = 0; Cl_Move(self.cl_a, self.speed, Cl_ButtonBack); }
void Cl_ButtonIn()
{
	self.cl_state = CL_OPEN;
	self.frame = 1;
	Cl_Fire(self, self.enemy);
	if (self.wait < 0)
		return;
	self.think = Cl_ButtonOut;
	Think_In(self.wait);
}
void Cl_ButtonUsed(entity activator)
{
	if (self.cl_state != CL_SHUT)
		return;
	self.cl_state = CL_OPENING;
	self.enemy = activator;
	sound(self, CHAN_VOICE, self.noise1, 1, ATTN_NORM);
	particle(Ent_Center(self), '0 0 2', 234, 30);
	Cl_Move(self.cl_b, self.speed, Cl_ButtonIn);
}
void Cl_ButtonIdle()
{
	entity p;
	vector c = Ent_Center(self);
	Think_In(0.1);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0 || FlatDist(BoxNearest(self, p.origin), p.origin) > 40 || p.absmin_z > self.absmax_z + 8 || p.absmax_z < self.absmin_z - 24)
			continue;
		traceline(p.origin, [c_x, c_y, bound(self.absmin_z + 2, p.origin_z, self.absmax_z - 2)], MOVE_NOMONSTERS, p);
		if (trace_fraction < 1 && trace_ent != self)
			continue;
		Cl_ButtonUsed(p);
		return;
	}
}
void func_button()
{
	Cl_MoveDir();
	Cl_Brush();
	self.classname = "func_button";
	Cl_Precache("buttons/switch21.wav", "misc/null.wav");
	if (!self.speed) self.speed = 40;
	if (!self.wait) self.wait = 1;
	if (!self.lip) self.lip = 4;
	self.cl_a = self.origin;
	self.cl_b = self.origin + self.movedir * (Cl_Along(self.movedir, self.size) - self.lip);
	self.used = Cl_ButtonUsed;
	if (self.health)
	{
		Cl_Shootable();
		Cl_Handle("Switch");
		return;
	}
	self.think = Cl_ButtonIdle;
	Think_In(0.5);
}

// --- lifts: cl_a is the bottom, cl_b the top ------------------------------------
void Cl_PlatDown();
void Cl_PlatIdle()
{
	entity p = Cl_Inside([self.absmin_x + 10, self.absmin_y + 10, self.absmax_z - 8], [self.absmax_x - 10, self.absmax_y - 10, self.absmax_z + 16]);
	Think_In(0.1);
	if (self.cl_state == CL_SHUT && p)
	{
		self.cl_state = CL_OPENING;
		self.velocity = '0 0 0';
		sound(self, CHAN_VOICE, self.noise1, 1, ATTN_NORM);
		Cl_Move(self.cl_b, self.speed, Cl_PlatDown);
		return;
	}
	if (self.cl_state != CL_OPEN)
		return;
	if (p)
		self.count = 0;
	else
		self.count += 0.1;
	if (self.count > 1.2)
	{
		self.cl_state = CL_SHUTTING;
		sound(self, CHAN_VOICE, self.noise1, 1, ATTN_NORM);
		Cl_Move(self.cl_a, self.speed, Cl_PlatDown);
	}
}
void Cl_PlatDown()          // it has got to one end or the other
{
	self.cl_state = (self.cl_state == CL_OPENING) ? CL_OPEN : CL_SHUT;
	self.count = 0;
	sound(self, CHAN_VOICE, self.noise2, 1, ATTN_NORM);
	self.think = Cl_PlatIdle;
	Think_In(0.1);
}
void Cl_PlatBlocked()
{
	Cl_Squeeze(1);
	float up = (self.cl_state == CL_OPENING);
	self.cl_state = up ? CL_SHUTTING : CL_OPENING;
	Cl_Move(up ? self.cl_a : self.cl_b, self.speed, Cl_PlatDown);
}
void Cl_PlatUsed(entity activator)
{
	self.targetname = "";
	if (self.cl_state == CL_OPEN)
		self.count = 9;
}
void func_plat()
{
	self.angles = '0 0 0';
	Cl_Brush();
	self.classname = "func_plat";
	Cl_Precache("plats/plat1.wav", "plats/plat2.wav");
	if (!self.speed) self.speed = 150;
	if (!self.height) self.height = self.size_z - 8;
	self.cl_b = self.origin;
	self.cl_a = self.origin - [0, 0, self.height];
	self.blocked = Cl_PlatBlocked;
	self.used = Cl_PlatUsed;
	self.think = Cl_PlatIdle;
	setorigin(self, self.cl_a);
	self.cl_state = CL_SHUT;
	Think_In(0.3);
}

void Cl_WallUsed(entity activator) { self.frame = 1 - self.frame; }
void func_wall()
{
	self.angles = '0 0 0';
	Cl_Brush();
	self.used = Cl_WallUsed;
}
void func_illusionary()
{
	self.angles = '0 0 0';
	setmodel(self, self.model);
	self.solid = SOLID_NOT;
}
void func_episodegate() { remove(self); }
void func_bossgate() { remove(self); }

// ---------------------------------------------------------------------------
// Triggers. Looked at every frame, not touched: what a hero flies through in a dash
// counts too.
// ---------------------------------------------------------------------------
void Cl_Volume(void() f)
{
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	setmodel(self, self.model);
	setorigin(self, self.origin);
	self.cl_a = self.absmin;
	self.cl_b = self.absmax;
	self.modelindex = 0;
	self.model = "";
	self.think = f;
	self.nextthink = time + 0.5;
}

void Cl_TriggerGo(entity p)
{
	if (time < self.attack_finished)
		return;
	self.attack_finished = time + max(0.2, self.wait);
	if (self.classname == "trigger_secret")
	{
		secrets_found += 1;
		if (self.message == "")
			self.message = "You found a secret area!";
		sound(p, CHAN_ITEM, "misc/secret.wav", 1, ATTN_NORM);
	}
	Cl_Fire(self, p);
	if (self.wait >= 0)
		return;
	self.used = __NULL__;
	self.takedamage = DAMAGE_NO;
	self.solid = SOLID_NOT;
	self.think = SUB_Remove;
	self.nextthink = time + 0.1;
}

void Cl_TriggerThink()
{
	vector fw;
	entity p;
	self.nextthink = time + 0.01;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0 || p.absmax_x <= self.cl_a_x || p.absmin_x >= self.cl_b_x || p.absmax_y <= self.cl_a_y || p.absmin_y >= self.cl_b_y || p.absmax_z <= self.cl_a_z || p.absmin_z >= self.cl_b_z)
			continue;
		if (self.movedir != '0 0 0')
		{
			// Only for somebody going this way
			fw = [p.velocity_x, p.velocity_y, 0];
			if (vlen(fw) < 20 || normalize(fw) * self.movedir < 0)
				continue;
		}
		Cl_TriggerGo(p);
		return;
	}
}

void trigger_multiple()
{
	if (!self.wait)
		self.wait = (self.classname == "trigger_once" || self.classname == "trigger_secret") ? -1 : 0.2;
	if (self.angles != '0 0 0')
		Cl_MoveDir();
	Cl_Volume(Cl_TriggerThink);
	self.used = Cl_TriggerGo;
	if (self.health)
	{
		// To be hit, not walked into
		self.solid = SOLID_BBOX;
		vector mid = (self.cl_a + self.cl_b) * 0.5;
		setorigin(self, mid);
		setsize(self, self.cl_a - mid - '0 0 48', self.cl_b - mid);     // (most are set high, for a gun: an axe reaches them too)
		Cl_Shootable();
		self.think = SUB_Null;
	}
	else if (self.spawnflags & 1)
		self.think = SUB_Null;       // only by something else
}
void trigger_once() { self.wait = -1; trigger_multiple(); }
void trigger_secret()
{
	secrets_total += 1;
	self.wait = -1;
	trigger_multiple();
}
void trigger_relay() { self.used = Cl_TriggerGo; self.solid = SOLID_NOT; }

void Cl_Counted(entity activator)
{
	self.count -= 1;
	if (self.count < 0)
		return;
	if (self.count)
	{
		if (!(self.spawnflags & 1))
			Team_Print((self.count == 1) ? "Only 1 more to go..." : strcat("Only ", ftos(self.count), " more to go..."));
		return;
	}
	if (!(self.spawnflags & 1))
		Team_Print("Sequence completed!");
	Cl_Fire(self, activator);
}
void trigger_counter()
{
	if (!self.count)
		self.count = 2;
	self.used = Cl_Counted;
	self.solid = SOLID_NOT;
}

// Through one of the small slipgates inside the level
void Cl_TeleportThink()
{
	entity p, to;
	self.nextthink = time + 0.05;
	p = Cl_Inside(self.cl_a, self.cl_b);
	if (!p || time < p.rift_until || self.targetname != "")
		return;
	to = find(world, targetname, self.target);
	if (!to)
		return;
	te_teleport(p.origin);
	makevectors(to.angles);
	p.rift_until = time + 0.7;
	p.velocity = v_forward * 60;
	setorigin(p, to.origin);
	p.safe_org = to.origin;
	dprint(sprintf("classic: %s taken to %v\n", p.netname, p.origin));
	p.protect_until = max(p.protect_until, time + 1);
	te_teleport(p.origin + v_forward * 24);
	sound(p, CHAN_AUTO, "misc/r_tele1.wav", 0.8, ATTN_NORM);
}
void Cl_TeleportUsed(entity activator) { self.targetname = ""; }
void trigger_teleport() { Cl_Volume(Cl_TeleportThink); self.used = Cl_TeleportUsed; }
void info_teleport_destination() { setorigin(self, self.origin + '0 0 27'); self.solid = SOLID_NOT; }

void Cl_HurtThink()
{
	entity p = Cl_Inside(self.cl_a, self.cl_b);
	self.nextthink = time + 0.5;
	if (p)
		T_Damage(p, world, self.dmg, '0 0 0', 0, 0, FALSE);
}
void trigger_hurt() { if (!self.dmg) self.dmg = 5; Cl_Volume(Cl_HurtThink); }

void Cl_PushThink()
{
	entity p;
	self.nextthink = time + 0.01;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && p.absmax_x > self.cl_a_x && p.absmin_x < self.cl_b_x && p.absmax_y > self.cl_a_y && p.absmin_y < self.cl_b_y && p.absmax_z > self.cl_a_z && p.absmin_z < self.cl_b_z)
			p.velocity = self.movedir * self.speed * 10;
}
void trigger_push() { if (!self.speed) self.speed = 1000; Cl_MoveDir(); Cl_Volume(Cl_PushThink); }
void trigger_monsterjump() { remove(self); }
void trigger_onlyregistered() { remove(self); }
void trigger_setskill() { remove(self); }

// ---------------------------------------------------------------------------
// The way out, and the way back
// ---------------------------------------------------------------------------
void Slip_ExitGo()
{
	Team_Print(sprintf("%s\n\nSecrets %g of %g\nMonsters left behind: %g\n\nBack to the fields", Level_Name(PLACE_SLIP), secrets_found, secrets_total, enemies_alive));
	te_teleport(leave_by.origin);
	sound(leave_by, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NONE);
	Level_Goto(PLACE_TOWN, FALSE, 4);
}

void Slip_ExitThink()
{
	entity p = Cl_Inside(self.cl_a, self.cl_b);
	self.nextthink = time + 0.05;
	if (!p || level_ending)
		return;
	if (!p.qdc_class)
	{
		if (time > self.pain_finished)
			centerprint(p, "Choose a class first:\nclick one of the cards, or press 1 to 4");
		self.pain_finished = time + 3;
		return;
	}
	Leave_Offer(p, "the fields outside Hallowmere", sprintf("Secrets %g of %g", secrets_found, secrets_total), Slip_ExitGo);
}

// What it was all for: a chest near the way out, and somebody who thinks it is theirs
float Slip_Fits(vector o, vector from, float wide)
{
	vector t;
	traceline(from, o, MOVE_NOMONSTERS, world);
	if (trace_fraction < 1)
		return FALSE;
	traceline(o, o - '0 0 200', MOVE_NOMONSTERS, world);
	if (trace_startsolid || trace_fraction == 1 || trace_plane_normal_z < 0.95 || pointcontents(trace_endpos + '0 0 3') != CONTENT_EMPTY)
		return FALSE;
	t = trace_endpos + '0 0 2';
	tracebox(t, [-wide, -wide, 0], [wide, wide, 56], t, MOVE_NORMAL, world);
	if (trace_startsolid || trace_allsolid)
		return FALSE;
	for (entity e = findradius(t, 80); e; e = e.chain)
		if (e.classname == "chest" || e.classname == "monster_waiting")
			return FALSE;
	slip_spot = t - '0 0 2';
	return TRUE;
}

void Slip_Prize()
{
	float r, a, done = 0;
	vector c = (self.owner.cl_a + self.owner.cl_b) * 0.5, eye = c;
	entity e;
	// The gate is in a hollow of the wall: look from a little way in front of it
	for (r = 0; r < 4; r++)
	{
		eye = c + ((r == 0) ? '0 1 0' : ((r == 1) ? '0 -1 0' : ((r == 2) ? '1 0 0' : '-1 0 0'))) * 120;
		traceline(c, eye, MOVE_NOMONSTERS, world);
		if (trace_fraction == 1)
			break;
	}
	if (r > 3)
		eye = c;
	for (r = 70; r < 420 && done < 2; r += 20)
		for (a = 0; a < 6.28 && done < 2; a += 0.3927)
		{
			vector o = eye + [cos(a) * r, sin(a) * r, 0];
			if (FlatDist(o, c) < 130 || !Slip_Fits(o, eye, done ? 30 : 38))
				continue;
			e = spawn();
			setorigin(e, slip_spot + (done ? '0 0 26' : '0 0 0'));
			dprint(sprintf("classic: %s at %v, the way out is at %v\n", done ? "guard" : "chest", e.origin, c));
			if (!done)
			{
				e.angles = [0, vectoyaw(FlatDir(o, eye)), 0];
				e.ch_hoard = HOARD_DEEP;      // like the one at the end of a dungeon (hoard.qc)
				Gen_As(e, qdc_chest);
			}
			else
			{
				e.qdc_mon = MON_ENFORCER;
				e.qdc_named = 99;
				Gen_As(e, qdc_monster);
			}
			done++;
			r += 60;
		}
	if (done < 2)
		dprint("classic: no room by the way out\n");
	remove(self);
}

void trigger_changelevel()
{
	Cl_Volume(Slip_ExitThink);
	self.classname = "slipexit";
	entity e = spawn();
	e.owner = self;
	e.think = Slip_Prize;
	e.nextthink = time + 0.25;
}

// Whoever has had enough goes back the way they came: the pad they arrive on
void Slip_BackThink()
{
	float a = time * 4, i;
	Way_Think();
	if (level_ending)
		return;
	for (i = 0; i < 2; i++)
		particle(self.origin + [cos(a + i * 3.1416) * 30, sin(a + i * 3.1416) * 30, -20 + random() * 56], '0 0 1', 145, 3);
}

void Slip_Start()
{
	entity e = spawn(), s = self;
	setorigin(e, s.origin);
	e.qdc_to = PLACE_TOWN;
	e.message = "the fields outside Hallowmere";
	e.height = 34;
	Gen_As(e, qdc_way);
	e.trap_state = FALSE;           // (they arrive on top of it)
	e.think = Slip_BackThink;
}

// Called by the player starts (world.qc)
void Slip_Arrive()
{
	if (self.classname == "info_player_start")
	{
		Slip_Start();
		return;
	}
	self.qdc_to = came_from;
	qdc_arrive();
}

// ---------------------------------------------------------------------------
// Who lives there
// ---------------------------------------------------------------------------
void Cl_Monster(float k)
{
	if (!Slip_In())
	{
		remove(self);
		return;
	}
	self.target = self.targetname = "";          // their rounds; here they stand and wait
	self.message = "";
	self.health = 0;
	self.qdc_mon = k;
	qdc_monster();
}
void monster_army() { Cl_Monster(MON_GRUNT); }
void monster_dog() { Cl_Monster(MON_DOG); }
void monster_enforcer() { Cl_Monster(MON_ENFORCER); }
void monster_knight() { Cl_Monster(MON_KNIGHT); }
void monster_hell_knight() { Cl_Monster(MON_HELLKNIGHT); }
void monster_ogre() { Cl_Monster(MON_OGRE); }
void monster_ogre_marksman() { Cl_Monster(MON_OGRE); }
void monster_demon1() { Cl_Monster(MON_FIEND); }
void monster_shambler() { Cl_Monster(MON_SHAMBLER); }
void monster_zombie() { Cl_Monster(MON_ZOMBIE); }
void monster_wizard() { Cl_Monster(MON_SCRAG); }
void monster_shalrath() { Cl_Monster(MON_VORE); }
void monster_tarbaby() { Cl_Monster(MON_SPAWN); }
void monster_fish() { remove(self); }

// ---------------------------------------------------------------------------
// What lies about. Quake counts on you picking up everything; QDC has much less of it,
// and better. Small boxes are now and then a medkit or ammunition, and the guns and
// armour are chests.
// ---------------------------------------------------------------------------
void Cl_Lay()
{
	vector o;
	traceline(self.origin + '0 0 8', self.origin - '0 0 200', MOVE_NOMONSTERS, self);
	o = trace_endpos;
	if (self.qdc_kind)
		Loot_Spawn(self.qdc_kind, o + '0 0 16', self.count);
	else
	{
		entity e = spawn();
		setorigin(e, o);
		e.angles = '0 270 0';
		e.ch_gear = 1;
		e.ch_gold = 30;
		e.ch_rarity = self.ch_rarity;
		e.ch_gems = (self.ch_rarity > RARITY_COMMON);
		e.ch_nails = 25;
		Gen_As(e, qdc_chest);
	}
	remove(self);
}
void Cl_Item(float kind, float n, float chance)
{
	self.solid = SOLID_NOT;
	if (!Slip_In() || random() > chance)
	{
		remove(self);
		return;
	}
	if (kind)
		setorigin(self, self.origin + '16 16 0');      // (their corner is where the map says, not their middle)
	self.qdc_kind = kind;
	self.count = n;
	self.think = Cl_Lay;
	self.nextthink = time + 0.3;
}
void Cl_Chest(float rarity) { self.ch_rarity = rarity; Cl_Item(0, 0, 1); }

void item_health() { Cl_Item(LOOT_POTION, 1, 0.3); }
void item_shells() { Cl_Item(LOOT_NAILS, PACK_NAILS, 0.5); }
void item_spikes() { Cl_Item(LOOT_NAILS, PACK_NAILS, 0.7); }
void item_rockets() { Cl_Item(LOOT_ROCKETS, PACK_ROCKETS, 0.7); }
void item_cells() { Cl_Item(LOOT_ROCKETS, PACK_ROCKETS, 0.7); }
void item_armor1() { Cl_Chest(RARITY_COMMON); }
void item_armor2() { Cl_Chest(RARITY_COMMON); }
void item_armorInv() { Cl_Chest(RARITY_ENCHANTED); }
void weapon_supershotgun() { Cl_Chest(RARITY_ENCHANTED); }
void weapon_nailgun() { Cl_Chest(RARITY_ENCHANTED); }
void weapon_supernailgun() { Cl_Chest(RARITY_ENCHANTED); }
void weapon_grenadelauncher() { Cl_Chest(RARITY_ENCHANTED); }
void weapon_rocketlauncher() { Cl_Chest(RARITY_ENCHANTED); }
void weapon_lightning() { Cl_Chest(RARITY_ENCHANTED); }
void item_artifact_super_damage() { Cl_Chest(RARITY_ACCURSED); }
void item_artifact_invulnerability() { Cl_Chest(RARITY_ACCURSED); }
void item_artifact_invisibility() { Cl_Chest(RARITY_ENCHANTED); }
void item_artifact_envirosuit() { Cl_Chest(RARITY_COMMON); }
void item_key1() { self.qdc_key = 1; qdc_keyitem(); }
void item_key2() { self.qdc_key = 2; qdc_keyitem(); }
void item_sigil() { remove(self); }

// ---------------------------------------------------------------------------
// Sounds, lights and the rest
// ---------------------------------------------------------------------------
void Cl_Hum(string s, float vol)
{
	precache_sound(s);
	ambientsound(self.origin, s, vol, ATTN_STATIC);
	remove(self);
}
void ambient_comp_hum() { Cl_Hum("ambience/comp1.wav", 1); }
void ambient_drone() { Cl_Hum("ambience/drone6.wav", 0.5); }
void ambient_suck_wind() { Cl_Hum("ambience/suck1.wav", 1); }
void ambient_flouro_buzz() { Cl_Hum("ambience/buzz1.wav", 1); }
void ambient_drip() { Cl_Hum("ambience/drip1.wav", 0.5); }
void ambient_thunder() { Cl_Hum("ambience/thunder1.wav", 0.5); }
void ambient_light_buzz() { Cl_Hum("ambience/fl_hum1.wav", 0.5); }
void ambient_swamp1() { Cl_Hum("ambience/swamp1.wav", 0.5); }
void ambient_swamp2() { Cl_Hum("ambience/swamp2.wav", 0.5); }
void light_fluoro() { Cl_Hum("ambience/fl_hum1.wav", 0.5); }
void light_fluorospark() { Cl_Hum("ambience/buzz1.wav", 0.5); }
void light_globe() { remove(self); }
void light_torch_small_white() { remove(self); }
void light_flame_small_yellow() { qdc_torch(); }
void light_flame_small_white() { qdc_torch(); }
void path_corner() { remove(self); }
void info_null() { remove(self); }
void info_notnull() {}
void info_intermission() { remove(self); }
void misc_explobox() { remove(self); }
void misc_explobox2() { remove(self); }
void misc_fireball() { remove(self); }
void misc_teleporttrain() { remove(self); }
void air_bubbles() { remove(self); }
void viewthing() { remove(self); }

// From worldspawn. The flicker of Quake's own lamps: its maps count on them.
void Slip_World()
{
	float i;
	precache_sound("misc/null.wav");
	lightstyle(1, "mmnmmommommnonmmonqnmmo");
	lightstyle(2, "abcdefghijklmnopqrstuvwxyzyxwvutsrqponmlkjihgfedcba");
	lightstyle(3, "mmmmmaaaaammmmmaaaaaabcdefgabcdefg");
	lightstyle(4, "mamamamamama");
	lightstyle(5, "jklmnopqrstuvwxyzyxwvutsrqponmlkj");
	lightstyle(6, "nmonqnmomnmomomno");
	lightstyle(7, "mmmaaaabcdefgmmmmaaaammmaamm");
	lightstyle(8, "mmmaaammmaaammmabcdefaaaammmmabcdefmmmaaaa");
	lightstyle(9, "aaaaaaaazzzzzzzz");
	lightstyle(10, "mmamammmmammamamaaamammma");
	lightstyle(11, "abcdefghijklmnopqrrqponmlkjihgfedcba");
	for (i = 32; i < 64; i++)
		lightstyle(i, "m");          // lamps with a switch: always on
	lightstyle(63, "a");
}
