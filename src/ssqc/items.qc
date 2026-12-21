// items.qc
// Loot and inventory, following the Diablo 2 model from the design doc:
//   - random base items with random magic affixes and rarity tiers
//   - a 10 x 4 grid inventory where bigger items take more room
//   - equipment slots: weapon, head, chest, hands, feet, two rings, amulet
//   - gold and healing potions (drink with 1 or Q)
//   - drops are shared: one item on the floor, first to grab it gets it
//
// Rarity tiers so far: Common (white), Enchanted (blue, 1-2 affixes) and
// Accursed (purple, 3-4 strong affixes plus one drawback). Relics, sets,
// sockets and unidentified items from the design doc come later.

// Base items
#define ITEM_CLEAVER   1
#define ITEM_LONGSWORD 2
#define ITEM_WARAXE    3
#define ITEM_MACE      4
#define ITEM_STAFF     5
#define ITEM_DAGGERS   6
#define ITEM_HELM      7
#define ITEM_HAUBERK   8
#define ITEM_GAUNTLETS 9
#define ITEM_GREAVES   10
#define ITEM_RING      11
#define ITEM_AMULET    12
#define ITEM_COUNT     12

// Affixes
#define AFX_DMG   1
#define AFX_SPD   2
#define AFX_ARMOR 3
#define AFX_HP    4
#define AFX_LEECH 5
#define AFX_MOVE  6
#define AFX_CRIT  7
#define AFX_COUNT 7

string Item_BaseName(float b)
{
	switch (b)
	{
	case ITEM_CLEAVER: return "Cleaver";
	case ITEM_LONGSWORD: return "Longsword";
	case ITEM_WARAXE: return "War Axe";
	case ITEM_MACE: return "Mace";
	case ITEM_STAFF: return "Rune Staff";
	case ITEM_DAGGERS: return "Twin Daggers";
	case ITEM_HELM: return "Iron Helm";
	case ITEM_HAUBERK: return "Hauberk";
	case ITEM_GAUNTLETS: return "Gauntlets";
	case ITEM_GREAVES: return "Greaves";
	case ITEM_RING: return "Ring";
	case ITEM_AMULET: return "Amulet";
	}
	return "Thing";
}

float Item_BaseKind(float b)
{
	if (b <= ITEM_DAGGERS) return SLOT_WEAPON;
	if (b == ITEM_HELM) return SLOT_HEAD;
	if (b == ITEM_HAUBERK) return SLOT_CHEST;
	if (b == ITEM_GAUNTLETS) return SLOT_HANDS;
	if (b == ITEM_GREAVES) return SLOT_FEET;
	if (b == ITEM_RING) return SLOT_RING;
	return SLOT_AMULET;
}

// Grid size: [width, height]
vector Item_BaseSize(float b)
{
	switch (b)
	{
	case ITEM_WARAXE: return '2 3 0';
	case ITEM_STAFF: return '1 4 0';
	case ITEM_DAGGERS: return '1 2 0';
	case ITEM_HELM: return '2 2 0';
	case ITEM_HAUBERK: return '2 3 0';
	case ITEM_GAUNTLETS: return '2 2 0';
	case ITEM_GREAVES: return '2 2 0';
	case ITEM_RING: return '1 1 0';
	case ITEM_AMULET: return '1 1 0';
	}
	return '1 3 0';   // swords, cleaver, mace
}

// Weapons: [damage, speed %, reach]. Armour: [armour, 0, 0].
vector Item_BaseStats(float b)
{
	switch (b)
	{
	case ITEM_CLEAVER: return '34 0 84';
	case ITEM_LONGSWORD: return '30 15 90';
	case ITEM_WARAXE: return '44 -15 86';
	case ITEM_MACE: return '38 -5 80';
	case ITEM_STAFF: return '28 0 104';
	case ITEM_DAGGERS: return '20 30 72';
	case ITEM_HELM: return '1 0 0';
	case ITEM_HAUBERK: return '3 0 0';
	case ITEM_GAUNTLETS: return '1 0 0';
	case ITEM_GREAVES: return '1 0 0';
	}
	return '0 0 0';
}

string Item_Model(float kind, float base)
{
	if (kind == LOOT_GOLD || kind == LOOT_POTION)
		return "progs/lavaball.mdl";
	if (base >= ITEM_HELM && base <= ITEM_GREAVES)
		return "progs/armor.mdl";
	return "progs/backpack.mdl";
}

