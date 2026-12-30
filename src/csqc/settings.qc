// settings.qc
// The settings screen (O), in groups: a list of them at the left, and what is in the
// one you picked at the right. The last two are special: the team's rules, which only
// the host can change, and the keys (keys.qc). While it's open you can also drag the
// minimap anywhere with the mouse. Choices are saved in qdc/data/qdc_settings.txt.

#define SET_COUNT 38
#define SET_FILE "qdc_settings.txt"

float Hud_Wrap(vector pos, string s, float sz, float maxw, vector rgb);   // hud.qc
void Notice_Sample(float x, float bottom, float room, float u);           // notices.qc
var float autocvar_qdc_help = 1;   // show the controls in the corner (set to 0 to hide)
float set_drag;          // what the mouse is holding: 0 nothing, 1..n a slider, 100 the minimap
vector set_grab;         // where on the minimap it was grabbed
vector set_pos, set_size;
float set_row;           // height of one row
float set_u;             // one pixel of our pixel art
float set_left;          // where the rows begin

string Set_Name(float i)
{
	switch (i)
	{
	case 1: return "Show the small map";
	case 2: return "Small map size";
	case 3: return "Small map opacity";
	case 4: return "Small map area";
	case 5: return "Camera angle";
	case 6: return "Camera distance";
	case 7: return "Screen shake";
	case 8: return "Show help text";
	case 9: return "Music volume";
	case 10: return "Darkness";
	case 11: return "Cursor size";
	case 12: return "First person";
	case 13: return "Look speed";
	case 14: return "Always sprint";
	case 15: return "Status bar size";
	case 16: return "Life as a number";
	case 17: return "Show item names";
	case 18: return "Madness effects";
	case 19: return "Shadows";
	case 20: return "Relief in stone";
	case 34: return "Water";
	case 35: return "Camera moves by itself";
	case 21: return "Glow";
	case 22: return "Dust and embers";
	case 23: return "Fog";
	case 24: return "Big map opacity";
	case 25: return "Big map area";
	case 38: return "Big map place";
	case 26: return "Extra effects";
	case 27: return "Smooth edges";
	case 28: return "Sharper textures";
	case 29: return "Text size";
	case 30: return "Monsters behind walls";
	case 31: return "Good and bad effects";
	case 32: return "Keep mouse in the window";
	case 33: return "Screen";
	case 36: return "Message size";
	case 37: return "Message time";
	}
	return "";
}
string Set_Cvar(float i)
{
	switch (i)
	{
	case 1: return "qdc_map";
	case 2: return "qdc_map_size";
	case 3: return "qdc_map_alpha";
	case 4: return "qdc_map_zoom";
	case 5: return "qdc_cam_pitch";
	case 6: return "qdc_cam_dist";
	case 7: return "qdc_shake";
	case 8: return "qdc_help";
	case 9: return "qdc_music";
	case 10: return "qdc_dark";
	case 11: return "qdc_cursor";
	case 12: return "qdc_fp";
	case 13: return "qdc_fp_sens";
	case 14: return "qdc_run";
	case 15: return "qdc_hud";
	case 16: return "qdc_lifenum";
	case 17: return "qdc_names";
	case 18: return "qdc_insane";
	case 19: return "qdc_shadows";
	case 20: return "qdc_relief";
	case 21: return "qdc_bloom";
	case 22: return "qdc_air";
	case 23: return "qdc_fog";
	case 24: return "qdc_big_alpha";
	case 25: return "qdc_big_tiles";
	case 38: return "qdc_big_side";
	case 26: return "qdc_fx";
	case 27: return "qdc_edges";
	case 28: return "qdc_sharp";
	case 29: return "qdc_text";
	case 30: return "qdc_xray";
	case 31: return "qdc_signs";
	case 32: return "qdc_mouselock";
	case 34: return "qdc_water";
	case 35: return "qdc_cam_turn";
	case 36: return "qdc_msg_size";
	case 37: return "qdc_msg_time";
	case 33: return "vid_fullscreen";        // the engine's own: 0 a window, 1 fullscreen, 2 borderless
	}
	if (i == SET_COUNT + 4) return "qdc_pass";          // the host's rule (ssqc/rules.qc)
	return (i == SET_COUNT + 1) ? "qdc_map_x" : ((i == SET_COUNT + 2) ? "qdc_map_y" : "qdc_me");     // the last four have no slider
}
// Lowest value, highest value, 1 if it's an on/off switch, 2 for a few steps, 3 for the screen
vector Set_Range(float i)
{
	switch (i)
	{
	case 2: return '0.15 0.8 0';
	case 3: return '0.1 1 0';
	case 4: return '14 64 0';
	case 5: return '38 75 0';
	case 6: return [CAM_NEAR, CAM_FAR, 0];
	case 7: return '0 1.5 0';
	case 9: return '0 1 0';
	case 10: return '0 1.3 0';
	case 11: return '0.6 2 0';
	case 13: return '0.2 3 0';
	case 15: return '0.4 1.2 0';
	case 19: case 26: case 27: return '0 2 2';
	case 34: return '1 2 2';
	case 20: return '0 1.5 0';
	case 21: case 23: return '0 1 0';
	case 24: return '0.1 1 0';
	case 25: return [BIG_NEAR, BIG_FAR, 0];
	case 38: return '0 2 4';
	case 29: return '0.85 1.3 0';
	case 36: return '0.7 1.6 0';
	case 37: return '0.5 2.5 0';
	case 33: return '0 2 3';
	}
	return '0 1 1';
}
string Set_Value(float i, float v)
{
	vector r = Set_Range(i);
	if (r_z == 4) return (v > 1) ? "Right" : (v ? "Middle" : "Left");
	if (r_z == 3) return (v == 2) ? "Borderless" : (v ? "Fullscreen" : "Window");
	if (r_z == 2) return (v > 1) ? "Full" : (v ? "Simple" : "Off");
	if (r_z) return v ? "On" : "Off";
	if (i == 5) return sprintf("%d deg", v);
	if (i == 4 || i == 25) return sprintf("%d tiles", v);
	return sprintf("%d%%", 100 * v / ((i == 6) ? 800 : 1));
}

