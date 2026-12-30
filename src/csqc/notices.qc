// notices.qc
// What happens, in red, along the bottom of the screen: a level gained, a door that
// wants a key, a boss that wakes, the name of the room you walk into. The server sends
// them as Quake's centerprints. How large they are and how long they stay is in the
// settings (O, "Text and bars"), for these and for the lines at the left (team.qc). The
// shortest still leaves time to read them, and the smallest is never too small to.

var float autocvar_qdc_msg_size = 1;    // "Message size"
var float autocvar_qdc_msg_time = 1;    // "Message time"

#define MSG_LEAST 13                    // no letters lower than this many pixels, on a small screen

// How long a message of so many letters stays: secs at the usual setting, and never
// less than it takes to read
float Msg_Secs(string s, float secs)
{
	return max(secs * autocvar_qdc_msg_time, 1.2 + strlen(s) * 0.036);
}

float Msg_Size(float sz)
{
	return max(sz * autocvar_qdc_msg_size, MSG_LEAST / (text_k * TEXT_TALL * max(0.1, autocvar_qdc_text)));
}

#define NOTICE_MAX 3
string notice_text[NOTICE_MAX];
float notice_from[NOTICE_MAX], notice_until[NOTICE_MAX], notice_room[NOTICE_MAX];
float notice_top;            // how high up they reach, for whoever draws above them

// room: only the name of a place. A new one takes the place of the last.
void Notice_Add(string s, float room)
{
	float i, at = -1;
	while (strstrofs(s, "\n\n") >= 0)
		s = strreplace("\n\n", "\n", s);
	if (substring(s, -1, 1) == "\n")
		s = substring(s, 0, -2);
	if (s == "")
		return;
	float secs = Msg_Secs(s, 2.2 + strlen(s) * 0.042);
	for (i = 0; i < NOTICE_MAX; i++)
	{
		if (notice_from[i] > time + 1)
			notice_until[i] = 0;              // from the level before
		if (notice_until[i] <= time)
			continue;
		if (notice_text[i] == s)
		{
			notice_until[i] = time + secs;    // said again: it only stays longer
			return;
		}
		if (room && notice_room[i])
			at = i;
	}
	if (at < 0)
		at = 0;
	if (notice_text[at])
		strunzone(notice_text[at]);
	for (i = at; i < NOTICE_MAX - 1; i++)
	{
		notice_text[i] = notice_text[i + 1];
		notice_from[i] = notice_from[i + 1];
		notice_until[i] = notice_until[i + 1];
		notice_room[i] = notice_room[i + 1];
	}
	notice_text[i] = strzone(s);
	notice_from[i] = time;
	notice_until[i] = time + secs;
	notice_room[i] = room;
}

float CSQC_Parse_CenterPrint(string s)
{
	s = Key_Words(s);
	print(s, "\n");                   // the console keeps them
	Notice_Add(s, FALSE);
	return TRUE;                      // the engine needn't draw it
}

// One of them, in the middle of x, with its lower edge at bottom. Returns how high it is.
float Notice_One(string s, float x, float bottom, float room, float u, float age, float left)
{
	float a = bound(0, min(age * 6, left / 0.5), 1), k, n = tokenizebyseparator(s, "\n");
	float big = Msg_Size(7.5 * u), small = Msg_Size(6.3 * u), high, wide = 0, m = autocvar_qdc_msg_size * u;
	for (k = 0; k < n; k++)
	{
		if (k)
			small = min(small, Text_Fit(argv(k), small, room));
		else
			big = Text_Fit(argv(k), big, room);
	}
	high = big * 1.3 + (n - 1) * small * 1.35;
	for (k = 0; k < n; k++)
	{
		float fs = k ? small : big;
		wide = max(wide, Text_Width(argv(k), FALSE, [fs, fs, 0]));
	}
	float y = bottom - high - 5 * m;
	// Dark behind it, softer towards the ends
	float x0 = x - wide / 2;
	drawfill([x0 - 8 * m, y - 1.5 * m, 0], [wide + 16 * m, high + 2.5 * m, 0], '0.03 0 0', a * 0.85, 0);
	drawfill([x0 - 20 * m, y - 1.5 * m, 0], [12 * m, high + 2.5 * m, 0], '0.03 0 0', a * 0.5, 0);
	drawfill([x0 + wide + 8 * m, y - 1.5 * m, 0], [12 * m, high + 2.5 * m, 0], '0.03 0 0', a * 0.5, 0);
	drawfill([x0 - 20 * m, y + high + m, 0], [wide + 40 * m, max(1, 0.6 * m), 0], '0.6 0.05 0.03', a * 0.8, 0);
	// It flares up when it is new
	vector c = '1 0.56 0.4' + '0 0.4 0.4' * bound(0, 1 - age * 1.6, 1);
	float ty = y;
	for (k = 0; k < n; k++)
	{
		float ts = k ? small : big;
		vector p = [x - Text_Width(argv(k), FALSE, [ts, ts, 0]) / 2, ty, 0];
		Text_Draw(p, argv(k), [ts, ts, 0], k ? '1 0.95 0.87' : c, a, 0);
		ty += k ? small * 1.35 : big * 1.3;
	}
	return bottom - y;
}

// bottom: where the lowest one ends
void Notices_Draw(float w, float bottom, float u)
{
	float i, y = bottom;
	notice_top = bottom;
	if (sk_open || set_open || sheet_open)
	{
		for (i = 0; i < NOTICE_MAX; i++)
			if (notice_until[i] > time)
				notice_until[i] += frametime;
		return;                    // not across what somebody is reading: they wait
	}
	for (i = NOTICE_MAX - 1; i >= 0; i--)
		if (notice_until[i] > time && notice_from[i] <= time)
			y -= Notice_One(notice_text[i], w / 2, y, w - 70 * u, u, time - notice_from[i], notice_until[i] - time);
	notice_top = y;
}

// In the settings: what one looks like, coming and going as it would in the game
float notice_show;
void Notice_Sample(float x, float bottom, float room, float u)
{
	string s = Key_Words("LEVEL 7\nA skill point to spend: press $skills$");
	float secs = Msg_Secs(s, 2.2 + strlen(s) * 0.042), age = cltime - notice_show;
	if (age < 0 || age > secs + 0.8)
	{
		notice_show = cltime;
		age = 0;
	}
	if (age < secs)
		Notice_One(s, x, bottom, room, u, age, secs - age);
}