// ---------------------------------------------------------------------------
// Affixes
// ---------------------------------------------------------------------------

string Affix_Prefix(float a)
{
	if (a == AFX_DMG) return "Cruel";
	if (a == AFX_SPD) return "Swift";
	if (a == AFX_ARMOR) return "Sturdy";
	return "";
}

string Affix_Suffix(float a)
{
	if (a == AFX_HP) return "of Vigor";
	if (a == AFX_LEECH) return "of Leeching";
	if (a == AFX_MOVE) return "of the Fox";
	if (a == AFX_CRIT) return "of Precision";
	return "";
}

// Roll an affix and add it to the item. mult scales the roll (Accursed = 1.5).
void Item_AddAffix(entity it, float a, float mult)
{
	float r = random();
	if (a == AFX_DMG)   it.af_dmg   += rint((10 + r * 20) * mult);
	if (a == AFX_SPD)   it.af_spd   += rint((8 + r * 12) * mult);
	if (a == AFX_ARMOR) it.af_armor += rint((1 + r * 2) * mult);
	if (a == AFX_HP)    it.af_hp    += rint((10 + r * 30) * mult);
	if (a == AFX_LEECH) it.af_leech += rint((3 + r * 5) * mult);
	if (a == AFX_MOVE)  it.af_move  += rint((5 + r * 7) * mult);
	if (a == AFX_CRIT)  it.af_crit  += rint((4 + r * 6) * mult);
}

string Signed(float v)
{
	return (v >= 0) ? strcat("+", ftos(v)) : ftos(v);
}

// Builds the item's name and tooltip text from its stats.
void Item_BuildText(entity it, string prefix, string suffix, string curse)
{
	string n = Item_BaseName(it.it_base);
	if (prefix != "") n = strcat(prefix, " ", n);
	if (suffix != "") n = strcat(n, " ", suffix);
	if (it.it_rarity == RARITY_ACCURSED) n = strcat("Accursed ", n);
	it.netname = n;

	string d = "";
	if (it.it_kind == SLOT_WEAPON)
	{
		d = strcat("Damage ", ftos(it.it_dmg), "\n");
		if (it.it_spd) d = strcat(d, "Speed ", Signed(it.it_spd), "%\n");
		d = strcat(d, "Reach ", ftos(it.it_reach), "\n");
	}
	else if (it.it_dmg)
		d = strcat("Armour ", ftos(it.it_dmg), "\n");

	if (it.af_dmg)   d = strcat(d, Signed(it.af_dmg), "% damage\n");
	if (it.af_spd)   d = strcat(d, Signed(it.af_spd), "% attack speed\n");
	if (it.af_armor) d = strcat(d, Signed(it.af_armor), " armour\n");
	if (it.af_hp)    d = strcat(d, Signed(it.af_hp), " health\n");
	if (it.af_leech) d = strcat(d, Signed(it.af_leech), "% life steal\n");
	if (it.af_move)  d = strcat(d, Signed(it.af_move), "% move speed\n");
	if (it.af_crit)  d = strcat(d, Signed(it.af_crit), "% critical chance\n");
	if (curse != "") d = strcat(d, "Curse: ", curse, "\n");

	if (it.it_kind == SLOT_WEAPON) d = strcat(d, "Weapon");
	else if (it.it_kind == SLOT_RING) d = strcat(d, "Ring");
	else if (it.it_kind == SLOT_AMULET) d = strcat(d, "Amulet");
	else d = strcat(d, "Armour");
	it.it_desc = d;
}