// A number of this game's own, so that a host's saved game knows whose hero is
// whose (ssqc/save.qc). Nothing about you or your computer is in it.
var string autocvar_qdc_me = "";

void Set_Save()
{
	float f = fopen(SET_FILE, FILE_WRITE), i;
	if (f < 0)
		return;
	for (i = 1; i <= SET_COUNT + 4; i++)
		if (cvar_string(Set_Cvar(i)) != "")
			fputs(f, strcat(Set_Cvar(i), " ", cvar_string(Set_Cvar(i)), "\n"));
	for (i = 1; i < ACT_COUNT; i++)
		fputs(f, sprintf("key %s %g %g\n", Act_Word(i), key_one[i], key_two[i]));
	fclose(f);
}

float sharp_was, sharp_until;     // see Sharp_Cover

// A window, the whole screen, or a window without edges as large as the screen (which
// lets you go to another program and back without the screen going black).
void Set_Screen(float v)
{
	if (cvar("vid_fullscreen") == v)
		return;
	localcmd(sprintf("vid_fullscreen %g\nvid_restart\n", v));
}

void Set_Load()
{
	sharp_was = cvar("qdc_sharp") + 1;
	Keys_Default();
	float f = fopen(SET_FILE, FILE_READ), i;
	if (f < 0)
		return;
	string s;
	while ((s = fgets(f)))
	{
		if (tokenize(s) < 2)
			continue;
		if (argv(0) == "key")
		{
			for (i = 1; i < ACT_COUNT; i++)
				if (argv(1) == Act_Word(i))
					Key_Put(i, stof(argv(2)), stof(argv(3)));
			continue;
		}
		// Up to round 52 the big map showed 56 tiles unless you chose otherwise. Keep a choice.
		if (argv(0) == "qdc_big_zoom" && stof(argv(1)) != 56)
			cvar_set("qdc_big_tiles", argv(1));
		for (i = 1; i <= SET_COUNT + 4; i++)
			if (argv(0) == Set_Cvar(i))
			{
				if (i == 33)
					Set_Screen(stof(argv(1)));
				else
					cvar_set(argv(0), argv(1));
			}
	}
	fclose(f);
}

