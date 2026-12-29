// homes.qc
// The houses in Hallowmere you can walk into (tools/homes.py draws them), who lives in
// them, and their pots. Every house has pots. Nobody has ever asked why they get broken,
// or why they are whole again the next time you come.
//
// The houses in the other towns (numbered from 100) belong to whoever is standing in them.
// In every town four of the pots, in four houses, have a quarter of a heart in them.

#define HOMES 9
#define HOME_INN 0
#define HOME_MISER 1
#define HOME_HERMIT 2
#define HOME_MOTHER 3
#define HOME_BAKER 4
#define HOME_POTTER 5
#define HOME_SOLDIER 6
#define HOME_NOBODY 7
#define HOME_WIDOW 8

.float home;                  // whose pot it is
.float amount;                // gold that is always in it
.vector qdc_in1, qdc_in2;     // what is under a roof: two corners
.float hm_broken, hm_said, hm_gave;
float hm_quarters;

float Home_Kind(float k) { return k >= FOLK_HOME && k < FOLK_HOME + HOMES; }

string Home_Name(float k)
{
	switch (k - FOLK_HOME)
	{
	case HOME_INN: return "Tansy, Who Keeps the Inn";
	case HOME_MISER: return "Old Garrick";
	case HOME_HERMIT: return "An Old Man";
	case HOME_MOTHER: return "Goodwife Ansel";
	case HOME_BAKER: return "Corm the Baker";
	case HOME_POTTER: return "Crocker the Potter";
	case HOME_SOLDIER: return "Sergeant Hale, Retired";
	}
	return "Long Marget";
}

// Which of the portraits they borrow
float Home_Face(float k)
{
	switch (k - FOLK_HOME)
	{
	case HOME_HERMIT: return FOLK_MONK;
	case HOME_MISER: case HOME_BAKER: case HOME_POTTER: return FOLK_FARMER;
	case HOME_SOLDIER: return FOLK_GUARD;
	}
	return FOLK_MAID;
}

string Home_Line(float k, float n)
{
	n = n % 4;
	switch ((k - FOLK_HOME) * 10 + n)
	{
	case 0: return "Beds are tuppence. The one by the window is a penny, on account of the window.";
	case 1: return "Heroes sleep free. They never stay the whole night. They lie down, they get up, they're better.";
	case 2: return "I counted nine guests last night and made ten breakfasts. All ten were eaten.";
	case 3: return "You just walked in. Everybody just walks in. I've stopped being surprised.";

	case 10: return "There's nothing in those pots.";
	case 11: return "I said there's nothing in them. Why are you looking at them?";
	case 12: return "Those crates are empty too. I weigh them every night, to be sure.";
	case 13: return "I'm a poor man. Ask anyone. Don't ask anyone.";

	case 20: return "It's dangerous to go alone.";
	case 21: return "I had a sword to give away, once. Somebody took it. Small fellow. Never said a word.";
	case 22: return "I've stood between these fires for thirty years. I don't know who lights them.";
	case 23: return "There are secrets where the walls look tired. That's all I was told to say.";

	case 30: return "Wipe your boots. Actually, what is that? Don't wipe them. Go and stand outside.";
	case 31: return "Mind the blue one. It was my mother's.";
	case 32: return "The children are hiding. It's a game. They've been very good at it since Tuesday.";
	case 33: return "You can look. You can look with your hands at your sides.";

	case 40: return "Three pennies a loaf. It was three pennies before the sky fell in, too.";
	case 41: return "I hear it's my fault bread went up. It's the flour. It hums.";
	case 42: return "Don't touch that one. It hasn't stopped rising.";
	case 43: return "Up at three to light the oven. Something's usually lit it.";

	case 50: return "Take your time. I only make them.";
	case 51: return "You'd think there'd be no money in pots. You'd be amazed how many this town gets through.";
	case 52: return "I put a little something in some of them. Coins, mostly. It seemed to be expected.";
	case 53: return "My father was a potter. Killed by a man rolling about in the front room.";

	case 60: return "Thirty years on the wall, and the thing that got me was the stairs.";
	case 61: return "Aim for the legs. If it hasn't got legs, aim for whatever it's using.";
	case 62: return "They gave me a pension. It's in one of these pots. I've forgotten which.";
	case 63: return "You hold that like somebody who's never had to clean it.";

	case 80: return "If you see my husband, he's gone to see to the lamp. He's always seeing to that lamp.";
	case 81: return "He comes home at two in the morning smelling of lamp.";
	case 82: return "It must be a very big lamp.";
	}
	return "He says it's down past the stalls. I've half a mind to go and see it myself.";
}

