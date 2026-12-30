// title.qc
// The title screen's map (src/csqc/title.qc draws it): nobody here has a body.

void Title_World()
{
	place_num = PLACE_TITLE;
	precache_model("progs/player.mdl");
	clientstat(STAT_QDC_CLASS, EV_FLOAT, qdc_classstat);
	clientstat(STAT_QDC_TALK, EV_FLOAT, qdc_talk);           // here: who has arrived, one bit each
	string cv = "qdc_from qdc_wood qdc_deeds qdc_party qdc_beaten qdc_saved qdc_tier qdc_dry qdc_marks qdc_quests";
	float n = tokenize(cv), i;
	for (i = 0; i < n; i++)
		registercvar(argv(i), (argv(i) == "qdc_wood" || argv(i) == "qdc_quests") ? "" : ((argv(i) == "qdc_party") ? "1" : "0"));
}

// A friend whose game is still loading when the host sets off gets lost between the two maps,
// and looks at LOADING for good. So the host's choice waits for them, but not for ever.
#define TITLE_SETTLE 1.5      // their first picture has been up this long
#define TITLE_LONGEST 10
.float title_seen;            // when their screen said it had begun
string title_what;            // what the host chose
float title_asked;
void Title_Leave(string what);

float Title_Ready()
{
	float i;
	for (i = 1; i <= 4; i++)
	{
		entity e = edict_num(i);
		if (infokey(e, "name") != "" && (!e.title_seen || time < e.title_seen + TITLE_SETTLE))
			return FALSE;
	}
	return TRUE;
}

void Title_Player()
{
	self.title_seen = 0;
	entity e = find(world, classname, "info_player_start");
	self.classname = "player";
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.takedamage = DAMAGE_NO;
	self.health = self.max_health = 100;
	self.flags = FL_CLIENT;
	self.deadflag = DEAD_NO;
	self.modelindex = 0;
	setorigin(self, e.origin);
	self.view_ofs = '0 0 22';
	self.velocity = '0 0 0';
}

// Somebody went back to their own title screen, or lost the connection: nobody waits for
// them, and they are not one of the party when the host sets off.
void Title_Gone()
{
	self.classname = "";
	self.title_seen = 0;
}

// Everybody is told who is here, and not only on the way in
void Title_Frame()
{
	entity p;
	float here = 0;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		here |= pow(2, num_for_edict(p) - 1);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_talk = here;
	if (title_asked && !level_ending && (time > title_asked + TITLE_LONGEST || Title_Ready()))
		Title_Leave(title_what);
}

// Rounds 42 to 44 lost count of how often the campaign had been beaten: the settings had a
// cvar of the same name, and wrote over it at every Continue. That closed the stalls in
// Hallowmere. For a save from then that says 0: what did the one from before round 42 say?
// If there is none, a hero who has come this far has beaten it once.
float Title_Beaten()
{
	float i, at, r = 0;
	string all, id = Block_Line(File_All("qdc_last_hero.txt"), 0);
	float slot = Hero_Slot(id), level = slot ? stof(Block_Word(Hero_Read(slot), 9)) : 0;
	if (level < 10)
		return 0;                    // a new start, with somebody new
	for (i = 1; i < 50; i++)
	{
		all = File_All(strcat("qdc_save_before42", (i > 1) ? strcat("_", ftos(i)) : "", ".txt"));
		if (all == "")
			break;
		at = strstrofs(all, "\nC|", 0);
		if (at >= 0)
			r = max(r, stof(Block_Word(substring(all, at + 1, -1), 2)));
		at = 0;
		while ((at = strstrofs(all, "\nH|", at)) >= 0)
		{
			at++;
			r = max(r, stof(Block_Word(substring(all, at, 400), 8)));
		}
	}
	return max(r, level >= 14);
}

// The host has chosen (csqc/title.qc): a new game, or the saved one. Everybody who is
// here comes along.
void Title_Go(entity p, string what)
{
	if (what == "here")
		p.title_seen = time;
	else if (p == edict_num(1) && !title_asked)
	{
		title_asked = time;
		title_what = strzone(what);
	}
}

void Title_Leave(string what)
{
	float f, to = -1, n = 0, made = 0;
	string s;
	entity q;
	level_ending = TRUE;
	for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
		n++;
	cvar_set("qdc_saved", "0");
	cvar_set("qdc_from", "0");
	cvar_set("qdc_wood", "");
	cvar_set("qdc_beaten", "0");
	cvar_set("qdc_clock", ftos(CLOCK_START));
	cvar_set("qdc_party", ftos(n));
	if (what == "continue")
	{
		f = fopen(SAVE_FILE, FILE_READ);
		if (f >= 0)
		{
			while (to < 0 && (s = fgets(f)))
			{
				if (substring(s, 0, 2) == "B|")
					made = stof(substring(s, 2, -1));
				if (substring(s, 0, 2) == "T|")          // the time of day
					cvar_set("qdc_clock", ftos(stof(substring(s, 2, -1))));
				if (substring(s, 0, 2) == "C|" && tokenizebyseparator(s, "|") > 3)
				{
					to = bound(0, stof(argv(1)), PLACE_LAST);
					cvar_set("qdc_beaten", argv(2));
					cvar_set("qdc_deeds", ftos(stof(argv(4))));
					cvar_set("qdc_tier", ftos(stof(argv(5))));
					cvar_set("qdc_dry", ftos(stof(argv(6))));
					cvar_set("qdc_marks", ftos(stof(argv(7))));
					cvar_set("qdc_quests", argv(8));
				}
			}
			fclose(f);
			if (to >= 0 && made < 45 && !cvar("qdc_beaten"))
				cvar_set("qdc_beaten", ftos(Title_Beaten()));
		}
		if (to >= 0)
		{
			cvar_set("qdc_saved", "1");
			cvar_set("qdc_from", "1");          // as if from the town
		}
	}
	changelevel(Level_Map(max(0, to)));
}
