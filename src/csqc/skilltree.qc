// skilltree.qc
// The skill screen (K), the ability slots beside the health orb, and what is
// helping you just now. The trees themselves are in shared/skills.qc.

float Hud_Wrap(vector pos, string s, float sz, float maxw, vector rgb);   // hud.qc
float sk_hover;                // skill under the cursor, -1 = none
vector sk_pos, sk_size;
float sk_reset;                // cursor is on "forget everything"

float Sk_Rank(float i)
{
	if (i < 5)
		return floor(getstatf(STAT_QDC_SK1) / pow(8, i)) % 8;
	return floor(getstatf(STAT_QDC_SK2) / pow(8, i - 5)) % 8;
}

float Sk_CanBuy(float i)
{
	return getstatf(STAT_QDC_POINTS) > 0 && Sk_Rank(i) < SKILL_MAX && getstatf(STAT_QDC_LVL) >= Skill_Level(i) && (Skill_Above(i) < 0 || Sk_Rank(Skill_Above(i)) > 0);
}

// Each skill's picture. Abilities have their own; bonuses share a few.
string Sk_Icon(float c, float i)
{
	if (i == 9 || i == 11)
		return Gfx((c == 3) ? "ab13" : ((c == 4) ? "ab16" : ((c == 2) ? "ab15" : "ab14")));
	if (i == 10)
		return Gfx((c == 2) ? "ps_leech" : ((c == 4) ? "ps_dmg" : "ps_hp"));
	if (i < 3)
		return Gfx(strcat("ab", ftos((c - 1) * 3 + i + 1)));
	if (i >= 6)
		return Gfx(strcat("ab", ftos((c - 1) * 3 + i - 5)));
	switch (c * 10 + i)
	{
	case 13: case 33: case 45: return Gfx("ps_dmg");
	case 14: case 34: return Gfx("ps_arm");
	case 15: return Gfx("ps_hp");
	case 23: case 43: return Gfx("ps_crit");
	case 25: return Gfx("ps_leech");
	}
	return Gfx("ps_spd");
}

string Sk_Key(float i) { return Key_Short(ACT_AB1 + i); }

string Sk_Num(float v) { return (v == floor(v)) ? ftos(v) : sprintf("%.1f", v); }

// Text with # swapped for the skill's number at a rank. It stands out in green.
string Sk_Describe(float c, float i, float r)
{
	string s = Skill_Text(c, i);
	float at = strstrofs(s, "#");
	if (at < 0)
		return s;
	return strcat(substring(s, 0, at), "{", Sk_Num(Skill_Num(c, i, r)), "}", substring(s, at + 1, -1));
}

