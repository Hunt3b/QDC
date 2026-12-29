// heroes.qc
// Heroes come and go with their players. Everybody's own lie on their own computer
// (shared/herofile.qc). When somebody joins, their game is asked for the hero they
// chose; while they play, the hero goes back to them every quarter of a minute and
// whenever something is picked up, put down, bought or put away.
//
// It travels in pieces of a few hundred letters, no more than a few at a time: what
// waits to be sent to a player far away has only so much room. Their game says when it
// has a piece, and when the whole is written. (Their side: csqc/herosync.qc.)
//
// Whoever plays out of the same folder as the server, and that is the host, needs none
// of this: their files are simply written. So nothing is lost when the host quits.
//
// What a friend may not have had yet when they or the host went is in qdc_left.txt. If they
// come back with an older one, they get that instead.

#define LEFT_FILE "qdc_left.txt"
#define LEFT_MOST 16
#define HERO_ATONCE 4                      // pieces under way
#define HERO_PATIENCE 40                   // seconds

void Save_Soon();
.string hero_me;                 // the number of their game: whose the heroes from before are
.string hero_was;                // as last saved
.float hero_count;               // how often that has been
.float hero_local;               // same folder
.float hero_coming;              // we are waiting for them to arrive, since then
.float hero_hello;               // their game has spoken
// on its way in
.string hero_in, hero_want;
.float hero_inn, hero_ingot;
// on its way out
.string hero_out, hero_outid;
.float hero_outn, hero_outnext, hero_outgot, hero_outmine, hero_outat;
.float hero_late;                // something newer should follow it
.float hero_warned;
// old ones
.float hero_moving;              // 1 to 5: which part of an old hero they are being given
.float hero_moved;               // how many they have been given
.string hero_pick;               // whom they chose on the title screen

entity Save_Player(string id)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.save_id == id && id != "")
			return p;
	return world;
}

// The whole hero but for how often they have been saved
string Save_Hero(entity p)
{
	string s = strcat("H|", p.save_id, sprintf("|%g|%g|%g|", p.qdc_class, p.qdc_gold, p.qdc_potions), sprintf("%g|%g|%g|", p.qdc_rockets, p.qdc_nails, p.qdc_kills));
	s = strcat(s, ftos(p.qdc_runs), "|", ftos(p.xp_level), "|", strreplace("|", "", p.hero_name), "\n");
	return strcat(s, Hero_Save(p), Graft_Save(p), Aside_Save(p), Stash_Save(p), Pack_Save(p), "E\n");
}

string Hero_Counted(string b, float n)
{
	float at = strstrofs(b, "\n", 0) + 1;
	return strcat(substring(b, 0, at), "V|", ftos(n), "\n", substring(b, at, -1));
}

// ---------------------------------------------------------------------------
// To them
// ---------------------------------------------------------------------------

void Hero_Piece(entity p, float i)
{
	Evt_Begin(EVT_HERO);
	WriteByte(MSG_MULTICAST, i);
	WriteByte(MSG_MULTICAST, p.hero_outn);
	WriteByte(MSG_MULTICAST, p.hero_outmine);
	WriteString(MSG_MULTICAST, substring(p.hero_out, i * HERO_PIECE, HERO_PIECE));
	Evt_End(p);
}

// mine: the one they are playing. Otherwise one from an old saved game, which must never
// be written over the same one if they have it already.
void Hero_Ship(entity p, string b, float mine)
{
	p.hero_out = Block_Pack(b);
	p.hero_outid = Block_Id(b);
	p.hero_outn = ceil(strlen(p.hero_out) / HERO_PIECE);
	p.hero_outmine = mine;
	p.hero_outnext = p.hero_outgot = 0;
	p.hero_outat = time;
	if (p.hero_outn > 250)
	{
		p.hero_outn = 0;
		dprint("a hero too large to send\n");
	}
}

void Hero_Pump(entity p)
{
	if (!p.hero_outn)
		return;
	if (time > p.hero_outat + HERO_PATIENCE)       // it got lost: from the beginning
		p.hero_outnext = p.hero_outgot = 0, p.hero_outat = time;
	while (p.hero_outnext < p.hero_outn && p.hero_outnext < p.hero_outgot + HERO_ATONCE)
	{
		Hero_Piece(p, p.hero_outnext);
		p.hero_outnext++;
	}
}

string left_all;
float left_read;
void Left_Put(string b, string id)          // b "" only reads it, or takes that one out
{
	float at, n = 0, i = 0;
	if (!left_read)
	{
		left_read = TRUE;
		left_all = File_All(LEFT_FILE);
	}
	left_all = strcat(Block_Cut(left_all, id), b);
	while ((i = strstrofs(left_all, "\nE\n", i)) >= 0)
	{
		i += 3;
		n++;
	}
	for (; n > LEFT_MOST; n--)
	{
		at = strstrofs(left_all, "\nE\n", 0) + 3;
		left_all = substring(left_all, at, -1);
	}
}
string Left_Get(string id)
{
	Left_Put("", "");
	return Block_Get(left_all, id);
}

