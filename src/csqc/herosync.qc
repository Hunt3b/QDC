// herosync.qc
// This computer's side of what src/ssqc/heroes.qc does: it tells the server whom we
// chose, hands them over in pieces, and writes down what comes back.
//
// Whom we chose is in the cvar qdc_hero as long as the game runs, and in qdc_last_hero.txt
// for the next time.

#define LAST_HERO "qdc_last_hero.txt"

void Hero_Choose(string id)
{
	registercvar("qdc_hero", "");
	if (id == "" || cvar_string("qdc_hero") == id)
		return;
	cvar_set("qdc_hero", id);
	File_Put(LAST_HERO, strcat(id, "\n"));
}

// "" if they aren't here any more
string Hero_Chosen()
{
	string id;
	registercvar("qdc_hero", "");
	id = cvar_string("qdc_hero");
	if (id == "")
		id = Block_Line(File_All(LAST_HERO), 0);
	return Hero_Slot(id) ? id : "";
}

float hero_said;                            // when we said whom we want
string hero_going;
void Hero_Hello()
{
	string id = Hero_Chosen(), b = Hero_Read(Hero_Slot(id)), here = "";
	float i;
	Hero_Choose(id);
	if (id == "")
		b = "";
	hero_said = cltime + ((id == "") ? 2 : 12);   // somebody without a hero may have an old one coming
	// Are we the server's own folder? It will find this there.
	for (i = 0; i < 12; i++)
		here = strcat(here, chr2str('a' + floor(random() * 25.99)));
	File_Put("qdc_here.txt", strcat(here, "\n"));
	sendevent("HeroHello", "ssssf", cvar_string("qdc_me"), id, (id == "") ? "" : Block_Word(b, 10), here, Block_Count(b));
}

// The cards with the classes keep out of the way for a moment
float Hero_OnTheWay() { return !hero_said || cltime < hero_said; }

void Hero_Asked()
{
	float i = readbyte();
	string id = readstring();
	if (!i)
	{
		if (hero_going)
			strunzone(hero_going);
		hero_going = strzone(Block_Pack(Hero_Read(Hero_Slot(id))));
	}
	sendevent("HeroUp", "ffs", i, ceil(strlen(hero_going) / HERO_PIECE), substring(hero_going, i * HERO_PIECE, HERO_PIECE));
}

string hero_arriving;
float hero_next;
void Hero_Piece()
{
	float i = readbyte(), n = readbyte(), mine = readbyte(), ok;
	string s = readstring(), b, id;
	if (!i)
	{
		hero_next = 0;
		b = s;
	}
	else
		b = strcat(hero_arriving, s);
	if (i != hero_next)
		return;
	if (hero_arriving)
		strunzone(hero_arriving);
	hero_arriving = strzone(b);
	hero_next++;
	sendevent("HeroGot", "f", i);
	if (hero_next < n)
		return;
	b = Block_Unpack(b);
	id = Block_Id(b);
	if (!mine && Old_Have(b))
		ok = TRUE;                          // from an old saved game, and we have them: they have moved on since
	else
	{
		ok = Hero_Store(b);
		if (ok && !mine)
			print(Block_Word(b, 10), ", level ", Block_Word(b, 9), strcat(" ", Hero_ClassName(stof(Block_Word(b, 2))), ", is on your title screen now, from the old saved game. To play them, leave and choose them there\n"));
	}
	if (ok && mine)
		Hero_Choose(id);
	sendevent("HeroHave", "sf", id, ok);
}
