// forge.qc
// The rune forge (ssqc/forge.qc), and the list of the runewords you have read about. The
// forge takes the place of the shelves in the trader's panel: click a thing in the pack,
// then a kind of rune, then what should be done, and then the button. The runewords open
// from the top of the pack, anywhere.

#define FG_MAX 26
var float fg_type = 1;                      // the kind of rune
float fg_have[7];
string fg_said, fg_could;
float fg_level, fg_new;
float fg_n;
var float fg_sel = -1;
float fg_work[FG_MAX], fg_a[FG_MAX], fg_price[FG_MAX];
string fg_text[FG_MAX], fg_why[FG_MAX];
float fg_hover, fg_hovertype, fg_hovergo;

float Forge_On() { return forge_on && shop_open && VENDOR_FORGES(shop_open); }

void Forge_Look() { localcmd(sprintf("cmd qdc_forge %g %g\n", fg_ent, fg_type)); }

void Forge_Read()
{
	float i, work = 0, a = 0, at;
	string s;
	if (fg_sel >= 0 && fg_sel < fg_n)
	{
		work = fg_work[fg_sel];
		a = fg_a[fg_sel];
	}
	fg_ent = readshort();
	fg_type = readbyte();
	for (i = 1; i <= 6; i++)
		fg_have[i] = readshort();
	fg_said = strzone(readstring());
	fg_could = strzone(readstring());
	fg_n = 0;
	fg_sel = -1;
	fg_new = 0;
	if (fg_ent)
	{
		fg_new = readbyte();
		fg_level = readshort();
	}
	while ((i = readbyte()))
	{
		float k = min(fg_n, FG_MAX - 1);
		fg_work[k] = i;
		fg_a[k] = readbyte();
		fg_price[k] = readshort();
		s = readstring();
		at = strstrofs(s, "|", 0);
		fg_text[k] = strzone((at < 0) ? s : substring(s, 0, at));
		fg_why[k] = strzone((at < 0) ? "" : substring(s, at + 1, -1));
		// What was chosen stays chosen, unless something has just been done
		if (fg_said == "" && i == work && fg_a[k] == a && fg_price[k])
			fg_sel = k;
		fg_n = k + 1;
	}
}

// Something in the pack was clicked, or dragged here
void Forge_Choose(float i)
{
	if (Is_Gem(inv_base[i]))
		fg_type = inv_base[i] - 18;
	else
	{
		if (fg_ent != inv_ent[i])
			fg_sel = -1;
		fg_ent = inv_ent[i];
	}
	Forge_Look();
}

// A line one can click: to the forge, or back again
void Forge_Way(vector p, float wide, string t, float u)
{
	vector s = [wide, 15 * u, 0];
	forge_over = Inv_CursorIn(p, s);
	drawfill(p, s, '1 0.5 0.15', forge_over ? 0.32 : 0.14, 0);
	Frame_Draw(p, s, u, 1);
	float fs = Text_Fit(t, 6.4 * u, wide - 8 * u);
	Inv_Text(p + [(wide - Text_Width(t, FALSE, [fs, fs, 0])) / 2, 4 * u, 0], t, fs, forge_over ? '1 0.9 0.7' : '1 0.72 0.4');
}