// Make a new item (not yet on the ground or in a pack).
entity Item_Create(float base, float rarity)
{
	entity it = spawn();
	it.classname = "newitem";
	it.it_base = base;
	it.it_rarity = rarity;
	it.it_kind = Item_BaseKind(base);
	vector sz = Item_BaseSize(base);
	it.it_w = sz_x;
	it.it_h = sz_y;
	vector st = Item_BaseStats(base);
	it.it_dmg = st_x;
	it.it_spd = st_y;
	it.it_reach = st_z;

	// Common weapons and armour vary a little.
	if (it.it_kind == SLOT_WEAPON)
		it.it_dmg = rint(it.it_dmg * (0.9 + random() * 0.2));
	else if (it.it_dmg && random() < 0.3)
		it.it_dmg = it.it_dmg + 1;

	// Rings and amulets are never plain.
	if ((it.it_kind == SLOT_RING || it.it_kind == SLOT_AMULET) && rarity == RARITY_COMMON)
		it.it_rarity = rarity = RARITY_ENCHANTED;

	string prefix = "", suffix = "", curse = "";
	float n = 0, mult = 1;
	if (rarity == RARITY_ENCHANTED)
		n = (random() < 0.5) ? 1 : 2;
	else if (rarity == RARITY_ACCURSED)
	{
		n = (random() < 0.5) ? 3 : 4;
		mult = 1.5;
	}

	float i, used = 0;
	for (i = 0; i < n; i++)
	{
		float a = 1 + floor(random() * AFX_COUNT);
		float bit = pow(2, a);
		if (used & bit)
		{
			i--;        // don't roll the same affix twice: roll again
			continue;
		}
		used = used | bit;
		Item_AddAffix(it, a, mult);
		if (prefix == "" && Affix_Prefix(a) != "") prefix = Affix_Prefix(a);
		if (suffix == "" && Affix_Suffix(a) != "") suffix = Affix_Suffix(a);
	}

	// The Accursed tier is the eldritch twist: the best gear corrupts you.
	// The tooltip lists the boons first and the curse on its own line, so the
	// text is built before the curse is taken off the stats.
	float c = random();
	if (rarity == RARITY_ACCURSED)
	{
		if (c < 0.34)      curse = "-25 health";
		else if (c < 0.67) curse = "-12% move speed";
		else               curse = "-2 armour";
	}
	Item_BuildText(it, prefix, suffix, curse);
	if (rarity == RARITY_ACCURSED)
	{
		if (c < 0.34)      it.af_hp -= 25;
		else if (c < 0.67) it.af_move -= 12;
		else               it.af_armor -= 2;
	}
	return it;
}

// ---------------------------------------------------------------------------
// Inventory
// ---------------------------------------------------------------------------

entity Inv_Equipped(entity p, float slot)
{
	entity e;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.owner == p && e.it_equip == slot)
			return e;
	return world;
}

float Inv_Fits(entity p, float gx, float gy, float w, float h, entity ignore)
{
	if (gx < 0 || gy < 0 || gx + w > INV_W || gy + h > INV_H)
		return FALSE;
	entity e;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
	{
		if (e.owner != p || e == ignore || e.it_equip)
			continue;
		if (gx < e.it_gx + e.it_w && e.it_gx < gx + w && gy < e.it_gy + e.it_h && e.it_gy < gy + h)
			return FALSE;
	}
	return TRUE;
}

// Find the first free spot in the grid (column by column, like Diablo 2).
float Inv_Place(entity p, entity it)
{
	float gx, gy;
	for (gx = 0; gx < INV_W; gx++)
		for (gy = 0; gy < INV_H; gy++)
			if (Inv_Fits(p, gx, gy, it.it_w, it.it_h, it))
			{
				it.it_gx = gx;
				it.it_gy = gy;
				return TRUE;
			}
	return FALSE;
}

// Work out the player's real stats from class + everything equipped.
void Player_RecalcStats(entity p)
{
	float c = p.qdc_class;
	float sdmg = 0, sspd = 0, shp = 0, sarm = 0, sleech = 0, smove = 0, scrit = 0;
	entity e;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
	{
		if (e.owner != p || !e.it_equip)
			continue;
		sdmg += e.af_dmg;
		sspd += e.af_spd;
		shp += e.af_hp;
		sarm += e.af_armor;
		if (e.it_kind != SLOT_WEAPON)
			sarm += e.it_dmg;   // armour pieces keep their armour value in it_dmg
		sleech += e.af_leech;
		smove += e.af_move;
		scrit += e.af_crit;
	}

	entity w = Inv_Equipped(p, SLOT_WEAPON);
	float wdmg = w ? w.it_dmg : 12;       // bare fists
	float wspd = w ? w.it_spd : 0;
	float wreach = w ? w.it_reach : 70;

	p.st_dmg = wdmg * Class_Damage(c) * (1 + sdmg / 100);
	p.st_swingtime = max(0.18, autocvar_qdc_swing_time * Class_SwingTime(c) / (1 + (wspd + sspd) / 100));
	p.st_reach = wreach + Class_Reach(c);
	p.st_armor = max(0, Class_Armor(c) + sarm);
	p.st_leech = max(0, Class_Leech(c) + sleech);
	p.st_crit = autocvar_qdc_crit_chance + (Class_Crit(c) + scrit) / 100;
	p.st_move = max(40, autocvar_qdc_movespeed * Class_Move(c) * (1 + smove / 100));

	float newmax = max(20, Class_Health(c) + shp);
	p.max_health = newmax;
	if (p.health > newmax)
		p.health = newmax;
	p.qdc_maxhp = newmax;
	p.qdc_movespeed = p.st_move;
}

