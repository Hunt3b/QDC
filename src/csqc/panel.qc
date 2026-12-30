// panel.qc
// The panel beside the slipgate asks for a word, and here it is typed. The server knows
// which one is right (src/ssqc/classic.qc).

float panel_open, panel_since;
string panel_said, panel_typed;
vector panel_at;

void Panel_Read()
{
	string s = readstring();
	if (panel_said)
		strunzone(panel_said);
	panel_said = strzone(s);
	if (panel_typed)
		strunzone(panel_typed);
	panel_typed = strzone("");
	if (s != "" && !panel_open)
		panel_at = player_org;
	panel_open = (s != "");
	panel_since = time;
	mouse1_down = FALSE;
}

// Everything typed goes to the panel while it is up. TRUE if it was for us.
float Panel_Key(float k, float c)
{
	string s = panel_typed;
	if (!panel_open)
		return FALSE;
	if (k == K_ESCAPE || k == K_MOUSE1 || k == K_MOUSE2)
		panel_open = FALSE;
	else if (k == K_ENTER || k == K_KP_ENTER)
	{
		if (s != "")
			localcmd(strcat("cmd qdc_word \"", s, "\"\n"));
	}
	else
	{
		if (k == K_BACKSPACE)
			s = substring(s, 0, max(0, strlen(s) - 1));
		else if (((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')) && strlen(s) < 14)
			s = strcat(s, strtoupper(chr2str(c)));
		else
			return (k < K_F1 || k > K_F12);          // (those still do what they do)
		s = strzone(s);
		strunzone(panel_typed);
		panel_typed = s;
		localsound("misc/menu1.wav", 0, 0.4);
	}
	return TRUE;
}

void Panel_Draw(float w, float h, float u)
{
	if (panel_open && (panel_since > time + 1 || getstatf(STAT_HEALTH) <= 0 || vlen(player_org - panel_at) > 130))
		panel_open = FALSE;          // another map, dead, or walked away
	if (!panel_open)
		return;
	float a = bound(0, (time - panel_since) * 6 + 0.3, 1), edge = max(1, 0.8 * u), fs = 8 * u, ts = 14 * u;
	vector size = [210 * u, 84 * u, 0], p = [(w - size_x) / 2, h * 0.45 - size_y / 2, 0], green = '0.5 1 0.6';
	string s = strcat(panel_typed, (floor(time * 2) % 2) ? "_" : " ");
	drawfill(p - [2 * edge, 2 * edge, 0], size + [4 * edge, 4 * edge, 0], '0 0 0', 0.8 * a, 0);
	drawfill(p - [edge, edge, 0], size + [2 * edge, 2 * edge, 0], '0.2 0.42 0.25', a, 0);
	drawfill(p, size, '0.015 0.05 0.025', a, 0);
	Text_Draw(p + [12 * u, 8 * u, 0], panel_said, [fs, fs, 0], (panel_said == "GATE 1: STANDBY") ? green : '1 0.45 0.35', a, 0);
	Text_Draw(p + [12 * u, 21 * u, 0], "Today's word?", [fs, fs, 0], green * 0.75, a, 0);
	drawfill(p + [12 * u, 34 * u, 0], [size_x - 24 * u, 22 * u, 0], '0 0 0', 0.7 * a, 0);
	Text_Draw(p + [18 * u, 37 * u, 0], s, [ts, ts, 0], green, a, 0);
	Text_Draw(p + [12 * u, 62 * u, 0], "Orders are posted aboard ship, south-east", [6.5 * u, 6.5 * u, 0], green * 0.6, a, 0);
	Text_Draw(p + [12 * u, 72 * u, 0], "Type it, then Enter.   Esc: leave", [6 * u, 6 * u, 0], '0.75 0.66 0.52', a, 0);
}
