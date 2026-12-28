// title.qc
// The title screen: a map of its own (qdc_title, from tools/porch.py) that nobody
// walks about in. Old Charcoal Joss rocks on his porch over the black water behind
// Marrowby, a soldier sits on the step sharpening an axe, and the camera lies out on
// the water like a boat. The people, trees and pictures come from tools/make_title.py
// and tools/make_logo.py, the sounds from tools/make_sounds.py.
//
// Quake's sense of a map stays: the server runs it with everybody frozen
// (src/ssqc/title.qc), so starting a game from here is only a change of level, and
// friends who have joined already come along.

#define TI_JOSS '-44 46 72'         // the soles of his boots are 24 below
#define TI_SOLDIER '62 2 58'
#define TI_LAMP '4 34 65'

#define TI_FLIES 34
#define TI_TREES 11
vector ti_tree[TI_TREES] = {'345 330 0', '-420 330 0', '640 420 0', '112 640 0', '860 330 0', '-640 120 0', '-130 760 0', '980 720 0', '330 900 0', '-560 700 0', '740 260 0'};
vector ti_treeis[TI_TREES] = {'1 1 40', '2 1.05 200', '2 1.1 130', '1 1.15 280', '1 1.2 10', '1 1.1 90', '2 1.0 330', '2 1.25 60', '1 1.3 170', '2 1.1 250', '1 0.8 300'};     // which, how big, turned how far

entity ti_ent;
void Title_Thing(string mdl, vector o, float yaw, float sc, float t, float n, vector tint)
{
	entity e = ti_ent;
	if (!e)
		e = ti_ent = spawn();
	setmodel(e, mdl);
	e.origin = o;
	e.angles = [0, yaw, 0];
	e.scale = sc;
	// t: how far through its movement, 0 to 1; n: how many frames that has
	float f = (t - floor(t)) * n;
	e.frame = floor(f) % n;
	e.frame2 = (e.frame + 1) % n;
	e.lerpfrac = f - floor(f);
	e.colormod = tint;
	addentity(e);
}

void Title_Quad(string sh, vector a, vector b, vector c, vector d, vector rgb, float alpha)
{
	R_BeginPolygon(sh, 0);
	R_PolygonVertex(a, '0 1 0', rgb, alpha);
	R_PolygonVertex(b, '0 0 0', rgb, alpha);
	R_PolygonVertex(c, '1 0 0', rgb, alpha);
	R_PolygonVertex(d, '1 1 0', rgb, alpha);
	R_EndPolygon();
}

// A light with no edges, always turned to the camera
void Title_Halo(vector o, float size, vector rgb, float alpha)
{
	vector r = v_right * size, u = v_up * size;
	Title_Quad("qdc_halo", o - r - u, o - r + u, o + r + u, o + r - u, rgb, alpha);
}

void Title_Mist(float z, float a, float k)
{
	float t = cltime, i, x, y;
	for (i = 0; i < 24; i++)
	{
		x = (i % 6) * 340 - 1000;
		y = floor(i / 6) * 260 - 60;
		vector sc = [t * 0.006 * (1 + k) + k * 0.3, t * 0.002 - k * 0.6, 0];
		float a0 = a * bound(0.12, (y + 60) / 420, 1), a1 = a * bound(0.12, (y + 320) / 420, 1);
		R_BeginPolygon("qdc_mist", 0);
		R_PolygonVertex([x, y, z], [x / 700, y / 420, 0] + sc, '0.22 0.33 0.38', a0);
		R_PolygonVertex([x, y + 260, z], [x / 700, (y + 260) / 420, 0] + sc, '0.22 0.33 0.38', a1);
		R_PolygonVertex([x + 340, y + 260, z], [(x + 340) / 700, (y + 260) / 420, 0] + sc, '0.22 0.33 0.38', a1);
		R_PolygonVertex([x + 340, y, z], [(x + 340) / 700, y / 420, 0] + sc, '0.22 0.33 0.38', a0);
		R_EndPolygon();
	}
}