void Set_Reset()
{
	cvar_set("qdc_map", "1");
	cvar_set("qdc_names", "0");
	cvar_set("qdc_insane", "1");
	cvar_set("qdc_map_x", "1");
	cvar_set("qdc_map_y", "0");
	cvar_set("qdc_map_size", "0.36");
	cvar_set("qdc_map_alpha", "0.6");
	cvar_set("qdc_map_zoom", "30");
	cvar_set("qdc_cam_pitch", "50");
	cvar_set("qdc_cam_dist", "800");
	cvar_set("qdc_cam_turn", "1");
	cvar_set("qdc_shake", "1");
	cvar_set("qdc_help", "1");
	cvar_set("qdc_music", "0.7");
	cvar_set("qdc_dark", "1");
	cvar_set("qdc_cursor", "1");
	cvar_set("qdc_fp", "0");
	cvar_set("qdc_fp_sens", "1");
	cvar_set("qdc_run", "0");
	cvar_set("qdc_hud", "0.78");
	cvar_set("qdc_lifenum", "0");
	cvar_set("qdc_shadows", "2");
	cvar_set("qdc_relief", "1");
	cvar_set("qdc_bloom", "0.3");
	cvar_set("qdc_air", "1");
	cvar_set("qdc_fog", "1");
	cvar_set("qdc_big_alpha", "0.45");
	cvar_set("qdc_big_tiles", ftos(BIG_TILES));
	cvar_set("qdc_big_side", "1");
	cvar_set("qdc_fx", "2");
	cvar_set("qdc_water", "2");
	cvar_set("qdc_edges", "0");
	cvar_set("qdc_sharp", "1");
	cvar_set("qdc_text", "1");
	cvar_set("qdc_msg_size", "1");
	cvar_set("qdc_msg_time", "1");
	cvar_set("qdc_xray", "1");
	cvar_set("qdc_signs", "1");
	cvar_set("qdc_mouselock", "1");
	Keys_Default();
}

// ---------------------------------------------------------------------------
// The groups
// ---------------------------------------------------------------------------
enum { TAB_VIEW, TAB_MAP, TAB_SCREEN, TAB_GRAPHICS, TAB_PLAY, TAB_TEAM, TAB_KEYS, TAB_CREDITS, TAB_COUNT };
float set_tab;
float key_wait;              // a key is being chosen: what for, + 100 if it is the second one
string set_said;             // the line at the bottom, for a moment
float set_saidat;

string Tab_Name(float t)
{
	switch (t)
	{
	case TAB_VIEW: return "Camera";
	case TAB_MAP: return "Map";
	case TAB_SCREEN: return "Text and bars";
	case TAB_GRAPHICS: return "Graphics";
	case TAB_PLAY: return "Play and sound";
	case TAB_TEAM: return "Team and difficulty";
	case TAB_KEYS: return "Keys";
	case TAB_CREDITS: return "Credits";
	}
	return "";
}
string Tab_Rows(float t)
{
	switch (t)
	{
	case TAB_VIEW: return "6 5 35 7 12 13";
	case TAB_MAP: return "1 2 3 4 24 25 38";
	case TAB_SCREEN: return "29 36 37 15 16 17 8 11";
	case TAB_GRAPHICS: return "33 10 28 19 20 34 21 22 23 26 27";
	case TAB_PLAY: return "14 32 30 31 18 9";
	}
	return "";
}
string Tab_Hint(float t)
{
	switch (t)
	{
	case TAB_VIEW: return "The mouse wheel changes the distance as well";
	case TAB_SCREEN: return "Messages tell you what happens. The shortest still leave time to read them";
	case TAB_MAP: return "Drag the small map to move it. On the big one, Alt and the wheel zoom, and the arrow keys move it";
	case TAB_GRAPHICS: return "If it runs slowly: extra effects, shadows, water and relief cost the most";
	case TAB_PLAY: return "Red shapes are monsters after you, behind something that hides them";
	case TAB_TEAM: return "These count for everybody, and only the host can change them";
	case TAB_CREDITS: return "The full licences are in the game's folder";
	case TAB_KEYS: return "Click a box, then press the key. Delete empties it, Escape leaves it";
	}
	return "";
}

#define SET_TABS 88          // width of the list of groups
float Set_Rows() { return tokenize(Tab_Rows(set_tab)); }
float Set_Which(float row) { tokenize(Tab_Rows(set_tab)); return stof(argv(row)); }
vector Set_Body() { return set_pos + [(SET_TABS + 16) * set_u, 32 * set_u, 0]; }
float Set_Wide() { return set_size_x - (SET_TABS + 28) * set_u; }
vector Set_BarPos(float row) { return Set_Body() + [Set_Wide() * 0.47, row * set_row, 0]; }
vector Set_BarSize() { return [Set_Wide() * 0.33, 8 * set_u, 0]; }
vector Set_TabPos(float t) { return set_pos + [8 * set_u, (30 + t * 19) * set_u, 0]; }

