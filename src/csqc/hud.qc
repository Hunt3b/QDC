// hud.qc
// Health orb, weapon and potion slots, lives, keys, boss bar, target rings and
// help text.

var float autocvar_qdc_help = 1;   // show the controls in the corner (set to 0 to hide)

// Draw a flat ring on the floor around a world point. It is drawn on top of
// the scene so it can't be hidden behind walls.
void Hud_Ring(vector center, float radius, vector rgb, float alpha, float thick)
{
	float i;
	float segs = 24;
	vector prev = project(center + [radius, 0, 0]);
	for (i = 1; i <= segs; i++)
	{
		float a = (i / segs) * 360;
		vector p = project(center + [cos(a * (M_PI / 180)) * radius, sin(a * (M_PI / 180)) * radius, 0]);
		if (prev_z > 0 && p_z > 0)
			drawline(thick, [prev_x, prev_y, 0], [p_x, p_y, 0], rgb, alpha);
		prev = p;
	}
}

void Hud_Text(vector pos, string s, float sz, vector rgb, float alpha)
{
	drawstring(pos, s, [sz, sz, 0], rgb, alpha, 0);
}

// Draw text broken into lines no wider than maxw. Returns the height used.
float Hud_Wrap(vector pos, string s, float sz, float maxw, vector rgb)
{
	string line = "";
	float used = 0, i = 0, len = strlen(s), start = 0;
	for (i = 0; i <= len; i++)
	{
		if (i < len && substring(s, i, 1) != " ")
			continue;
		string word = substring(s, start, i - start);
		start = i + 1;
		string try = (line == "") ? word : strcat(line, " ", word);
		if (line != "" && stringwidth(try, FALSE, [sz, sz, 0]) > maxw)
		{
			Inv_Text(pos + [0, used, 0], line, sz, rgb);
			used += sz * 1.25;
			line = word;
		}
		else
			line = try;
	}
	Inv_Text(pos + [0, used, 0], line, sz, rgb);
	return used + sz * 1.25;
}

// ---------------------------------------------------------------------------
// Class choice: four cards along the bottom until you have picked one.
// ---------------------------------------------------------------------------
float card_hover;
#define CARD_W 126
#define CARD_H 88
vector card_pos(float i, float w, float h, float u)
{
	float cdw = CARD_W * u, gap = 8 * u;
	float x0 = (w - (4 * cdw + 3 * gap)) / 2;
	return [x0 + i * (cdw + gap), h - (CARD_H + 12) * u, 0];
}

void Class_Cards_Draw(float w, float h, float u)
{
	card_hover = 0;
	if (getstatf(STAT_QDC_CLASS) || inv_open || set_open || sk_open)
		return;
	string t = "Choose your class: click a card, press 1-4, or step onto a shrine";
	Inv_Text([(w - stringwidth(t, FALSE, [8 * u, 8 * u, 0])) / 2, h - (CARD_H + 26) * u, 0], t, 8 * u, '1 0.85 0.6');
	float i;
	for (i = 0; i < 4; i++)
	{
		vector p = card_pos(i, w, h, u);
		vector sz = [CARD_W * u, CARD_H * u, 0];
		float c = i + 1;
		float over = Inv_CursorIn(p, sz);
		if (over)
		{
			card_hover = c;
			p_y -= 4 * u;
		}
		drawpic(p, Gfx(strcat("card", ftos(c))), sz, over ? '1.4 1.3 1.2' : '1 1 1', 0.96, 0);
		// The class's starting weapon
		float wpn = (c == 1) ? 3 : ((c == 2) ? 13 : ((c == 3) ? 14 : 6));
		Item_Art(wpn, p + [6 * u, 12 * u, 0], [26 * u, (CARD_H - 20) * u, 0], 19 * u, 1);
		Inv_Text(p + [34 * u, 13 * u, 0], strcat(ftos(c), ". ", Class_Title(c)), 6.6 * u, Class_Color(c));
		float n = tokenizebyseparator(Class_Blurb(c), "|"), k, y = 27;
		for (k = 0; k < n; k++)
			y += Hud_Wrap(p + [36 * u, y * u, 0], argv(k), 5 * u, (CARD_W - 42) * u, '0.88 0.83 0.76') / u + 2;
	}
}