// Somebody has broken something of theirs. n: how many that makes.
string Home_Moan(float k, float n)
{
	k -= FOLK_HOME;
	if (k == HOME_POTTER)
	{
		switch (n % 6)
		{
		case 1: return "There it is. I knew you had the look.";
		case 2: return "Lovely follow-through.";
		case 3: return "That one took me four days.";
		case 4: return "That one was a lid short anyway.";
		case 5: return "I do seconds, if you'd like to practise.";
		}
		return "Do you feel any better?";
	}
	if (n == 1)
	{
		switch (k)
		{
		case HOME_INN: return "That's going on your bill. You haven't got a bill. I'm starting one.";
		case HOME_MISER: return "My nothing! My beautiful nothing!";
		case HOME_HERMIT: return "I take it back. It's dangerous to be indoors with you.";
		case HOME_MOTHER: return "We have a DOOR. We have a door and people KNOCK on it.";
		case HOME_BAKER: return "That was tomorrow's dough!";
		case HOME_SOLDIER: return "Contact! Contact in the kitchen!";
		case HOME_WIDOW: return "That was his mother's. Do the other one.";
		}
	}
	if (k == HOME_WIDOW && n < 6)
		return (n & 1) ? "Good arm. Again." : "And that one. He loved that one.";
	switch (floor(random() * 9))
	{
	case 0: return "Why is it ALWAYS the pots?";
	case 1: return "What did you think would be in there?";
	case 2: return "We eat out of those!";
	case 3: return "The monsters are OUTSIDE.";
	case 4: return "I'm telling the Elder. I'm telling the Elder about all of this.";
	case 5: return "You could have just looked in the top.";
	case 6: return "Oh, a hero. That explains it.";
	case 7: return "The last one did this too. Little green hat.";
	}
	return "Were you raised in a dungeon?";
}

// The same in the other towns, where they are ordinary people
string Home_Grumble(float k)
{
	if (place_num == PLACE_MARROW && k == FOLK_BURNER)
		switch (floor(random() * 4))
		{
		case 0: return "Don't mind me. I only lived here.";
		case 1: return "I've burnt better than that.";
		case 2: return "That was the good one. It had the other one in it.";
		default: return "Forty years I've sat in front of that house so nobody'd do that.";
		}
	if (random() < 0.6)
		switch (place_num)
		{
		case PLACE_MARROW:
			switch (floor(random() * 4))
			{
			case 0: return "We count those, you know. Now I shall have to say.";
			case 1: return "There was an eel in that.";
			case 2: return "It comes in the night for one of us, and you come in the day for the pots.";
			default: return "Put it on the list. Under the children.";
			}
		case PLACE_ASH:
			switch (floor(random() * 4))
			{
			case 0: return "That came through the FIRE. That came through the fire without a crack in it.";
			case 1: return "I hid in here from the dragon. I should have stayed out there with it.";
			case 2: return "That was the last whole thing in Emberley.";
			default: return "At least it burns things down. At least there's a reason.";
			}
		case PLACE_RIME:
			switch (floor(random() * 4))
			{
			case 0: return "In Skarhold we drink first. THEN we break things.";
			case 1: return "My grandmother was in that.";
			case 2: return "A mighty foe! Shall Yrsa sing of it?";
			default: return "It took four of us to carry that up here.";
			}
		case PLACE_CLINTS:
			switch (floor(random() * 4))
			{
			case 0: return "...";
			case 1: return "(He writes it down, and underlines it.)";
			case 2: return "Forty years of quiet, and then you.";
			default: return "It answered. Did you hear? You broke that, and down there something BROKE.";
			}
		}
	return Home_Moan(FOLK_HOME + HOMES, 2);
}