float Set_Button(vector p, string t, float u, float draw)
{
	vector s = [Text_Width(t, FALSE, [7 * u, 7 * u, 0]) + 12 * u, 14 * u, 0];
	float over = Inv_CursorIn(p, s);
	if (draw)
	{
		drawfill(p, s, over ? '0.5 0.2 0.08' : '0.2 0.12 0.08', 1, 0);
		drawfill(p, [s_x, max(1, 0.6 * u), 0], '0.62 0.45 0.26', 1, 0);
		Inv_Text(p + [6 * u, 3 * u, 0], t, 7 * u, over ? '1 0.95 0.8' : '1 0.82 0.55');
	}
	return over;
}

// The team's rules. They live on the server, which tells everybody (STAT_QDC_RULES).
float Rule_Pass() { return getstatf(STAT_QDC_RULES) & 1; }
float Rule_Tier() { return floor((getstatf(STAT_QDC_RULES) & 255) / 2); }
float Rule_Host() { return getstatf(STAT_QDC_RULES) & 256; }
string Tier_Name(float t) { return t ? strcat("Nightmare ", ftos(t)) : "Normal"; }

// How much more than Normal a step is, here, in percent: 1 health, 2 blows, 3 experience
float Tier_More(float t, float what)
{
	float place = getstatf(STAT_QDC_LEVEL), run = getstatf(STAT_QDC_RUN), a, b;
	if (!place)
		place = 1;                 // in the town: as it will be below
	team_level = getstatf(STAT_QDC_LVL);      // near enough: the others are not far off
	a = Threat_Of(place, run, 0);
	b = Threat_Of(place, run, t);
	if (what == 1) return rint(100 * Threat_Health(b) / Threat_Health(a) - 100);
	if (what == 2) return rint(100 * Threat_Damage(b) / Threat_Damage(a) - 100);
	return rint(100 * Threat_Xp(b, t) / Threat_Xp(a, 0) - 100);
}

// What the mouse is on: 1 fewer, 2 more, 3 walking through each other
float rule_hover;
void Set_Team(vector o, float wide, float u)
{
	float t = Rule_Tier(), host = Rule_Host(), y = 0;
	vector p;
	rule_hover = 0;
	Inv_Text(o, "Difficulty", 8 * u, '1 0.82 0.55');
	string n = Tier_Name(t);
	p = o + [wide * 0.42, -2 * u, 0];
	if (Set_Button(p, "<", u, host && t > 0) && t > 0)
		rule_hover = 1;
	Inv_Text(p + [22 * u + (76 * u - Text_Width(n, FALSE, [8 * u, 8 * u, 0])) / 2, 2.6 * u, 0], n, 8 * u, t ? '1 0.45 0.3' : '1 0.95 0.85');
	if (Set_Button(p + [100 * u, 0, 0], ">", u, host && t < TIER_MAX) && t < TIER_MAX)
		rule_hover = 2;
	y = 18 * u;
	string s = "Monsters everywhere, not only below the portal, get tougher and hit harder with every step. They leave better things behind, and teach you only a little more. It counts at once, and is kept with your saved game.";
	y += Hud_Wrap(o + [0, y, 0], s, 6.4 * u, wide, '0.8 0.74 0.64');
	if (t)
		y += 3 * u + Hud_Wrap(o + [0, y + 3 * u, 0], sprintf("Now: about %d%% more health, %d%% harder blows, %d%% more experience than Normal", Tier_More(t, 1), Tier_More(t, 2), Tier_More(t, 3)), 6.4 * u, wide, '1 0.6 0.4');
	y += 16 * u;
	Inv_Text(o + [0, y, 0], "Heroes pass through each other", 8 * u, '1 0.82 0.55');
	if (Set_Button(o + [wide - 34 * u, y - 2 * u, 0], Rule_Pass() ? "On" : "Off", u, TRUE))
		rule_hover = 3;
	y += 16 * u;
	y += Hud_Wrap(o + [0, y, 0], Rule_Pass() ? "Nobody blocks a doorway, and shots fly past friends." : "Friends are solid: they block doorways, and they stop your shots.", 6.4 * u, wide, '0.8 0.74 0.64');
	if (!host)
		Inv_Text(o + [0, y + 12 * u, 0], "Your host sets these", 7 * u, '1 0.6 0.4');
}

