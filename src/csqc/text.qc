// text.qc
// Writing. Quake's own letters are pretty and hard to read, so they are left for a few
// large headings (Text_Title). Everything else is written with pictures of a plain
// condensed font, one for each height and never stretched, so that it stays sharp;
// every letter has a dark edge of its own (tools/make_font.py makes them).
//
// A word between { and } comes out in the colour text_mark. $medkit$ and the like
// become the key that does it (keys.qc).

#define TEXT_TALL 1.26          // how much higher the letters are than the size asked for...
#define TEXT_LESS 0.88          // ...less this, but no letters get smaller than TEXT_LEAST by it
#define TEXT_LEAST 12
var float autocvar_qdc_text = 1;        // "Text size"
string font_pic[FONT_SIZES];
float font_pick[90];            // the best height for every number of pixels
vector text_mark = '0.45 1 0.4';
float text_k;                   // pixels of the screen to one of ours
#ifdef MENU
vector me_screen;
#endif

void Text_Init()
{
	float i, k, best;
	for (i = 0; i < FONT_SIZES; i++)
	{
		font_pic[i] = strzone(sprintf("gfx/qdc/font%d.tga", font_size[i]));
		precache_pic(font_pic[i]);
	}
	for (k = 0; k < 90; k++)
	{
		best = 0;
		for (i = 1; i < FONT_SIZES; i++)
			if (fabs(font_size[i] - k) <= fabs(font_size[best] - k))
				best = i;
		font_pick[k] = best;
	}
}

// Once a frame, before anything is written
void Text_Frame(float h)
{
#ifdef MENU
	vector scr = me_screen;               // (src/menu)
#else
	vector scr = getproperty(VF_SCREENPSIZE);
#endif
	text_k = (scr_y > 0 && h > 0) ? scr_y / h : 1;
}

float Text_Pick(float sz)
{
	float px = sz * text_k * TEXT_TALL * autocvar_qdc_text;
	return font_pick[bound(0, floor(max(px * TEXT_LESS, min(px, TEXT_LEAST)) + 0.5), 89)];
}

float Text_Width(string s, float colours, vector size)
{
	float i, c, n = strlen(s), x = 0, px = font_size[Text_Pick(size_x)];
	for (i = 0; i < n; i++)
	{
		c = str2chr(s, i) & 127;
		if (c < 32 || c == '{' || c == '}')
			continue;
		x += max(1, floor(font_wide[c - 32] * px / 1000 + 0.5));
	}
	return x / text_k;
}

// The largest letters, up to this size, with which it fits
float Text_Fit(string s, float sz, float wide)
{
	float least = sz * 0.6;
	while (sz > least && Text_Width(s, FALSE, [sz, sz, 0]) > wide)
		sz *= 0.94;
	return sz;
}

float text_plain;            // dark ink on something light: leave the colour alone
void Text_Draw(vector pos, string s, vector size, vector rgb, float alpha, float flags)
{
	float i, c, w, n = strlen(s), f = Text_Pick(size_x), px = font_size[f];
	float pad = 2 + floor(px / 16), cellw = px + 2 * pad, cellh = floor(px * 5 / 4) + 2 * pad;
	float m = max(rgb_x, rgb_y, rgb_z), x, y;
	string pic = font_pic[f];
	if (alpha <= 0 || pos_x < -4000)
		return;
	// Dull colours were chosen for thick letters: thin ones have to be brighter
	if (m > 0.05 && m < 0.95 && !text_plain)
		rgb = rgb * (0.4 + 0.6 * 0.95 / m);
	vector now = rgb;
	x = floor(pos_x * text_k + 0.5);
	y = floor((pos_y + size_y * 0.9) * text_k + 0.5) - pad - floor(px * 0.98 + 0.5);
	for (i = 0; i < n; i++)
	{
		c = str2chr(s, i) & 127;
		if (c == '{')
			now = text_mark;
		else if (c == '}')
			now = rgb;
		if (c < 32 || c == '{' || c == '}')
			continue;
		c -= 32;
		w = max(1, floor(font_wide[c] * px / 1000 + 0.5));
		if (c)
			drawsubpic([(x - pad) / text_k, y / text_k, 0], [(w + 2 * pad) / text_k, cellh / text_k, 0], pic,
				[(c % 16) / 16, floor(c / 16) / 6, 0], [(w + 2 * pad) / (cellw * 16), 1 / 6, 0], now, alpha, flags);
		x += w;
	}
}

// Quake's own letters, for headings
float Title_Width(string s, float sz) { return stringwidth(s, FALSE, [sz, sz, 0]); }
void Text_Title(vector p, string s, float sz, vector rgb, float alpha)
{
	drawstring(p + [sz * 0.12, sz * 0.12, 0], s, [sz, sz, 0], '0 0 0', alpha, 0);
	drawstring(p, s, [sz, sz, 0], rgb, alpha, 0);
}