void Sk_Draw(float w, float h, float u)
{
	sk_hover = -1;
	sk_reset = FALSE;
	float c = getstatf(STAT_QDC_CLASS), i, r;
	if (!c)
		sk_open = FALSE;
	if (!sk_open)
		return;
	sk_size = [308 * u, 334 * u, 0];
	sk_pos = [(w - sk_size_x) / 2, max(4 * u, (h - 44 * u - sk_size_y) * 0.4), 0];
	drawfill(sk_pos + [4 * u, 5 * u, 0], sk_size, '0 0 0', 0.45, 0);
	drawpic(sk_pos, Gfx("panel"), sk_size, '1 1 1', 0.98, 0);
	float pts = getstatf(STAT_QDC_POINTS), lv = getstatf(STAT_QDC_LVL);
	Inv_Text(sk_pos + [14 * u, 12 * u, 0], strcat("Level ", ftos(lv), " ", Class_Title(c)), 7.5 * u, Class_Color(c));
	string t = pts ? strcat(ftos(pts), (pts == 1) ? " point" : " points") : "No points";
	Inv_Text(sk_pos + [sk_size_x - 14 * u - Text_Width(t, FALSE, [7 * u, 7 * u, 0]), 13 * u, 0], t, 7 * u, pts ? '0.88 0.68 0.36' : '0.6 0.55 0.5');
	vector bp = sk_pos + [14 * u, 25 * u, 0];
	float bw = sk_size_x - 28 * u;
	drawfill(bp, [bw, 5 * u, 0], '0.06 0.05 0.04', 1, 0);
	drawfill(bp, [bw * getstatf(STAT_QDC_XP), 5 * u, 0], '0.62 0.36 0.12', 1, 0);

	float is = 40 * u;
	for (i = 0; i < SKILLS; i++)
	{
		if (!Skill_Exists(c, i))
			break;
		float col = SK_COL(i), row = SK_ROW(i);
		r = Sk_Rank(i);
		vector p = sk_pos + [(26 + col * 72) * u, (38 + row * 62) * u, 0];
		if (row)     // the line from the skill above
			drawfill(p + [is / 2 - 1.5 * u, -20 * u, 0], [3 * u, 20 * u, 0], Sk_Rank(Skill_Above(i)) ? '0.62 0.38 0.18' : '0.25 0.21 0.18', 1, 0);
		float buy = Sk_CanBuy(i), over = Inv_CursorIn(p, [is, is, 0]);
		if (over)
			sk_hover = i;
		if (buy)
			drawfill(p - [2 * u, 2 * u, 0], [is + 4 * u, is + 4 * u, 0], '0.8 0.4 0.15', 0.45 + 0.35 * sin(time * 5), 0);
		drawpic(p, Gfx("slot"), [is, is, 0], over ? '1.3 1.25 1.15' : '1 1 1', 1, 0);
		float lit = r ? 1 : (buy ? 0.75 : 0.32);
		drawpic(p + [5 * u, 5 * u, 0], Sk_Icon(c, i), [is - 10 * u, is - 10 * u, 0], [lit, lit, lit], 1, 0);
		if (row == 2)
			Inv_Text(p + [is - 12 * u, 5 * u, 0], "+", 9 * u, '0.88 0.68 0.36' * max(0.5, lit));
		if (!row)
			Inv_Text(p + [6 * u, 5 * u, 0], Sk_Key(i), 7 * u, '0.92 0.8 0.58');
		// Points in it
		float k;
		for (k = 0; k < SKILL_MAX; k++)
			drawfill(p + [(4 + k * 6.6) * u, is + 2 * u, 0], [5 * u, 3 * u, 0], (k < r) ? '0.78 0.45 0.18' : '0.16 0.13 0.11', 1, 0);
	}

	// What the one under the cursor does
	vector tp = sk_pos + [14 * u, 226 * u, 0];
	drawfill(tp - [2 * u, 3 * u, 0], [bw + 4 * u, 100 * u, 0], '0 0 0', 0.6, 0);
	if (sk_hover < 0)
	{
		Hud_Wrap(tp + [2 * u, 2 * u, 0], "Point at a skill to see what it does now and what the next point would make of it. Click to put a point in it. Each skill needs a point in the one above it.", 6.5 * u, bw - 4 * u, '0.85 0.8 0.7');
		if (!getstatf(STAT_QDC_LEVEL) || getstatf(STAT_QDC_LEVEL) == PLACE_MARROW)
		{
			t = "Forget everything and choose again";
			vector rp = tp + [2 * u, 76 * u, 0];
			sk_reset = Inv_CursorIn(rp - [0, 3 * u, 0], [Text_Width(t, FALSE, [6.5 * u, 6.5 * u, 0]), 12 * u, 0]);
			Inv_Text(rp, t, 6.5 * u, sk_reset ? '1 0.6 0.4' : '0.85 0.45 0.35');
		}
		return;
	}
	i = sk_hover;
	r = Sk_Rank(i);
	Inv_Text(tp + [2 * u, 0, 0], Skill_Name(c, i), 8 * u, '1 0.8 0.5');
	t = strcat(ftos(r), " of ", ftos(SKILL_MAX), " points");
	if (Skill_Above(i) < 0)
		t = strcat("Every ", ftos(Skill_Cooldown(c, i, max(1, r))), " seconds    ", t);
	Inv_Text(tp + [bw - Text_Width(t, FALSE, [6 * u, 6 * u, 0]), u, 0], t, 6 * u, '0.85 0.8 0.7');
	float y = 12 * u, wide = bw - 42 * u;
	if (r)
	{
		Inv_Text(tp + [2 * u, y, 0], "NOW", 6 * u, '0.7 0.66 0.6');
		y += Hud_Wrap(tp + [40 * u, y, 0], Sk_Describe(c, i, r), 6.4 * u, wide, '0.8 0.76 0.68') + 3 * u;
	}
	if (r < SKILL_MAX)
	{
		// Exactly what one more point gives
		Inv_Text(tp + [2 * u, y, 0], r ? "NEXT" : "FIRST", 6 * u, '0.45 1 0.4');
		Inv_Text(tp + [2 * u, y + 7 * u, 0], "POINT", 6 * u, '0.45 1 0.4');
		y += max(15 * u, Hud_Wrap(tp + [40 * u, y, 0], Sk_Describe(c, i, r + 1), 6.4 * u, wide, '1 0.95 0.85'));
		float was = Skill_Num(c, i, r), v = Skill_Num(c, i, r + 1);
		if (r && was != v)
		{
			y += u;
			Inv_Text(tp + [40 * u, y, 0], strcat("That is {", Sk_Num(v), "} instead of ", Sk_Num(was)), 6.4 * u, '0.95 0.88 0.7');
			y += 8 * u;
		}
	}
	string need = "";
	if (r >= SKILL_MAX)
		need = "As good as it gets";
	else if (lv < Skill_Level(i))
		need = strcat("Needs level ", ftos(Skill_Level(i)));
	else if (Skill_Above(i) >= 0 && !Sk_Rank(Skill_Above(i)))
		need = strcat("Needs a point in ", Skill_Name(c, Skill_Above(i)));
	else if (Sk_CanBuy(i))
		need = r ? "Click to put a point in it" : "Click to learn it";
	else
		need = "No points left: every level brings one";
	Inv_Text(tp + [2 * u, 88 * u, 0], need, 6.4 * u, (Sk_CanBuy(i) || r >= SKILL_MAX) ? '0.5 0.95 0.45' : '1 0.5 0.4');
}

