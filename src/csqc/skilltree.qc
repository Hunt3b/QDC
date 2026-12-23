// skilltree.qc
// The skill screen (K), the three ability slots beside the health orb, and
// the experience bar. The trees themselves are in shared/skills.qc.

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
	return getstatf(STAT_QDC_POINTS) > 0 && Sk_Rank(i) < SKILL_MAX && getstatf(STAT_QDC_LVL) >= Skill_Level(i) && (i < 3 || Sk_Rank(i - 3) > 0);
}

// Each skill's picture. Abilities have their own; bonuses share a few.
string Sk_Icon(float c, float i)
{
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

string Sk_Key(float i) { return (i == 0) ? "E" : ((i == 1) ? "R" : "F"); }

// Text with # swapped for the skill's number at a rank
string Sk_Describe(float c, float i, float r)
{
	string s = Skill_Text(c, i);
	float at = strstrofs(s, "#");
	if (at < 0)
		return s;
	float v = Skill_Num(c, i, r);
	return strcat(substring(s, 0, at), (v == floor(v)) ? ftos(v) : sprintf("%.1f", v), substring(s, at + 1, -1));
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
	sk_size = [236 * u, 300 * u, 0];
	sk_pos = [(w - sk_size_x) / 2, max(4 * u, (h - sk_size_y) * 0.4), 0];
	drawfill(sk_pos + [4 * u, 5 * u, 0], sk_size, '0 0 0', 0.45, 0);
	drawpic(sk_pos, Gfx("panel"), sk_size, '1 1 1', 0.98, 0);
	float pts = getstatf(STAT_QDC_POINTS), lv = getstatf(STAT_QDC_LVL);
	Inv_Text(sk_pos + [14 * u, 12 * u, 0], strcat("Level ", ftos(lv), " ", Class_Title(c)), 7.5 * u, Class_Color(c));
	string t = pts ? strcat(ftos(pts), (pts == 1) ? " point" : " points") : "No points";
	Inv_Text(sk_pos + [sk_size_x - 14 * u - stringwidth(t, FALSE, [7 * u, 7 * u, 0]), 13 * u, 0], t, 7 * u, pts ? '1 0.85 0.4' : '0.6 0.55 0.5');
	vector bp = sk_pos + [14 * u, 25 * u, 0];
	float bw = sk_size_x - 28 * u;
	drawfill(bp, [bw, 5 * u, 0], '0.05 0.04 0.05', 1, 0);
	drawfill(bp, [bw * getstatf(STAT_QDC_XP), 5 * u, 0], '0.75 0.55 0.2', 1, 0);

	float is = 40 * u;
	for (i = 0; i < SKILLS; i++)
	{
		float col = SK_COL(i), row = SK_ROW(i);
		r = Sk_Rank(i);
		vector p = sk_pos + [(26 + col * 72) * u, (38 + row * 62) * u, 0];
		if (row)     // the line from the skill above
			drawfill(p + [is / 2 - 1.5 * u, -20 * u, 0], [3 * u, 20 * u, 0], Sk_Rank(i - 3) ? '0.85 0.62 0.25' : '0.25 0.21 0.18', 1, 0);
		float buy = Sk_CanBuy(i), over = Inv_CursorIn(p, [is, is, 0]);
		if (over)
			sk_hover = i;
		if (buy)
			drawfill(p - [2 * u, 2 * u, 0], [is + 4 * u, is + 4 * u, 0], '1 0.8 0.35', 0.45 + 0.35 * sin(time * 5), 0);
		drawpic(p, Gfx("slot"), [is, is, 0], over ? '1.3 1.25 1.15' : '1 1 1', 1, 0);
		float lit = r ? 1 : (buy ? 0.75 : 0.32);
		drawpic(p + [5 * u, 5 * u, 0], Sk_Icon(c, i), [is - 10 * u, is - 10 * u, 0], [lit, lit, lit], 1, 0);
		if (row == 2)
			Inv_Text(p + [is - 12 * u, 5 * u, 0], "+", 9 * u, '1 0.85 0.4' * max(0.5, lit));
		if (!row)
			Inv_Text(p + [6 * u, 5 * u, 0], Sk_Key(i), 7 * u, '1 0.9 0.6');
		// Points in it
		float k;
		for (k = 0; k < SKILL_MAX; k++)
			drawfill(p + [(4 + k * 6.6) * u, is + 2 * u, 0], [5 * u, 3 * u, 0], (k < r) ? '1 0.75 0.3' : '0.16 0.13 0.11', 1, 0);
	}

	// What the one under the cursor does
	vector tp = sk_pos + [14 * u, 226 * u, 0];
	drawfill(tp - [2 * u, 3 * u, 0], [bw + 4 * u, 66 * u, 0], '0 0 0', 0.5, 0);
	if (sk_hover < 0)
	{
		Hud_Wrap(tp + [2 * u, 2 * u, 0], "Point at a skill to see what it does. Click to put a point in it. Each skill needs a point in the one above it.", 6 * u, bw - 4 * u, '0.7 0.65 0.58');
		if (!getstatf(STAT_QDC_LEVEL))
		{
			t = "Forget everything and choose again";
			vector rp = tp + [2 * u, 48 * u, 0];
			sk_reset = Inv_CursorIn(rp - [0, 3 * u, 0], [stringwidth(t, FALSE, [6 * u, 6 * u, 0]), 12 * u, 0]);
			Inv_Text(rp, t, 6 * u, sk_reset ? '1 0.6 0.4' : '0.75 0.4 0.3');
		}
		return;
	}
	i = sk_hover;
	r = Sk_Rank(i);
	Inv_Text(tp + [2 * u, 0, 0], Skill_Name(c, i), 8 * u, '1 0.85 0.5');
	t = strcat(ftos(r), " of ", ftos(SKILL_MAX));
	if (i < 3)
		t = strcat("Every ", ftos(Skill_Cooldown(c, i, max(1, r))), " seconds    ", t);
	Inv_Text(tp + [bw - stringwidth(t, FALSE, [6 * u, 6 * u, 0]), u, 0], t, 6 * u, '0.7 0.65 0.58');
	float y = 12 * u + Hud_Wrap(tp + [2 * u, 12 * u, 0], Sk_Describe(c, i, max(1, r)), 6 * u, bw - 4 * u, '0.92 0.88 0.8');
	string need = "";
	if (r && r < SKILL_MAX && Skill_Num(c, i, r + 1) != Skill_Num(c, i, r))
	{
		float v = Skill_Num(c, i, r + 1);
		need = strcat("Next point: ", (v == floor(v)) ? ftos(v) : sprintf("%.1f", v));
	}
	if (lv < Skill_Level(i))
		need = strcat("Needs level ", ftos(Skill_Level(i)));
	else if (i >= 3 && !Sk_Rank(i - 3))
		need = strcat("Needs a point in ", Skill_Name(c, i - 3));
	else if (Sk_CanBuy(i))
		need = strcat((need != "") ? strcat(need, "    ") : "", "Click to learn");
	Inv_Text(tp + [2 * u, min(y + 2 * u, 55 * u), 0], need, 6 * u, Sk_CanBuy(i) ? '0.5 0.95 0.45' : '1 0.45 0.35');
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

// The three abilities, and the experience bar underneath them
void Sk_Hud(vector p, float ss, float u)
{
	float c = getstatf(STAT_QDC_CLASS), i;
	for (i = 0; i < 3; i++)
	{
		float r = Sk_Rank(i);
		float left = max(0, getstatf(STAT_QDC_CD1 + i) - time);
		float ready = (left <= 0 && r);
		drawpic(p, Gfx("slot"), [ss, ss, 0], '1 1 1', 0.9, 0);
		float lit = r ? (ready ? 1 : 0.45) : 0.2;
		drawpic(p + [4 * u, 4 * u, 0], Sk_Icon(c, i), [ss - 8 * u, ss - 8 * u, 0], [lit, lit, lit], 1, 0);
		if (left > 0)
		{
			float k = bound(0, left / Skill_Cooldown(c, i, max(1, r)), 1);
			drawfill(p + [3 * u, 3 * u, 0], [ss - 6 * u, (ss - 6 * u) * k, 0], '0 0 0', 0.6, 0);
			string t = (left < 1) ? sprintf("%.1f", left) : ftos(ceil(left));
			Inv_Text(p + [(ss - stringwidth(t, FALSE, [9 * u, 9 * u, 0])) / 2, ss * 0.36, 0], t, 9 * u, '1 0.95 0.85');
		}
		Inv_Text(p + [4 * u, 3 * u, 0], Sk_Key(i), 5 * u, r ? '1 0.85 0.5' : '0.5 0.45 0.4');
		p_x += ss + 3 * u;
	}
	float pts = getstatf(STAT_QDC_POINTS);
	if (pts && !sk_open)
	{
		vector pp = p + [3 * u, 4 * u, 0];
		drawfill(pp, [15 * u, 15 * u, 0], '1 0.75 0.25', 0.5 + 0.35 * sin(time * 4), 0);
		drawfill(pp + [u, u, 0], [13 * u, 13 * u, 0], '0.12 0.08 0.04', 1, 0);
		Inv_Text(pp + [4.5 * u, 4 * u, 0], "K", 7 * u, '1 0.85 0.4');
		Inv_Text(pp + [18 * u, 5 * u, 0], (pts == 1) ? "skill point" : strcat(ftos(pts), " skill points"), 5.5 * u, '1 0.85 0.5');
	}
}
