// grafts.qc
// What grafting looks like: the opened body with a part to take, the card that
// says what it would do to you, the parts on heroes and on monsters, and what
// some of them do to your sight. The rules are in ssqc/grafts.qc, the names
// and numbers in shared/grafts.qc, the models in tools/make_grafts.py.

float carve_held;               // G is down (1), or H (2)

float Hud_Wrap(vector pos, string s, float sz, float maxw, vector rgb);
void Tip_Pair(float x1, float x2, float side, float y, string name, string desc, float rarity, string foot, string cmp, float w, float h, float u);

float My_Part(float s) { return Parts_Get(getstatf(STAT_QDC_GRAFTS), s); }
float My_Grade(float s) { return floor(getstatf(STAT_QDC_GRADES) / pow(16, s)) % 16; }
float I_Wear(float k) { return My_Part(Part_Place(k)) == k; }
float My_Count()
{
	float i, n = 0;
	for (i = 0; i < PLACES; i++)
		if (My_Part(i))
			n++;
	return n;
}

void Graft_Precache()
{
	float i;
	for (i = 1; i <= PT_ALL; i++)
	{
		precache_model(Part_Model(i));
		precache_pic(Gfx(strcat("part", ftos(i))));
	}
	precache_model("progs/qdc_g_stump.mdl");
	precache_model("progs/qdc_carcass.mdl");
}

// ---------------------------------------------------------------------------
// One part, somewhere on somebody
// ---------------------------------------------------------------------------
entity gv_ent;
void Part_Add(string mdl, vector o, vector fwd, vector up, float sc, float a, float inview)
{
	entity e = gv_ent;
	if (!e)
		e = gv_ent = spawn();
	setmodel(e, mdl);
	e.origin = o;
	e.angles = vectoangles(fwd, up);
	e.scale = sc;
	e.alpha = a;
	e.colormod = '1.1 1.1 1.1';
	e.renderflags = inview ? RF_DEPTHHACK : 0;
	e.drawflags = 6;                // never quite lost in the dark
	e.abslight = 0.22;
	addentity(e);
}

// On a hero. "body" is their upper half as it was just drawn, so its bones are
// where they look to be. (Without the original ranger there are no bones, only
// what is known about the hands.)
void Graft_Hero(entity body, float pack, float bones, float sc, float a, float inview, vector hand)
{
	float k = Parts_Get(pack, PLACE_ARM), t;
	vector o, f, r = '0 0 0', u;
	makevectors(body.angles);
	vector bf = v_forward, bu = v_up, br = v_right, bo = body.origin;
	if (k && inview)
	{
		// Held up at the edge of sight, where you can't forget it.
		o = bo + bf * 3.5 - br * 10 + bu * (0.5 + sin(time * 1.7) * 0.35);
		f = normalize(bf * 0.84 + bu * 0.5 + br * 0.12);
		Part_Add(Part_Model(k), o, f, normalize(bu - f * (bu * f)), 0.62, a, TRUE);
		return;
	}
	if (k)
	{
		if (bones && (t = gettagindex(body, "forel")))
		{
			o = gettaginfo(body, t);
			f = v_up * -1;
			u = v_forward;
			Part_Add(Part_Model(k), o - f * 1.5 * sc, f, u, sc * 0.92, a, FALSE);
			if ((t = gettagindex(body, "arml")))
			{
				o = gettaginfo(body, t);
				Part_Add("progs/qdc_g_stump.mdl", o, v_up * -1, v_forward, sc, a, FALSE);
			}
		}
		else
		{
			r = bo + (bu * 17 - br * 7) * sc;
			f = normalize(hand - r);
			Part_Add(Part_Model(k), hand - f * 13 * sc, f, bu, sc * 0.92, a, FALSE);
		}
	}
	if (inview)
		return;
	if ((k = Parts_Get(pack, PLACE_EYES)))
	{
		o = bo + bu * 27 * sc;
		f = bf;
		u = bu;
		if (bones && (t = gettagindex(body, "head")))
		{
			o = gettaginfo(body, t) + v_up * 6 * sc;
			f = v_forward;
			u = v_up;
		}
		Part_Add(Part_Model(k), o, f, u, sc, a, FALSE);
	}
	o = bo + bu * 4 * sc;
	f = bf;
	u = bu;
	if (bones && (t = gettagindex(body, "chest")))
	{
		o = gettaginfo(body, t);
		f = v_forward;
		u = v_up;
	}
	if ((k = Parts_Get(pack, PLACE_HEART)))
	{
		Part_Add(Part_Model(k), o + (f * 6 + u * 9) * sc, f, u, sc, a, FALSE);
		if (k == PT_FURNACE)
			dynamiclight_add(o + f * 14 * sc, 110 + 14 * sin(time * 11), '1.1 0.4 0.08');
		if (k == PT_STORM)
			dynamiclight_add(o + f * 14 * sc, 95 + ((random() < 0.12) ? 70 : 0), '0.35 0.6 1.2');
	}
	if ((k = Parts_Get(pack, PLACE_BACK)))
		Part_Add(Part_Model(k), o + (u * 12 - f * 5) * sc, f, u, (k == PT_SHELL) ? sc * 0.8 : sc, a, FALSE);
}

