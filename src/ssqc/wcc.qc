// wcc.qc
// Three letters. People have heard of them, nobody agrees what they stand for,
// and somebody or something keeps writing them where the road stops. They are
// runes, older than Orm's, and three great beasts have one each. There is a
// place where they belong. When all three are there, it is a question, and
// something answers.
//
// What the team has of them is in its deeds (defs.qc): the three are shared,
// saved with the campaign, and outlast every run through the portal.

void Boss_Gone_Hall(entity lair);

// ---------------------------------------------------------------------------
// The runes
// ---------------------------------------------------------------------------
float Wcc_Bit(float n) { return (n == 0) ? DEED_W : ((n == 1) ? DEED_C1 : DEED_C2); }
float Wcc_Held() { return ((deeds & DEED_W) ? 1 : 0) + ((deeds & DEED_C1) ? 1 : 0) + ((deeds & DEED_C2) ? 1 : 0); }
float Wcc_Set() { return ((deeds & DEED_SETW) ? 1 : 0) + ((deeds & DEED_SETC1) ? 1 : 0) + ((deeds & DEED_SETC2) ? 1 : 0); }

// For the character screen
string Wcc_Sheet()
{
	if (!Wcc_Held())
		return "";
	string s = strcat((deeds & DEED_W) ? "W" : "_", " ", (deeds & DEED_C1) ? "C" : "_", " ", (deeds & DEED_C2) ? "C" : "_");
	return strcat("The old runes|", s, (Wcc_Set() == 3) ? "  (where they belong)\n" : "\n");
}

void Letter_Take(entity p)
{
	float n;
	Deeds_Set(deeds | Wcc_Bit(self.count));
	n = Wcc_Held();
	sound(p, CHAN_AUTO, "qdc/deep.ogg", 1, ATTN_NONE);
	sound(p, CHAN_AUTO, "misc/secret.wav", 0.8, ATTN_NONE);
	te_teleport(self.origin);
	Team_Shake(self.origin, 1500, 0.5);
	Save_Soon();
	if (n == 3)
		Team_Print("W   C   C\n\nThat is all of them.\nThey have stopped being cold. They lean, all three,\nthe same way, like dogs that know the road.\nThere are trees at the end of it");
	else
		Team_Print(strcat("A rune, and not one that anybody carved\n\n", self.count ? "C" : "W", (n == 1) ? "\n\nIt is very cold. It is heavier on one side,\nand it isn't always the same side" : "\n\nIt has found the other one in your bag.\nThey are lying edge to edge. You didn't put them so"));
	remove(self);
}

void Letter_Think()
{
	entity p = Player_Near(self.origin, 58);
	self.nextthink = time + 0.1;
	if (p && time > self.pain_finished)
	{
		Letter_Take(p);
		return;
	}
	setorigin(self, self.qdc_pos + [0, 0, 8 + 5 * sin(time * 1.6)]);
	if (random() < 0.5)
		particle(self.origin + randomvec() * 18, '0 0 2', 234, 2);
	// It would rather not be left behind
	if (time < self.pw_until)
		return;
	p = Player_Near(self.origin, 3000);
	if (p)
		self.qdc_pos = self.qdc_pos + normalize(p.origin - self.qdc_pos) * 22;
}

// n: 0 = W, 1 and 2 = the two Cs. Nothing falls if the team has it.
void Letter_Drop(vector o, float n)
{
	if (deeds & Wcc_Bit(n))
		return;
	entity e = spawn();
	e.classname = "letter";
	e.count = n;
	e.solid = SOLID_NOT;
	setmodel(e, n ? "progs/qdc_letterc.mdl" : "progs/qdc_letterw.mdl");
	e.angles = '0 270 0';
	e.effects = EF_DIMLIGHT;
	e.scale = 1.25;
	e.pvsflags = PVSF_IGNOREPVS;
	e.qdc_pos = o + '0 0 14';
	setorigin(e, e.qdc_pos);
	e.pain_finished = time + 1.2;
	e.pw_until = time + 14;
	e.think = Letter_Think;
	e.nextthink = time + 0.1;
	sound(e, CHAN_VOICE, "qdc/beam.ogg", 0.8, 0.3);
}

void Wcc_Precache()
{
	float i;
	precache_model("progs/qdc_letterw.mdl");
	precache_model("progs/qdc_stand.mdl");
	precache_model("progs/qdc_whorl.mdl");
	precache_model("progs/qdc_letterc.mdl");
	for (i = 1; i <= 4; i++)
		precache_model(strcat("progs/qdc_scrawl", ftos(i), ".mdl"));
	precache_model("progs/qdc_archer.mdl");
	precache_model("progs/qdc_sticks1.mdl");
	precache_model("progs/qdc_sticks2.mdl");
	precache_sound("qdc/beam.ogg");
	precache_sound("qdc/deep.ogg");
	precache_sound("qdc/horn.ogg");
	precache_sound("qdc/hiss.ogg");
	precache_sound("qdc/whorl.ogg");
	precache_sound("qdc/roar.ogg");
	precache_sound("qdc/roarhurt.ogg");
	precache_sound("qdc/tread.ogg");
	for (i = 1; i <= 4; i++)
		precache_sound(strcat("qdc/whisper", ftos(i), ".ogg"));
}

