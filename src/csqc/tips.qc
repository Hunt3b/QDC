// tips.qc
// The boxes that explain an item, with the comparison written into them. Next
// to each number stands, in grey, the best and worst it could have been and,
// in green or red, how it differs from what you wear in that place. Under
// that: what you would lose, and what it all comes to.
//
// Everything comes from the item's own lines (Item_Describe on the server).
// Two lines are about the same thing if they are the same but for their last
// number, so new kinds of bonus need nothing here.

#define TIP_FS 5.2
#define TIP_MAX 56             // lines in one box
#define TIP_BOXES 2            // the item, and the one you wear
string tl_text[112], tl_range[112], tl_diff[112];
float tl_kind[112], tl_better[112];
float tl_n[TIP_BOXES];

enum { TL_PLAIN, TL_BONUS, TL_BAD, TL_GOOD, TL_GEM, TL_NOGEM, TL_POWER, TL_SETON, TL_SETOFF, TL_HEAD, TL_RULE };

vector Tip_Color(float k)
{
	switch (k)
	{
	case TL_BONUS: return '0.5 0.7 1';
	case TL_BAD: return '1 0.35 0.3';
	case TL_GOOD: return '0.45 0.95 0.4';
	case TL_GEM: return '0.5 0.95 0.75';
	case TL_NOGEM: return '0.55 0.5 0.45';
	case TL_POWER: return '1 0.7 0.25';
	case TL_SETON: return '0.42 0.95 0.4';
	case TL_SETOFF: return '0.47 0.5 0.44';
	case TL_HEAD: return '0.87 0.76 0.57';
	}
	return '0.85 0.85 0.85';
}

void Tip_Add(float box, string t, float kind)
{
	float i = box * TIP_MAX + tl_n[box];
	if (tl_n[box] >= TIP_MAX)
		return;
	tl_text[i] = t;
	tl_kind[i] = kind;
	tl_range[i] = tl_diff[i] = "";
	tl_better[i] = 0;
	tl_n[box] += 1;
}

// Splits an item's description into lines, and takes the marks at their
// beginnings and the ranges at their ends off.
void Tip_Lines(float box, string desc)
{
	float i, n = tokenizebyseparator(desc, "\n"), at;
	for (i = 0; i < n; i++)
	{
		string s = argv(i), c = substring(s, 0, 1), r = "";
		float k = TL_PLAIN;
		if (s == "")
			continue;
		if (c == "+") k = TL_BONUS;
		if (c == "-" || substring(s, 0, 5) == "Curse") k = TL_BAD;
		if (c == "o") k = (substring(s, 0, 7) == "o Empty") ? TL_NOGEM : TL_GEM;
		if (c == "^") k = TL_GOOD;
		if (c == "#") k = TL_SETON;
		if (c == "~") k = TL_SETOFF;
		if (c == "*") k = TL_POWER;
		if (c == "=") k = TL_RULE;
		if (c == "^" || c == "#" || c == "~" || c == "*")
			s = substring(s, 1, -1);
		at = strstrofs(s, " [");
		if (at > 0)
		{
			r = substring(s, at, -1);
			s = substring(s, 0, at);
		}
		Tip_Add(box, s, k);
		tl_range[box * TIP_MAX + tl_n[box] - 1] = r;
	}
}

// What a line is about: the line without its last number, which goes to
// tip_val. tip_unit is "%" if that is what it's counted in.
float tip_val, tip_has;
string tip_unit;
string Tip_Key(string s)
{
	float e = strlen(s), b, c;
	tip_has = tip_val = 0;
	tip_unit = "";
	for (; e > 0; e--)
	{
		c = str2chr(s, e - 1);
		if (c >= '0' && c <= '9')
			break;
	}
	if (!e)
		return s;
	for (b = e; b > 0; b--)
	{
		c = str2chr(s, b - 1);
		if ((c < '0' || c > '9') && c != '.')
			break;
	}
	if (b > 0 && (str2chr(s, b - 1) == '-' || str2chr(s, b - 1) == '+'))
		b--;
	tip_has = TRUE;
	tip_val = stof(substring(s, b, e - b));
	if (substring(s, e, 1) == "%")
		tip_unit = "%";
	return strcat(substring(s, 0, b), "#", strreplace("grades", "grade", substring(s, e, -1)));
}

float Tip_Counts(float k)
{
	return k == TL_PLAIN || k == TL_BONUS;
}

