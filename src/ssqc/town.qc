// town.qc
// Hallowmere: the people in its streets, what they have to say, the wards on
// its walls, and the things that keep falling out of the sky around it.
// (The map itself is drawn by tools/town.py.)

#define RUMOURS 7
#define FOLK_ELDER 5
#define FOLK_SEXTON 6        // Marrowby's own: see marrow.qc
#define FOLK_BURNER 7
#define FOLK_WIDOW 8
#define FOLK_REEVE 9
#define FOLK_ANGLER 24            // at the end of the jetty in Marrowby (fishing.qc)
void Angler_Sit();
string Angler_Line(float n);

vector town_min, town_max;       // the walls
.float qdc_poskind;              // walking or resting
void Star_Sky();
void Star_Mark(vector o, float t);

// Map entity: the corner of the town, and its size.
void qdc_town()
{
	town_min = self.origin;
	town_max = self.origin + self.qdc_size;
	entity e = spawn();
	e.think = Star_Sky;
	e.nextthink = time + 12;
	remove(self);
}

float In_Town(vector o)
{
	return town_max_x > town_min_x && o_x > town_min_x + 40 && o_x < town_max_x - 40 && o_y > town_min_y + 40 && o_y < town_max_y - 40;
}

string Home_Name(float k);         // homes.qc
string Home_Line(float k, float n);
float Home_Face(float k);
void Home_Gift(entity f);
void qdc_tree()
{
	setmodel(self, strcat("progs/qdc_tree", ftos(self.qdc_kind), ".mdl"));
	self.scale = self.height;
	makestatic(self);
}

// The roast goes round, and the pot bubbles
void Supper_Think()
{
	self.frame = (self.frame + 1) % self.count;
	Think_In(0.2);
}

// Map entity: one of the models from make_props.py, standing about for good.
void Warm_Make(vector o);         // rime.qc: out of the wind here
void qdc_scenery()
{
	if (self.netname == "campfire" || self.netname == "beacon" || self.netname == "firebowl")
		Warm_Make(self.origin);
	string s = (substring(self.netname, 0, 6) == "title/") ? self.netname : strcat("progs/qdc_", self.netname, ".mdl");
	precache_model(s);
	setmodel(self, s);
	self.scale = self.height;
	if (self.netname == "spit" || self.netname == "stew")
	{
		self.count = (self.netname == "spit") ? 24 : 12;
		self.think = Supper_Think;
		Think_In(0.2);
		return;
	}
	makestatic(self);
}

// Map entity: one of the things that fell. Not static: the client has to know
// where it is, for the smoke and the light that breathes (fire.qc, glow.qc).
//   netname   which of the three     height   how big
void qdc_meteor()
{
	string s = strcat("progs/qdc_meteor", self.netname, ".mdl");
	precache_model(s);
	precache_sound("ambience/hum1.wav");
	setmodel(self, s);
	self.classname = "meteor";
	self.scale = self.height;
	self.pvsflags = PVSF_IGNOREPVS;
	setorigin(self, self.origin);
	ambientsound(self.origin + '0 0 30', "ambience/hum1.wav", 0.6, ATTN_STATIC);
}

// ---------------------------------------------------------------------------
// The wards. Anything that follows you in through a gate is struck down, so
// the town is always safe. It drops nothing: do your own killing.
// ---------------------------------------------------------------------------
void Ward_Think()
{
	self.nextthink = time + 0.2 + random() * 0.1;
	particle(self.origin + [crandom() * 8, crandom() * 8, random() * 14], '0 0 3', 41, 4);
}

void qdc_ward()
{
	self.classname = "ward";
	self.think = Ward_Think;
	self.nextthink = time + 1 + random();
}

float Wards_Out();         // calls.qc
entity Wards_Near(vector o);
float Town_Holds(entity e)
{
	if (!In_Town(e.origin) || e.health <= 0 || Wards_Out())
		return FALSE;
	entity w, best = world;
	float d = 900;
	for (w = find(world, classname, "ward"); w; w = find(w, classname, "ward"))
		if (vlen(w.origin - e.origin) < d)
		{
			d = vlen(w.origin - e.origin);
			best = w;
		}
	if (best)
	{
		te_lightning2(best, best.origin, e.origin);
		sound(best, CHAN_AUTO, "weapons/lstart.wav", 1, ATTN_NORM);
	}
	e.takedamage = DAMAGE_NO;
	e.classname = "gib";
	e.health = 0;
	e.clickable = FALSE;
	Fx_Clear(e);
	GibExplode(e, e.m_head, FlatDir(best ? best.origin : '0 0 0', e.origin), 380);
	return TRUE;
}

