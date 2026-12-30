// quests.qc
// Work. Some of the people who can be talked to have something that wants doing, and
// say so when they are asked (there is a mark over their heads). The team can have
// three jobs on the go; they are kept with the saved game, and written in the list on
// the left of the screen (src/csqc/quests.qc).
//
//   hunt      put down so many of whatever walks in a place
//   bounty    one of them, with a name
//   delve     to the bottom of one of the holes there (delve.qc)
//   fetch     something somebody lost, and who has it now
//   parcel    take this to somebody in another town. They pay
//   rescue    somebody didn't come back
//   gems      break open veins
//
// Whoever gave the job pays for it: everybody in the team picks one of three things.
// Now and then one of the three is a word with the traders of that town, who then keep
// something under the counter for you from that day on.
//
// The people themselves are folk.qc and town.qc, the window src/csqc/talk.qc.

#define QUESTS 3
#define Q_HUNT 1
#define Q_BOUNTY 2
#define Q_DELVE 3
#define Q_FETCH 4
#define Q_PARCEL 5
#define Q_RESCUE 6
#define Q_GEMS 7

#define MARKS_KING 256        // qdc_marks: these have been beaten,
#define MARKS_MERIDIAN 512    // and below that a bit for each town whose traders know you

#define MARKS_CREEL_S 1024    // the Priory's baskets go as far as the south end,
#define MARKS_OFFICE 2048     // the cairns have been seen to once,
#define MARKS_SLIP 8192       // the slipgate outside Hallowmere is on (classic.qc), and 16384 to 65536 are
                              // which word turns it on, 1 to 7 (0: nobody has been near it yet)
#define MARKS_CREEL_N 4096    // and as far as the north (clints.qc)

#define MARKS_CRAKE 262144    // the doctor has thanked somebody (crake.qc)

#define TAG_TARGET 100        // .qu_tag: 1 and up a guard of that job, and 100 more the one with the name

float qu_kind[QUESTS];        // 0 = nothing here
float qu_place[QUESTS];       // where it has to be done
float qu_need[QUESTS], qu_have[QUESTS];
float qu_town[QUESTS], qu_who[QUESTS];      // who pays
float qu_seed[QUESTS];        // for its dice: what the lost thing is, and so on
float qu_from[QUESTS];        // a parcel: who gave it (town * 100 + who)
float qu_put[QUESTS];         // it has been laid out in this map
float qu_ready;               // read from the console variable

.float qo_kind, qo_place, qo_need, qo_seed, qo_town, qo_who;      // what somebody has to offer
.float qu_row;                // what the line about work in their window does next
.string qu_told;
.float qu_told_at;
.entity prize;

void Quest_Lay(float i);

// ---------------------------------------------------------------------------
// Names
// ---------------------------------------------------------------------------
string Quest_Where(float place)
{
	switch (place)
	{
	case PLACE_TOWN: return "the farms outside Hallowmere";
	case PLACE_WOODS: return "the Tithewood";
	case PLACE_MARROW: return "Marrowby";
	case PLACE_FAR: return "the Ebb";
	case PLACE_FELL: return "the Weathering";
	case PLACE_RIME: return "the Hoarfell";
	case PLACE_ASH: return "the Scorched March";
	case PLACE_PANS: return "the Pans";
	case PLACE_CLINTS: return "the Clints";
	}
	return "the dark";
}

string Quest_Town(float place)
{
	if (place == PLACE_RIME) return "Skarhold";
	if (place == PLACE_ASH) return "Emberley";
	if (place == PLACE_PANS) return "Lastwater";
	if (place == PLACE_CLINTS) return "the Priory";
	return Level_Name(place);
}

string Quest_Folk(float place, float k)
{
	if (place == PLACE_MARROW) return Marrow_Name(k);
	if (place == PLACE_FELL) return Fell_Name(k);
	if (place == PLACE_RIME) return North_Name(k);
	if (place == PLACE_ASH) return Ash_Name(k);
	if (place == PLACE_PANS) return Pans_Name(k);
	if (place == PLACE_CLINTS) return Clint_Name(k);
	if (k == FOLK_MONK) return "the Brother of the Lamp";
	if (k == FOLK_GUARD) return "the Watchman";
	return "Elder Maren";
}

string Quest_One(string s, float n)
{
	n = n % tokenizebyseparator(s, "|");
	return argv(n);
}

string Quest_Thing(float seed)
{
	return Quest_One("my mother's ladle|a box with a lock on it|the second-best bell|my good boots|a book I shouldn't have lent|my husband's teeth|a very small saint|the deeds to a house that fell down|a jar, still sealed|the other glove", seed);
}
string Quest_ThingName(float seed)
{
	return Quest_One("The Ladle|The Locked Box|The Second-Best Bell|The Good Boots|The Borrowed Book|Somebody's Teeth|The Very Small Saint|The Deeds|The Sealed Jar|The Other Glove", seed);
}

string Quest_Target(float seed)
{
	string a = Quest_One("Old Crooked|Mother|Bailiff|Uncle|Sweet|Hungry|Deacon|Patient|Little|Cousin", seed), b = Quest_One("Marrow|Tom|Gristle|Lack|Sorrow|Ditch|Nettle|Wick|Hobble|Teeth|Lament", floor(seed / 11));
	return strcat(a, " ", b);
}