// ---------------------------------------------------------------------------
// What is written where the road stops. Most of it isn't there if you look again.
// ---------------------------------------------------------------------------
void Scrawl_Think()
{
	entity p = Player_Near(self.origin, 250);
	self.nextthink = time + 0.1;
	if (self.trap_state)
	{
		self.alpha -= 0.045;
		if (self.alpha <= 0.05)
			remove(self);
		return;
	}
	if (p)
	{
		self.m_f += 1;
		if (self.m_f == 4 && random() < 0.6)
			sound(self, CHAN_VOICE, strcat("qdc/whisper", ftos(1 + floor(random() * 3.99)), ".ogg"), 0.35, ATTN_STATIC);
	}
	if (self.count && (self.m_f > self.count || (self.m_f && !Player_Near(self.origin, 430))))
		self.trap_state = TRUE;
}

entity Scrawl_Make(string mdl, vector o, float yaw)
{
	entity e = spawn();
	e.classname = "scrawl";
	e.solid = SOLID_NOT;
	setmodel(e, mdl);
	setorigin(e, o);
	e.angles = [0, yaw, 0];
	e.alpha = 0.85;
	if (random() < 0.75)
		e.count = 22 + random() * 22;       // tenths of a second that anybody has to look at it
	e.think = Scrawl_Think;
	e.nextthink = time + 0.5 + random();
	return e;
}

// On the walls of rooms that lead nowhere
void Scrawl_Rooms()
{
	float i, n = 0, c, a = floor(random() * cw * ch);
	for (i = 0; i < cw * ch && n < 2; i++)
	{
		c = (a + i * 7) % (cw * ch);
		if (!cell_used[c] || cell_role[c] == ROLE_START || cell_role[c] == ROLE_EXIT || Cell_Corridor(c))
			continue;
		float l = Cell_Links(c);
		if (l != 1 && l != 2 && l != 4 && l != 8)
			continue;
		if (random() > (n ? 0.25 : 0.6))
			continue;
		if (!Gen_WallSpot(c, 24, TRUE, FALSE) || wall_yaw == 90)
			continue;
		vector o = Grid_Pos(spot_x, spot_y);
		traceline(o + '0 0 40', o + '0 0 40' + wall_dir * 90, MOVE_NOMONSTERS, world);
		if (trace_fraction == 1 || trace_startsolid)
			continue;
		makevectors([0, wall_yaw, 0]);
		Scrawl_Make(strcat("progs/qdc_scrawl", ftos(1 + floor(random() * 3.99)), ".mdl"), trace_endpos + v_forward * 0.6 + '0 0 12', wall_yaw);
		n++;
	}
}

// Out of doors: wherever the ground runs in among things and stops
float Nook_At(vector o)
{
	float d, shut = 0;
	for (d = 0; d < 8; d++)
	{
		traceline(o, o + [cos(d * 0.7854), sin(d * 0.7854), 0] * 270, MOVE_NOMONSTERS, world);
		if (trace_startsolid)
			return 0;
		if (trace_fraction < 0.22)
			return 0;               // no room to lie down
		if (trace_fraction < 1)
			shut++;
	}
	return shut;
}

void Scrawl_Wild()
{
	float i, n = 0, want = 1 + (random() < 0.5);
	entity e;
	for (i = 0; i < 1600 && n < want; i++)
	{
		vector o;
		o_x = world.absmin_x + 380 + random() * (world.absmax_x - world.absmin_x - 760);
		o_y = world.absmin_y + 380 + random() * (world.absmax_y - world.absmin_y - 760);
		o_z = 170;
		traceline(o, o - '0 0 220', MOVE_NOMONSTERS, world);
		if (trace_startsolid || trace_fraction == 1 || trace_plane_normal_z < 0.9 || Contents_At(trace_endpos + '0 0 3') != CONTENT_EMPTY)
			continue;
		o = trace_endpos;
		if (Nook_At(o + '0 0 30') < ((i < 700) ? 7 : ((i < 1300) ? 6 : 5)))
			continue;
		tracebox(o + '0 0 40', '-46 -34 0', '46 34 24', o + '0 0 3', MOVE_NORMAL, world);
		if (trace_startsolid || trace_allsolid || trace_fraction < 1)
			continue;
		// Near enough to somewhere for something to live there, and not on anybody's step
		float busy = FALSE, near = FALSE;
		for (e = findradius(o, 900); e; e = e.chain)
		{
			if (e.classname == "enemy" || e.classname == "monster_waiting")
				near = TRUE;
			if (vlen(e.origin - o) < 420 && (e.classname == "way" || e.classname == "arrive" || e.classname == "stand" || e.classname == "vendor" || e.classname == "townsfolk" || e.classname == "checkpoint"))
				busy = TRUE;
			if (e.classname == "scrawl")
				busy = TRUE;
		}
		if (busy || !near)
			continue;
		// (lying with its foot to the south, where you are looking from)
		e = Scrawl_Make((random() < 0.6) ? "progs/qdc_sticks1.mdl" : "progs/qdc_sticks2.mdl", o + '0 0 0.5', 82 + random() * 16);
		e.alpha = 1;
		n++;
	}
	dprint(sprintf("scrawls: %g after %g\n", n, i));
}