void Forge_Draw(float w, float h, float u)
{
	float i, y, fs, k, tall = 0, over, c;
	vector p, s, col;
	string t;
	fg_hover = -1;
	fg_hovertype = fg_hovergo = 0;
	k = Inv_Index(fg_ent);
	if (fg_ent && k < 0)
		fg_ent = fg_n = 0;             // it has gone
	for (i = 0; i < fg_n; i++)
		tall += (fg_why[i] != "" ? 19 : 12) * u;
	shop_size = [250 * u, 210 * u + (fg_ent ? tall + 10 * u : 0), 0];
	shop_pos = [8 * u, 6 * u, 0];           // always at the top, so that the runes stay put
	drawfill(shop_pos + [4 * u, 5 * u, 0], shop_size, '0 0 0', 0.45, 0);
	drawfill(shop_pos, shop_size, '0.055 0.038 0.032', 0.98, 0);
	Frame_Draw(shop_pos, shop_size, u, 1);
	t = "RUNE FORGE";
	Text_Title(shop_pos + [(shop_size_x - Title_Width(t, 9 * u)) / 2, 8 * u, 0], t, 9 * u, '0.87 0.76 0.57', 1);

	// The thing on it
	p = shop_pos + [12 * u, 24 * u, 0];
	s = [44 * u, 58 * u, 0];
	drawfill(p, s, '0 0 0', 0.55, 0);
	Frame_Draw(p, s, u, 0.7);
	vector q = p + [52 * u, 2 * u, 0];
	float room = shop_size_x - 76 * u;
	if (fg_ent)
	{
		Item_Art(inv_base[k], p + [3 * u, 3 * u, 0], s - [6 * u, 6 * u, 0], 20 * u, 1);
		fs = Text_Fit(inv_name[k], 8 * u, room);
		Inv_Text(q, inv_name[k], fs, Rarity_Color(inv_rarity[k]));
		Inv_Text(q + [0, 12 * u, 0], sprintf("Level %g", fg_level), 6.2 * u, '0.75 0.68 0.6');
		t = (fg_could != "") ? strcat(Rune_Called(fg_type), " can give it ", fg_could) : "";
	}
	else
		t = "Click something in your pack, or something you wear, to put it here. Then choose which runes to burn: the kind decides what comes of it.";
	Hud_Wrap(q + [0, fg_ent ? 23 * u : 4 * u, 0], t, 6 * u, room, '0.75 0.68 0.6');

	// The runes, counted by what they are made of
	y = 88 * u;
	c = 34 * u;
	for (i = 1; i <= 6; i++)
	{
		p = shop_pos + [12 * u + (i - 1) * (c + 4.4 * u), y, 0];
		s = [c, 40 * u, 0];
		col = Gem_Color(18 + i);
		over = Inv_CursorIn(p, s);
		if (over)
			fg_hovertype = i;
		drawfill(p, s, col, (i == fg_type) ? 0.3 : (over ? 0.18 : 0.06), 0);
		if (i == fg_type)
			Frame_Draw(p, s, u, 1);
		drawpic(p + [(c - 20 * u) / 2, 2 * u, 0], Gfx(strcat("item", ftos(18 + i))), [20 * u, 20 * u, 0], '1 1 1', fg_have[i] ? 1 : 0.35, 0);
		t = Rune_Called(i);
		Inv_Text(p + [(c - Text_Width(t, FALSE, [5.4 * u, 5.4 * u, 0])) / 2, 22 * u, 0], t, 5.4 * u, '0.85 0.78 0.66');
		t = ftos(fg_have[i]);
		Inv_Text(p + [(c - Text_Width(t, FALSE, [7 * u, 7 * u, 0])) / 2, 30 * u, 0], t, 7 * u, fg_have[i] ? '1 0.9 0.6' : '0.5 0.45 0.4');
	}
	y += 43 * u;
	t = "A chipped rune counts 1, a plain one 2, a flawless one 4, a perfect one 8.";
	Inv_Text(shop_pos + [12 * u, y, 0], t, Text_Fit(t, 5.4 * u, shop_size_x - 24 * u), '0.55 0.5 0.44');
	t = "Those in your pack burn first, then those in your chest in Hallowmere.";
	Inv_Text(shop_pos + [12 * u, y + 7.5 * u, 0], t, Text_Fit(t, 5.4 * u, shop_size_x - 24 * u), '0.55 0.5 0.44');
	y += 19 * u;

	// What can be done
	for (i = 0; i < fg_n && fg_ent; i++)
	{
		float r = (fg_why[i] != "" ? 19 : 12) * u;
		if (!i || fg_work[i] != fg_work[i - 1])
			if (i)
			{
				drawfill(shop_pos + [12 * u, y + u, 0], [shop_size_x - 24 * u, 0.6 * u, 0], '0.42 0.3 0.18', 0.8, 0);
				y += 3 * u;
			}
		p = shop_pos + [10 * u, y, 0];
		s = [shop_size_x - 20 * u, r - u, 0];
		over = Inv_CursorIn(p, s);     // (on its own: "a && f()" into a float forgets f)
		if (!fg_price[i])
			over = FALSE;
		if (over)
			fg_hover = i;
		if (i == fg_sel || over)
			drawfill(p, s, '1 0.5 0.15', (i == fg_sel) ? 0.32 : 0.14, 0);
		col = !fg_price[i] ? '0.45 0.41 0.37' : ((fg_new && fg_work[i] == FORGE_CHANGE && fg_a[i] == fg_new) ? '0.45 1 0.4' : '0.6 0.75 1');
		if (fg_work[i] != FORGE_CHANGE && fg_price[i])
			col = '1 0.78 0.45';
		t = (fg_work[i] == FORGE_CHANGE) ? strcat("Change  ", fg_text[i]) : fg_text[i];
		Inv_Text(p + [4 * u, 2.4 * u, 0], t, Text_Fit(t, 6.2 * u, s_x - 40 * u), col);
		if (fg_why[i] != "")
			Inv_Text(p + [8 * u, 10.6 * u, 0], fg_why[i], Text_Fit(fg_why[i], 5.4 * u, s_x - 14 * u), fg_price[i] ? '0.45 0.95 0.4' : '0.5 0.45 0.4');
		if (fg_price[i])
		{
			t = ftos(fg_price[i]);
			float tw = Text_Width(t, FALSE, [6.4 * u, 6.4 * u, 0]);
			drawpic(p + [s_x - 13 * u, 0.6 * u, 0], Gfx(strcat("item", ftos(18 + fg_type))), [10 * u, 10 * u, 0], '1 1 1', 1, 0);
			Inv_Text(p + [s_x - 15 * u - tw, 2.2 * u, 0], t, 6.4 * u, (fg_have[fg_type] >= fg_price[i]) ? '1 0.9 0.6' : '1 0.35 0.3');
		}
		y += r;
	}

	// And the button
	y = shop_size_y - 56 * u;
	if (fg_said != "")
		Inv_Text(shop_pos + [12 * u, y, 0], fg_said, Text_Fit(fg_said, 6.4 * u, shop_size_x - 24 * u), '0.45 1 0.4');
	p = shop_pos + [10 * u, y + 11 * u, 0];
	s = [shop_size_x - 20 * u, 19 * u, 0];
	float ok = fg_ent && fg_sel >= 0 && fg_have[fg_type] >= fg_price[fg_sel];
	fg_hovergo = Inv_CursorIn(p, s);
	if (!ok)
		fg_hovergo = FALSE;
	t = ok ? strcat("Burn ", ftos(fg_price[fg_sel]), " ", strcat(Rune_Called(fg_type), " and do it")) : ((fg_ent && fg_sel >= 0) ? strcat("Not enough ", Rune_Called(fg_type), " runes") : (fg_ent ? "Choose what to do" : "Nothing on the forge"));
	drawfill(p, s, ok ? '1 0.45 0.12' : '0.3 0.27 0.24', ok ? (fg_hovergo ? 0.6 : 0.36) : 0.25, 0);
	Frame_Draw(p, s, u, 1);
	Inv_Text(p + [(s_x - Text_Width(t, FALSE, [7.4 * u, 7.4 * u, 0])) / 2, 5.6 * u, 0], t, 7.4 * u, ok ? '1 0.95 0.8' : '0.55 0.5 0.44');
	Forge_Way(shop_pos + [10 * u, shop_size_y - 21 * u, 0], shop_size_x - 20 * u, "Back to the shelves", u);
}