float Sk_Click(float button)
{
	if (!sk_open)
		return FALSE;
	if (!Inv_CursorIn(sk_pos, sk_size))
		return FALSE;
	if (button == 1 && sk_hover >= 0)
		localcmd(strcat("cmd qdc_learn ", ftos(sk_hover), "\n"));
	else if (button == 1 && sk_reset)
		localcmd("cmd qdc_unlearn\n");
	return TRUE;
}

// One ability in a well ss wide. n is its key, 0 to 3.
void Sk_Slot(vector p, float n, float ss, float u)
{
	float c = getstatf(STAT_QDC_CLASS), i = Skill_OnKey(n);
	float r = Sk_Rank(i);
	float left = max(0, getstatf(STAT_QDC_CD1 + n) - time);
	float ready = (left <= 0 && r);
	float lit = r ? (ready ? 1 : 0.45) : 0.2;
	drawpic(p + [u, u, 0], Sk_Icon(c, i), [ss - 2 * u, ss - 2 * u, 0], [lit, lit, lit], 1, 0);
	if (left > 0)
	{
		float k = bound(0, left / Skill_Cooldown(c, i, max(1, r)), 1);
		drawfill(p, [ss, ss * k, 0], '0 0 0', 0.65, 0);
		string t = (left < 1) ? sprintf("%.1f", left) : ftos(ceil(left));
		Inv_Text(p + [(ss - Text_Width(t, FALSE, [9 * u, 9 * u, 0])) / 2, ss * 0.36, 0], t, 9 * u, '0.95 0.88 0.74');
	}
	Inv_Text(p + [4 * u, 3 * u, 0], Sk_Key(n), 5 * u, r ? '0.87 0.7 0.45' : '0.5 0.45 0.4');
}

