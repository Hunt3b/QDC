// ents.qc
// Entities the server sends to the client code: loot on the ground and the
// class statues in the village. We draw these ourselves.

#define MASK_QDC 4    // our own draw mask for these entities

.float loot_kind;
.float it_base;
.float it_rarity;
.string label;
.float srv_ent;       // its number on the server, for picking it up
.float vendor_kind;
.float spawntime;
.float shrine_class;
.vector base_org;

vector Rarity_Color(float r)
{
	if (r == 1) return '0.45 0.6 1';     // Enchanted: blue
	if (r == 2) return '0.85 0.35 1';    // Accursed: purple
	if (r == 3) return '1 0.62 0.15';    // Legendary: burning gold
	return '0.9 0.9 0.9';                // Common: white
}

vector Loot_LabelColor(entity e)
{
	if (e.loot_kind == 2) return '1 0.85 0.3';   // gold
	if (e.loot_kind == 3) return '1 0.35 0.3';   // potion
	if (e.loot_kind == 4) return '1 0.6 0.35';   // rockets
	if (e.loot_kind == 5) return '0.7 0.85 1';   // nails
	return Rarity_Color(e.it_rarity);
}

float Map_Hidden(vector o);    // minimap.qc: inside a secret room nobody has opened yet

// Loot spins slowly and pops up out of the body when it first drops.
float Loot_Predraw()
{
	if (Map_Hidden(self.base_org))
		return PREDRAW_NEXT;
	float age = time - self.spawntime;
	float pop = (age < 0.4) ? sin(age / 0.4 * M_PI) * 24 : 0;
	self.origin = self.base_org + [0, 0, pop + 2 + sin(time * 3) * 1.5];
	self.angles_y = anglemod(time * 60 + self.entnum * 37);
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
	self.label = readstring();

	if (isnew)
	{
		self.spawntime = time;
		self.classname = "loot";
		self.drawmask = MASK_QDC;
		self.predraw = Loot_Predraw;
		if (self.loot_kind == 2 || self.loot_kind == 3)
		{
			setmodel(self, "progs/lavaball.mdl");
			self.scale = (self.loot_kind == 2) ? 0.22 : 0.32;
			self.colormod = (self.loot_kind == 2) ? '2 1.6 0.3' : '1.6 0.1 0.1';
		}
		else if (self.loot_kind == 4)
		{
			setmodel(self, "progs/missile.mdl");
			self.scale = 1.2;
			self.angles_x = -60;
		}
		else if (self.loot_kind == 5)
		{
			setmodel(self, "progs/spike.mdl");
			self.scale = 2.2;
			self.angles_x = -60;
		}
		else if (self.it_base >= 19)
		{
			// Gems: a small glowing stone
			setmodel(self, "progs/lavaball.mdl");
			self.scale = 0.2;
			self.colormod = Gem_Color(self.it_base) * 1.8;
			self.effects = EF_FULLBRIGHT;
		}
		else if (self.it_base >= 16)
		{
			// Found weapons look like what they are.
			setmodel(self, (self.it_base == 16) ? "progs/g_rock.mdl" : ((self.it_base == 17) ? "progs/g_nail.mdl" : "progs/g_rock2.mdl"));
			self.effects = EF_FULLBRIGHT;
		}
		else
		{
			if (self.it_base >= 7 && self.it_base <= 10)
				setmodel(self, "progs/armor.mdl");
			else
				setmodel(self, "progs/backpack.mdl");
			self.scale = 0.8;
			self.colormod = Rarity_Color(self.it_rarity) * 1.4;
		}
		if (self.it_rarity == 3)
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
	if (c == 1) return "Heavy armour and a great axe|Slow swings that hit a wide arc|200 health, 3 armour";
	if (c == 2) return "Blood magic and a hell knight's sword|Quick swings, heals from every hit|150 health";
	if (c == 3) return "Lightning that leaps between enemies|Strong at mid range, frail up close|110 health";
	if (c == 4) return "Blue laser bolts from a distance|Fast on their feet, more critical hits|120 health";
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

.float idle_first, idle_count;
float Shrine_Predraw()
{
	self.frame = self.idle_first + (floor(time * 8) % self.idle_count);
	return PREDRAW_AUTOADD;
}

void Shrine_Update(float isnew)
{
	self.origin_x = readcoord();
	self.origin_y = readcoord();
	self.origin_z = readcoord();
	self.shrine_class = readbyte();
	if (isnew)
	{
		self.classname = "shrine";
		self.drawmask = MASK_QDC;
		self.predraw = Shrine_Predraw;
		self.angles = '0 270 0';   // face the camera
		float c = self.shrine_class;
		// Same models and colours the server gives players of this class.
		setmodel(self, (c == 2) ? "progs/hknight.mdl" : ((c == 4) ? "progs/enforcer.mdl" : "progs/player.mdl"));
		self.idle_first = 17; self.idle_count = 12;
		if (c == 1) { self.colormap = 1024 + 0 * 16 + 13; self.colormod = '0.85 0.9 1.15'; self.scale = 1.12; }
		if (c == 2) { self.colormod = '1.7 0.55 0.5'; self.idle_first = 0; self.idle_count = 9; }
		if (c == 3) { self.colormap = 1024 + 9 * 16 + 8;  self.colormod = '0.85 0.65 1.35'; self.idle_first = 12; self.idle_count = 5; }
		if (c == 4) { self.colormod = '0.6 1.35 0.7'; self.scale = 0.95; self.idle_first = 0; self.idle_count = 7; }
	}
	setorigin(self, self.origin);
}

// ---------------------------------------------------------------------------
// Vendors
// ---------------------------------------------------------------------------
string Vendor_Title(float k)
{
	if (k == 1) return "Grim, the Smith";
	if (k == 2) return "Ysolde, the Jeweller";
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
		if (self.vendor_kind == 1) { setmodel(self, "progs/ogre.mdl"); self.idle_count = 9; self.colormod = '1.2 1 0.85'; }
		else if (self.vendor_kind == 2) { setmodel(self, "progs/wizard.mdl"); self.idle_count = 15; self.colormod = '1.2 0.8 1.6'; }
		else { setmodel(self, "progs/zombie.mdl"); self.idle_count = 15; self.colormod = '0.8 1.35 0.8'; }
	}
	setorigin(self, self.base_org);
}

void Plan_Update();         // minimap.qc
void Hero_Update(float isnew);   // heroes.qc
void CSQC_Ent_Update(float isnew)
{
	float type = readbyte();
	if (type == CSENT_LOOT)
		Loot_Update(isnew);
	else if (type == CSENT_SHRINE)
		Shrine_Update(isnew);
	else if (type == CSENT_VENDOR)
		Vendor_Update(isnew);
	else if (type == CSENT_PLAN)
		Plan_Update();
	else if (type == CSENT_HERO)
		Hero_Update(isnew);
}

void CSQC_Ent_Remove()
{
	remove(self);
}

// ---------------------------------------------------------------------------
// Labels
// ---------------------------------------------------------------------------

float shop_open;
entity hover_loot;    // loot label under the cursor this frame

// Screen rectangle of a loot label. Returns FALSE if it's off screen.
vector label_pos;
vector label_size;
float Loot_LabelRect(entity e, float u)
{
	if (Map_Hidden(e.base_org))
		return FALSE;
	vector p = project(e.base_org + '0 0 22');
	if (p_z <= 0)
		return FALSE;
	float fs = 6 * u;
	label_size = [stringwidth(e.label, FALSE, [fs, fs, 0]) + 4 * u, fs + 3 * u, 0];
	label_pos = [p_x - label_size_x / 2, p_y - label_size_y, 0];
	return TRUE;
}

#define LAB_MAX 32
vector lab_pos[LAB_MAX], lab_size[LAB_MAX];

void Labels_Draw(float u)
{
	entity e;
	float n = 0, i, moved, guard;
	hover_loot = world;
	for (e = find(world, classname, "loot"); e; e = find(e, classname, "loot"))
	{
		if (!Loot_LabelRect(e, u))
			continue;
		// Loot that lands in a pile would put its labels on top of each other:
		// nudge each new label up until it clears the ones already drawn
		for (guard = 0; guard < 16; guard++)
		{
			moved = FALSE;
			for (i = 0; i < n; i++)
			{
				vector op = lab_pos[i], os = lab_size[i];
				if (label_pos_x < op_x + os_x && label_pos_x + label_size_x > op_x
					&& label_pos_y < op_y + os_y && label_pos_y + label_size_y > op_y)
				{
					label_pos_y = op_y - label_size_y - u;
					moved = TRUE;
				}
			}
			if (!moved)
				break;
		}
		if (n < LAB_MAX)    // (more than this and the rest just overlap)
		{
			lab_pos[n] = label_pos;
			lab_size[n] = label_size;
			n++;
		}
		float over = (cursor_pos_x >= label_pos_x && cursor_pos_x <= label_pos_x + label_size_x
			&& cursor_pos_y >= label_pos_y && cursor_pos_y <= label_pos_y + label_size_y);
		if (over)
			hover_loot = e;
		// Gold needs no clicking, so it gets no box.
		if (e.loot_kind == 2)
		{
			hover_loot = (hover_loot == e) ? world : hover_loot;
			drawstring(label_pos + [2 * u, 1.5 * u, 0], e.label, [5 * u, 5 * u, 0], Loot_LabelColor(e), 0.8, 0);
			continue;
		}
		if (!over)
		{
			// Clicking the thing itself works as well as clicking its name.
			vector tp = project(e.base_org + '0 0 6');
			if (fabs(tp_x - cursor_pos_x) < 11 * u && fabs(tp_y - cursor_pos_y) < 11 * u && !hover_loot)
			{
				hover_loot = e;
				over = TRUE;
			}
		}
		if (e.it_rarity == 3)
			drawfill(label_pos - [u, u, 0], label_size + [2 * u, 2 * u, 0], Loot_LabelColor(e), 0.5 + 0.3 * sin(time * 6), 0);
		drawfill(label_pos, label_size, over ? '0.3 0.25 0.1' : '0 0 0', over ? 0.85 : 0.55, 0);
		drawstring(label_pos + [2 * u, 1.5 * u, 0], e.label, [6 * u, 6 * u, 0], Loot_LabelColor(e), 1, 0);
	}

	for (e = find(world, classname, "vendor"); e; e = find(e, classname, "vendor"))
	{
		vector vp = project(e.base_org + '0 0 84');
		string vt = Vendor_Title(e.vendor_kind);
		if (vp_z > 0 && !shop_open)
			drawstring([vp_x - stringwidth(vt, FALSE, [7 * u, 7 * u, 0]) / 2, vp_y - 7 * u, 0], vt, [7 * u, 7 * u, 0], '1 0.85 0.5', 1, 0);
	}

	for (e = find(world, classname, "shrine"); e; e = find(e, classname, "shrine"))
	{
		vector p = project(e.origin + '0 0 50');
		if (p_z <= 0)
			continue;
		string t = Class_Title(e.shrine_class);
		float fs = 8 * u;
		drawstring([p_x - stringwidth(t, FALSE, [fs, fs, 0]) / 2, p_y - fs, 0], t, [fs, fs, 0], Class_Color(e.shrine_class), 1, 0);
	}
}
