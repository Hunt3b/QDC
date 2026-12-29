// delve.qc
// Random dungeons. Every trip, a few holes open in the country outside the
// towns, not where they were last time. Each goes down one, two or three floors
// that nobody has seen before, has a name and something odd about it, and has
// something at the bottom.
//
// A floor is an ordinary kit of rooms (generate.qc), smaller, laid out afresh.
// What tells the game which hole this is and how far down travels from map to
// map in the console variable qdc_delve: where it is, floor, floors, which hole,
// what is odd about it, its name.

void Quest_Delved();
float Spot_Find(vector o, float roam);
vector Spot_At(float i);
void Spot_Take(vector o, float r);
float Shuffle_Room(vector o, vector middle, float half);

string Delve_Called();
void Delve_Read()
{
	string s = cvar_string("qdc_delve");
	delve_on = delve_hall = FALSE;
	if (!Place_Cave(place_num))
		cvar_set("qdc_delve", "");
	else if (s != "" && tokenizebyseparator(s, "|") >= 6)
	{
		delve_on = TRUE;
		delve_from = stof(argv(0));
		delve_floor = stof(argv(1));
		delve_floors = stof(argv(2));
		delve_mouth = stof(argv(3));
		delve_mod = stof(argv(4));
		delve_name = strzone(argv(5));
	}
	else if (place_num == PLACE_MINE)
	{
		// The front door
		delve_on = TRUE;
		delve_from = PLACE_RIME;
		delve_floor = 1;
		delve_floors = 3;
		delve_mouth = -1;
		delve_mod = 0;
		delve_name = "The Long Want";
	}
	delve_hall = (delve_on && delve_floor >= delve_floors);
	// (not under the name of the console variable: this would set that too)
	localcmd(strcat("serverinfo qdc_hole \"", delve_on ? Delve_Called() : "", "\"\n"));
}

string Delve_Called()
{
	if (delve_mouth < 0)
		return strcat(delve_name, (delve_floor == 1) ? ": the Adit" : ((delve_floor == 2) ? ": the Drifts" : ": the Forge"));
	return (delve_floors > 1) ? strcat(delve_name, ", floor ", ftos(delve_floor), " of ", ftos(delve_floors)) : delve_name;
}

string Delve_Oddly(float m)
{
	switch (m)
	{
	case DELVE_FULL: return "It's packed down there";
	case DELVE_RICH: return "Somebody hid a good deal down there";
	case DELVE_OLD: return "Older than it ought to be, and worse";
	case DELVE_NAMED: return "Everybody down there has a name";
	}
	return "";
}

void Delve_Go(float kit, string s)
{
	cvar_set("qdc_delve", s);
	delve_go = TRUE;
	Level_Goto(kit, FALSE, 1.4);
}

// Through the way out of a floor. Returns where to go.
float Delve_Onward()
{
	if (delve_floor < delve_floors)
	{
		Team_Print(strcat(delve_name, "\n\nDown again. Floor ", ftos(delve_floor + 1), " of ", ftos(delve_floors)));
		cvar_set("qdc_delve", strcat(sprintf("%g|%g|%g|", delve_from, delve_floor + 1, delve_floors), sprintf("%g|%g|", delve_mouth, delve_mod), delve_name));
		delve_go = TRUE;
		return place_num;
	}
	Team_Print(strcat(delve_name, "\n\nThat was the bottom of it. Back up into the light"));
	if (delve_mouth >= 0)
		cvar_set("qdc_delved", ftos(cvar("qdc_delved") | pow(2, delve_mouth)));
	Quest_Delved();
	return delve_from;
}

// ---------------------------------------------------------------------------
// The holes
// ---------------------------------------------------------------------------
#define MOUTH_WAIT 13

void Mouth_Think()
{
	entity p = Player_Near(self.origin, 58);
	self.nextthink = time + 0.1;
	if (level_ending)
		return;
	if (Mon_AudienceAt(self.origin, 800) && random() < 0.5)
		particle(self.origin + [crandom() * 26, crandom() * 26, -10], '0 0 1.5', self.trap_state == 2 ? 6 : 145, 2);
	if (!p)
	{
		self.count = 0;
		self.trap_state = max(1, self.trap_state);
		return;
	}
	if (!self.trap_state || time < self.pain_finished)
		return;
	if (self.trap_state == 2)
	{
		self.pain_finished = time + 6;
		centerprint(p, strcat(self.message, "\n\nYou've been to the bottom of this one"));
		return;
	}
	if (!p.qdc_class || boss)
	{
		self.pain_finished = time + 3;
		centerprint(p, boss ? "It will not let you go" : "Choose a class first:\nclick one of the cards, or press 1 to 4");
		return;
	}
	self.count += 1;
	if (self.count == 1)
	{
		string odd = Delve_Oddly(self.dl_mod);
		centerprint(p, strcat(self.message, "\n", (self.dl_floors > 1) ? strcat(ftos(self.dl_floors), " floors down") : "It doesn't go far", (odd == "") ? "" : strcat("\n", odd), "\n\nstay here to go down"));
	}
	if (self.count < MOUTH_WAIT + 5)
		return;
	Team_Print(strcat("Down into ", self.message));
	sound(p, CHAN_AUTO, "doors/stndr1.wav", 0.8, ATTN_NONE);
	Delve_Go(self.qdc_to, strcat(sprintf("%g|1|%g|", place_num, self.dl_floors), sprintf("%g|%g|", self.dl_mouth, self.dl_mod), self.message));
}