string Quest_Lost(float seed)
{
	return Quest_One("my sister's boy|the miller|a tinker who owed me|my brother-in-law. I suppose|two brothers, and only one came back|the lad who does the lamps|a woman who sells buttons|the assessor. Nobody else has asked", seed);
}

string Quest_Title(float k, float seed)
{
	switch (k)
	{
	case Q_HUNT: return Quest_One("Thinning Out|Fewer of Them|Keep the Noise Down|A Quiet Night|Spring Cleaning", seed);
	case Q_BOUNTY: return strcat("Wanted: ", Quest_Target(seed));
	case Q_DELVE: return Quest_One("What's Down There|To the Bottom|A Hole in the Ground|Somebody Should Look", seed);
	case Q_FETCH: return Quest_ThingName(seed);
	case Q_PARCEL: return Quest_One("A Parcel|By Hand|This Way Up|Don't Open It", seed);
	case Q_RESCUE: return Quest_One("Didn't Come Back|Late for Supper|Somebody's Somebody", seed);
	case Q_GEMS: return Quest_One("The Bright Stuff|Good Stones|Knock It Loose", seed);
	}
	return "";
}

// ---------------------------------------------------------------------------
// What they say
// ---------------------------------------------------------------------------
string Quest_Offer(entity f)
{
	float s = f.qo_seed, v = floor(s / 7) % 3;
	string w = Quest_Where(f.qo_place), n = ftos(f.qo_need);
	switch (f.qo_kind * 10 + v)
	{
	case 10: return strcat("There's too many of them in ", w, ". I'm not asking for all. ", n, " would let me sleep.");
	case 11: return strcat("Count them for me, would you? In ", w, ". Count them down. Start at ", n, ".");
	case 12: return strcat("You look like you enjoy it. ", n, " of whatever's walking about in ", w, ", and I'll see you right.");
	case 20: return strcat("There's one of them in ", w, " that people have started giving a name to. ", Quest_Target(s), ". I'd like that to stop.");
	case 21: return strcat(Quest_Target(s), ". It was a person, or near enough. It's in ", w, " now, and it's got company.");
	case 22: return strcat("I'll pay for ", Quest_Target(s), ". I don't need to see it. Just come back looking the way you do when you've done something.");
	case 30: return strcat("A hole's opened up in ", w, ". They come and go. Somebody ought to go all the way down one and tell me it stops.");
	case 31: return strcat("There's a way down in ", w, " that wasn't there on Tuesday. I want to know what's at the bottom. No, I don't. I want it dead.");
	case 32: return strcat("We hear knocking under ", w, ". Find one of the holes, go down as far as it goes, and ask it to stop.");
	case 40: return strcat("I've lost something in ", w, ": ", Quest_Thing(s), ". Something picked it up, and it's sitting on it. Would you?");
	case 41: return strcat("You'll laugh. I want ", Quest_Thing(s), ". It's in ", w, " somewhere, and it's being guarded. I don't know why. It's not worth anything to them.");
	case 42: return strcat("They took ", Quest_Thing(s), " when they came through. They don't even use it. It'll be in ", w, ".");
	case 50: return strcat("Take this to ", Quest_Folk(f.qo_town, f.qo_who), " in ", Quest_Town(f.qo_town), ". Don't shake it. If it talks, don't answer.");
	case 51: return strcat("Are you going by ", Quest_Town(f.qo_town), "? This is for ", Quest_Folk(f.qo_town, f.qo_who), ". They'll pay you at the other end. They'd better.");
	case 52: return strcat("I'd take it myself, but I've met ", Quest_Folk(f.qo_town, f.qo_who), ". ", Quest_Town(f.qo_town), ". Keep it dry.");
	case 60: return strcat("Somebody hasn't come back from ", w, ": ", Quest_Lost(s), ". They keep them, sometimes, for a day or two. There might be time.");
	case 61: return strcat("It's ", Quest_Lost(s), ". Went out to ", w, ". If they're past helping, you needn't tell me. If they're not, you needn't tell them I asked.");
	case 62: return strcat("There's one of ours tied up in ", w, ". We can hear it when the wind's right. I'd sooner it was brought home than got quiet.");
	case 70: return strcat("There's bright stuff showing in the rock in ", w, ". ", n, " good lumps, broken loose. You keep what falls out. I only want to know it can be done.");
	case 71: return strcat("Break me open ", n, " veins in ", w, ". The people under the hill think it's theirs. That's the other reason.");
	default: return strcat("You've strong arms, whosever they are. ", n, " veins, in ", w, ". Mind your eyes when it goes.");
	}
	return "";
}

string Quest_Yes(float n)
{
	return Quest_One("Good. I'll be here. I'm always here.|Then I'll put the kettle on, and not look at the door.|You'll do it? You will? Well. Go on, then, before you think about it.|Mind how you go. I'd have to find somebody else.|Good. Don't tell me how. Just tell me when.", n);
}