// ---------------------------------------------------------------------------
// Falling stars. Every so often one comes down near a hero outside the walls,
// and something climbs out of it.
// ---------------------------------------------------------------------------
float stars_left;

void Star_Land()
{
	vector o = self.pw_to;
	setorigin(self, o);
	te_explosion(o);
	te_lavasplash(o - '0 0 30');
	sound(self, CHAN_AUTO, "weapons/r_exp3.wav", 1, 0.5);
	T_RadiusDamage(o, self, 22, 110, self);
	float i, n = 1 + (random() < 0.5);
	if (stars_left > 0)
		for (i = 0; i < n; i++)
		{
			vector at = o + [i * 50 - 20, crandom() * 30, 6];
			if (Spot_Occupied(at))
				continue;
			entity e = Mon_Create((random() < 0.7) ? MON_CRAB : MON_FLOATER, at, 0, TRUE);
			Mon_Lesser(e);
			monsters_total += 1;
		}
	stars_left -= 1;
	remove(self);
}

void Star_Fall()
{
	self.nextthink = time + 0.05;
	particle(self.origin, '0 0 0', 234, 10);
	if (time >= self.attack_finished)
	{
		self.velocity = '0 0 0';
		Star_Land();
	}
}

void Star_Drop(vector o)
{
	entity m = spawn();
	float t = 1.5;
	m.classname = "star";
	m.owner = world;
	setmodel(m, "progs/lavaball.mdl");
	m.scale = 1.8;
	m.solid = SOLID_NOT;
	m.movetype = MOVETYPE_NOCLIP;
	m.effects = EF_BRIGHTLIGHT;
	m.pvsflags = PVSF_IGNOREPVS;
	m.pw_to = o;
	setorigin(m, o + [500 + crandom() * 200, 500, 900]);
	m.velocity = (o - m.origin) * (1 / t);
	m.avelocity = '300 200 100';
	m.attack_finished = time + t;
	m.think = Star_Fall;
	m.nextthink = time + 0.05;
	sound(m, CHAN_BODY, "ambience/thunder1.wav", 0.7, 0.4);
	// a shadow of where
	Star_Mark(o, t);
}

void Star_MarkThink()
{
	self.nextthink = time + 0.1;
	if (time > self.attack_finished)
	{
		remove(self);
		return;
	}
	float i, a;
	for (i = 0; i < 8; i++)
	{
		a = i * 0.785 + time * 2;
		particle(self.origin + [cos(a) * 90, sin(a) * 90, -16], '0 0 1', 234, 3);
	}
}

void Star_Mark(vector o, float t)
{
	entity e = spawn();
	setorigin(e, o);
	e.attack_finished = time + t;
	e.think = Star_MarkThink;
	e.nextthink = time;
}

void Star_Sky()
{
	self.nextthink = time + 9 + random() * 14;
	if (!self.qdc_kind)
	{
		self.qdc_kind = 1;
		stars_left = 14;
	}
	entity p, who = world;
	float n = 0, i;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && !In_Town(p.origin))
		{
			n++;
			if (random() * n < 1)
				who = p;
		}
	if (!who || stars_left <= 0)
		return;
	for (i = 0; i < 8; i++)
	{
		vector o = who.origin + [crandom() * 420, crandom() * 330, 20];
		if (In_Town(o) || Contents_At(o) != CONTENT_EMPTY)
			continue;
		traceline(o, o - '0 0 120', MOVE_NOMONSTERS, who);
		if (trace_fraction == 1 || trace_startsolid)
			continue;
		o = trace_endpos + '0 0 24';
		tracebox(o, VEC_HULL_MIN, VEC_HULL_MAX, o, MOVE_NOMONSTERS, who);
		if (trace_startsolid)
			continue;
		Star_Drop(o);
		return;
	}
}

// ---------------------------------------------------------------------------
// Townsfolk. They wander near where they live; click on one and they talk.
// ---------------------------------------------------------------------------
.float fk_say;             // which line comes next
.float fk_next;            // won't speak again before this (alatreon.qc)
.float fk_until;           // standing still, talking, until this
.vector fk_home, fk_to;
.float fk_walk;            // walking until, or resting until
.float fk_flee, fk_turn;   // running away, and round which corner