void Title_Scene(float w, float h)
{
	float t = cltime, i, k;
	screen_size = [w, h, 0];
	clearscene();
	// Out on the water, lifting a little, and leaning after the pointer
	vector lean = [cursor_pos_x / w - 0.5, cursor_pos_y / h - 0.5, 0];
	player_org = [0, 40, 72];
	cam_origin = [74 + 7 * sin(t * 0.11) + lean_x * 9, -352 + 6 * sin(t * 0.07), 66 + 2.2 * sin(t * 0.43) - lean_y * 4];
	vector ang = vectoangles([44, 60, 95] - cam_origin);
	ang_x = -ang_x;
	ang_z = 0.35 * sin(t * 0.31);
	cam_first = FALSE;
	setproperty(VF_ORIGIN, cam_origin);
	setproperty(VF_ANGLES, ang);
	Camera_Lens(37);
	setproperty(VF_MINDIST, 8);
	Camera_SendCut(0, 0);
	setproperty(VF_DRAWCROSSHAIR, FALSE);
	setproperty(VF_DRAWENGINESBAR, FALSE);
	makevectors(ang);

	// Night, painted a long way off
	Title_Quad("qdc_night", '-1400 1420 -4', '-1400 1420 796', '1400 1420 796', '1400 1420 -4', '1 1 1', 1);

	Shadow_Frame();
	float flick = 1 + 0.05 * sin(t * 7.3) + 0.04 * sin(t * 12.7 + 1) + 0.05 * sin(t * 3.1);
	if (!Shadow_Lamp(TI_LAMP + '0 -2 15', 250 * flick, '1.5 0.86 0.38' * flick))
		dynamiclight_add(TI_LAMP + '0 -2 15', 250 * flick, '1.5 0.86 0.38' * flick);
	dynamiclight_add('70 -96 92', 230, '0.86 0.70 0.56');               // and a little from the water, or the soldier is only a shape
	dynamiclight_add('330 -230 200', 520, '0.30 0.44 0.75');              // the moon, on this side of them
	Shadow_Done();

	Title_Thing("title/joss.iqm", TI_JOSS, 292, 1, t / 4.2, 40, '1 1 1');
	Title_Thing("title/ranger.iqm", TI_SOLDIER, 236, 1, t / 12, 180, '1 1 1');
	Title_Thing("title/lantern.iqm", TI_LAMP, 20, 1, 0, 1, '1 1 1');
	Title_Thing("title/skiff.iqm", [186 + 2 * sin(t * 0.21), 74 + 3 * sin(t * 0.17), 1.2 + 1.1 * sin(t * 0.8)], 196 + 3 * sin(t * 0.13), 1, 0, 1, '1 1 1');
	for (i = 0; i < TI_TREES; i++)
	{
		vector q = ti_treeis[i];
		Title_Thing((q_x == 1) ? "title/cypress1.iqm" : "title/cypress2.iqm", ti_tree[i], q_z, q_y, t / 9 + i * 0.37, 48, '0.8 0.95 1.1');
	}

	Title_Mist(7, 0.5, 0);
	Title_Mist(19, 0.4, 1);
	Title_Halo(TI_LAMP + '0 -5 7', 11 * flick, '1 0.72 0.34', 0.6);
	Title_Halo(TI_LAMP + '0 -3 9', 86 * flick, '1 0.55 0.2', 0.32);
	Title_Halo('-140 108 104', 90, '1 0.5 0.18', 0.16);

	// Fireflies: each has a round of its own, and lights up now and then on it
	for (i = 0; i < TI_FLIES; i++)
	{
		float h1 = (i * 0.61803) % 1, h2 = (i * 0.75488) % 1, h3 = (i * 0.56984) % 1;
		vector o = [h1 * 900 - 300, h2 * 520 - 120, 12 + h3 * h3 * 90];
		o += [60 * sin(t * (0.10 + h2 * 0.12) + i) + 14 * sin(t * 0.9 + i * 2), 40 * sin(t * (0.09 + h3 * 0.1) + i * 3), 12 * sin(t * (0.3 + h1 * 0.4) + i)];
		k = pow(max(0, sin(t * (0.5 + h3 * 0.5) + i * 2.3)), 4);
		if (k < 0.02 || (o_x < 90 && o_y > -10))
			continue;
		Title_Halo(o, 1.6, '0.9 1 0.45', k);
		Title_Halo(o, 11, '0.5 0.8 0.2', k * 0.4);
	}
	setproperty(VF_VIEWENTITY, 0);
	renderscene();
}