// Send this player's whole inventory to their screen (only when it changes).
void Inv_Send(entity p)
{
	if (clienttype(p) != CLIENTTYPE_REAL)
		return;
	entity e;
	float count = 0;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.owner == p)
			count++;

	WriteByte(MSG_MULTICAST, SVC_CGAMEPACKET);
	WriteByte(MSG_MULTICAST, 1);   // event 1: inventory
	WriteByte(MSG_MULTICAST, count);
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
	{
		if (e.owner != p)
			continue;
		WriteShort(MSG_MULTICAST, num_for_edict(e));
		WriteByte(MSG_MULTICAST, e.it_base);
		WriteByte(MSG_MULTICAST, e.it_rarity);
		WriteByte(MSG_MULTICAST, e.it_gx);
		WriteByte(MSG_MULTICAST, e.it_gy);
		WriteByte(MSG_MULTICAST, e.it_w);
		WriteByte(MSG_MULTICAST, e.it_h);
		WriteByte(MSG_MULTICAST, e.it_equip);
		WriteString(MSG_MULTICAST, e.netname);
		WriteString(MSG_MULTICAST, e.it_desc);
	}

	string s = strcat(Class_Name(p.qdc_class), "\n");
	s = strcat(s, "Damage ", ftos(rint(p.st_dmg * 0.8)), "-", ftos(rint(p.st_dmg * 1.2)));
	s = strcat(s, "  (heavy x", sprintf("%.1f", autocvar_qdc_heavy_mult), ")\n");
	s = strcat(s, "Swing every ", sprintf("%.2f", p.st_swingtime), "s\n");
	s = strcat(s, "Reach ", ftos(rint(p.st_reach)), "   Armour ", ftos(p.st_armor), "\n");
	s = strcat(s, "Health ", ftos(p.max_health), "   Speed ", ftos(rint(p.st_move)), "\n");
	s = strcat(s, "Life steal ", ftos(p.st_leech), "%   Crit ", ftos(rint(p.st_crit * 100)), "%");
	WriteString(MSG_MULTICAST, s);

	msg_entity = p;
	multicast('0 0 0', MULTICAST_ONE_R);
}

void Inv_Changed(entity p)
{
	Player_RecalcStats(p);
	Inv_Send(p);
}

// Put an item straight into a pack (or equip it if asked). FALSE if no room.
float Inv_Give(entity p, entity it, float equip)
{
	it.owner = p;
	it.classname = "invitem";
	it.it_equip = 0;
	if (equip)
		it.it_equip = (it.it_kind == SLOT_RING) ? SLOT_RING : it.it_kind;
	else if (!Inv_Place(p, it))
	{
		it.classname = "newitem";
		it.owner = world;
		return FALSE;
	}
	it.solid = SOLID_NOT;
	it.movetype = MOVETYPE_NONE;
	it.touch = SUB_Null;
	it.think = SUB_Null;
	it.nextthink = 0;
	setmodel(it, "");
	setsize(it, '0 0 0', '0 0 0');
	// Stop sending it to the client code as ground loot, so its label goes away
	it.SendEntity = __NULL__;
	it.SendFlags = 0;
	return TRUE;
}

// ---------------------------------------------------------------------------
// Loot on the ground. These are sent to the client code (CSQC), which draws
// them with a coloured name label you can click.
// ---------------------------------------------------------------------------

