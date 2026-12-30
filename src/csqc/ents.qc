// ents.qc
// Entities the server sends to the client code: loot on the ground and the
// class statues in the village. We draw these ourselves.

.float loot_kind;
#define LOOT_PAGE 6            // as in ssqc/defs.qc
.float it_base;
.float it_rarity;
.string label;
.float worth, worth_pct;       // to you, against what you wear (inventory.qc)
.float srv_ent;       // its number on the server, for picking it up
.float vendor_kind;
.float spawntime;
.vector base_org;

vector Rarity_Color(float r)
{
	if (r == 1) return '0.45 0.6 1';     // Enchanted: blue
	if (r == 2) return '0.85 0.35 1';    // Accursed: purple
	if (r == 3) return '1 0.62 0.15';    // Legendary: burning gold
	if (r == 6) return '1 0.45 0.3';     // A runeword: hot iron
	if (r == 5) return '0.25 0.95 0.9';  // An epic one: the colour of deep ice
	if (r == 4) return '0.42 0.95 0.4';  // Part of a set: green
	return '0.9 0.9 0.9';                // Common: white
}

vector Loot_LabelColor(entity e)
{
	if (e.loot_kind == 2) return '1 0.85 0.3';   // gold
	if (e.loot_kind == 3) return '1 0.35 0.3';   // potion
	if (e.loot_kind == 4) return '1 0.6 0.35';   // rockets
	if (e.loot_kind == 5) return '0.7 0.85 1';   // nails
	if (e.loot_kind == LOOT_PAGE) return '1 0.8 0.5';
	return Rarity_Color(e.it_rarity);
}

float Map_Hidden(vector o);    // minimap.qc: inside a secret room nobody has opened yet

float Is_Gem(float b);
void Flat_Ring(vector o, float r1, float r2, vector rgb, float a1, float a2);       // signs.qc
void Flat_Beam(vector o, float wide, float high, vector rgb, float a);
.float lg_fell;
void Legend_Draw(entity e);     // legend.qc
// Loot spins slowly and pops up out of the body when it first drops.
float Loot_Predraw()
{
	if (Map_Hidden(self.base_org))
		return PREDRAW_NEXT;
	float age = time - self.spawntime, glow;
	float pop = (age < 0.4) ? sin(age / 0.4 * M_PI) * 24 : 0;
	self.origin = self.base_org + [0, 0, pop + 2 + sin(time * 3) * 1.5];
	self.angles_y = anglemod(time * 60 + self.srv_ent * 37);
	if (self.loot_kind == LOOT_PAGE)
	{
		// So that nobody walks past it
		glow = 0.8 + 0.2 * sin(time * 3 + self.srv_ent);
		Flat_Ring(self.base_org + '0 0 2', 15, 19, '1 0.6 0.25', 0.9 * glow, 0.9 * glow);
		Flat_Beam(self.base_org + '0 0 2', 18, 150, '1 0.62 0.3', 0.5 * glow);
	}
	if (self.loot_kind == 3 && !cam_first)
	{
		// A medkit stands in a light of its own
		glow = 0.8 + 0.2 * sin(time * 4 + self.srv_ent);
		Flat_Ring(self.base_org + '0 0 2', 17, 21, '0.3 1 0.45', 0.9 * glow, 0.9 * glow);
		Flat_Ring(self.base_org + '0 0 2', 0, 17, '0.3 1 0.45', 0.05, 0.4 * glow);
		Flat_Beam(self.base_org + '0 0 2', 22, 120, '0.35 1 0.5', 0.55 * glow);
	}
	if (self.it_rarity == 3)
		Legend_Draw(self);
	if (Weapon_Model(self.it_base) != "")
	{
		// These are built around the hand: turn them about their middle.
		float a = self.angles_y * M_PI / 180;
		self.origin += [cos(a) * -18, sin(a) * -18, 9];
	}
	return PREDRAW_AUTOADD;
}

