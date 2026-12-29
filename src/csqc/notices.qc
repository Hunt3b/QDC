// notices.qc
// What happens, in red, along the bottom of the screen: a level gained, a door that
// wants a key, a boss that wakes, the name of the room you walk into. They wait there
// long enough to be read in the middle of a fight. The server sends them as Quake's
// centerprints.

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
	float secs = 4 + strlen(s) * 0.07;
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

// bottom: where the lowest one ends
void Notices_Draw(float w, float bottom, float u)
{
	float i, k, n, y = bottom;
	notice_top = bottom;
	if (sk_open || set_open || sheet_open)
	{
		for (i = 0; i < NOTICE_MAX; i++)
			if (notice_until[i] > time)
				notice_until[i] += frametime;
		return;                    // not across what somebody is reading: they wait
	}
	for (i = NOTICE_MAX - 1; i >= 0; i--)
	{
		float left = notice_until[i] - time, age = time - notice_from[i];
		if (left <= 0 || age < 0)
			continue;
		float a = bound(0, min(age * 5, left / 1.2), 1);
		n = tokenizebyseparator(notice_text[i], "\n");
		float big = 10 * u, small = 8.2 * u, high, wide = 0;
		for (k = 0; k < n; k++)
		{
			if (k)
				small = min(small, Text_Fit(argv(k), 8.2 * u, w - 70 * u));
			else
				big = Text_Fit(argv(k), big, w - 70 * u);
		}
		high = big * 1.3 + (n - 1) * small * 1.35;
		for (k = 0; k < n; k++)
		{
			float fs = k ? small : big;
			wide = max(wide, Text_Width(argv(k), FALSE, [fs, fs, 0]));
		}
		y -= high + 6 * u;
		// Dark behind it, softer towards the ends
		float x0 = (w - wide) / 2;
		drawfill([x0 - 10 * u, y - 2 * u, 0], [wide + 20 * u, high + 3 * u, 0], '0.03 0 0', a * 0.9, 0);
		drawfill([x0 - 26 * u, y - 2 * u, 0], [16 * u, high + 3 * u, 0], '0.03 0 0', a * 0.55, 0);
		drawfill([x0 + wide + 10 * u, y - 2 * u, 0], [16 * u, high + 3 * u, 0], '0.03 0 0', a * 0.55, 0);
		drawfill([x0 - 26 * u, y + high + u, 0], [wide + 52 * u, max(1, 0.7 * u), 0], '0.6 0.05 0.03', a * 0.8, 0);
		// It flares up when it is new
		vector c = '1 0.56 0.4' + '0 0.4 0.4' * bound(0, 1 - age * 1.6, 1);
		float ty = y;
		for (k = 0; k < n; k++)
		{
			float ts = k ? small : big;
			vector p = [(w - Text_Width(argv(k), FALSE, [ts, ts, 0])) / 2, ty, 0];
			Text_Draw(p, argv(k), [ts, ts, 0], k ? '1 0.95 0.87' : c, a, 0);
			ty += k ? small * 1.35 : big * 1.3;
		}
	}
	notice_top = y;
}