string Quest_Thanks(float n)
{
	return Quest_One("You did, didn't you. Here. Take one. Only one, I'm not made of it.|I'd stopped listening for you. Pick something, before I start being grateful.|That's done, then. It's a strange feeling. Have one of these.|There's three things here and you can have any one of them. Don't dither, they can smell it.|Well. I owe you, and I don't like owing. Choose.", n);
}

string Quest_Line(float i)
{
	string where = Quest_Where(qu_place[i]);
	if (qu_have[i] >= qu_need[i])
		return strcat((qu_kind[i] == Q_PARCEL) ? "Take it to " : "Done. Tell ", Quest_Folk(qu_town[i], qu_who[i]), ", ", Quest_Town(qu_town[i]));
	switch (qu_kind[i])
	{
	case Q_HUNT: return sprintf("%g of %g put down in %s", qu_have[i], qu_need[i], where);
	case Q_BOUNTY: return strcat("Somewhere in ", where);
	case Q_DELVE: return strcat("Reach the bottom of a hole in ", where);
	case Q_FETCH: return strcat("Somebody has it in ", where);
	case Q_RESCUE: return strcat("Held somewhere in ", where);
	}
	return sprintf("%g of %g veins broken in %s", qu_have[i], qu_need[i], where);
}

// ---------------------------------------------------------------------------
// Keeping them: from map to map, and with the saved game
// ---------------------------------------------------------------------------
void Quests_Write()
{
	float i;
	string s = "";
	for (i = 0; i < QUESTS; i++)
		if (qu_kind[i])
			s = strcat(s, sprintf("%g,%g,%g,%g,", qu_kind[i], qu_place[i], qu_need[i], qu_have[i]), sprintf("%g,%g,%g,%g/", qu_town[i], qu_who[i], qu_seed[i], qu_from[i]));
	cvar_set("qdc_quests", s);
}

void Quests_Read()
{
	float i, n;
	string s = cvar_string("qdc_quests");
	qu_ready = TRUE;
	for (i = 0; i < QUESTS; i++)
	{
		qu_kind[i] = qu_put[i] = 0;
		n = strstrofs(s, "/");
		if (n < 1)
			continue;
		if (tokenizebyseparator(substring(s, 0, n), ",") == 8)
		{
			qu_kind[i] = stof(argv(0));
			qu_place[i] = stof(argv(1));
			qu_need[i] = stof(argv(2));
			qu_have[i] = stof(argv(3));
			qu_town[i] = stof(argv(4));
			qu_who[i] = stof(argv(5));
			qu_seed[i] = stof(argv(6));
			qu_from[i] = stof(argv(7));
		}
		s = substring(s, n + 1, -1);
	}
}

float Marks_Have(float b) { return cvar("qdc_marks") & b; }
void Marks_Set(float b) { cvar_set("qdc_marks", ftos(cvar("qdc_marks") | b)); }

// The bit for the traders of the town that is in this place
float Quest_Favour(float place)
{
	if (place == PLACE_MARROW) return 2;
	if (place == PLACE_RIME) return 4;
	if (place == PLACE_ASH) return 8;
	if (place == PLACE_PANS) return 16;
	if (place == PLACE_CLINTS) return 131072;       // (8192 to 65536 are the slipgate's)
	return (place == PLACE_TOWN) ? 1 : 0;
}

// ---------------------------------------------------------------------------
// Getting on with it
// ---------------------------------------------------------------------------
void Quest_More(float i, float n)
{
	if (!qu_kind[i] || qu_have[i] >= qu_need[i])
		return;
	qu_have[i] = min(qu_need[i], qu_have[i] + n);
	Quests_Write();
	if (qu_have[i] < qu_need[i])
		return;
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		sound(p, CHAN_AUTO, "misc/secret.wav", 0.8, ATTN_NORM);
	Team_Print(strcat(Quest_Title(qu_kind[i], qu_seed[i]), "\n\n", Quest_Line(i)));
	Save_Soon();
}

float Quest_Here(float i, float k) { return qu_kind[i] == k && qu_have[i] < qu_need[i]; }

void Quest_Kill(entity m)
{
	float i;
	for (i = 0; i < QUESTS; i++)
	{
		if (Quest_Here(i, Q_HUNT) && qu_place[i] == (delve_on ? delve_from : place_num))
			Quest_More(i, 1);
		if (Quest_Here(i, Q_BOUNTY) && m.qu_tag == TAG_TARGET + 1 + i)
			Quest_More(i, 1);
	}
}

void Quest_Vein(entity p)
{
	float i;
	for (i = 0; i < QUESTS; i++)
		if (Quest_Here(i, Q_GEMS) && qu_place[i] == (delve_on ? delve_from : place_num))
			Quest_More(i, 1);
}

void Quest_Delved()
{
	float i;
	for (i = 0; i < QUESTS; i++)
		if (Quest_Here(i, Q_DELVE) && qu_place[i] == delve_from)
			Quest_More(i, 1);
}

// The two bosses of round 41, so that the first time counts for more
float Boss_First(float place)
{
	return !Marks_Have((place == PLACE_MINE) ? MARKS_KING : MARKS_MERIDIAN);
}
void Quest_Boss(float place)
{
	Marks_Set((place == PLACE_MINE) ? MARKS_KING : MARKS_MERIDIAN);
}