// Who made what, and on what terms. LICENSE and README.md have the same.
void Set_Credits(vector o, float wide, float u)
{
	string t = "", s = "";
	float y = 0;
	for (float i = 0; i < 6; i++)
	{
		switch (i)
		{
		case 0: t = "QDC"; s = "Code, art and music: MIT licence, copyright (c) 2026 QDC contributors."; break;
		case 1: t = "Engine"; s = "FTEQW by the FTE team, GNU GPL version 2. The shader for moving lights is adapted from it, under the same licence."; break;
		case 2: t = "Wall and floor textures"; s = "Based on LibreQuake, copyright (c) 2019-2023 contributors to the LibreQuake project. BSD licence."; break;
		case 3: t = "Lettering"; s = "Barlow Semi Condensed, copyright 2017 The Barlow Project Authors. On the map of the country, IM Fell English, copyright 2010 Igino Marini. SIL Open Font License 1.1."; break;
		case 4: t = "Voices"; s = "Made with the speech synthesiser Kokoro. They are nobody's real voice."; break;
		case 5: t = "Quake"; s = "QDC is an unofficial fan mod. Quake is a trademark of id Software. QDC is not made, checked or supported by id Software, and contains none of its game files."; break;
		}
		Inv_Text(o + [0, y, 0], t, 7.4 * u, '1 0.82 0.55');
		y += 10 * u;
		y += Hud_Wrap(o + [0, y, 0], s, 6.2 * u, wide, '0.86 0.8 0.7') + 6 * u;
	}
}

float key_hover;
void Set_Keys(vector o, float wide, float u)
{
	float a, half = ceil((ACT_COUNT - 1) / 2), colw = wide / 2 - 5 * u, rh = min(13.1, 197 / half) * u, k;
	key_hover = 0;
	for (a = 1; a < ACT_COUNT; a++)
	{
		vector p = o + [(a > half) ? colw + 10 * u : 0, ((a - 1) % half) * rh, 0];
		Inv_Text(p + [0, 2.2 * u, 0], Act_Name(a), Text_Fit(Act_Name(a), 6.2 * u, colw - 81 * u), '0.9 0.83 0.7');
		for (k = 0; k < 2; k++)
		{
			vector b = p + [colw - (k ? 38 : 78) * u, 0, 0], bs = [37 * u, rh - 1.2 * u, 0];
			float over = Inv_CursorIn(b, bs), id = a + k * 100, wait = (key_wait == id);
			if (over)
				key_hover = id;
			drawfill(b, bs, wait ? '0.6 0.25 0.05' * (0.8 + 0.2 * sin(time * 8)) : (over ? '0.36 0.2 0.1' : '0.13 0.1 0.08'), 1, 0);
			string t = wait ? "press..." : Key_Name(k ? key_two[a] : key_one[a]);
			float fs = Text_Fit(t, 6 * u, bs_x - 3 * u);
			Inv_Text(b + [(bs_x - Text_Width(t, FALSE, [fs, fs, 0])) / 2, 2.2 * u, 0], t, fs, '1 0.95 0.82');
		}
	}
}

// The next key pressed is the one. TRUE if it was for us.
float Set_Key(float k)
{
	if (!key_wait)
		return FALSE;
	float second = (key_wait > 100), act = key_wait - second * 100, had = Key_Act(k);
	key_wait = 0;
	if (k == K_ESCAPE)
		return TRUE;
	if (k == K_DEL || k == K_BACKSPACE)
	{
		Key_Put(act, second ? key_one[act] : 0, second ? 0 : key_two[act]);
		if (act == ACT_SETTINGS && !key_one[act] && !key_two[act])
			Key_Put(act, 'o', 0);           // there has to be a way back in here
	}
	else
	{
		Key_Assign(act, second, k);
		set_said = "";
		if (had && had != act)
			set_said = strcat(Key_Name(k), " did something else before: ", Act_Name(had));
		set_saidat = time;
	}
	Set_Save();
	return TRUE;
}

// "Sharper textures" was just switched: the engine needs a moment to read the others
// and draws a chequered pattern until it has them, so keep that out of sight.
void Sharp_Cover(float w, float h, float u)
{
	float on = cvar("qdc_sharp") + 1;
	if (on != sharp_was)
	{
		sharp_until = cltime + ((on > 1) ? 1.6 : 0.8);
		sharp_was = on;
	}
	if (cltime > sharp_until)
		return;
	drawfill('0 0 0', [w, h, 0], '0 0 0', 1, 0);
	Inv_Text([w / 2 - 60 * u, h * 0.45, 0], "Loading textures", 8 * u, '0.87 0.76 0.57');
}