vector Gem_Color(float g);     // shop.qc
void Loot_Update(float isnew)
{
	self.srv_ent = readshort();
	self.base_org_x = readcoord();
	self.base_org_y = readcoord();
	self.base_org_z = readcoord();
	self.loot_kind = readbyte();
	self.it_base = readbyte();
	self.it_rarity = readbyte();
	float fell = self.it_rarity & LOOT_FELL;
	self.it_rarity -= fell;
	self.worth = readbyte();
	self.worth_pct = readbyte() - 128;
	self.label = readstring();

	if (isnew)
	{
		self.spawntime = time;
		self.lg_fell = fell;
		self.classname = "loot";
		self.drawmask = MASK_QDC;
		self.predraw = Loot_Predraw;
		if (self.loot_kind == 2)
		{
			setmodel(self, "progs/lavaball.mdl");
			self.scale = 0.22;
			self.colormod = '2 1.6 0.3';
		}
		else if (self.loot_kind >= 3)
		{
			setmodel(self, (self.loot_kind == 3) ? "progs/qdc_medkit.mdl" : ((self.loot_kind == 4) ? "progs/qdc_rocketbox.mdl" : ((self.loot_kind == LOOT_PAGE) ? "progs/qdc_page.mdl" : "progs/qdc_nailbox.mdl")));
			self.scale = 1.15;
			self.drawflags = 6;
			self.abslight = (self.loot_kind == 3) ? 1.3 : 0.9;
		}
		else if (Is_Gem(self.it_base))
		{
			// Gems: a small glowing stone
			setmodel(self, "progs/lavaball.mdl");
			self.scale = 0.2;
			self.colormod = Gem_Color(self.it_base) * 1.8;
			self.effects = EF_FULLBRIGHT;
		}
		else if (Weapon_Model(self.it_base) != "")
		{
			// Weapons look like what they are.
			setmodel(self, Weapon_Model(self.it_base));
			self.scale = 1.2;
			self.colormod = Weapon_Tint(self.it_rarity);
			self.angles_x = -14;
			self.drawflags = 6;
			self.abslight = 0.6;
		}
		else
		{
			if ((self.it_base >= 7 && self.it_base <= 10) || self.it_base == 25 || self.it_base == 45)
				setmodel(self, "progs/armor.mdl");
			else
				setmodel(self, "progs/backpack.mdl");
			self.scale = 0.8;
			self.colormod = Rarity_Color(self.it_rarity) * 1.4;
		}
		if (self.it_rarity >= 3)
			self.effects = EF_FULLBRIGHT | EF_DIMLIGHT;
	}
	setorigin(self, self.base_org);
}

// ---------------------------------------------------------------------------
// Class statues
// ---------------------------------------------------------------------------

string Class_Title(float c)
{
	if (c == 1) return "Warden";
	if (c == 2) return "Hexblade";
	if (c == 3) return "Voidcaller";
	if (c == 4) return "Stalker";
	return "";
}

string Class_Blurb(float c)
{
	if (c == 1) return "Heavy trooper with a great axe|Slow swings that hit a wide arc|200 health, 3 armour";
	if (c == 2) return "Assault marine, a blade in each hand|Quick swings, heals from every hit|150 health";
	if (c == 3) return "Signals officer|Lightning that leaps between enemies, frail up close|110 health";
	if (c == 4) return "Recon marine with a bolt caster|Fast on their feet, more critical hits|120 health";
	return "";
}

vector Class_Color(float c)
{
	if (c == 1) return '0.6 0.75 1';
	if (c == 2) return '1 0.3 0.25';
	if (c == 3) return '0.75 0.45 1';
	if (c == 4) return '0.45 0.95 0.45';
	return '1 1 1';
}

.float idle_count;
.float roof_on;
.vector roof_in1, roof_in2;

