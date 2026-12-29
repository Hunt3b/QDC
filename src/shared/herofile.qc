// herofile.qc
// Heroes as text, for the server (src/ssqc/heroes.qc) and for everybody's own game
// (src/csqc/select.qc, herosync.qc). Every player's heroes lie on their own computer, in
// qdc/data: qdc_hero1.txt and up. After a first line that says what it is comes a block:
//
//   H|id|class|gold|potions|rockets|nails|kills|runs|level|name
//   V|how many times it has been saved: the higher of two is the newer
//   S|level|experience|skills...      G|a graft      T|something in the chest
//   and a line for everything in the pack (Item_Save, ssqc/campaign.qc)
//   E
//
// Up to round 41 they were all in the host's saved game. Old_Split takes them out of it,
// and they wait in qdc_old_heroes.txt until whoever they belong to has them.

#define HERO_FILES 24
#define HERO_HEAD "QDC hero 1\n"
#define SAVE_FILE "qdc_save.txt"
#define OLD_HEROES "qdc_old_heroes.txt"
#define SAVE_BEFORE "qdc_save_before42"

string File_All(string name)
{
	float f = fopen(name, FILE_READ);
	string s, all = "";
	if (f < 0)
		return "";
	while ((s = fgets(f)))
		all = strcat(all, s, "\n");
	fclose(f);
	return all;
}

// Written, and read again to see that it is there
float File_Put(string name, string all)
{
	float f = fopen(name, FILE_WRITE);
	if (f < 0)
		return FALSE;
	fputs(f, all);
	fclose(f);
	return File_All(name) == all;
}

// ---------------------------------------------------------------------------
// Blocks: the one of this hero in a text with any number of them ("" = isn't there)

float bl_from, bl_to;
float Block_Find(string all, string id)
{
	string key = strcat("H|", id, "|");
	bl_from = (substring(all, 0, strlen(key)) == key) ? 0 : strstrofs(all, strcat("\n", key), 0) + 1;
	if (id == "" || (!bl_from && substring(all, 0, strlen(key)) != key))
		return FALSE;
	bl_to = strstrofs(all, "\nE\n", bl_from);
	if (bl_to < 0)
		return FALSE;
	bl_to += 3;
	return TRUE;
}
string Block_Get(string all, string id) { return Block_Find(all, id) ? substring(all, bl_from, bl_to - bl_from) : ""; }
string Block_Cut(string all, string id) { return Block_Find(all, id) ? strcat(substring(all, 0, bl_from), substring(all, bl_to, -1)) : all; }

string Block_Line(string b, float n)
{
	float at = 0, to;
	while (n-- > 0)
	{
		at = strstrofs(b, "\n", at) + 1;
		if (!at)
			return "";
	}
	to = strstrofs(b, "\n", at);
	return substring(b, at, (to < 0) ? -1 : to - at);
}

// One word of its first line
string Block_Word(string b, float n)
{
	tokenizebyseparator(Block_Line(b, 0), "|");
	return argv(n);
}
string Block_Id(string b) { return Block_Word(b, 1); }

float Block_Count(string b)
{
	float at = strstrofs(b, "\nV|", 0);
	return (at < 0) ? 0 : stof(substring(b, at + 3, 12));
}

string Block_Named(string b, string name)   // the same hero, called something else
{
	string h = "";
	float i;
	tokenizebyseparator(Block_Line(b, 0), "|");
	for (i = 0; i < 10; i++)
		h = strcat(h, argv(i), "|");
	return strcat(h, name, substring(b, strstrofs(b, "\n", 0), -1));
}

string Block_Newer(string b)                // counted as saved once more
{
	float at = strstrofs(b, "\nV|", 0), to;
	if (at < 0)
		return b;
	to = strstrofs(b, "\n", at + 1);
	return strcat(substring(b, 0, at + 3), ftos(Block_Count(b) + 1), substring(b, to, -1));
}

float Block_Owns(string b)                  // is there anything in the pack?
{
	float at = 0, c;
	while ((at = strstrofs(b, "\n", at) + 1))
	{
		c = str2chr(b, at);
		if (c >= '0' && c <= '9')
			return TRUE;
	}
	return FALSE;
}

// For the way: most of what there is to say about a thing is that it hasn't got something
#define NOUGHTS "|0|0|0|0|0|0|0|0"
// (Line by line: strreplace gives back no more than a few thousand letters.)
string Block_Swap(string b, float pack)
{
	float at = 0, to, len = strlen(b);
	string l, all = "";
	while (at < len)
	{
		to = strstrofs(b, "\n", at);
		to = (to < 0) ? len : to + 1;
		l = substring(b, at, to - at);
		at = to;
		if (pack)
		{
			l = strreplace("~", "-", strreplace("`", "'", l));      // nobody's name may have these
			l = strreplace("|0|0|0", "`", strreplace(NOUGHTS, "~", l));
		}
		else
			l = strreplace("~", NOUGHTS, strreplace("`", "|0|0|0", l));
		all = strcat(all, l);
	}
	return all;
}
string Block_Pack(string b) { return Block_Swap(b, TRUE); }
string Block_Unpack(string b) { return Block_Swap(b, FALSE); }

