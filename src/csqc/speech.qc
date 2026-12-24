// speech.qc
// What the townsfolk say, written over their heads.

#define SAY_MAX 5
vector say_org[SAY_MAX];
float say_until[SAY_MAX], say_from[SAY_MAX];
string say_who[SAY_MAX], say_text[SAY_MAX];

void Say_Read()
{
	float i, best = 0;
	vector o;
	o_x = readcoord();
	o_y = readcoord();
	o_z = readcoord();
	float secs = readbyte() * 0.1;
	string who = readstring(), text = readstring();
	for (i = 0; i < SAY_MAX; i++)
	{
		if (say_until[i] > time && (vlen(say_org[i] - o) < 20 || (Place_Random(getstatf(STAT_QDC_LEVEL)) && say_who[i] == who && vlen(say_org[i] - o) < 500)))
		{
			best = i;       // the same speaker carries on
			break;
		}
		if (say_until[i] < say_until[best])
			best = i;
	}
	say_org[best] = o;
	say_from[best] = time;
	say_until[best] = time + secs + 0.3;
	say_who[best] = who;
	say_text[best] = text;
}

void Say_Draw(float w, float h, float u)
{
	float i, k, n, fs = 8.5 * u, wide, lines;
	string ln[7];
	for (i = 0; i < SAY_MAX; i++)
	{
		if (say_until[i] <= time)
			continue;
		vector p = project(say_org[i] + '0 0 62');
		if (p_z < 0 || p_x < -0.2 * w || p_x > 1.2 * w || p_y < -0.3 * h || p_y > h)
			continue;
		// Break it into lines
		n = tokenizebyseparator(say_text[i], " ");
		lines = 0;
		wide = stringwidth(say_who[i], FALSE, [fs, fs, 0]);
		string cur = "", tr;
		for (k = 0; k < n; k++)
		{
			tr = (cur == "") ? argv(k) : strcat(cur, " ", argv(k));
			if (stringwidth(tr, FALSE, [fs, fs, 0]) > 210 * u && lines < 6)
			{
				ln[lines] = cur;
				lines++;
				wide = max(wide, stringwidth(cur, FALSE, [fs, fs, 0]));
				cur = argv(k);
			}
			else
				cur = tr;
		}
		ln[lines] = cur;
		lines++;
		wide = max(wide, stringwidth(cur, FALSE, [fs, fs, 0]));
		float a = bound(0, min((time - say_from[i]) * 5, (say_until[i] - time) * 3), 1);
		float bw = wide + 12 * u, bh = (lines + 1) * 10.5 * u + 8 * u;
		vector tl = [bound(4 * u, p_x - bw / 2, w - bw - 4 * u), max(((getstatf(STAT_QDC_BOSSHP) > 0) ? 88 : ((getstatf(STAT_QDC_TGTHP) > 0) ? 58 : 40)) * u, p_y - bh), 0];
		drawfill(tl, [bw, bh, 0], '0.05 0.035 0.03', a * 0.82, 0);
		drawfill(tl, [bw, u, 0], '0.42 0.3 0.18', a, 0);
		drawfill(tl + [0, bh - u, 0], [bw, u, 0], '0.42 0.3 0.18', a, 0);
		drawfill(tl, [u, bh, 0], '0.42 0.3 0.18', a, 0);
		drawfill(tl + [bw - u, 0, 0], [u, bh, 0], '0.42 0.3 0.18', a, 0);
		drawstring(tl + [6 * u, 4 * u, 0], say_who[i], [fs, fs, 0], '1 0.75 0.35', a, 0);
		for (k = 0; k < lines; k++)
			drawstring(tl + [6 * u, (4 + (k + 1) * 10.5) * u, 0], ln[k], [fs, fs, 0], '0.84 0.77 0.65', a, 0);
	}
}