// ---------------------------------------------------------------------------
// Vendors
// ---------------------------------------------------------------------------
string Vendor_Title(float k)
{
	if (k == 1) return "Grim, the Smith";
	if (k == 2) return "Ysolde, the Rune Trader";
	if (k == 4) return "Hob Tarrow, the Tanner";
	if (k == 5) return "Mother Sexton, Relics";
	if (k == 6) return "Pike, the Eel-wife";
	if (k == 7) return "Asta Ash-Hand, the Rune-Smith";
	if (k == 9) return "Bersi, Hides and Harpoons";
	if (k == 10) return "Marget, Burnt Goods";
	if (k == 11) return "Tobb, What's Left";
	if (k == 12) return "Goody Cask, Dry Goods";
	if (k == 13) return "Eli Sparrow, Salvage";
	if (k == VENDOR_CHEESE) return "Brother Odo, Cheeses";
	if (k == VENDOR_FOUND) return "Brother Fold, Things Dropped";
	if (k == VENDOR_ALLEY) return "Mr. Thimble";
	if (k == VENDOR_CARTER) return "Tam Wick, Carrier";
	if (k == VENDOR_STASH) return "Your chest";
	if (k == VENDOR_PORTAL) return "To Hallowmere";
	return "Old Wen, the Alchemist";
}

float Vendor_Predraw()
{
	self.frame = floor(time * 7 + self.vendor_kind * 3) % self.idle_count;
	self.origin = self.base_org;
	if (self.vendor_kind == 2)
		self.origin_z += 14 + sin(time * 1.7) * 5;      // she floats
	return PREDRAW_AUTOADD;
}

void Vendor_Update(float isnew)
{
	self.base_org_x = readcoord();
	self.base_org_y = readcoord();
	self.base_org_z = readcoord();
	self.vendor_kind = readbyte();
	if (isnew)
	{
		self.classname = "vendor";
		self.drawmask = MASK_QDC;
		self.predraw = Vendor_Predraw;
		self.angles = '0 270 0';
		if (self.vendor_kind == VENDOR_STASH || self.vendor_kind == VENDOR_PORTAL) self.drawmask = 0;          // only a name: the thing itself is an ordinary one
		else if (self.vendor_kind == 4) { setmodel(self, "progs/qdc_farmer.mdl"); self.idle_count = 8; self.colormod = '0.95 0.8 0.65'; }
		else if (self.vendor_kind == 5) { setmodel(self, "progs/qdc_elder.mdl"); self.idle_count = 8; self.colormod = '0.7 0.75 0.95'; }
		else if (self.vendor_kind == 6) { setmodel(self, "progs/qdc_maid.mdl"); self.idle_count = 8; self.colormod = '0.7 0.95 0.95'; }
		else if (self.vendor_kind == 7) { setmodel(self, "progs/qdc_joan.mdl"); self.idle_count = 8; self.colormod = '0.85 0.95 1.15'; }
		else if (self.vendor_kind == 9) { setmodel(self, "progs/qdc_viking.mdl"); self.idle_count = 8; self.colormod = '1.1 1 0.9'; }
		else if (self.vendor_kind == 10) { setmodel(self, "progs/qdc_maid.mdl"); self.idle_count = 8; self.colormod = '0.8 0.62 0.55'; }
		else if (self.vendor_kind == 11) { setmodel(self, "progs/qdc_farmer.mdl"); self.idle_count = 8; self.colormod = '0.7 0.66 0.62'; }
		else if (self.vendor_kind == 12) { setmodel(self, "progs/qdc_maid.mdl"); self.idle_count = 8; self.colormod = '1.05 1 0.9'; }
		else if (self.vendor_kind == 13) { setmodel(self, "progs/qdc_viking.mdl"); self.idle_count = 8; self.colormod = '0.75 0.8 0.85'; }
		else if (self.vendor_kind == VENDOR_CHEESE) { setmodel(self, "progs/qdc_brother.mdl"); self.idle_count = 8; self.colormod = '1.1 1 0.85'; }
		else if (self.vendor_kind == VENDOR_FOUND) { setmodel(self, "progs/qdc_brother.mdl"); self.idle_count = 8; self.colormod = '0.75 0.82 0.7'; }
		else if (self.vendor_kind == VENDOR_CARTER) { setmodel(self, "progs/qdc_farmer.mdl"); self.idle_count = 8; self.colormod = '1.1 0.95 0.75'; }
		else if (self.vendor_kind == VENDOR_ALLEY) { setmodel(self, "progs/qdc_monk.mdl"); self.idle_count = 8; self.colormod = '0.42 0.3 0.5'; }
		else if (self.vendor_kind == 1) { setmodel(self, "progs/ogre.mdl"); self.idle_count = 9; self.colormod = '1.2 1 0.85'; }
		else if (self.vendor_kind == 2) { setmodel(self, "progs/wizard.mdl"); self.idle_count = 15; self.colormod = '1.2 0.8 1.6'; }
		else { setmodel(self, "progs/zombie.mdl"); self.idle_count = 15; self.colormod = '0.8 1.35 0.8'; }
	}
	setorigin(self, self.base_org);
}