// A click in the trader's panel. TRUE if it was for the forge
float Forge_Click(float button)
{
	if (forge_over)
	{
		if (button == 1)
		{
			forge_on = !forge_on;
			fg_said = "";
			if (forge_on)
				Forge_Look();
		}
		return TRUE;
	}
	if (!Forge_On())
		return FALSE;
	if (button != 1)
		return TRUE;
	if (fg_hovertype)
	{
		fg_type = fg_hovertype;
		Forge_Look();
	}
	else if (fg_hover >= 0)
		fg_sel = (fg_sel == fg_hover) ? -1 : fg_hover;
	else if (fg_hovergo)
	{
		localcmd(sprintf("cmd qdc_forge_do %g %g %g %g %g\n", fg_ent, fg_type, fg_work[fg_sel], fg_a[fg_sel], fg_price[fg_sel]));
		fg_sel = -1;                 // (so that a second click does nothing)
	}
	return TRUE;
}

// ---------------------------------------------------------------------------
// The runewords
// ---------------------------------------------------------------------------
float Words_Count()
{
	float i, n = 0;
	for (i = 1; i <= WORDS; i++)
		n += Word_Known(getstatf(STAT_QDC_WORDS), i);
	return n;
}

// At the top of the pack. Draws it, or says whether the cursor is on it
vector words_at, words_size;
float Words_Button(vector p, float u, float draw)
{
	if (!draw)
		return Inv_CursorIn(words_at, words_size);
	string t = sprintf("Runewords %g", Words_Count());
	words_size = [Text_Width(t, FALSE, [5.4 * u, 5.4 * u, 0]) + 8 * u, 11 * u, 0];
	words_at = p + [9 * u, 6 * u, 0];
	float over = Inv_CursorIn(words_at, words_size);
	drawfill(words_at, words_size, '1 0.45 0.2', words_open ? 0.45 : (over ? 0.32 : 0.14), 0);
	Frame_Draw(words_at, words_size, 0.8 * u, 1);
	Inv_Text(words_at + [4 * u, 2.6 * u, 0], t, 5.4 * u, '1 0.8 0.6');
	return over;
}

