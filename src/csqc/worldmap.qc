// worldmap.qc
// The map of the whole country, on a sheet of old paper: which place lies next to which,
// and the roads between them (J, or scroll the big map out past its end).
//
// tools/make_worldmap.py draws it. It begins as plain ink, with only what the signposts in
// Hallowmere talk about. A place gets its color the first time you look after you have been
// there, and what isn't on a signpost isn't on the paper before that either: its picture is a
// piece of its own, and isn't drawn. Where you have been is kept beside what you have seen of
// each place (minimap.qc), and a new campaign clears both.

#define WM_MANY 100          // place numbers are below this
#define WM_FILE "qdc_world.txt"

float world_open;
float world_from;            // the big map was up before it
float world_since;           // when it was opened
float world_shut;            // when the wheel closed it
float world_edge;            // when the wheel took the big map to its end
float world_health;
float wm_been[WM_MANY];      // 1 = has been there, 2 = and hasn't seen it in color yet
float wm_at;                 // where to put the banner
float wm_read;
string wm_map;               // the map we are on, and since when: what the server says about it comes a moment later
float wm_mapsince;

float World_Known(float n)
{
	if (n == PLACE_TOWN)
		return TRUE;
	return !autocvar_qdc_newgame && wm_been[n];       // (a new campaign, and nobody has left the town yet)
}

// Did anybody ever walk about there? For heroes from before there was a map like this.
float World_Seen(string m)
{
	float f = fopen(strcat("qdc_seen_", m, ".txt"), FILE_READ), any = FALSE, i;
	string s;
	if (f < 0)
		return FALSE;
	fgets(f);                 // how large it is
	while (!any && (s = fgets(f)))
		for (i = 0; i < strlen(s) && !any; i++)
			any = (str2chr(s, i) > '0');
	fclose(f);
	return any;
}

void World_Save()
{
	float f = fopen(WM_FILE, FILE_WRITE), i;
	string s = ftos(wm_at);
	if (f < 0)
		return;
	for (i = 1; i < WM_MANY; i++)
		if (wm_been[i])
			s = strcat(s, " ", ftos(i));
	fputs(f, s, "\n");
	fclose(f);
}

void World_Load()
{
	float f = fopen(WM_FILE, FILE_READ), i, n;
	wm_read = TRUE;
	if (f >= 0)
	{
		n = tokenize(fgets(f));
		if (n > 0)
			wm_at = stof(argv(0));
		for (i = 1; i < n; i++)
			wm_been[bound(0, stof(argv(i)), WM_MANY - 1)] = 1;
		fclose(f);
		return;
	}
	if (World_Seen("qdc_woods")) wm_been[PLACE_WOODS] = 1;
	if (World_Seen("qdc_marrow")) wm_been[PLACE_MARROW] = 1;
	if (World_Seen("qdc_far")) wm_been[PLACE_FAR] = 1;
	if (World_Seen("qdc_fell")) wm_been[PLACE_FELL] = 1;
	if (World_Seen("qdc_rime")) wm_been[PLACE_RIME] = 1;
	if (World_Seen("qdc_ash")) wm_been[PLACE_ASH] = 1;
	if (World_Seen("qdc_roost")) wm_been[PLACE_ROOST] = 1;
	if (World_Seen("qdc_pans")) wm_been[PLACE_PANS] = 1;
	if (World_Seen("qdc_clints")) wm_been[PLACE_CLINTS] = 1;
	if (World_Seen("qdc_grike")) wm_been[PLACE_GRIKE] = 1;
	World_Save();
}

// A new campaign (Map_Forget)
void World_Forget()
{
	float i;
	for (i = 0; i < WM_MANY; i++)
		wm_been[i] = 0;
	wm_at = PLACE_TOWN;
	wm_read = TRUE;
	World_Save();
}

float World_Index(float n)
{
	float i;
	for (i = 0; i < WM_N; i++)
		if (wm_place[i] == n)
			return i;
	return -1;
}

// Read the pictures in good time, so that they are there when somebody opens it
float wm_ready;
string World_Pic(string n) { return strcat("gfx/qdc/world/", n, ".tga"); }
void World_Ready()
{
	float i;
	wm_ready = TRUE;
	precache_pic(World_Pic("base"));
	precache_pic(World_Pic("here"));
	for (i = 0; i < WM_N; i++)
		if (World_Known(wm_place[i]))
			precache_pic(World_Pic(strcat("p", ftos(wm_place[i]))));
}

