// menu.qc
// QDC has no menu of its own outside the game: the title screen is a level
// (src/csqc/title.qc), so somebody has to be playing for it to be there. When a friend's
// game can't be found, or the host has gone, nobody is, and Quake's old menu used to
// come up instead. This takes everybody back to the title screen, which says why
// (Title_Why there reads the cvar qdc_why).

#define IE_PASTE 8                // (the engine has it; its list for us leaves it out)
#define JOIN_LONGEST 25          // seconds to go on calling somebody who doesn't answer

#define ME_SAVE "cmd qdc_savenow\nwait\nwait\nwait\nwait\n"

float me_idle;                   // since when nothing at all is going on
float me_calling;                // since when we have been trying to reach somebody
float me_tries;                  // times we tried to get to the title screen
float me_been;                   // we were in a game
float me_left;                   // it was our own wish to leave it (when that was)
string me_whom;                  // who we were calling
float me_open;                   // the menu on Escape
float me_pick;
vector me_mouse;
float me_down;
string me_paste;                 // what the clipboard has given us so far
float me_pasted;                 // when the last of it came

enum { ME_BACK, ME_SETTINGS, ME_TITLE, ME_QUIT, ME_COUNT };

void m_init()
{
	Text_Init();
	setcursormode(TRUE, "", '0 0 0', 0);
}

void m_shutdown() {}

string Me_Plain(string s)        // nothing in it that ends a line or a word of a command
{
	s = strreplace("\"", "", s);
	s = strreplace("|", " ", s);
	s = strreplace(";", ",", s);
	s = strreplace("\n", " ", s);
	return strreplace("$", "", s);
}

void Me_Open(float on)
{
	me_open = on;
	me_pick = -1;
	setkeydest(on ? 2 : 0);
	setmousetarget(on ? 2 : 1);
}

// The title screen (csqc/title.qc) can't look at the clipboard or tell us from its side that
// leaving is what somebody wanted, so it asks here: menu_cmd qdc_paste, menu_cmd qdc_leave.
#define PASTE_LONGEST 400

void GameCommand(string cmd)
{
	tokenize(cmd);
	if (argv(0) == "qdc_leave" && !isserver())
	{
		me_left = time;
		me_whom = "";
		localcmd("disconnect\n");
	}
	// Only for our own title screen: on somebody else's computer it could be their code asking
	else if (argv(0) == "qdc_paste" && isserver() && cvar("qdc_attitle"))
	{
		me_paste = "";
		clipboard_get(0);
	}
}

// It comes one letter at a time, and nothing says which is the last. So it is passed on
// in the next picture that brings no more of them.
void Me_Paste(float c)
{
	if (strlen(me_paste) < PASTE_LONGEST)
		me_paste = strzone(strcat(me_paste, (c > 32 && c < 127) ? chr2str(c) : " "));
	me_pasted = time;
}

// Once a frame, whatever is on the screen
void Me_Watch()
{
	if (me_paste != "" && time > me_pasted)
	{
		cvar_set("qdc_paste", me_paste);
		me_paste = "";
		localcmd("qdc_pasted\n");
	}
	string s = serverkey("constate");
	if (s == "active")
	{
		me_idle = me_calling = me_tries = 0;
		me_been = TRUE;
		if (time > me_left + 3)
			me_left = 0;
		return;
	}
	if (me_open)
		Me_Open(FALSE);
	if (clientstate() != 1)
	{
		me_idle = 0;
		if (s == "disconnected" && !isserver())
		{
			if (!me_calling)
			{
				me_calling = time;
				me_been = FALSE;
				me_whom = strzone(serverkey("servername"));
			}
			if (time > me_calling + JOIN_LONGEST)
				localcmd("disconnect\n");
		}
		else
			me_calling = 0;          // they answered, or it is a game of our own
		return;
	}
	me_calling = 0;
	if (!me_idle)
		me_idle = time;
	if (time < me_idle + 0.8 || me_tries >= 3)
		return;
	me_idle = time + 4;              // (the title screen takes a while to load)
	me_tries++;
	string why = "";
	if (!me_left && me_been)
		why = strcat("lost||", Me_Plain(cvar_string("cl_disconnectreason")));
	else if (!me_left && me_whom != "")
		why = strcat("join|", Me_Plain(me_whom), "|", Me_Plain(cvar_string("cl_disconnectreason")));
	else if (me_whom != "")
		why = strcat("left|", Me_Plain(me_whom), "|");
	me_whom = "";
	me_been = me_left = 0;
	localcmd(strcat("set qdc_why \"", why, "\"\nset cl_disconnectreason \"\"\nmap qdc_title\n"));
}

void Me_Text(float x, float y, string s, float sz, vector rgb)
{
	Text_Draw([x - Text_Width(s, FALSE, [sz, sz, 0]) / 2, y, 0], s, [sz, sz, 0], rgb, 1, 0);
}