// Whoever is in there with it
entity Home_Witness(vector o)
{
	entity e, best = world;
	float d = 420;
	for (e = find(world, classname, "townsfolk"); e; e = find(e, classname, "townsfolk"))
		if (FlatDist(e.origin, o) < d)
		{
			traceline(e.origin + '0 0 16', o + '0 0 30', MOVE_NOMONSTERS, e);
			if (trace_fraction < 1 && FlatDist(e.origin, o) > 160)
				continue;
			best = e;
			d = FlatDist(e.origin, o);
		}
	return best;
}

entity Home_Of(float n)
{
	entity e;
	for (e = find(world, classname, "townsfolk"); e; e = find(e, classname, "townsfolk"))
		if (e.qdc_kind == FOLK_HOME + n)
			return e;
	return world;
}

// ---------------------------------------------------------------------------
// Pots
// ---------------------------------------------------------------------------
void Pot_Quarter(vector o)
{
	entity p, h = spawn();
	setmodel(h, "progs/qdc_heart.mdl");
	h.scale = 0.5;
	h.solid = SOLID_NOT;
	h.movetype = MOVETYPE_NOCLIP;
	h.velocity = '0 0 22';
	h.abslight = 0.6;
	h.drawflags = 6;
	setorigin(h, o + '0 0 14');
	h.think = SUB_Remove;
	h.nextthink = time + 2;
	hm_quarters += 1;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		sound(p, CHAN_ITEM, "misc/secret.wav", 1, ATTN_NORM);
	if (hm_quarters < 4)
	{
		Team_Print(strcat("A quarter of a heart!\n\nIt's still warm. ", (hm_quarters == 3) ? "One more makes one" : (hm_quarters == 2) ? "That's half of one" : "There must be three more somewhere"));
		return;
	}
	Team_Print("The last quarter!\n\nThat makes a whole heart. It isn't yours. It'll do");
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && !p.deadflag)
			p.health = max(p.health, p.max_health);
	Loot_Spawn(LOOT_POTION, o + '0 0 16', 1);
}

void Pot_Drop(vector o)
{
	// It doesn't take much to break them, and there are a lot of them, so it is small change
	float r = random();
	if (self.netname == "heart")
		Pot_Quarter(o);
	else if (self.amount)
		Loot_Spawn(LOOT_GOLD, o + '0 0 16', self.amount);
	else if (r < 0.3)
		Loot_Spawn(LOOT_GOLD, o + '0 0 16', 1 + floor(random() * 3));
	else if (r < 0.32)
		Loot_Spawn(LOOT_POTION, o + '0 0 16', 1);
}

void Pot_Die(entity attacker, float overkill, float heavy)
{
	vector o = self.origin, dir = FlatDir(attacker.origin, o);
	self.clickable = FALSE;
	self.takedamage = DAMAGE_NO;
	sound(self, CHAN_AUTO, "qdc/pot.ogg", 1, ATTN_NORM);
	Debris_Throw(o + '0 0 12', '22 22 24', 10, (self.qdc_tint_x < 0.9) ? '0.4 0.6 1.5' : '1.1 0.62 0.36', dir, 200);
	particle(o + '0 0 12', '0 0 1', 20, 30);
	Pot_Drop(o);
	setmodel(self, "");
	self.solid = SOLID_NOT;
	self.think = SUB_Remove;
	Think_In(0.3);

	entity who = (self.home < 100) ? Home_Of(self.home) : Home_Witness(o);
	if (!who)
		return;
	who.hm_broken += 1;
	if (time < who.hm_said)
		return;
	string s = Home_Kind(who.qdc_kind) ? Home_Moan(who.qdc_kind, who.hm_broken) : Home_Grumble(who.qdc_kind);
	if (self.home == HOME_MOTHER && self.netname == "heart")
		s = "The BLUE one. You looked right at me, and you did the BLUE one.";
	float secs = 2 + strlen(s) * 0.04;
	who.hm_said = who.fk_until = time + secs;
	who.enemy = attacker;
	Say_At(who, Folk_Name(who.qdc_kind), s, secs);
}

