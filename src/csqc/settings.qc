// settings.qc
// The settings screen (O). While it's open you can also drag the minimap
// anywhere with the mouse. Choices are saved in qdc/data/qdc_settings.txt.

#define SET_COUNT 28
#define SET_FILE "qdc_settings.txt"

float set_drag;          // what the mouse is holding: 0 nothing, 1..n a slider, 100 the minimap
vector set_grab;         // where on the minimap it was grabbed
vector set_pos, set_size;
float set_row;           // height of one row
float set_u;             // one pixel of our pixel art

string Set_Name(float i)
{
	switch (i)
	{
	case 1: return "Show minimap (N)";
	case 2: return "Minimap size";
	case 3: return "Minimap opacity";
	case 4: return "Minimap area";
	case 5: return "Camera angle";
	case 6: return "Camera distance";
	case 7: return "Screen shake";
	case 8: return "Show help text";
	case 9: return "Music volume";
	case 10: return "Darkness";
	case 11: return "Cursor size";
	case 12: return "First person (V)";
	case 13: return "Look speed";
	case 14: return "Always sprint";
	case 15: return "Status bar size";
	case 16: return "Life as a number";
	case 17: return "Show item names";
	case 18: return "Madness effects";
	case 19: return "Shadows";
	case 20: return "Relief in stone";
	case 21: return "Glow";
	case 22: return "Dust and embers";
	case 23: return "Fog";
	case 24: return "Big map opacity";
	case 25: return "Big map area";
	case 26: return "Extra effects";
	case 27: return "Smooth edges";
	case 28: return "Sharper textures";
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
	case 25: return "qdc_big_zoom";
	case 26: return "qdc_fx";
	case 27: return "qdc_edges";
	case 28: return "qdc_sharp";
	}
	return (i == SET_COUNT + 1) ? "qdc_map_x" : ((i == SET_COUNT + 2) ? "qdc_map_y" : "qdc_me");     // the last three have no slider
}
// Lowest value, highest value, 1 if it's an on/off switch, 2 for a few steps
vector Set_Range(float i)
{
	switch (i)
	{
	case 2: return '0.15 0.8 0';
	case 3: return '0.1 1 0';
	case 4: return '14 64 0';
	case 5: return '38 75 0';
	case 6: return '500 1200 0';
	case 7: return '0 1.5 0';
	case 9: return '0 1 0';
	case 10: return '0 1.3 0';
	case 11: return '0.6 2 0';
	case 13: return '0.2 3 0';
	case 15: return '0.4 1.2 0';
	case 19: case 26: case 27: return '0 2 2';
	case 20: return '0 1.5 0';
	case 21: case 23: return '0 1 0';
	case 24: return '0.1 1 0';
	case 25: return '30 120 0';
	}
	return '0 1 1';
}
string Set_Value(float i, float v)
{
	vector r = Set_Range(i);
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
	for (i = 1; i <= SET_COUNT + 3; i++)
		fputs(f, strcat(Set_Cvar(i), " ", cvar_string(Set_Cvar(i)), "\n"));
	fclose(f);
}

float sharp_was, sharp_until;     // see Sharp_Cover

