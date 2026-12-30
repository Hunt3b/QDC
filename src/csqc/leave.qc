// leave.qc
// "Shall we go?" The little box at the top of the screen when you stand at a way out of the
// map, or when a friend does and the team is asked. The server keeps count of the answers
// (src/ssqc/leave.qc). Two keys and two buttons do it, over any other window.

float leave_mode, leave_since, leave_who, leave_secs, leave_n;
string leave_title, leave_more;
#define LEAVE_MAX 8
float leave_ent[LEAVE_MAX], leave_how[LEAVE_MAX];
float leave_over;            // the button under the cursor: 1 = yes, 2 = no

void Leave_Read()
{
	float mode = readbyte(), i, e, how, was = leave_mode, due = leave_secs;
	leave_mode = mode;
	leave_secs = 0;
	if (!mode)
		return;
	if (leave_title) strunzone(leave_title);
	if (leave_more) strunzone(leave_more);
	leave_title = strzone(readstring());
	leave_more = strzone(readstring());
	leave_who = readbyte();
	leave_secs = readbyte();
	leave_n = readbyte();
	if (mode > LEAVE_HERE)
		for (i = 0; i < leave_n; i++)
		{
			e = readbyte();
			how = readbyte();
			if (i < LEAVE_MAX)
			{
				leave_ent[i] = e;
				leave_how[i] = how;
			}
		}
	if (mode != was)
	{
		leave_since = time;
		if (mode == LEAVE_ASKED)
			localsound("misc/talk.wav", 0, 1);
	}
	if (leave_secs && !due && mode != LEAVE_MINE)
		localsound("misc/talk.wav", 0, 1);        // it is going without your answer
}

float Leave_CanYes() { return leave_mode == LEAVE_HERE || leave_mode == LEAVE_ASKED || leave_mode == LEAVE_NOTYET; }
float Leave_CanNo() { return leave_mode == LEAVE_ASKED || leave_mode == LEAVE_READY || leave_mode == LEAVE_MINE; }

// TRUE if there was something to answer
float Leave_Answer(float yes)
{
	if (yes ? !Leave_CanYes() : !Leave_CanNo())
		return FALSE;
	localsound("misc/menu1.wav", 0, 0.5);
	localcmd(yes ? "cmd qdc_leave 1\n" : "cmd qdc_leave 0\n");
	return TRUE;
}

// Before every other key: while something is asked, these two mean the answer and nothing else
float Leave_Key(float k)
{
	if (!leave_mode || !k || key_wait)
		return FALSE;
	if (k >= 'A' && k <= 'Z')
		k += 32;
	if (k == key_one[ACT_GO] || k == key_two[ACT_GO])
		return Leave_Answer(TRUE);
	if (k == key_one[ACT_STAY] || k == key_two[ACT_STAY])
		return Leave_Answer(FALSE);
	return FALSE;
}

// A box that has only just come up under the cursor wasn't what they meant to click
float Leave_Click(float button)
{
	if (!leave_mode || !leave_over || button != 1 || cam_look || time < leave_since + 0.5)
		return FALSE;
	return Leave_Answer(leave_over == 1);
}

string Leave_Name(float ent) { return (ent == player_localentnum) ? "you" : Hero_NameOf(ent); }

// "Dana and Kim (away)"
string Leave_Names()
{
	float i, n = min(leave_n, LEAVE_MAX);
	string s = "";
	for (i = 0; i < n; i++)
	{
		if (i)
			s = strcat(s, (i == n - 1) ? " and " : ", ");
		s = strcat(s, Leave_Name(leave_ent[i]), (leave_how[i] == 2) ? " (away)" : (leave_how[i] ? " (not yet)" : ""));
	}
	return s;
}

void Leave_Button(vector p, string t, float wide, float high, float fs, float which, float a)
{
	float over = !cam_look && Inv_CursorIn(p, [wide, high, 0]), yes = (which == 1);
	if (over)
		leave_over = which;
	drawfill(p, [wide, high, 0], yes ? (over ? '0.62 0.26 0.08' : '0.4 0.15 0.05') : (over ? '0.32 0.26 0.2' : '0.17 0.13 0.11'), a, 0);
	drawfill(p, [wide, max(1, fs * 0.09), 0], yes ? '0.9 0.6 0.3' : '0.5 0.4 0.28', a, 0);
	Text_Draw(p + [(wide - Text_Width(t, FALSE, [fs, fs, 0])) / 2, (high - fs) / 2, 0], t, [fs, fs, 0], over ? '1 0.97 0.88' : '1 0.86 0.62', a, 0);
}