// ---------------------------------------------------------------------------
// On a monster: where its head, chest, back and left elbow are
// ---------------------------------------------------------------------------
.float w_ent, w_pack, w_mon, w_base, w_look;

vector Mon_Anchor(float mon, float s)
{
	vector e = '0 0 0', c = e, b = e, a = e;       // eyes, chest, back, arm
	switch (mon)
	{
	case 1: e = '3 2 19'; c = '6 0 6'; b = '-6 0 8'; a = '2 11 4'; break;            // knight
	case 2: e = '4 -1 20'; c = '6 0 6'; b = '-7 0 8'; a = '4 10 4'; break;           // grunt
	case 3: e = '3 0 30'; c = '6 0 14'; b = '-7 0 16'; a = '4 12 10'; break;         // enforcer
	case 4: e = '24 0 2'; c = '16 0 -6'; b = '-4 0 6'; a = '14 7 -10'; break;        // dog
	case 5: e = '-2 0 21'; c = '4 0 6'; b = '-5 0 8'; a = '0 9 4'; break;            // zombie
	case 6: e = '10 3 28'; c = '10 0 10'; b = '-8 0 14'; a = '4 16 8'; break;        // ogre
	case 7: e = '6 0 24'; c = '8 0 8'; b = '-6 0 12'; a = '2 14 8'; break;           // scrag
	case 8: e = '9 0 8'; c = '14 0 -4'; b = '-10 0 8'; a = '6 16 -2'; break;         // fiend
	case 9: e = '10 0 10'; c = '14 0 0'; b = '-8 0 8'; a = '4 14 0'; break;          // spawn
	case 10: e = '0 0 40'; c = '6 0 20'; b = '-6 0 24'; a = '2 14 18'; break;        // vore
	case 11: e = '11 -3 54'; c = '16 0 24'; b = '-8 0 34'; a = '10 28 14'; break;    // shambler
	case 12: e = '6 0 30'; c = '8 0 12'; b = '-6 0 14'; a = '2 14 8'; break;         // hell knight
	case 13: e = '10 -2 36'; c = '8 0 14'; b = '-2 0 18'; a = '4 11 8'; break;       // husk
	case 14: e = '16 0 10'; c = '20 0 -4'; b = '-4 0 10'; a = '14 20 -6'; break;     // crab
	case 15: e = '2 4 62'; c = '12 0 24'; b = '-8 0 36'; a = '6 24 20'; break;       // treant
	case 16: e = '8 0 22'; c = '12 0 2'; b = '-10 0 10'; a = '4 14 0'; break;        // floater
	case 18: e = '20 0 6'; c = '14 0 -4'; b = '-4 0 8'; a = '12 8 -8'; break;        // fleeced one
	case 19: e = '4 0 30'; c = '8 0 10'; b = '-7 0 14'; a = '4 12 6'; break;         // unburied
	case 20: e = '10 0 52'; c = '14 0 22'; b = '-8 0 32'; a = '8 24 16'; break;      // woodwose
	case 25: e = '18 0 25'; c = '12 0 9'; b = '0 0 16'; a = '0 12 8'; break;         // hooded one
	case 24: e = '9 -2 28'; c = '9 0 12'; b = '-8 0 14'; a = '4 13 8'; break;        // carver
	default: e = '3 -1 30'; c = '8 0 12'; b = '-7 0 14'; a = '4 12 8'; break;        // marine
	}
	return (s == PLACE_EYES) ? e : ((s == PLACE_HEART) ? c : ((s == PLACE_BACK) ? b : a));
}

