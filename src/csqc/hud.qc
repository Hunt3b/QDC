// hud.qc
// The status bar, boss bar, target rings and help text.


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
	Text_Draw(pos, s, [sz, sz, 0], rgb, alpha, 0);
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
		if (line != "" && Text_Width(try, FALSE, [sz, sz, 0]) > maxw)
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

#define CARD_SAVED 9
void Class_Cards_Draw(float w, float h, float u)
{
	card_hover = 0;
	if (saved_game && !getstatf(STAT_QDC_LEVEL) && !inv_open && !set_open && !sk_open && !sheet_open)
	{
		if (getstatf(STAT_QDC_CLASS))
		{
			string back = "Press B to go back to your saved game instead";
			Inv_Text([(w - Text_Width(back, FALSE, [6 * u, 6 * u, 0])) / 2, h - 66 * u, 0], back, 6 * u, '0.72 0.66 0.56');
			return;
		}
		tokenizebyseparator(saved_game, "|");
		vector sp = [w / 2 - 128 * u, h - (CARD_H + 76) * u, 0], ss = [256 * u, 42 * u, 0];
		float on = Inv_CursorIn(sp, ss);
		if (on)
			card_hover = CARD_SAVED;
		drawfill(sp, ss, on ? '0.2 0.09 0.05' : '0.08 0.045 0.035', 0.94, 0);
		drawfill(sp, [ss_x, u, 0], '0.8 0.5 0.25', 1, 0);
		drawfill(sp + [0, ss_y - u, 0], [ss_x, u, 0], '0.8 0.5 0.25', 1, 0);
		drawfill(sp, [u, ss_y, 0], '0.8 0.5 0.25', 1, 0);
		drawfill(sp + [ss_x - u, 0, 0], [u, ss_y, 0], '0.8 0.5 0.25', 1, 0);
		Inv_Text(sp + [9 * u, 6 * u, 0], "CONTINUE YOUR GAME", 9 * u, on ? '1 0.85 0.55' : '1 0.72 0.4');
		Inv_Text(sp + [ss_x - 9 * u - Text_Width("click, or press B", FALSE, [5.4 * u, 5.4 * u, 0]), 30 * u, 0], "click, or press B", 5.4 * u, '0.62 0.53 0.4');
		Inv_Text(sp + [9 * u, 19 * u, 0], argv(0), 6.6 * u, '0.86 0.79 0.67');
		Inv_Text(sp + [9 * u, 29.5 * u, 0], argv(1), 6.2 * u, '0.66 0.59 0.49');
		Inv_Text(sp + [ss_x - 9 * u - Text_Width(argv(2), FALSE, [6 * u, 6 * u, 0]), 19 * u, 0], argv(2), 6 * u, '0.66 0.59 0.49');
	}
	if (getstatf(STAT_QDC_CLASS) || inv_open || set_open || sk_open)
		return;
	string t = saved_game ? "Or begin a new one: click a card, press 1-4, or step onto a shrine" : "Choose your class: click a card, press 1-4, or step onto a shrine";
	Inv_Text([(w - Text_Width(t, FALSE, [8 * u, 8 * u, 0])) / 2, h - (CARD_H + 26) * u, 0], t, 8 * u, '0.87 0.76 0.57');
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
			y += Hud_Wrap(p + [36 * u, y * u, 0], argv(k), 5 * u, (CARD_W - 42) * u, '0.8 0.73 0.62') / u + 2;
	}
}

float Class_CardClick()
{
	if (!card_hover)
		return FALSE;
	if (card_hover == CARD_SAVED)
	{
		cvar_set("qdc_newgame", "0");
		localcmd("cmd qdc_continue\n");
		saved_game = __NULL__;
		return TRUE;
	}
	localcmd(strcat("cmd qdc_class ", ftos(card_hover), "\n"));
	return TRUE;
}

