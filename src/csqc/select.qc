// select.qc
// The heroes on this computer, standing on the landing in front of Joss's porch. The
// title screen's camera (title.qc) glides back from the porch until they are all in
// front of it, and everything that goes on there goes on behind them.
//
// Every hero has a file of their own in qdc/data: src/shared/herofile.qc.

#define SE_MOST HERO_FILES                  // heroes on one computer: room for those that arrive,
#define SE_MAKE 12                          // and how many can be made
#define SE_ROW 5                            // of them in front of the camera at once
#define SE_GEAR 12                          // lines of gear, each
#define SE_EYE '74 -478 104'                // where the camera goes, and what it looks at
#define SE_LOOK '74 -156 66'
#define SE_MID 48                           // the middle of the row,
#define SE_STEP 47                          // how far apart they stand,
#define SE_LINE -152                        // and how far out
#define SE_FEET 32.5                        // the boards are 24.5 below

#define PG_TITLE 0
#define PG_HOST 1
#define PG_JOIN 2
#define PG_HEROES 3
#define PG_CREATE 4
#define PG_DELETE 5
#define PG_RENAME 6
float ti_page;

float se_glide;                             // 0 at the porch, 1 at the landing
float se_n, se_pick, se_from;               // how many, which one, and which is the first in view
float se_new;                               // the class chosen on the page for a new one
float se_at;                                // when it was chosen
string se_name[SE_MOST], se_id[SE_MOST];
float se_file[SE_MOST], se_class[SE_MOST], se_level[SE_MOST], se_main[SE_MOST], se_look[SE_MOST], se_off[SE_MOST], se_offlook[SE_MOST], se_sewn[SE_MOST];
string se_gear[SE_MOST * SE_GEAR];          // the rarity, a bar and what it's called
float se_gears[SE_MOST];
float se_out[SE_MOST];                      // how far each has stepped forward
string se_typed;

string Class_Title(float c);
vector Class_Color(float c);
vector Rarity_Color(float r);
void Title_Halo(vector o, float size, vector rgb, float alpha);
void Title_Thing(string mdl, vector o, float yaw, float sc, float t, float n, vector tint);
void Title_Right(float x, float y, string s, float sz, vector rgb, float a);
float Title_Crowd();
void Title_Shade(float x0, float x1, float y0, float y1, float whole, float left, float right);

float Sel_Look(float rarity, float fire, float cold, float pois)      // Hero_Look, ssqc/skills.qc
{
	float el = fire ? 1 : 0;
	if (cold > fire) el = 2;
	if (pois > max(fire, cold)) el = 3;
	return rarity + el * 4;
}

void Sel_Gear(float i, string line)
{
	if (se_gears[i] >= SE_GEAR)
		return;
	se_gear[i * SE_GEAR + se_gears[i]] = strzone(line);
	se_gears[i]++;
}

float Sel_ReadOne(float i, float file)
{
	float l = 0, n, c, eq, r;
	string s, b = Hero_Read(file);
	if (b == "")
		return FALSE;
	se_class[i] = 0;
	se_main[i] = se_look[i] = se_off[i] = se_offlook[i] = se_sewn[i] = se_gears[i] = se_out[i] = 0;
	while ((s = Block_Line(b, l++)) != "E" && s != "")
	{
		c = str2chr(s, 0);
		n = tokenizebyseparator(s, "|");
		if (argv(0) == "H" && n > 10)
		{
			se_class[i] = bound(1, stof(argv(2)), 4);
			se_level[i] = stof(argv(9));
			se_name[i] = strzone(argv(10));
			se_id[i] = strzone(argv(1));
		}
		else if (argv(0) == "G" && n > 2)
		{
			float k = stof(argv(1)), g = stof(argv(2));
			se_sewn[i] += Parts_Bits(k);
			Sel_Gear(i, strcat("6|", Part_Name(k), " ", Grade_Name(g)));
		}
		else if (c >= '0' && c <= '9' && n > 42)               // something out of the pack
		{
			eq = stof(argv(4));
			r = stof(argv(1));
			if (!eq)
				continue;
			c = Sel_Look(r, stof(argv(18)), stof(argv(19)), stof(argv(20)));
			if (eq == 1)
			{
				se_main[i] = stof(argv(0));
				se_look[i] = c;
			}
			else if (eq == 11)
			{
				se_off[i] = stof(argv(0));
				se_offlook[i] = c;
			}
			Sel_Gear(i, strcat(ftos(r), "|", argv(n - 1)));
		}
	}
	if (!se_main[i])                                          // with their first weapon, then
	{
		se_main[i] = (se_class[i] == 1) ? 3 : ((se_class[i] == 2) ? 2 : ((se_class[i] == 3) ? 5 : 6));
		se_off[i] = (se_class[i] == 2) ? 2 : 0;
	}
	se_file[i] = file;
	return TRUE;
}

