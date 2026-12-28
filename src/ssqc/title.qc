// title.qc
// The title screen's map (src/csqc/title.qc draws it): nobody here has a body.

void Title_World()
{
	place_num = PLACE_TITLE;
	precache_model("progs/player.mdl");
	clientstat(STAT_QDC_CLASS, EV_FLOAT, qdc_classstat);
	clientstat(STAT_QDC_TALK, EV_FLOAT, qdc_talk);           // here: who has arrived, one bit each
	string cv = "qdc_from qdc_wood qdc_deeds qdc_party qdc_run qdc_saved qdc_tier qdc_takeup qdc_dry qdc_marks qdc_quests";
	float n = tokenize(cv), i;
	for (i = 0; i < n; i++)
		registercvar(argv(i), (argv(i) == "qdc_wood" || argv(i) == "qdc_quests") ? "" : ((argv(i) == "qdc_party") ? "1" : "0"));
}

void Title_Player()
{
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

// Everybody is told who is here, and not only on the way in
void Title_Frame()
{
	entity p;
	float here = 0;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		here |= pow(2, num_for_edict(p) - 1);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_talk = here;
}

// The host has chosen (csqc/title.qc): a new game, or the saved one. Everybody who is
// here comes along.
void Title_Go(entity p, string what)
{
	float f, to = -1, n = 0;
	string s;
	entity q;
	if (p != edict_num(1) || level_ending)
		return;
	level_ending = TRUE;
	for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
		n++;
	cvar_set("qdc_saved", "0");
	cvar_set("qdc_from", "0");
	cvar_set("qdc_wood", "");
	cvar_set("qdc_run", "0");
	cvar_set("qdc_party", ftos(n));
	if (what == "continue")
	{
		f = fopen(SAVE_FILE, FILE_READ);
		if (f >= 0)
		{
			while (to < 0 && (s = fgets(f)))
				if (substring(s, 0, 2) == "C|" && tokenizebyseparator(s, "|") > 3)
				{
					to = bound(0, stof(argv(1)), PLACE_LAST);
					cvar_set("qdc_run", argv(2));
					cvar_set("qdc_deeds", ftos(stof(argv(4))));
					cvar_set("qdc_tier", ftos(stof(argv(5))));
					cvar_set("qdc_dry", ftos(stof(argv(6))));
					cvar_set("qdc_marks", ftos(stof(argv(7))));
					cvar_set("qdc_quests", argv(8));
				}
			fclose(f);
		}
		if (to >= 0)
		{
			cvar_set("qdc_saved", "1");
			cvar_set("qdc_takeup", "1");
			cvar_set("qdc_from", "1");          // as if from the town
		}
	}
	changelevel(Level_Map(max(0, to)));
}