string Hero_NewId()
{
	float i;
	string s = "";
	for (i = 0; i < 14; i++)
		s = strcat(s, chr2str('a' + floor(random() * 25.99)));
	return s;
}

void Hero_Warn(entity p)
{
	if (time < p.hero_warned)
		return;
	p.hero_warned = time + 60;
	sprint(p, "Your hero could not be saved on your computer. Is the disk full, or the folder read-only?\n");
}

// "" if there is nothing new. Otherwise it has been given a number, and goes out.
string Hero_SaveOne(entity p)
{
	string b;
	if (!p.qdc_class || !p.hero_hello || p.hero_coming || p.hero_moving || clienttype(p) != CLIENTTYPE_REAL)
		return "";
	if (p.save_id == "")                    // somebody new, from one of the shrines
	{
		p.save_id = Hero_NewId();
		p.hero_name = Name_Plain(p.netname) ? Class_Name(p.qdc_class) : p.netname;
		if (p.hero_local)
			stuffcmd(p, strcat("qdc_adopt ", p.save_id, "\n"));
	}
	b = Save_Hero(p);
	if (b == p.hero_was)
		return "";
	if (!p.hero_local && p.hero_outn)
	{
		p.hero_late = TRUE;                 // when the last one has arrived
		b = Hero_Counted(b, p.hero_count + 1);
		return b;
	}
	p.hero_count++;
	p.hero_was = b;
	b = Hero_Counted(b, p.hero_count);
	if (!p.hero_local)
	{
		Hero_Ship(p, b, TRUE);
		return b;
	}
	if (!Hero_Store(b))
	{
		p.hero_was = "";
		Hero_Warn(p);
	}
	return "";
}

void Heroes_Save()
{
	entity p;
	string b;
	float any = FALSE;
	if (level_restart && level_ending)
		return;                             // they are about to be what they were
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		b = Hero_SaveOne(p);
		if (b == "")
			continue;
		Left_Put(b, p.save_id);
		any = TRUE;
	}
	if (any)
		File_Put(LEFT_FILE, left_all);
}

// ---------------------------------------------------------------------------
// From them
// ---------------------------------------------------------------------------

// This player is now that hero
float Hero_Become(entity p, string b)
{
	entity e, nx, oself = self;
	float f, fresh, c;
	string id = Block_Id(b);
	if (!Block_Good(b))
		return FALSE;
	if (Save_Player(id) && Save_Player(id) != p)
	{
		centerprint(p, "That hero is here already.\nChoose a class, or join again with another");
		return FALSE;
	}
	for (e = find(world, classname, "invitem"); e; e = nx)
	{
		nx = find(e, classname, "invitem");
		if (e.owner == p)
			remove(e);
	}
	Stash_Clear(p);
	Aside_Clear(p);
	if (p.shop)
		Shop_Close(p);
	for (f = 0; f < PLACES; f++)
		p.gr_k[f] = p.gr_g[f] = 0;
	tokenizebyseparator(Block_Line(b, 0), "|");
	p.save_id = id;
	parm1 = c = stof(argv(2));
	parm2 = stof(argv(3));
	parm3 = stof(argv(4));
	parm4 = stof(argv(5));
	parm5 = stof(argv(6));
	parm6 = stof(argv(7));
	parm7 = run_num;                       // how often it has been beaten belongs to the campaign
	fresh = (stof(argv(9)) <= 1);
	p.hero_name = argv(10);
	p.hero_count = Block_Count(b);
	p.hero_was = "";
	f = strstrofs(b, "\n", 0) + 1;
	parm_string = substring(b, f, strlen(b) - f - 2);
	self = p;
	if (fresh && !Block_Owns(b))           // has never owned a thing
	{
		p.qdc_class = c;
		Class_GiveStarter(p);
	}
	Hero_FromParms();
	Player_Respawn();
	self = oself;
	Inv_Changed(p);
	// What the others see over them, if they never set a name of their own. It stays with the
	// connection, so whoever gets another hero, or a new name for this one, gets it again.
	if (Name_Plain(p.netname) || p.netname == infokey(p, "qdc_called"))
	{
		string call = (p.hero_name == Class_Name(p.qdc_class) || Name_Plain(p.hero_name)) ? "player" : p.hero_name;
		if (call != "player" || !Name_Plain(p.netname))
			forceinfokey(p, "name", call);
		forceinfokey(p, "qdc_called", (call == "player") ? "" : call);
	}
	stuffcmd(p, strcat("qdc_adopt ", id, "\n"));
	centerprint(p, strcat(p.hero_name, "\n\nLevel ", ftos(p.xp_level), " ", Class_Name(p.qdc_class)));
	return TRUE;
}

