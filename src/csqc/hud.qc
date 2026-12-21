// hud.qc
// Health bar, combo pips, target rings and help text.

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

void Hud_Bar(vector pos, vector size, float frac, vector rgb)
{
	drawfill(pos - '2 2 0', size + '4 4 0', '0 0 0', 0.7);
	drawfill(pos, size, rgb * 0.25, 0.9);
	drawfill(pos, [size_x * bound(0, frac, 1), size_y, 0], rgb, 1);
}

void Hud_Text(vector pos, string s, float sz, vector rgb, float alpha)
{
	drawstring(pos, s, [sz, sz, 0], rgb, alpha, 0);
}

// ---------------------------------------------------------------------------
// Class choice: four cards along the bottom until you have picked one.
// ---------------------------------------------------------------------------
float card_hover;
vector card_pos(float i, float w, float h, float u)
{
	float cw = 112 * u, gap = 6 * u;
	float x0 = (w - (4 * cw + 3 * gap)) / 2;
	return [x0 + i * (cw + gap), h - 120 * u, 0];
}

void Class_Cards_Draw(float w, float h, float u)
{
	card_hover = 0;
	if (getstatf(STAT_QDC_CLASS) || !getstatf(STAT_QDC_INVILLAGE))
		return;
	string t = "Choose your class: click a card, press 1-4, or step onto a shrine";
	Hud_Text([(w - stringwidth(t, FALSE, [7 * u, 7 * u, 0])) / 2, h - 134 * u, 0], t, 7 * u, '1 0.85 0.6', 1);
	float i;
	for (i = 0; i < 4; i++)
	{
		vector p = card_pos(i, w, h, u);
		vector sz = [112 * u, 70 * u, 0];
		float c = i + 1;
		float over = (cursor_pos_x >= p_x && cursor_pos_x < p_x + sz_x && cursor_pos_y >= p_y && cursor_pos_y < p_y + sz_y);
		if (over)
			card_hover = c;
		drawfill(p, sz, over ? '0.2 0.15 0.1' : '0.08 0.06 0.05', 0.9, 0);
		drawfill(p, [sz_x, 2 * u, 0], Class_Color(c), 1, 0);
		Hud_Text(p + [4 * u, 6 * u, 0], strcat(ftos(c), ". ", Class_Title(c)), 8 * u, Class_Color(c), 1);
		float n = tokenizebyseparator(Class_Blurb(c), "|");
		float k;
		for (k = 0; k < n; k++)
			Hud_Text(p + [4 * u, (20 + k * 9) * u, 0], argv(k), 4.5 * u, '0.85 0.8 0.75', 1);
	}
}

float Class_CardClick()
{
	if (!card_hover)
		return FALSE;
	localcmd(strcat("cmd qdc_class ", ftos(card_hover), "\n"));
	return TRUE;
}

void Hud_Draw(float w, float h)
{
	float health = getstatf(STAT_HEALTH);
	float maxhealth = getstatf(STAT_QDC_MAXHP);
	if (maxhealth <= 0)
		maxhealth = 150;
	float u = h / 400;

	// Target rings: dim red for "under the cursor", bright for "locked on".
	float hover = getstatf(STAT_QDC_HOVER);
	float pulse = 0.6 + 0.4 * sin(time * 10);
	if (lock_ent && (float)getentity(lock_ent, GE_ACTIVE))
		Hud_Ring((vector)getentity(lock_ent, GE_ORIGIN) - '0 0 23', 26, '1 0.15 0.1', 0.9, 3);
	if (hover && hover != lock_ent && (float)getentity(hover, GE_ACTIVE))
		Hud_Ring((vector)getentity(hover, GE_ORIGIN) - '0 0 23', 24, '1 0.5 0.3', 0.5 * pulse + 0.3, 2);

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

	// Health bar
	vector hp_pos = [16 * u, h - 30 * u, 0];
	Hud_Bar(hp_pos, [180 * u, 12 * u, 0], health / maxhealth, '0.75 0.08 0.06');
	Hud_Text(hp_pos + [5 * u, 3 * u, 0], strcat(ftos(max(0, ceil(health))), " / ", ftos(maxhealth)), 7 * u, '1 1 1', 1);

	// Combo pips: the third pip lights up when the next swing is the heavy one.
	float combo = getstatf(STAT_QDC_COMBO);
	float i;
	for (i = 0; i < 3; i++)
	{
		vector pp = [(206 + i * 16) * u, h - 30 * u, 0];
		vector col = (i < combo) ? '1 0.8 0.3' : '0.25 0.2 0.15';
		if (i == 2 && combo == 2)
			col = '1 0.3 0.1' * (0.7 + 0.3 * pulse);
		drawfill(pp, [12 * u, 12 * u, 0], col, 1);
	}
	if (combo == 2)
		Hud_Text([258 * u, h - 27 * u, 0], "HEAVY READY", 7 * u, '1 0.4 0.2', pulse);

	// Gold, potions and class
	float cls = getstatf(STAT_QDC_CLASS);
	Hud_Text([16 * u, h - 44 * u, 0], strcat(Class_Title(cls), cls ? "   " : "", "Gold ", ftos(getstatf(STAT_QDC_GOLD)), "   Potions ", ftos(getstatf(STAT_QDC_POTIONS))), 6 * u, cls ? Class_Color(cls) : '1 0.85 0.5', 1);

	// Kills and enemies, top right
	string ks = strcat("Kills: ", ftos(getstatf(STAT_QDC_KILLS)));
	string es = strcat("Enemies: ", ftos(getstatf(STAT_QDC_ALIVE)));
	if (!getstatf(STAT_QDC_INVILLAGE) && !inv_open)
	{
		Hud_Text([w - stringwidth(ks, FALSE, [10 * u, 10 * u, 0]) - 14 * u, 12 * u, 0], ks, 10 * u, '1 0.85 0.6', 1);
		Hud_Text([w - stringwidth(es, FALSE, [7 * u, 7 * u, 0]) - 14 * u, 26 * u, 0], es, 7 * u, '0.8 0.7 0.6', 1);
	}

	if (autocvar_qdc_help)
	{
		vector hp = [12 * u, 12 * u, 0];
		float fs = 6 * u;
		Hud_Text(hp, "QDC phase 1 prototype", 8 * u, '1 0.8 0.5', 1);
		Hud_Text(hp + [0, 13 * u, 0], "Left click: move / attack (hold to repeat)", fs, '0.9 0.9 0.9', 0.85);
		Hud_Text(hp + [0, 22 * u, 0], "Shift+click: swing in place   Space: jump", fs, '0.9 0.9 0.9', 0.85);
		Hud_Text(hp + [0, 31 * u, 0], "Every 3rd swing is a HEAVY chop", fs, '0.9 0.9 0.9', 0.85);
		Hud_Text(hp + [0, 40 * u, 0], "I: inventory   1/Q: potion   Click labels to grab loot", fs, '0.9 0.9 0.9', 0.85);
		Hud_Text(hp + [0, 49 * u, 0], "F1: spawn a pack   F3: spawn one   R: restart   F2: hide help", fs, '0.9 0.9 0.9', 0.85);
	}

	Class_Cards_Draw(w, h, u);
	Inv_Draw(w, h, u);

	if (health <= 0)
		Hud_Text([w / 2 - stringwidth("YOU DIED", FALSE, [20 * u, 20 * u, 0]) / 2, h / 2 - 50 * u, 0], "YOU DIED", 20 * u, '0.9 0.1 0.1', 1);
}