string Level_Title(float n)
{
	string dv = serverkey("qdc_hole");          // a hole with a name of its own (src/ssqc/delve.qc)
	if (dv != "" && Place_Random(n)) return dv;
	if (n == 1) return "Outpost 9";
	if (n == 2) return "The Sunken Dungeon";
	if (n == 3) return "The Flesh Temple";
	if (n == PLACE_BARROW) return "The Bell Barrow";
	if (n == PLACE_CHAPEL) return "The Drowned Chapel";
	if (n == PLACE_PITS) return "The Charcoal Pits";
	if (n == PLACE_WOODS) return "The Tithewood";
	if (n == PLACE_MARROW) return "Marrowby";
	if (n == PLACE_FAR) return "The Ebb";
	if (n == PLACE_FELL) return "The Weathering";
	if (n == PLACE_POST) return "Listening Post 4";
	if (n == PLACE_MEWS) return "The Mews";
	if (n == PLACE_RIME) return "The Hoarfell";
	if (n == PLACE_COLD) return "The Long Cold";
	if (n == PLACE_LARDER) return "The Red Larder";
	if (n == PLACE_ASH) return "The Scorched March";
	if (n == PLACE_UNDER) return "Below Vambrace";
	if (n == PLACE_HALLS) return "Vambrace";
	if (n == PLACE_ROOST) return "The Broken Crown";
	if (n == PLACE_ASK) return "The Asking";
	if (n == PLACE_MINE) return "The Long Want";
	if (n == PLACE_PANS) return "The Pans";
	if (n == PLACE_SALT) return "The Cellarage";
	return "The Hollow Star";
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
	float s = h * (Place_Random(lv) ? 2.5 : 3.1) * (1 + 0.012 * sin(time * 1.3) + 0.008 * sin(time * 7.1)) * (1 - 0.15 * hurt);
	if (I_Wear(PT_CLUSTER))
	{
		s *= 0.66;              // all those eyes, and none of them see far
		d = max(d * 1.12, 0.9);
	}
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
	Inv_Text([(w - Text_Width(tgt_name, FALSE, [fs, fs, 0])) / 2, p_y, 0], tgt_name, fs, col);
	p_y += fs + 3 * u;
	if (getstatf(STAT_QDC_HOVEROPEN))
		bh = 0;                    // a chest, or somebody to talk to: nothing to hurt
	else
	{
		drawfill(p - [u, u, 0], [bw + 2 * u, bh + 2 * u, 0], '0.32 0.25 0.17', 0.9, 0);
		drawfill(p, [bw, bh, 0], '0.08 0.02 0.02', 0.95, 0);
		drawfill(p, [bw * hp, bh, 0], (rank == 2) ? '0.8 0.12 0.08' : '0.6 0.1 0.08', 1, 0);
		drawfill(p, [bw * hp, bh * 0.3, 0], '1 0.5 0.4', 0.35, 0);
	}
	if (tgt_title != "")
	{
		// What a nemesis wears goes on a line of its own, or it would run under the map
		float cut = strstrofs(tgt_title, ". Wears ");
		string one = (cut < 0) ? tgt_title : substring(tgt_title, 0, cut);
		Inv_Text([(w - Text_Width(one, FALSE, [6 * u, 6 * u, 0])) / 2, p_y + bh + 3 * u, 0], one, 6 * u, '0.85 0.75 0.65');
		if (cut >= 0)
		{
			one = substring(tgt_title, cut + 2, -1);
			Inv_Text([(w - Text_Width(one, FALSE, [6 * u, 6 * u, 0])) / 2, p_y + bh + 10 * u, 0], one, 6 * u, '0.85 0.75 0.65');
		}
	}
}

// ---------------------------------------------------------------------------
// The status bar. The wells are painted into the picture: BAR in
// tools/make_art.py has the same numbers, in pixels, two to a unit.
// ---------------------------------------------------------------------------
// How big the bar is, out of 1. In the settings (O).
var float autocvar_qdc_hud = 0.78;

#define SBAR_W 426
#define SBAR_H 44

// A whole number in heavy numerals, right-aligned at p.
void Hud_Num(vector p, float n, float digits, float dw, string set)
{
	string t = ftos(max(0, floor(n)));
	float i, len = strlen(t), dh = dw * 1.375;
	p_x += (digits - len) * dw;
	for (i = 0; i < len; i++)
		drawpic(p + [i * dw, 0, 0], Gfx(strcat(set, substring(t, i, 1))), [dw, dh, 0], '1 1 1', 1, 0);
}

float face_look, face_next;      // which way the face looks: 0 left, 1 ahead, 2 right
float face_health, face_ouch;

