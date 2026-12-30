// save.qc
// The saved campaign. It is written by itself, on the host's computer, a few
// seconds into every level and every quarter of a minute after that:
// which level the team is on, which run it is and what they have done.
// Continuing starts that level again (a new one, like every time).
//
// The heroes aren't in it: everybody's own are on their own computer (heroes.qc).
//
// Starting a new campaign doesn't throw the old one away: when the new one is
// first saved, the old one is moved to qdc_save_old.txt.

#define SAVE_OLD "qdc_save_old.txt"
#define SAVE_EVERY 15

var float autocvar_qdc_save = 1;          // 0 = never write one
float save_next;
void Heroes_Save();                       // heroes.qc

// The campaign being played is the one in the file (set for as long as the game runs).
float Save_Live() { return cvar("qdc_saved"); }

void Save_World()
{
	entity p;
	float f, any = FALSE;
	string s;
	if (level_ending || (place_num == PLACE_TOWN && !run_num && !Save_Live() && !Marks_Have(MARKS_SLIP)))
		return;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class)
			any = TRUE;
	if (!any || !Old_Split())             // nothing is written over heroes from before round 42
		return;
	if (!Save_Live())
	{
		s = File_All(SAVE_FILE);
		if (s != "")
			File_Put(SAVE_OLD, s);
	}
	cvar_set("qdc_saved", "1");
	f = fopen(SAVE_FILE, FILE_WRITE);
	if (f < 0)
		return;
	fputs(f, sprintf("QDC save 1\nB|45\nT|%g\n", clock_hour));
	fputs(f, sprintf("C|%g|%g|", delve_on ? ((delve_mouth < 0) ? PLACE_MINE : delve_from) : ((place_num == PLACE_SLIP) ? PLACE_TOWN : (place_num == PLACE_TOWER) ? PLACE_CLINTS : place_num), run_num), strftime(TRUE, "%b %d, %H:%M"), "|", ftos(deeds), sprintf("|%g|%g|", tier_num, Dry()), strcat(cvar_string("qdc_marks"), "|", cvar_string("qdc_quests"), "\n"));
	fclose(f);
}

void Save_Write()
{
	if (!autocvar_qdc_save)
		return;
	Heroes_Save();
	Save_World();
}

// Something was picked up or put down, bought or put away: don't leave that for long.
void Save_Soon()
{
	if (save_next)
		save_next = min(save_next, time + 2);
}

void Save_Frame()
{
	if (time < save_next)
		return;
	if (save_next)
		Save_Write();
	save_next = time + (save_next ? SAVE_EVERY : 4);
}