// The roof of a house you can go into (ssqc/homes.qc). Once our hero is inside it breaks open from where they
// stand until it is gone (glsl/defaultwall.glsl goes by how solid it is), and closes again
// behind them. In first person it stays on: there it is a ceiling.
// Is any of it in the picture, or near enough for its shadow to be? A roof that isn't
// would still be drawn into the shadows of every lamp around the hero.
#define ROOF_SHADE 320
float Roof_Seen()
{
	float i, left = 0, right = 0, over = 0, under = 0, back = 0;
	vector lo = self.roof_in1 - [ROOF_SHADE, ROOF_SHADE, 40], hi = self.roof_in2 + [ROOF_SHADE, ROOF_SHADE, 340];
	vector lens = getproperty(VF_FOV);
	float w = tan(lens_x * M_PI / 360), h = tan(lens_y * M_PI / 360);
	makevectors(getproperty(VF_ANGLES));
	for (i = 0; i < 8; i++)
	{
		vector p = [(i & 1) ? hi_x : lo_x, (i & 2) ? hi_y : lo_y, (i & 4) ? hi_z : lo_z] - cam_origin;
		float f = p * v_forward, r = p * v_right, u = p * v_up;
		left += (r < -f * w);
		right += (r > f * w);
		over += (u > f * h);
		under += (u < -f * h);
		back += (f < 0);
	}
	return left < 8 && right < 8 && over < 8 && under < 8 && back < 8;
}

float Roof_Predraw()
{
	vector o = player_org;
	float gone = (!cam_first && o_x > self.roof_in1_x && o_x < self.roof_in2_x && o_y > self.roof_in1_y && o_y < self.roof_in2_y);
	self.roof_on = bound(0, self.roof_on + (gone ? -1.6 : 1.6) * frametime, 1);
	self.alpha = self.roof_on;
	if (self.roof_on > 0 && Roof_Seen())
		addentity(self);
	return PREDRAW_NEXT;
}

void Roof_Update(float isnew)
{
	self.modelindex = readshort();
	self.roof_in1_x = readshort();
	self.roof_in1_y = readshort();
	self.roof_in2_x = readshort();
	self.roof_in2_y = readshort();
	if (!isnew)
		return;
	self.classname = "roof";
	self.roof_on = 1;
	setmodelindex(self, self.modelindex);
	setorigin(self, '0 0 0');
	self.drawmask = MASK_QDC;
	self.predraw = Roof_Predraw;
}