// ---------------------------------------------------------------------------
// The stands
// ---------------------------------------------------------------------------
void Stand_Light(entity s)
{
	entity e = spawn();
	e.classname = "standrune";
	e.solid = SOLID_NOT;
	setmodel(e, s.count ? "progs/qdc_letterc.mdl" : "progs/qdc_letterw.mdl");
	e.angles = '0 270 0';
	e.effects = EF_DIMLIGHT;
	e.scale = 1.1;
	setorigin(e, s.origin + '0 0 72');
	s.trap_state = TRUE;
}

// What opens in the middle of them
void Gate_Think()
{
	float i, a = time * 5;
	self.nextthink = time + 0.1;
	self.angles_y += 9;
	for (i = 0; i < 5; i++)
	{
		float g = a + i * 1.2566, r = 30 + 16 * sin(time * 2 + i);
		particle(self.origin + [cos(g) * r, sin(g) * r, -22 + random() * 90], '0 0 1.6', (i & 1) ? 234 : 145, 4);
	}
}

void Gate_Open(vector o)
{
	entity e = spawn();
	setorigin(e, o + '0 0 26');
	e.effects = EF_BRIGHTLIGHT;
	e.solid = SOLID_NOT;
	setmodel(e, "progs/qdc_whorl.mdl");
	e.scale = 1;
	e.colormod = '1.9 0.8 0.4';
	e.classname = "askgate";
	e.think = Gate_Think;
	e.nextthink = time + 0.1;
	e = spawn();
	setorigin(e, o + '0 0 26');
	e.qdc_to = PLACE_ASK;
	e.message = "whatever it is that answers";
	e.height = 62;
	entity oself = self;
	self = e;
	qdc_way();
	self.pain_finished = time + 2.5;
	self = oself;
}

// All three. It takes its time, so that you can be sorry.
void Ask_Think()
{
	entity e;
	self.m_f += 1;
	self.nextthink = time + 0.1;
	float f = self.m_f, a;
	if (f == 1)
	{
		dread_want = 1;
		sound(self, CHAN_VOICE, "qdc/deep.ogg", 1, ATTN_NONE);
		lightstyle(1, "mkigecbaaaaaaaab");
		Team_Print("W   C   C");
	}
	if (f % 9 == 0)
	{
		Team_Shake(self.origin, 1400, 0.3 + f / 90);
		a = random() * 6.283;
		vector o = self.origin + [cos(a) * 330, sin(a) * 330, 0];
		Mark(MARK_STORM, o, 60, 0.5);
		te_lightning2(self, o + '0 0 400', o);
		sound(self, CHAN_AUTO, "weapons/lstart.wav", 0.7, 0.4);
	}
	for (e = find(world, classname, "standrune"); e; e = find(e, classname, "standrune"))
	{
		vector d = self.origin + '0 0 40' - e.origin;
		particle(e.origin + d * random(), d * 0.05, 234, 8);
		if (f == 38)
			te_lightning2(e, e.origin, self.origin + '0 0 40');
	}
	if (f == 24)
		sound(self, CHAN_BODY, "qdc/horn.ogg", 1, ATTN_NONE);
	if (f < 44)
		return;
	te_explosion(self.origin + '0 0 30');
	Team_Shake(self.origin, 2000, 1);
	sound(self, CHAN_VOICE, "qdc/whorl.ogg", 1, ATTN_NONE);
	lightstyle(1, "mmnmmommommnonmmonqnmmo");
	dread_want = 0.6;
	Gate_Open(self.origin);
	Team_Print("Somewhere, something that has been asked\nthe same thing for a very long time\n\nturns round");
	remove(self);
}

void Stand_Think()
{
	entity p, e;
	self.nextthink = time + 0.1;
	if (self.trap_state)
		return;
	float bit = (self.count == 0) ? DEED_SETW : ((self.count == 1) ? DEED_SETC1 : DEED_SETC2);
	if (deeds & bit)
	{
		Stand_Light(self);
		return;
	}
	p = Player_Near(self.origin, 84);
	if (!p || !p.qdc_class)
	{
		self.m_f = 0;
		return;
	}
	if (!(deeds & Wcc_Bit(self.count)))
	{
		if (time > self.pain_finished)
			centerprint(p, "A stand of black stone, and nothing on it.\nThe hollow in the top is cut to fit\nsomething very exactly");
		self.pain_finished = time + 8;
		return;
	}
	self.m_f += 1;
	if (self.m_f == 1)
		sound(self, CHAN_VOICE, "qdc/beam.ogg", 0.7, 0.6);
	particle(p.origin + (self.origin + '0 0 60' - p.origin) * random(), '0 0 1', 234, 6);
	if (self.m_f < 9)
		return;
	Deeds_Set(deeds | bit);
	Stand_Light(self);
	Save_Soon();
	sound(self, CHAN_AUTO, "qdc/bell.ogg", 1, ATTN_NONE);
	Team_Shake(self.origin, 1200, 0.6);
	te_teleport(self.origin + '0 0 60');
	if (Wcc_Set() < 3)
	{
		Team_Print((Wcc_Set() == 1) ? "It goes in as if it had only been out a minute\n\nEvery bird in the wood stops" : "Two of them\n\nThe trees have all turned to face this way.\nYou would swear that they hadn't, before");
		return;
	}
	e = find(world, classname, "askspot");
	e.think = Ask_Think;
	e.nextthink = time + 0.8;
}