string Rumour(float k, float n, float after);
string Elder_Wood(float n);
string Marrow_Name(float k);
string Marrow_Line(float k, float n, float after);
string Pans_Name(float k);
string Pans_Line(float k, float n);
string Clint_Name(float k);
string Clint_Line(float k, float n);
string Fell_Name(float k);
string Fell_Line(float k, float n);

string Folk_Name(float k)
{
	if (k == FOLK_ARCHER)
		return "Alatreon";
	if (k == FOLK_PRINCE)
		return "The Brave Prince of Mirkwood";
	if (Tavern_Kind(k))
		return Tavern_Name(k);
	if (Home_Kind(k))
		return Home_Name(k);
	if (place_num == PLACE_MARROW)
		return Marrow_Name(k);
	if (place_num == PLACE_FELL)
		return Fell_Name(k);
	if (place_num == PLACE_RIME)
		return North_Name(k);
	if (place_num == PLACE_ASH)
		return Ash_Name(k);
	if (place_num == PLACE_PANS)
		return Pans_Name(k);
	if (place_num == PLACE_CLINTS)
		return Clint_Name(k);
	if (k == FOLK_FARMER) return "Farmhand";
	if (k == FOLK_MAID) return "Goodwife";
	if (k == FOLK_MONK) return "Brother of the Lamp";
	if (k == FOLK_GUARD) return "Watchman";
	return "Elder Maren";
}

// The elder tells it from the beginning, a piece at a time.
string Elder_Line(float n)
{
	switch (n)
	{
	case 0: return "You came through it too, then. Sit. I will tell you how it began.";
	case 1: return "It was harvest. The air in the south-east field split open, and men in green armour walked out of nothing.";
	case 2: return "Space marines, they called themselves. They fell to their knees and begged us to shut the door behind them.";
	case 3: return "We did not know how. More came, one door after another. Each lot was fewer. Each lot was more afraid.";
	case 4: return "The last of them did not speak at all. Something was wearing him.";
	case 5: return "That was the night the stars began to fall. They are not stars. They hatch.";
	case 6: return "Now the fields walk, the oaks weep, and the graveyard is emptier every morning.";
	case 7: return "The old wards on the walls still hold. Nothing that fell can cross our gates.";
	case 8: return "But the first door is still open, there, in the middle of our square. Whatever is calling them down sits at the bottom of it.";
	}
	if (n == 10 || n == 11)
		return Elder_Wood(n - 10);
	return "Go in when you are ready. Four halls down. Then the thing itself. It is never the same thing twice.";
}