// A whole hero, with an end to it
float Block_Good(string b)
{
	float n = tokenizebyseparator(Block_Line(b, 0), "|");
	if (n < 11 || argv(0) != "H" || argv(1) == "")
		return FALSE;
	n = stof(argv(2));
	return n >= 1 && n <= 4 && substring(b, -3, 3) == "\nE\n";
}

// ---------------------------------------------------------------------------
// The files

string Hero_File(float n) { return sprintf("qdc_hero%g.txt", n); }
string Hero_Backup(float n, float older) { return sprintf(older ? "qdc_hero%g_backup2.txt" : "qdc_hero%g_backup.txt", n); }

string Hero_BlockOf(string name)
{
	string s = File_All(name);
	if (substring(s, 0, strlen(HERO_HEAD)) != HERO_HEAD)
		return "";
	s = substring(s, strlen(HERO_HEAD), -1);
	return Block_Good(s) ? s : "";
}

// What is in it. One that is damaged is mended from its copy; an empty one is nobody.
string Hero_Read(float n)
{
	string b = Hero_BlockOf(Hero_File(n)), all;
	float i;
	if (b != "")
		return b;
	all = File_All(Hero_File(n));
	if (all == "")
		return "";
	for (i = 0; i < 2; i++)
	{
		b = Hero_BlockOf(Hero_Backup(n, i));
		if (b != "")
		{
			File_Put(sprintf("qdc_hero%g_damaged.txt", n), all);
			File_Put(Hero_File(n), strcat(HERO_HEAD, b));
			return b;
		}
	}
	return "";
}

float hero_last;                            // most of the time it is the same one again
float Hero_Slot(string id)                  // 0 = isn't here
{
	float n;
	if (id == "")
		return 0;
	if (hero_last && Block_Id(Hero_Read(hero_last)) == id)
		return hero_last;
	for (n = 1; n <= HERO_FILES; n++)
		if (Block_Id(Hero_Read(n)) == id)
			return hero_last = n;
	return 0;
}

float Hero_Room()                           // a number nobody has
{
	float n;
	for (n = 1; n <= HERO_FILES; n++)
		if (File_All(Hero_File(n)) == "")
			return n;
	return 0;
}

// Put it where it belongs. The first time in every session what was there is kept.
float Hero_Store(string b)
{
	string id = Block_Id(b), was;
	float n = Hero_Slot(id);
	if (!Block_Good(b))
		return FALSE;
	registercvar("qdc_backed", "");
	if (!n)
		n = Hero_Room();
	else if (strstrofs(cvar_string("qdc_backed"), strcat(" ", id, " "), 0) < 0)
	{
		was = File_All(Hero_Backup(n, FALSE));
		if (was != "")
			File_Put(Hero_Backup(n, TRUE), was);
		if (!File_Put(Hero_Backup(n, FALSE), File_All(Hero_File(n))))
			return FALSE;
		cvar_set("qdc_backed", strcat(cvar_string("qdc_backed"), " ", id, " "));
	}
	return n ? File_Put(Hero_File(n), strcat(HERO_HEAD, b)) : FALSE;
}

// ---------------------------------------------------------------------------
// Heroes from before round 42

string Hero_ClassName(float c)
{
	if (c == 1) return "Warden";
	if (c == 2) return "Hexblade";
	if (c == 3) return "Voidcaller";
	return "Stalker";
}

float Name_Plain(string s)                  // most people never set a name
{
	string low = strtolower(s);
	if (substring(low, 0, 1) == "(" && substring(low, 2, 1) == ")")
		low = substring(low, 3, -1);
	return low == "" || low == "player" || low == "unnamed" || low == "lq player" || substring(low, 0, 8) == "player (";
}

// Take them out of the saved game. TRUE if there is nobody left in it.
float old_split;                            // somebody was, just now
float Old_Split()
{
	string all = File_All(SAVE_FILE), wait, b, name = "";
	float i, at, to;
	old_split = FALSE;
	if (strstrofs(all, "\nH|", 0) < 0)
		return TRUE;
	for (i = 1; i < 50; i++)
	{
		name = strcat(SAVE_BEFORE, (i > 1) ? strcat("_", ftos(i)) : "", ".txt");
		if (File_All(name) == "")
			break;
	}
	if (!File_Put(name, all))
		return FALSE;
	wait = File_All(OLD_HEROES);
	while ((at = strstrofs(all, "\nH|", 0)) >= 0)
	{
		to = strstrofs(all, "\nE\n", at);
		if (to < 0)
			return FALSE;                   // it was cut short: leave it alone
		b = substring(all, at + 1, to + 2 - at);
		all = strcat(substring(all, 0, at + 1), substring(all, to + 3, -1));
		wait = strcat(Block_Cut(wait, Block_Id(b)), b);
	}
	if (!File_Put(OLD_HEROES, wait))
		return FALSE;
	old_split = TRUE;
	return File_Put(SAVE_FILE, all);
}