// Map entity. count: which of the three goes on it.
void qdc_stand()
{
	self.classname = "stand";
	setmodel(self, "progs/qdc_stand.mdl");
	self.solid = SOLID_BBOX;
	setsize(self, '-20 -20 0', '20 20 60');
	setorigin(self, self.origin);
	self.angles_y = 270;
	self.think = Stand_Think;
	self.nextthink = time + 0.6;
}

void Askspot_Start()
{
	if (Wcc_Set() == 3)
		Gate_Open(self.origin);
}

// Map entity: the middle of the three stands.
void qdc_askspot()
{
	precache_sound("weapons/lstart.wav");
	self.classname = "askspot";
	self.solid = SOLID_NOT;
	self.think = Askspot_Start;
	self.nextthink = time + 1.5;
}

// With all three in the bag and none of them where it belongs, they pull.
float wcc_pull, wcc_drawn;
void Wcc_Frame()
{
	entity s, p;
	if (!wcc_drawn && time > 3)
	{
		wcc_drawn = TRUE;
		if (level_num)
			Scrawl_Rooms();
		else if (place_num == PLACE_WOODS || place_num == PLACE_FELL || place_num == PLACE_RIME || place_num == PLACE_ASH || place_num == PLACE_FAR || place_num == PLACE_CLINTS)
			Scrawl_Wild();
	}
	if (time < wcc_pull)
		return;
	wcc_pull = time + 0.25;
	if (Wcc_Held() < 3 || Wcc_Set() == 3)
		return;
	s = find(world, classname, "askspot");
	if (!s)
		return;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class && p.health > 0 && FlatDist(p.origin, s.origin) > 200)
			particle(p.origin + FlatDir(p.origin, s.origin) * (30 + random() * 90) + randomvec() * 8, FlatDir(p.origin, s.origin) * 9, 234, 5);
}

// ---------------------------------------------------------------------------
// What people have heard. It doesn't add up, and it isn't meant to.
// ---------------------------------------------------------------------------
string Wcc_Rumour(float k, float n)
{
	if (deeds & DEED_ANSWER)
		switch (n % 6)
		{
		case 0: return "Something stopped last night. I don't know what. I'd never noticed it was going.";
		case 1: return "They say those three letters saved the realm. Nobody I've asked can tell me from what. It makes it hard to thank anyone.";
		case 2: return "The marks have gone off the barn. All but one. The one that's left looks newer.";
		}
	else if (Wcc_Held() == 3)
		switch (n % 6)
		{
		case 0: return "What's that in your bag? No, don't show me. Just carry it somewhere else.";
		case 1: return "You've got all three. I can tell by the dog. He won't look at you and he won't look away.";
		case 2: return "Granddad said they had to be put back. He never said where back was. He'd look at the trees when he said it.";
		}
	switch (n % 12)
	{
	case 0: return "There's three runes nobody carved. Put them together and a door opens. Nobody in the story is ever pleased about the door.";
	case 1: return "W, C, C. It was scratched on the back of the mill this morning. I fetched my wife to see and it was only a wall.";
	case 2: return "They'll save the realm, them three letters. That's what everyone says. You ask what they stand for and everyone's got a goose to see to.";
	case 3: return "I saw three letters laid out in sticks, where the path gives up. Wind doesn't spell. I told it so.";
	case 4: return "Something very old was asked a question, once. Collect three runes and you get to hear the answer. That's how my mother told it. She thought it was a nice story.";
	case 5: return "A big thing dies and there's a black stone in it, with a letter on. So they say. Who looks inside, though? Who's the first to look inside?";
	case 6: return "Watch, Candle, Crown. That's what W C C is. Or it's Water, Cold, Cold. My uncle had it as somebody's initials.";
	case 7: return "Don't follow the scratches down to the end of a passage. There's never anything there. That's what's wrong with them.";
	case 8: return "Priest says the runes are holy. Smith says they're iron. The fellow who'd held one said it was heavier on one side, and then he said it again, and he's still saying it.";
	case 9: return "It's a horror, on the other side of it. Older than the hills. And you're supposed to go and fetch it on purpose. For the realm.";
	case 10: return "My lad's started writing three letters on his slate. He can't read. I've taken the slate away and he does it with his porridge.";
	}
	return "The dragons and the great beasts are guarding them. Or they swallowed them. Or they were just ordinary beasts, before.";
}

// ---------------------------------------------------------------------------
// What answers. It stands in the floor at the north end and never moves. While
// its eyes are shut next to nothing gets through to it. The three stones wake
// if somebody stands by them, and once all three burn it has to look.
// ---------------------------------------------------------------------------
#define AN_HEALTH 4400
#define AN_COME 0
#define AN_IDLE 1
#define AN_ARMS 2
#define AN_GAZE 3
#define AN_WRITE 4
#define AN_CALL 5
#define AN_OPEN 6
#define AN_DIE 7
#define AN_LOOK ((party_size < 2) ? 23 : 16)           // seconds that its eyes stay open
#define AN_BURN 26           // and that a stone stays lit