// The face on the bar is the hero's own model, seen from the front. This must
// come after everything that uses project(), because it moves the camera.
vector face_at, face_tint;
float face_size, face_hurt, face_yaw;
entity face_ent;
float face_drawn, face_drawn_c;
void Hud_Portrait()
{
	float c = getstatf(STAT_QDC_CLASS);
	if (!face_size || !c)
		return;
	if (!face_ent)
	{
		face_ent = spawn();
		face_ent.classname = "portrait";
		shaderforname("qdc_facepic", "{\nnomipmaps\n{\nmap $rt:qdc_face\nrgbgen vertex\n}\n}");
	}
	float want = (face_look - 1) * -34, f = floor(time * 5) % HA_STANDN;
	face_yaw += (want - face_yaw) * min(1, frametime * 10);
	if (face_hurt == 4)
		face_yaw = 20;
	// A new picture 14 times a second is plenty, and a second view isn't free.
	if (time > face_drawn + 0.07 || face_drawn > time || face_drawn_c != c)
	{
		face_drawn = time;
		face_drawn_c = c;
		entity e = face_ent;
		setmodel(e, Hero_Model(c, ""));
		e.frame = Hero_Local(c, Hero_Set(c, 0, 0) + f);
		e.origin = '0 0 0';
		e.angles = [0, face_yaw, (face_hurt == 4) ? 24 : ((face_hurt == 3) ? 7 : 0)];
		e.colormod = face_tint * (1.9 - face_hurt * 0.14);
		e.effects = 0;
		e.drawflags = 6;            // as bright as it takes to see him
		e.abslight = 1;

		// Into a picture of its own first: the engine won't draw a view this small
		clearscene();
		setproperty(VF_RT_DESTCOLOUR, "qdc_face", 1f, '160 160 0');
		setproperty(VF_RT_DEPTH, "qdc_face_d", 5f, '160 160 0');
		setproperty(VF_DRAWWORLD, 0);
		setproperty(VF_MIN, '0 0 0');
		setproperty(VF_SIZE, '160 160 0');
		setproperty(VF_MINDIST, 8);
		setproperty(VF_FOV, '19 19 0');
		setproperty(VF_ORIGIN, (c == 3) ? '46 0 27.5' : '46 0 26.5');
		setproperty(VF_ANGLES, '0 180 0');
		drawfill('0 0 0', '160 160 0', '0.05 0.045 0.05', 1, 0);
		addentity(e);
		renderscene();
		setproperty(VF_RT_DEPTH, "");
		setproperty(VF_RT_DESTCOLOUR, "");
	}
	drawpic(face_at, "qdc_facepic", [face_size, face_size, 0], '1 1 1', 1, 0);
	if (face_hurt)
		drawpic(face_at, Gfx(strcat("hurt", ftos(face_hurt))), [face_size, face_size, 0], '1 1 1', 0.95, 0);
	face_size = 0;
}

void Hud_Face(vector p, float sz, float health, float frac, float u)
{
	if (time > face_next || face_next > time + 10)
	{
		face_look = (random() < 0.6) ? 1 : ((random() < 0.5) ? 0 : 2);
		face_next = time + 0.6 + random() * 2;
	}
	if (health < face_health)
	{
		face_ouch = time + 0.25;
		face_look = 1;
		face_next = time + 1;
	}
	face_health = health;
	float hurt = (health <= 0) ? 4 : ((frac > 0.75) ? 0 : ((frac > 0.5) ? 1 : ((frac > 0.25) ? 2 : 3)));
	vector tint = '1 1 1';
	if (face_ouch > time && face_ouch < time + 1)
	{
		p += [crandom(), crandom(), 0] * 1.5 * u;
		tint = '1.7 0.7 0.6';
	}
	if (ranger_ok)
	{
		// The hero himself, drawn at the end of the frame (Hud_Portrait)
		face_at = p;
		face_size = sz;
		face_hurt = hurt;
		face_tint = tint;
		return;
	}
	drawsubpic(p, [sz, sz, 0], Gfx(strcat("face", ftos(getstatf(STAT_QDC_CLASS)), "_", ftos(hurt))), [face_look / 3, 0, 0], [1 / 3, 1, 0], tint, 1, 0);
}