// ---------------------------------------------------------------------------

// The menu, small, in the lower right corner
#define TM_CONTINUE 1
#define TM_NEW 2
#define TM_HOST 3
#define TM_JOIN 4
#define TM_SETTINGS 5
#define TM_QUIT 6
#define TM_BACK 7
#define TM_CONNECT 8

float ti_page;                  // 0 the menu, 1 hosting, 2 joining
float ti_pick, ti_over;         // the line the arrow keys are on, and the one under the pointer
float ti_many, ti_gone;         // how many lines; when something was chosen
float ti_what[8];
string ti_saved;                // "Warden, level 12|The Tithewood|Dec 27, 21:14"
float ti_looked;
string ti_room, ti_typed, ti_said;

string Level_Title(float n);    // hud.qc
string Class_Title(float c);

// The saved game lies on the host's own computer, so it can be read here
void Title_Look()
{
	float f = fopen("qdc_save.txt", FILE_READ), n = 0;
	string s, where = "", who = "", mine = cvar_string("qdc_me");
	ti_looked = TRUE;
	if (f < 0)
		return;
	while ((s = fgets(f)))
	{
		if (substring(s, 0, 2) == "C|" && tokenizebyseparator(s, "|") > 3)
			where = strcat(Level_Title(stof(argv(1))), stof(argv(2)) ? strcat(", run ", ftos(stof(argv(2)) + 1)) : "", stof(argv(5)) ? strcat(", Nightmare ", argv(5)) : "", "    ", argv(3));
		if (substring(s, 0, 2) == "H|" && tokenizebyseparator(s, "|") > 10)
		{
			n++;
			if (argv(1) == mine || n == 1)
				who = strcat(Class_Title(stof(argv(2))), ", level ", argv(9));
		}
	}
	fclose(f);
	if (n && where != "")
		ti_saved = strzone(strcat(who, (n > 2) ? strcat(", and ", ftos(n - 1), " others") : ((n > 1) ? ", and one other" : ""), "|", where));
}

string Title_Line(float k)
{
	switch (k)
	{
	case TM_CONTINUE: return "Continue";
	case TM_NEW: return ti_saved ? "New game" : "Start game";
	case TM_HOST: return "Host co-op";
	case TM_JOIN: return "Join a friend";
	case TM_SETTINGS: return "Settings";
	case TM_QUIT: return "Quit";
	case TM_CONNECT: return "Join";
	}
	return "Back";
}

void Title_List()
{
	ti_many = 0;
	if (ti_page == 2)
	{
		ti_what[ti_many++] = TM_CONNECT;
		ti_what[ti_many++] = TM_BACK;
		return;
	}
	if (ti_saved)
		ti_what[ti_many++] = TM_CONTINUE;
	ti_what[ti_many++] = TM_NEW;
	if (ti_page == 1)
	{
		ti_what[ti_many++] = TM_BACK;
		return;
	}
	ti_what[ti_many++] = TM_HOST;
	ti_what[ti_many++] = TM_JOIN;
	ti_what[ti_many++] = TM_SETTINGS;
	ti_what[ti_many++] = TM_QUIT;
}

void Title_Right(float x, float y, string s, float sz, vector rgb, float a)
{
	Text_Draw([x - Text_Width(s, FALSE, [sz, sz, 0]), y, 0], s, [sz, sz, 0], rgb, a, 0);
}