void Leave_Draw(float w, float u)
{
	leave_over = 0;
	if (leave_since > time + 1)
		leave_mode = LEAVE_NONE;             // from the level before
	if (!leave_mode)
		return;
	string top = "", low = "", yes = "", no = "";
	switch (leave_mode)
	{
	case LEAVE_HERE:
		top = strcat("To ", leave_title);
		low = leave_more;
		if (leave_n)
			low = strcat(low, (low == "") ? "" : ".  ", (leave_n == 1) ? "Your friend is asked first" : "Your friends are asked first");
		yes = "Go";
		break;
	case LEAVE_ASKED:
		top = strcat(Leave_Name(leave_who), " wants to go to ", leave_title);
		low = "Finish what you're doing. It waits for you";
		yes = "Ready";
		no = "Not yet";
		break;
	case LEAVE_NOTYET:
		top = strcat(Leave_Name(leave_who), " wants to go to ", leave_title);
		low = "They are waiting. Say when";
		yes = "Ready";
		break;
	default:
		top = strcat("To ", leave_title);
		low = strcat("Waiting for ", Leave_Names());
		no = (leave_mode == LEAVE_MINE) ? "Call it off" : "Not yet";
	}
	if (leave_secs)
		low = strcat((leave_mode == LEAVE_ASKED || leave_mode == LEAVE_NOTYET) ? "Are you there? Leaving in " : strcat(low, ".  Leaving in "), ftos(leave_secs));
	if (yes != "") yes = strcat(Key_For(ACT_GO), ":  ", yes);
	if (no != "") no = strcat(Key_For(ACT_STAY), ":  ", no);

	float a = bound(0, (time - leave_since) * 6 + 0.2, 1), fs = 8.4 * u, ls = 6.4 * u, bs = 7 * u, bh = 13 * u, gap = 6 * u, most = 300 * u;
	float edge = max(1, 0.8 * u), by = yes != "" ? Text_Width(yes, FALSE, [bs, bs, 0]) + 16 * u : 0, bn = no != "" ? Text_Width(no, FALSE, [bs, bs, 0]) + 16 * u : 0;
	float row = by + bn + ((by && bn) ? gap : 0);
	fs = Text_Fit(top, fs, most);
	ls = Text_Fit(low, ls, most);
	float wide = max(Text_Width(top, FALSE, [fs, fs, 0]), Text_Width(low, FALSE, [ls, ls, 0]), row) + 20 * u, high = 6 * u + fs + 4 * u + ((low != "") ? ls + 4 * u : 0) + bh + 6 * u;
	vector p = [(w - wide) / 2, 58 * u, 0], size = [wide, high, 0];
	// While you owe an answer the edge glows, so that it is seen beside a full pack
	vector rim = '0.62 0.47 0.26';
	if (leave_mode == LEAVE_ASKED || (leave_secs && leave_mode == LEAVE_NOTYET))
		rim = '1 0.62 0.2' * (0.75 + 0.25 * sin(time * 5));
	drawfill(p - [2 * edge, 2 * edge, 0], size + [4 * edge, 4 * edge, 0], '0 0 0', 0.75 * a, 0);
	drawfill(p - [edge, edge, 0], size + [2 * edge, 2 * edge, 0], rim, a, 0);
	drawfill(p, size, '0.045 0.035 0.035', a, 0);
	float y = p_y + 6 * u;
	Text_Draw([(w - Text_Width(top, FALSE, [fs, fs, 0])) / 2, y, 0], top, [fs, fs, 0], '1 0.78 0.36', a, 0);
	y += fs + 4 * u;
	if (low != "")
	{
		Text_Draw([(w - Text_Width(low, FALSE, [ls, ls, 0])) / 2, y, 0], low, [ls, ls, 0], leave_secs ? '1 0.55 0.4' : '0.88 0.8 0.67', a, 0);
		y += ls + 4 * u;
	}
	p = [(w - row) / 2, y, 0];
	if (by)
		Leave_Button(p, yes, by, bh, bs, 1, a);
	if (bn)
		Leave_Button(p + [by ? by + gap : 0, 0, 0], no, bn, bh, bs, 2, a);
}