// ---------------------------------------------------------------------------
// Laying it out: who has it, and where
// ---------------------------------------------------------------------------
// One in the middle and others round about, none of whom the wood remembers
void Quest_Pack(vector o, float mon, float tag, float middle, float named, float friends)
{
	float i, a;
	entity e;
	wood_skip = TRUE;
	ev_mon = mon;
	ev_tag = tag;
	if (middle)
	{
		ev_elite = named ? 0 : 1;
		ev_named = named ? 99 : 0;
		ev_lesser = FALSE;
		if (named)
			ev_tag = TAG_TARGET + tag;
		Shuffle_Stand(Shuffle_Spawn(o, Event_Tagged), o, '0 0 0');
	}
	ev_tag = tag;
	ev_elite = ev_named = 0;
	ev_lesser = TRUE;
	for (i = 0; i < friends; i++)
	{
		a = (i + Rnd()) * 6.28 / friends;
		e = Shuffle_Spawn(o, Event_Tagged);
		Shuffle_Stand(e, o, [cos(a), sin(a), 0] * 130);
	}
	ev_tag = 0;
	wood_skip = FALSE;
}

// From Mon_Place: the one that was waiting has come out as this
void Quest_Monster(entity e)
{
	float i = e.qu_tag - TAG_TARGET - 1;
	if (i >= 0 && i < QUESTS && qu_kind[i] == Q_BOUNTY)
		e.netname = strzone(Quest_Target(qu_seed[i]));
}

// How many of a job's guards are still about
float Quest_Guards(float tag, vector o)
{
	entity e;
	float n = 0;
	for (e = findfloat(world, qu_tag, tag); e; e = findfloat(e, qu_tag, tag))
		if (e.classname == "monster_waiting" || (e.classname == "enemy" && e.health > 0 && FlatDist(e.origin, o) < 700))
			n++;
	return n;
}

void Lost_Think()
{
	entity p = Player_Near(self.origin, 46);
	float i = self.qu_tag - 1;
	self.nextthink = time + 0.1;
	self.angles_y += 9;
	if (random() < 0.3)
		particle(self.origin + [crandom() * 12, crandom() * 12, 0], '0 0 2', 145, 1);
	if (!p)
		return;
	if (Quest_Guards(self.qu_tag, self.origin))
	{
		if (time > self.pain_finished)
			centerprint(p, "They aren't going to let you just take it");
		self.pain_finished = time + 4;
		return;
	}
	sound(p, CHAN_ITEM, "items/itembk2.wav", 1, ATTN_NORM);
	Quest_More(i, 1);
	remove(self);
}

void Lost_Make()
{
	self.classname = "questthing";
	setmodel(self, "progs/backpack.mdl");
	self.effects = EF_DIMLIGHT;
	self.drawflags = 6;
	self.abslight = 0.6;
	self.pvsflags = PVSF_IGNOREPVS;
	setorigin(self, self.origin - '0 0 20');
	self.qu_tag = ev_tag;
	self.think = Lost_Think;
	self.nextthink = time + 1;
}

float Quest_Monsters(float n)
{
	// whoever lives here
	entity e;
	float i = 0, mon = MON_ZOMBIE;
	for (e = findfloat(world, shuffle, SHUFFLE_MONSTER); e; e = findfloat(e, shuffle, SHUFFLE_MONSTER))
		if (e.qdc_mon && !e.qdc_lesser && !e.qu_tag && Rnd() * ++i < 1)
			mon = e.qdc_mon;
	return mon;
}

// A place for it, well away from everybody
float Quest_Spot()
{
	float n, to;
	for (n = 0; n < 40; n++)
	{
		to = Spot_Find('0 0 0', 0);
		if (to >= 0 && Shuffle_Room(Spot_At(to), Spot_At(to), 44) && !Player_Near(Spot_At(to), (n < 30) ? 1300 : 600))
			return to;
	}
	return -1;
}

void Quest_Lay(float i)
{
	float to, k, n;
	vector o;
	if (qu_put[i] || !open_n || delve_on || !qu_kind[i] || qu_have[i] >= qu_need[i] || qu_place[i] != place_num)
		return;
	qu_put[i] = TRUE;
	k = qu_kind[i];
	if (k != Q_BOUNTY && k != Q_FETCH && k != Q_RESCUE && k != Q_GEMS)
		return;
	Rnd_Seed(qu_seed[i] * 17 + place_num);
	for (n = (k == Q_GEMS) ? qu_need[i] - qu_have[i] : 1; n > 0; n--)
	{
		to = Quest_Spot();
		if (to < 0)
		{
			dprint("no room for a job\n");
			return;
		}
		o = Spot_At(to);
		Spot_Take(o, (k == Q_GEMS) ? 500 : 900);
		ev_tag = i + 1;
		if (k == Q_BOUNTY)
			Quest_Pack(o, Quest_Monsters(0), i + 1, TRUE, TRUE, 3);
		else if (k == Q_FETCH)
		{
			Shuffle_Spawn(o, Lost_Make);
			Quest_Pack(o, Quest_Monsters(0), i + 1, TRUE, FALSE, 3);
		}
		else if (k == Q_RESCUE)
		{
			Shuffle_Spawn(o, Captive_Make);
			Quest_Pack(o, Quest_Monsters(0), i + 1, TRUE, FALSE, 4);
		}
		else
		{
			wood_skip = TRUE;
			ev_gem = 0.6;
			Shuffle_Spawn(o - '0 0 26', Event_Vein).qu_tag = i + 1;
			wood_skip = FALSE;
			if (n % 2)
				Quest_Pack(o, Quest_Monsters(0), i + 1, FALSE, FALSE, 3);
		}
		ev_tag = 0;
	}
}