.float an_last;              // what it did last
.float an_call;
.float an_side;
.float an_from;
.float an_asked;
void ALair_Think();

void Askstone_Set(entity s, float on)
{
	s.trap_state = on;
	s.effects = on ? EF_DIMLIGHT : 0;
	s.alpha = on ? 1 : 0.3;
}

float Askstones_Lit()
{
	entity s;
	float n = 0;
	for (s = find(world, classname, "askstone"); s; s = find(s, classname, "askstone"))
		if (s.trap_state)
			n++;
	return n;
}

void Askstones_Out()
{
	entity s;
	for (s = find(world, classname, "askstone"); s; s = find(s, classname, "askstone"))
	{
		Askstone_Set(s, FALSE);
		s.m_f = 0;
	}
}

void Askstone_Think()
{
	entity p;
	self.nextthink = time + 0.1;
	if (!boss || boss.classname != "enemy" || boss.bw_mode == AN_COME || boss.bw_mode == AN_DIE)
	{
		if (!boss && self.trap_state)
			Askstone_Set(self, FALSE);
		return;
	}
	if (boss.bw_mode == AN_OPEN)
		return;
	if (self.trap_state)
	{
		if (random() < 0.6)
			particle(self.origin + randomvec() * 30, '0 0 3', 234, 5);
		if (time > self.pw_until)
		{
			Askstone_Set(self, FALSE);
			sound(self, CHAN_VOICE, "qdc/hiss.ogg", 0.6, 0.4);
		}
		return;
	}
	p = Player_Near(self.origin - '0 60 30', 118);
	if (!p || !p.qdc_class)
	{
		self.m_f = max(0, self.m_f - 1);
		// The place to stand, for whoever hasn't worked it out
		if (time > self.pain_finished)
		{
			self.pain_finished = time + 2.4;
			Mark(MARK_GOOD, self.qdc_pos, 74, 2.4);
		}
		return;
	}
	self.m_f += 1;
	self.alpha = 0.3 + self.m_f * 0.06;
	particle(p.origin + (self.origin - p.origin) * random(), '0 0 1', 234, 5);
	if (self.m_f < 11)
		return;
	Askstone_Set(self, TRUE);
	self.pw_until = time + ((party_size < 2) ? 50 : AN_BURN);     // (alone, it is a long way round)
	sound(self, CHAN_VOICE, "qdc/bell.ogg", 1, 0.2);
	particle(self.origin, '0 0 5', 234, 120);
}

// Map entity: the face of one of the great stones. count: its letter, 0 = W.
void qdc_askstone()
{
	self.classname = "askstone";
	setmodel(self, self.count ? "progs/qdc_letterc.mdl" : "progs/qdc_letterw.mdl");
	self.solid = SOLID_NOT;
	self.angles_y = 270;
	self.scale = 3.1;
	self.pvsflags = PVSF_IGNOREPVS;
	self.qdc_pos = [self.origin_x, self.origin_y - 62, 1];
	setorigin(self, self.origin);
	Askstone_Set(self, FALSE);
	self.think = Askstone_Think;
	self.nextthink = time + 1;
}

// One of its arms comes up through the floor, thinks, and comes down.
void Arm_Think()
{
	entity p, b = self.owner;
	self.m_f += 1;
	self.nextthink = time + 0.1;
	float f = self.m_f;
	if (f <= 7)
		self.frame = f;
	else if (f <= 12)
		self.frame = 8 + (f - 8) % 6;
	else if (f <= 15)
		self.frame = 14 + (f - 12);
	else if (f <= 21)
		self.frame = 17;
	else
		self.frame = 18 + min(7, f - 22);
	if (f == 14)
	{
		entity oself = self;
		vector o = self.qdc_pos;
		sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, 0.4);
		particle(o + '0 0 8', '0 0 5', 100, 90);
		Team_Shake(o, 420, 0.4);
		self = (b && b.health > 0) ? b : self;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && p.takedamage && FlatDist(p.origin, o) < 100)
				BW_Hit(p, 30, 320);
		self = oself;
	}
	if (f > 30)
		remove(self);
}

void Arm_Raise(vector to, float delay)
{
	entity e = spawn();
	float a = random() * 6.283;
	vector o = to + [cos(a) * 168, sin(a) * 168, 0];
	e.classname = "askarm";
	e.owner = self;
	e.solid = SOLID_NOT;
	setmodel(e, "progs/qdc_answerarm.mdl");
	e.pvsflags = PVSF_IGNOREPVS;
	setorigin(e, [o_x, o_y, 0]);
	e.angles = [0, vectoyaw(to - o), 0];
	e.qdc_pos = [to_x, to_y, 1];
	e.think = Arm_Think;
	e.nextthink = time + delay;
	Mark(MARK_FIRE, e.qdc_pos, 100, 1.4 + delay);
}

float AN_Arms(float each, float ahead)
{
	entity p;
	float i, n = 0;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0 || FlatDist(p.origin, self.bw_lair.origin) > self.bw_lair.height + 80)
			continue;
		for (i = 0; i < each; i++)
			Arm_Raise(p.origin + p.velocity * ahead * (i % 2) + (i ? [crandom() * 210, crandom() * 210, 0] : '0 0 0'), i * 0.28);
		n++;
	}
	return n;
}