// Life: a jaw with blood in it. What you have just lost drains away slowly,
// the surface slops about when you're hit, and it beats when there isn't much.
var float autocvar_qdc_lifenum = 0;
#define LIFE_W 65
#define LIFE_H 34
float life_was, life_slop, life_last;
void Hud_Life(vector o, float health, float frac, float u)
{
	float i, n = 11, x1 = 4, x2 = 61, top = 4, h = 26;
	if (life_last > time || time > life_last + 1)
		life_was = frac;
	if (health < face_health || frac < life_was - 0.01)
		life_slop = max(life_slop, 0.5);
	life_was = max(frac, life_was - frametime * 0.35);
	life_slop = max(0, life_slop - frametime * 0.7);
	life_last = time;
	float beat = (frac <= 0.3 && health > 0) ? pow(max(0, sin(time * (6 + 5 * (0.3 - frac)))), 4) : 0;
	drawpic(o, Gfx("lifeback"), [LIFE_W * u, LIFE_H * u, 0], '1 1 1', 1, 0);
	float full = (x2 - x1) * frac, lost = (x2 - x1) * life_was;
	// the end of it is a slope that moves, one thin row at a time
	for (i = 0; i < n; i++)
	{
		float slant = (i / (n - 1) - 0.5) * 2 + sin(time * 2.1 + i * 0.6) * (0.5 + life_slop * 3);
		float a = bound(0, full + slant, x2 - x1), b = bound(0, lost + slant, x2 - x1);
		if (frac <= 0)
			a = 0;
		if (frac >= 0.995)
			a = x2 - x1;
		vector p = o + [x1 * u, (top + i * h / n) * u, 0];
		float rh = h / n * u + 0.5;
		if (b > a)
			drawfill(p + [a * u, 0, 0], [(b - a) * u, rh, 0], '0.85 0.62 0.4', 0.55, 0);
		if (a > 0)
			drawsubpic(p, [a * u, rh, 0], Gfx("lifeblood"), [0.02 * sin(time * 0.9 + i * 0.3) + 0.02, i / n, 0], [a / (x2 - x1) * 0.94, 1 / n, 0], '1 1 1' * (1 + beat * 0.7), 1, 0);
	}
	for (i = 0; i < 4; i++)              // bubbles
	{
		float t = (time * 0.35 + i * 0.27) % 1, bx = x1 + ((i * 17 + floor(time * 0.35 + i * 0.27) * 11) % 53) + 2;
		if (bx < x1 + full - 3)
			drawfill(o + [bx * u, (top + h - 2 - t * (h - 3)) * u, 0], [1.3 * u, 1.3 * u, 0], '0.95 0.4 0.3', 0.5 * (1 - t), 0);
	}
	drawpic(o, Gfx("lifejaw"), [LIFE_W * u, LIFE_H * u, 0], (frac <= 0.3) ? [1 + beat * 0.5, 0.86, 0.8] : '1 1 1', 1, 0);
	if (autocvar_qdc_lifenum)
	{
		string s = ftos(ceil(max(0, health)));
		Inv_Text(o + [LIFE_W * u / 2 - Text_Width(s, FALSE, [9 * u, 9 * u, 0]) / 2, 12.5 * u, 0], s, 9 * u, '1 0.95 0.85');
	}
}