// ---------------------------------------------------------------------------
// Who has something that wants doing
// ---------------------------------------------------------------------------
// A parcel that this one gave you, for somebody else
float Quest_Carried(float i, entity f) { return qu_kind[i] == Q_PARCEL && qu_from[i] == place_num * 100 + f.qdc_kind; }
// The job they would talk about: one that is done before one that isn't (a parcel can come
// to somebody who is waiting for something else), and last a parcel they gave you to carry.
float Quest_Mine(entity f)
{
	float i, n = -1;
	for (i = 0; i < QUESTS; i++)
	{
		if (!qu_kind[i])
			continue;
		if (qu_town[i] == place_num && qu_who[i] == f.qdc_kind)
		{
			if (qu_have[i] >= qu_need[i])
				return i;
			n = i;
		}
		else if (n < 0 && Quest_Carried(i, f))
			n = i;
	}
	return n;
}

// Is it done, and theirs to pay for?
float Quest_Due(float i, entity f) { return i >= 0 && qu_have[i] >= qu_need[i] && qu_town[i] == place_num && qu_who[i] == f.qdc_kind; }

float Quest_Free()
{
	float i;
	for (i = 0; i < QUESTS; i++)
		if (!qu_kind[i])
			return i;
	return -1;
}

void Quest_Think_Of(entity f)
{
	float k, r = random(), to = place_num, dest = -1, who = 0;
	// Where they'd send you, and where they know somebody
	if (place_num == PLACE_TOWN)
	{
		to = (random() < 0.45) ? PLACE_TOWN : PLACE_WOODS;
		if (deeds & DEED_MARROW) { dest = PLACE_MARROW; who = (random() < 0.5) ? FOLK_REEVE : FOLK_WIDOW; }
	}
	else if (place_num == PLACE_MARROW)
	{
		to = (Lamps_Lit() >= 3 && random() < 0.5) ? PLACE_FAR : PLACE_WOODS;
		dest = PLACE_TOWN;
		who = (random() < 0.5) ? FOLK_ELDER : FOLK_MONK;
	}
	else if (place_num == PLACE_FELL) { dest = PLACE_TOWN; who = FOLK_ELDER; }
	else if (place_num == PLACE_CLINTS) { dest = PLACE_TOWN; who = (random() < 0.5) ? FOLK_MONK : FOLK_ELDER; }
	else if (place_num == PLACE_RIME) { dest = (random() < 0.5) ? PLACE_CLINTS : PLACE_MARROW; who = (dest == PLACE_CLINTS) ? FOLK_CUDDY + floor(random() * 3) : FOLK_WIDOW; }
	else if (place_num == PLACE_ASH) { dest = PLACE_RIME; who = (random() < 0.5) ? FOLK_CARVER : FOLK_SKALD; }
	else if (place_num == PLACE_PANS) { dest = PLACE_ASH; who = (random() < 0.5) ? FOLK_SMITH : FOLK_PRIEST; }
	else
		return;
	if (r < 0.2) k = Q_BOUNTY;
	else if (r < 0.38) k = Q_FETCH;
	else if (r < 0.56) k = Q_RESCUE;
	else if (r < 0.72) k = Q_HUNT;
	else if (r < 0.84) k = Q_DELVE;
	else if (r < 0.93) k = Q_PARCEL;
	else k = Q_GEMS;
	if (k == Q_PARCEL && dest < 0)
		k = Q_HUNT;
	if (k == Q_DELVE && to == PLACE_TOWN)
		to = PLACE_WOODS;
	if (k == Q_GEMS && (to < PLACE_FELL || to == PLACE_MARROW))
		k = Q_BOUNTY;
	f.qo_kind = k;
	f.qo_place = to;
	f.qo_seed = 1 + floor(random() * 9000);
	f.qo_need = (k == Q_HUNT) ? 16 + 4 * floor(random() * 4) : ((k == Q_GEMS) ? 4 : 1);
	f.qo_town = place_num;
	f.qo_who = f.qdc_kind;
	if (k == Q_PARCEL)
	{
		f.qo_town = dest;
		f.qo_who = who;
	}
}