// The pots in a shut house are nobody's business, and there are dozens of them, each
// drawn again for every lamp that throws a shadow. So a player only hears about a pot
// once they are inside or nearly (from further off if they look through the hero's eyes,
// because then there are doors to see through).
#define POT_NEAR 64
#define POT_NEAR_EYES 320
.entity pot_roof;         // the house it stands in: world if it stands outside
.float pot_asked;

float Pot_Shown()
{
	if (!self.pot_asked)
	{
		self.pot_asked = TRUE;
		vector o = self.origin;
		for (entity e = find(world, classname, "openroof"); e; e = find(e, classname, "openroof"))
			if (o_x > e.qdc_in1_x && o_x < e.qdc_in2_x && o_y > e.qdc_in1_y && o_y < e.qdc_in2_y)
				self.pot_roof = e;
	}
	entity h = self.pot_roof;
	if (!h)
		return TRUE;
	vector p = other.origin;
	float dx = max(h.qdc_in1_x - p_x, p_x - h.qdc_in2_x, 0), dy = max(h.qdc_in1_y - p_y, p_y - h.qdc_in2_y, 0);
	return max(dx, dy) < (other.first_person ? POT_NEAR_EYES : POT_NEAR);
}

void qdc_pot()
{
	precache_model("progs/qdc_pot.mdl");
	precache_model("progs/qdc_heart.mdl");
	precache_sound("qdc/pot.ogg");
	setmodel(self, "progs/qdc_pot.mdl");
	self.classname = "breakable";
	self.qdc_kind = BRK_URN;
	self.scale = self.height ? self.height : 1;
	self.height = 0;
	setsize(self, '-11 -11 0', '11 11 26');
	setorigin(self, self.origin);
	self.solid = SOLID_BBOX;
	self.movetype = MOVETYPE_NONE;
	self.qdc_solidprop = TRUE;
	self.takedamage = DAMAGE_YES;
	self.clickable = TRUE;
	self.health = self.max_health = 4;
	if (!self.colormod)
		self.colormod = '1 1 1' * (0.8 + random() * 0.35);
	self.qdc_tint = self.colormod;
	self.th_die = Pot_Die;
	self.th_pain = Break_Pain;
	self.customizeentityforclient = Pot_Shown;
	self.think = Break_Think;
	Think_In(0.1 + random() * 0.1);
}

// ---------------------------------------------------------------------------
// The people
// ---------------------------------------------------------------------------
// The old man has something for whoever comes in. Once.
void Home_Gift(entity f)
{
	if (f.qdc_kind != FOLK_HOME + HOME_HERMIT || f.hm_gave)
		return;
	f.hm_gave = TRUE;
	f.fk_say = 1;
	Loot_Spawn(LOOT_POTION, f.origin + '0 -44 0', 1);
	sound(f, CHAN_ITEM, "misc/secret.wav", 1, ATTN_NORM);
}

void qdc_homefolk()
{
	string m = "progs/qdc_farmer.mdl";
	vector cloth = '1 1 1';
	float yaw = self.angles_y;
	switch (self.qdc_kind)
	{
	case HOME_INN: m = "progs/qdc_maid.mdl"; cloth = '1.2 1.05 0.6'; break;
	case HOME_MISER: cloth = '0.75 0.72 0.6'; break;
	case HOME_HERMIT: m = "progs/qdc_elder.mdl"; cloth = '1.3 0.6 0.5'; break;
	case HOME_MOTHER: m = "progs/qdc_maid.mdl"; cloth = '0.65 0.85 1.25'; break;
	case HOME_BAKER: cloth = '1.4 1.35 1.25'; break;
	case HOME_POTTER: cloth = '1.15 0.7 0.5'; break;
	case HOME_SOLDIER: m = "progs/qdc_guard.mdl"; cloth = '0.8 0.75 0.7'; break;
	case HOME_WIDOW: m = "progs/qdc_maid.mdl"; cloth = '0.85 0.7 1.1'; break;
	}
	self.qdc_kind += FOLK_HOME;
	self.height = 0;
	qdc_townsfolk();
	precache_model(m);
	setmodel(self, m);
	setsize(self, VEC_HULL_MIN, VEC_HULL_MAX);
	self.colormod = self.qdc_tint = cloth;
	self.angles = [0, yaw, 0];
	self.ideal_yaw = yaw;
	self.fk_say = 0;
}