void Title_Menu(float w, float h, float u)
{
	if (!ti_looked)
		Title_Look();
	Title_List();
	float sz = 9 * u, row = 14.5 * u, right = w - 22 * u, i, a;
	float top = h - 20 * u - ti_many * row, y = top;
	ti_over = -1;
	if (set_open)
		return;
	if (player_localnum > 0)
	{
		Title_Right(right, h - 30 * u, "Waiting for your host to begin", sz, '1 0.82 0.55', 0.7 + 0.3 * sin(cltime * 2));
		ti_many = 0;
		return;
	}
	// A shade under it, for the sake of the letters
	for (i = 0; i < 12; i++)
		drawfill([w - (190 - i * 11) * u, top - 40 * u, 0], [11 * u + ((i == 11) ? 60 * u : 0), h - top + 40 * u, 0], '0 0.01 0.02', 0.045 * i, 0);
	if (ti_page == 1)
	{
		Title_Right(right, top - 33 * u, strcat("Room name: ", ti_room), 9 * u, '1 0.82 0.45', 1);
		Title_Right(right, top - 20 * u, "Copied. Send it to your friends, then begin.", 6.6 * u, '0.8 0.78 0.7', 1);
	}
	if (ti_page == 2)
	{
		Title_Right(right, top - 45 * u, "Room name, or address", 6.6 * u, '0.8 0.78 0.7', 1);
		vector bp = [right - 128 * u, top - 34 * u, 0], bs = [128 * u, 18 * u, 0];
		drawfill(bp - [u, u, 0], bs + [2 * u, 2 * u, 0], '0.55 0.33 0.16', 0.9, 0);
		drawfill(bp, bs, '0.03 0.03 0.04', 0.95, 0);
		string t = strcat(ti_typed, (floor(cltime * 2) % 2) ? "_" : " ");
		float fs = Text_Fit(t, 8.4 * u, 120 * u);
		Text_Draw(bp + [5 * u, 4.5 * u, 0], t, [fs, fs, 0], '1 0.95 0.82', 1, 0);
	}
	for (i = 0; i < ti_many; i++)
	{
		string s = Title_Line(ti_what[i]);
		float wide = Text_Width(s, FALSE, [sz, sz, 0]);
		if (Inv_CursorIn([right - max(wide, 60 * u) - 8 * u, y - 2 * u, 0], [max(wide, 60 * u) + 16 * u, row, 0]))
		{
			ti_over = i;
			ti_pick = i;
		}
		a = (i == ti_pick);
		Title_Right(right, y, s, sz, a ? '1 0.78 0.36' : '0.84 0.82 0.76', 1);
		if (a)
			drawfill([right + 5 * u, y + 1 * u, 0], [2 * u, 10 * u, 0], '1 0.5 0.16', 0.7 + 0.3 * sin(cltime * 4), 0);
		if (a && ti_what[i] == TM_CONTINUE)
		{
			tokenizebyseparator(ti_saved, "|");
			string who = argv(0), where = argv(1);
			Title_Right(right - wide - 12 * u, y - 1 * u, who, 6.4 * u, '1 0.86 0.62', 1);
			Title_Right(right - wide - 12 * u, y + 7 * u, where, 6 * u, '0.75 0.76 0.74', 1);
		}
		y += row;
	}
	if (ti_said)
		Title_Right(right, h - 13 * u, ti_said, 6 * u, '1 0.6 0.4', 1);
}

void Title_Do(float k)
{
	if (ti_gone)
		return;
	localsound("misc/menu2.wav");
	ti_said = __NULL__;
	switch (k)
	{
	case TM_CONTINUE:
	case TM_NEW:
		ti_gone = cltime;
		return;
	case TM_HOST:
		if (!ti_room)
			ti_room = strzone(sprintf("qdc%d%d", 1000 + floor(random() * 8999), 1000 + floor(random() * 8999)));
		localcmd(strcat("sv_public /", ti_room, "\n"));
		clipboard_set(0, ti_room);
		ti_page = 1;
		ti_pick = 0;
		return;
	case TM_JOIN:
		ti_page = 2;
		ti_pick = 0;
		if (!ti_typed)
			ti_typed = "";
		return;
	case TM_CONNECT:
		if (ti_typed == "")
			return;
		// An address has a dot or a colon in it. Anything else is a room name, and
		// they all begin the same way, so the number is enough.
		if (ti_typed == ftos(stof(ti_typed)) || (strlen(ti_typed) > 5 && str2chr(ti_typed, 0) <= '9' && str2chr(ti_typed, 0) >= '0' && strstrofs(ti_typed, ".", 0) < 0 && strstrofs(ti_typed, ":", 0) < 0))
			ti_typed = strzone(strcat("qdc", ti_typed));
		localcmd(strcat("connect ", (strstrofs(ti_typed, ".", 0) < 0 && strstrofs(ti_typed, ":", 0) < 0 && substring(ti_typed, 0, 1) != "/") ? "/" : "", ti_typed, "\n"));
		return;
	case TM_SETTINGS:
		set_open = TRUE;
		return;
	case TM_QUIT:
		localcmd("quit force\n");
		return;
	case TM_BACK:
		if (ti_page == 1)
			localcmd("sv_public 0\n");
		ti_pick = 0;
		ti_page = 0;
	}
}