// The heroes in a saved game from before round 42. Ours come out of it here and now;
// those of friends wait until each of them joins (ssqc/heroes.qc).
void Sel_Old()
{
	string me = cvar_string("qdc_me"), b, one;
	float k;
	if (!Old_Split())
		return;
	b = Block_Get(File_All(OLD_HEROES), me);
	if (b == "" && old_split)               // our number was forgotten: the host is the first of them
	{
		me = Old_First();
		b = Block_Get(File_All(OLD_HEROES), me);
	}
	if (b == "")
		return;
	if (old_split && Hero_Slot(Block_Id(b)))
		b = Old_Tag(b);                     // that one came home from a friend's game
	for (k = 0; k <= 4; k++)
	{
		one = Old_Hero(b, k);
		if (one != "" && !Hero_Slot(Block_Id(one)) && !Hero_Store(one))
			return;                         // next time
	}
	if (Hero_Chosen() == "")
		Hero_Choose(Block_Id(b));
	Old_Done(me);
}

float se_ready;
void Sel_Read()
{
	float i;
	string last;
	if (se_ready)
		return;
	if (player_localnum == 0 && isserver())
		Sel_Old();
	se_ready = TRUE;
	se_n = 0;
	last = Hero_Chosen();
	for (i = 1; i <= HERO_FILES; i++)
		if (Sel_ReadOne(se_n, i))
		{
			if (se_id[se_n] == last)
				se_pick = se_n;
			se_n++;
		}
	se_pick = bound(0, se_pick, max(0, se_n - 1));
	se_at = cltime;
}

void Sel_Commit()                           // this is the one who goes
{
	if (se_n)
		Hero_Choose(se_id[se_pick]);
}

void Sel_New()
{
	se_new = 0;
	se_at = cltime;
	se_typed = "";
}

float Sel_Create()
{
	float i;
	string b, id = "";
	if (se_typed == "" || se_n >= SE_MAKE)
		return FALSE;
	for (i = 0; i < 14; i++)
		id = strcat(id, chr2str('a' + floor(random() * 25.99)));
	b = strcat("H|", id, sprintf("|%g|0|3|0|0|0|0|1|", se_new + 1), se_typed, "\nV|1\nS|1|0");
	for (i = 0; i < SKILLS; i++)
		b = strcat(b, "|0");
	if (!Hero_Store(strcat(b, "\nE\n")))
		return FALSE;
	Hero_Choose(id);
	se_ready = FALSE;
	Sel_Read();
	return TRUE;
}

// The same hero under another name. Counted as a new save, so that it is newer than any
// other copy of them.
float Sel_Rename()
{
	string b = Hero_Read(se_file[se_pick]), name = se_typed;
	while (substring(name, -1, 1) == " ")
		name = substring(name, 0, strlen(name) - 1);
	if (name == "" || se_pick >= se_n || !Block_Good(b))
		return FALSE;
	if (name == se_name[se_pick])
		return TRUE;
	if (!Hero_Store(Block_Newer(Block_Named(b, name))))
		return FALSE;
	se_ready = FALSE;
	Sel_Read();
	return TRUE;
}

// Nothing is thrown away for good: the file is kept under another name.
void Sel_Delete()
{
	float n, slot = se_file[se_pick];
	if (se_pick >= se_n)
		return;
	for (n = 1; n < 99; n++)
		if (File_All(sprintf("qdc_hero_deleted%g.txt", n)) == "")
			break;
	if (!File_Put(sprintf("qdc_hero_deleted%g.txt", n), File_All(Hero_File(slot))))
		return;
	File_Put(Hero_File(slot), "");              // an empty one is nobody,
	File_Put(Hero_Backup(slot, FALSE), "");     // and whoever comes next has copies of their own
	File_Put(Hero_Backup(slot, TRUE), "");
	se_ready = FALSE;
	se_pick = max(0, se_pick - 1);
	Sel_Read();
}