float Loot_Send(entity to, float sendflags)
{
	if (self.classname != "loot")
		return FALSE;
	WriteByte(MSG_ENTITY, 1);   // entity type 1: loot
	WriteCoord(MSG_ENTITY, self.origin_x);
	WriteCoord(MSG_ENTITY, self.origin_y);
	WriteCoord(MSG_ENTITY, self.origin_z);
	WriteByte(MSG_ENTITY, self.loot_kind);
	WriteByte(MSG_ENTITY, self.it_base);
	WriteByte(MSG_ENTITY, self.it_rarity);
	if (self.loot_kind == LOOT_GOLD)
		WriteString(MSG_ENTITY, strcat(ftos(self.loot_amount), " Gold"));
	else if (self.loot_kind == LOOT_POTION)
		WriteString(MSG_ENTITY, "Healing Potion");
	else
		WriteString(MSG_ENTITY, self.netname);
	return TRUE;
}

void Loot_Touch()
{
	if (other.classname != "player" || other.health <= 0)
		return;
	if (other == self.owner && time < self.attack_finished)
		return;   // you just dropped it

	if (self.loot_kind == LOOT_GOLD)
	{
		other.qdc_gold += self.loot_amount;
		sound(other, CHAN_ITEM, "weapons/lock4.wav", 1, ATTN_NORM);
		remove(self);
		return;
	}
	if (self.loot_kind == LOOT_POTION)
	{
		if (other.qdc_potions >= 6)
			return;
		other.qdc_potions += 1;
		sound(other, CHAN_ITEM, "items/itembk2.wav", 1, ATTN_NORM);
		remove(self);
		return;
	}

	entity p = other;
	if (!Inv_Give(p, self, FALSE))
	{
		if (time > p.pain_finished + 1)
			centerprint(p, "Your pack is full\n(press I to open it)");
		return;
	}
	sound(p, CHAN_ITEM, "weapons/lock4.wav", 1, ATTN_NORM);
	if (self.it_rarity == RARITY_ACCURSED)
		sound(p, CHAN_AUTO, "items/protect.wav", 0.6, ATTN_NORM);
	sprint(p, strcat("Picked up ", self.netname, "\n"));
	Inv_Changed(p);
}

// Put an entity on the floor as loot.
void Loot_Place(entity l, vector org)
{
	l.classname = "loot";
	l.owner = world;
	l.it_equip = 0;
	setmodel(l, Item_Model(l.loot_kind, l.it_base));
	setsize(l, '-14 -14 0', '14 14 24');
	setorigin(l, org);
	l.solid = SOLID_TRIGGER;
	l.movetype = MOVETYPE_NONE;
	l.touch = Loot_Touch;
	l.SendEntity = Loot_Send;
	l.SendFlags = 1;

	// Settle onto the floor.
	entity oself = self;
	self = l;
	droptofloor();
	self = oself;
	l.SendFlags = 1;
}

void Loot_Spawn(float kind, vector org, float amount)
{
	entity l = spawn();
	l.loot_kind = kind;
	l.loot_amount = amount;
	Loot_Place(l, org);
}

// Roll what an enemy drops when it dies.
void Loot_EnemyDrop(vector org)
{
	vector spread;
	if (random() < 0.55)
	{
		spread = [crandom() * 28, crandom() * 28, 8];
		Loot_Spawn(LOOT_GOLD, org + spread, 5 + floor(random() * 21));
	}
	if (random() < 0.15)
	{
		spread = [crandom() * 28, crandom() * 28, 8];
		Loot_Spawn(LOOT_POTION, org + spread, 1);
	}
	if (random() < 0.30)
	{
		float r = random();
		float rarity = RARITY_COMMON;
		if (r < 0.08) rarity = RARITY_ACCURSED;
		else if (r < 0.40) rarity = RARITY_ENCHANTED;
		entity it = Item_Create(1 + floor(random() * ITEM_COUNT), rarity);
		it.loot_kind = LOOT_ITEM;
		Loot_Place(it, org + [crandom() * 20, crandom() * 20, 8]);
		if (rarity == RARITY_ACCURSED)
			particle(it.origin, '0 0 4', 145, 60);   // a purple puff for the good stuff
	}
}

// ---------------------------------------------------------------------------
// Things the player asks for from the inventory screen
// ---------------------------------------------------------------------------

