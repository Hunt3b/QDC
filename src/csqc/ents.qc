// ents.qc
// Entities the server sends to the client code: loot on the ground and the
// class statues in the village. We draw these ourselves.

#define MASK_QDC 4    // our own draw mask for these entities

.float loot_kind;
.float it_base;
.float it_rarity;
.string label;
.float spawntime;
.float shrine_class;
.vector base_org;

vector Rarity_Color(float r)
{
	if (r == 1) return '0.45 0.6 1';     // Enchanted: blue
	if (r == 2) return '0.85 0.35 1';    // Accursed: purple
	return '0.9 0.9 0.9';                // Common: white
}

vector Loot_LabelColor(entity e)
{
	if (e.loot_kind == 2) return '1 0.85 0.3';   // gold
	if (e.loot_kind == 3) return '1 0.35 0.3';   // potion
	return Rarity_Color(e.it_rarity);
}

// Loot spins slowly and pops up out of the body when it first drops.
float Loot_Predraw()
{
	float age = time - self.spawntime;
	float pop = (age < 0.4) ? sin(age / 0.4 * M_PI) * 24 : 0;
	self.origin = self.base_org + [0, 0, pop + 2 + sin(time * 3) * 1.5];
	self.angles_y = anglemod(time * 60 + self.entnum * 37);
	return PREDRAW_AUTOADD;
}

void Loot_Update(float isnew)
{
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
		else
		{
			if (self.it_base >= 7 && self.it_base <= 10)
				setmodel(self, "progs/armor.mdl");
			else
				setmodel(self, "progs/backpack.mdl");
			self.scale = 0.8;
			self.colormod = Rarity_Color(self.it_rarity) * 1.4;
		}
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
	if (c == 1) return "Heavy armour, War Axe|Slow, crushing swings|200 health, 3 armour";
	if (c == 2) return "Blood magic, Longsword|Quick swings|Heals from every hit|150 health";
	if (c == 3) return "Void magic, Rune Staff|Long reach, slow swings|110 health";
	if (c == 4) return "Bow and blades, Daggers|Fastest swings and feet|More critical hits|120 health";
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

float Shrine_Predraw()
{
	// Idle animation (axe stand frames 17-28 of player.mdl).
	self.frame = 17 + (floor(time * 8) % 12);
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
		setmodel(self, "progs/player.mdl");
		self.angles = '0 270 0';   // face the camera
		float c = self.shrine_class;
		// Same colours the server gives players of this class.
		if (c == 1) { self.colormap = 1024 + 0 * 16 + 13; self.colormod = '0.85 0.9 1.15'; self.scale = 1.12; }
		if (c == 2) { self.colormap = 1024 + 4 * 16 + 4;  self.colormod = '1.3 0.75 0.75'; }
		if (c == 3) { self.colormap = 1024 + 9 * 16 + 8;  self.colormod = '0.85 0.65 1.35'; }
		if (c == 4) { self.colormap = 1024 + 3 * 16 + 11; self.colormod = '0.75 1.15 0.75'; self.scale = 0.92; }
	}
	setorigin(self, self.origin);
}

void CSQC_Ent_Update(float isnew)
{
	float type = readbyte();
	if (type == CSENT_LOOT)
		Loot_Update(isnew);
	else if (type == CSENT_SHRINE)
		Shrine_Update(isnew);
}

void CSQC_Ent_Remove()
{
	remove(self);
}

// ---------------------------------------------------------------------------
// Labels
// ---------------------------------------------------------------------------

entity hover_loot;    // loot label under the cursor this frame

// Screen rectangle of a loot label. Returns FALSE if it's off screen.
vector label_pos;
vector label_size;
float Loot_LabelRect(entity e, float u)
{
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
		if (n < LAB_MAX)
		{
			lab_pos[n] = label_pos;
			lab_size[n] = label_size;
			n++;
		}
		float over = (cursor_pos_x >= label_pos_x && cursor_pos_x <= label_pos_x + label_size_x
			&& cursor_pos_y >= label_pos_y && cursor_pos_y <= label_pos_y + label_size_y);
		if (over)
			hover_loot = e;
		drawfill(label_pos, label_size, over ? '0.3 0.25 0.1' : '0 0 0', over ? 0.85 : 0.55, 0);
		drawstring(label_pos + [2 * u, 1.5 * u, 0], e.label, [6 * u, 6 * u, 0], Loot_LabelColor(e), 1, 0);
	}

	for (e = find(world, classname, "shrine"); e; e = find(e, classname, "shrine"))
	{
		vector p = project(e.origin + '0 0 44');
		if (p_z <= 0)
			continue;
		string t = Class_Title(e.shrine_class);
		float fs = 8 * u;
		drawstring([p_x - stringwidth(t, FALSE, [fs, fs, 0]) / 2, p_y - fs, 0], t, [fs, fs, 0], Class_Color(e.shrine_class), 1, 0);
	}
}