void Set_Draw(float w, float h, float u)
{
	Sharp_Cover(w, h, u);
	if (!set_open)
		return;
	set_u = u;
	set_row = 17 * u;
	set_size = [min(430 * u, w - 8 * u), 262 * u, 0];
	set_pos = [(w - set_size_x) / 2, max(4 * u, (h - 44 * u - set_size_y) / 2), 0];
	set_left = set_pos_x + (SET_TABS + 16) * u;

	float i, n;
	// Dragging
	if (set_drag == 100)
	{
		float free_x = w - mm_size_x - 16 * u, free_y = h - mm_size_y - 16 * u;
		cvar_set("qdc_map_x", sprintf("%.3f", bound(0, (cursor_pos_x - set_grab_x - 8 * u) / max(1, free_x), 1)));
		cvar_set("qdc_map_y", sprintf("%.3f", bound(0, (cursor_pos_y - set_grab_y - 8 * u) / max(1, free_y), 1)));
	}
	else if (set_drag)
	{
		vector bp = Set_BarPos(0), bs = Set_BarSize(), r = Set_Range(set_drag);
		float t = bound(0, (cursor_pos_x - bp_x) / bs_x, 1);
		cvar_set(Set_Cvar(set_drag), sprintf("%.3f", r_x + t * (r_y - r_x)));
	}

	// Show that the minimap can be grabbed
	if (set_tab == TAB_MAP)
	{
		drawfill(mm_pos, [mm_size_x, 10 * u, 0], '0 0 0', 0.7, 0);
		Inv_Text(mm_pos + [4 * u, 2 * u, 0], "Drag me", 6 * u, '1 0.88 0.5' * (0.75 + 0.25 * sin(time * 5)));
	}

	drawfill(set_pos + [4 * u, 5 * u, 0], set_size, '0 0 0', 0.45, 0);
	drawfill(set_pos, set_size, '0.055 0.038 0.032', 0.98, 0);
	drawfill(set_pos + [0, 26 * u, 0], [(SET_TABS + 8) * u, set_size_y - 26 * u, 0], '0 0 0', 0.35, 0);
	Frame_Draw(set_pos, set_size, u, 1);
	Text_Title(set_pos + [12 * u, 10 * u, 0], "SETTINGS", 10 * u, '0.87 0.76 0.57', 1);
	for (i = 0; i < TAB_COUNT; i++)
	{
		vector tp = Set_TabPos(i), ts = [SET_TABS * u, 17 * u, 0];
		float on = (i == set_tab), overt = Inv_CursorIn(tp, ts);
		drawfill(tp, ts, on ? '0.42 0.18 0.08' : '0.14 0.1 0.08', (on || overt) ? 1 : 0.7, 0);
		if (on)
			drawfill(tp, [2 * u, ts_y, 0], '1 0.7 0.3', 1, 0);
		Inv_Text(tp + [7 * u, 4.6 * u, 0], Tab_Name(i), 7 * u, (on || overt) ? '1 0.95 0.82' : '0.78 0.7 0.57');
	}
	Inv_Text(Set_Body() - [0, 19 * u, 0], Tab_Name(set_tab), 9 * u, '1 0.75 0.42');

	if (set_tab == TAB_KEYS)
		Set_Keys(Set_Body(), Set_Wide(), u);
	else if (set_tab == TAB_TEAM)
		Set_Team(Set_Body(), Set_Wide(), u);
	else if (set_tab == TAB_CREDITS)
		Set_Credits(Set_Body(), Set_Wide(), u);
	else
	{
		n = Set_Rows();
		for (float row = 0; row < n; row++)
		{
			i = Set_Which(row);
			vector p = Set_BarPos(row), s = Set_BarSize(), rg = Set_Range(i);
			float v = cvar(Set_Cvar(i)), over = Inv_CursorIn([set_left, p_y - 4 * u, 0], [Set_Wide(), set_row, 0]);
			Inv_Text([set_left, p_y, 0], Set_Name(i), 7.4 * u, over ? '1 0.95 0.8' : '0.88 0.8 0.67');
			drawfill(p - [u, u, 0], s + [2 * u, 2 * u, 0], '0.36 0.28 0.19', 1, 0);
			drawfill(p, s, '0.05 0.04 0.04', 1, 0);
			float fr = (rg_z == 3) ? ((v == 2) ? 0.5 : v) : (rg_z == 1) ? (v ? 1 : 0) : bound(0, (v - rg_x) / (rg_y - rg_x), 1);
			drawfill(p, [s_x * fr, s_y, 0], over ? '0.8 0.45 0.18' : '0.58 0.32 0.14', 1, 0);
			if (!rg_z || rg_z == 4)
				drawfill(p + [s_x * fr - 1.5 * u, -2 * u, 0], [3 * u, s_y + 4 * u, 0], '0.95 0.84 0.62', 1, 0);
			Inv_Text([p_x + s_x + 8 * u, p_y, 0], Set_Value(i, v), 7.2 * u, '1 0.92 0.75');
		}
		if (set_tab == TAB_SCREEN)
			Notice_Sample(set_left + Set_Wide() / 2, set_pos_y + set_size_y - 36 * u, Set_Wide() - 50 * u, u);
	}

	string say = (set_said != "" && time < set_saidat + 6 && time >= set_saidat) ? set_said : Tab_Hint(set_tab);
	Inv_Text([set_left, set_pos_y + set_size_y - 31 * u, 0], say, 6 * u, '0.85 0.75 0.6');
	Set_Button([set_left, set_pos_y + set_size_y - 20 * u, 0], "Reset everything", u, TRUE);
	Set_Button([set_pos_x + set_size_x - 70 * u, set_pos_y + set_size_y - 20 * u, 0], strcat("Close (", Key_For(ACT_SETTINGS), ")"), u, TRUE);
}