void Plan_Update();         // minimap.qc
void Carcass_Update(float isnew);     // grafts.qc
void Worn_Update(float isnew);
void Fish_Update(float isnew);        // fishing.qc
void Fish_Gone();
void CSQC_Ent_Update(float isnew)
{
	float type = readbyte();
	if (type == CSENT_LOOT)
		Loot_Update(isnew);
	else if (type == CSENT_VENDOR)
		Vendor_Update(isnew);
	else if (type == CSENT_PLAN)
		Plan_Update();
	else if (type == CSENT_HERO)
		Hero_Update(isnew);
	else if (type == CSENT_ROOF)
		Roof_Update(isnew);
	else if (type == CSENT_CARCASS)
		Carcass_Update(isnew);
	else if (type == CSENT_WORN)
		Worn_Update(isnew);
	else if (type == CSENT_FISH)
		Fish_Update(isnew);
	else if (type == CSENT_ROPE)
		Rope_Update(isnew);
}

void CSQC_Ent_Remove()
{
	Fish_Gone();
	remove(self);
}

// ---------------------------------------------------------------------------
// Labels
// ---------------------------------------------------------------------------

float alt_down;       // input.qc
float names_off;      // Alt is zooming the big map, not asking for names
entity hover_loot;    // loot label under the cursor this frame
float hover_exact;    // first person: the crosshair is right on it

// Screen rectangle of a loot label. Returns FALSE if it's off screen.
vector label_pos;
vector label_size;
float Loot_LabelRect(entity e, float u)
{
	if (Map_Hidden(e.base_org))
		return FALSE;
	if (cam_first)
	{
		// Name only what is close and in plain sight.
		if (vlen(e.base_org - player_org) > 420)
			return FALSE;
		traceline(cam_origin, e.base_org + '0 0 10', MOVE_NOMONSTERS, world);
		if (trace_fraction < 1)
			return FALSE;
	}
	vector p = project(e.base_org + ((e.loot_kind == 1) ? '0 0 22' : '0 0 -34'));     // supplies have a picture above them
	if (p_z <= 0)
		return FALSE;
	float fs = 6 * u;
	label_size = [Text_Width(e.label, FALSE, [fs, fs, 0]) + 4 * u + (e.worth ? 9 * u : 0), fs + 3 * u, 0];
	if (e.worth == WORTH_BETTER)
		label_size_x += Text_Width(Signed(e.worth_pct), FALSE, [5 * u, 5 * u, 0]) + 3 * u;
	label_pos = [p_x - label_size_x / 2, p_y - label_size_y, 0];
	return TRUE;
}

// In first person you have to be next to a thing to pick it up.
#define LOOT_REACH 150

#define LAB_MAX 72
vector lab_pos[LAB_MAX], lab_size[LAB_MAX], lab_at[LAB_MAX];
entity lab_ent[LAB_MAX];
float lab_alpha[LAB_MAX];
float lab_n;

// Is this spot clear of the names already placed?
float Lab_Free(vector p, vector s, float gap)
{
	float i;
	for (i = 0; i < lab_n; i++)
	{
		vector op = lab_pos[i], os = lab_size[i];
		if (p_x < op_x + os_x + gap && p_x + s_x + gap > op_x && p_y < op_y + os_y + gap && p_y + s_y + gap > op_y)
			return FALSE;
	}
	return TRUE;
}

// The nearest free spot to where a name would like to be: rows above and below,
// and beside itself, further and further out.
vector Lab_Place(vector want, vector s, float gap)
{
	float ring, k, best = 99999, d, dx, dy;
	vector at = want, p;
	if (Lab_Free(want, s, gap))
		return want;
	for (ring = 1; ring <= 22; ring++)
	{
		dy = ring * (s_y + gap) * 0.5;
		if (dy >= best)
			break;
		for (k = 0; k < 6; k++)
		{
			dx = (k < 2) ? 0 : ((k & 2) ? 0.55 : 1.05) * s_x * ((k > 3) ? -1 : 1);
			p = want + [dx, (k & 1) ? dy : -dy, 0];
			d = dy + fabs(dx) * 0.6 + ((k & 1) ? 1 : 0);
			if (d < best && p_x > 0 && p_y > 0 && p_x + s_x < screen_size_x && Lab_Free(p, s, gap))
			{
				best = d;
				at = p;
			}
		}
	}
	return at;
}