// Three of the abilities on the status bar, and the fourth on top of it
void Sk_Hud(vector p, float ss, float step, float u)
{
	float i;
	for (i = 0; i < 3; i++)
		Sk_Slot(p + [i * step, 0, 0], i, ss, u);
	if (getstatf(STAT_QDC_CLASS))
	{
		p += [2 * step, -(ss + 7 * u), 0];
		drawpic(p - [3 * u, 3 * u, 0], Gfx("slot"), [ss + 6 * u, ss + 6 * u, 0], '1 1 1', 1, 0);
		Sk_Slot(p, 3, ss, u);
	}
}

// What is helping you just now: its picture, its name, and how long it lasts.
// A new one goes on the right. Returns the x after it.
float Buff_Slot(vector p, string pic, string name, float ends, float full, vector col, float u)
{
	float left = ends - time, sz = 20 * u;
	if (left <= 0 || (left > 60 && full < 60))
		return p_x;
	float blink = (left < 2 && full > 2) ? 0.55 + 0.45 * sin(time * 14) : 1;
	drawfill(p - [1.2 * u, 1.2 * u, 0], [sz + 2.4 * u, sz + 2.4 * u, 0], col * 0.8, 0.9 * blink, 0);
	drawpic(p, Gfx(pic), [sz, sz, 0], '1 1 1', 1, 0);
	if (full > 0)
	{
		float gone = bound(0, 1 - left / full, 1);
		drawfill(p, [sz, sz * gone, 0], '0 0 0', 0.55, 0);
		string t = (left < 1) ? sprintf("%.1f", left) : ftos(ceil(left));
		Inv_Text(p + [(sz - Text_Width(t, FALSE, [8 * u, 8 * u, 0])) / 2, 6.5 * u, 0], t, 8 * u, '1 0.95 0.85');
	}
	Inv_Text(p + [0, -8.5 * u, 0], name, 6 * u, col);
	return p_x + max(sz, Text_Width(name, FALSE, [6 * u, 6 * u, 0])) + 7 * u;
}

void Buffs_Hud(vector p, float u)
{
	float k = getstatf(STAT_QDC_HASTEKIND);
	p_x = Buff_Slot(p, "ab3", "WAR CRY", getstatf(STAT_QDC_CRY), 8, '1 0.65 0.3', u);
	p_x = Buff_Slot(p, "ab14", "IRON OATH", getstatf(STAT_QDC_OATH), 9, '0.95 0.88 0.65', u);
	if (k == HASTE_BLOOD)
		p_x = Buff_Slot(p, "ab15", "BLOOD PRICE", getstatf(STAT_QDC_HASTE), 10, '1 0.35 0.28', u);
	else if (k == HASTE_PACK)
		p_x = Buff_Slot(p, "ps_spd", "PACK HUNTER", getstatf(STAT_QDC_HASTE), 6, '0.55 0.95 0.45', u);
	else
		p_x = Buff_Slot(p, "ab13", "CIRCLE", getstatf(STAT_QDC_HASTE), 0, '0.4 1 0.7', u);
	p_x = Buff_Slot(p, "ab16", "SHROUD", getstatf(STAT_QDC_SHROUD), 6, '0.7 0.75 0.85', u);
	k = getstatf(STAT_QDC_DRINK);
	if (k)
		Buff_Slot(p, "potion", (k == 1) ? "STOUT" : ((k == 2) ? "COMFORT" : ((k == 3) ? "BIDDY" : "GOOSE WATER")), getstatf(STAT_QDC_DRUNK), 480, (k == 1) ? '0.9 0.65 0.35' : ((k == 2) ? '0.6 0.8 0.95' : ((k == 3) ? '1 0.4 0.3' : '0.6 0.95 0.75')), u);
}
