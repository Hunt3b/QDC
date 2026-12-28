// save.qc
// The saved game. It is written by itself, on the host's computer, a few
// seconds into every level and every quarter of a minute after that:
// which level the team is on, which run it is, and every hero with everything
// they own. Continuing starts that level again (a new one, like every time)
// with the heroes as they were.
//
// Friends are in it too. Everybody's game has a number of its own (csqc/
// settings.qc), so a friend who drops out, or only comes back next week, gets
// their own hero again as soon as they join.
//
// Starting a new campaign doesn't throw the old one away: when the new one is
// first saved, the old one is moved to qdc_save_old.txt.

#define SAVE_FILE "qdc_save.txt"          // in qdc/data
#define SAVE_OLD "qdc_save_old.txt"
#define SAVE_EVERY 15
#define SAVE_HEROES 12

var float autocvar_qdc_save = 1;          // 0 = never write one
.string save_id;
.float save_told;
float save_next;

// Round 39 brings old gear down to its own numbers, so the file as it was before that is
// put aside once, and never written over: qdc_save_before39.txt (or _2 and so on). A file
// that has been through this says so in a line of its own. FALSE if it couldn't be done:
// then nothing may be written over it.
#define SAVE_MARK "B|39"
#define SAVE_BEFORE "qdc_save_before39"
float save_safe;
float Save_Backup()
{
	float f, i;
	string s, all = "", name;
	if (save_safe)
		return TRUE;
	f = fopen(SAVE_FILE, FILE_READ);
	if (f >= 0)
	{
		while ((s = fgets(f)))
		{
			if (s == SAVE_MARK)
				save_safe = TRUE;
			all = strcat(all, s, "\n");
		}
		fclose(f);
	}
	if (save_safe || all == "")
		return save_safe = TRUE;
	for (i = 1; i < 10; i++)
	{
		name = strcat(SAVE_BEFORE, (i > 1) ? strcat("_", ftos(i)) : "", ".txt");
		f = fopen(name, FILE_READ);
		if (f >= 0)
		{
			fclose(f);
			continue;
		}
		f = fopen(name, FILE_WRITE);
		if (f < 0)
			return FALSE;
		fputs(f, all);
		fclose(f);
		f = fopen(name, FILE_READ);         // is it really there?
		if (f < 0)
			return FALSE;
		s = fgets(f);
		fclose(f);
		return save_safe = (s != "");
	}
	return FALSE;
}

// The campaign being played is the one in the file (set for as long as the game runs).
float Save_Live() { return cvar("qdc_saved"); }

entity Save_Player(string id)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.save_id == id && id != "")
			return p;
	return world;
}

string Save_Hero(entity p)
{
	string s = strcat("H|", p.save_id, sprintf("|%g|%g|%g|", p.qdc_class, p.qdc_gold, p.qdc_potions), sprintf("%g|%g|%g|", p.qdc_rockets, p.qdc_nails, p.qdc_kills));
	s = strcat(s, ftos(p.qdc_runs), "|", ftos(p.xp_level), "|", strreplace("|", "", p.netname), "\n");
	return strcat(s, Hero_Save(p), Graft_Save(p), Aside_Save(p), Stash_Save(p), Pack_Save(p), "E\n");
}

void Save_Write()
{
	entity p;
	float f, any = FALSE, n = 0, keep = FALSE;
	string s, others = "";
	if (!autocvar_qdc_save || level_ending || (place_num == PLACE_TOWN && !run_num && !Save_Live()))
		return;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class && p.save_id != "")
			any = TRUE;
	if (!any || !Save_Backup())
		return;
	f = fopen(SAVE_FILE, FILE_READ);
	if (f >= 0)
	{
		// Heroes who aren't here at the moment stay in it.
		while ((s = fgets(f)))
		{
			if (Save_Live())
			{
				if (substring(s, 0, 2) == "H|")
				{
					tokenizebyseparator(s, "|");
					p = Save_Player(argv(1));
					keep = (!(p && p.qdc_class) && n < SAVE_HEROES);
					n += keep;
				}
				if (keep)
					others = strcat(others, s, "\n");
				if (s == "E")
					keep = FALSE;
			}
			else
				others = strcat(others, s, "\n");
		}
		fclose(f);
		if (!Save_Live())
		{
			f = fopen(SAVE_OLD, FILE_WRITE);
			if (f >= 0)
			{
				fputs(f, others);
				fclose(f);
			}
			others = "";
		}
	}
	cvar_set("qdc_saved", "1");
	f = fopen(SAVE_FILE, FILE_WRITE);
	if (f < 0)
		return;
	fputs(f, "QDC save 1\n" SAVE_MARK "\n");
	fputs(f, sprintf("C|%g|%g|", delve_on ? ((delve_mouth < 0) ? PLACE_MINE : delve_from) : place_num, run_num), strftime(TRUE, "%b %d, %H:%M"), "|", ftos(deeds), sprintf("|%g|%g|", tier_num, Dry()), strcat(cvar_string("qdc_marks"), "|", cvar_string("qdc_quests"), "\n"));
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class && p.save_id != "")
			fputs(f, Save_Hero(p));
	fputs(f, others);
	fclose(f);
}