float key_had, key_new, key_since;
void Hud_Bar(float w, float h, float u)
{
	float health = getstatf(STAT_HEALTH), maxhealth = getstatf(STAT_QDC_MAXHP), i, n;
	if (maxhealth <= 0)
		maxhealth = 150;
	float frac = bound(0, health / maxhealth, 1);
	vector o = [(w - SBAR_W * u) / 2, h - SBAR_H * u, 0];
	vector dim = '0.62 0.53 0.4';
	drawpic(o, Gfx("sbar"), [SBAR_W * u, SBAR_H * u, 0], '1 1 1', 1, 0);
	o_y += 4 * u;                    // the top of the wells

	Hud_Face(o + [5 * u, 0, 0], 34 * u, health, frac, u);

	Hud_Life(o + [42 * u, 0, 0], health, frac, u);

	// Lives
	if (Place_Random(getstatf(STAT_QDC_LEVEL)))
	{
		drawpic(o + [113 * u, 0, 0], Gfx("heart"), [16 * u, 16 * u, 0], '1 1 1', 1, 0);
		Hud_Num(o + [115 * u, 17 * u, 0], getstatf(STAT_QDC_LIVES), 1, 12 * u, "num");
	}

	// Medkits
	n = getstatf(STAT_QDC_POTIONS);
	drawpic(o + [137 * u, 4 * u, 0], Gfx("potion"), [28 * u, 28 * u, 0], '1 1 1', n ? 1 : 0.3, 0);
	Inv_Text(o + [137 * u, 2 * u, 0], Key_Short(ACT_MEDKIT), 5 * u, '0.95 0.85 0.65');
	Hud_Num(o + [158 * u, 20 * u, 0], n, 1, 9 * u, n ? "num" : "numr");

	// The found weapon and what it eats
	float fw = getstatf(STAT_QDC_FOUND);
	if (fw)
	{
		float ammo = (fw == FOUND_SHOTGUN) ? 1 : getstatf((fw == 17) ? STAT_QDC_NAILS : STAT_QDC_ROCKETS);
		Item_Art(fw, o + [174 * u, 2 * u, 0], [50 * u, 21 * u, 0], 20 * u, ammo ? 1 : 0.35);
		if (fw == FOUND_SHOTGUN)
			drawpic(o + [208 * u, 19 * u, 0], Gfx("ic_inf"), [15 * u, 15 * u, 0], '1 0.92 0.7', 1, 0);
		else
			Hud_Num(o + [198 * u, 20 * u, 0], ammo, 3, 9 * u, ammo ? "num" : "numr");
		Inv_Text(o + [174 * u, 27 * u, 0], Key_Short(ACT_FIRE), 4.5 * u, '0.95 0.85 0.65');
	}

	Sk_Hud(o + [229 * u, 0, 0], 34 * u, 37 * u, u);

	// Level, and experience along the bottom. With points to spend, the well glows.
	float pts = getstatf(STAT_QDC_POINTS);
	string t = pts ? strcat(Key_Short(ACT_SKILLS), ":SKILLS") : "LEVEL";
	if (pts && !sk_open && !sheet_open)
		drawfill(o + [340 * u, 0, 0], [40 * u, 34 * u, 0], '0.75 0.3 0.08', 0.3 + 0.22 * sin(time * 4), 0);
	Inv_Text(o + [360 * u - Text_Width(t, FALSE, [5.4 * u, 5.4 * u, 0]) / 2, 2.5 * u, 0], t, 5.4 * u, pts ? '1 0.75 0.4' : dim);
	n = getstatf(STAT_QDC_LVL);
	Hud_Num(o + [(n > 9 ? 344 : 352) * u, 10 * u, 0], n, 1 + (n > 9), 16 * u, "num");
	drawfill(o + [5 * u, 35.7 * u, 0], [(SBAR_W - 10) * u * getstatf(STAT_QDC_XP), 1.9 * u, 0], '0.62 0.36 0.12', 1, 0);

	// Keys: bright once you have them. One that is somewhere on this level but
	// not found yet is a dark hole in the shape of the key.
	float ks = getstatf(STAT_QDC_KEYS), silver = Map_Has('S'), gold = Map_Has('G');
	for (i = 0; i < 2; i++)
	{
		if (!(i ? gold : silver) && !(ks & (i + 1)))
			continue;
		vector kp = o + [((silver && gold) || ks == 3 ? 382 + i * 19 : 391.5) * u, 3 * u, 0], ksz = [20 * u, 20 * u, 0];
		float have = ks & (i + 1);
		string kn = have ? "FOUND" : "MISSING";
		drawpic(kp, Gfx(i ? "key_g" : "key_s"), ksz, have ? '1.15 1.15 1.15' : (i ? '0.3 0.2 0.04' : '0.2 0.22 0.27'), 1, 0);
		Inv_Text(kp + [10 * u - Text_Width(kn, FALSE, [3.6 * u, 3.6 * u, 0]) / 2, 22 * u, 0], kn, 3.6 * u, have ? '0.6 0.85 0.45' : '0.75 0.35 0.25');
		if (i ? key_new & 2 : key_new & 1)       // just picked up
			drawfill(kp - [0, 3 * u, 0], [19 * u, 34 * u, 0], '1 0.9 0.6', bound(0, 0.6 - (time - key_since) * 0.4, 0.6), 0);
	}
	if (ks != key_had)
	{
		key_new = ks - (ks & key_had);
		key_had = ks;
		key_since = time;
	}

	// Combo pips: the third lights up when the next attack is the heavy one.
	float combo = getstatf(STAT_QDC_COMBO);
	for (i = 0; i < 3; i++)
	{
		vector pp = o + [(6 + i * 13) * u, -14 * u, 0];
		vector col = (i < combo) ? '0.8 0.5 0.2' : '0.16 0.14 0.11';
		if (i == 2 && combo == 2)
			col = '0.9 0.2 0.08' * (0.76 + 0.24 * sin(time * 10));
		drawfill(pp - [u, u, 0], [12 * u, 7 * u, 0], '0 0 0', 0.8, 0);
		drawfill(pp, [10 * u, 5 * u, 0], col, 1, 0);
	}
	if (combo == 2)
		Inv_Text(o + [48 * u, -16.5 * u, 0], "HEAVY READY", 6 * u, '1 0.45 0.2');
	Stamina_Draw(o, u);
	Buffs_Hud(o + [118 * u, -30 * u, 0], u);
	Grafts_Hud(o, 421 * u, u);
}

