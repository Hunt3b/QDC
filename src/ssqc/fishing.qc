// fishing.qc
// Whoever sits at the end of the jetty at Marrowby lends you a rod. You wait for the float
// to go under, and click. Then hold the button to pull and let go to give line, and keep
// the fish in the middle of it until it is tired. That part is played on your own screen
// (src/csqc/fishing.qc), which says how it went; what was on the hook is decided here.
// Walking off, the key for talking, or being hit puts the rod down.

#define FISH_HIGH -5               // the water, from the planks of the jetty

.entity fi_rod;                    // of a hero: the rod they are holding. Of a rod: who holds it
.entity fi_float;                  // of a rod: what the client draws: the float, and the line to it
.float fi_state, fi_until, fi_what, fi_nibbles, fi_boots, fi_big, fi_n;
.vector fi_from;
float fish_best;                   // the heaviest today, in pounds
string fish_who;

entity Fish_Angler()
{
	entity e;
	for (e = find(world, classname, "townsfolk"); e; e = find(e, classname, "townsfolk"))
		if (e.qdc_kind == FOLK_ANGLER && place_num == PLACE_MARROW)
			return e;
	return world;
}

string Angler_Line(float n)
{
	switch (n % 9)
	{
	case 0: return "Don't look round at me. I'm not looking round at you. They can tell.";
	case 1: return "Sixty years I've sat here. Before that I stood. It's better sitting, only there's nothing to sit on.";
	case 2: return "There's a spare rod. It was my brother's. He leaned.";
	case 3: return "You can't rush a fish. You can rush a lot of other things, and I expect you do.";
	case 4: return "Reeve says I'm to count what I catch. I catch it, she counts it, and there's always one more in her book than in my bucket.";
	case 5: return "I had a big one on in the spring. It let go. It LET go, mind. It had hands.";
	case 6: return "If it pulls straight down, give it line. If it pulls down and says your name, give it the rod.";
	case 7: return "People ask if it's lonely. It isn't. I wish it were.";
	}
	return fish_best ? sprintf("Best today is %g pounds. That was %s. I'm not bitter. I'm wet.", fish_best, fish_who) : "Nothing big today. Something enormous, but nothing big.";
}

void Angler_Think()
{
	self.nextthink = time + 0.1;
	self.m_f += 1;
	Folk_Listen();
	self.angles_y = 270;
	self.frame = (time < self.fk_until) ? 16 + self.m_f % 8 : floor(self.m_f / 3) % 8;
}

void Angler_Says(entity p, string s)
{
	entity a = Fish_Angler();
	float secs = 2.2 + strlen(s) * 0.045;
	if (!a)
		return;
	a.fk_until = time + secs;
	Say_At(a, Folk_Name(FOLK_ANGLER), s, secs);
}

// ---------------------------------------------------------------------------
// What is down there
// ---------------------------------------------------------------------------
#define CATCHES 15
#define CATCH_BIG 14
#define CATCH_BOOT 8
#define CATCH_KIT 9
#define CATCH_PURSE 10
// Name, how it fights (0 = it doesn't, 3 = it does), least and most pounds (0 = it isn't a fish)
string Catch_Name(float n)
{
	switch (n)
	{
	case 0: return "A Perch";
	case 1: return "A Roach";
	case 2: return "An Eel, or Most of One";
	case 3: return "A Tench That Has Seen Things";
	case 4: return "A Carp With a Moustache";
	case 5: return "A Bream, Apologetic";
	case 6: return "A Pike, Furious";
	case 7: return "A Fish With a Ring On";
	case CATCH_BOOT: return "An Old Boot";
	case CATCH_KIT: return "A Medkit, Damp";
	case CATCH_PURSE: return "Somebody's Purse";
	case 11: return "A Door Knocker";
	case 12: return "A Smaller Fishing Rod";
	case 13: return "A Bell. No, Put It Back";
	}
	return "Old Tom, the Pike of Marrowby";
}
float Catch_Fight(float n) { return (n == CATCH_BIG) ? 3 : ((n == 6 || n == 4) ? 2 : ((n < 8) ? 1 : 0)); }
float Catch_Least(float n) { return (n == CATCH_BIG) ? 38 : ((n == 6) ? 9 : ((n == 4) ? 7 : ((n == 3 || n == 2) ? 3 : 1))); }
float Catch_Most(float n) { return (n == CATCH_BIG) ? 46 : ((n == 6) ? 22 : ((n == 4) ? 17 : ((n == 3 || n == 2) ? 8 : 4))); }
string Catch_Words(float n)
{
	switch (n)
	{
	case 0: return "Perch. Watch the spines. It's got spines because of people like us.";
	case 1: return "Good little roach, that. It'll be telling its friends.";
	case 2: return "That's an eel. The rest of it'll be along.";
	case 3: return "Don't meet its eye. It wants to talk about it.";
	case 4: return "Look at the whiskers on that! That's my uncle's face, that is.";
	case 5: return "It says it's sorry. They always are, bream.";
	case 6: return "Mind your fingers! How many had you to start with?";
	case 7: return "There's a ring on it. Somebody said yes to that.";
	case CATCH_KIT: return "Good as new. It's had a rinse.";
	case CATCH_PURSE: return "Finders keepers. Losers drowned.";
	case 11: return "Don't knock it. I mean it. Don't.";
	case 12: return "Now you've got to wonder what was fishing with that.";
	case 13: return "Put it BACK. Quick. Before it rings.";
	}
	return "That's TOM! That's OLD TOM! Forty years! I had a speech! I've forgotten the speech!";
}