// Every frame: write down where we are.
void World_Note()
{
	float lv = getstatf(STAT_QDC_LEVEL);
	if (wm_map != mapname)
	{
		wm_map = strzone(mapname);
		wm_mapsince = time;
	}
	if (!wm_read)
		World_Load();
	if (time < wm_mapsince + 3 && time >= wm_mapsince)
		return;
	if (!wm_ready)
		World_Ready();
	if ((lv == PLACE_TOWN) != (mapname == "qdc_village") || lv >= WM_MANY || World_Index(lv) < 0)
		return;
	// A hole that is dealt out afresh is made of the same rooms as a place with a name, but it
	// isn't that place. The banner stays where the hole is.
	if (Place_Random(lv) && lv != PLACE_MINE && serverkey("qdc_hole") != "")
		return;
	if (lv == PLACE_MINE && strstrofs(serverkey("qdc_hole"), "The Long Want", 0) != 0)
		return;
	if (wm_at == lv && (wm_been[lv] || lv == PLACE_TOWN))
		return;
	wm_at = lv;
	if (!wm_been[lv])
		wm_been[lv] = 2;
	World_Save();
}

void World_Close()
{
	float i;
	if (!world_open)
		return;
	world_open = FALSE;
	for (i = 0; i < WM_MANY; i++)
		if (wm_been[i])
			wm_been[i] = 1;
}

void World_Open()
{
	if (world_open || title_on)
		return;
	world_open = TRUE;
	world_from = big_open;
	world_since = time;
	world_health = getstatf(STAT_HEALTH);
	inv_open = set_open = sk_open = FALSE;
}

// The wheel wants to go further out than the big map does. A fast turn sends several notches
// at once, and those shouldn't land here.
void World_Beyond()
{
	if (!world_edge || time < world_edge)
		world_edge = time;
	if (time > world_edge + 0.35)
	{
		world_edge = 0;
		World_Open();
	}
}

// TRUE if the key was for us
float World_Key(float k, float act, float alt)
{
	if (!world_open)
		return FALSE;
	if (k == K_ESCAPE || act == ACT_WORLD)
	{
		World_Close();
		return TRUE;
	}
	if (act == ACT_BIGMAP)
	{
		World_Close();
		if (!big_open)
			Map_Toggle();
		return TRUE;
	}
	if (k == K_MWHEELUP || k == K_MWHEELDOWN || act == ACT_ZOOMIN || act == ACT_ZOOMOUT)
	{
		if (alt && (k == K_MWHEELUP || act == ACT_ZOOMIN))
		{
			World_Close();
			world_shut = time;
			if (!big_open)
				Map_Toggle();
		}
		return TRUE;
	}
	if (act == ACT_INV || act == ACT_SHEET || act == ACT_SKILLS || act == ACT_SETTINGS)
		World_Close();             // and on to the other screen
	return FALSE;
}

// A click puts it away
float World_Click()
{
	if (!world_open)
		return FALSE;
	World_Close();
	return TRUE;
}

void World_Draw(float w, float h, float u)
{
	float i, n, k = min(w / WM_W, h / WM_H), since = time - world_since, hp = getstatf(STAT_HEALTH);
	if (!world_open)
		return;
	// Something hurt us, or somebody wants a word: that is more important
	if (hp < world_health || inv_open || set_open || sk_open || sheet_open || shop_open || talk_open)
	{
		World_Close();
		return;
	}
	world_health = hp;
	if (drawgetimagesize(World_Pic("base")) == '0 0 0')
	{
		world_since = time;        // still being read
		return;
	}
	vector o = [(w - WM_W * k) / 2, (h - WM_H * k) / 2, 0];
	float a = bound(0, since * 6, 1);
	drawfill('0 0 0', [w, h, 0], '0.03 0.02 0.015', a * 0.92, 0);
	drawpic(o, World_Pic("base"), [WM_W * k, WM_H * k, 0], '1 1 1', a, 0);
	for (i = 0; i < WM_N; i++)
	{
		n = wm_place[i];
		if (!World_Known(n))
			continue;
		// The color runs into it as you watch, the first time
		float pa = (n != PLACE_TOWN && wm_been[n] == 2) ? bound(0, (since - 0.5) / 1.6, 1) : 1;
		drawpic(o + [wm_x[i] * k, wm_y[i] * k, 0], World_Pic(strcat("p", ftos(n))), [wm_w[i] * k, wm_h[i] * k, 0], '1 1 1', a * pa, 0);
	}
	i = World_Index(World_Known(wm_at) ? wm_at : PLACE_TOWN);
	float sz = 74 * k, up = fabs(sin(time * 2.4)) * 5 * k;
	drawpic(o + [wm_atx[i] * k - sz * 40 / 96, wm_aty[i] * k - sz * 90 / 96 - up, 0], World_Pic("here"), [sz, sz, 0], '1 1 1', a, 0);

	string t = Key_Words("$world$: put it away     $bigmap$: the map of this place");
	float fs = 6.4 * u;
	float tw = Text_Width(t, FALSE, [fs, fs, 0]);
	vector tp = o + [1250 * k - tw / 2, (WM_H - 76) * k - fs, 0];
	drawfill(tp - [5 * u, 2.5 * u, 0], [tw + 10 * u, fs + 5 * u, 0], '0.16 0.09 0.05', a * 0.82, 0);
	Inv_Text(tp, t, fs, '0.95 0.84 0.62');
}