// Someone who played alone and in a friend's game has an old hero in each, and both go by
// the number of that one computer. So whoever comes out of somebody else's saved game gets
// a longer one, which is the same again if it takes two tries. "number-1234", "number-1234w2"
string Old_Tag(string b)
{
	string id = Block_Id(b);
	if (b == "" || strstrofs(id, "-", 0) >= 0)
		return b;
	return strcat("H|", id, strcat("-", substring(digest_hex("MD4", b), 0, 6)), substring(b, strlen(id) + 2, -1));
}

string Old_Copied(string id)                // as they were in the copy of the old saved game
{
	string b, all;
	float i;
	for (i = 1; i < 50; i++)
	{
		all = File_All(strcat(SAVE_BEFORE, (i > 1) ? strcat("_", ftos(i)) : "", ".txt"));
		if (all == "")
			return "";
		b = Block_Get(all, id);
		if (b != "")
			return b;
	}
	return "";
}

string Old_First()                          // who is the first of them?
{
	string all = File_All(OLD_HEROES);
	return (all == "") ? "" : Block_Id(all);
}
void Old_Done(string id) { File_Put(OLD_HEROES, Block_Cut(File_All(OLD_HEROES), id)); }

// Out of one old hero up to four new ones. which 0: themselves. 1 to 4: what had been put
// aside for that class, at the same level. "" = nothing.
string Old_Hero(string b, float which)
{
	string l, k = "", rest = "", items = "", id = Block_Id(b), name = Block_Word(b, 10);
	float n = 0, i, c = stof(Block_Word(b, 2)), lv = stof(Block_Word(b, 9)), xp = 0;
	if (b == "" || (which && which == c))
		return "";
	while ((l = Block_Line(b, ++n)) != "E" && l != "")
	{
		i = str2chr(l, 0);
		if (substring(l, 1, 1) == "|" && (i == 'W' || i == 'K'))
		{
			if (!which || stof(substring(l, 2, 1)) != which)
				continue;
			if (i == 'W')
				items = strcat(items, substring(l, 4, -1), "\n");
			else
				k = substring(l, 4, -1);
			continue;
		}
		if (substring(l, 0, 2) == "S|")
		{
			tokenizebyseparator(l, "|");
			xp = stof(argv(2));
		}
		if (substring(l, 0, 2) != "V|")
			rest = strcat(rest, l, "\n");
	}
	if (!which)
	{
		tokenizebyseparator(Block_Line(b, 0), "|");
		l = strcat("H|", id, "|", argv(2), "|", argv(3), "|", strcat(argv(4), "|"));
		l = strcat(l, argv(5), "|", argv(6), "|", argv(7), "|");
		return strcat(l, argv(8), "|", argv(9), "|", Name_Plain(name) ? Hero_ClassName(c) : name, strcat("\nV|1\n", rest, "E\n"));
	}
	if (items == "")
		return "";
	if (k == "")
		for (i = 0; i < SKILLS; i++)
			k = strcat(k, i ? "|0" : "0");
	return strcat(sprintf("H|%sw%g|%g|0|3|0|0", id, which, which), sprintf("|0|0|%g|", lv), Hero_ClassName(which), sprintf("\nV|1\nS|%g|%g|", lv, xp), k, "\n", items, "E\n");
}

// Is this one, out of somebody else's saved game, here already? Rounds 42 to 50 gave them no
// number of their own, and those may have come over, or been taken for one we had ourselves.
float Old_Have(string b)
{
	string id = Block_Id(b), plain, mine;
	float at = strstrofs(id, "-", 0), w, n, c = stof(Block_Word(b, 2));
	if (Hero_Slot(id))
		return TRUE;
	if (at < 0)
		return FALSE;
	w = strstrofs(id, "w", at);
	plain = strcat(substring(id, 0, at), (w < 0) ? "" : substring(id, w, -1));
	mine = Old_Hero(Old_Copied(substring(id, 0, at)), (w < 0) ? 0 : stof(substring(id, w + 1, 1)));
	if (mine != "")
		return FALSE;                       // the one that goes by that number is ours
	n = Hero_Slot(plain);
	if (n)
	{
		mine = Hero_Read(n);
		return stof(Block_Word(mine, 2)) == c && stof(Block_Word(mine, 9)) >= stof(Block_Word(b, 9));
	}
	for (n = 1; n < 99; n++)
	{
		mine = Hero_BlockOf(sprintf("qdc_hero_deleted%g.txt", n));
		if (mine == "")
			return FALSE;
		if (Block_Id(mine) == plain)
			return TRUE;                    // they came, and were sent away
	}
	return FALSE;
}