// It writes on the floor. Each stroke goes off in the order that it was written.
float AN_Stroke(vector o, vector a, vector b, float t)
{
	float i, n = max(1, ceil(vlen(b - a) / 104));
	vector at;
	for (i = 0; i < n; i++)
	{
		at = o + a + (b - a) * (i / n);
		if (FlatDist(at, self.bw_lair.origin) < self.bw_lair.height)
			Bolt_Later(self, at + '0 0 10', 20, 62, t);
		t += 0.075;
	}
	return t;
}

void AN_Letter(float n, vector o, float k)
{
	float t = 1.05;
	if (!n)
	{
		t = AN_Stroke(o, [-0.55, 0.5, 0] * k, [-0.27, -0.5, 0] * k, t);
		t = AN_Stroke(o, [-0.27, -0.5, 0] * k, [0, 0.2, 0] * k, t);
		t = AN_Stroke(o, [0, 0.2, 0] * k, [0.27, -0.5, 0] * k, t);
		AN_Stroke(o, [0.27, -0.5, 0] * k, [0.55, 0.5, 0] * k, t);
		return;
	}
	float i, a, b;
	for (i = 0; i < 6; i++)
	{
		a = 0.8 + i * 0.78;
		b = a + 0.78;
		t = AN_Stroke(o, [cos(a), sin(a), 0] * k * 0.5, [cos(b), sin(b), 0] * k * 0.5, t);
	}
}

void AN_Call()
{
	float i, n = 0;
	entity e;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e != self && e.health > 0)
			n++;
	for (i = 0; i < 2 + party_size && n < 7; i++)
	{
		float a = 3.5 + random() * 2.4;
		vector o = self.bw_lair.origin + [cos(a) * 640, sin(a) * 640, 10];
		tracebox(o, VEC_HULL_MIN, '16 16 40', o - '0 0 60', MOVE_NORMAL, self);
		if (trace_startsolid || trace_fraction == 1 || Spot_Occupied(trace_endpos))
			continue;
		e = Mon_Create((random() < 0.4) ? MON_HAND : ((random() < 0.5) ? MON_SPAWN : MON_ZOMBIE), trace_endpos + '0 0 2', 0, TRUE);
		Mon_Lesser(e);
		e.enemy = e.goalentity = self.enemy;
		n++;
	}
}

void AN_Choose()
{
	float r = random(), ph = BW_Phase(), m;
	if (time > self.an_call)
		m = AN_CALL;
	else
		m = (r < 0.4) ? AN_ARMS : ((r < 0.72) ? AN_GAZE : AN_WRITE);
	if (m == self.an_last)
		m = (m == AN_ARMS) ? AN_WRITE : AN_ARMS;
	if (m == AN_CALL)
		self.an_call = time + 30 - ph * 4;
	self.an_last = m;
	BW_Set(m, 0);
}

void AN_Home()
{
	entity p, l = self.bw_lair, e, nx;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = 0;
	l.health = min(1, self.health / self.max_health + 0.4);
	l.think = ALair_Think;
	l.nextthink = time + 6;
	for (e = find(world, classname, "askarm"); e; e = nx)
	{
		nx = find(e, classname, "askarm");
		remove(e);
	}
	Askstones_Out();
	boss = world;
	remove(self);
}

// Where its three eyes are
vector AN_Eye(float n)
{
	return self.origin + ((n == 0) ? '-50 -38 215' : ((n == 1) ? '52 -38 205' : '-2 -42 267'));
}