string Folk_Line(float k, float n, float runs)
{
	if (Tavern_Kind(k))
		return Tavern_Line(k, n);
	if (Home_Kind(k))
		return Home_Line(k, n);
	if (n % 5 == 3 && k != FOLK_ELDER && place_num != PLACE_FELL && k != FOLK_PRIOR && k != FOLK_BROTHER)
		return Wcc_Rumour(k, floor(n / 5) + k * 5);        // everybody has heard something
	if (place_num == PLACE_MARROW)
		return Marrow_Line(k, n, deeds & DEED_BELL);
	if (place_num == PLACE_FELL)
		return Fell_Line(k, n);
	if (place_num == PLACE_RIME)
		return North_Line(k, n);
	if (place_num == PLACE_ASH)
		return Ash_Line(k, n);
	if (place_num == PLACE_PANS)
		return Pans_Line(k, n);
	if (place_num == PLACE_CLINTS)
		return Clint_Line(k, n);
	if (k == FOLK_ELDER)
		return Elder_Line(n);
	// Every other thing they say is about the wood
	if (n & 1)
		return Rumour(k, floor(n / 2) % RUMOURS, deeds & DEED_BELL);
	n = floor(n / 2) % 9;
	if (runs && n == 4)
	{
		if (k == FOLK_MONK) return "You killed it, and still they fall. I begin to think it was only a finger.";
		if (k == FOLK_GUARD) return "You came back! Nobody comes back. The traders heard, and here they are.";
		return "They say you went to the bottom and came up again. What was it wearing?";
	}
	switch (k * 10 + n)
	{
	case 10: return "I had forty rows of barley. Now I have forty rows of something that hums.";
	case 11: return "My brother went out to the scarecrow and came back with too many arms. That's him by the ruin.";
	case 12: return "Don't stand still out there. When the ground lights up under you, run.";
	case 13: return "The crabs come out of the fallen stones. Soft underneath, if you get past the claws.";
	case 14: return "I saw the first one land. It opened like an egg. It looked at me first.";
	case 15: return "The strangers' boxes in the south-east are still blinking. Nobody will go near them.";
	case 16: return "The cows won't face south any more.";
	case 17: return "One of those green men gave me a biscuit. Square, it was. Tasted of nothing. Kind eyes, though.";
	case 18: return "If you find my hat out there, burn it.";

	case 20: return "The green soldier in our barn kept saying one word in his sleep. It was my name.";
	case 21: return "We draw water from the well only by day. By night it draws back.";
	case 22: return "My little one drew me a picture of the thing under the square. She has never been down there.";
	case 23: return "They wept like children, those marines. Great big men. One asked me what year it was, and wept again.";
	case 24: return "Mind the oaks in the east wood. They follow you if you hum.";
	case 25: return "Bread's gone up to three pennies. End of the world, and still three pennies.";
	case 26: return "The stars are in the wrong places. I counted.";
	case 27: return "Keep to the lamps on the road. The dark between them has got teeth in it.";
	case 28: return "The miller says it sings to him. We've stopped buying flour.";

	case 30: return "The strangers prayed to no god I know. Toward the end they prayed to the door.";
	case 31: return "There is a word cut in the portal stones. I have read it. I should not have read it.";
	case 32: return "We buried six of the marines behind the church. Six graves. Seven hands reaching out of them.";
	case 33: return "Hell is a place God made. This is from somewhere He has not been.";
	case 34: return "It dreams, below. When it turns over in its sleep, a star comes loose.";
	case 35: return "I ring the bell each hour. Lately something rings it back.";
	case 36: return "The dead in the north field rise with their eyes shut. Pray they never open them.";
	case 37: return "The marines had a machine that made doors. It worked. That was the whole of the trouble.";
	case 38: return "Light a lamp for the ones who went before you. We are nearly out of oil.";

	case 40: return "Nothing gets past the wards. We watched one try. Took a week to wash the gate.";
	case 41: return "South road, the farms. West, the marsh. North, the graves. East, the wood. None of it's ours any more.";
	case 42: return "First one I saw came out of thin air and saluted me. I saluted back. What else do you do?";
	case 43: return "There's a marine captain out by the strangers' door. Still giving orders. Nobody left to follow them but the dead.";
	case 44: return "Bring them back to the gate if you're in trouble. The wards will see to them.";
	case 45: return "I've got a spear. They've got tentacles. I've asked for a longer spear.";
	case 46: return "Something the size of the church walked past last night. Just walked past. Didn't even look at us.";
	case 47: return "Their weapons coughed fire. We've a few of them in the armoury. We're all frightened of them.";
	case 48: return "Move along. Or don't. Company's nice.";
	}
	return "Mind how you go.";
}

// What they say to somebody who isn't quite themselves any more
string Folk_Taint(float parts, float n)
{
	if (nem_on && (!parts || n % 3 == 1))
	{
		if (nem_n)
			return strcat("Something called ", nem_name, " was seen on the north road. It was wearing ", Nem_Owned(0), ".");
		return strcat("There's a thing below that asks for you by name. It calls itself ", nem_name, ".");
	}
	if (parts >= CORRUPT_BEAST)
	{
		switch (n % 5)
		{
		case 0: return "Don't come any closer. The wards let you by. I wouldn't have.";
		case 1: return "I knew whoever you used to be. I liked them.";
		case 2: return "Lock the doors. Lock the doors. It's asking for bread.";
		case 3: return "The bell rang by itself when you came through the gate.";
		}
		return "Is there anybody left in there?";
	}
	if (parts >= CORRUPT_PRICE)
	{
		switch (n % 5)
		{
		case 0: return "Which of those hands do I shake?";
		case 1: return "The traders have put their prices up. For you. You know why.";
		case 2: return "The children have a song about you now. It isn't a nice one.";
		case 3: return "One more and I won't know you from the rest of them.";
		}
		return "Keep it covered when you pass the church. Please.";
	}
	switch (n % 5)
	{
	case 0: return "That... wasn't yours when you went down there, was it?";
	case 1: return "It moved. You weren't moving, and it moved.";
	case 2: return "I'm not staring. I'm not.";
	case 3: return "Does it hurt? Does it... want anything?";
	}
	return "My grandfather came back from a war with one of those. We buried them separately.";
}