float quests_begun;
void Quests_Begin()
{
	entity f, last = world;
	float n = 0;
	quests_begun = TRUE;
	for (f = find(world, classname, "townsfolk"); f; f = find(f, classname, "townsfolk"))
	{
		if (!Folk_Asks(f.qdc_kind) || f.qdc_kind == FOLK_ARCHER || (place_num == PLACE_MARROW && f.qdc_kind == FOLK_ANGLER) || Tavern_Kind(f.qdc_kind) || Quest_Mine(f) >= 0)
			continue;
		last = f;
		if (random() < 0.5 || cvar("qt_work"))
		{
			Quest_Think_Of(f);
			n++;
		}
	}
	if (!n && last)
		Quest_Think_Of(last);
}

// ---------------------------------------------------------------------------
// Talking about it. What the line in the window says, "" = there is none.
// ---------------------------------------------------------------------------
#define ROW_ASK 1
#define ROW_YES 2
#define ROW_PAY 3
#define ROW_HOW 4
#define ROW_DROP 5
// Are they the one to pay this hero? (Then they do, however much they would like to run)
float Quest_Owes(entity p, entity f)
{
	float i = Quest_Mine(f);
	return p.prize || Quest_Due(i, f);
}

string Quest_Row(entity p, entity f)
{
	float i = Quest_Mine(f);
	p.qu_row = 0;
	if (p.prize)
		p.qu_row = ROW_PAY;
	else if (i >= 0)
		p.qu_row = Quest_Due(i, f) ? ROW_PAY : ROW_HOW;
	else if (f.qo_kind)
		p.qu_row = ROW_ASK;
	if (p.qu_row == ROW_ASK) return "Have you any work?";
	if (p.qu_row == ROW_HOW) return (qu_kind[i] == Q_PARCEL) ? "About that parcel." : "About that job.";
	if (p.qu_row == ROW_PAY) return p.prize ? "About what I'm owed." : ((qu_kind[i] == Q_PARCEL) ? "This is for you." : "It's done.");
	return "";
}

void Quest_Say(entity p, entity f, string words, string row)
{
	if (clienttype(p) != CLIENTTYPE_REAL)
		return;
	Evt_Begin(EVT_TALK);
	WriteByte(MSG_MULTICAST, Folk_Who(f.qdc_kind));
	WriteByte(MSG_MULTICAST, 1);
	WriteString(MSG_MULTICAST, words);
	WriteString(MSG_MULTICAST, row);
	WriteString(MSG_MULTICAST, "");
	Evt_End(p);
}

void Quest_Pay(entity f, float i);
void Prize_Open(entity p);

// The line about work was picked
void Quest_Asked(entity p, entity f)
{
	float i = Quest_Mine(f), n;
	switch (p.qu_row)
	{
	case ROW_ASK:
		if (!f.qo_kind)
			break;
		if (Graft_Count(p) >= CORRUPT_PRICE && !Folk_Brave(f.qdc_kind) && (f.qdc_kind * 7 + f.qo_seed) % 3 == 0)
		{
			p.qu_row = 0;
			Quest_Say(p, f, "There was something. There isn't now. No offence. I'd only lie awake, thinking what I'd sent.", "");
			return;
		}
		if (Quest_Free() < 0)
		{
			p.qu_row = 0;
			Quest_Say(p, f, "You've three things on the go already. I can see them all on your face. Finish one.", "");
			return;
		}
		p.qu_row = ROW_YES;
		Quest_Say(p, f, Quest_Offer(f), "I'll do it.");
		return;
	case ROW_YES:
		n = Quest_Free();
		if (!f.qo_kind || n < 0)
			break;
		qu_kind[n] = f.qo_kind;
		qu_place[n] = f.qo_place;
		qu_need[n] = f.qo_need;
		qu_have[n] = (f.qo_kind == Q_PARCEL) ? 1 : 0;
		qu_town[n] = f.qo_town;
		qu_who[n] = f.qo_who;
		qu_seed[n] = f.qo_seed;
		qu_from[n] = place_num * 100 + f.qdc_kind;
		qu_put[n] = FALSE;
		f.qo_kind = 0;
		Quests_Write();
		Save_Soon();
		Quest_Lay(n);
		sound(p, CHAN_AUTO, "misc/talk.wav", 0.8, ATTN_NORM);
		if (party_size > 1)
			Team_Print(strcat("New work\n\n", Quest_Title(qu_kind[n], qu_seed[n])));
		Quest_Say(p, f, Quest_Yes(qu_seed[n]), Quest_Row(p, f));
		return;
	case ROW_PAY:
		if (p.prize)
		{
			Prize_Open(p);
			return;
		}
		if (!Quest_Due(i, f))
			break;
		Quest_Pay(f, i);
		return;
	case ROW_HOW:
		if (i < 0)
			break;
		p.qu_row = ROW_DROP;
		Quest_Say(p, f, strcat(Quest_Line(i), ". I haven't forgotten, if that's what you were hoping."), (qu_kind[i] == Q_PARCEL) ? "I can't take it. Here." : "I can't do it. Find somebody else.");
		return;
	case ROW_DROP:
		if (i < 0 || Quest_Due(i, f))
			break;
		qu_kind[i] = 0;
		Quests_Write();
		p.qu_row = 0;
		Quest_Say(p, f, "No. Well. I didn't really think anybody would. It's all right.", "");
		return;
	}
	Quest_Say(p, f, "Never mind that now.", Quest_Row(p, f));
}