float Mon_PartScale(float mon)
{
	if (mon == 11 || mon == 15 || mon == 20) return 1.7;
	if (mon == 6 || mon == 8 || mon == 9 || mon == 10) return 1.3;
	if (mon == 4 || mon == 14) return 0.95;
	return 1.12;
}

float Worn_Predraw()
{
	if (!(float)getentity(self.w_ent, GE_ACTIVE) || !(float)getentity(self.w_ent, GE_MODELINDEX))
		return PREDRAW_NEXT;
	vector o = (vector)getentity(self.w_ent, GE_ORIGIN), an = (vector)getentity(self.w_ent, GE_ANGLES), at, f;
	float sc = (float)getentity(self.w_ent, GE_SCALE), s, k, big;
	if (!sc)
		sc = 1;
	big = sc * Mon_PartScale(self.w_mon);
	makevectors([0, an_y, 0]);
	vector fw = v_forward, rt = v_right;
	float sway = sin(time * 3 + self.w_ent) * 0.12;
	for (s = 0; s < PLACES; s++)
	{
		k = Parts_Get(self.w_pack, s);
		if (!k)
			continue;
		at = Mon_Anchor(self.w_mon, s) * sc;
		f = (s == PLACE_ARM) ? normalize(fw - '0 0 0.45' - rt * 0.12 + [0, 0, sway]) : fw;
		at = o + fw * at_x - rt * at_y + [0, 0, at_z];
		Part_Add(Part_Model(k), at, f, normalize(crossproduct(rt, f)), big, 1, FALSE);
		if (k == PT_FURNACE)
			dynamiclight_add(at + fw * 16, 120 + 14 * sin(time * 11), '1.1 0.4 0.08');
	}
	if (self.w_base && Weapon_Model(self.w_base) != "")
	{
		// The weapon it took from you, in its other hand
		at = Mon_Anchor(self.w_mon, PLACE_ARM) * sc;
		f = normalize(fw * 0.5 - rt * 0.1 + [0, 0, 1 + sway]);
		at = o + fw * (at_x + 12 * sc) + rt * at_y + [0, 0, at_z - 4 * sc];
		Part_Add(Weapon_Model(self.w_base), at, f, normalize(crossproduct(rt, f)), big * 1.25, 1, FALSE);
		dynamiclight_add(at + f * 24, 90, Weapon_Glow(self.w_look) * 0.8);
	}
	return PREDRAW_NEXT;
}

void Worn_Update(float isnew)
{
	self.w_ent = readshort();
	self.w_pack = readshort();
	self.w_mon = readbyte();
	self.w_base = readbyte();
	self.w_look = readbyte();
	if (isnew)
	{
		self.classname = "worn";
		self.drawmask = MASK_QDC;
		self.predraw = Worn_Predraw;
	}
}

// ---------------------------------------------------------------------------
// The body on the floor
// ---------------------------------------------------------------------------
.float ca_part, ca_grade;