// Which picture (tools/make_portraits.py): in Marrowby each has a face of their own
float Folk_Face(float k)
{
	if (Tavern_Kind(k)) return min(k, 55);
	if (Home_Kind(k)) return Home_Face(k);
	if (k == FOLK_REEVE) return 5;
	if (k == FOLK_SEXTON) return 6;
	if (k == FOLK_BURNER) return 7;
	return k;
}

// And the letter before it: whose people they are
string Folk_Town(float k)
{
	if (k == FOLK_ARCHER || k == FOLK_PRINCE) return "x";
	if (Tavern_Kind(k)) return "t";
	if (place_num == PLACE_MARROW) return "m";
	if (place_num == PLACE_FELL) return "f";
	if (place_num == PLACE_RIME) return "n";
	if (place_num == PLACE_PANS && k >= 32) return "p";
	if (place_num == PLACE_CLINTS) return "c";
	return (place_num == PLACE_ASH && k >= FOLK_ALDITH) ? "a" : "h";
}

// Some of them can be asked things (src/csqc/lore.qc)
float Folk_Asks(float k)
{
	if (Tavern_Kind(k))
		return k < 55;
	if (k == FOLK_ARCHER)
		return TRUE;
	if (k == FOLK_PRINCE)
		return FALSE;                    // he has only the one subject
	if (place_num == PLACE_FELL)
		return TRUE;
	if (place_num >= PLACE_RIME)
		return k >= FOLK_JARL && k != FOLK_BROTHER;
	if (place_num == PLACE_MARROW)
		return (k == FOLK_REEVE || k == FOLK_WIDOW || k == FOLK_BURNER || k == FOLK_MONK || k == FOLK_ANGLER);
	return (k == FOLK_ELDER || k == FOLK_MONK || k == FOLK_GUARD);
}

// Their number in src/csqc/lore.qc, and in STAT_QDC_TALK (below 64)
float Folk_Who(float k)
{
	if (k == FOLK_ARCHER)
		return 14;
	return k + ((place_num == PLACE_TOWN) ? 0 : 10);
}

// Tell everyone who is near that they may ask something. TRUE while somebody is asking.
float Folk_Listen()
{
	entity p;
	float busy = FALSE, me = num_for_edict(self) * 64 + Folk_Who(self.qdc_kind);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		float far = FlatDist(p.origin, self.origin);
		if (p.qdc_talk != me)
		{
			if (far > ((Tavern_Kind(self.qdc_kind) && self.qdc_kind != 50) ? 150 : 110) || p.health <= 0 || (p.qdc_talk && time < p.talk_seen + 0.5))
				continue;                // with somebody else
			p.qdc_talk = me;
			p.qdc_asking = FALSE;
		}
		else if (far > (Tavern_Kind(self.qdc_kind) ? 170 : 140) || p.health <= 0)
		{
			p.qdc_talk = p.qdc_asking = 0;
			continue;
		}
		p.talk_seen = time;
		if (p.qdc_asking)
		{
			busy = TRUE;
			self.ideal_yaw = vectoyaw(p.origin - self.origin);
		}
	}
	return busy;
}

void Say_At(entity who, string name, string line, float secs)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (vlen(p.origin - who.origin) > 900 || clienttype(p) != CLIENTTYPE_REAL)
			continue;
		Evt_Begin(EVT_SAY);
		WriteCoord(MSG_MULTICAST, who.origin_x);
		WriteCoord(MSG_MULTICAST, who.origin_y);
		WriteCoord(MSG_MULTICAST, who.origin_z);
		WriteByte(MSG_MULTICAST, secs * 10);
		WriteString(MSG_MULTICAST, name);
		WriteString(MSG_MULTICAST, line);
		WriteString(MSG_MULTICAST, (who.classname == "townsfolk") ? strcat(Folk_Town(who.qdc_kind), ftos((place_num == PLACE_RIME && who.qdc_kind == FOLK_GUARD) ? 1 : ((place_num == PLACE_ASH || place_num == PLACE_PANS || place_num == PLACE_CLINTS) ? who.qdc_kind : Folk_Face(who.qdc_kind)))) : "");
		Evt_End(p);
	}
}

// What they say next to this hero, of their own accord
string Folk_Next(entity p)
{
	float parts = Graft_Count(p);
	string s = Folk_Line(self.qdc_kind, self.fk_say, p.qdc_runs);
	if ((parts && self.fk_say % 4 == 2) || (place_num == PLACE_TOWN && nem_on && self.qdc_kind != FOLK_ELDER && self.fk_say % 6 == 4))
		s = Folk_Taint(parts, floor(self.fk_say / 2) + self.qdc_kind);
	self.fk_say += 1;
	if (self.qdc_kind == FOLK_ELDER && self.fk_say > 11)
		self.fk_say = 0;
	return s;
}