// ---------------------------------------------------------------------------
// The roof, the floor above and the top of the front wall. Everybody's own game takes
// them off while they are inside (csqc/ents.qc), so they are nothing but a picture.
// ---------------------------------------------------------------------------
float Roof_Send(entity to, float flags)
{
	WriteByte(MSG_ENTITY, CSENT_ROOF);
	WriteShort(MSG_ENTITY, self.modelindex);
	WriteShort(MSG_ENTITY, self.qdc_in1_x);
	WriteShort(MSG_ENTITY, self.qdc_in1_y);
	WriteShort(MSG_ENTITY, self.qdc_in2_x);
	WriteShort(MSG_ENTITY, self.qdc_in2_y);
	return TRUE;
}

void qdc_openroof()
{
	setmodel(self, self.model);
	self.classname = "openroof";
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.SendEntity = Roof_Send;
	self.SendFlags = 1;
	self.pvsflags = PVSF_IGNOREPVS;
}

void qdc_tavernroof()
{
	self.qdc_in1 = [TAVERN_X1, TAVERN_Y1, 0];
	self.qdc_in2 = [TAVERN_X2, TAVERN_Y2, 0];
	qdc_openroof();
}

// ---------------------------------------------------------------------------
// Most people shut their doors. A click opens one, and another shuts it
// again. Only a shut door is in anybody's way, and it doesn't shut on anybody.
//   qdc_kind   whose     netname   what it is called
//   count      which side it hangs on: 1 = east, -1 = west
//   qdc_wide   how wide it is (60)
//   qdc_lock   it doesn't open: 1 = and there is a light on inside, 2 = and there isn't
// Its origin is its hinge (tools/homes.py).
// ---------------------------------------------------------------------------
#define DOOR_SWING 0.45
.float hd_from, hd_knocked;

float HouseDoor_Blocked(entity d)
{
	entity e;
	vector lo = d.absmin - '2 2 2', hi = d.absmax + '2 2 2';
	for (e = findradius((lo + hi) * 0.5, 100); e; e = e.chain)
		if (e != d && (e.solid == SOLID_SLIDEBOX || e.solid == SOLID_BBOX) && e.absmax_x > lo_x && e.absmin_x < hi_x && e.absmax_y > lo_y && e.absmin_y < hi_y)
			return TRUE;
	return FALSE;
}

void HouseDoor_Turn()
{
	float k = bound(0, (time - self.hd_from) / DOOR_SWING, 1);
	k = k * k * (3 - 2 * k);
	self.angles_y = self.count * 180 * (self.hd_open ? k : 1 - k);
	if (k < 1)
	{
		Think_In(0.03);
		return;
	}
	self.think = SUB_Null;
	if (self.hd_open)
		return;
	self.angles = '0 0 0';
	setorigin(self, self.origin);
	if (HouseDoor_Blocked(self))          // somebody has stepped in the way
	{
		self.hd_open = TRUE;
		self.hd_from = time;
		self.think = HouseDoor_Turn;
		Think_In(0.03);
		return;
	}
	self.solid = SOLID_BSP;
	setorigin(self, self.origin);
	sound(self, CHAN_VOICE, "doors/drclos4.wav", 0.6, ATTN_NORM);
}