float Carcass_Predraw()
{
	if (Map_Hidden(self.origin))
		return PREDRAW_NEXT;
	float beat = pow(max(0, sin(time * 5.5)), 6), a = time * 40;
	vector f = [cos(a * M_PI / 180), sin(a * M_PI / 180), 0.25];
	Part_Add(Part_Model(self.ca_part), self.origin + [0, 0, 27 + sin(time * 1.6) * 2] - f * ((Part_Place(self.ca_part) == PLACE_ARM) ? 13 : 0),
		normalize(f), '0 0 1', 1 + beat * 0.06, 1, FALSE);
	dynamiclight_add(self.origin + '0 0 34', 130 + 50 * beat, '0.55 0.1 0.05');
	return PREDRAW_AUTOADD;
}

void Carcass_Update(float isnew)
{
	self.origin_x = readcoord();
	self.origin_y = readcoord();
	self.origin_z = readcoord();
	self.ca_part = readbyte();
	self.ca_grade = readbyte();
	self.label = readstring();
	if (isnew)
	{
		self.classname = "carcass";
		self.drawmask = MASK_QDC;
		self.predraw = Carcass_Predraw;
		setmodel(self, "progs/qdc_carcass.mdl");
		self.angles = [0, random() * 360, 0];
		self.scale = 1.1;
		self.drawflags = 6;
		self.abslight = 0.12;
	}
	setorigin(self, self.origin);
}

// The one we're standing at (the server uses the same reach)
entity Carcass_Mine(float reach)
{
	entity e, best = world;
	for (e = find(world, classname, "carcass"); e; e = find(e, classname, "carcass"))
	{
		vector d = e.origin - player_org;
		if (fabs(d_z) > 90)
			continue;
		d_z = 0;
		if (vlen(d) < reach)
		{
			reach = vlen(d);
			best = e;
		}
	}
	return best;
}

string Part_Title(float k, float g, string whose) { return strcat(whose, "'s ", Part_Name(k), " ", Grade_Name(g)); }

void Carcass_Card(entity e, float w, float h, float u)
{
	float k = e.ca_part, g = e.ca_grade, s = Part_Place(k), wide = 176 * u, y = 0, old = My_Part(s), i;
	vector p, sz;
	string gift = Part_Text(k, g), price = Part_Price(k);
	string more = strcat("Costs ", ftos(GRAFT_COST), "% of your health");
	// Measure by writing it off the screen first
	vector off = '-9999 -9999 0';
	float tx = 46 * u, tw = wide - 52 * u;
	y = 6 * u + Hud_Wrap(off, Part_Title(k, g, e.label), 7.4 * u, tw, '1 1 1') + 2 * u;
	y += Hud_Wrap(off, gift, 6.2 * u, tw, '1 1 1') + u + Hud_Wrap(off, price, 6.2 * u, tw, '1 1 1') + u + Hud_Wrap(off, more, 6.2 * u, tw, '1 1 1');
	if (old)
		y += u + Hud_Wrap(off, strcat("Replaces your ", Part_Name(old), " ", Grade_Name(My_Grade(s))), 6.2 * u, tw, '1 1 1');
	string sew = strcat("Or into your weapon: ", Flesh_Text(k, g), ". Costs ", ftos(FLESH_COST), "% of your health while you hold it");
	y += 2 * u + Hud_Wrap(off, sew, 6.2 * u, tw, '1 1 1') + 17 * u;
	sz = [wide, max(y, 64 * u), 0];
	p = [w - wide - 10 * u, 164 * u, 0];       // under the minimap, clear of messages in the middle
	drawfill(p, sz, '0.06 0.025 0.025', 0.9, 0);
	drawfill(p, [wide, u, 0], '0.5 0.13 0.1', 1, 0);
	drawfill(p + [0, sz_y - u, 0], [wide, u, 0], '0.5 0.13 0.1', 1, 0);
	drawfill(p, [u, sz_y, 0], '0.5 0.13 0.1', 1, 0);
	drawfill(p + [wide - u, 0, 0], [u, sz_y, 0], '0.5 0.13 0.1', 1, 0);
	drawpic(p + [5 * u, 7 * u, 0], Gfx(strcat("part", ftos(k))), [38 * u, 38 * u, 0], '1 1 1', 1, 0);
	Inv_Text(p + [24 * u - Text_Width(Place_Name(s), FALSE, [6 * u, 6 * u, 0]) / 2, 47 * u, 0], Place_Name(s), 6 * u, '0.62 0.53 0.4');
	vector t = p + [tx, 6 * u, 0];
	t_y += Hud_Wrap(t, Part_Title(k, g, e.label), 7.4 * u, tw, '1 0.72 0.45') + 2 * u;
	t_y += Hud_Wrap(t, gift, 6.2 * u, tw, '0.55 0.85 0.45') + u;
	t_y += Hud_Wrap(t, price, 6.2 * u, tw, '0.95 0.35 0.28') + u;
	t_y += Hud_Wrap(t, more, 6.2 * u, tw, '0.95 0.35 0.28');
	if (old)
		t_y += u + Hud_Wrap(t + [0, u, 0], strcat("Replaces your ", Part_Name(old), " ", Grade_Name(My_Grade(s))), 6.2 * u, tw, '0.8 0.73 0.62');
	Hud_Wrap(t + [0, 2 * u, 0], sew, 6.2 * u, tw, '0.62 0.72 0.95');
	float c = getstatf(STAT_QDC_CARVE);
	string hint = c ? ((c < 0.5) ? "Cutting it out" : "Sewing it on") : strcat("Hold ", Key_For(ACT_CARVE), ": you   Hold ", Key_For(ACT_SEW), ": weapon");
	vector b = p + [5 * u, sz_y - 13 * u, 0];
	drawfill(b, [wide - 10 * u, 9 * u, 0], '0.2 0.05 0.04', 1, 0);
	drawfill(b, [(wide - 10 * u) * c, 9 * u, 0], '0.75 0.1 0.06', 1, 0);
	i = Text_Width(hint, FALSE, [6.4 * u, 6.4 * u, 0]);
	Inv_Text(b + [(wide - 10 * u - i) / 2, 1.4 * u, 0], hint, 6.4 * u, '1 0.88 0.75');
}