void AN_Think()
{
	entity p, t = self.enemy;
	float f, ph = BW_Phase(), i, d;
	vector c = self.bw_lair.origin, o, q;
	self.nextthink = time + 0.1;
	self.hitstop_until = 0;
	self.velocity = '0 0 0';
	Flash_Update(self);
	self.m_f += 1;
	f = self.m_f;
	if (self.bw_mode == AN_DIE)
	{
		self.frame = 52 + min(23, floor(f / 2.6));
		if (f % 7 == 0)
		{
			Team_Shake(self.origin, 2000, 0.6);
			q = AN_Eye(floor(random() * 2.99));
			particle(q - [0, 0, f], '0 0 -3', 234, 90);
			te_lightning2(self, q - [0, 0, f], c + [crandom() * 700, crandom() * 500, 0]);
		}
		if (f == 66)
		{
			self.alpha = -1;
			Boss_Gone_Hall(self.bw_lair);
			Team_Print((deeds & DEED_ANSWER) ? "It has been answered\n\nagain. It does not seem to mind.\nIt seems to be getting quicker at it" : "The eyes go out, one letter at a time\n\nYou had thought that it was angry with you.\nIt wasn't looking at you. It was looking behind you,\nat whoever comes next, and it was afraid");
			Deeds_Set(deeds | DEED_ANSWER);
			Save_Soon();
			dread_want = 0.1;
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				stuffcmd(p, "play qdc/whistle.ogg\n");
			self.think = SUB_Remove;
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
	if (!t || t.health <= 0 || t.classname != "player" || random() < 0.02)
	{
		t = world;
		d = 99999;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && FlatDist(p.origin, c) < self.bw_lair.height + 120 && vlen(p.origin - self.origin) * (0.5 + random()) < d)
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
		self.frame = floor(time * 8) % 16;
		if (time > self.kp_last + 4)
			AN_Home();
		return;
	}
	self.kp_last = 0;
	// Shut, it is mostly somewhere else
	if (self.bw_mode != AN_OPEN)
	{
		self.ward = 85;
		self.ward_until = time + 0.4;
		self.fx_burn_until = min(self.fx_burn_until, time + 0.3);
		self.fx_pois_until = min(self.fx_pois_until, time + 0.3);
		if (self.bw_mode != AN_COME && Askstones_Lit() == 3)
		{
			self.ward_until = 0;
			self.an_asked += 1;
			BW_Set(AN_OPEN, 0);
			sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 1, ATTN_NONE);
			sound(self, CHAN_BODY, "qdc/bell.ogg", 1, ATTN_NONE);
			Team_Shake(self.origin, 2000, 0.9);
			for (p = find(world, classname, "askstone"); p; p = find(p, classname, "askstone"))
				te_lightning2(p, p.origin, AN_Eye(p.count));
			if (self.an_asked == 1)
				Team_Print("It has to look\n\nNow");
			return;
		}
	}
	switch (self.bw_mode)
	{
	case AN_COME:
		self.frame = f % 16;
		setorigin(self, [self.origin_x, self.origin_y, self.bw_lair.origin_z - 260 + 260 * min(1, f / 26)]);
		if (f % 4 == 0)
		{
			Team_Shake(self.origin, 2000, 0.5);
			particle(self.origin + [crandom() * 110, crandom() * 110, 0], '0 0 6', 6, 60);
		}
		if (f == 6)
			sound(self, CHAN_VOICE, "qdc/deep.ogg", 1, ATTN_NONE);
		if (f < 34)
			return;
		self.takedamage = DAMAGE_AIM;
		self.solid = SOLID_BBOX;
		self.clickable = TRUE;
		setorigin(self, self.origin);
		self.bw_next = time + 1.5;
		BW_Set(AN_IDLE, 0);
		return;

	case AN_IDLE:
		self.frame = floor(time * 9) % 16;
		if (time > self.bw_next)
			AN_Choose();
		return;

	case AN_ARMS:
		self.frame = 32 + f % 12;
		if (f == 2)
		{
			sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 0.7, 0.2);
			AN_Arms(1 + (ph >= 2), 0.7);
		}
		if (f == 14 && ph >= 2)
			AN_Arms(1, 0.8);
		if (f == 26 && ph >= 3)
			AN_Arms(2, 0.8);
		if (f >= 16 + ph * 8)
		{
			self.bw_next = time + 1.4 - ph * 0.3;
			BW_Set(AN_IDLE, 0);
		}
		return;

	case AN_WRITE:
		self.frame = 32 + f % 12;
		if (f == 1)
			sound(self, CHAN_VOICE, strcat("qdc/whisper", ftos(1 + floor(random() * 3.99)), ".ogg"), 1, ATTN_NONE);
		// (one letter at a time; the last part of the fight, the whole word)
		if (f == 3 || (f == 15 && ph >= 2) || (f == 27 && ph >= 3))
		{
			i = (f == 3) ? ((ph >= 3) ? 0 : (random() > 0.4)) : 1;
			AN_Letter(i, (f == 15 && party_size < 2) ? t.origin + t.velocity * 0.8 : t.origin, 520 + ph * 40);
		}
		if (f >= 16 + ph * 11)
		{
			self.bw_next = time + 1.2 - ph * 0.25;
			BW_Set(AN_IDLE, 0);
		}
		return;

	case AN_GAZE:
		// One eye opens a crack, and what it looks at burns. The stones keep it off
		self.frame = 32 + f % 12;
		if (f == 1)
		{
			sound(self, CHAN_VOICE, "qdc/beam.ogg", 1, ATTN_NONE);
			d = vectoyaw(t.origin - self.origin);
			self.an_side = (random() < 0.5) ? 1 : -1;
			self.an_from = d - 62 * self.an_side;
		}
		o = AN_Eye(2);
		for (i = 0; i < 1 + (ph >= 3); i++)
		{
			d = self.an_from + bound(0, f - 11, 200) * (3.5 + ph * 0.45) * self.an_side;
			if (i)
				d += 48 * self.an_side;
			makevectors([0, d, 0]);
			q = [o_x, o_y, c_z + 10];
			traceline(q + v_forward * 60, q + v_forward * 1500, MOVE_NOMONSTERS, self);
			vector hit = trace_endpos;
			if (f <= 11)
			{
				for (d = 0; d < 7; d++)
					particle(q + (hit - q) * random(), '0 0 1', 234, 3);
				continue;
			}
			te_lightning2(i ? world : self, o, hit);
			particle(q + (hit - q) * random(), '0 0 4', 234, 20);
			particle(q + (hit - q) * random(), '0 0 4', 234, 20);
			Beam_Hurt(q, hit, 40, 15, RES_STORM);
		}
		if (f >= 46)
		{
			self.bw_next = time + 1.3 - ph * 0.25;
			BW_Set(AN_IDLE, 0);
		}
		return;

	case AN_CALL:
		self.frame = 32 + f % 12;
		if (f == 3)
			sound(self, CHAN_VOICE, "qdc/horn.ogg", 1, ATTN_NONE);
		if (f == 12)
			AN_Call();
		if (f >= 18)
		{
			self.bw_next = time + 1;
			BW_Set(AN_IDLE, 0);
		}
		return;

	case AN_OPEN:
		// It sees you. That is a thing that it doesn't enjoy
		self.ward = -40;            // and it feels it
		self.ward_until = time + 0.4;
		self.frame = (f <= 7) ? 44 + f : ((f > AN_LOOK * 10 - 7) ? 44 + max(0, AN_LOOK * 10 - f) : 16 + f % 16);
		if (f % 26 == 14)
			AN_Arms(1, 0.6);
		if (random() < 0.5)
			particle(AN_Eye(floor(random() * 2.99)), '0 -4 -2', 234, 12);
		if (f >= AN_LOOK * 10)
		{
			Askstones_Out();
			sound(self, CHAN_VOICE, "qdc/whorl.ogg", 0.8, 0);
			self.bw_next = time + 0.6;
			BW_Set(AN_IDLE, 0);
		}
		return;
	}
}