// The lines of what is worn now, one or two items
#define OLD_MAX 60
string old_key[OLD_MAX], old_text[OLD_MAX], old_unit[OLD_MAX];
float old_val[OLD_MAX], old_kind[OLD_MAX], old_met[OLD_MAX];
float old_n, old_socks;

void Tip_Old(string desc, float second)
{
	float i, j;
	tl_n[1] = 0;
	Tip_Lines(1, desc);
	for (i = TIP_MAX; i < TIP_MAX + tl_n[1]; i++)
	{
		float k = tl_kind[i];
		if (k == TL_GEM || k == TL_NOGEM)
			old_socks++;
		if (k == TL_NOGEM || k == TL_SETON || k == TL_SETOFF || k == TL_RULE)
			continue;
		string key = Tip_Key(tl_text[i]);
		if (k == TL_PLAIN && !tip_has)
			continue;                      // "Uses nails", "Armour", "Relic"
		if (!Tip_Counts(k))
			tip_has = 0;                   // a power, a gem or a curse: there or not there
		for (j = 0; j < old_n; j++)
			if (tip_has && old_key[j] == key)
				break;
		if (j < old_n)
		{
			// Two weapons make way for one: their bonuses count together, but
			// not their damage, speed and reach.
			if (k == TL_BONUS)
				old_val[j] += tip_val;
			continue;
		}
		if (old_n >= OLD_MAX || (second && k == TL_PLAIN))
			continue;
		old_key[j] = tip_has ? key : tl_text[i];
		old_text[j] = tl_text[i];
		old_val[j] = tip_val * tip_has;
		old_unit[j] = tip_unit;
		old_kind[j] = k;
		old_met[j] = 0;
		old_n++;
	}
}

string Tip_Signed(float v, string unit)
{
	return strcat((v >= 0) ? "+" : "", ftos(v), unit);
}

// Writes the differences into the first box.
void Tip_Compare()
{
	float i, j, n = tl_n[0], socks = 0, any = FALSE;
	for (i = 0; i < n; i++)
	{
		float k = tl_kind[i];
		if (k == TL_GEM || k == TL_NOGEM)
		{
			socks++;
			if (socks > old_socks)
			{
				tl_diff[i] = " (+1)";
				tl_better[i] = 1;
			}
		}
		if (k == TL_SETON || k == TL_SETOFF || k == TL_RULE || k == TL_NOGEM)
			continue;
		string key = Tip_Key(tl_text[i]);
		if (!Tip_Counts(k) || !tip_has)
		{
			for (j = 0; j < old_n; j++)
				if (!old_met[j] && old_key[j] == tl_text[i])
				{
					old_met[j] = 1;
					break;
				}
			continue;
		}
		float was = 0;
		for (j = 0; j < old_n; j++)
			if (old_key[j] == key)
			{
				was = old_val[j];
				old_met[j] = 1;
			}
		if (tip_val != was)
		{
			tl_diff[i] = strcat(" (", Tip_Signed(tip_val - was, tip_unit), ")");
			tl_better[i] = (tip_val > was) ? 1 : -1;
		}
	}
	for (j = 0; j < old_n; j++)
	{
		if (old_met[j])
			continue;
		if (!any)
		{
			Tip_Add(0, "", TL_RULE);
			Tip_Add(0, "You would lose:", TL_HEAD);
			any = TRUE;
		}
		Tip_Add(0, old_text[j], (old_val[j] < 0 || old_kind[j] == TL_BAD) ? TL_GOOD : TL_BAD);
	}
	if (old_socks > socks)
	{
		if (!any)
		{
			Tip_Add(0, "", TL_RULE);
			Tip_Add(0, "You would lose:", TL_HEAD);
		}
		Tip_Add(0, strcat(ftos(old_socks - socks), (old_socks - socks > 1) ? " sockets" : " socket"), TL_BAD);
	}
}

// The answer in large letters under the name: better or worse, and by how much.
#define BAND_H 31
float Tip_Band(float box) { return (box == 0 && cmp_worth) ? BAND_H : 0; }