void Carcass_Hud(float w, float h, float u)
{
	entity e, mine = (getstatf(STAT_HEALTH) > 0 && getstatf(STAT_QDC_CLASS) && !shop_open && !inv_open) ? Carcass_Mine(CARVE_REACH) : world;
	for (e = find(world, classname, "carcass"); e; e = find(e, classname, "carcass"))
	{
		if (e == mine || Map_Hidden(e.origin) || vlen(e.origin - player_org) > 700)
			continue;
		if (cam_first)
		{
			traceline(cam_origin, e.origin + '0 0 20', MOVE_NOMONSTERS, world);
			if (trace_fraction < 1)
				continue;
		}
		vector p = project(e.origin + '0 0 46');
		if (p_z <= 0)
			continue;
		string t = Part_Title(e.ca_part, e.ca_grade, e.label);
		Text_Draw([p_x - Text_Width(t, FALSE, [6 * u, 6 * u, 0]) / 2, p_y - 6 * u, 0], t, [6 * u, 6 * u, 0], '1 0.4 0.3', 0.9, 0);
	}
	if (mine)
		Carcass_Card(mine, w, h, u);
}

// ---------------------------------------------------------------------------
// Eyes that aren't yours
// ---------------------------------------------------------------------------
#define SENSE_MAX 24
vector sense_at[SENSE_MAX];
float sense_kind[SENSE_MAX], sense_n, sense_time;

void Sense_Read()
{
	float k;
	sense_n = 0;
	sense_time = time;
	while ((k = readbyte()))
	{
		vector o;
		o_x = readcoord();
		o_y = readcoord();
		o_z = readcoord();
		if (sense_n < SENSE_MAX)
		{
			sense_at[sense_n] = o;
			sense_kind[sense_n] = k;
			sense_n++;
		}
	}
}

