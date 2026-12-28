// speech.qc
// What the townsfolk say, written over their heads, with their face beside it.
// The faces are by tools/make_portraits.py.

#define SAY_MAX 5
vector say_org[SAY_MAX];
float say_until[SAY_MAX], say_from[SAY_MAX];
string say_who[SAY_MAX], say_text[SAY_MAX], say_face[SAY_MAX];
float Talk_Near();
vector Talk_Org();
string Lore_Ask(float who, float i);

void Frame_Draw(vector p, vector s, float u, float a)
{
	vector c = '0.42 0.3 0.18';
	drawfill(p, [s_x, u, 0], c, a, 0);
	drawfill(p + [0, s_y - u, 0], [s_x, u, 0], c, a, 0);
	drawfill(p, [u, s_y, 0], c, a, 0);
	drawfill(p + [s_x - u, 0, 0], [u, s_y, 0], c, a, 0);
}

// All of them beforehand, or each would be black for a moment the first time
void Faces_Load()
{
	float i;
	for (i = 1; i <= 8; i++)
	{
		if (i <= 5)
			precache_pic(Gfx(strcat("who_h", ftos(i))));
		precache_pic(Gfx(strcat("who_m", ftos(i))));
		if (i <= 6)
			precache_pic(Gfx(strcat("who_v", ftos(i))));
	}
	precache_pic(Gfx("who_f10"));
	precache_pic(Gfx("who_f11"));
	for (i = 12; i <= 21; i++)
		precache_pic(Gfx(strcat((i <= 16) ? "who_n" : "who_a", ftos(i))));
	for (i = 1; i <= 2; i++)
		precache_pic(Gfx(strcat("who_n", ftos(i))));
	for (i = 7; i <= 11; i++)
		if (i != VENDOR_STASH)
			precache_pic(Gfx(strcat("who_v", ftos(i))));
}

// who: h, m, v, f, n or a and a number (Hallowmere, Marrowby, the vendors, the high ground, Skarhold, Emberley)
void Face_Draw(vector p, string who, float size, float u, float a)
{
	drawpic(p, Gfx(strcat("who_", who)), [size, size, 0], '1.15 1.12 1.08', a, 0);
	Frame_Draw(p - [u, u, 0], [size + 2 * u, size + 2 * u, 0], u, a);
}

void Say_Read()
{
	float i, best = 0;
	vector o;
	o_x = readcoord();
	o_y = readcoord();
	o_z = readcoord();
	float secs = readbyte() * 0.1;
	string who = readstring(), text = readstring(), face = readstring();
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
	say_face[best] = face;
}

void Say_Draw(float w, float h, float u)
{
	float i, k, n, fs = 7.6 * u, wide, lines;
	string ln[7];
	for (i = 0; i < SAY_MAX; i++)
	{
		if (say_until[i] <= time)
			continue;
		vector p = project(say_org[i] + '0 0 62');
		if (p_z < 0 || p_x < -0.2 * w || p_x > 1.2 * w || p_y < -0.3 * h || p_y > h)
			continue;
		float asks = (Talk_Near() && vlen(Talk_Org() - say_org[i]) < 60);     // there is more to be had from them
		if (talk_open && asks)
			continue;
		// Break it into lines
		n = tokenizebyseparator(say_text[i], " ");
		lines = 0;
		wide = Text_Width(say_who[i], FALSE, [fs, fs, 0]);
		string cur = "", tr;
		for (k = 0; k < n; k++)
		{
			tr = (cur == "") ? argv(k) : strcat(cur, " ", argv(k));
			if (Text_Width(tr, FALSE, [fs, fs, 0]) > 180 * u && lines < 6)
			{
				ln[lines] = cur;
				lines++;
				wide = max(wide, Text_Width(cur, FALSE, [fs, fs, 0]));
				cur = argv(k);
			}
			else
				cur = tr;
		}
		ln[lines] = cur;
		lines++;
		wide = max(wide, Text_Width(cur, FALSE, [fs, fs, 0]));
		float a = bound(0, min((time - say_from[i]) * 5, (say_until[i] - time) * 3), 1);
		string more = strcat(Key_For(ACT_ASK), " or click: ask them something");
		float pic = (say_face[i] != "") ? 40 * u : 0;
		if (asks)
			wide = max(wide, Text_Width(more, FALSE, [6 * u, 6 * u, 0]));
		float bw = wide + 12 * u + (pic ? pic + 7 * u : 0), bh = max((lines + 1) * 9 * u + 8 * u + asks * 9 * u, pic + 10 * u);
		vector tl = [bound(4 * u, p_x - bw / 2, w - bw - 4 * u), max(((getstatf(STAT_QDC_BOSSHP) > 0) ? 88 : ((getstatf(STAT_QDC_TGTHP) > 0) ? 58 : 40)) * u, p_y - bh), 0];
		drawfill(tl, [bw, bh, 0], '0.05 0.035 0.03', a * 0.82, 0);
		Frame_Draw(tl, [bw, bh, 0], u, a);
		if (asks)
			Text_Draw(tl + [bw - 6 * u - Text_Width(more, FALSE, [6 * u, 6 * u, 0]), bh - 9.5 * u, 0], more, [6 * u, 6 * u, 0], '0.95 0.5 0.3', a, 0);
		if (pic)
		{
			Face_Draw(tl + [5 * u, 5 * u, 0], say_face[i], pic, u, a);
			tl_x += pic + 7 * u;
		}
		Text_Draw(tl + [6 * u, 4 * u, 0], say_who[i], [fs, fs, 0], '1 0.75 0.35', a, 0);
		for (k = 0; k < lines; k++)
			Text_Draw(tl + [6 * u, (4 + (k + 1) * 9) * u, 0], ln[k], [fs, fs, 0], '0.84 0.77 0.65', a, 0);
	}
}