// Something moved into the chest or out of it: don't leave that for long.
void Save_Soon()
{
	if (save_next)
		save_next = min(save_next, time + 1);
}

void Save_Frame()
{
	if (time < save_next)
		return;
	if (save_next)
		Save_Write();
	save_next = time + (save_next ? SAVE_EVERY : 4);
}

// Give a hero back what the file says they had. id "" takes the first one in it.
float Save_Restore(entity p, string id)
{
	float f = fopen(SAVE_FILE, FILE_READ), found = FALSE;
	string s, pack = "";
	if (f < 0)
		return FALSE;
	while ((s = fgets(f)) && !(found && s == "E"))
	{
		if (found)
			pack = strcat(pack, s, "\n");
		else if (substring(s, 0, 2) == "H|" && tokenizebyseparator(s, "|") > 10 && (id == "" || argv(1) == id))
		{
			found = TRUE;
			if (argv(1) != id)               // their game forgot its number: remind it
			{
				p.save_id = strzone(argv(1));
				stuffcmd(p, strcat("qdc_adopt ", argv(1), "\n"));
			}
			parm1 = stof(argv(2));
			parm2 = stof(argv(3));
			parm3 = stof(argv(4));
			parm4 = stof(argv(5));
			parm5 = stof(argv(6));
			parm6 = stof(argv(7));
			parm7 = stof(argv(8));
		}
	}
	fclose(f);
	if (!found)
		return FALSE;
	entity e, nx, oself = self;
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
	parm_string = pack;
	self = p;
	Hero_FromParms();
	Player_Respawn();
	self = oself;
	Inv_Changed(p);
	return TRUE;
}

// A player's game says which one it is. Comes once on every map.
void Save_Hello(entity p, string id)
{
	if (p.save_id != "" || id == "")
		return;
	while (Save_Player(id))
		id = strcat(id, "b");              // two games out of the same folder
	p.save_id = strzone(id);
	if (p.qdc_class)
		return;
	if (Save_Live())
	{
		float ok = Save_Restore(p, id);
		if (!ok && cvar("qdc_takeup") && p == edict_num(1))
			ok = Save_Restore(p, "");       // straight from the title screen, and the host's game has forgotten its number
		if (p == edict_num(1))
			cvar_set("qdc_takeup", "0");
		if (ok)
			centerprint(p, strcat("Welcome back\n\n", Class_Name(p.qdc_class), ", level ", ftos(p.xp_level)));
		return;
	}
	if (place_num != PLACE_TOWN || p != edict_num(1))
		return;

	// The host, in the town, with a campaign to go back to
	float f = fopen(SAVE_FILE, FILE_READ), n = 0;
	string s, where = "", who = "";
	if (f < 0)
		return;
	while ((s = fgets(f)))
	{
		if (substring(s, 0, 2) == "C|" && tokenizebyseparator(s, "|") > 3)
			where = strcat(Level_Name(stof(argv(1))), stof(argv(2)) ? strcat(", run ", ftos(stof(argv(2)) + 1)) : "", stof(argv(5)) ? strcat(", Nightmare ", argv(5)) : "", "|", argv(3));
		if (substring(s, 0, 2) == "H|" && tokenizebyseparator(s, "|") > 10)
		{
			n++;
			if (argv(1) == id || n == 1)
				who = strcat(Class_Name(stof(argv(2))), ", level ", argv(9));
		}
	}
	fclose(f);
	if (!n || where == "")
		return;
	if (n > 1)
		who = strcat(who, (n > 2) ? strcat(", and ", ftos(n - 1), " others") : ", and one other");
	Evt_Begin(EVT_SAVED);
	WriteString(MSG_MULTICAST, strcat(who, "|", where));
	Evt_End(p);
}

void Save_Continue(entity p)
{
	float f, to = -1;
	string s;
	entity q;
	if (p != edict_num(1) || place_num != PLACE_TOWN || Save_Live() || level_ending)
		return;
	f = fopen(SAVE_FILE, FILE_READ);
	if (f < 0)
		return;
	while (to < 0 && (s = fgets(f)))
		if (substring(s, 0, 2) == "C|" && tokenizebyseparator(s, "|") > 3)
		{
			to = bound(0, stof(argv(1)), PLACE_LAST);
			Deeds_Set(stof(argv(4)));
			cvar_set("qdc_tier", ftos(stof(argv(5))));       // (saves from before round 33 have none)
			Dry_Set(stof(argv(6)));
			cvar_set("qdc_marks", ftos(stof(argv(7))));      // (nor these before round 41)
			cvar_set("qdc_quests", argv(8));
			Quests_Read();
		}
	fclose(f);
	if (to < 0)
		return;
	cvar_set("qdc_saved", "1");
	for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
		if (!Save_Restore(q, q.save_id) && q == p)
			Save_Restore(q, "");
	sound(p, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NONE);
	Team_Print(strcat("The story goes on\n\n", Level_Name(to)));
	if (to)
		Level_Goto(to, FALSE, 1.5);
}