float blind_now;
void Eyes_Draw(float w, float h, float u)
{
	float i, fade = bound(0, 1 - (time - sense_time - 0.2) * 3, 1);
	if (I_Wear(PT_STITCHED))
	{
		for (i = 0; i < sense_n && fade > 0 && sense_time <= time; i++)
		{
			vector p = project(sense_at[i]);
			if (p_z <= 0)
				continue;
			float k = sense_kind[i], rank = k % 4 - 1;
			float far = bound(0.35, 1.2 - vlen(sense_at[i] - player_org) / 1100, 1), sz = (rank == 2 ? 30 : (rank ? 24 : 19)) * u;
			if (sin(time * 0.9 + i * 2.7) > 0.985)
				continue;                            // they blink
			drawpic([p_x - sz / 2, p_y - sz / 4, 0], Gfx("eyes"), [sz, sz / 2, 0], (k >= 4) ? '1.5 0.35 0.2' : ((rank == 2) ? '1.5 0.95 0.3' : '0.75 0.95 1.1'), fade * far, 1);
		}
		vector li = getlight(player_org + '0 0 8');
		float want = bound(0, (max(li_x, li_y, li_z) - 150) / 220, 1);
		if (!Place_Random(getstatf(STAT_QDC_LEVEL)))
			want = 0.4;                             // the open sky
		blind_now += (want - blind_now) * min(1, frametime * 4);
		if (blind_now > 0.02)
		{
			drawfill('0 0 0', [w, h, 0], '1 0.96 0.86', blind_now * 0.24, 0);
			drawfill('0 0 0', [w, h, 0], '0.4 0.37 0.3', blind_now * (0.75 + 0.1 * sin(time * 5)), 1);
		}
	}
	else
		blind_now = 0;
}

// ---------------------------------------------------------------------------
// On the screen: breath, what you wear, and the thing inside
// ---------------------------------------------------------------------------
float stam_show;
void Stamina_Draw(vector o, float u)
{
	float s = getstatf(STAT_QDC_STAMINA), out = (s < 0), f = fabs(s);
	vector p = o + [49 * u, -9.3 * u, 0], col = '0.78 0.68 0.32';
	float bw = 174 * u, bh = 4.3 * u;
	stam_show += ((f < 0.995 ? 1 : 0.5) - stam_show) * min(1, frametime * 5);
	if (f < 0.3 || out)
		col = '0.9 0.3 0.12' * (0.75 + 0.25 * sin(time * 12));
	drawfill(p - [u, u, 0], [bw + 2 * u, bh + 2 * u, 0], '0 0 0', 0.8 * stam_show, 0);
	drawfill(p, [bw, bh, 0], '0.15 0.12 0.08', stam_show, 0);
	drawfill(p, [bw * f, bh, 0], col, stam_show, 0);
	drawfill(p, [bw * f, bh * 0.35, 0], '1 1 0.9', 0.25 * stam_show, 0);
	if (out)
	{
		// how far it has to come back before you can run again
		drawfill(p + [bw * 0.34, 0, 0], [u, bh, 0], '1 0.9 0.7', 1, 0);
		Inv_Text(p + [bw - Text_Width("OUT OF BREATH", FALSE, [6 * u, 6 * u, 0]), -8 * u, 0], "OUT OF BREATH", 6 * u, '1 0.45 0.2');
	}
}

void Grafts_Hud(vector o, float right, float u)
{
	float i, k, n = 0, sz = 17 * u;
	if (inv_open)
		return;                 // it shows them bigger
	vector p;
	for (i = 0; i < PLACES; i++)
	{
		k = My_Part(i);
		if (!k)
			continue;
		p = o + [right - (n + 1) * (sz + 2 * u), -sz - 6 * u, 0];
		drawfill(p, [sz, sz, 0], '0.05 0.02 0.02', 0.75, 0);
		drawpic(p, Gfx(strcat("part", ftos(k))), [sz, sz, 0], '1 1 1', 1, 0);
		n++;
	}
	if (n < CORRUPT_BEAST)
		return;
	float left = getstatf(STAT_QDC_BEAST) - time, cd = getstatf(STAT_QDC_BEASTCD) - time, bw = 4 * (sz + 2 * u) - 2 * u;
	p = o + [right - bw - 2 * u, -sz - 15 * u, 0];
	string t = "G: LET IT OUT";
	vector col = [1, 0.35 + 0.25 * sin(time * 5), 0.15];
	if (left > 0)
	{
		t = "";
		drawfill(p + [0, 3 * u, 0], [bw * left / 12, 4 * u, 0], '0.95 0.15 0.05', 1, 0);
	}
	else if (cd > 0)
	{
		t = strcat("IT SLEEPS  ", ftos(ceil(cd)));
		col = '0.55 0.45 0.4';
	}
	if (t != "")
		Inv_Text(p + [(bw - Text_Width(t, FALSE, [6 * u, 6 * u, 0])) / 2, u, 0], t, 6 * u, col);
}