float Class_CardClick()
{
	if (!card_hover)
		return FALSE;
	localcmd(strcat("cmd qdc_class ", ftos(card_hover), "\n"));
	return TRUE;
}

string Level_Title(float n)
{
	if (n == 1) return "Outpost 9";
	if (n == 2) return "The Sunken Dungeon";
	if (n == 3) return "The Flesh Temple";
	return "The Molten Deep";
}

// Darkness closes in away from the hero. The picture is a soft hole in black;
// it breathes slightly, and tightens when you are badly hurt.
var float autocvar_qdc_dark = 1;
void Hud_Darkness(float w, float h)
{
	float d = autocvar_qdc_dark;
	if (d <= 0)
		return;
	float lv = getstatf(STAT_QDC_LEVEL);
	vector c = cam_first ? [w / 2, h / 2, 0] : project(player_org);
	if (cam_first)
		d *= 0.55;
	float hurt = bound(0, 1 - getstatf(STAT_HEALTH) / max(1, getstatf(STAT_QDC_MAXHP)) * 2.2, 1);
	float s = h * (lv ? 2.5 : 3.1) * (1 + 0.012 * sin(time * 1.3) + 0.008 * sin(time * 7.1)) * (1 - 0.15 * hurt);
	vector p = [c_x - s / 2, c_y - s / 2, 0];
	float a = bound(0, d * (lv ? 0.8 : 0.6), 1);
	drawpic(p, Gfx("dark"), [s, s, 0], '0 0 0', a, 0);
	// Fill whatever the picture doesn't reach.
	if (p_x > 0) drawfill('0 0 0', [p_x, h, 0], '0 0 0', a, 0);
	if (p_x + s < w) drawfill([p_x + s, 0, 0], [w - p_x - s, h, 0], '0 0 0', a, 0);
}

// Name, powers and health of whatever is under the cursor.
void Hud_Target(float w, float u, float y)
{
	float hp = getstatf(STAT_QDC_TGTHP), rank = getstatf(STAT_QDC_TGTRANK);
	if (hp <= 0)
		return;
	float bw = (rank == 2) ? 190 * u : 120 * u, bh = (rank == 2) ? 9 * u : 7 * u;
	vector p = [(w - bw) / 2, y, 0];
	vector col = (rank == 2) ? '1 0.72 0.3' : (rank ? '0.6 0.75 1' : '0.95 0.92 0.88');
	float fs = (rank == 2) ? 9 * u : 7 * u;
	Inv_Text([(w - stringwidth(tgt_name, FALSE, [fs, fs, 0])) / 2, p_y, 0], tgt_name, fs, col);
	p_y += fs + 3 * u;
	drawfill(p - [u, u, 0], [bw + 2 * u, bh + 2 * u, 0], '0.35 0.27 0.14', 0.9, 0);
	drawfill(p, [bw, bh, 0], '0.08 0.02 0.02', 0.95, 0);
	drawfill(p, [bw * hp, bh, 0], (rank == 2) ? '0.8 0.12 0.08' : '0.6 0.1 0.08', 1, 0);
	drawfill(p, [bw * hp, bh * 0.3, 0], '1 0.5 0.4', 0.35, 0);
	if (tgt_title != "")
		Inv_Text([(w - stringwidth(tgt_title, FALSE, [6 * u, 6 * u, 0])) / 2, p_y + bh + 3 * u, 0], tgt_title, 6 * u, '0.85 0.75 0.65');
}