void Title_Type(string s)
{
	float i, c;
	string t = ti_typed;
	for (i = 0; i < strlen(s); i++)
	{
		c = str2chr(s, i);
		if ((c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '.' || c == ':' || c == '/' || c == '-' || c == '_' || c == '[' || c == ']')
			if (strlen(t) < 60)
				t = strcat(t, chr2str(c));
	}
	ti_typed = strzone(t);
}

// Keys and clicks. (Moving the pointer is as everywhere: input.qc.)
float Title_Key(float k, float c)
{
	if (set_open)
	{
		if (k == K_MOUSE1 || k == K_MOUSE2)
		{
			if (key_wait && k != K_MOUSE1 && Set_Key(k))
				return TRUE;
			return Set_Click((k == K_MOUSE1) ? 1 : 2);
		}
		if (Set_Key(k))
			return TRUE;
		if (k == K_ESCAPE || Key_Act(k) == ACT_SETTINGS)
		{
			set_open = FALSE;
			Set_Save();
			return TRUE;
		}
		return FALSE;
	}
	if (k == K_MOUSE1)
	{
		if (ti_over >= 0)
			Title_Do(ti_what[ti_over]);
		return TRUE;
	}
	if (k == K_ESCAPE && ti_page)
	{
		Title_Do(TM_BACK);
		return TRUE;
	}
	if (k == K_UPARROW || k == K_DOWNARROW)
	{
		ti_pick = (ti_pick + ((k == K_UPARROW) ? ti_many - 1 : 1)) % max(1, ti_many);
		localsound("misc/menu1.wav");
		return TRUE;
	}
	if (k == K_ENTER || k == K_KP_ENTER)
	{
		if (ti_pick < ti_many)
			Title_Do(ti_what[ti_pick]);
		return TRUE;
	}
	if (ti_page == 2)
	{
		if (k == K_BACKSPACE)
			ti_typed = strzone(substring(ti_typed, 0, max(0, strlen(ti_typed) - 1)));
		else if (c >= 32 && c < 127)
			Title_Type(chr2str(c));
		else
			return FALSE;
		return TRUE;
	}
	return FALSE;
}

void Title_Logo(float w, float h, float u)
{
	vector sz = [h * 0.92, h * 0.46, 0], p = [(w - sz_x) / 2, h * 0.035, 0];
	drawpic(p, "title/logo.tga", sz, '1 1 1', 1, 0);
	float t = cltime;
	drawpic(p, "title/logo_glow.tga", sz, '1 1 1', 0.72 + 0.2 * sin(t * 1.1) + 0.08 * sin(t * 2.7), 1);
}

float ti_began, ti_sent;
void Title_View(float w, float h)
{
	if (!ti_began)
		ti_began = cltime;
	drawfill('0 0 0', [w, h, 0], '0 0 0', 1, 0);
	if (cvar_string("r_postprocshader") != "")
		cvar_set("r_postprocshader", "");
	Title_Scene(w, h);
	float u = h / 400;
	Text_Frame(h);
	Title_Logo(w, h, u);
	Title_Menu(w, h, u);
	Set_Draw(w, h, u);
	// Out of the dark, and into it again
	float dark = 1 - bound(0, (cltime - ti_began) / 2.5, 1);
	if (ti_gone)
	{
		dark = bound(0, (cltime - ti_gone) / 0.8, 1);
		if (dark >= 1 && !ti_sent)
		{
			ti_sent = TRUE;
			localcmd((ti_what[ti_pick] == TM_CONTINUE) ? "cmd qdc_title continue\n" : "cmd qdc_title new\n");
		}
	}
	if (dark > 0)
		drawfill('0 0 0', [w, h, 0], '0 0 0', dark, 0);
}