void Tip_Bar(vector p, string name, float v, float wide, float u)
{
	float mid = p_x + 34 * u + (wide - 62 * u) / 2, half = (wide - 62 * u) / 2, k = bound(-1, v / 40, 1);
	vector c = (v > 0) ? Worth_Color(WORTH_BETTER) : ((v < 0) ? Worth_Color(WORTH_WORSE) : '0.7 0.7 0.7');
	Text_Draw(p, name, [5.4 * u, 5.4 * u, 0], '0.9 0.86 0.78', 1, 0);
	drawfill([mid - half, p_y + 1.4 * u, 0], [half * 2, 3.4 * u, 0], '0.2 0.18 0.16', 1, 0);
	if (v)
		drawfill([(k > 0) ? mid : mid + k * half, p_y + 1.4 * u, 0], [fabs(k) * half, 3.4 * u, 0], c, 1, 0);
	drawfill([mid - 0.5 * u, p_y + 0.6 * u, 0], [u, 5 * u, 0], '0.85 0.8 0.7', 1, 0);
	Text_Draw([mid + half + 3 * u, p_y, 0], v ? Signed(v) : "same", [5.4 * u, 5.4 * u, 0], c, 1, 0);
}

void Tip_BandDraw(vector p, float wide, float u)
{
	vector c = Worth_Color(cmp_worth);
	string s = "Not for your class";
	if (cmp_worth == WORTH_BETTER) s = strcat("BETTER  ", Signed(cmp_pct));
	if (cmp_worth == WORTH_WORSE) s = strcat("WORSE  ", Signed(cmp_pct));
	if (cmp_worth == WORTH_SAME) s = "ABOUT THE SAME";
	drawfill(p, [wide, (BAND_H - 3) * u, 0], c, 0.13, 0);
	drawfill(p, [2 * u, (BAND_H - 3) * u, 0], c, 1, 0);
	drawpic(p + [5 * u, 1.5 * u, 0], Worth_Pic(cmp_worth), [9 * u, 9 * u, 0], c, 1, 0);
	Text_Draw(p + [17 * u, 2 * u, 0], s, [8 * u, 8 * u, 0], c, 1, 0);
	if (cmp_worth == WORTH_CLASS)
		return;
	Tip_Bar(p + [5 * u, 12.5 * u, 0], "Attack", cmp_att, wide - 6 * u, u);
	Tip_Bar(p + [5 * u, 20 * u, 0], "Defence", cmp_def, wide - 6 * u, u);
}

// How big a box would be, so that it can stand where it hides nothing.
vector Tip_Size(float box, string name, string foot, float u)
{
	float fs = TIP_FS * u, i, first = box * TIP_MAX;
	float tw = Text_Width(name, FALSE, [fs + u, fs + u, 0]);
	for (i = first; i < first + tl_n[box]; i++)
		tw = max(tw, Text_Width(strcat(tl_text[i], tl_range[i], tl_diff[i]), FALSE, [fs, fs, 0]));
	if (foot != "")
		tw = max(tw, Text_Width(foot, FALSE, [4.4 * u, 4.4 * u, 0]));
	return [max(tw + 10 * u, Tip_Band(box) ? 132 * u : 90 * u), (tl_n[box] + 1) * (fs + 1.6 * u) + (((foot != "") ? 16 : 7) + Tip_Band(box)) * u, 0];
}

void Tip_Draw(float box, vector pos, string name, float rarity, string foot, float w, float h, float u)
{
	float fs = TIP_FS * u, i, first = box * TIP_MAX;
	vector sz = [fs, fs, 0], tsz = Tip_Size(box, name, foot, u), tpos = pos, p, rc = Rarity_Color(rarity);
	tpos_x = bound(2 * u, tpos_x, w - tsz_x - 2 * u);
	tpos_y = bound(2 * u, tpos_y, h - tsz_y - 2 * u);
	drawfill(tpos - [u, u, 0], tsz + [2 * u, 2 * u, 0], rc * 0.6, 1, 0);
	drawfill(tpos, tsz, '0.06 0.05 0.04', 1, 0);
	drawfill(tpos, [tsz_x, fs + 6 * u, 0], rc, 0.18, 0);
	Text_Draw(tpos + [5 * u, 3 * u, 0], name, [fs + u, fs + u, 0], rc, 1, 0);
	p = tpos + [5 * u, 7 * u + fs + 1.6 * u, 0];
	if (Tip_Band(box))
	{
		Tip_BandDraw(p - [2 * u, u, 0], tsz_x - 6 * u, u);
		p_y += BAND_H * u;
	}
	for (i = first; i < first + tl_n[box]; i++)
	{
		if (tl_kind[i] == TL_RULE)
			drawfill(p + [0, 0.35 * (fs + 1.6 * u), 0], [tsz_x - 10 * u, u, 0], '0.4 0.31 0.21', 1, 0);
		else
		{
			vector q = p;
			Text_Draw(q, tl_text[i], sz, Tip_Color(tl_kind[i]), 1, 0);
			q_x += Text_Width(tl_text[i], FALSE, sz);
			if (tl_range[i] != "")
			{
				Text_Draw(q, tl_range[i], sz, '0.5 0.47 0.42', 1, 0);
				q_x += Text_Width(tl_range[i], FALSE, sz);
			}
			if (tl_diff[i] != "")
				Text_Draw(q, tl_diff[i], sz, Tip_Color((tl_better[i] > 0) ? TL_GOOD : TL_BAD), 1, 0);
		}
		p_y += fs + 1.6 * u;
	}
	if (foot != "")
		Text_Draw(tpos + [5 * u, tsz_y - 8 * u, 0], foot, [4.4 * u, 4.4 * u, 0], '0.7 0.62 0.5', 1, 0);
}