void Hud_Draw(float w, float h)
{
	float health = getstatf(STAT_HEALTH);
	float maxhealth = getstatf(STAT_QDC_MAXHP);
	if (maxhealth <= 0)
		maxhealth = 150;
	float u = h / 400;

	Hud_Darkness(w, h);

	// Target rings: dim red for "under the cursor", bright for "locked on".
	float hover = getstatf(STAT_QDC_HOVER);
	float pulse = 0.6 + 0.4 * sin(time * 10);
	if (lock_ent && (float)getentity(lock_ent, GE_ACTIVE))
		Hud_Ring((vector)getentity(lock_ent, GE_ORIGIN) - '0 0 23', 26 + getstatf(STAT_QDC_LOCKRAD), '1 0.15 0.1', 0.9, 3);
	if (hover && hover != lock_ent && (float)getentity(hover, GE_ACTIVE))
		Hud_Ring((vector)getentity(hover, GE_ORIGIN) - '0 0 23', 24, '1 0.5 0.3', 0.5 * pulse + 0.3, 2);

	// First person: a small cross, red over something you can hit.
	if (cam_look)
	{
		vector cc = [w / 2, h / 2, 0], cl = hover ? '1 0.3 0.15' : (hover_loot ? '1 0.9 0.4' : '0.9 0.9 0.85');
		float cs = 5 * u, ct = max(1, u);
		drawfill(cc - [cs, ct / 2 + 1, 0], [cs * 2, ct + 2, 0], '0 0 0', 0.45, 0);
		drawfill(cc - [ct / 2 + 1, cs, 0], [ct + 2, cs * 2, 0], '0 0 0', 0.45, 0);
		drawfill(cc - [cs, ct / 2, 0], [cs * 2, ct, 0], cl, 0.9, 0);
		drawfill(cc - [ct / 2, cs, 0], [ct, cs * 2, 0], cl, 0.9, 0);
	}

	// Where we're walking to.
	if (has_dest && !lock_ent)
		Hud_Ring(dest + '0 0 1', 10, '0.9 0.8 0.4', 0.6, 2);

	// Full-screen flash on heavy hits, red tint when low on health.
	if (flash_alpha > 0)
		drawfill('0 0 0', [w, h, 0], '1 0.9 0.8', flash_alpha, 0);
	if (health > 0 && health < 45)
		drawfill('0 0 0', [w, h, 0], '0.6 0 0', 0.18 * (1 - health / 45) * (0.7 + 0.3 * sin(time * 6)), 0);

	// Loot labels and class names over the statues.
	Labels_Draw(u);

	// Everything below is laid out in units of u so it scales with the window.
	float cls = getstatf(STAT_QDC_CLASS);
	float i;
	if (cls)
	{
		// Health orb: the red drains downwards as you're hurt.
		float os = 74 * u, frac = bound(0, health / maxhealth, 1);
		vector op = [8 * u, h - os - 6 * u, 0];
		vector ip = op + [os * 0.125, os * 0.125, 0];
		float is = os * 0.75;
		drawpic(ip, Gfx("orb_empty"), [is, is, 0], '1 1 1', 0.85, 0);
		if (frac > 0)
			drawsubpic(ip + [0, is * (1 - frac), 0], [is, is * frac, 0], Gfx("orb_full"), [0, 1 - frac, 0], [1, frac, 0], '1 1 1', 0.95, 0);
		drawpic(op, Gfx("orb_frame"), [os, os, 0], '1 1 1', 1, 0);
		string hs = strcat(ftos(max(0, ceil(health))), "/", ftos(maxhealth));
		Inv_Text(op + [(os - stringwidth(hs, FALSE, [7 * u, 7 * u, 0])) / 2, os * 0.46, 0], hs, 7 * u, '1 1 1');

		// Potion and found weapon slots
		float ss = 30 * u;
		vector sp = [op_x + os + 6 * u, h - ss - 8 * u, 0];
		drawpic(sp, Gfx("slot"), [ss, ss, 0], '1 1 1', 0.9, 0);
		drawpic(sp + [5 * u, 4 * u, 0], Gfx("potion"), [20 * u, 20 * u, 0], '1 1 1', getstatf(STAT_QDC_POTIONS) ? 1 : 0.3, 0);
		Inv_Text(sp + [4 * u, 3 * u, 0], "Q", 5 * u, '0.8 0.75 0.65');
		Inv_Text(sp + [20 * u, 20 * u, 0], ftos(getstatf(STAT_QDC_POTIONS)), 7 * u, '1 1 1');

		float fw = getstatf(STAT_QDC_FOUND);
		sp_x += ss + 4 * u;
		drawpic(sp, Gfx("slot"), [ss * 1.5, ss, 0], '1 1 1', 0.9, 0);
		if (fw)
		{
			float ammo = getstatf((fw == 17) ? STAT_QDC_NAILS : STAT_QDC_ROCKETS);
			Item_Art(fw, sp + [4 * u, 5 * u, 0], [ss * 1.5 - 8 * u, 17 * u, 0], 20 * u, ammo ? 1 : 0.35);
			Inv_Text(sp + [ss * 1.5 - 5 * u - stringwidth(ftos(ammo), FALSE, [7 * u, 7 * u, 0]), 20 * u, 0], ftos(ammo), 7 * u, ammo ? '1 1 1' : '1 0.3 0.25');
			Inv_Text(sp + [4 * u, 3 * u, 0], "RMB", 4.5 * u, '0.8 0.75 0.65');
		}

		// Abilities, and the experience bar along the bottom
		sp_x += ss * 1.5 + 8 * u;
		Sk_Hud(sp, ss, u);
		vector xb = [op_x + os + 6 * u, h - 6.5 * u, 0];
		float xw = ss * 5.5 + 25 * u;
		drawfill(xb, [xw, 3.5 * u, 0], '0.06 0.05 0.05', 0.9, 0);
		drawfill(xb, [xw * getstatf(STAT_QDC_XP), 3.5 * u, 0], '0.8 0.6 0.25', 1, 0);
		string ls = ftos(getstatf(STAT_QDC_LVL));
		Inv_Text(op + [os * 0.5 - stringwidth(ls, FALSE, [8 * u, 8 * u, 0]) / 2, os * 0.62, 0], ls, 8 * u, '1 0.85 0.45');

		// Combo pips: the third lights up when the next attack is the heavy one.
		float combo = getstatf(STAT_QDC_COMBO);
		for (i = 0; i < 3; i++)
		{
			vector pp = [op_x + os + (7 + i * 13) * u, h - ss - 19 * u, 0];
			vector col = (i < combo) ? '1 0.8 0.3' : '0.22 0.18 0.14';
			if (i == 2 && combo == 2)
				col = '1 0.3 0.1' * (0.7 + 0.3 * pulse);
			drawfill(pp - [u, u, 0], [12 * u, 8 * u, 0], '0 0 0', 0.8, 0);
			drawfill(pp, [10 * u, 6 * u, 0], col, 1, 0);
		}
		if (combo == 2)
			Inv_Text([op_x + os + 50 * u, h - ss - 19 * u, 0], "HEAVY READY", 6.5 * u, '1 0.45 0.2');

		// Lives, keys
		vector lp = [op_x + os + 6 * u, h - ss - 38 * u, 0];
		if (getstatf(STAT_QDC_LEVEL))
		{
			for (i = 0; i < getstatf(STAT_QDC_LIVES); i++)
				drawpic(lp + [i * 15 * u, 0, 0], Gfx("heart"), [14 * u, 14 * u, 0], '1 1 1', 1, 0);
			lp_x += 15 * u * max(3, getstatf(STAT_QDC_LIVES)) + 6 * u;
		}
		float ks = getstatf(STAT_QDC_KEYS);
		if (ks & 1)
		{
			drawpic(lp, Gfx("key_s"), [16 * u, 16 * u, 0], '1 1 1', 1, 0);
			lp_x += 14 * u;
		}
		if (ks & 2)
			drawpic(lp, Gfx("key_g"), [16 * u, 16 * u, 0], '1 1 1', 1, 0);
	}

	// Boss health along the top
	float bh = getstatf(STAT_QDC_BOSSHP);
	if (bh > 0)
	{
		float bw = 300 * u, bt = 26 * u;
		vector bp = [(w - bw) / 2, 20 * u, 0];
		drawfill(bp + [bw * 0.04, bt * 0.3, 0], [bw * 0.92, bt * 0.45, 0], '0.08 0.02 0.02', 0.9, 0);
		drawfill(bp + [bw * 0.04, bt * 0.3, 0], [bw * 0.92 * bh, bt * 0.45, 0], '0.85 0.2 0.05', 1, 0);
		drawfill(bp + [bw * 0.04, bt * 0.3, 0], [bw * 0.92 * bh, bt * 0.12, 0], '1 0.6 0.25', 0.8, 0);
		drawpic(bp, Gfx("bar"), [bw, bt, 0], '1 1 1', 1, 0);
		string bn = boss_name;
		Inv_Text([(w - stringwidth(bn, FALSE, [9 * u, 9 * u, 0])) / 2, 48 * u, 0], bn, 9 * u, '1 0.65 0.35');
	}

	if (!inv_open && !set_open)
		Say_Draw(w, h, u);

	Hud_Target(w, u, (bh > 0) ? 64 * u : 24 * u);

	// Minimap, then the level's name and what's left beneath the top edge
	Map_Draw(w, h, u);
	float lv = getstatf(STAT_QDC_LEVEL);
	if (lv && !set_open)
	{
		vector ti = [12 * u, 10 * u, 0];
		Inv_Text(ti, strcat("Level ", ftos(lv), ": ", Level_Title(lv), getstatf(STAT_QDC_RUN) ? strcat("  (run ", ftos(getstatf(STAT_QDC_RUN) + 1), ")") : ""), 9 * u, '1 0.8 0.5');
		drawpic(ti + [0, 11 * u, 0], Gfx("skull"), [12 * u, 12 * u, 0], '1 1 1', 0.9, 0);
		Inv_Text(ti + [14 * u, 14 * u, 0], strcat(ftos(getstatf(STAT_QDC_ALIVE)), " left    Secrets ", ftos(getstatf(STAT_QDC_SECRETS)), "/", ftos(getstatf(STAT_QDC_SECRETMAX))), 6.5 * u, '0.85 0.78 0.68');
	}

	if (autocvar_qdc_help && !inv_open && !set_open && !shop_open)
	{
		vector hp = [12 * u, lv ? 42 * u : 150 * u, 0];     // clear of the class statues in the village
		float fs = 6 * u;
		if (!lv)
			Inv_Text(hp - [0, 2 * u, 0], "QUAKE DUNGEON CRAWLER", 9 * u, '1 0.8 0.5');
		string help = cam_first ? "W A S D: move    Mouse: look|Left click: attack / pick up|Right click: found weapon|" : "Left click: move / attack / pick up|Right click: found weapon|Ctrl+click: attack in place|";
		help = strcat(help, "Hold Shift: sprint|V: first person / overhead|Space: jump|E R F: abilities    K: skills|I: inventory    Q: potion|O: settings    M: minimap|F1: hide this");
		float n = tokenizebyseparator(help, "|");
		for (i = 0; i < n; i++)
			Inv_Text(hp + [0, (11 + i * 9) * u, 0], argv(i), fs, '0.8 0.77 0.72');
	}

	Class_Cards_Draw(w, h, u);
	Sk_Draw(w, h, u);
	Shop_Draw(w, h, u);
	Inv_Draw(w, h, u);
	Shop_Tip(w, h, u);
	Set_Draw(w, h, u);

	if (health <= 0)
		Hud_Text([w / 2 - stringwidth("YOU DIED", FALSE, [20 * u, 20 * u, 0]) / 2, h / 2 - 50 * u, 0], "YOU DIED", 20 * u, '0.9 0.1 0.1', 1);
}