void Inv_Use(entity p, entity it)
{
	if (it.it_equip)
	{
		// Unequip into the grid.
		float was = it.it_equip;
		it.it_equip = 0;
		if (!Inv_Place(p, it))
		{
			it.it_equip = was;
			sprint(p, "No room in your pack\n");
			return;
		}
	}
	else
	{
		float slot = it.it_kind;
		if (slot == SLOT_RING && Inv_Equipped(p, SLOT_RING) && !Inv_Equipped(p, SLOT_RING2))
			slot = SLOT_RING2;
		entity old = Inv_Equipped(p, slot);
		float ox = it.it_gx, oy = it.it_gy;
		it.it_equip = slot;
		if (old)
		{
			old.it_equip = 0;
			// Try the spot the new item came from first, then anywhere.
			if (Inv_Fits(p, ox, oy, old.it_w, old.it_h, old))
			{
				old.it_gx = ox;
				old.it_gy = oy;
			}
			else if (!Inv_Place(p, old))
			{
				old.it_equip = slot;
				it.it_equip = 0;
				sprint(p, "No room in your pack to swap\n");
				return;
			}
		}
		sound(p, CHAN_ITEM, "weapons/lock4.wav", 0.7, ATTN_NORM);
	}
	Inv_Changed(p);
}

void Inv_Drop(entity p, entity it)
{
	makevectors([0, p.angles_y, 0]);
	it.attack_finished = time + 1.5;   // don't instantly pick it back up
	it.loot_kind = LOOT_ITEM;
	Loot_Place(it, p.origin + v_forward * 40 + '0 0 8');
	it.owner = p;
	Inv_Changed(p);
}

void Player_DrinkPotion(entity p)
{
	if (p.health <= 0 || p.qdc_potions <= 0 || time < p.potion_time)
		return;
	if (p.health >= p.max_health)
	{
		sprint(p, "You're already at full health\n");
		return;
	}
	p.qdc_potions -= 1;
	p.potion_time = time + 1;
	p.health = min(p.max_health, p.health + 60);
	sound(p, CHAN_ITEM, "items/health1.wav", 1, ATTN_NORM);
	particle(p.origin, '0 0 3', 73, 40);
}

// Starting weapon for each class, already in hand.
void Class_GiveStarter(entity p)
{
	if (Inv_Equipped(p, SLOT_WEAPON))
		return;
	float b = ITEM_CLEAVER;
	if (p.qdc_class == CLASS_WARDEN) b = ITEM_WARAXE;
	else if (p.qdc_class == CLASS_HEXBLADE) b = ITEM_LONGSWORD;
	else if (p.qdc_class == CLASS_VOIDCALLER) b = ITEM_STAFF;
	else if (p.qdc_class == CLASS_STALKER) b = ITEM_DAGGERS;
	entity it = Item_Create(b, RARITY_COMMON);
	vector st = Item_BaseStats(b);
	it.it_dmg = st_x;   // starters always have the plain base damage
	Item_BuildText(it, "", "", "");
	Inv_Give(p, it, TRUE);
}

void Player_SetClass(entity p, float c)
{
	if (c < CLASS_WARDEN || c > CLASS_STALKER)
		return;
	if (p.in_dungeon)
	{
		sprint(p, "You can only change class in the village\n");
		return;
	}
	if (p.qdc_class == c)
		return;
	p.qdc_class = c;
	p.qdc_classstat = c;
	Class_ApplyLook(p);
	Class_GiveStarter(p);
	Player_RecalcStats(p);
	p.health = p.max_health;
	Inv_Send(p);
	sound(p, CHAN_AUTO, "items/protect.wav", 1, ATTN_NORM);
	particle(p.origin, '0 0 4', 15, 80);
	centerprint(p, strcat("You are a ", Class_Name(c), "\nWalk through the portal to enter the crypt"));
}

// Client console commands ("cmd ...") sent by the client code.
void SV_ParseClientCommand(string cmd)
{
	float n = tokenize(cmd);
	string c = argv(0);
	if (c == "qdc_use" || c == "qdc_drop")
	{
		entity it = edict_num(stof(argv(1)));
		if (it.classname != "invitem" || it.owner != self || self.health <= 0)
			return;
		if (c == "qdc_use")
			Inv_Use(self, it);
		else
			Inv_Drop(self, it);
		return;
	}
	if (c == "qdc_class")
	{
		Player_SetClass(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_drink")
	{
		Player_DrinkPotion(self);
		return;
	}
	if (c == "qdc_sendinv")
	{
		Inv_Send(self);
		return;
	}
	clientcommand(self, cmd);
}