// ---------------------------------------------------------------------------
// Beside the inventory: the body's four places
// ---------------------------------------------------------------------------
vector body_pos;
float body_cell, body_hover;
void Body_Draw(float u)
{
	body_hover = -1;
	if (!inv_open || shop_open)
		return;
	float c = floor(34 * u), i, k;
	body_cell = c;
	body_pos = inv_panel_pos + [-c - 10 * u, 16 * u, 0];
	drawfill(body_pos - [4 * u, 13 * u, 0], [c + 8 * u, 4 * (c + 11 * u) + 15 * u, 0], '0.07 0.045 0.04', 0.93, 0);
	drawfill(body_pos - [4 * u, 13 * u, 0], [c + 8 * u, u, 0], '0.42 0.3 0.18', 1, 0);
	drawfill(body_pos + [-4 * u, 4 * (c + 11 * u) + u, 0], [c + 8 * u, u, 0], '0.42 0.3 0.18', 1, 0);
	drawfill(body_pos - [4 * u, 13 * u, 0], [u, 4 * (c + 11 * u) + 15 * u, 0], '0.42 0.3 0.18', 1, 0);
	Inv_Text(body_pos + [(c - Text_Width("GRAFTS", FALSE, [6 * u, 6 * u, 0])) / 2, -9 * u, 0], "GRAFTS", 6 * u, '0.87 0.76 0.57');
	for (i = 0; i < PLACES; i++)
	{
		vector p = body_pos + [0, i * (c + 11 * u), 0];
		k = My_Part(i);
		float over = Inv_CursorIn(p, [c, c, 0]);
		drawfill(p, [c, c, 0], over ? '0.3 0.08 0.06' : '0.13 0.05 0.045', 1, 0);
		if (k)
		{
			drawpic(p, Gfx(strcat("part", ftos(k))), [c, c, 0], '1 1 1', 1, 0);
			if (over)
				body_hover = i;
		}
		string t = k ? strcat(Place_Name(i), " ", Grade_Name(My_Grade(i))) : Place_Name(i);
		Inv_Text(p + [(c - Text_Width(t, FALSE, [4.7 * u, 4.7 * u, 0])) / 2, c + 2 * u, 0], t, 4.7 * u, k ? '1 0.6 0.4' : '0.45 0.38 0.32');
	}
}

void Body_Tip(float w, float h, float u)
{
	if (body_hover < 0 || !inv_open || set_open)
		return;
	float k = My_Part(body_hover), g = My_Grade(body_hover);
	string t = strcat(Part_Text(k, g), "\n", Part_Price(k), "\nCosts 8% of your health");
	Tip_Pair(0, body_pos_x - 4 * u, -1, cursor_pos_y, strcat(Part_Name(k), " ", Grade_Name(g)), t, 2, "Right click: tear it out (hurts)", "", w, h, u);
}

float Body_Click(float button)
{
	if (!inv_open || shop_open || !body_cell || !Inv_CursorIn(body_pos - '6 6 0', [body_cell + 12, 4 * body_cell * 1.35, 0]))
		return FALSE;
	if (body_hover >= 0 && button == 2)
		localcmd(strcat("cmd qdc_tear ", ftos(body_hover), "\n"));
	return TRUE;
}