// Somebody came up to them and spoke. (Nobody says anything unless they are spoken to.)
// Those who can be asked things get a window (src/csqc/talk.qc), the others say a line.
// more: they are talking already, and want to hear another thing.
string Archer_Next(entity p);          // alatreon.qc
string Prince_Line(float n);           // prince.qc
string Quest_Row(entity p, entity f);  // quests.qc
void Quest_Asked(entity p, entity f);
float Quest_Owes(entity p, entity f);

// Who won't have a word to say to somebody who is mostly other people. In every town
// there is one who doesn't mind.
float Folk_Brave(float k)
{
	return k == FOLK_ARCHER || k == FOLK_PRINCE || Tavern_Kind(k) || (k == FOLK_MONK && place_num == PLACE_TOWN) || (k == FOLK_WIDOW && place_num == PLACE_MARROW) || k == 10 || k == FOLK_CARVER || k == FOLK_PRIEST || k == FOLK_TIDE || k == FOLK_LULL;
}
float Folk_Fears(float k, entity p) { return Graft_Count(p) >= CORRUPT_BEAST && !Folk_Brave(k); }

string Folk_Scream(float n)
{
	switch (n % 9)
	{
	case 0: return "No. No, no. Stay there. Stay THERE.";
	case 1: return "We've nothing you want! We're all skin and bone! I mean, don't!";
	case 2: return "It's looking at me with somebody's eyes.";
	case 3: return "Whichever of you is in charge in there: go away!";
	case 4: return "I'm shut. I'm shut, the whole of me is shut!";
	case 5: return "That's Tam's arm. I'd know that arm anywhere. That's TAM'S ARM.";
	case 6: return "Not the children. Take the goat.";
	case 7: return "I'm not here. I was never here.";
	}
	return "Come back when there's less of you!";
}

void Folk_Address(entity p, entity f, float more)
{
	if (Folk_Fears(f.qdc_kind, p) && !Quest_Owes(p, f))
	{
		if (time > f.fk_until)
		{
			f.fk_until = time + 2.6;
			f.fk_flee = time + 5;
			f.enemy = p;
			Say_At(f, Folk_Name(f.qdc_kind), Folk_Scream(floor(random() * 9)), 2.8);
		}
		return;
	}
	entity oself = self;
	self = f;
	string s = (f.qdc_kind == FOLK_ARCHER) ? Archer_Next(p) : (f.qdc_kind == FOLK_PRINCE) ? Prince_Line(f.fk_say++) : Folk_Next(p);
	f.ideal_yaw = vectoyaw(p.origin - f.origin);
	if (Folk_Asks(f.qdc_kind))
	{
		p.qdc_talk = num_for_edict(f) * 64 + Folk_Who(f.qdc_kind);
		p.qdc_asking = TRUE;
		p.talk_seen = time;
		if (clienttype(p) == CLIENTTYPE_REAL)
		{
			Evt_Begin(EVT_TALK);
			WriteByte(MSG_MULTICAST, Folk_Who(f.qdc_kind));
			WriteByte(MSG_MULTICAST, more);
			WriteString(MSG_MULTICAST, (Quest_Owes(p, f) && Folk_Fears(f.qdc_kind, p)) ? "It's done, is it? Good. Good! Don't come any closer. Take it off the wall, and go." : s);
			WriteString(MSG_MULTICAST, Quest_Row(p, f));
			WriteString(MSG_MULTICAST, Tavern_Deals(p, f));
			Evt_End(p);
		}
	}
	else if (time > f.fk_until)
	{
		float secs = 2.4 + strlen(s) * 0.045;
		f.fk_until = time + secs;
		f.enemy = p;
		Say_At(f, Folk_Name(f.qdc_kind), s, secs);
		Home_Gift(f);
	}
	self = oself;
}