void Hero_AskPiece(entity p, float i)
{
	Evt_Begin(EVT_HEROASK);
	WriteByte(MSG_MULTICAST, i);
	WriteString(MSG_MULTICAST, p.hero_want);
	Evt_End(p);
}

// Whom they chose, or whoever was waiting for them here
void Hero_Fetch(entity p, string id)
{
	string b;
	if (id == "")
	{
		p.hero_coming = 0;                  // nobody: they pick a class in the town
		return;
	}
	if (p.hero_local)
	{
		p.hero_coming = 0;
		b = Hero_Read(Hero_Slot(id));
		if (b != "")
			Hero_Become(p, b);
		return;
	}
	p.hero_coming = time;
	p.hero_want = id;
	p.hero_in = "";
	p.hero_inn = p.hero_ingot = 0;
	Hero_AskPiece(p, 0);
}

// Back after a crash, and the game here hasn't noticed yet that they had gone: the old
// one leaves, or they would stand in front of their own ghost for a minute.
void Hero_Return(entity p, string id)
{
	entity old = Save_Player(id);
	if (!old || old == p || old == edict_num(1))
		return;
	Save_Write();                           // what it had goes to the ones waiting here
	old.save_id = "";
	sprint(old, "Your hero has joined from somewhere else\n");
	dropclient(old);
}

// A piece of theirs. (Called by their game: sendevent, csqc/herosync.qc)
void CSEv_HeroUp_ffs(float i, float n, string s)
{
	entity p = self;
	string b, left;
	if (!p.hero_coming || p.hero_local || p.hero_moving || i != p.hero_ingot || strlen(s) > HERO_PIECE)
		return;
	if (!n)
	{
		p.hero_coming = 0;                  // they haven't got that one after all
		return;
	}
	if (!i)
		p.hero_inn = n;
	p.hero_coming = time;
	p.hero_in = strcat(p.hero_in, s);
	p.hero_ingot = i + 1;
	if (p.hero_ingot < p.hero_inn)
	{
		Hero_AskPiece(p, p.hero_ingot);     // one by one: there is room for 1400 letters on this way, and more end the game for them
		return;
	}
	b = Block_Unpack(p.hero_in);
	p.hero_in = "";
	p.hero_coming = 0;
	if (Block_Id(b) != p.hero_want)
		return;
	Hero_Return(p, p.hero_want);
	left = Left_Get(p.hero_want);
	if (Block_Good(left) && Block_Count(left) > Block_Count(b))
		b = Block_Named(left, Block_Word(b, 10));     // they went before this reached them. (They may have a new name since.)
	if (Hero_Become(p, b))
		Save_Soon();
	else if (!Block_Good(b))
		centerprint(p, "Your hero could not be read");
}

// ---------------------------------------------------------------------------
// Heroes from before round 42: they were all here, and go home one by one
// ---------------------------------------------------------------------------

// Up to round 50 some never arrived: their player had another with the same number, and that
// was taken for them. The copy of the old saved game still has them, so everybody is offered
// theirs once more. (Whose game has them already says so: Old_Have.)
#define OFFERED "qdc_offered.txt"
string Old_Again(string me)
{
	string b;
	if (me == cvar_string("qdc_me"))        // the host's, or a game out of a copy of the host's folder
		return "";
	b = Old_Copied(me);
	return (b == "" || strstrofs(File_All(OFFERED), strcat(Block_Id(Old_Tag(b)), "\n"), 0) >= 0) ? "" : b;
}

void Hero_Moving(entity p)
{
	string b = Block_Get(File_All(OLD_HEROES), p.hero_me), one;
	float again = (b == "");
	b = Old_Tag(again ? Old_Again(p.hero_me) : b);
	while (p.hero_moving <= 5)
	{
		one = Old_Hero(b, p.hero_moving - 1);
		if (one != "")
		{
			if (!p.hero_local)
			{
				Hero_Ship(p, one, FALSE);
				return;                     // Hero_Have goes on with the next
			}
			if (!Hero_Slot(Block_Id(one)) && !Hero_Store(one))
			{
				Hero_Warn(p);
				p.hero_moving = 0;
				Hero_Fetch(p, p.hero_pick);
				return;
			}
			p.hero_moved++;
		}
		p.hero_moving++;
	}
	// They have them all
	p.hero_moving = 0;
	one = Old_Hero(b, 0);
	if (!again)
	{
		Old_Done(p.hero_me);
		bprint(p.netname, "'s heroes from the old saved game are on their own computer now\n");
	}
	if (b != "")
		File_Put(OFFERED, strcat(File_All(OFFERED), Block_Id(b), "\n"));
	if (!p.qdc_class)
	{
		if (p.hero_pick != "")
			Hero_Fetch(p, p.hero_pick);
		else
			Hero_Fetch(p, Block_Id(one));
	}
}