// ---------------------------------------------------------------------------

float Sel_Typing() { return ti_page == PG_CREATE || ti_page == PG_RENAME; }
float Sel_Creating() { return ti_page == PG_CREATE; }
float Sel_Count() { return Sel_Creating() ? 4 : se_n; }
float Sel_Chosen() { return Sel_Creating() ? se_new : se_pick; }

void Sel_Choose(float i)
{
	if (i < 0 || i >= Sel_Count() || i == Sel_Chosen())
		return;
	if (Sel_Creating())
		se_new = i;
	else
	{
		se_pick = i;
		Sel_Commit();
	}
	se_at = cltime;
	localsound("misc/menu1.wav");
}

float se_last;
void Sel_Frame()
{
	float out = (ti_page != PG_TITLE), i, dt = bound(0, cltime - se_last, 0.5);
	se_last = cltime;
	Sel_Read();
	se_glide = bound(0, se_glide + (out ? dt : -dt) / 1.5, 1);
	se_from = bound(max(0, se_pick - SE_ROW + 1), se_from, se_pick);
	se_from = bound(0, se_from, max(0, se_n - SE_ROW));
	for (i = 0; i < SE_MOST; i++)
		se_out[i] += (((i == Sel_Chosen()) ? 1 : 0) - se_out[i]) * min(1, dt * 7);
}

// Where the hero in this place of the row stands
vector Sel_Spot(float place, float n, float out)
{
	return [((n > 4) ? SE_MID - 14 : SE_MID) + (place - (n - 1) / 2) * ((n > 4) ? SE_STEP - 5 : SE_STEP), SE_LINE - 17 * out + ((place % 2) ? 5 : 0), SE_FEET];
}

entity se_pose;
void Sel_Hero(float c, float main, float look, float off, float offlook, float sewn, vector o, float yaw, float sc, float picked, float seed, vector tint)
{
	float set = Hero_Set(c, main, off), p = cltime * 5 + seed * 2.7, f = floor(p), rest = set + f % HA_STANDN, k = (cltime - se_at) / 0.75;
	Pose(rest, set + (f + 1) % HA_STANDN, p - f);
	if (picked && k < 1.7 && se_glide >= 1)                   // a swing, for whoever has just been called
	{
		if (!se_pose)
			se_pose = spawn();
		se_pose.hv_hand = (c >= 3) ? 1 : 3;
		se_pose.hv_rested = TRUE;
		Hero_SwingFrames(se_pose, set);
		Hero_SwingPose(se_pose, k, rest);
	}
	Hero_Half(Hero_Model(c, "_l"), 0, 0, 0, o, yaw, sc, tint, 1);
	Hero_Half(Hero_Model(c, ""), Hero_Local(c, hp_a), Hero_Local(c, hp_b), hp_lf, o, yaw, sc, tint, 1);
	if (sewn)
	{
		Hero_Hand(1, hp_a, hp_b, hp_lf, yaw, sc);
		Graft_Hero(hv_body, sewn, ranger_ok, sc, 1, FALSE, o + hw_org);
	}
	hv_dim = 0.55 + 0.65 * tint_x;
	Hero_Weapon(main, look, 0, hp_a, hp_b, hp_lf, o, yaw, sc, 1);
	if (off)
		Hero_Weapon(off, offlook, 1, hp_a, hp_b, hp_lf, o, yaw, sc, 1);
	hv_dim = 0;
}

float Sel_Size(float c) { return (c == 1) ? 1.1 : ((c == 4) ? 0.98 : 1); }