// n: 0 goodbye, 1 the key to speak to whoever is nearest, 2 "anything else?", 3 the line about work,
// 10 and up: something they have for you (Tavern_Deals)
void Folk_Command(entity p, float n)
{
	entity e, best = world;
	float d, near = 130;
	if (p.health <= 0)
		return;
	if (!n)
	{
		p.qdc_asking = FALSE;
		return;
	}
	if (n == 2 || n == 3 || n >= 10)
	{
		best = p.qdc_talk ? edict_num(floor(p.qdc_talk / 64)) : world;
		if (best.classname == "townsfolk" && p.qdc_asking)
		{
			if (n >= 10)
				Tavern_Deal(p, best, n - 10);
			else if (n == 3)
				Quest_Asked(p, best);
			else
				Folk_Address(p, best, TRUE);
		}
		return;
	}
	for (e = findradius(p.origin, 170); e; e = e.chain)
	{
		if (e.classname != "townsfolk")
			continue;
		d = FlatDist(e.origin, p.origin);
		if (Tavern_Kind(e.qdc_kind))
			d += (e.qdc_kind >= 55) ? 60 : -20;      // there is a table in the way, or somebody in front
		if (d < near)
		{
			best = e;
			near = d;
		}
	}
	if (best)
		Folk_Address(p, best, FALSE);
}

void Folk_Think()
{
	self.nextthink = time + 0.1;
	self.m_f += 1;
	if (Folk_Asks(self.qdc_kind) && Folk_Listen())
	{
		self.frame = 16 + self.m_f % 8;
		self.yaw_speed = 14;
		changeyaw();
		return;
	}
	if (time < self.fk_until)
	{
		// Talking
		self.frame = 16 + self.m_f % 8;
		if (self.enemy && self.enemy.classname == "player")
			self.ideal_yaw = vectoyaw(self.enemy.origin - self.origin);
		self.yaw_speed = 14;
		changeyaw();
		return;
	}
	// They stop and stare at what you've become, and run from the worst of it.
	entity st = Wards_Near(self.origin);
	float worse = st != world;
	if (!worse)
		st = Player_Near(self.origin, 260);
	float odd = (st && !worse) ? Graft_Count(st) : 0;
	if (st && (worse || Folk_Fears(self.qdc_kind, st)))
	{
		if (FlatDist(st.origin, self.origin) < 230 || time < self.fk_flee)
		{
			if (time > self.fk_flee && random() < 0.35)
				Say_At(self, Folk_Name(self.qdc_kind), Folk_Scream(floor(random() * 9)), 2.6);
			self.fk_flee = max(self.fk_flee, time + 2.5);
			self.yaw_speed = 40;
			if (!self.height)
			{
				// Somebody who stands guard goes on standing there, and wishes they didn't
				self.ideal_yaw = vectoyaw(st.origin - self.origin);
				changeyaw();
				self.frame = floor(self.m_f / 2) % 8;
				if (FlatDist(st.origin, self.origin) < 100 && FlatDist(self.origin, self.fk_home) < 90)
					walkmove(self.angles_y + 180, 4);
				return;
			}
			self.frame = 8 + self.m_f * 2 % 8;
			if (time > self.fk_turn)
			{
				self.ideal_yaw = vectoyaw(self.origin - st.origin) + crandom() * 30;
				self.fk_turn = time + 0.5;
			}
			changeyaw();
			if (FlatDist(self.origin, self.fk_home) < 620 && walkmove(self.angles_y, 11))
				return;
			// Nowhere left to go: round the side
			self.ideal_yaw = self.angles_y + ((random() < 0.5) ? 80 : -80);
			self.fk_turn = time + 0.7;
			return;
		}
	}
	else if (odd)
	{
		self.frame = floor(self.m_f / 2) % 8;
		self.ideal_yaw = vectoyaw(st.origin - self.origin);
		self.yaw_speed = 14;
		changeyaw();
		if (odd >= CORRUPT_PRICE && self.height && FlatDist(st.origin, self.origin) < 150)
		{
			self.frame = 8 + self.m_f % 8;
			walkmove(self.angles_y + 180, 3);
		}
		return;
	}
	// Going about their business
	if (time > self.fk_walk)
	{
		self.qdc_poskind = !self.qdc_poskind;
		self.fk_walk = time + 2 + random() * 4;
		if (self.height)
			self.fk_to = self.fk_home + [crandom() * self.height, crandom() * self.height, 0];
	}
	if (!self.qdc_poskind || !self.height || FlatDist(self.origin, self.fk_to) < 24)
	{
		self.frame = floor(self.m_f / 2) % 8;
		return;
	}
	self.ideal_yaw = vectoyaw(self.fk_to - self.origin);
	self.yaw_speed = 20;
	changeyaw();
	self.frame = 8 + self.m_f % 8;
	if (!walkmove(self.angles_y, 4))
		self.fk_to = self.fk_home + [crandom() * self.height, crandom() * self.height, 0];
}