float Tip_Worn(string nm, float not)
{
	float i;
	for (i = 0; i < inv_count; i++)
		if (inv_equip[i] && i != not && inv_name[i] == nm)
			return i;
	return -1;
}

// Everything there is to say about one item, and beside it the one you wear
// now. They stand in the strip from x1 to x2, which is clear of the thing you
// are pointing at: against x2 if side is -1, against x1 if it is 1. If both
// don't fit next to each other, one goes above the other, and then the
// writing gets smaller.
void Tip_Pair(float x1, float x2, float side, float y, string name, string desc, float rarity, string foot, string cmp, float w, float h, float u)
{
	float worn = -1, worn2 = -1, i;
	string line2 = "";
	tl_n[0] = 0;
	Tip_Lines(0, desc);
	cmp = Cmp_Read(cmp);
	if (cmp != "")
	{
		// "Instead of <name>", perhaps "and <name>", and what it comes to
		tokenizebyseparator(cmp, "\n");
		string first = argv(0);
		line2 = argv(1);
		worn = Tip_Worn(substring(first, 11, -1), -1);
		if (worn >= 0 && substring(line2, 0, 4) == "and ")
			worn2 = Tip_Worn(substring(line2, 4, -1), worn);
	}
	if (worn >= 0)
	{
		old_n = old_socks = 0;
		Tip_Old(inv_desc[worn], FALSE);
		if (worn2 >= 0)
			Tip_Old(inv_desc[worn2], TRUE);
		Tip_Compare();
		tl_n[1] = 0;
		Tip_Lines(1, inv_desc[worn]);
	}
	if (cmp != "")
	{
		Tip_Add(0, "", TL_RULE);
		i = tl_n[0];
		Tip_Lines(0, cmp);
		tl_kind[i] = TL_HEAD;
		if (substring(line2, 0, 4) == "and ")
			tl_kind[i + 1] = TL_HEAD;
	}
	float gap = 4 * u, stack = FALSE;
	string wn = (worn >= 0) ? strcat("Worn: ", inv_name[worn]) : "";
	x1 += gap;
	x2 -= gap;
	vector a = '0 0 0', b = '0 0 0';
	for (i = 0; i < 12; i++)
	{
		a = Tip_Size(0, name, foot, u);
		b = (worn >= 0) ? Tip_Size(1, wn, "", u) : '0 0 0';
		stack = FALSE;
		if (worn < 0 && a_x <= x2 - x1 && a_y < h)
			break;
		if (worn >= 0 && a_x + b_x + gap <= x2 - x1 && max(a_y, b_y) < h - 4 * u)
			break;
		stack = (worn >= 0);
		if (stack && max(a_x, b_x) <= x2 - x1 && a_y + b_y + gap < h - 6 * u)
			break;
		u = u * 0.94;
	}
	vector p = [(side < 0) ? x2 - a_x : x1, y, 0], q = p;
	if (stack)
	{
		p_y = bound(2 * u, y - (a_y + b_y) / 2, h - a_y - b_y - gap - 3 * u);
		q_y = p_y + a_y + gap;
		q_x = (side < 0) ? x2 - b_x : x1;
	}
	else
	{
		p_y = bound(2 * u, y - 20 * u, h - max(a_y, b_y) - 2 * u);
		q = p + [(side < 0) ? -b_x - gap : a_x + gap, 0, 0];
	}
	Tip_Draw(0, p, name, rarity, foot, w, h, u);
	if (worn >= 0)
		Tip_Draw(1, q, wn, inv_rarity[worn], "", w, h, u);
}