void Sel_Scene()
{
	float i, n = Sel_Count(), first = Sel_Creating() ? 0 : se_from, shown, on = se_glide * se_glide;
	vector o, tint;
	if (se_glide <= 0.02)
		return;
	shown = min(n - first, SE_ROW);
	// A lantern on two of the posts
	for (i = 0; i < 2; i++)
	{
		o = [i ? 166 : -40, -128, 15];
		Title_Thing("title/lantern.iqm", o, 40 + i * 70, 0.8, 0, 1, '1 1 1');
		Title_Halo(o + '0 -5 6', 8, '1 0.72 0.34', 0.5 * on);
		Title_Halo(o + '0 -3 7', 60, '1 0.55 0.2', 0.26 * on);
		dynamiclight_add(o + '0 -14 10', 190 + 8 * sin(cltime * 6.7 + i * 2), '1.0 0.55 0.24' * on);
	}
	dynamiclight_add([SE_MID, -330, 150], 420, '0.36 0.42 0.58' * on);
	for (i = 0; i < shown; i++)
	{
		float h = first + i, c = Sel_Creating() ? h + 1 : se_class[h], out = se_out[h], yaw;
		o = Sel_Spot(i, shown, out);
		yaw = 270 + ((shown - 1) / 2 - i) * 4 * (1 - out) + 3 * sin(cltime * 0.5 + h * 2);
		tint = '0.34 0.37 0.46' * (1 - out) + '1.05 1 0.92' * out;
		if (Sel_Creating())
			Sel_Hero(c, (c == 1) ? 3 : ((c == 2) ? 2 : ((c == 3) ? 5 : 6)), 0, (c == 2) ? 2 : 0, 0, 0, o, yaw, Sel_Size(c), h == se_new, h, tint);
		else
			Sel_Hero(c, se_main[h], se_look[h], se_off[h], se_offlook[h], se_sewn[h], o, yaw, Sel_Size(c), h == se_pick, h, tint);
		if (out > 0.05)
			dynamiclight_add(o + '-10 -56 40', 112, '1.15 0.9 0.62' * out * on);
	}
}

// ---------------------------------------------------------------------------

string Sel_About(float c)
{
	if (c == 1) return "Axes, cleavers and maces. The slowest swings, the hardest blows and the most health.";
	if (c == 2) return "Swords, one in each hand or one huge one. Quick, and heals from every hit.";
	if (c == 3) return "Staves and lightning that jumps between enemies. Heals the team. The least health.";
	return "Crossbows and repeaters. Long range, fast feet and critical hits.";
}

void Sel_Middle(float x, float y, string s, float sz, vector rgb, float a)
{
	Text_Draw([x - Text_Width(s, FALSE, [sz, sz, 0]) / 2, y, 0], s, [sz, sz, 0], rgb, a, 0);
}