// Mouse clicks while the screen is open. Returns TRUE if the click was ours.
float Set_Click(float button)
{
	if (!set_open)
		return FALSE;
	float i, n, u = set_u;
	key_wait = 0;
	for (i = 0; i < TAB_COUNT; i++)
		if (Inv_CursorIn(Set_TabPos(i), [SET_TABS * u, 17 * u, 0]))
		{
			set_tab = i;
			set_said = "";
			return TRUE;
		}
	if (Set_Button([set_left, set_pos_y + set_size_y - 20 * u, 0], "Reset everything", u, FALSE))
		Set_Reset();
	else if (Set_Button([set_pos_x + set_size_x - 70 * u, set_pos_y + set_size_y - 20 * u, 0], strcat("Close (", Key_For(ACT_SETTINGS), ")"), u, FALSE))
	{
		set_open = FALSE;
		Set_Save();
	}
	else if (set_tab == TAB_KEYS)
		key_wait = key_hover;
	else if (set_tab == TAB_TEAM)
	{
		if (rule_hover == 3)
			localcmd(strcat("cmd qdc_rule pass ", Rule_Pass() ? "0\n" : "1\n"));
		else if (rule_hover)
			localcmd(sprintf("cmd qdc_rule tier %g\n", Rule_Tier() + ((rule_hover == 1) ? -1 : 1)));
	}
	else
	{
		n = Set_Rows();
		for (float row = 0; row < n; row++)
		{
			i = Set_Which(row);
			vector p = Set_BarPos(row);
			if (!Inv_CursorIn([set_left, p_y - 4 * u, 0], [Set_Wide(), set_row, 0]))
				continue;
			vector r = Set_Range(i);
			if (r_z == 3)
				Set_Screen((cvar("vid_fullscreen") == 2) ? 1 : (cvar("vid_fullscreen") ? 0 : 2));
			else if (r_z == 2 || r_z == 4)
			{
				cvar_set(Set_Cvar(i), ftos((cvar(Set_Cvar(i)) >= 2) ? r_x : cvar(Set_Cvar(i)) + 1));
				if (i == 34 && cvar("qdc_water") > 1 && !water_ready)
				{
					set_said = "Mirrors in the water begin with the next place you go to";
					set_saidat = time;
				}
			}
			else if (r_z)
				cvar_set(Set_Cvar(i), cvar(Set_Cvar(i)) ? "0" : "1");
			else if (cursor_pos_x >= p_x - 8)
				set_drag = i;
			return TRUE;
		}
		if (!Inv_CursorIn(set_pos, set_size) && Inv_CursorIn(mm_pos, mm_size))
		{
			set_drag = 100;
			set_grab = cursor_pos - mm_pos;
		}
	}
	return TRUE;     // no walking or fighting while it's open
}