// Joining and loading
void m_drawloading(vector size, float opaque)
{
	Me_Watch();
	float w = size_x, h = size_y, u = h / 400, i;
	Text_Frame(h);
	drawfill('0 0 0', size, '0.02 0.015 0.015', 1, 0);
	string s = "Loading";
	if (me_calling)
		s = strcat("Looking for ", me_whom);
	else if (!isserver() && !me_been)
		s = "Joining";
	Me_Text(w / 2, h * 0.46, s, 11 * u, '0.95 0.78 0.5');
	for (i = 0; i < 5; i++)
		drawfill([w / 2 + (i - 2) * 12 * u - 2 * u, h * 0.46 + 24 * u, 0], [4 * u, 4 * u, 0], '1 0.45 0.15', 0.15 + 0.85 * pow(max(0, sin(time * 3 - i * 0.7)), 3), 0);
	if (!isserver())
		Me_Text(w / 2, h * 0.46 + 46 * u, "Escape: back to the title screen", 7 * u, '0.7 0.64 0.55');
}

string Me_Line(float i)
{
	switch (i)
	{
	case ME_BACK: return "Back to the game";
	case ME_SETTINGS: return "Settings";
	case ME_TITLE: return isserver() ? "Save and leave to the title screen" : "Leave to the title screen";
	}
	return "Quit";
}

void Me_Do(float i)
{
	Me_Open(FALSE);
	localsound("misc/menu2.wav");
	switch (i)
	{
	case ME_SETTINGS: localcmd("qdc_opensettings\n"); return;
	case ME_TITLE:
		me_left = time;
		me_whom = "";
		localcmd(strcat(isserver() ? ME_SAVE : "", "disconnect\n"));
		return;
	case ME_QUIT: localcmd(strcat(isserver() ? ME_SAVE : "", "quit force\n"));
	}
}

void m_draw(vector size, vector pixels)
{
	me_screen = pixels;
	Me_Watch();
	float w = size_x, h = size_y, u = h / 400, i;
	Text_Frame(h);
	if (serverkey("constate") == "disconnected")
	{
		if (me_calling || me_idle)
			m_drawloading(size, TRUE);
		return;
	}
	if (!me_open)
		return;
	vector s = [186 * u, (24 + ME_COUNT * 17) * u, 0], p = [(w - s_x) / 2, h * 0.28, 0];
	drawfill('0 0 0', size, '0 0 0', 0.45, 0);
	drawfill(p - [u, u, 0], s + [2 * u, 2 * u, 0], '0.42 0.3 0.18', 1, 0);
	drawfill(p, s, '0.055 0.038 0.032', 1, 0);
	me_mouse = getmousepos();
	float over = -1;
	for (i = 0; i < ME_COUNT; i++)
	{
		vector q = p + [8 * u, (12 + i * 17) * u, 0];
		if (me_mouse_x >= q_x && me_mouse_x < q_x + s_x - 16 * u && me_mouse_y >= q_y && me_mouse_y < q_y + 16 * u)
			over = i;
		if (i == me_pick)
			drawfill(q, [s_x - 16 * u, 16 * u, 0], '0.5 0.2 0.08', 1, 0);
		Me_Text(w / 2, q_y + 4 * u, Me_Line(i), 7.6 * u, (i == me_pick) ? '1 0.95 0.8' : '0.9 0.8 0.62');
	}
	if (over >= 0)
		me_pick = over;
	me_down = over;
	drawfill(me_mouse, [3 * u, 9 * u, 0], '1 0.85 0.6', 1, 0);
	drawfill(me_mouse, [9 * u, 3 * u, 0], '1 0.85 0.6', 1, 0);
}

float Menu_InputEvent(float evtype, float scanx, float chary, float devid)
{
	if (evtype == IE_PASTE)
	{
		Me_Paste(chary);
		return TRUE;
	}
	if (!me_open || evtype != IE_KEYDOWN)
		return FALSE;
	switch (scanx)
	{
	case K_ESCAPE: Me_Open(FALSE); return TRUE;
	case K_UPARROW: me_pick = (me_pick <= 0) ? ME_COUNT - 1 : me_pick - 1; return TRUE;
	case K_DOWNARROW: me_pick = (me_pick + 1) % ME_COUNT; return TRUE;
	case K_ENTER:
	case K_KP_ENTER:
		if (me_pick >= 0)
			Me_Do(me_pick);
		return TRUE;
	case K_MOUSE1:
		if (me_down >= 0)
			Me_Do(me_down);
		return TRUE;
	}
	return FALSE;
}

// The engine wants a menu (Escape, or a connection that ended), or wants it gone
void m_toggle(float wantmode)
{
	if (!wantmode)
	{
		if (me_open)
			Me_Open(FALSE);
		return;
	}
	string s = serverkey("constate");
	if (s == "active")
	{
		if (!cvar("qdc_attitle"))
			Me_Open(!me_open);
	}
	else if (clientstate() != 1 && !isserver())
	{
		me_left = time;              // enough of waiting
		localcmd("disconnect\n");
	}
}