// ---------------------------------------------------------------------------
// Being paid. It works like a shop with three things in it, where nothing costs anything
// and you may take one. Everybody has a counter of their own.
// ---------------------------------------------------------------------------
float Quest_Power(float place) { return Threat_Loot(Threat_Of(place, run_num, tier_num)) * 1.05; }

// Out of a few, the one that would do this hero the most good
entity Prize_Item(entity p, float weapon, float rarity)
{
	entity it = world, best = world;
	float i, g, bg = 0, tries;
	for (i = 0; i < 6; i++)
	{
		for (tries = 0; tries < 60; tries++)
		{
			it = Item_Create(Item_RandomBase(), rarity);
			if ((it.it_kind == SLOT_WEAPON) == weapon && (!weapon || Item_ForClass(it.it_base) == p.qdc_class || tries > 40))
				break;
			remove(it);
			it = world;
		}
		if (!it)
			continue;
		g = Inv_Gain(p, it);
		if (!best || g > bg)
		{
			if (best)
				remove(best);
			best = it;
			bg = g;
		}
		else
			remove(it);
	}
	return best;
}

void Prize_Clear(entity v)
{
	entity e, nx;
	for (e = find(world, classname, "shopitem"); e; e = nx)
	{
		nx = find(e, classname, "shopitem");
		if (e.owner == v)
			remove(e);
	}
	if (v.goalentity.prize == v)
		v.goalentity.prize = world;
	if (v.goalentity.shop == v)
		Shop_Close(v.goalentity);
	remove(v);
}

void Prize_Think()
{
	entity p = self.goalentity;
	self.nextthink = time + 0.2;
	if (p.classname != "player")
	{
		Prize_Clear(self);
		return;
	}
	if (p.shop == self && (FlatDist(p.origin, self.origin) > 170 || p.health <= 0))
	{
		Shop_Close(p);
		centerprint(p, "They'll keep it for you\nAsk anybody in this town who will talk");
	}
}

void Prize_Open(entity p)
{
	if (!p.prize || p.health <= 0)
		return;
	if (p.shop)
		Shop_Close(p);
	setorigin(p.prize, p.origin);
	p.qdc_asking = FALSE;
	p.shop = p.prize;
	Shop_Send(p, p.prize);
}

// Out of the town without having picked: the first thing, if there is room for it
void Prize_Leave()
{
	entity p, v;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if ((v = p.prize))
		{
			p.shop = v;
			Shop_Buy(p, 0);
		}
}

void Prize_Make(entity p, string from, float who, float place, float town, float hard, float seed)
{
	float old = item_power, r = random();
	entity v, oself = self, it;
	if (p.prize)
	{
		// Still not picked from the last one
		p.shop = p.prize;
		Shop_Buy(p, 0);
		if (p.prize)
			Prize_Clear(p.prize);
	}
	v = spawn();
	v.classname = "prize";
	v.qdc_kind = VENDOR_PRIZE;
	v.qu_tag = who;
	v.netname = strzone(from);
	v.message = strzone(Quest_Thanks(seed));
	v.goalentity = p;
	v.owner = world;
	v.think = Prize_Think;
	v.nextthink = time + 0.2;
	setorigin(v, p.origin);
	p.prize = v;
	self = v;
	item_power = Quest_Power(place);
	self.count = 0;
	// 1: a weapon or armour, good and to the point
	if (Legend_Roll(0.05 + hard * 0.04))
		it = Leg_May();
	else
		it = Prize_Item(p, random() < 0.4, (random() < 0.45 + hard * 0.3) ? RARITY_ACCURSED : RARITY_ENCHANTED);
	if (it)
		Shop_Add(it, 0);
	// 2: something small and bright, or something heavy
	if (r < 0.4)
		Shop_Add(Gem_Random(0.45 + hard * 0.2), 0);
	else if (r < 0.7)
		Shop_Add(Item_Create((random() < 0.5) ? ITEM_RING : ITEM_AMULET, (random() < 0.5 + hard * 0.3) ? RARITY_ACCURSED : RARITY_ENCHANTED), 0);
	else
		Shop_AddKind(SHOP_PURSE, "A Heavy Purse", "Count it later. Not in front of them.", 0);
	// 3: something else
	if (Quest_Favour(town) && (town != PLACE_TOWN || run_num) && !Marks_Have(Quest_Favour(town)) && random() < 0.55)
		Shop_AddKind(SHOP_FAVOUR, "A Word With The Traders", strcat("Whoever sells things in ", Quest_Town(town), "\nkeeps something under the counter\nfor you, from now on, and asks less"), 0);
	else if (Graft_Count(p) && random() < 0.35)
		Shop_AddKind(SHOP_CUT, "Steady Hands", "They take off the last thing you had\nsewn on, cleanly. It doesn't hurt", 0);
	else
		Shop_AddKind(SHOP_MYSTERY, "Whatever's In The Box", "They haven't looked.\nCould be anything. Even a legendary.", 0);
	item_power = old;
	self = oself;
}