// Names show for a moment after something drops, while Alt is held, and for
// whatever is under the cursor. (qdc_names 1 keeps them all up.)
var float autocvar_qdc_names = 0;
#define NAME_TIME 4
#define NAME_FADE 0.8
float Loot_NameAlpha(entity e)
{
	if ((alt_down && !names_off) || autocvar_qdc_names)
		return 1;
	return bound(0, (NAME_TIME - (time - e.spawntime)) / NAME_FADE, 1);
}

float Cursor_On(vector p, vector s)
{
	return (cursor_pos_x >= p_x && cursor_pos_x <= p_x + s_x && cursor_pos_y >= p_y && cursor_pos_y <= p_y + s_y);
}

void Loot_DrawName(entity e, vector p, float over, float alpha, float u)
{
	vector col = Loot_LabelColor(e);
	if (e.loot_kind != 1)
	{
		// Supplies need no clicking, so they get no box.
		Text_Draw(p + [2 * u, 1.5 * u, 0], e.label, [5 * u, 5 * u, 0], col, 0.8 * alpha, 0);
		return;
	}
	if (e.it_rarity >= 3)
		drawfill(p - [u, u, 0], label_size + [2 * u, 2 * u, 0], col, (0.5 + 0.3 * sin(time * 6)) * alpha, 0);
	drawfill(p, label_size, over ? '0.3 0.25 0.1' : '0 0 0', (over ? 0.9 : 0.7) * alpha, 0);
	if (e.worth)
	{
		// Better than what you wear, worse, or somebody else's
		vector wc = Worth_Color(e.worth);
		drawpic(p + [1.5 * u, 1 * u, 0], Worth_Pic(e.worth), [7 * u, 7 * u, 0], wc, alpha, 0);
		if (e.worth == WORTH_BETTER)
		{
			string s = Signed(e.worth_pct);
			drawfill(p + [0, label_size_y - u, 0], [label_size_x, u, 0], wc, alpha, 0);
			Text_Draw(p + [label_size_x - Text_Width(s, FALSE, [5 * u, 5 * u, 0]) - 2 * u, 2 * u, 0], s, [5 * u, 5 * u, 0], wc, alpha, 0);
		}
		if (e.worth == WORTH_CLASS)
			alpha *= 0.6;
		p_x += 9 * u;
	}
	Text_Draw(p + [2 * u, 1.5 * u, 0], e.label, [6 * u, 6 * u, 0], col, alpha, 0);
}