vector words_pos, words_box;
void Words_Draw(float w, float h, float u)
{
	float i, k, y, known = getstatf(STAT_QDC_WORDS), row = 25 * u;
	string t, r;
	words_box = [250 * u, 44 * u + WORDS * row, 0];
	words_pos = [8 * u, max(4 * u, (h - 44 * u - words_box_y) * 0.35), 0];
	drawfill(words_pos + [4 * u, 5 * u, 0], words_box, '0 0 0', 0.45, 0);
	drawfill(words_pos, words_box, '0.055 0.038 0.032', 0.98, 0);
	Frame_Draw(words_pos, words_box, u, 1);
	t = "RUNEWORDS";
	Text_Title(words_pos + [(words_box_x - Title_Width(t, 9 * u)) / 2, 7 * u, 0], t, 9 * u, '0.87 0.76 0.57', 1);
	Hud_Wrap(words_pos + [10 * u, 19 * u, 0], "Set these runes in this order into a plain or blue thing with just as many sockets. Better runes make a stronger word. They never come out again.", 5.4 * u, words_box_x - 20 * u, '0.75 0.68 0.6');
	y = 38 * u;
	for (i = 1; i <= WORDS; i++)
	{
		vector p = words_pos + [8 * u, y, 0], s = [words_box_x - 16 * u, row - 1.5 * u, 0];
		float have = Word_Known(known, i);
		drawfill(p, s, have ? '1 0.45 0.3' : '0 0 0', have ? 0.1 : 0.35, 0);
		if (have)
		{
			Inv_Text(p + [4 * u, 2 * u, 0], Word_Name(i), 6.6 * u, Rarity_Color(6));
			t = (Word_Where(i) == WORD_WEAPON) ? "Weapon" : "Helmet or armour";
			Inv_Text(p + [82 * u, 2.8 * u, 0], t, 5.4 * u, '0.7 0.63 0.55');
			r = Word_Runes(i);
			for (k = 0; k < strlen(r); k++)
			{
				float g = str2chr(r, k) - '0', x = 134 * u + k * 34 * u;
				drawpic(p + [x, u, 0], Gfx(strcat("item", ftos(18 + g))), [10 * u, 10 * u, 0], '1 1 1', 1, 0);
				Inv_Text(p + [x + 10.5 * u, 2.8 * u, 0], Rune_Called(g), 5.4 * u, Gem_Color(18 + g));
			}
			t = Word_Power(i);
			Inv_Text(p + [4 * u, 13.6 * u, 0], t, Text_Fit(t, 5.6 * u, s_x - 8 * u), '1 0.75 0.4');
		}
		else
			Inv_Text(p + [4 * u, 8 * u, 0], "A page you haven't found", 5.6 * u, '0.42 0.38 0.34');
		y += row;
	}
}

float Words_Click()
{
	if (!Inv_CursorIn(words_pos, words_box))
		return FALSE;
	return TRUE;
}