// What they say the first time somebody opens it
string HouseDoor_First(float k)
{
	switch (k)
	{
	case HOME_MISER: return "That was shut. It was shut on purpose.";
	case HOME_HERMIT: return "Shut it! You're letting the quiet out.";
	case HOME_MOTHER: return "You used the door. I could weep.";
	case HOME_BAKER: return "Mind the draught! There's dough proving.";
	case HOME_SOLDIER: return "Knock next time. I nearly saluted.";
	}
	return "In or out, love. You'll let the damp in. More of it.";
}

// Some are locked, and that is all there is to it
float hd_word;
void HouseDoor_Locked(entity d, entity p)
{
	string s = "";
	if (time < d.hd_from + 1.2)
		return;
	d.hd_from = time;
	sound(d, CHAN_VOICE, "doors/medtry.wav", 0.7, ATTN_NORM);
	hd_word = (hd_word + 1 + floor(random() * 3)) % 10;
	if (d.qdc_lock == 2)
	{
		switch (hd_word % 6)
		{
		case 0: s = "Nobody home"; break;
		case 1: s = "Something moves the other side of it, and stops"; break;
		case 2: s = "There is a note: BACK SOON. It is very old"; break;
		case 3: s = "It is barred from the inside. There are no lights"; break;
		case 4: s = "There is a year of leaves against it"; break;
		default: s = "It has been nailed shut, and not by a carpenter"; break;
		}
		centerprint(p, strcat("Locked\n\n", s));
		return;
	}
	switch (hd_word)
	{
	case 0: s = "We're shut! We're a house. We're always shut."; break;
	case 1: s = "Nobody's in!"; break;
	case 2: s = "Is it you? Then no."; break;
	case 3: s = "Leave it on the step, whatever it is. Unless it's alive."; break;
	case 4: s = "We gave at the last monster."; break;
	case 5: s = "Say something only a person would say. ...No. Go away."; break;
	case 6: s = "I've a poker, and I've been drinking!"; break;
	case 7: s = "Whatever it is, we've already got the pox."; break;
	case 8: s = "Shh. If we're quiet it'll think we're out."; break;
	default: s = "Heroes, is it? The last one broke all our pots."; break;
	}
	centerprint(p, "Locked");
	Say_At(d, "Somebody Inside", s, 3.5);
}

void HouseDoor_Use(entity d, entity p)
{
	if (d.qdc_lock)
	{
		HouseDoor_Locked(d, p);
		return;
	}
	if (time < d.hd_from + DOOR_SWING + 0.15)
		return;
	d.hd_open = !d.hd_open;
	d.hd_from = time;
	d.solid = SOLID_NOT;
	setorigin(d, d.origin);
	d.think = HouseDoor_Turn;
	entity oself = self, e;
	self = d;
	Think_In(0.03);
	self = oself;
	sound(d, CHAN_VOICE, "qdc/creak.ogg", 0.7, ATTN_NORM);
	for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
		e.tgt_last = world;           // (what a click does has changed)
	e = Home_Of(d.qdc_kind);
	if (d.hd_knocked || !d.hd_open || !e)
		return;
	d.hd_knocked = TRUE;
	string s = HouseDoor_First(d.qdc_kind);
	e.hm_said = e.fk_until = time + 4;
	e.enemy = p;
	Say_At(e, Folk_Name(e.qdc_kind), s, 4);
}

// How far this spot on the ground is from the door as it hangs now
float HouseDoor_Far(entity d, vector o)
{
	float a = d.origin_x, b = a - d.count * d.qdc_wide * (d.hd_open ? -1 : 1);
	return FlatDist(o, [bound(min(a, b), o_x, max(a, b)), d.origin_y, 0]);
}

void qdc_housedoor()
{
	precache_sound("doors/medtry.wav");
	if (!self.qdc_wide)
		self.qdc_wide = 60;
	precache_sound("doors/drclos4.wav");
	precache_sound("qdc/creak.ogg");
	setmodel(self, self.model);
	setorigin(self, self.origin);
	self.classname = "housedoor";
	self.solid = SOLID_BSP;
	self.movetype = MOVETYPE_NONE;
	self.pvsflags = PVSF_IGNOREPVS;
}