void CSEv_HeroGot_f(float i)
{
	self.hero_outgot = max(self.hero_outgot, i + 1);
	self.hero_outat = time;
}

// It is written (or not)
void CSEv_HeroHave_sf(string id, float ok)
{
	if (id != self.hero_outid || !self.hero_outn)
		return;
	self.hero_outn = 0;
	self.hero_out = "";
	if (!self.hero_moving)
	{
		if (!ok)
		{
			self.hero_was = "";
			Hero_Warn(self);
		}
		if (self.hero_late)
		{
			self.hero_late = FALSE;
			Save_Soon();
		}
		return;
	}
	if (!ok)
	{
		self.hero_moving = 0;               // they stay here until next time
		Hero_Warn(self);
		if (!self.qdc_class)
			Hero_Fetch(self, self.hero_pick);
		return;
	}
	self.hero_moved++;
	self.hero_moving++;
	Hero_Moving(self);
}

string Old_List()
{
	string all = File_All(OLD_HEROES), s = "", b;
	float n = 0;
	while (all != "" && (b = Block_Get(all, Block_Id(all))) != "")
	{
		all = Block_Cut(all, Block_Id(b));
		s = strcat(s, sprintf("%g: level %s %s", ++n, Block_Word(b, 9), Hero_ClassName(stof(Block_Word(b, 2)))), ", ", Block_Word(b, 10), "\n");
	}
	return s;
}

// Somebody has a new computer, so their number is another one: the host says which is
// theirs. "cmd qdc_waiting" lists them, "cmd qdc_handover 2 Dave" gives him the second.
void Hero_Handover(entity host, float n, string whom)
{
	string all = File_All(OLD_HEROES), id = "";
	entity p, who = world;
	if (host != edict_num(1))
		return;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (whom != "" && strstrofs(strtolower(p.netname), strtolower(whom), 0) >= 0)
			who = p;
	while (n-- > 0 && all != "")
	{
		id = Block_Id(all);
		all = Block_Cut(all, id);
		if (Block_Id(all) == id)
			return;
	}
	if (!who || id == "" || n >= 0)
	{
		sprint(host, strcat("Waiting here:\n", Old_List(), "cmd qdc_handover <number> <player> gives one to somebody who is here\n"));
		return;
	}
	if (who.hero_moving || who.hero_coming || who.hero_outn || !who.hero_hello)
	{
		sprint(host, "Their game is busy. Try again in a moment\n");
		return;
	}
	who.hero_me = id;
	who.hero_moving = 1;
	who.hero_moved = 0;
	Hero_Moving(who);
}

// ---------------------------------------------------------------------------

// The first word from their game, on every map
void CSEv_HeroHello_ssssf(string me, string id, string name, string here, float count)
{
	entity p = self;
	if (p.hero_hello || place_num == PLACE_TITLE || p.classname != "player")
		return;
	p.hero_hello = TRUE;
	p.hero_me = me;
	p.hero_pick = id;
	p.hero_local = (here != "" && File_All("qdc_here.txt") == strcat(here, "\n"));
	if (p.qdc_class && !Save_Player(id))
	{
		p.save_id = id;                     // they came along from the last map
		p.hero_name = name;
		p.hero_count = count;
	}
	Old_Split();
	if (Block_Get(File_All(OLD_HEROES), me) != "" || (!p.hero_local && Old_Again(me) != ""))
	{
		p.hero_moving = 1;
		Hero_Moving(p);
		return;
	}
	if (p.qdc_class)
		return;
	Hero_Fetch(p, id);
	if (p != edict_num(1) && File_All(OLD_HEROES) != "" && (me == cvar_string("qdc_me") || Old_Copied(me) == ""))
		sprint(edict_num(1), strcat("Some heroes from before round 42 are still waiting here. If one is ", p.netname, "'s, open the console and type: cmd qdc_waiting\n"));
}

void Heroes_Frame()
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		Hero_Pump(p);
		if (p.hero_coming && time > p.hero_coming + HERO_PATIENCE)
			Hero_Fetch(p, p.hero_want);     // ask again
	}
}

void Hero_Blank(entity p)                   // somebody else sits here now
{
	p.save_id = p.hero_name = p.hero_me = p.hero_was = p.hero_in = p.hero_want = p.hero_out = p.hero_outid = p.hero_pick = "";
	p.hero_count = p.hero_local = p.hero_coming = p.hero_hello = p.hero_outn = p.hero_late = p.hero_warned = p.hero_moving = p.hero_moved = 0;
}

// Picking a class is for those who have no hero, and none on the way
float Hero_Expected(entity p) { return p.hero_coming || p.hero_moving; }