float Catch_Pick(entity p)
{
	float r = random();
	if (r < 0.035 && !p.fi_big && p.fi_n > 2) return CATCH_BIG;
	if (r < 0.14) return CATCH_BOOT;
	if (r < 0.20) return CATCH_KIT;
	if (r < 0.26) return CATCH_PURSE;
	if (r < 0.34) return 11 + floor(random() * 2.999);
	return floor(random() * 7.999);
}

// ---------------------------------------------------------------------------
// The rod, the line and the float
// ---------------------------------------------------------------------------
float Fish_Send(entity to, float flags)
{
	vector tip = self.owner.origin;
	WriteByte(MSG_ENTITY, CSENT_FISH);
	WriteByte(MSG_ENTITY, num_for_edict(self.owner.fi_rod));     // (which is a hero)
	WriteByte(MSG_ENTITY, self.fi_state);
	WriteByte(MSG_ENTITY, Catch_Fight(self.fi_what));
	WriteCoord(MSG_ENTITY, self.origin_x);
	WriteCoord(MSG_ENTITY, self.origin_y);
	WriteCoord(MSG_ENTITY, self.origin_z);
	makevectors([0, self.owner.angles_y, 0]);
	tip += v_forward * 54 + '0 0 32';
	WriteCoord(MSG_ENTITY, tip_x);
	WriteCoord(MSG_ENTITY, tip_y);
	WriteCoord(MSG_ENTITY, tip_z);
	return TRUE;
}

void Fish_State(entity f, float st, float secs)
{
	f.fi_state = st;
	f.fi_until = time + secs;
	f.SendFlags = 1;
}

// In it goes
void Fish_Cast(entity f, entity p, float wait)
{
	f.fi_what = Catch_Pick(p);
	f.fi_nibbles = floor(random() * 2.7);
	Fish_State(f, FISH_WAIT, wait + 1.6 + random() * 3.6);
}

void Fish_Stop(entity p)
{
	entity r = p.fi_rod;
	if (!r)
		return;
	p.fi_rod = world;
	if (r.fi_float)
		remove(r.fi_float);
	remove(r);
}

void Fish_Think()
{
	entity f = self, p = f.owner.fi_rod;
	Think_In(0.05);
	if (p.classname != "player" || p.health <= 0 || p.fi_rod != f.owner || FlatDist(p.origin, p.fi_from) > 40)
	{
		if (p.classname == "player" && p.fi_rod == f.owner)
			Fish_Stop(p);
		else
		{
			remove(f.owner);
			remove(f);
		}
		return;
	}
	if (time < f.fi_until)
		return;
	switch (f.fi_state)
	{
	case FISH_WAIT:
		if (f.fi_nibbles > 0)
		{
			f.fi_nibbles -= 1;
			sound(f, CHAN_BODY, "title/plop3.ogg", 0.35, ATTN_NORM);
			Fish_State(f, FISH_NIBBLE, 0.45);
			return;
		}
		sound(f, CHAN_BODY, "title/plop1.ogg", 1, ATTN_NORM);
		Fish_State(f, FISH_BITE, 1.7);
		return;
	case FISH_NIBBLE:
		Fish_State(f, FISH_WAIT, 0.8 + random() * 2);
		return;
	case FISH_BITE:
		centerprint(p, "It has had the worm and gone");
		Fish_Cast(f, p, 1);
		return;
	case FISH_REEL:                  // nobody has said how it went
	case FISH_REST:
		Fish_Cast(f, p, 0);
		return;
	}
}

void Fish_Begin(entity p, entity angler)
{
	if (p.fi_rod || p.health <= 0)
		return;
	p.qdc_asking = p.qdc_talk = 0;
	entity r = spawn(), f = spawn();
	p.fi_rod = r;
	p.fi_from = p.origin;
	r.classname = "rod";
	r.fi_rod = p;
	r.fi_float = f;
	setmodel(r, "progs/qdc_rod.mdl");
	// They stand facing the water, wherever on the jetty they are
	vector to = angler.origin + [bound(38, p.origin_x - angler.origin_x, 100), -86, 0];
	r.angles = [0, vectoyaw(to - p.origin), 0];
	makevectors(r.angles);
	setorigin(r, p.origin + v_forward * 6 + v_right * 8);
	r.pvsflags = PVSF_IGNOREPVS;
	f.classname = "float";
	f.owner = r;
	f.pvsflags = PVSF_IGNOREPVS;
	f.SendEntity = Fish_Send;
	to_z = angler.origin_z - 24 + FISH_HIGH;
	setorigin(f, to);
	f.think = Fish_Think;
	entity oself = self;
	self = f;
	Think_In(0.05);
	self = oself;
	sound(f, CHAN_BODY, "title/plop2.ogg", 0.8, ATTN_NORM);
	Fish_Cast(f, p, 1.2);
}