// Old Charcoal Joss doesn't get up. He is in his rocking chair, on his porch (tools/homes.py),
// just as on the title screen (csqc/title.qc): 40 pictures, and 4.2 seconds to the rock.
void Joss_Think()
{
	self.nextthink = time + 0.05;
	self.frame = floor(time / 4.2 * 40) % 40;
	if (floor(time / 2.1) != self.m_f)
	{
		self.m_f = floor(time / 2.1);
		sound(self, CHAN_BODY, (self.m_f & 1) ? "title/rock2.ogg" : "title/rock1.ogg", 0.3, ATTN_IDLE);
	}
	Folk_Listen();
}

void Joss_Sit()
{
	precache_model("title/joss.iqm");
	precache_sound("title/rock1.ogg");
	precache_sound("title/rock2.ogg");
	setmodel(self, "title/joss.iqm");
	setsize(self, VEC_HULL_MIN, VEC_HULL_MAX);
	self.movetype = MOVETYPE_NONE;
	self.colormod = self.qdc_tint = '1 1 1';
	self.angles = '0 292 0';
	self.think = Joss_Think;
}

// Map entity. Keys: qdc_kind (FOLK_*), height (how far they roam; 0 stands guard).
void qdc_townsfolk()
{
	string m = "progs/qdc_farmer.mdl";
	if (self.qdc_kind == FOLK_MAID) m = "progs/qdc_maid.mdl";
	if (self.qdc_kind == FOLK_MONK) m = "progs/qdc_monk.mdl";
	if (self.qdc_kind == FOLK_GUARD) m = "progs/qdc_guard.mdl";
	if (self.qdc_kind == FOLK_ELDER || self.qdc_kind == FOLK_REEVE) m = "progs/qdc_elder.mdl";
	if (self.qdc_kind == FOLK_WIDOW) m = "progs/qdc_maid.mdl";
	if (self.qdc_kind == FOLK_SEXTON) m = "progs/qdc_monk.mdl";
	if (self.qdc_kind == FOLK_ANGLER && place_num == PLACE_MARROW) m = "progs/qdc_angler.mdl";
	if (self.qdc_kind == 10) m = "progs/qdc_kesh.mdl";
	if (self.qdc_kind == 11) m = "progs/qdc_perrin.mdl";
	if (place_num >= PLACE_RIME && Folk_Model(self.qdc_kind) != "") m = Folk_Model(self.qdc_kind);
	self.classname = "townsfolk";
	precache_model(m);
	setmodel(self, m);
	setsize(self, VEC_HULL_MIN, VEC_HULL_MAX);
	self.solid = SOLID_TRIGGER;            // you can push past them
	self.movetype = MOVETYPE_STEP;
	self.pvsflags = PVSF_IGNOREPVS;
	self.drawflags = 6;
	self.abslight = 0.12;
	self.fk_home = self.fk_to = self.origin;
	self.fk_say = (self.qdc_kind == FOLK_ELDER) ? 0 : ((self.qdc_kind == FOLK_REEVE) ? 0 : floor(random() * 18));
	self.fk_next = time + 3;
	self.angles_y = 270;
	self.qdc_poskind = 0;
	// Not all in the same clothes
	float t = floor(random() * 4);
	if (self.qdc_kind <= FOLK_MAID)
		self.colormod = (t == 0) ? '1 1 1' : ((t == 1) ? '0.85 0.95 1.2' : ((t == 2) ? '1.2 0.95 0.8' : '0.9 1.1 0.85'));
	if (place_num == PLACE_MARROW)
		self.colormod = self.colormod * 0.85 + '-0.02 0.02 0.08';         // everything they own has been in the mere
	if (self.qdc_kind == FOLK_BURNER)
		self.colormod = '0.5 0.42 0.4';
	if (self.qdc_kind == FOLK_WIDOW)
		self.colormod = '0.45 0.5 0.65';
	if (self.qdc_kind == FOLK_SEXTON)
		self.colormod = '0.6 0.62 0.5';
	if (self.qdc_kind >= FOLK_JARL)
	{
		self.colormod = Folk_Cloth(self.qdc_kind);
		self.fk_say = 0;
	}
	droptofloor();
	self.think = Folk_Think;
	self.nextthink = time + 0.5 + random();
	if (self.qdc_kind == FOLK_BURNER && place_num == PLACE_MARROW)
		Joss_Sit();
	if (self.qdc_kind == FOLK_ANGLER && place_num == PLACE_MARROW)
		Angler_Sit();
}