string Delve_Name(float kit)
{
	float a = RndInt(8), b = RndInt(8);
	string who, what;
	tokenizebyseparator("Hob's|Widow Marl's|The Tallyman's|Saint Eddow's|Nobody's|The Drowned Lord's|Old Teller's|The Ninth Son's", "|");
	who = argv(a);
	switch (kit)
	{
	case PLACE_MINE: tokenizebyseparator("Folly|Shaft|Reward|Diggings|Wages|Short Cut|Last Level|Seam", "|"); break;
	case PLACE_COLD: tokenizebyseparator("Icehouse|Crevasse|Long Sleep|Shelter|Cold Store|Slide|White Room|Mistake", "|"); break;
	case PLACE_SALT: tokenizebyseparator("Cellar|Brine Pit|Bilge|Salt Stair|Cistern|Locker|Low Tide|Pantry", "|"); break;
	case PLACE_UNDER: tokenizebyseparator("Oubliette|Cellars|Well|Kennels|Confession|Undercroft|Bad Cells|Sump", "|"); break;
	case PLACE_CHAPEL: tokenizebyseparator("Font|Cistern|Baptism|Low Church|Sluice|Weeping Room|Vestry|Drain", "|"); break;
	case PLACE_PITS: tokenizebyseparator("Kiln|Burnt Cellar|Smokehouse|Oven|Ash Pit|Clamp|Black Room|Supper", "|"); break;
	default: tokenizebyseparator("Barrow|Hole|Long Home|Rest|Vault|Bone Room|Inheritance|Doorstep", "|");
	}
	what = argv(b);
	return strcat(who, " ", what);
}

// Which kits there are under each country
float Delve_Kit(float place)
{
	float r = RndInt(3);
	switch (place)
	{
	case PLACE_WOODS: return (r == 0) ? PLACE_BARROW : ((r == 1) ? PLACE_CHAPEL : PLACE_PITS);
	case PLACE_FAR: return (r == 0) ? PLACE_CHAPEL : PLACE_SALT;
	case PLACE_FELL: return (r == 0) ? PLACE_CHAPEL : PLACE_BARROW;
	case PLACE_CLINTS: return (r == 0) ? PLACE_BARROW : ((r == 1) ? PLACE_CHAPEL : PLACE_MINE);
	case PLACE_RIME: return (r == 0) ? PLACE_MINE : PLACE_COLD;
	case PLACE_ASH: return (r == 0) ? PLACE_PITS : PLACE_UNDER;
	}
	return (r == 0) ? PLACE_MINE : PLACE_SALT;
}

float mouth_n;
void Delve_Mouth(vector o)
{
	entity e = spawn(), a;
	float i;
	e.classname = "mouth";
	e.dl_mouth = mouth_n++;
	e.qdc_to = Delve_Kit(place_num);
	i = Rnd();
	e.dl_floors = (i < 0.42) ? 1 : ((i < 0.8) ? 2 : 3);
	e.dl_mod = (Rnd() < 0.6) ? 1 + RndInt(DELVES - 1) : 0;
	e.message = strzone(Delve_Name(e.qdc_to));
	setmodel(e, (e.qdc_to == PLACE_MINE || e.qdc_to == PLACE_COLD || e.qdc_to == PLACE_SALT) ? "progs/qdc_delve2.mdl" : "progs/qdc_delve1.mdl");
	e.angles_y = 270;              // the way in is on the side you come from
	e.solid = SOLID_NOT;
	e.pvsflags = PVSF_IGNOREPVS;
	e.drawflags = 6;
	e.abslight = 0.16;
	e.effects = EF_DIMLIGHT;
	setorigin(e, o - '0 0 25');
	e.trap_state = (came_from == DELVE_CAME + e.dl_mouth) ? 0 : 1;
	if (cvar("qdc_delved") & pow(2, e.dl_mouth))
	{
		e.trap_state = 2;
		e.effects = 0;
	}
	e.pain_finished = time + 4;
	e.think = Mouth_Think;
	e.nextthink = time + 1;
	for (i = 0; i < 4; i++)            // where you stand when you come back up
	{
		a = spawn();
		a.qdc_to = DELVE_CAME + e.dl_mouth;
		setorigin(a, o + [(i - 1.5) * 38, -92, 2]);
		a.classname = "arrive";
	}
}

// From Shuffle_Go: this trip's
void Delve_Mouths(float n)
{
	float i, to;
	for (i = 0; i < n; i++)
	{
		to = Spot_Find('0 0 0', 0);
		if (to < 0 || !Shuffle_Room(Spot_At(to), Spot_At(to), 60) || !Shuffle_Room(Spot_At(to) - '0 92 0', Spot_At(to), 60))
			continue;
		Spot_Take(Spot_At(to), 900);
		Delve_Mouth(Spot_At(to));
	}
}

// ---------------------------------------------------------------------------
// The bottom floor's hall, when it is one of these: something from horrors.qc, the
// size of the place, that stamps
// ---------------------------------------------------------------------------
void Delve_Sizes(entity b)
{
	b.health = b.health * 0.42;
	b.hz_small = TRUE;
}

void Delve_Spoils(vector o)
{
	Hoard_Rise(o, HOARD_DEEP);
	float i, n = 2 + delve_floors + (delve_mod == DELVE_RICH) * 2;
	for (i = 0; i < n; i++)
		Loot_EnemyDrop(o + [crandom() * 110, crandom() * 60, 16], 1, 0);
	Loot_Item(o + '40 0 16', Legend_Roll(0.05 * delve_floors + (delve_mod == DELVE_OLD) * 0.08) ? RARITY_LEGENDARY : RARITY_ACCURSED);
	Loot_Drop(Gem_Random(0.3 + delve_floors * 0.1), o + '-40 0 16');
	Loot_Spawn(LOOT_GOLD, o + '0 40 16', 80 * delve_floors);
}