void Fish_Land(entity p, entity f)
{
	float n = f.fi_what, lb = 0, k;
	string s = Catch_Name(n), more = "";
	p.fi_n += 1;
	sound(p, CHAN_ITEM, "misc/h2ohit1.wav", 0.6, ATTN_NORM);
	if (n < 8 || n == CATCH_BIG)
	{
		k = random();
		lb = rint((Catch_Least(n) + (Catch_Most(n) - Catch_Least(n)) * k * k) * 10) / 10;
		float gold = rint(3 + lb * 1.5) + ((n == 7) ? 18 : 0);
		more = sprintf("%g pounds. The Net-menders pay %g gold for it", lb, gold);
		p.qdc_gold += gold;
		sound(p, CHAN_VOICE, "qdc/coins.ogg", 0.8, ATTN_NORM);
		Save_Soon();
	}
	string words = Catch_Words(n);
	if (n == CATCH_BOOT)
	{
		p.fi_boots += 1;
		more = (p.fi_boots == 1) ? "It is a left one" : ((p.fi_boots == 2) ? "It is another left one" : sprintf("That makes %g. All left", p.fi_boots));
		words = (p.fi_boots == 1) ? "Keep it. You'll get the other one." : ((p.fi_boots == 2) ? "I'd not try to picture the owner." : "Somebody down there is hopping mad.");
	}
	else if (n == CATCH_KIT)
	{
		Loot_Spawn(LOOT_POTION, p.origin - '0 0 16', 1);
		more = "It still works";
	}
	else if (n == CATCH_PURSE)
	{
		k = 15 + floor(random() * 25);
		p.qdc_gold += k;
		more = sprintf("%g gold in it, and a list: eggs, twine, run", k);
		sound(p, CHAN_VOICE, "qdc/coins.ogg", 0.8, ATTN_NORM);
		Save_Soon();
	}
	else if (n > CATCH_PURSE && n < CATCH_BIG)
		more = (n == 13) ? "You put it back" : "You give it to the bucket";
	centerprint(p, strcat(s, "\n\n", more));
	if (lb > fish_best)
	{
		if (fish_best && n != CATCH_BIG)
			words = "Biggest today! Don't tell it. They get heavier if you tell them.";
		fish_best = lb;
		if (fish_who)
			strunzone(fish_who);
		fish_who = strzone(p.netname);
	}
	Angler_Says(p, words);
	Fish_State(f, FISH_REST, 3);
	if (n == CATCH_BIG)
	{
		p.fi_big = TRUE;
		sound(p, CHAN_AUTO, "misc/secret.wav", 1, ATTN_NORM);
		Tavern_Prize(p, 0, 3);
	}
}

// What their screen says: 1 = hooked, 2 = landed, 3 = it got away, 4 = pulled too soon, 5 = enough
void Fish_Command(entity p, float n)
{
	entity r = p.fi_rod, f = r ? r.fi_float : world;
	if (!f)
		return;
	if (n == 5)
		Fish_Stop(p);
	else if (n == 1 && f.fi_state == FISH_BITE)
	{
		sound(f, CHAN_BODY, "misc/h2ohit1.wav", 0.7, ATTN_NORM);
		f.fi_nibbles = time;                      // since when it has been on the hook
		Fish_State(f, FISH_REEL, 45);
	}
	else if (n == 2 && f.fi_state == FISH_REEL && time > f.fi_nibbles + 1.5)
		Fish_Land(p, f);
	else if (n == 3 && f.fi_state == FISH_REEL)
	{
		sound(f, CHAN_BODY, "title/plop1.ogg", 1, ATTN_NORM);
		centerprint(p, "It got away");
		if (f.fi_what == CATCH_BIG)
			Angler_Says(p, "That was Tom. That was Tom, and you had him. I'm going to need a minute.");
		else if (random() < 0.4)
			Angler_Says(p, (random() < 0.5) ? "They're bigger when they get away. It's a known thing." : "Give it line when it runs. It's only frightened. So am I.");
		Fish_State(f, FISH_REST, 1.6);
	}
	else if (n == 4 && (f.fi_state == FISH_WAIT || f.fi_state == FISH_NIBBLE))
	{
		sound(f, CHAN_BODY, "title/plop2.ogg", 0.7, ATTN_NORM);
		centerprint(p, "Too soon. Wait until it goes under");
		Fish_Cast(f, p, 1);
	}
}

void Angler_Sit()
{
	precache_model("progs/qdc_rod.mdl");
	precache_model("progs/qdc_bobber.mdl");
	precache_sound("title/plop1.ogg");
	precache_sound("title/plop2.ogg");
	precache_sound("title/plop3.ogg");
	precache_sound("misc/h2ohit1.wav");
	precache_sound("misc/secret.wav");
	precache_sound("qdc/coins.ogg");
	self.think = Angler_Think;
	self.angles_y = 270;
	self.colormod = '1 1 1';
	self.movetype = MOVETYPE_NONE;
}