void Set_Load()
{
	sharp_was = cvar("qdc_sharp") + 1;
	float f = fopen(SET_FILE, FILE_READ), i;
	if (f < 0)
		return;
	string s;
	while ((s = fgets(f)))
	{
		if (tokenize(s) < 2)
			continue;
		for (i = 1; i <= SET_COUNT + 3; i++)
			if (argv(0) == Set_Cvar(i))
				cvar_set(argv(0), argv(1));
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
	cvar_set("qdc_big_zoom", "56");
	cvar_set("qdc_fx", "2");
	cvar_set("qdc_edges", "0");
	cvar_set("qdc_sharp", "1");
}

vector Set_BarPos(float i) { return set_pos + [set_size_x * 0.46, (i + 0.75) * set_row, 0]; }
vector Set_BarSize() { return [set_size_x * 0.27, set_row * 0.5, 0]; }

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
	set_row = min(16 * u, (h - 70 * u) / SET_COUNT);     // all of it has to fit
	set_size = [300 * u, SET_COUNT * set_row + 58 * u, 0];
	set_pos = [(w - set_size_x) / 2, max(4 * u, (h - 44 * u - set_size_y) / 2), 0];

	float i;
	// Dragging
	if (set_drag == 100)
	{
		float free_x = w - mm_size_x - 16 * u, free_y = h - mm_size_y - 16 * u;
		cvar_set("qdc_map_x", sprintf("%.3f", bound(0, (cursor_pos_x - set_grab_x - 8 * u) / max(1, free_x), 1)));
		cvar_set("qdc_map_y", sprintf("%.3f", bound(0, (cursor_pos_y - set_grab_y - 8 * u) / max(1, free_y), 1)));
	}
	else if (set_drag)
	{
		vector bp = Set_BarPos(set_drag), bs = Set_BarSize(), r = Set_Range(set_drag);
		float t = bound(0, (cursor_pos_x - bp_x) / bs_x, 1);
		cvar_set(Set_Cvar(set_drag), sprintf("%.3f", r_x + t * (r_y - r_x)));
	}

	// Show that the minimap can be grabbed
	drawfill(mm_pos, [mm_size_x, 10 * u, 0], '0 0 0', 0.7, 0);
	Inv_Text(mm_pos + [4 * u, 2 * u, 0], "Drag me", 6 * u, '1 0.88 0.5' * (0.75 + 0.25 * sin(time * 5)));

	drawfill(set_pos + [4 * u, 5 * u, 0], set_size, '0 0 0', 0.45, 0);
	drawpic(set_pos, Gfx("panel"), set_size, '1 1 1', 0.97, 0);
	Inv_Text(set_pos + [12 * u, 9 * u, 0], "SETTINGS", 10 * u, '0.87 0.76 0.57');
	for (i = 1; i <= SET_COUNT; i++)
	{
		vector p = Set_BarPos(i), s = Set_BarSize(), rg = Set_Range(i);
		float v = cvar(Set_Cvar(i));
		float over = Inv_CursorIn([set_pos_x, p_y - 2 * u, 0], [set_size_x, set_row, 0]);
		Inv_Text([set_pos_x + 14 * u, p_y + u, 0], Set_Name(i), 7 * u, over ? '1 0.95 0.8' : '0.78 0.7 0.57');
		drawfill(p - [u, u, 0], s + [2 * u, 2 * u, 0], '0.32 0.25 0.17', 1, 0);
		drawfill(p, s, '0.05 0.04 0.04', 1, 0);
		float fr = (rg_z == 1) ? (v ? 1 : 0) : bound(0, (v - rg_x) / (rg_y - rg_x), 1);
		drawfill(p, [s_x * fr, s_y, 0], over ? '0.72 0.4 0.16' : '0.52 0.28 0.12', 1, 0);
		if (!rg_z)
			drawfill(p + [s_x * fr - 1.5 * u, -2 * u, 0], [3 * u, s_y + 4 * u, 0], '0.92 0.8 0.58', 1, 0);
		Inv_Text([p_x + s_x + 6 * u, p_y + u, 0], Set_Value(i, v), 6.5 * u, '1 0.9 0.7');
	}
	vector bo = Set_BarPos(SET_COUNT + 1);
	Inv_Text([set_pos_x + 14 * u, bo_y + 2 * u, 0], "Drag the minimap itself to move it", 6 * u, '0.75 0.7 0.6');
	Inv_Text([set_pos_x + 14 * u, bo_y + 13 * u, 0], "[ Reset to defaults ]", 7 * u,
		Inv_CursorIn([set_pos_x, bo_y + 10 * u, 0], [130 * u, 13 * u, 0]) ? '1 1 0.8' : '1 0.75 0.4');
	Inv_Text([set_pos_x + 180 * u, bo_y + 13 * u, 0], "[ Close (O) ]", 7 * u,
		Inv_CursorIn([set_pos_x + 176 * u, bo_y + 10 * u, 0], [80 * u, 13 * u, 0]) ? '1 1 0.8' : '1 0.75 0.4');
}

// Mouse clicks while the screen is open. Returns TRUE if the click was ours.
float Set_Click(float button)
{
	if (!set_open)
		return FALSE;
	float i;
	for (i = 1; i <= SET_COUNT; i++)
	{
		vector p = Set_BarPos(i);
		if (Inv_CursorIn([set_pos_x, p_y - 3, 0], [set_size_x, set_row, 0]))
		{
			vector r = Set_Range(i);
			if (r_z == 2)
				cvar_set(Set_Cvar(i), ftos((cvar(Set_Cvar(i)) + 1) % 3));
			else if (r_z)
				cvar_set(Set_Cvar(i), cvar(Set_Cvar(i)) ? "0" : "1");
			else if (cursor_pos_x >= p_x - 8)
				set_drag = i;
			return TRUE;
		}
	}
	vector bo = Set_BarPos(SET_COUNT + 1);
	float u = set_u;
	if (Inv_CursorIn([set_pos_x, bo_y + 10 * u, 0], [130 * u, 13 * u, 0]))
		Set_Reset();
	else if (Inv_CursorIn([set_pos_x + 176 * u, bo_y + 10 * u, 0], [80 * u, 13 * u, 0]))
	{
		set_open = FALSE;
		Set_Save();
	}
	else if (!Inv_CursorIn(set_pos, set_size) && Inv_CursorIn(mm_pos, mm_size))
	{
		set_drag = 100;
		set_grab = cursor_pos - mm_pos;
	}
	return TRUE;     // no walking or fighting while it's open
}