void Hud_Draw(float w, float h)
{
	float health = getstatf(STAT_HEALTH);
	float maxhealth = getstatf(STAT_QDC_MAXHP);
	if (maxhealth <= 0)
		maxhealth = 150;
	float u = h / 400;
	Text_Frame(h);

	Hud_Darkness(w, h);
	Eyes_Draw(w, h, u);

	// Target rings: dim red for "under the cursor", bright for "locked on".
	float hover = getstatf(STAT_QDC_HOVER);
	float pulse = 0.6 + 0.4 * sin(time * 10);
	if (lock_ent && (float)getentity(lock_ent, GE_ACTIVE))
		Hud_Ring((vector)getentity(lock_ent, GE_ORIGIN) - '0 0 23', 26 + getstatf(STAT_QDC_LOCKRAD), '1 0.15 0.1', 0.9, 3);
	if (hover && hover != lock_ent && (float)getentity(hover, GE_ACTIVE))
		Hud_Ring((vector)getentity(hover, GE_ORIGIN) - '0 0 23', 24, (getstatf(STAT_QDC_HOVEROPEN) == 2) ? '1 0.85 0.5' : '1 0.5 0.3', 0.5 * pulse + 0.3, 2);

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
	Quest_Marks_Draw(w, h, u);
	Carcass_Hud(w, h, u);
	Signs_Hud(w, h, u);
	Down_Hud(w, h, u);

	// Everything below is laid out in units of u so it scales with the window.
	float i;
	if (getstatf(STAT_QDC_CLASS))
		Hud_Bar(w, h, u * autocvar_qdc_hud);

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
		Inv_Text([(w - Text_Width(bn, FALSE, [9 * u, 9 * u, 0])) / 2, 48 * u, 0], bn, 9 * u, '1 0.65 0.35');
	}

	Mad_Draw(w, h, u);
	Place_Check();
	if (!inv_open && !set_open)
		Say_Draw(w, h, u);

	Hud_Target(w, u, (bh > 0) ? 64 * u : 24 * u);

	// Minimap, then the level's name and what's left beneath the top edge
	Map_Update();
	if (!I_Wear(PT_HUNTER))         // Hunter's Eyes can't make sense of it
		Map_Draw(w, h, u);
	float lv = getstatf(STAT_QDC_LEVEL);
	if (lv && !set_open)
	{
		vector ti = [12 * u, 10 * u, 0];
		Inv_Text(ti, strcat((lv <= 4) ? strcat("Level ", ftos(lv), ": ") : "", Level_Title(lv), getstatf(STAT_QDC_RUN) ? strcat("  (run ", ftos(getstatf(STAT_QDC_RUN) + 1), ")") : "", Rule_Tier() ? strcat("   ", Tier_Name(Rule_Tier())) : ""), 9 * u, Rule_Tier() ? '1 0.55 0.35' : '0.85 0.68 0.46');
		drawpic(ti + [0, 11 * u, 0], Gfx("skull"), [12 * u, 12 * u, 0], '1 1 1', 0.9, 0);
		Inv_Text(ti + [14 * u, 14 * u, 0], (lv == PLACE_MARROW) ? "None, they say" : strcat(ftos(getstatf(STAT_QDC_ALIVE)), " left", Place_Random(lv) ? strcat("    Secrets ", ftos(getstatf(STAT_QDC_SECRETS)), "/", ftos(getstatf(STAT_QDC_SECRETMAX))) : ""), 6.5 * u, '0.74 0.65 0.52');
	}

	// What still has to be found before every door here opens
	float held = getstatf(STAT_QDC_KEYS), row = 0;
	if (lv && !set_open && (Map_Has('S') || Map_Has('G')))
	{
		vector kt = [26 * u, 36 * u, 0];
		string kw;
		if (Map_Has('S'))
		{
			kw = (held & 1) ? "Silver key: found" : "Silver key: missing";
			Inv_Text(kt, kw, 6 * u, (held & 1) ? '0.62 0.78 0.5' : '0.72 0.75 0.82');
			kt_x += Text_Width(kw, FALSE, [6 * u, 6 * u, 0]) + 14 * u;
		}
		if (Map_Has('G'))
		{
			kw = (held & 2) ? "Gold key: found" : "Gold key: missing";
			Inv_Text(kt, kw, 6 * u, (held & 2) ? '0.62 0.78 0.5' : '0.95 0.75 0.3');
		}
		row = 10;
	}

	float below = Team_Draw(w, h, u, (lv ? 42 + row : 12) * u) + row * u;
	below += Quests_Draw(u, (lv ? 42 : 12) * u + below);
	Feed_Draw(h, u);
	if (autocvar_qdc_help && !inv_open && !set_open && !shop_open)
	{
		vector hp = [12 * u, (lv ? 42 * u : 150 * u) + below, 0];     // clear of the class statues in the village
		float fs = 6 * u;
		if (!lv)
			Inv_Text(hp - [0, 2 * u, 0], "QUAKE DUNGEON CRAWLER", 9 * u, '0.85 0.68 0.46');
		string help = cam_first ? "$up$ $left$ $down$ $right$: move    Mouse: look|Left click: attack / pick up|" : "Left click: move / attack / pick up|$stand$ + click: attack in place|";
		help = strcat(help, "$fire$: fire your gun    Wheel: zoom|$sprint$: sprint    $jump$: jump|$carve$ (hold): cut a part off a named body|$names$: show item names    $ask$: talk|", (getstatf(STAT_QDC_CLASS) == 3) ? "$ability1$ $ability2$ $ability3$ $ability4$" : "$ability1$ $ability2$ $ability3$", ": abilities    $skills$: skills|$inventory$: inventory    $character$: character|$medkit$: medkit    $bigmap$: big map|$settings$: settings and keys    $help$: hide this");
		help = Key_Words(help);
		float n = tokenizebyseparator(help, "|");
		for (i = 0; i < n; i++)
			Inv_Text(hp + [0, (11 + i * 9) * u, 0], argv(i), fs, '0.72 0.66 0.56');
	}

	Hud_Portrait();
	Class_Cards_Draw(w, h, u);
	Sk_Draw(w, h, u);
	Talk_Draw(w, h, u);
	Ask_Draw(w, h, u);
	Note_Draw(w, h, u);
	Shop_Draw(w, h, u);
	// Above the bar, or above whatever else is down there, but under what is said about an item
	Notices_Draw(w, talk_open ? talk_top - 4 * u : (getstatf(STAT_QDC_CLASS) ? h - 74 * u : h - (saved_game ? 176 : 118) * u), u);
	Inv_Draw(w, h, u);
	Body_Draw(u);
	Shop_Tip(w, h, u);
	Body_Tip(w, h, u);
	Set_Draw(w, h, u);
	Sheet_Draw(w, h, u);

	if (health > 0 && getstatf(STAT_QDC_CLASS) && !getstatf(STAT_QDC_MOVESPEED))
		Text_Title([w / 2 - Title_Width("STUNNED", 13 * u) / 2, h / 2 - 74 * u, 0], "STUNNED", 13 * u, '1 0.85 0.3', 0.75 + 0.25 * sin(time * 14));
	if (health <= 0 && Down_Find(player_localentnum) >= 0)
		Text_Title([w / 2 - Title_Width("YOU ARE DOWN", 18 * u) / 2, h / 2 - 96 * u, 0], "YOU ARE DOWN", 18 * u, '1 0.5 0.2', 1);
	else if (health <= 0)
		Text_Title([w / 2 - Title_Width("YOU DIED", 20 * u) / 2, h / 2 - 96 * u, 0], "YOU DIED", 20 * u, '0.9 0.1 0.1', 1);
}