void Quest_Pay(entity f, float i)
{
	entity p;
	float hard = (qu_kind[i] == Q_BOUNTY || qu_kind[i] == Q_RESCUE || qu_kind[i] == Q_DELVE);
	string from = Folk_Name(f.qdc_kind);
	float v = (qu_kind[i] == Q_PARCEL) ? 60 : 130 + hard * 60;
	v = v * Threat_Xp(Threat_Of(qu_place[i], run_num, tier_num), tier_num);
	qu_kind[i] = 0;
	Quests_Write();
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class)
		{
			Xp_Give(p, v);
			p.qdc_gold += 40 + floor(random() * 30) + hard * 30;
			Prize_Make(p, from, Folk_Who(f.qdc_kind), qu_place[i], place_num, hard, qu_seed[i]);
			sound(p, CHAN_AUTO, "misc/secret.wav", 0.7, ATTN_NORM);
			if (p.health > 0)
				Prize_Open(p);
		}
	Save_Soon();
}

// ---------------------------------------------------------------------------
// Everybody's list, and the marks on the map
// ---------------------------------------------------------------------------
#define QM_WORK 1             // somebody has work
#define QM_PAY 2              // somebody owes you
#define QM_GOAL 3             // it's here
#define QM_MAX 30
float qm_n, qm_ent[QM_MAX], qm_t[QM_MAX];
vector qm_o[QM_MAX];
void Quest_MarkAt(entity e, float t)
{
	if (qm_n >= QM_MAX)
		return;
	qm_ent[qm_n] = num_for_edict(e);
	qm_o[qm_n] = e.origin;
	qm_t[qm_n] = t;
	qm_n++;
}

float quest_next;
entity Call_Goal();        // calls.qc
void Quests_Frame()
{
	entity e, p;
	float i, n = 0, tag;
	string s = "";
	if (!qu_ready)
		Quests_Read();           // (indoors there was nothing to lay out)
	if (time < quest_next || level_ending)
		return;
	quest_next = time + 0.5;
	if (!quests_begun && time > 3)
		Quests_Begin();
	qm_n = 0;
	for (e = find(world, classname, "townsfolk"); e; e = find(e, classname, "townsfolk"))
	{
		i = Quest_Mine(e);
		if (Quest_Due(i, e))
			Quest_MarkAt(e, QM_PAY);
		else if (i < 0 && e.qo_kind)
			Quest_MarkAt(e, QM_WORK);
	}
	for (i = 0; i < QUESTS; i++)
	{
		if (!qu_kind[i])
			continue;
		n++;
		s = strcat(s, sprintf("%g.%g.%g ", qu_kind[i], qu_seed[i], qu_have[i]));
		if (qu_have[i] >= qu_need[i] || qu_place[i] != place_num)
			continue;
		tag = (qu_kind[i] == Q_BOUNTY) ? TAG_TARGET + 1 + i : i + 1;
		if (qu_kind[i] == Q_DELVE)
		{
			for (e = find(world, classname, "mouth"); e; e = find(e, classname, "mouth"))
				if (e.trap_state != 2)
					Quest_MarkAt(e, QM_GOAL);
		}
		else if (qu_kind[i] != Q_HUNT)
			for (e = findfloat(world, qu_tag, tag); e; e = findfloat(e, qu_tag, tag))
				if (e.classname == "questthing" || e.classname == "captive" || e.classname == "breakable" || tag > TAG_TARGET)
					Quest_MarkAt(e, QM_GOAL);
	}
	if ((e = Call_Goal()))
		Quest_MarkAt(e, QM_GOAL);
	for (i = 0; i < qm_n; i++)
		s = strcat(s, sprintf("%g:%g ", qm_ent[i], qm_t[i]));
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (clienttype(p) != CLIENTTYPE_REAL || (p.qu_told == s && time < p.qu_told_at + 4))
			continue;
		if (p.qu_told == s && !qm_n)
			continue;                 // nothing in it that moves
		if (p.qu_told != "")
			strunzone(p.qu_told);
		p.qu_told = strzone(s);
		p.qu_told_at = time;
		Evt_Begin(EVT_QUESTS);
		WriteByte(MSG_MULTICAST, n);
		for (i = 0; i < QUESTS; i++)
			if (qu_kind[i])
			{
				WriteByte(MSG_MULTICAST, qu_have[i] >= qu_need[i]);
				WriteString(MSG_MULTICAST, Quest_Title(qu_kind[i], qu_seed[i]));
				WriteString(MSG_MULTICAST, Quest_Line(i));
			}
		WriteByte(MSG_MULTICAST, qm_n);
		for (i = 0; i < qm_n; i++)
		{
			WriteByte(MSG_MULTICAST, qm_t[i]);
			WriteShort(MSG_MULTICAST, qm_ent[i]);
			vector o = qm_o[i];
			WriteCoord(MSG_MULTICAST, o_x);
			WriteCoord(MSG_MULTICAST, o_y);
			WriteCoord(MSG_MULTICAST, o_z);
		}
		Evt_End(p);
	}
}

// From Shuffle_Go, last of all
void Quests_Lay()
{
	float i;
	if (!qu_ready)
		Quests_Read();
	for (i = 0; i < QUESTS; i++)
		Quest_Lay(i);
}