float se_over;                              // the hero under the pointer
void Sel_Draw(float w, float h, float u)
{
	float i, n = Sel_Count(), first = Sel_Creating() ? 0 : se_from, shown = min(n - first, SE_ROW), a, y, c, k;
	string s;
	se_over = -1;
	if (se_glide < 0.6 || set_open || ti_page == PG_TITLE)
		return;
	a = (se_glide - 0.6) / 0.4;
	Title_Shade(w - 220 * u, w, h * 0.34, h * 0.5, 0, 0, 0.4 * a);
	Title_Shade(w - 220 * u, w, h * 0.5, h, 1, 0, 0.4 * a);
	for (i = 0; i < shown; i++)
	{
		k = first + i;
		vector o = Sel_Spot(i, shown, se_out[k]), top = project(o + '0 0 44'), foot = project(o - '0 0 26'), side = project(o + [SE_STEP / 2, 0, 0]);
		float half = side_x - top_x, on = (k == Sel_Chosen());
		if (Inv_CursorIn([top_x - half, top_y, 0], [half * 2, foot_y - top_y + 26 * u, 0]) && cursor_pos_x < w - 90 * u)
			se_over = k;
		c = Sel_Creating() ? k + 1 : se_class[k];
		s = Sel_Creating() ? Class_Title(c) : se_name[k];
		y = foot_y + 3 * u;
		if (on)
		{
			Sel_Middle(foot_x, y, s, Text_Fit(s, 12 * u, half * 2.2), '1 0.84 0.5', a);
			if (!Sel_Creating())
				Sel_Middle(foot_x, y + 15 * u, sprintf("Level %g %s", se_level[k], Class_Title(c)), 7.4 * u, Class_Color(c), a);
		}
		else
			Sel_Middle(foot_x, y, s, Text_Fit(s, 8 * u, half * 1.9), (k == se_over) ? '1 0.86 0.62' : '0.72 0.71 0.68', a);
	}
	// More of them than there is room for
	if (first > 0)
		Sel_Middle(16 * u, h * 0.62, "<", 16 * u, '1 0.78 0.36', a);
	if (first + shown < n)
		Sel_Middle(w * 0.72, h * 0.62, ">", 16 * u, '1 0.78 0.36', a);

	float right = w - 22 * u, left = right - 128 * u;
	if (Sel_Typing())
	{
		vector bs = [128 * u, 18 * u, 0], bp = [left, h - 20 * u - 2 * 14.5 * u - 30 * u, 0];
		y = bp_y - 74 * u;
		if (Sel_Creating())
		{
			Text_Draw([left, y, 0], Class_Title(se_new + 1), [12 * u, 12 * u, 0], Class_Color(se_new + 1), a, 0);
			Hud_Wrap([left, y + 16 * u, 0], Sel_About(se_new + 1), 7 * u, 128 * u, '0.88 0.84 0.76');
		}
		Text_Draw(bp - [0, 11 * u, 0], Sel_Creating() ? "Name" : "New name", [6.6 * u, 6.6 * u, 0], '0.8 0.78 0.7', a, 0);
		drawfill(bp - [u, u, 0], bs + [2 * u, 2 * u, 0], '0.55 0.33 0.16', 0.9 * a, 0);
		drawfill(bp, bs, '0.03 0.03 0.04', 0.95 * a, 0);
		s = strcat(se_typed, (floor(cltime * 2) % 2) ? "_" : " ");
		k = Text_Fit(s, 8.4 * u, 120 * u);
		Text_Draw(bp + [5 * u, 4.5 * u, 0], s, [k, k, 0], '1 0.95 0.82', a, 0);
		return;
	}
	if (!se_n)
	{
		if (ti_page != PG_HEROES)
			return;
		y = h - 20 * u - 3 * 14.5 * u - 46 * u;
		Hud_Wrap([left, y, 0], "Nobody here yet. If you have played with a friend before, join them: your hero moves to this computer by itself.", 7 * u, 128 * u, '0.88 0.84 0.76');
		return;
	}
	if (ti_page == PG_DELETE)
	{
		s = strcat("Delete ", se_name[se_pick], "?");
		Title_Right(right, h - 20 * u - 2 * 14.5 * u - 18 * u, s, 9 * u, '1 0.6 0.35', a);
	}
	else if (ti_page != PG_HEROES || Title_Crowd() > 1)
		return;                                                // that room is for the names of whoever is connected
	// What they have on, over the menu
	n = se_gears[se_pick];
	y = h - 20 * u - 8 * 14.5 * u - 24 * u - max(1, n) * 9 * u;
	if (!n)
		Title_Right(right, y, "Nothing found yet", 6.6 * u, '0.6 0.58 0.54', a);
	for (i = 0; i < n; i++)
	{
		s = se_gear[se_pick * SE_GEAR + i];
		tokenizebyseparator(s, "|");
		c = stof(argv(0));
		s = argv(1);
		k = Text_Fit(s, 6.6 * u, 124 * u);
		Title_Right(right, y, s, k, (c == 6) ? '0.95 0.4 0.3' : Rarity_Color(c), a);
		y += 9 * u;
	}
}

void Sel_Click()
{
	if (se_over >= 0 && (ti_page == PG_HEROES || ti_page == PG_CREATE))
		Sel_Choose(se_over);
}

float Sel_Key(float k, float c)
{
	if (ti_page != PG_HEROES && !Sel_Typing())
		return FALSE;
	if (ti_page != PG_RENAME && (k == K_LEFTARROW || k == K_RIGHTARROW))
	{
		Sel_Choose(Sel_Chosen() + ((k == K_LEFTARROW) ? -1 : 1));
		return TRUE;
	}
	if (!Sel_Typing())
		return FALSE;
	if (k == K_BACKSPACE)
		se_typed = strzone(substring(se_typed, 0, max(0, strlen(se_typed) - 1)));
	else if (c >= 32 && c < 127 && c != '|' && c != '{' && c != '}' && c != '"' && c != '\\' && c != ';' && c != '$')
	{
		if (strlen(se_typed) < 16 && !(c == ' ' && se_typed == ""))
			se_typed = strzone(strcat(se_typed, chr2str(c)));
	}
	else
		return FALSE;
	return TRUE;
}