void AN_Pain(entity attacker, float damage)
{
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 3;
	if (self.bw_mode == AN_OPEN)
	{
		sound(self, CHAN_BODY, "qdc/roarhurt.ogg", 0.7, 0.3);
		return;
	}
	sound(self, CHAN_BODY, "qdc/tread.ogg", 0.6, 0.6);
	if (attacker.classname == "player" && !self.an_asked && random() < 0.4)
		centerprint(attacker, "It hardly notices. Its eyes are shut.\n\nThe stones have letters on them");
}

void AN_Die(entity attacker, float overkill, float heavy)
{
	entity e, nx;
	vector o = self.origin + '0 -190 0';
	self.bw_mode = AN_DIE;
	self.m_f = 0;
	self.nextthink = time + 0.1;
	self.solid = SOLID_NOT;
	self.takedamage = DAMAGE_NO;
	self.clickable = FALSE;
	for (e = find(world, classname, "askarm"); e; e = nx)
	{
		nx = find(e, classname, "askarm");
		remove(e);
	}
	Askstones_Out();
	sound(self, CHAN_VOICE, "qdc/deep.ogg", 1, ATTN_NONE);
	sound(self, CHAN_BODY, "qdc/roar.ogg", 1, ATTN_NONE);
	Lair_Spoils(attacker, o, 10, !(deeds & DEED_ANSWER));
	Boss_SetPiece(o + '0 -50 16', SET_PARTY + floor(random() * 2.99), !(deeds & DEED_ANSWER));
	if (!(deeds & DEED_ANSWER))
		Set_Drop(o + '-30 -50 16', SET_ACCOUNT);
	Graft_Boss(o + '-60 -40 16', "What Answers");
}

void ALair_Think()
{
	self.nextthink = time + 0.2;
	entity p = Player_Near(self.origin, self.height - 160), e;
	if (!p || !p.qdc_class || boss)
		return;
	e = spawn();
	boss = e;
	e.classname = "enemy";
	e.netname = "What Answers";
	e.bw_lair = self;
	e.qdc_mon = MON_SHAMBLER;
	setmodel(e, "progs/qdc_answer.mdl");
	setsize(e, '-76 -78 -24', '76 60 200');
	Gore_Set(e, "horror", BLOOD_RED);
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NONE;
	e.flags = FL_MONSTER;
	e.pvsflags = PVSF_IGNOREPVS;
	e.takedamage = DAMAGE_NO;
	e.health = AN_HEALTH * BOSS_TOUGH * autocvar_qdc_enemy_health * Threat_Health(Threat()) / Threat_Health(1);
	Boss_ReadyFor(e, 0.5);
	e.max_health = e.health;
	if (self.health)
		e.health = e.max_health * self.health;
	e.m_heavybody = 0.001;
	e.xp_base = 900;
	e.enemy = e.goalentity = p;
	e.th_pain = AN_Pain;
	e.th_die = AN_Die;
	e.colormod = e.qdc_tint = '1 1 1';
	e.scale = 1.25;
	e.angles = '0 270 0';
	e.an_call = time + 24;
	setorigin(e, self.origin + [0, self.height * 0.6, -260]);
	entity oself = self;
	self = e;
	BW_Set(AN_COME, 0);
	self.think = AN_Think;
	self.nextthink = time + 0.1;
	Boss_Tell();
	self = oself;
	dread_want = 0.7;
	Team_Print("WHAT ANSWERS\n\nIts eyes are shut. It would like them to stay shut");
	self.think = SUB_Null;
	self.nextthink = 0;
}

// Map entity. height: how far the floor goes.
void qdc_answerlair()
{
	precache_model("progs/qdc_answer.mdl");
	precache_model("progs/qdc_answerarm.mdl");
	self.classname = "answerlair";
	self.solid = SOLID_NOT;
	dread = dread_want = 0.25;
	self.think = ALair_Think;
	self.nextthink = time + 2;
}