void Labels_Draw(float u)
{
	entity e, nearest = world, under = world;
	float i, alpha, d;
	float neard = 110 * u;        // first person: aiming at the floor need not be exact
	float underd = 13 * u;
	vector p;

	// What is the cursor on? The thing itself counts, whether or not its name is showing.
	for (e = find(world, classname, "loot"); e; e = find(e, classname, "loot"))
	{
		if (e.loot_kind != 1 || Map_Hidden(e.base_org))
			continue;
		p = project(e.base_org + (cam_first ? '0 0 12' : '0 0 6'));
		if (p_z <= 0)
			continue;
		d = vlen([p_x - cursor_pos_x, p_y - cursor_pos_y, 0]);
		if (cam_first)
		{
			if (d < neard && vlen(e.base_org - player_org) < LOOT_REACH - 10 && Loot_LabelRect(e, u))
			{
				nearest = e;
				neard = d;
			}
		}
		else if (d < underd)
		{
			under = e;
			underd = d;
		}
	}
	hover_loot = cam_first ? nearest : world;
	hover_exact = (cam_first && nearest && neard < 34 * u);

	// First a place for every name, gear before supplies, so that none lies on
	// top of another; then draw them all.
	float pass, gap = 1.5 * u;
	lab_n = 0;
	for (pass = 0; pass < 2; pass++)
		for (e = find(world, classname, "loot"); e; e = find(e, classname, "loot"))
		{
			if ((e.loot_kind == 1) == pass || lab_n >= LAB_MAX)
				continue;
			alpha = Loot_NameAlpha(e);
			if (e == under || (cam_first && e == nearest))
				alpha = 1;
			if (alpha <= 0 || !Loot_LabelRect(e, u))
				continue;
			if (label_pos_x + label_size_x < 0 || label_pos_x > screen_size_x || label_pos_y + label_size_y < 0 || label_pos_y > screen_size_y)
				continue;
			p = Lab_Place(label_pos, label_size, gap);
			lab_at[lab_n] = label_pos + [label_size_x / 2, label_size_y, 0];
			lab_pos[lab_n] = p;
			lab_size[lab_n] = label_size;
			lab_alpha[lab_n] = alpha;
			lab_ent[lab_n] = e;
			lab_n++;
			if (!cam_first && e.loot_kind == 1 && Cursor_On(p, label_size))
				hover_loot = e;
		}
	if (!hover_loot)
		hover_loot = under;
	for (i = 0; i < lab_n; i++)
	{
		// A name that had to move keeps a thin line to its thing.
		p = lab_pos[i];
		vector ls = lab_size[i], c = p + ls * 0.5, q = lab_at[i] + [0, 6 * u, 0];
		if (lab_ent[i].loot_kind == 1 && vlen(c - q) > ls_y * 2.2)
			drawline(1, c, q, Loot_LabelColor(lab_ent[i]), 0.35 * lab_alpha[i], 0);
	}
	for (i = 0; i < lab_n; i++)
	{
		label_size = lab_size[i];
		Loot_DrawName(lab_ent[i], lab_pos[i], lab_ent[i] == hover_loot, lab_alpha[i], u);
	}

	// Medkits and ammunition can be seen from anywhere on the screen
	for (e = find(world, classname, "loot"); e; e = find(e, classname, "loot"))
	{
		if (e.loot_kind < 3 || e.loot_kind == LOOT_PAGE || Map_Hidden(e.base_org) || (cam_first && vlen(e.base_org - player_org) > 420))
			continue;
		p = project(e.base_org + [0, 0, 44 + 5 * sin(time * 4 + e.srv_ent)]);
		if (p_z <= 0)
			continue;
		if (e.loot_kind == 3)
		{
			d = 11 * u;
			drawpic(p - [d * 0.62, d * 0.62, 0], Gfx("ic_cross"), [d * 1.24, d * 1.24, 0], '1 1 1', 1, 0);
			drawpic(p - [d / 2, d / 2, 0], Gfx("ic_cross"), [d, d, 0], '1 0.12 0.08', 1, 0);
		}
		else
		{
			d = 9 * u;
			drawpic(p - [d / 2, d / 2 - 5 * u, 0], Gfx((e.loot_kind == 4) ? "rocket" : "nails"), [d, d, 0], '1 1 1', 0.85, 0);
		}
	}

	for (e = find(world, classname, "vendor"); e; e = find(e, classname, "vendor"))
	{
		vector vp = project(e.base_org + ((e.vendor_kind == VENDOR_STASH) ? '0 0 44' : '0 0 84'));
		string vt = Vendor_Title(e.vendor_kind);
		if (vp_z > 0 && !shop_open && (!cam_first || vlen(e.base_org - player_org) < 600))
			Text_Draw([vp_x - Text_Width(vt, FALSE, [7 * u, 7 * u, 0]) / 2, vp_y - 7 * u, 0], vt, [7 * u, 7 * u, 0], '1 0.85 0.5', 1, 0);
	}
}
