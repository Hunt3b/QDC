entity Set_Create(float l);
// items.qc
// Loot and inventory, following the Diablo 2 model from the design doc:
//   - random base items with random magic affixes and rarity tiers
//   - a 10 x 4 grid inventory where bigger items take more room
//   - equipment slots: weapon, head, chest, hands, feet, two rings, amulet
//   - gold and healing potions (drink with 1 or Q)
//   - found weapons (grenade launcher and friends) in their own slot, right click to fire
//   - drops are shared: one item on the floor, first to click it gets it.
//     Gold, medkits and ammunition are picked up by walking near them
//   - gems go into sockets for good
//
// Rarity tiers: Common (white), Enchanted (blue, 1-2 affixes), Accursed
// (purple, 3-4 strong affixes plus one drawback) and Legendary (gold: one of
// a kind, each with a power of its own, see legends.qc).

// Melee heroes can hold a one-handed weapon in each hand, or one big one.

// (what each base item is: itemids.qc)

#define POT_MAX 6          // medkits you can carry with nothing to hang them on

#define CURSE_HEALTH 12
#define CURSE_MOVE 6
#define CURSE_ARMOUR 1

// Affixes: shared/runewords.qc
void Clock_Set(float h);      // clock.qc

void Team_Print(string s);
string Leg_Name(float l);
void Tower_Skip(float n);       // tower.qc
void Flesh_Weapon(entity p, float k, float grade, string whose);
float Made_Bite(entity by);     // crake.qc
float Set_Of(float l);        // sets.qc
string Set_Piece(float l);
string Set_Lines(entity it);
void Set_Stats(entity p);
void Set_Reword(entity p);
entity Set_Find(float s);
void Set_Announce(entity it);
void Set_Drop(vector org, float s);
float Set_Here();
float Set_Home();
void Set_Kill(entity p);
void Set_Frame();
.float ch_set, light_time2, set_burn;
string Power_Text(float p, float launcher);
string Power_Prefix(float p);
string Leg_Power(float l);
float Leg_Bits(float l);
entity Leg_Create(float l);
entity Leg_Random();
entity Leg_May();
void Loot_Piece(vector org, float rank);
void Item_BuildText(entity it, string prefix, string suffix);

float Word_Match(entity it);     // forge.qc
void Word_Make(entity p, entity it);
void Word_Add(entity it);
string Word_Bonus(entity it);
void Word_Read(entity page);
void Word_Drop(vector org);
float word_leg, word_rune;    // what the runewords a hero wears do, added up by Word_Add
#define RARITY_WORD 6         // only on the screen: a runeword has a colour of its own
float Rarity_Shown(entity it) { return it.it_word ? RARITY_WORD : it.it_rarity; }
entity Inv_Equipped(entity p, float slot);
void Sheet_Send(entity p);      // sheet.qc
string Item_BaseName(float b)
{
	switch (b)
	{
	case ITEM_CLEAVER: return "Cleaver";
	case ITEM_LONGSWORD: return "Longsword";
	case ITEM_WARAXE: return "War Axe";
	case ITEM_MACE: return "Mace";
	case ITEM_STAFF: return "Rune Staff";
	case ITEM_BOLTCASTER: return "Bolt Caster";
	case ITEM_HELM: return "Combat Helmet";
	case ITEM_HAUBERK: return "Flak Vest";
	case ITEM_GAUNTLETS: return "Combat Gloves";
	case ITEM_GREAVES: return "Combat Boots";
	case ITEM_RING: return "Iron Band";
	case ITEM_AMULET: return "Relic";
	case ITEM_HELLBLADE: return "Hellblade";
	case ITEM_STORMROD: return "Storm Rod";
	case ITEM_REPEATER: return "Repeater";
	case ITEM_GRENADES: return "Grenade Launcher";
	case ITEM_NAILGUN: return "Nailgun";
	case ITEM_ROCKETS: return "Rocket Launcher";
	case ITEM_RUBY: return "Fire Rune";
	case ITEM_SAPPHIRE: return "Frost Rune";
	case ITEM_EMERALD: return "Venom Rune";
	case ITEM_TOPAZ: return "Storm Rune";
	case ITEM_AMETHYST: return "Blood Rune";
	case ITEM_DIAMOND: return "Iron Rune";
	case ITEM_BELT: return "Webbing Belt";
	case ITEM_RUNEAXE: return "Skarhold Axe";
	case ITEM_RUNESWORD: return "Grave-Kin Sword";
	case ITEM_RUNESTAFF: return "Whale-Rib Staff";
	case ITEM_WHALEBOW: return "Whaler's Bow";
	case ITEM_TALISMAN: return "Bone Talisman";
	case ITEM_PELT: return "White Pelt";
	}
	return "Thing";
}

// Each class fights with its own weapons. 0 = anyone can use it.
float Item_ForClass(float b)
{
	switch (b)
	{
	case ITEM_CLEAVER:
	case ITEM_WARAXE:
	case ITEM_RUNEAXE:
	case ITEM_MACE: return CLASS_WARDEN;
	case ITEM_LONGSWORD:
	case ITEM_RUNESWORD:
	case ITEM_HELLBLADE: return CLASS_HEXBLADE;
	case ITEM_STAFF:
	case ITEM_RUNESTAFF:
	case ITEM_STORMROD: return CLASS_VOIDCALLER;
	case ITEM_BOLTCASTER:
	case ITEM_WHALEBOW:
	case ITEM_REPEATER: return CLASS_STALKER;
	}
	return 0;
}

float Item_OneHanded(float b) { return (b == ITEM_CLEAVER || b == ITEM_MACE || b == ITEM_LONGSWORD); }

float Item_BaseKind(float b)
{
	if (b == ITEM_BELT) return SLOT_BELT;
	if (b == ITEM_TALISMAN) return SLOT_AMULET;
	if (b == ITEM_PELT) return SLOT_CHEST;
	if (b >= ITEM_RUNEAXE) return SLOT_WEAPON;
	if (IS_GEM(b)) return SLOT_GEM;
	if (b >= ITEM_GRENADES) return SLOT_FOUND;
	if (b <= ITEM_BOLTCASTER || b >= ITEM_HELLBLADE) return SLOT_WEAPON;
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
	if (IS_GEM(b))
		return '1 1 0';
	switch (b)
	{
	case ITEM_RUNEAXE:
	case ITEM_PELT:
	case ITEM_WARAXE: return '2 3 0';
	case ITEM_RUNESWORD:
	case ITEM_RUNESTAFF:
	case ITEM_STAFF: return '1 4 0';
	case ITEM_WHALEBOW:
	case ITEM_BOLTCASTER: return '2 2 0';
	case ITEM_REPEATER: return '2 2 0';
	case ITEM_HELLBLADE: return '1 4 0';
	case ITEM_STORMROD: return '1 3 0';
	case ITEM_GRENADES: return '3 2 0';
	case ITEM_NAILGUN: return '3 2 0';
	case ITEM_ROCKETS: return '4 2 0';
	case ITEM_HELM: return '2 2 0';
	case ITEM_HAUBERK: return '2 3 0';
	case ITEM_GAUNTLETS: return '2 2 0';
	case ITEM_GREAVES: return '2 2 0';
	case ITEM_RING: return '1 1 0';
	case ITEM_TALISMAN:
	case ITEM_AMULET: return '1 1 0';
	case ITEM_BELT: return '2 1 0';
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
	case ITEM_HELLBLADE: return '46 -20 100';
	case ITEM_STAFF: return '30 0 300';
	case ITEM_STORMROD: return '23 25 270';
	case ITEM_BOLTCASTER: return '25 0 420';
	case ITEM_REPEATER: return '17 35 380';
	case ITEM_GRENADES: return '80 0 0';
	case ITEM_NAILGUN: return '13 0 0';
	case ITEM_ROCKETS: return '100 0 0';
	case ITEM_HELM: return '1 0 0';
	case ITEM_HAUBERK: return '3 0 0';
	case ITEM_GAUNTLETS: return '1 0 0';
	case ITEM_GREAVES: return '1 0 0';
	case ITEM_BELT: return '1 0 0';
	case ITEM_RUNEAXE: return '42 -10 90';
	case ITEM_RUNESWORD: return '43 -14 98';
	case ITEM_RUNESTAFF: return '27 8 290';
	case ITEM_WHALEBOW: return '26 -4 440';
	case ITEM_PELT: return '3 0 0';
	}
	return '0 0 0';
}

// Only gives the loot a size: what it looks like is up to csqc/ents.qc.
string Item_Model(float kind, float base)
{
	if (kind == LOOT_GOLD || kind == LOOT_POTION)
		return "progs/lavaball.mdl";
	if ((base >= ITEM_HELM && base <= ITEM_GREAVES) || base == ITEM_BELT || base == ITEM_PELT)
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
	if (a == AFX_SPLIT) return "Forked";
	if (a == AFX_FIRE) return "Burning";
	if (a == AFX_COLD) return "Frozen";
	if (a == AFX_POIS) return "Venomous";
	if (a == AFX_THORN) return "Barbed";
	return "";
}

string Affix_Suffix(float a)
{
	if (a == AFX_HP) return "of Vigor";
	if (a == AFX_LEECH) return "of Leeching";
	if (a == AFX_MOVE) return "of the Fox";
	if (a == AFX_CRIT) return "of Precision";
	if (a == AFX_EXPLODE) return "of Detonation";
	if (a == AFX_CHAIN) return "of Storms";
	if (a == AFX_GRAFT) return "of the Surgeon";
	if (a == AFX_STAM) return "of Long Breath";
	if (a == AFX_FEAST) return "of Feasting";
	if (a == AFX_RFIRE) return "of the Salamander";
	if (a == AFX_RCOLD) return "of the Hearth";
	if (a == AFX_RPOIS) return "of the Leech Doctor";
	if (a == AFX_RSTORM) return "of the Lightning Rod";
	if (a == AFX_RALL) return "of the Four Winds";
	return "";
}

// Weapons are for hurting, armour is for staying alive. What an affix is worth
// on this kind of thing, 0 = it never rolls there.
float Affix_Fits(float kind, float a)
{
	if (kind == SLOT_WEAPON || kind == SLOT_FOUND)
		return a < AFX_RFIRE;
	if (a == AFX_RALL)
		return kind == SLOT_RING || kind == SLOT_AMULET;
	switch (a)
	{
	case AFX_EXPLODE: case AFX_CHAIN: case AFX_SPLIT:
		return 0;
	case AFX_FIRE: case AFX_COLD: case AFX_POIS:
		return (kind == SLOT_RING || kind == SLOT_AMULET) ? 0.6 : 0;
	case AFX_DMG: case AFX_LEECH:
		return (kind == SLOT_RING || kind == SLOT_AMULET) ? 0.7 : 0;
	case AFX_SPD: case AFX_CRIT:
		return (kind == SLOT_RING || kind == SLOT_AMULET || kind == SLOT_HANDS) ? 0.7 : 0;
	case AFX_HP: case AFX_STAM: case AFX_FEAST:
		return (kind == SLOT_BELT) ? 1.35 : 1;         // it holds you together
	}
	return 1;
}

// How hard plain iron hits, for loot this good. It grows faster than anything
// that is written on it, so a new weapon is always worth picking up.
float Iron(float ipow) { return ipow * (1 + (ipow - 1) * 0.43); }

// How heavy a weapon is before anything is written on it. Plain iron is as good as a
// purple thing's, and has the most room for gems; a blue one is lighter than either.
#define FORGE_WIDE 0.16
float Forge_Low(float rarity) { return (rarity == RARITY_ENCHANTED) ? 0.86 : 1; }

// Roll an affix and add it to the item. mult scales the roll (Accursed = 1.5).
.entity trap_plate;
void Power_Cast(entity by, float p, vector at, float dmg);
void Power_Mine(entity by, vector to, float dmg);
void Item_AddAffix(entity it, float a, float mult)
{
	float r = random();
	mult = mult * Affix_Fits(it.it_kind, a);
	// Flat numbers grow with the loot. Percentages grow much more slowly,
	// because they multiply each other.
	float pc = mult * (1 + (item_power - 1) * 0.4);
	mult = mult * item_power;
	if (a == AFX_FIRE)  it.af_fire  += max(1, rint((2 + r * 2) * mult));
	if (a == AFX_COLD)  it.af_cold  += max(1, rint((1.5 + r * 2) * mult));
	if (a == AFX_POIS)  it.af_pois  += max(1, rint((2 + r * 2) * mult));
	if (a == AFX_DMG)   it.af_dmg   += max(1, rint((6 + r * 8) * pc));
	if (a == AFX_SPD)   it.af_spd   += max(1, rint((4 + r * 6) * pc));
	if (a == AFX_ARMOR) it.af_armor += rint((1 + r * 2) * mult);
	if (a == AFX_HP)    it.af_hp    += rint((8 + r * 17) * mult);
	if (a == AFX_LEECH) it.af_leech += max(0.5, rint((0.5 + r) * pc * 2) / 2);        // in halves
	if (a == AFX_MOVE)  it.af_move  += rint((4 + r * 6) * pc);
	if (a == AFX_CRIT)  it.af_crit  += max(1, rint((2 + r * 3) * pc));
	if (a == AFX_EXPLODE) it.af_explode += rint((14 + r * 14) * mult);
	if (a == AFX_CHAIN) it.af_chain += (mult > 1.6) ? 2 : 1;
	if (a == AFX_SPLIT) it.af_split += (mult > 1.6) ? 2 : 1;
	if (a == AFX_GRAFT) it.af_graft += 1;
	if (a == AFX_STAM)  it.af_stam  += rint((10 + r * 14) * pc);
	if (a == AFX_THORN) it.af_thorn += rint((6 + r * 8) * mult);
	if (a == AFX_FEAST) it.af_feast += max(1, rint((0.5 + r * 1.3) * mult));
	if (a == AFX_RFIRE) it.af_rfire += max(1, rint((8 + r * 10) * pc));
	if (a == AFX_RCOLD) it.af_rcold += max(1, rint((8 + r * 10) * pc));
	if (a == AFX_RPOIS) it.af_rpois += max(1, rint((8 + r * 10) * pc));
	if (a == AFX_RSTORM) it.af_rstorm += max(1, rint((8 + r * 10) * pc));
	if (a == AFX_RALL)  it.af_rall  += max(1, rint((3 + r * 4) * pc));
}

string Signed(float v)
{
	return (v >= 0) ? strcat("+", ftos(v)) : ftos(v);
}

// ---------------------------------------------------------------------------
// Gems. The same gem does something different in a weapon and in armour.
// ---------------------------------------------------------------------------

string Gem_Quality(float q) { return (q >= 4) ? "Perfect " : (q >= 3) ? "Flawless " : ((q <= 1) ? "Chipped " : ""); }

// What a gem adds, chipped / plain / flawless. A perfect one can't be found,
// only made: two gems that are alike become one that is better (Gem_Fuse).
float Gem_Value(float g, float q, float weapon)
{
	vector v = '0 0 0';
	if (weapon)
	{
		if (g == ITEM_RUBY) v = '2 5 12';
		if (g == ITEM_SAPPHIRE) v = '2 5 10';
		if (g == ITEM_EMERALD) v = '3 6 13';
		if (g == ITEM_TOPAZ) v = '5 9 14';
		if (g == ITEM_AMETHYST) v = '0.5 1 1.5';
		if (g == ITEM_DIAMOND) v = '8 14 22';
	}
	else
	{
		if (g == ITEM_RUBY) v = '14 26 44';
		if (g == ITEM_SAPPHIRE) v = '1 3 5';
		if (g == ITEM_EMERALD) v = '3 5 8';
		if (g == ITEM_TOPAZ) v = '1 2 4';
		if (g == ITEM_AMETHYST) v = '3 5 8';
		if (g == ITEM_DIAMOND) v = '2 4 6';
	}
	if (q >= 4)
		return (weapon && g == ITEM_AMETHYST) ? 2 : ceil(v_z * 1.5);
	return (q <= 1) ? v_x : ((q == 2) ? v_y : v_z);
}

// In armour, four of the six also keep out what they are made of.
float Gem_Resist(float g, float q)
{
	return (g <= ITEM_TOPAZ) ? ((q >= 4) ? 18 : ((q >= 3) ? 12 : ((q == 2) ? 8 : 4))) : 0;
}
string Gem_ResistText(float g, float q)
{
	string w = (g == ITEM_RUBY) ? "fire" : ((g == ITEM_SAPPHIRE) ? "cold" : ((g == ITEM_EMERALD) ? "poison" : "lightning"));
	return Gem_Resist(g, q) ? sprintf(", %g%% %s resistance", Gem_Resist(g, q), w) : "";
}

string Gem_Text(float g, float q, float weapon)
{
	string v = strcat("+", ftos(Gem_Value(g, q, weapon)));
	if (weapon)
	{
		if (g == ITEM_RUBY) return strcat(v, " fire damage, burns");
		if (g == ITEM_SAPPHIRE) return strcat(v, " cold damage, slows");
		if (g == ITEM_EMERALD) return strcat(v, " poison damage");
		if (g == ITEM_TOPAZ) return strcat(v, "% attack speed");
		if (g == ITEM_AMETHYST) return strcat(v, "% life steal");
		return strcat(v, "% damage");
	}
	string r = Gem_ResistText(g, q);
	if (g == ITEM_RUBY) return strcat(v, " health", r);
	if (g == ITEM_SAPPHIRE) return strcat(v, " armour", r);
	if (g == ITEM_EMERALD) return strcat(v, "% move speed", r);
	if (g == ITEM_TOPAZ) return strcat(v, "% critical chance", r);
	if (g == ITEM_AMETHYST) return strcat(v, "% damage");
	return strcat(v, "% attack speed");
}

float Item_CanSocket(entity it)
{
	return (it.it_kind == SLOT_WEAPON || it.it_kind == SLOT_HEAD || it.it_kind == SLOT_CHEST);
}

// How many medkits hang on this belt
float Belt_Room(entity it) { return (it.it_rarity >= RARITY_LEGENDARY) ? 4 : 2 + (it.it_rarity >= RARITY_ACCURSED); }
float Pot_Max(entity p)
{
	entity b = Inv_Equipped(p, SLOT_BELT);
	return b ? POT_MAX + Belt_Room(b) : POT_MAX;
}

float Item_GemCount(entity it) { return (it.it_g1 ? 1 : 0) + (it.it_g2 ? 1 : 0) + (it.it_g3 ? 1 : 0); }

entity Gem_Random(float luck);
void Loot_Drop(entity it, vector org);
entity Gem_Create(float g, float q)
{
	entity it = spawn();
	it.classname = "newitem";
	it.it_base = g;
	it.it_kind = SLOT_GEM;
	it.it_w = it.it_h = 1;
	it.it_dmg = q;
	it.it_rarity = (q >= 4) ? RARITY_ACCURSED : ((q >= 3) ? RARITY_ENCHANTED : RARITY_COMMON);
	it.loot_kind = LOOT_ITEM;
	Item_BuildText(it, "", "");
	return it;
}

// Monsters and urns leave fewer of the lowest than they would: the others are what is worth
// bending down for. (How many fewer: RUNE_CHIPPED in bounty.qc.)
void Gem_Drop(float luck, vector org)
{
	entity it = Gem_Random(luck);
	if (it.it_dmg <= 1 && random() > RUNE_CHIPPED)
		remove(it);
	else
		Loot_Drop(it, org);
}

entity Gem_Random(float luck)
{
	float r = random() + luck + run_num * 0.1;
	return Gem_Create(ITEM_RUBY + floor(random() * 6), (r > 1.15) ? 3 : ((r > 0.72) ? 2 : 1));
}

// ---------------------------------------------------------------------------

// What it would cost to buy. Vendors pay a fifth of this.
float Item_Value(entity it)
{
	float v;
	if (it.it_kind == SLOT_GEM)
		return (it.it_dmg >= 4) ? 1100 : (it.it_dmg >= 3) ? 480 : ((it.it_dmg == 2) ? 190 : 70);
	if (it.it_rarity == RARITY_EPIC) v = 3200;
	else if (it.it_rarity == RARITY_SET) v = 1800;
	else if (it.it_rarity == RARITY_LEGENDARY) v = 2200;
	else if (it.it_rarity == RARITY_ACCURSED) v = 620;
	else if (it.it_rarity == RARITY_ENCHANTED) v = 240;
	else v = 60;
	if (it.it_kind == SLOT_WEAPON || it.it_kind == SLOT_FOUND) v = v * 1.25;
	if (it.af_pow || it.it_rune) v += 260;
	if (it.it_word) v += 500 * (it.it_word % 10);
	v += (it.af_rfire + it.af_rcold + it.af_rpois + it.af_rstorm + it.af_rall * 4) * 5;
	v += (it.af_fire + it.af_cold + it.af_pois) * 8 + it.it_sock * 60 + it.af_graft * 200 + (it.it_flesh ? 150 : 0);
	return rint(v / 5) * 5;
}

// The best and worst this could have rolled, as in " [5 - 12]". The client
// draws it in grey, and compares only what stands before it.
string Rng_Text(float lo, float hi)
{
	lo = rint(lo);
	hi = rint(hi);
	return (lo == hi) ? "" : strcat(" [", ftos(lo), " - ", ftos(hi), "]");
}

// flat: health, armour and elements grow with the loot; percentages hardly do
// (Item_AddAffix has the same numbers).
string Rng(entity it, float a, float lo, float hi, float flat)
{
	float m = it.it_rmul * Affix_Fits(it.it_kind, a) * (flat ? it.it_ipow : 1 + (it.it_ipow - 1) * 0.4);
	return m ? Rng_Text(max(1, lo * m), max(1, hi * m)) : "";
}

// Life steal comes in halves.
string Rng_Half(entity it, float a, float lo, float hi)
{
	float m = it.it_rmul * Affix_Fits(it.it_kind, a) * (1 + (it.it_ipow - 1) * 0.4);
	lo = max(0.5, rint(lo * m * 2) / 2);
	hi = max(0.5, rint(hi * m * 2) / 2);
	return (!m || lo == hi) ? "" : strcat(" [", ftos(lo), " - ", ftos(hi), "]");
}

float Base_Damage(float b)
{
	vector v = Item_BaseStats(b);
	return v_x;
}

// ---------------------------------------------------------------------------
// The bonuses by number, for whatever has to go through all of them (the rune forge)
// ---------------------------------------------------------------------------
#define AFX_LISTED 22
// In the order in which they are written on an item
float Affix_Nth(float i)
{
	if (i < 3) return AFX_FIRE + i;
	if (i < 10) return AFX_DMG + i - 3;
	if (i < 18) return AFX_STAM + i - 10;
	return (i == 18) ? AFX_GRAFT : AFX_EXPLODE + i - 19;
}

float Affix_Get(entity it, float a)
{
	switch (a)
	{
	case AFX_DMG: return it.af_dmg;
	case AFX_SPD: return it.af_spd;
	case AFX_ARMOR: return it.af_armor;
	case AFX_HP: return it.af_hp;
	case AFX_LEECH: return it.af_leech;
	case AFX_MOVE: return it.af_move;
	case AFX_CRIT: return it.af_crit;
	case AFX_EXPLODE: return it.af_explode;
	case AFX_CHAIN: return it.af_chain;
	case AFX_SPLIT: return it.af_split;
	case AFX_FIRE: return it.af_fire;
	case AFX_COLD: return it.af_cold;
	case AFX_POIS: return it.af_pois;
	case AFX_GRAFT: return it.af_graft;
	case AFX_STAM: return it.af_stam;
	case AFX_THORN: return it.af_thorn;
	case AFX_FEAST: return it.af_feast;
	case AFX_RFIRE: return it.af_rfire;
	case AFX_RCOLD: return it.af_rcold;
	case AFX_RPOIS: return it.af_rpois;
	case AFX_RSTORM: return it.af_rstorm;
	case AFX_RALL: return it.af_rall;
	}
	return 0;
}

void Affix_Set(entity it, float a, float v)
{
	switch (a)
	{
	case AFX_DMG: it.af_dmg = v; break;
	case AFX_SPD: it.af_spd = v; break;
	case AFX_ARMOR: it.af_armor = v; break;
	case AFX_HP: it.af_hp = v; break;
	case AFX_LEECH: it.af_leech = v; break;
	case AFX_MOVE: it.af_move = v; break;
	case AFX_CRIT: it.af_crit = v; break;
	case AFX_EXPLODE: it.af_explode = v; break;
	case AFX_CHAIN: it.af_chain = v; break;
	case AFX_SPLIT: it.af_split = v; break;
	case AFX_FIRE: it.af_fire = v; break;
	case AFX_COLD: it.af_cold = v; break;
	case AFX_POIS: it.af_pois = v; break;
	case AFX_GRAFT: it.af_graft = v; break;
	case AFX_STAM: it.af_stam = v; break;
	case AFX_THORN: it.af_thorn = v; break;
	case AFX_FEAST: it.af_feast = v; break;
	case AFX_RFIRE: it.af_rfire = v; break;
	case AFX_RCOLD: it.af_rcold = v; break;
	case AFX_RPOIS: it.af_rpois = v; break;
	case AFX_RSTORM: it.af_rstorm = v; break;
	case AFX_RALL: it.af_rall = v; break;
	}
}

// The least and the most Item_AddAffix rolls, before anything is multiplied, and whether it
// grows with the loot as flat numbers do. '0 0 0': it has no such range.
vector Affix_Span(float a)
{
	switch (a)
	{
	case AFX_FIRE: case AFX_POIS: return '2 4 1';
	case AFX_COLD: return '1.5 3.5 1';
	case AFX_DMG: return '6 14 0';
	case AFX_SPD: case AFX_MOVE: return '4 10 0';
	case AFX_ARMOR: return '1 3 1';
	case AFX_HP: return '8 25 1';
	case AFX_LEECH: return '0.5 1.5 0';
	case AFX_CRIT: return '2 5 0';
	case AFX_STAM: return '10 24 0';
	case AFX_THORN: return '6 14 1';
	case AFX_FEAST: return '0.5 1.8 1';
	case AFX_RFIRE: case AFX_RCOLD: case AFX_RPOIS: case AFX_RSTORM: return '8 18 0';
	case AFX_RALL: return '3 7 0';
	case AFX_EXPLODE: return '14 28 1';
	}
	return '0 0 0';
}

string Affix_Range(entity it, float a)
{
	vector s = Affix_Span(a);
	if (a == AFX_LEECH)
		return Rng_Half(it, a, s_x, s_y);
	return s_y ? Rng(it, a, s_x, s_y, s_z) : "";
}

// The words around the number, "#" being where it goes
string Affix_Words(float a, float v)
{
	switch (a)
	{
	case AFX_FIRE: return "# fire damage, burns";
	case AFX_COLD: return "# cold damage, slows and freezes";
	case AFX_POIS: return "# poison damage, weakens";
	case AFX_DMG: return "#% damage";
	case AFX_SPD: return "#% attack speed";
	case AFX_ARMOR: return "# armour";
	case AFX_HP: return "# health";
	case AFX_LEECH: return "#% life steal";
	case AFX_MOVE: return "#% move speed";
	case AFX_CRIT: return "#% critical chance";
	case AFX_STAM: return "#% stamina";
	case AFX_THORN: return "+Whatever strikes you up close takes # damage";
	case AFX_FEAST: return "# health for every kill";
	case AFX_RFIRE: return "#% fire resistance";
	case AFX_RCOLD: return "#% cold resistance";
	case AFX_RPOIS: return "#% poison resistance";
	case AFX_RSTORM: return "#% lightning resistance";
	case AFX_RALL: return "#% to all four resistances";
	case AFX_GRAFT: return (v > 1) ? "+Your grafts are # grades better" : "+Your grafts are # grade better";
	case AFX_EXPLODE: return "+Every 3rd attack explodes for #";
	case AFX_CHAIN: return (v > 1) ? "+Lightning jumps # more times" : "+Lightning jumps # more time";
	case AFX_SPLIT: return (v > 1) ? "+Fires # more bolts, half as strong" : "+Fires # more bolt, half as strong";
	}
	return "";
}

// One line of an item's tooltip, or "" if it hasn't got this
string Affix_Line(entity it, float a)
{
	float v = Affix_Get(it, a);
	string w = Affix_Words(a, v);
	if (!v)
		return "";
	return strcat(strreplace("#", (substring(w, 0, 1) == "+") ? ftos(v) : Signed(v), w), Affix_Range(it, a), "\n");
}

// Writes the item's tooltip from its numbers. The client takes these lines
// apart again to compare two items (csqc/tips.qc): a line is told by its words,
// and the last number in it is what counts.
void Item_Describe(entity it)
{
	string d = "";
	float i, g, n;
	if (it.it_kind == SLOT_GEM)
	{
		d = strcat("In a weapon: ", Gem_Text(it.it_base, it.it_dmg, TRUE), "\n");
		d = strcat(d, "In armour: ", Gem_Text(it.it_base, it.it_dmg, FALSE), "\n");
		it.it_desc = strcat(d, "Click it, then click an item with an empty socket", (it.it_dmg < 4) ? "\nor another just like it, to make a better one" : "");
		return;
	}
	if (it.it_kind == SLOT_WEAPON)
	{
		d = strcat("Damage ", ftos(it.it_dmg), (it.it_ipow && !it.it_leg) ? Rng_Text(Base_Damage(it.it_base) * Forge_Low(it.it_rarity) * Iron(it.it_ipow), Base_Damage(it.it_base) * (Forge_Low(it.it_rarity) + FORGE_WIDE) * Iron(it.it_ipow)) : "", "\n");
		if (it.it_spd) d = strcat(d, "Speed ", Signed(it.it_spd), "%\n");
		d = strcat(d, "Reach ", ftos(it.it_reach), "\n");
	}
	else if (it.it_kind == SLOT_FOUND)
	{
		d = strcat("Damage ", ftos(it.it_dmg), "\n");
		d = strcat(d, (it.it_base == ITEM_NAILGUN) ? "Uses nails\n" : "Uses rockets\n");
		if (it.it_base != ITEM_NAILGUN) d = strcat(d, "+Breaks cracked walls\n");
	}
	else if (it.it_dmg)
		d = strcat("Armour ", ftos(it.it_dmg), (it.it_ipow && !it.it_leg) ? Rng_Text(Base_Damage(it.it_base), Base_Damage(it.it_base) + 1) : "", "\n");

	if (it.it_kind == SLOT_BELT) d = strcat(d, "+Room for ", ftos(Belt_Room(it)), " more medkits\n");
	for (i = 0; i < AFX_LISTED; i++)
	{
		n = Affix_Nth(i);
		if (n == AFX_GRAFT && it.it_flesh)      // (what is sewn into it stands before the strange ones)
			d = strcat(d, Affix_Line(it, AFX_GRAFT), strcat("*", Part_Name(it.it_flesh), " ", Grade_Name(it.it_fgrade), ": "), Flesh_Text(it.it_flesh, it.it_fgrade), "\n");
		else
			d = strcat(d, Affix_Line(it, n));
	}
	if (it.it_leg && Leg_Bits(it.it_leg)) d = strcat(d, "*", Leg_Power(it.it_leg), "\n");
	if (it.it_rune)  d = strcat(d, "*", Rune_Text(it.it_rune), "\n");
	if (it.af_pow)   d = strcat(d, "*", Power_Text(it.af_pow, it.it_kind == SLOT_FOUND), "\n");
	if (it.it_word)  d = strcat(d, "*", Word_Bonus(it), "\n*", strcat(Word_Power(floor(it.it_word / 10)), "\n"));
	if (it.it_curse) d = strcat(d, "Curse: ", (it.it_curse == 1) ? strcat("-", ftos(CURSE_HEALTH), " health") : ((it.it_curse == 2) ? strcat("-", ftos(CURSE_MOVE), "% move speed") : strcat("-", ftos(CURSE_ARMOUR), " armour")), "\n");

	for (i = 0; i < it.it_sock; i++)
	{
		g = (i == 0) ? it.it_g1 : ((i == 1) ? it.it_g2 : it.it_g3);
		if (g)
			d = strcat(d, "o ", strcat(Gem_Quality(g % 10), Item_BaseName(18 + floor(g / 10))), ": ", Gem_Text(18 + floor(g / 10), g % 10, it.it_kind == SLOT_WEAPON), "\n");
		else
			d = strcat(d, "o Empty socket\n");
	}

	if (it.it_word)  d = strcat(d, "The runes are part of it now\n", Item_BaseName(it.it_base), "\n");
	if (it.it_kind == SLOT_WEAPON) d = strcat(d, Class_Name(Item_ForClass(it.it_base)), " weapon", Item_OneHanded(it.it_base) ? ", one-handed" : ((Item_ForClass(it.it_base) <= CLASS_HEXBLADE) ? ", two-handed" : ""));
	else if (it.it_kind == SLOT_FOUND) d = strcat(d, "Found weapon");
	else if (it.it_kind == SLOT_RING) d = strcat(d, "Iron Band");
	else if (it.it_kind == SLOT_AMULET) d = strcat(d, "Relic");
	else if (it.it_kind == SLOT_BELT) d = strcat(d, "Belt");
	else d = strcat(d, "Armour");
	if (Set_Of(it.it_leg))
		d = strcat(d, "\n", Set_Lines(it));
	it.it_desc = d;
}

// Builds the item's name and tooltip text from its stats.
void Item_BuildText(entity it, string prefix, string suffix)
{
	string n = Item_BaseName(it.it_base);
	if (it.it_kind == SLOT_GEM) n = strcat(Gem_Quality(it.it_dmg), n);
	if (it.it_leg) n = Leg_Name(it.it_leg);
	if (prefix != "") n = strcat(prefix, " ", n);
	if (suffix != "") n = strcat(n, " ", suffix);
	if (it.it_rarity == RARITY_ACCURSED && it.it_kind != SLOT_GEM) n = strcat("Accursed ", n);
	it.netname = n;
	Item_Describe(it);
}

// A random base item. Weapons usually suit a class somebody is playing.
float Item_RandomBase()
{
	float r = random();
	if (r > 0.42)
	{
		r = floor(random() * 7);
		return (r == 6) ? ITEM_BELT : ITEM_HELM + r;     // armour, ring, amulet, belt
	}
	float cls = 1 + floor(random() * 4);
	if (random() < 0.96)
	{
		entity p;
		float n = 0;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.qdc_class)
			{
				n++;
				if (random() * n < 1)
					cls = p.qdc_class;
			}
	}
	r = random();
	if (cls == CLASS_WARDEN) return (r < 0.33) ? ITEM_CLEAVER : ((r < 0.66) ? ITEM_WARAXE : ITEM_MACE);
	if (cls == CLASS_HEXBLADE) return (r < 0.5) ? ITEM_LONGSWORD : ITEM_HELLBLADE;
	if (cls == CLASS_VOIDCALLER) return (r < 0.5) ? ITEM_STAFF : ITEM_STORMROD;
	return (r < 0.5) ? ITEM_BOLTCASTER : ITEM_REPEATER;
}

// The twists launchers can have
float Launcher_Twist(float base)
{
	if (base == ITEM_NAILGUN)
		return (random() < 0.5) ? PW_TRIPLE : PW_HOMING;
	switch (floor(random() * 7))
	{
	case 0: return PW_CLUSTER;
	case 1: return PW_HOMING;
	case 2: return PW_VORTEX;
	case 3: return PW_PLAGUE;
	case 4: return PW_FROST;
	case 5: return PW_BOUNCE;
	}
	return PW_TRIPLE;
}
string Launcher_Suffix(float p)
{
	switch (p)
	{
	case PW_CLUSTER: return "of Many Children";
	case PW_HOMING: return "of Seeking";
	case PW_VORTEX: return "of the Maw";
	case PW_PLAGUE: return "of Pestilence";
	case PW_FROST: return "of Winter";
	case PW_BOUNCE: return "of Echoes";
	}
	return "of Three";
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
	it.it_ipow = item_power;
	vector st = Item_BaseStats(base);
	it.it_dmg = st_x;
	it.it_spd = st_y;
	it.it_reach = st_z;
	float two = (it.it_kind == SLOT_WEAPON && Item_ForClass(base) <= CLASS_HEXBLADE && !Item_OneHanded(base));

	// Common weapons and armour vary a little.
	if (it.it_kind == SLOT_FOUND)
	{
		it.it_dmg = rint(it.it_dmg * Iron(item_power));
		it.it_rarity = rarity = min(rarity, RARITY_ACCURSED);
	}
	else if (it.it_kind == SLOT_WEAPON)
		it.it_dmg = rint(it.it_dmg * (Forge_Low(rarity) + random() * FORGE_WIDE) * Iron(item_power));
	else if (it.it_dmg && random() < 0.3)
		it.it_dmg = it.it_dmg + 1;

	// Rings and amulets are never plain.
	if ((it.it_kind == SLOT_RING || it.it_kind == SLOT_AMULET) && rarity == RARITY_COMMON)
		it.it_rarity = rarity = RARITY_ENCHANTED;

	string prefix = "", suffix = "";
	float n = 0, mult = 1;
	if (rarity == RARITY_ENCHANTED)
		n = ((random() < 0.5) ? 1 : 2) + (run_num > 0);       // the dark is richer the second time
	else if (rarity == RARITY_ACCURSED)
	{
		n = ((random() < 0.5) ? 3 : 4) + (run_num > 0);
		mult = 1.65;
	}
	if (two)
		mult = mult * 1.35;       // it has to make up for the empty other hand
	float rich = Riches();        // growth.qc
	// The first levels hold back what is written on things, but hardly on purple ones:
	// those have a curse to pay for from the start.
	mult = mult * ((rarity == RARITY_ACCURSED) ? 0.72 + 0.28 * rich : 0.5 + 0.5 * rich);
	if (it.it_kind != SLOT_FOUND)
		it.it_rmul = mult;

	float i, used = 0, a;
	if (it.it_kind == SLOT_FOUND)
	{
		// Found weapons are plain, or carry an element, a twist, or both.
		n = 0;
		float twist = (random() < rich * ((rarity >= RARITY_ACCURSED) ? 2 : ((rarity == RARITY_ENCHANTED) ? 0.8 : 0.06)));
		if (twist)
		{
			it.af_pow = Launcher_Twist(base);
			suffix = Launcher_Suffix(it.af_pow);
			if (rarity == RARITY_COMMON)
				it.it_rarity = rarity = RARITY_ENCHANTED;
		}
		if (rarity >= RARITY_ACCURSED || (rarity == RARITY_ENCHANTED && (!twist || random() < 0.3)))
		{
			a = AFX_FIRE + floor(random() * 3);
			it.it_rmul = ((base == ITEM_NAILGUN) ? 0.8 : 2.8) * (0.6 + 0.4 * rich);
			Item_AddAffix(it, a, it.it_rmul);
			prefix = (a == AFX_FIRE) ? "Hellfire" : ((a == AFX_COLD) ? "Frostbite" : "Plague");
		}
	}
	// Some weapons do something terrible with every heavy attack.
	if (it.it_kind == SLOT_WEAPON && n > 0 && random() < rich * ((rarity == RARITY_ACCURSED) ? 0.45 : 0.14))
	{
		tokenize("4 5 6 11 12 3 18 2 19");
		it.af_pow = stof(argv(floor(random() * 9)));
		prefix = Power_Prefix(it.af_pow);
		n--;
	}
	// Many magic weapons burn, freeze or poison.
	if (it.it_kind == SLOT_WEAPON && n > 0 && random() < (0.3 + 0.7 * rich) * ((rarity == RARITY_ACCURSED) ? 0.75 : 0.45))
	{
		a = AFX_FIRE + floor(random() * 3);
		Item_AddAffix(it, a, mult);
		prefix = Affix_Prefix(a);
		n--;
	}
	// Weapons often roll one of the special effects.
	if (it.it_kind == SLOT_WEAPON && n > 0 && random() < rich * ((rarity == RARITY_ACCURSED) ? 0.9 : 0.5))
	{
		a = AFX_EXPLODE;
		if (random() < 0.55)
		{
			if (Item_ForClass(base) == CLASS_VOIDCALLER) a = AFX_CHAIN;
			if (Item_ForClass(base) == CLASS_STALKER) a = AFX_SPLIT;
		}
		Item_AddAffix(it, a, mult);
		if (Affix_Prefix(a) != "") prefix = Affix_Prefix(a);
		suffix = Affix_Suffix(a);
		n--;
	}
	for (i = 0; i < n; i++)
	{
		a = 1 + floor(random() * (AFX_COUNT + 3.5));
		if (random() < 0.24 && it.it_kind != SLOT_WEAPON)
			a = AFX_RFIRE + floor(random() * 4.5);
		else if (a > AFX_COUNT)
			a = (a == AFX_COUNT + 1) ? AFX_STAM : ((a == AFX_COUNT + 2) ? AFX_THORN : ((a == AFX_COUNT + 3) ? AFX_FEAST : AFX_GRAFT));
		float bit = pow(2, a);
		if ((used & bit) || !Affix_Fits(it.it_kind, a) || (rich < 0.2 && (a == AFX_EXPLODE || a == AFX_CHAIN || a == AFX_SPLIT)))
		{
			i--;        // don't roll the same affix twice: roll again
			continue;
		}
		// Whatever else a purple thing has, two of its bonuses make a fighter of you
		if (rarity == RARITY_ACCURSED && i < 2 && (a > AFX_COUNT || a == AFX_MOVE))
		{
			i--;
			continue;
		}
		used = used | bit;
		Item_AddAffix(it, a, mult);
		if (prefix == "" && Affix_Prefix(a) != "") prefix = Affix_Prefix(a);
		if (suffix == "" && Affix_Suffix(a) != "") suffix = Affix_Suffix(a);
	}

	// The Accursed tier is the eldritch twist: the best gear corrupts you.
	if (rarity == RARITY_ACCURSED)
		it.it_curse = 1 + floor(random() * 3);

	// Sockets
	if (Item_CanSocket(it))
	{
		float r = random();
		// The less is written on it, the more room there is.
		if (rarity == RARITY_COMMON)
			it.it_sock = (it.it_kind == SLOT_WEAPON) ? ((r < 0.22) ? 3 : ((r < 0.62) ? 2 : 1)) : ((r < 0.35) ? 2 : ((r < 0.85) ? 1 : 0));
		else if (rarity == RARITY_ENCHANTED)
			it.it_sock = (r < 0.18) ? 2 : ((r < 0.6) ? 1 : 0);
		else
			it.it_sock = (r < 0.2) ? 2 : ((r < 0.65) ? 1 : 0);
	}
	Item_BuildText(it, prefix, suffix);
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

// Free squares scattered about are no use to a coat of mail. Lays the whole pack out
// afresh, big things first, with `it` among them. FALSE, and nothing moved, if it
// can't be done.
#define TIDY_MAX 40
float Inv_Tidy(entity p, entity it)
{
	entity things[TIDY_MAX], e, big;
	vector was[TIDY_MAX];
	float n = 0, i, j, k, way, gx, gy, put, ok;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.owner == p && !e.it_equip && e != it)
		{
			if (n >= TIDY_MAX - 1)
				return FALSE;
			things[n++] = e;
		}
	things[n++] = it;
	for (i = 0; i < n; i++)
		was[i] = [things[i].it_gx, things[i].it_gy, 0];
	for (way = 0; way < 3; way++)
	{
		// The tallest first, or the ones that cover most, or the widest
		for (i = 0; i < n; i++)
		{
			k = i;
			for (j = i + 1; j < n; j++)
			{
				entity a = things[j], b = things[k];
				float sa = a.it_w * a.it_h + ((way == 0) ? a.it_h : ((way == 2) ? a.it_w : 0)) * 20;
				float sb = b.it_w * b.it_h + ((way == 0) ? b.it_h : ((way == 2) ? b.it_w : 0)) * 20;
				if (sa > sb)
					k = j;
			}
			big = things[i];
			things[i] = things[k];
			things[k] = big;
			vector w = was[i];
			was[i] = was[k];
			was[k] = w;
		}
		ok = TRUE;
		for (i = 0; i < n && ok; i++)
		{
			put = FALSE;
			for (gx = 0; gx + things[i].it_w <= INV_W && !put; gx++)
				for (gy = 0; gy + things[i].it_h <= INV_H && !put; gy++)
				{
					put = TRUE;
					for (j = 0; j < i && put; j++)
						if (gx < things[j].it_gx + things[j].it_w && things[j].it_gx < gx + things[i].it_w
							&& gy < things[j].it_gy + things[j].it_h && things[j].it_gy < gy + things[i].it_h)
							put = FALSE;
					if (put)
					{
						things[i].it_gx = gx;
						things[i].it_gy = gy;
					}
				}
			ok = put;
		}
		if (ok)
			return TRUE;
	}
	for (i = 0; i < n; i++)
	{
		things[i].it_gx = was[i].x;
		things[i].it_gy = was[i].y;
	}
	return FALSE;
}

// Find the first free spot in the grid (column by column, like Diablo 2), and
// make one if there is none.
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
	return Inv_Tidy(p, it);
}

// Running totals while adding up a player's gear.
float sdmg, sspd, shp, sarm, sleech, smove, scrit, sexp, schain, ssplit, sfire, scold, spois;
float sstam, sthorn, sfeast, sgraft;
float srfire, srcold, srpois, srstorm;

void Gem_Add(float code, float weapon)
{
	if (!code)
		return;
	float g = 18 + floor(code / 10);
	float v = Gem_Value(g, code % 10, weapon);
	if (weapon)
	{
		if (g == ITEM_RUBY) sfire += v;
		if (g == ITEM_SAPPHIRE) scold += v;
		if (g == ITEM_EMERALD) spois += v;
		if (g == ITEM_TOPAZ) sspd += v;
		if (g == ITEM_AMETHYST) sleech += v;
		if (g == ITEM_DIAMOND) sdmg += v;
		return;
	}
	float r = Gem_Resist(g, code % 10);
	if (g == ITEM_RUBY) srfire += r;
	if (g == ITEM_SAPPHIRE) srcold += r;
	if (g == ITEM_EMERALD) srpois += r;
	if (g == ITEM_TOPAZ) srstorm += r;
	if (g == ITEM_RUBY) shp += v;
	if (g == ITEM_SAPPHIRE) sarm += v;
	if (g == ITEM_EMERALD) smove += v;
	if (g == ITEM_TOPAZ) scrit += v;
	if (g == ITEM_AMETHYST) sdmg += v;
	if (g == ITEM_DIAMOND) sspd += v;
}

// What a part sewn into this weapon adds.
.float st_madek, st_madeg;       // one of the Masterpiece's
void Flesh_Add(entity p, entity w)
{
	float k = w.it_flesh, n = Flesh_Num(k, w.it_fgrade);
	p.st_flesh += 1;
	switch (k)
	{
	case PT_STITCHED: scrit += n; return;
	case PT_HUNTER: sdmg += n; return;
	case PT_HEART: sleech += n; return;
	case PT_FURNACE: sfire += n; return;
	case PT_HOUND: sspd += n; return;
	case PT_WINGS: smove += n; return;
	case PT_TENTACLE: sfeast += n; return;
	case PT_WIDOW: spois += n; return;
	case PT_CELL: sexp += n; return;
	case PT_SHELL: sarm += n; return;
	case PT_FIST: case PT_ROD: case PT_STORM: case PT_HANDS:
		p.st_madek = k;              // (it does what it does on a body: Made_Has in grafts.qc)
		p.st_madeg = w.it_fgrade;
		return;
	case PT_SHAMBLER: p.st_fleshpow = PW_THUNDER; break;
	case PT_SAW: p.st_fleshpow = PW_SAW; break;
	case PT_GUN: p.st_fleshpow = PW_SPIRAL; break;
	case PT_CLUSTER: p.st_fleshpow = PW_CLUSTER; break;
	case PT_LEGS: p.st_fleshpow = PW_VORTEX; break;
	case PT_SPINES: p.st_fleshpow = PW_SPIKES; break;
	}
	sdmg += n;
}

void Graft_Stats(entity p, float bothhands);      // grafts.qc
void Graft_Pack(entity p);
float Graft_ArmTaken(entity p);
void Graft_Key(entity p, float down);
void Graft_Tear(entity p, float s);
void Worn_Show(entity m);
.float worn_base;
void Graft_Attach(entity p, float k, float grade, string whose);
entity Carcass_Make(vector org, float k, float grade, string whose);
float Has_Part(entity p, float k);
void Nem_Killed(entity p, entity killer);         // nemesis.qc
float Nem_Comes(entity p);

// Work out the player's real stats from class + everything equipped.
void Player_RecalcStats(entity p)
{
	float c = p.qdc_class;
	sdmg = sspd = shp = sarm = sleech = smove = scrit = 0;
	sexp = schain = ssplit = sfire = scold = spois = 0;
	sstam = sthorn = sfeast = sgraft = 0;
	srfire = srcold = srpois = srstorm = 0;
	p.st_leg = p.st_rune = 0;
	word_leg = word_rune = 0;
	p.st_pow = p.st_pow2 = p.st_flesh = p.st_fleshpow = p.st_madek = p.st_madeg = 0;
	entity e;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
	{
		if (e.owner != p || !e.it_equip)
			continue;
		sdmg += e.af_dmg;
		sspd += e.af_spd;
		shp += e.af_hp;
		sarm += e.af_armor;
		sexp += e.af_explode;
		schain += e.af_chain;
		ssplit += e.af_split;
		if (e.it_kind != SLOT_WEAPON && e.it_kind != SLOT_FOUND)
			sarm += e.it_dmg;   // armour pieces keep their armour value in it_dmg
		sleech += e.af_leech;
		smove += e.af_move;
		scrit += e.af_crit;
		sstam += e.af_stam;
		sthorn += e.af_thorn;
		sfeast += e.af_feast;
		sgraft += e.af_graft;
		srfire += e.af_rfire + e.af_rall;
		srcold += e.af_rcold + e.af_rall;
		srpois += e.af_rpois + e.af_rall;
		srstorm += e.af_rstorm + e.af_rall;
		if (e.it_flesh)
			Flesh_Add(p, e);
		if (e.it_kind != SLOT_FOUND)    // a found weapon's element is only its own
		{
			sfire += e.af_fire;
			scold += e.af_cold;
			spois += e.af_pois;
		}
		if (e.it_curse == 1) shp -= CURSE_HEALTH;
		if (e.it_curse == 2) smove -= CURSE_MOVE;
		if (e.it_curse == 3) sarm -= CURSE_ARMOUR;
		if (e.af_pow && e.it_kind == SLOT_WEAPON) p.st_pow = e.af_pow;
		else if (e.af_pow && e.it_kind != SLOT_FOUND) p.st_pow2 = e.af_pow;
		if (e.it_rune) p.st_rune = p.st_rune | RUNE_BIT(e.it_rune);
		if (e.it_leg) p.st_leg = p.st_leg | Leg_Bits(e.it_leg);
		Gem_Add(e.it_g1, e.it_kind == SLOT_WEAPON);
		Gem_Add(e.it_g2, e.it_kind == SLOT_WEAPON);
		Gem_Add(e.it_g3, e.it_kind == SLOT_WEAPON);
		if (e.it_word) Word_Add(e);
	}
	p.st_leg = p.st_leg | word_leg;
	p.st_rune = p.st_rune | word_rune;
	Set_Stats(p);
	p.st_stam = Soft(sstam, 150);
	p.st_thorn = sthorn;
	p.st_rfire = min(RES_MAX, srfire);
	p.st_rcold = min(RES_MAX, srcold);
	p.st_rpois = min(RES_MAX, srpois);
	p.st_rstorm = min(RES_MAX, srstorm);
	p.st_feast = sfeast;
	if (p.gr_plus != min(5, sgraft))
	{
		p.gr_plus = min(5, sgraft);
		Graft_Pack(p);
	}
	p.st_fire = sfire;
	p.st_cold = scold;
	p.st_pois = spois;

	entity w = Inv_Equipped(p, SLOT_WEAPON);
	float wdmg = w ? w.it_dmg : 12;       // bare fists
	float wspd = w ? w.it_spd : 0;
	float wreach = w ? w.it_reach : 70;

	entity off = Inv_Equipped(p, SLOT_OFF);

	// Skills (shared/skills.qc). They come after the soft limits, so a point
	// is always worth what it says.
	float kdmg = 0, kspd = 0, khp = 0, karm = 0, kleech = 0, kmove = 0, kcrit = 0;
	if (c == CLASS_WARDEN) { kdmg = Sk(p, 3); karm = Sk(p, 4); khp = Sk(p, 5); }
	if (c == CLASS_HEXBLADE) { kcrit = Sk(p, 3); kspd = Sk(p, 4); kleech = Sk(p, 5); khp = p.sk[5] * 5; }
	if (c == CLASS_VOIDCALLER) { kdmg = Sk(p, 3); karm = Sk(p, 4); khp = p.sk[4] * 5; kspd = Sk(p, 5); }
	if (c == CLASS_STALKER) { kcrit = Sk(p, 3); kmove = Sk(p, 4); kdmg = Sk(p, 5); }
	if (time < p.cry_until) { kdmg += p.cry_dmg; karm += 5; }

	// Each level of the hero is worth a little too.
	float grown = max(0, p.xp_level - 1);
	float hand = Class_Damage(c) * (1 + Soft(sdmg, 90) / 100) * (1 + grown * 0.03) * (1 + kdmg / 100);
	p.st_dmg = wdmg * hand;
	p.st_offdmg = p.st_offbase = 0;
	if (off)
	{
		// Two weapons: they take turns, a little faster. The other hand is
		// clumsier, and both come down together on the heavy one.
		p.st_offdmg = off.it_dmg * hand * 0.7;
		p.st_offbase = off.it_base;
		wspd = (wspd + off.it_spd) * 0.5 + 12;
	}
	p.st_swingtime = max(0.18, autocvar_qdc_swing_time * Class_SwingTime(c) / (1 + wspd / 100) / (1 + Soft(sspd, 42) / 100) / (1 + kspd / 100));
	p.st_reach = wreach;
	p.st_explode = sexp;
	p.st_chain = schain;
	p.st_split = ssplit;
	p.qdc_rangedstat = (Class_Style(c) != STYLE_MELEE);
	// Where the client stops walking and attacks. A little under the true
	// reach, so an attack started there always connects.
	p.qdc_range = p.qdc_rangedstat ? wreach : wreach - 14;
	p.st_armor = max(0, Class_Armor(c) + sarm + karm);
	p.st_leech = max(0, Class_Leech(c) + Soft(sleech, 4) + kleech);
	p.st_crit = autocvar_qdc_crit_chance + (Class_Crit(c) + Soft(scrit, 30) + kcrit) / 100;
	p.st_move = max(40, autocvar_qdc_movespeed * Class_Move(c) * (1 + (Soft(smove, 45) + kmove) / 100));

	p.max_health = rint(Class_Health(c) + shp + khp + grown * 6);
	Graft_Stats(p, w && !Item_OneHanded(w.it_base));
	if (p.st_set & pow(2, SET_ACCOUNT))
		p.max_health = rint(p.max_health * 0.8);
	if (p.st_set & pow(2, SET_PARTY))
		p.st_move = p.st_move * 0.9;
	float newmax = p.max_health;
	if (p.health > newmax)
		p.health = newmax;
	p.qdc_maxhp = newmax;
	p.qdc_movespeed = p.st_move;
}

// What a hero deals in a second against one ordinary monster, on average.
float Player_Dps(entity p)
{
	float el = p.st_fire * (1 + 1.6) + p.st_cold + p.st_pois * 1.2;
	float a = p.st_dmg, b = p.st_offdmg ? p.st_offdmg : a;
	float hv = (a + p.st_offdmg * 0.4) * ((Class_Style(p.qdc_class) == STYLE_MELEE) ? autocvar_qdc_heavy_mult : 2.2);
	float three = (a + b + hv) * (1 + p.st_crit * 0.75) + el * 3 + p.st_explode * 0.6;
	return three / (p.st_swingtime * (2 + autocvar_qdc_heavy_time / autocvar_qdc_swing_time));
}

// The item this one would replace.
float Inv_SlotFor(entity p, entity it)
{
	float slot = it.it_kind;
	entity w = Inv_Equipped(p, SLOT_WEAPON);
	if (slot == SLOT_RING && Inv_Equipped(p, SLOT_RING))
	{
		if (!Inv_Equipped(p, SLOT_RING2))
			return SLOT_RING2;
		// Both fingers full: the plainer one makes way.
		return (Item_Value(Inv_Equipped(p, SLOT_RING2)) < Item_Value(Inv_Equipped(p, SLOT_RING))) ? SLOT_RING2 : SLOT_RING;
	}
	if (slot == SLOT_WEAPON && w && Item_OneHanded(it.it_base) && Item_OneHanded(w.it_base) && !Graft_ArmTaken(p))
	{
		entity off = Inv_Equipped(p, SLOT_OFF);
		if (!off || Item_Value(off) < Item_Value(w))
			return SLOT_OFF;
	}
	return slot;
}

string Cmp_Line(string what, float d, string unit)
{
	d = rint(d);
	if (!d)
		return "";
	return strcat((d > 0) ? "^+" : "", ftos(d), strcat(unit, " ", what, "\n"));
}

// The same for what is small enough that tenths of a percent matter
string Cmp_Tenth(string what, float d)
{
	d = rint(d * 10) / 10;
	return d ? sprintf("%s%.1f%% %s\n", (d > 0) ? "^+" : "", d, what) : "";
}

// Is it worth wearing? The answer in one word, for the picture beside its name, and how
// much more or less a hero hits and stands with it on, in percent.
float Inv_Gain(entity p, entity it);
.float it_shots;             // a gun with something still in it, for whoever picks it up first
float Gun_Shot(entity w);
float Gun_Rate(entity w);
float gain_att, gain_def;           // set by Inv_Gain
#define WORTH_NONE 0                // a rune: nothing to compare
#define WORTH_BETTER 1
#define WORTH_WORSE 2
#define WORTH_SAME 3
#define WORTH_CLASS 4               // for somebody else
float worth_pct;
float Inv_Worth(entity p, entity it)
{
	float forc = Item_ForClass(it.it_base), g;
	worth_pct = gain_att = gain_def = 0;
	if (it.it_kind == SLOT_GEM || !p.qdc_class)
		return WORTH_NONE;
	if (forc && forc != p.qdc_class)
		return WORTH_CLASS;
	g = Inv_Gain(p, it);
	worth_pct = bound(-99, rint(g * 100 - 100), 120);
	if (worth_pct >= 2)
		return WORTH_BETTER;
	return (worth_pct <= -2) ? WORTH_WORSE : WORTH_SAME;
}

// How a hero's real numbers would change by putting this on. Works it out by
// actually trying it on. The first line is for the pictures: @, what it is worth,
// and how much in all, for attack and for defence.
string Inv_Compare(entity p, entity it)
{
	float worth = Inv_Worth(p, it);
	if (worth == WORTH_NONE)
		return "";
	string s = sprintf("@ %g %g %g %g\n", worth, worth_pct, rint(gain_att * 100 - 100), rint(gain_def * 100 - 100));
	if (worth == WORTH_CLASS)
		return s;
	float slot = Inv_SlotFor(p, it);
	entity old = Inv_Equipped(p, slot), old2 = world;
	s = strcat(s, old ? strcat("Instead of ", old.netname, "\n") : "In the empty slot\n");
	if (it.it_kind == SLOT_FOUND)
	{
		if (!old)
			return s;
		return strcat(s, Cmp_Line("damage a second", Gun_Shot(it) * Gun_Rate(it) - Gun_Shot(old) * Gun_Rate(old), ""));
	}
	if (it.it_kind == SLOT_WEAPON && !Item_OneHanded(it.it_base))
		old2 = Inv_Equipped(p, SLOT_OFF);
	if (old2)
		s = strcat(s, "and ", old2.netname, "\n");

	float hp = p.health, dps = Player_Dps(p), mh = p.max_health, ar = p.st_armor;
	float le = p.st_leech, cr = p.st_crit, mv = p.st_move, gp = p.gr_plus;
	float rf = p.st_rfire, rc = p.st_rcold, rp = p.st_rpois, rs = p.st_rstorm;
	string cls = it.classname;
	entity own = it.owner;
	it.classname = "invitem";
	it.owner = p;
	it.it_equip = slot;
	if (old) old.it_equip = 0;
	if (old2) old2.it_equip = 0;
	Player_RecalcStats(p);
	s = strcat(s, Cmp_Line("damage a second", Player_Dps(p) - dps, ""));
	s = strcat(s, Cmp_Line("health", p.max_health - mh, ""), Cmp_Line("armour", p.st_armor - ar, ""));
	s = strcat(s, Cmp_Tenth("life steal", p.st_leech - le), Cmp_Line("critical chance", (p.st_crit - cr) * 100, "%"));
	s = strcat(s, Cmp_Line("move speed", (p.st_move / mv - 1) * 100, "%"), Cmp_Line("grades on every graft", p.gr_plus - gp, ""));
	s = strcat(s, Cmp_Line("fire resistance", p.st_rfire - rf, "%"), Cmp_Line("cold resistance", p.st_rcold - rc, "%"));
	s = strcat(s, Cmp_Line("poison resistance", p.st_rpois - rp, "%"), Cmp_Line("lightning resistance", p.st_rstorm - rs, "%"));
	it.classname = cls;
	it.owner = own;
	it.it_equip = 0;
	if (old) old.it_equip = slot;
	if (old2) old2.it_equip = SLOT_OFF;
	Player_RecalcStats(p);
	p.health = hp;
	return s;
}

void Evt_Begin(float type)
{
	WriteByte(MSG_MULTICAST, SVC_CGAMEPACKET);
	WriteByte(MSG_MULTICAST, type);
}

void Evt_End(entity p)
{
	msg_entity = p;
	multicast('0 0 0', MULTICAST_ONE_R);
}

// Has their screen this very thing already? A message to a player far away takes a while,
// and with a full pack all of it again for every medkit made them wait.
.string sent_as;
.entity sent_to;
float Inv_Sent(entity p, entity e, string cmp)
{
	string s = strcat(sprintf("%g %g %g %g %g ", e.it_base, e.it_rarity, e.it_gx, e.it_gy, e.it_equip), sprintf("%g %g %g %g %g ", e.it_sock, e.it_g1, e.it_g2, e.it_g3, Item_Value(e)), e.classname, e.netname, e.it_desc, cmp);
	if (e.sent_to == p && e.sent_as == s)
		return TRUE;
	e.sent_to = p;
	e.sent_as = s;
	return FALSE;
}

// Their screen starts with nothing (a new level, or the game has just begun).
void Inv_Unsent(entity p)
{
	entity e;
	for (e = findentity(world, sent_to, p); e; e = findentity(e, sent_to, p))
		e.sent_as = "";
}

// Send this player's inventory to their screen (only when it changes): which things are in
// it, and those of them that are new or different.
// Not all of a big pack at once: what waits to be sent to a player far away has only so
// much room (about 19000 letters), and one who fills it is thrown out of the game.
#define INV_ATONCE 5000
.float inv_more;                 // there is more of it to send
entity worth_at;                 // the last thing on the floor whose worth was worked out again
float worth_more;
void Inv_Send(entity p)
{
	if (clienttype(p) != CLIENTTYPE_REAL)
		return;
	worth_more = TRUE;
	worth_at = world;
	entity e, nx;
	float count = 0, sent = 0;
	p.inv_more = FALSE;
	// What has left the pack is forgotten there, so if it comes back it has to be sent again
	for (e = findentity(world, sent_to, p); e; e = nx)
	{
		nx = findentity(e, sent_to, p);
		if (e.classname != "stashitem" && (e.classname != "invitem" || e.owner != p))
			e.sent_to = world;
	}
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.owner == p)
			count++;

	string s = strcat(p.qdc_class ? strcat("Level ", ftos(p.xp_level), " ") : "", Class_Name(p.qdc_class), "\n");
	s = strcat(s, "Damage ", ftos(rint(p.st_dmg * 0.8)), "-", ftos(rint(p.st_dmg * 1.2)), p.st_offdmg ? strcat(" and ", ftos(rint(p.st_offdmg * 0.8)), "-", ftos(rint(p.st_offdmg * 1.2))) : "");
	s = strcat(s, "   ", ftos(rint(Player_Dps(p))), " a second\n");
	s = strcat(s, "Attacks every ", sprintf("%.2f", p.st_swingtime), "s   Range ", ftos(rint(p.st_reach)), "\n");
	if (p.st_fire || p.st_cold || p.st_pois)
	{
		s = strcat(s, "Fire ", ftos(p.st_fire), "   Cold ", ftos(p.st_cold));
		s = strcat(s, "   Poison ", ftos(p.st_pois), "\n");
	}
	s = strcat(s, "Armour ", ftos(p.st_armor));
	s = strcat(s, " (", ftos(rint(100 - 2000 / (20 + p.st_armor))), "%)");
	s = strcat(s, "   Health ", ftos(p.max_health), "   Speed ", ftos(rint(p.st_move)), "\n");
	s = strcat(s, "Life steal ", sprintf("%.1f", p.st_leech), "%   Crit ", ftos(rint(p.st_crit * 100)), "%\n");
	s = strcat(s, sprintf("Resist: fire %g  cold %g  poison %g  lightning %g", p.st_rfire, p.st_rcold, p.st_rpois, p.st_rstorm));

	Evt_Begin(EVT_INV_BEGIN);
	WriteByte(MSG_MULTICAST, count);
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.owner == p)
			WriteShort(MSG_MULTICAST, num_for_edict(e));
	WriteString(MSG_MULTICAST, s);
	Evt_End(p);

	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
	{
		if (e.owner != p)
			continue;
		s = e.it_equip ? "" : Inv_Compare(p, e);
		if (sent > INV_ATONCE)
		{
			p.inv_more = TRUE;           // the rest when this much has arrived
			return;
		}
		if (Inv_Sent(p, e, s))
			continue;
		sent += strlen(e.netname) + strlen(e.it_desc) + strlen(s) + 20;
		Evt_Begin(EVT_INV_ITEM);
		WriteShort(MSG_MULTICAST, num_for_edict(e));
		WriteByte(MSG_MULTICAST, e.it_base);
		WriteByte(MSG_MULTICAST, Rarity_Shown(e));
		WriteByte(MSG_MULTICAST, e.it_gx);
		WriteByte(MSG_MULTICAST, e.it_gy);
		WriteByte(MSG_MULTICAST, e.it_w);
		WriteByte(MSG_MULTICAST, e.it_h);
		WriteByte(MSG_MULTICAST, e.it_equip);
		WriteByte(MSG_MULTICAST, e.it_sock);
		WriteByte(MSG_MULTICAST, e.it_g1);
		WriteByte(MSG_MULTICAST, e.it_g2);
		WriteByte(MSG_MULTICAST, e.it_g3);
		WriteShort(MSG_MULTICAST, floor(Item_Value(e) / 5));
		WriteString(MSG_MULTICAST, e.netname);
		WriteString(MSG_MULTICAST, e.it_desc);
		WriteString(MSG_MULTICAST, s);
		Evt_End(p);
	}
}

void Graft_Hands(entity p);        // grafts.qc
void Stash_Untold(entity p);       // stash.qc
#ifdef TOWER_TEST
void Pilot_Ready(entity p, float lv);
void Pilot_Start(entity p, float on);
#endif
void Inv_Changed(entity p)
{
	Graft_Hands(p);
	Player_RecalcStats(p);
	Set_Reword(p);
	Inv_Send(p);
	Sheet_Send(p);
	if (p.shop)
		Stash_Untold(p);
}

// Put an item straight into a pack (or equip it if asked). FALSE if no room.
float Inv_Give(entity p, entity it, float equip)
{
	entity own = it.owner;
	string cls = it.classname;
	Save_Soon();
	it.owner = p;
	it.classname = "invitem";
	it.it_equip = 0;
	if (equip)
		it.it_equip = (it.it_kind == SLOT_RING) ? SLOT_RING : it.it_kind;
	else if (!Inv_Place(p, it))
	{
		// Still what it was. Something on the floor has to go on being "loot", or
		// nobody could ever pick it up again.
		it.classname = cls;
		it.owner = own;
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

// Somebody has other things on: what lies about may be worth more or less to them now.
// One thing at a time, because trying them all on at once would hold up the game.
void Worth_Frame()
{
	if (!worth_more)
		return;
	do
		worth_at = find(worth_at, classname, "loot");
	while (worth_at && worth_at.loot_kind != LOOT_ITEM);
	if (worth_at)
		worth_at.SendFlags = 1;
	else
		worth_more = FALSE;
}

.float leg_fell;             // a legendary: when it fell (Legend_Falls)
float Loot_Send(entity to, float sendflags)
{
	if (self.classname != "loot")
		return FALSE;
	WriteByte(MSG_ENTITY, CSENT_LOOT);
	WriteShort(MSG_ENTITY, num_for_edict(self));
	WriteCoord(MSG_ENTITY, self.origin_x);
	WriteCoord(MSG_ENTITY, self.origin_y);
	WriteCoord(MSG_ENTITY, self.origin_z);
	WriteByte(MSG_ENTITY, self.loot_kind);
	WriteByte(MSG_ENTITY, self.it_base);
	WriteByte(MSG_ENTITY, Rarity_Shown(self) + ((self.leg_fell && time < self.leg_fell + 1) ? LOOT_FELL : 0));
	WriteByte(MSG_ENTITY, (self.loot_kind == LOOT_ITEM) ? Inv_Worth(to, self) : 0);
	WriteByte(MSG_ENTITY, worth_pct + 128);
	if (self.loot_kind == LOOT_GOLD)
		WriteString(MSG_ENTITY, strcat(ftos(self.loot_amount), " Gold"));
	else if (self.loot_kind == LOOT_POTION)
		WriteString(MSG_ENTITY, "Medkit");
	else if (self.loot_kind == LOOT_ROCKETS)
		WriteString(MSG_ENTITY, strcat(ftos(self.loot_amount), " Rockets"));
	else if (self.loot_kind == LOOT_NAILS)
		WriteString(MSG_ENTITY, strcat(ftos(self.loot_amount), " Nails"));
	else if (self.loot_kind == LOOT_PAGE)
		WriteString(MSG_ENTITY, "Torn Page");
	else
		WriteString(MSG_ENTITY, self.netname);
	return TRUE;
}

// A player takes something off the floor.
entity Mon_Create(float t, vector org, float elite, float arrive);
float Medkit_Heal(entity p);

// Nothing should lie there and just ignore you.
void Loot_Full(entity p, string s)
{
	if (time < p.full_time)
		return;
	p.full_time = time + 4;
	centerprint(p, s);
}

void Loot_Take(entity p, entity l)
{
	if (l.loot_kind == LOOT_GOLD)
	{
		// Everyone nearby gets the same.
		entity q;
		for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
			if (q == p || (q.health > 0 && FlatDist(q.origin, p.origin) < 900))
				q.qdc_gold += ceil(l.loot_amount * (Has_Part(q, PT_TENTACLE) ? 0.75 : 1));
		sound(p, CHAN_ITEM, "weapons/lock4.wav", 1, ATTN_NORM);
		remove(l);
		return;
	}
	if (l.loot_kind == LOOT_PAGE)
	{
		Word_Read(l);
		remove(l);
		return;
	}
	if (l.loot_kind == LOOT_ROCKETS || l.loot_kind == LOOT_NAILS)
	{
		if ((l.loot_kind == LOOT_ROCKETS) ? p.qdc_rockets >= 30 : p.qdc_nails >= 250)
		{
			// No room: leave it for somebody else, or for later
			Loot_Full(p, (l.loot_kind == LOOT_ROCKETS) ? "You can't carry more rockets" : "You can't carry more nails");
			return;
		}
		if (l.loot_kind == LOOT_ROCKETS) p.qdc_rockets = min(30, p.qdc_rockets + l.loot_amount);
		else p.qdc_nails = min(250, p.qdc_nails + l.loot_amount);
		sound(p, CHAN_ITEM, "weapons/lock4.wav", 1, ATTN_NORM);
		remove(l);
		return;
	}
	if (l.loot_kind == LOOT_POTION)
	{
		// Take what fits. With no room left, a hurt hero uses it on the spot.
		float n = min(max(1, l.loot_amount), Pot_Max(p) - p.qdc_potions);
		if (n > 0)
		{
			p.qdc_potions += n;
			sound(p, CHAN_ITEM, "items/itembk2.wav", 1, ATTN_NORM);
		}
		else if (p.health < p.max_health * 0.75 && Medkit_Heal(p))
			n = 1;
		else
		{
			Loot_Full(p, "You can't carry more medkits");
			return;
		}
		l.loot_amount -= n;
		if (l.loot_amount < 1)
			remove(l);
		return;
	}

	// The first found weapon goes straight into its slot, ready to fire.
	float ready = (l.it_kind == SLOT_FOUND && !Inv_Equipped(p, SLOT_FOUND));
	float shots = (ready || l.it_shots);
	if (ready)
		centerprint(p, strcat("You found the ", l.netname, "\n$fire$ fires it at the cursor"));
	if (!Inv_Give(p, l, ready))
	{
		// Nothing worn there yet: put it straight on.
		float slot = Inv_SlotFor(p, l), forc = Item_ForClass(l.it_base);
		if (l.it_kind == SLOT_GEM || (forc && forc != p.qdc_class) || Inv_Equipped(p, slot)
			|| (slot == SLOT_WEAPON && Inv_Equipped(p, SLOT_OFF)))
		{
			centerprint(p, strcat("No room for ", l.netname, "\n", sprintf("It needs %g by %g squares, and your pack is too full even tidied up\n$inventory$ opens it: drag a thing out to drop it", l.it_w, l.it_h)));
			return;
		}
		Inv_Give(p, l, TRUE);
		l.it_equip = slot;
		sprint(p, strcat("Your pack is full, so you put it on\n"));
	}
	if (shots)
	{
		l.it_shots = FALSE;
		if (l.it_base == ITEM_NAILGUN) p.qdc_nails = min(250, p.qdc_nails + 50);
		else p.qdc_rockets = min(30, p.qdc_rockets + 6);
	}
	sound(p, CHAN_ITEM, "weapons/lock4.wav", 1, ATTN_NORM);
	if (l.it_rarity == RARITY_ACCURSED)
		sound(p, CHAN_AUTO, "items/protect.wav", 0.6, ATTN_NORM);
	if (l.it_rarity >= RARITY_LEGENDARY)
		sound(p, CHAN_AUTO, "misc/secret.wav", 1, ATTN_NORM);
	sprint(p, strcat("Picked up ", l.netname, "\n"));
	Inv_Changed(p);
}

// Gold, medkits and ammunition come along when you walk past. Equipment has
// to be clicked.
.entity loot_giver;          // who threw it down: it isn't for them
.float loot_apart;           // when they last stood on it
void Loot_Touch()
{
	if (other.classname != "player" || other.health <= 0 || self.loot_kind == LOOT_ITEM)
		return;
	if (other == self.loot_giver && time < self.loot_apart + 1.5)
	{
		self.loot_apart = max(self.loot_apart, time);
		return;                  // they can have it back, but not by standing there
	}
	Loot_Take(other, self);
}

// The player clicked some loot and is on their way to it (see PlayerPreThink).
void Chest_Open(entity c);          // decor.qc
.float ch_hoard;
void Folk_Address(entity p, entity f, float more);      // town.qc
void Folk_Command(entity p, float n);
float HouseDoor_Far(entity d, vector o);      // homes.qc
void HouseDoor_Use(entity d, entity p);
void Fish_Command(entity p, float n);         // fishing.qc
void Player_CheckPick()
{
	entity l = self.pick_target;
	if (!l)
		return;
	if (l.classname == "chest" && l.clickable && time <= self.pick_until)
	{
		if (FlatDist(self.origin, BoxNearest(l, self.origin)) < (self.first_person ? 90 : 54) && fabs(self.origin_z - 24 - l.origin_z) < 60)
		{
			self.pick_target = world;
			Chest_Open(l);
		}
		return;
	}
	if (l.classname == "townsfolk" && time <= self.pick_until)
	{
		if (FlatDist(self.origin, l.origin) < (self.first_person ? 130 : 76))
		{
			self.pick_target = world;
			Folk_Address(self, l, FALSE);
		}
		return;
	}
	if (l.classname == "housedoor" && time <= self.pick_until)
	{
		if (HouseDoor_Far(l, self.origin) < (self.first_person ? 110 : 70))
		{
			self.pick_target = world;
			HouseDoor_Use(l, self);
		}
		return;
	}
	if (l.classname != "loot" || time > self.pick_until)
	{
		self.pick_target = world;
		if (l.classname == "loot")
			centerprint(self, strcat("You can't get to ", (l.loot_kind == LOOT_ITEM) ? l.netname : "that", " from here\n", "Walk up to it another way and click it again"));
		return;
	}
	if (FlatDist(self.origin, l.origin) < (self.first_person ? 150 : 52) && fabs(self.origin_z - l.origin_z) < 80)
	{
		self.pick_target = world;
		Loot_Take(self, l);
		return;
	}
	// On the way but going nowhere: something stands between them. If it is
	// near and in plain sight, it comes to the hand instead.
	// (Sliding along a wall is going nowhere as well: only coming nearer counts.)
	float far = FlatDist(self.origin, l.origin);
	if (!self.pick_still || far < self.pick_near - 6)
	{
		self.pick_still = time;
		self.pick_near = far;
	}
	if (time - self.pick_still > 0.7 && FlatDist(self.origin, l.origin) < 170 && fabs(self.origin_z - l.origin_z) < 150)
	{
		traceline(self.origin + '0 0 20', l.origin + '0 0 20', MOVE_NOMONSTERS, self);
		if (trace_fraction == 1)
		{
			self.pick_target = world;
			Loot_Take(self, l);
		}
	}
	else if (time - self.pick_still > 3)
		self.pick_until = 0;         // and says so, above
}

// Could a hero walk up to something lying here? Sets loot_floor to the floor.
vector loot_floor;
float Loot_Good(vector at, vector from, entity l)
{
	traceline(at + '0 0 24', at - '0 0 90', MOVE_NOMONSTERS, l);
	if (trace_startsolid || trace_fraction == 1 || trace_plane_normal_z < 0.6)
		return FALSE;
	loot_floor = trace_endpos;
	float c = pointcontents(loot_floor + '0 0 4');
	if (c != CONTENT_EMPTY && c != CONTENT_WATER)
		return FALSE;
	// Room for a hero right there. Whoever stands on it will move.
	tracebox(loot_floor + '0 0 30', VEC_HULL_MIN, VEC_HULL_MAX, loot_floor + '0 0 30', MOVE_NORMAL, l);
	if ((trace_startsolid || trace_allsolid) && trace_ent.classname != "player" && (trace_ent.classname != "enemy" || trace_ent.qdc_solidprop))
		return FALSE;
	// And nothing between it and where it came from
	traceline(from + '0 0 24', loot_floor + '0 0 24', MOVE_NOMONSTERS, l);
	return trace_startsolid || trace_fraction == 1;
}

// The nearest place to `org` where a hero can get at it.
entity loot_by;              // who opened the chest: they can always reach their own feet
vector Loot_Settle(entity l, vector org)
{
	float i, r, a;
	vector from = loot_by ? loot_by.origin - '0 0 24' : org;
	if (Loot_Good(org, from, l))
		return org;
	for (r = 24; r <= 168; r += 24)
		for (i = 0; i < 8; i++)
		{
			a = (i + (r % 48) / 48) * M_PI / 4;
			if (Loot_Good(org + [cos(a) * r, sin(a) * r, 8], from, l))
				return loot_floor + '0 0 2';
		}
	entity p = loot_by, q;
	float d = 700;
	if (!p)
		for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
			if (q.health > 0 && vlen(q.origin - org) < d)
			{
				p = q;
				d = vlen(q.origin - org);
			}
	return p ? p.origin - '0 0 20' : org;
}

// Put an entity on the floor as loot.
void Loot_Place(entity l, vector org)
{
	l.classname = "loot";
	l.leg_fell = 0;
	l.owner = world;
	l.it_equip = 0;
	setmodel(l, Item_Model(l.loot_kind, l.it_base));
	setsize(l, '-14 -14 0', '14 14 24');
	setorigin(l, Loot_Settle(l, org));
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
	if (l.loot_kind != LOOT_ITEM)
	{
		setsize(l, '-30 -30 0', '30 30 32');       // near is near enough
		setorigin(l, l.origin);
	}
	l.SendFlags = 1;
	l.pvsflags = PVSF_IGNOREPVS;
}

entity Loot_Spawn(float kind, vector org, float amount)
{
	entity l = spawn();
	l.loot_kind = kind;
	l.loot_amount = amount;
	Loot_Place(l, org);
	return l;
}

// Throw down a medkit or some ammunition for a friend. Kind 0 is what your gun eats.
.float give_time;
void Player_Give(entity p, float kind)
{
	if (p.health <= 0 || time < p.give_time)
		return;
	p.give_time = time + 0.15;
	entity w = Inv_Equipped(p, SLOT_FOUND);
	if (!kind)
	{
		if (w)
			kind = (w.it_base == ITEM_NAILGUN) ? LOOT_NAILS : LOOT_ROCKETS;
		else
			kind = (p.qdc_nails >= 25 || !p.qdc_rockets) ? LOOT_NAILS : LOOT_ROCKETS;
	}
	float have, n;
	if (kind == LOOT_POTION) { have = p.qdc_potions; n = 1; }
	else if (kind == LOOT_ROCKETS) { have = p.qdc_rockets; n = 5; }
	else if (kind == LOOT_NAILS) { have = p.qdc_nails; n = 25; }
	else return;
	n = min(n, floor(have));
	if (n < 1)
	{
		Loot_Full(p, (kind == LOOT_POTION) ? "You have no medkits to give" : ((kind == LOOT_NAILS) ? "You have no nails to give" : "You have no rockets to give"));
		return;
	}
	// Towards the cursor, a few steps off, and never through a wall
	vector d = p.swing_dir, to;
	if (p.cursor_trace_endpos != '0 0 0')
		d = FlatDir(p.origin, p.cursor_trace_endpos);
	to = p.origin + d * bound(80, FlatDist(p.origin, p.cursor_trace_endpos), 170);
	traceline(p.origin, to, MOVE_NOMONSTERS, p);
	if (trace_fraction < 1)
		to = trace_endpos - d * 24;
	else
		to += [crandom() * 16, crandom() * 16, 0];      // so that a few in a row lie side by side
	if (kind == LOOT_POTION) p.qdc_potions -= n;
	else if (kind == LOOT_ROCKETS) p.qdc_rockets -= n;
	else p.qdc_nails -= n;
	loot_by = p;
	entity l = Loot_Spawn(kind, to - '0 0 16', n);
	loot_by = world;
	l.loot_giver = p;
	l.loot_apart = time + 3;
	sound(p, CHAN_ITEM, "weapons/lock4.wav", 0.8, ATTN_NORM);
}

// A legendary comes out of a monster or a chest. Everybody hears it, and sees the light go up
// (csqc/legend.qc). One that a hero puts down only has the light standing over it.
float leg_rang;
string leg_told;             // what it was, for whoever has more to say the same moment (Set_Announce)
void Legend_Falls(entity it)
{
	if (it.it_rarity != RARITY_LEGENDARY)
		return;
	it.leg_fell = time;
	Glory(it.origin, 60);
	if (time > leg_rang + 0.3 || time < leg_rang)        // two at once ring once
	{
		leg_rang = time;
		sound(it, CHAN_AUTO, "qdc/legend.ogg", 1, ATTN_NONE);
	}
	leg_told = it.netname;
	Team_Print(strcat("A legendary falls\n\n", it.netname));
}

void Loot_Drop(entity it, vector org)
{
	it.loot_kind = LOOT_ITEM;
	Loot_Place(it, org + [crandom() * 24, crandom() * 24, 8]);
	if (it.it_rarity == RARITY_ACCURSED)
		particle(it.origin, '0 0 4', 145, 60);   // a purple puff for the good stuff
	Legend_Falls(it);
}

// How strong a hero is, all in one number
float Inv_Power(entity p)
{
	return Player_Dps(p) * pow(p.max_health * (1 + p.st_armor * 0.03) * (1 + p.st_leech * 0.02) * (1 + (p.st_rfire + p.st_rcold + p.st_rpois + p.st_rstorm) * 0.0015), 0.6);
}

// Guns, by what they do in a second: a nail does little, but there are a great many of them
float Gun_Shot(entity w) { return w.it_dmg + w.af_fire + w.af_cold + w.af_pois; }
float Gun_Rate(entity w) { return 1 / ((w.it_base == ITEM_NAILGUN) ? NAILGUN_GAP : ((w.it_base == ITEM_GRENADES) ? GRENADES_GAP : ROCKETS_GAP)); }
float Gun_Worth(entity w) { return Gun_Shot(w) * Gun_Rate(w) * (w.af_pow ? 1.1 : 1); }

// How much stronger wearing this would make them: 1.1 is a tenth. 0 if they can't.
float Inv_Gain(entity p, entity it)
{
	float forc = Item_ForClass(it.it_base), slot, was, hp = p.health;
	if (it.it_kind == SLOT_GEM || (forc && forc != p.qdc_class) || !p.qdc_class)
		return 0;
	slot = Inv_SlotFor(p, it);
	entity old = Inv_Equipped(p, slot), old2 = world, own = it.owner;
	string cls = it.classname;
	gain_att = gain_def = 1;
	if (it.it_kind == SLOT_FOUND)
	{
		gain_att = old ? Gun_Worth(it) / Gun_Worth(old) : 1.5;
		return gain_att;
	}
	if (it.it_kind == SLOT_WEAPON && !Item_OneHanded(it.it_base))
		old2 = Inv_Equipped(p, SLOT_OFF);
	was = Inv_Power(p);
	gain_att = max(1, Player_Dps(p));
	it.classname = "invitem";
	it.owner = p;
	it.it_equip = slot;
	if (old) old.it_equip = 0;
	if (old2) old2.it_equip = 0;
	Player_RecalcStats(p);
	was = Inv_Power(p) / max(1, was);
	gain_def = was;
	gain_att = Player_Dps(p) / gain_att;
	gain_def = pow(gain_def / max(0.01, gain_att), 1 / 0.6);        // what is left of it (Inv_Power)
	it.classname = cls;
	it.owner = own;
	it.it_equip = 0;
	if (old) old.it_equip = slot;
	if (old2) old2.it_equip = SLOT_OFF;
	Player_RecalcStats(p);
	p.health = hp;
	return was;
}

// Now and then a drop is picked for somebody: it is better than what they are wearing, by
// enough to notice. Every hero has a count of their own of what has fallen since the last
// thing that helped them, and the one who has waited longest is next. So nobody in a team
// goes without, and good gear never ends the hunt. qdc_luck changes how often: 0 = never.
// (The chances are in bounty.qc.)
var float autocvar_qdc_luck = 1;
.float loot_dry;

// Something they can use, of a kind that isn't a gun
float Item_BaseFor(entity p)
{
	float b, c, i = 0;
	do
	{
		b = Item_RandomBase();
		c = Item_ForClass(b);
	} while (c && c != p.qdc_class && ++i < 60);
	return b;
}

// Which gun, of the three: rather one that nobody has yet
float Gun_Kind()
{
	entity e;
	float w[3], i, r;
	w[0] = w[1] = w[2] = GUN_NEW;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.it_base >= ITEM_GRENADES && e.it_base <= ITEM_ROCKETS)
			w[e.it_base - ITEM_GRENADES] = 1;
	r = random() * (w[0] + w[1] + w[2]);
	for (i = 0; i < 2 && r >= w[i]; i++)
		r -= w[i];
	return ITEM_GRENADES + i;
}

// A gun somebody has left lying (it_shots)
entity Gun_Find(float rarity)
{
	entity it = Item_Create(Gun_Kind(), rarity);
	it.it_shots = TRUE;
	return it;
}

entity Item_Lucky(float rarity)
{
	entity p, who = world, it, best;
	float n = 0, i, g, bg, was = item_power;
	if (random() < GUN_SHARE)
		return Gun_Find(rarity);
	it = Item_Create(Item_RandomBase(), rarity);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class && p.health > 0)
		{
			if (who && p.loot_dry < who.loot_dry)
				continue;
			n = (who && p.loot_dry == who.loot_dry) ? n + 1 : 1;
			if (random() * n < 1)
				who = p;
		}
	if (!who)
		return it;
	n = -1;
	if (random() < min(LUCK_MOST, LUCK_FIRST + who.loot_dry * LUCK_STEP) * autocvar_qdc_luck)
	{
		best = it;
		bg = Inv_Gain(who, it);
		item_power = item_power * LUCK_POWER;
		for (i = 0; i < LUCK_TRIES && bg < LUCK_WORTH; i++)
		{
			it = Item_Create(Item_BaseFor(who), (i >= LUCK_PURPLE) ? max(rarity, RARITY_ACCURSED) : ((i > 1) ? max(rarity, RARITY_ENCHANTED) : rarity));
			g = Inv_Gain(who, it);
			if (g > bg)
			{
				remove(best);
				best = it;
				bg = g;
			}
			else
				remove(it);
		}
		it = best;
		item_power = was;
		who.loot_dry = n;             // they have had their turn, whatever came of it
	}
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class)
			p.loot_dry = (Inv_Gain(p, it) >= LUCK_WORTH) ? 0 : p.loot_dry + 1;
	return it;
}

void Loot_Item(vector org, float rarity)
{
	// The second time down, plain things are often left behind.
	if (rarity == RARITY_COMMON && run_num && random() < 0.5)
		rarity = RARITY_ENCHANTED;
	Loot_Drop((rarity >= RARITY_LEGENDARY) ? Leg_May() : Item_Lucky(rarity), org);
	Dry_Set(Dry() + 1);         // (a legendary has set it back to nothing: Legend_Roll)
}

// One piece of what somebody of this rank leaves
void Loot_Piece(vector org, float rank)
{
	Loot_Item(org, Legend_Roll(Bounty_Legend(rank)) ? RARITY_LEGENDARY : Bounty_Rarity(rank));
}

// What a boss leaves besides: at least something purple.
void Hoard_Rise(vector org, float kind);         // hoard.qc
void Boss_Prize(vector org, float first)
{
	Hoard_Rise(org, HOARD_BOSS);
	if (random() < (first ? BOSS_PAGE_FIRST : BOSS_PAGE_AGAIN))
		Word_Drop(org);
	Loot_Item(org, Legend_Roll(first ? BOSS_LEGEND_FIRST : BOSS_LEGEND_AGAIN) ? RARITY_LEGENDARY : RARITY_ACCURSED);
}

void Boss_SetPiece(vector org, float s, float first)
{
	if (Set_Roll(first ? BOSS_SET_FIRST : BOSS_SET_AGAIN))
		Set_Drop(org, s);
}

void Loot_Ammo(vector org)
{
	float k = Ammo_Kind();
	Loot_Spawn(k, org, (k == LOOT_NAILS) ? PACK_NAILS : PACK_ROCKETS);
}

// Roll what an enemy drops when it dies. The chances are in bounty.qc.
//   rank: -1 a lesser one, 0 ordinary, 1 elite, 2 named
void Loot_EnemyDrop(vector org, float rank, float mon)
{
	float i;
#define JITTER [crandom() * 28, crandom() * 28, 8]
	float coins = (5 + floor(random() * 16)) * (1 + run_num * 0.35) * GOLD_SHARE;
	if (random() < By(rank, 0.28, 0.45, 1, 1))
		Loot_Spawn(LOOT_GOLD, org + JITTER, ceil(coins * By(rank, 0.6, 1, 4, 9)));
	float team = (rank > 0) ? 1 : Party_Loot();
	if (random() < Bounty_Medkit(rank) * team)
		Loot_Spawn(LOOT_POTION, org + JITTER, 1);
	if (random() < Bounty_Ammo(rank) * team)
		Loot_Ammo(org + JITTER);
	Rune_May(org, rank);
	if (random() < Bounty_Gear(rank) * team)
		Loot_Piece(org, rank);
	// The big ones have something for the others as well, if they are lucky
	if (rank > 0)
		for (i = Party_Bonus(((rank == 2) ? 0.45 : 0.15) * autocvar_qdc_loot); i > 0; i--)
			Loot_Piece(org, rank);
	if (Set_Roll(Bounty_Set(rank)))
		Set_Drop(org, Set_Here());
	if (random() < Bounty_Rune(rank) * team)
		Gem_Drop((rank == 2) ? 0.3 : ((rank == 1) ? 0 : ((rank < 0) ? -0.3 : -0.1)), org);
	if (random() < Bounty_Page(rank))
		Word_Drop(org);
}

// Crates and urns.
void Loot_CrateDrop(vector org)
{
	float r = random();
	if (r < 0.24) Loot_Spawn(LOOT_GOLD, org, ceil((4 + floor(random() * 14)) * GOLD_SHARE));
	else if (r < 0.27) Loot_Spawn(LOOT_POTION, org, 1);
	else if (r < 0.36) Loot_Ammo(org);
	else if (r < 0.37) Loot_Item(org, (random() < 0.3) ? RARITY_ENCHANTED : RARITY_COMMON);
	else if (r < 0.38) Gem_Drop(-0.1, org);
}

// ---------------------------------------------------------------------------
// Things the player asks for from the inventory screen
// ---------------------------------------------------------------------------

// Two gems that are alike become one of the next quality.
void Gem_Fuse(entity p, entity a, entity b)
{
	if (a == b)
		return;
	if (a.it_base != b.it_base || a.it_dmg != b.it_dmg || a.it_dmg >= 4)
	{
		centerprint(p, (a.it_dmg >= 4 && b.it_dmg >= 4) ? "It can't be made any better" : "Only two runes that are just alike\nmake a better one");
		return;
	}
	entity it = Gem_Create(a.it_base, a.it_dmg + 1);
	float gx = b.it_gx, gy = b.it_gy;
	Inv_Give(p, it, FALSE);      // if the pack is full it still fits where b was
	it.classname = "invitem";
	it.owner = p;
	it.it_gx = gx;
	it.it_gy = gy;
	remove(a);
	remove(b);
	centerprint(p, it.netname);
	sound(p, CHAN_ITEM, "misc/medkey.wav", 1, ATTN_NORM);
	sound(p, CHAN_AUTO, "items/protect.wav", 0.5, ATTN_NORM);
	Glory(p.origin, 26);
	Inv_Changed(p);
}

// Set a gem into an item. Only the jeweller can get it out again (vendor.qc), and not even
// she if it was the last one of a runeword (forge.qc).
void Inv_Socket(entity p, entity gem, entity it)
{
	if (gem.it_kind != SLOT_GEM)
		return;
	if (it.it_kind == SLOT_GEM)
	{
		Gem_Fuse(p, gem, it);
		return;
	}
	if (!Item_CanSocket(it) || !it.it_sock)
	{
		centerprint(p, "That has no sockets");
		return;
	}
	if (Item_GemCount(it) >= it.it_sock)
	{
		centerprint(p, "Its sockets are full");
		return;
	}
	float code = (gem.it_base - 18) * 10 + gem.it_dmg;
	if (!it.it_g1) it.it_g1 = code;
	else if (!it.it_g2) it.it_g2 = code;
	else it.it_g3 = code;
	remove(gem);
	if (Word_Match(it))
		Word_Make(p, it);
	Item_Describe(it);
	sound(p, CHAN_ITEM, "misc/medkey.wav", 1, ATTN_NORM);
	Glory(p.origin, 20);
	Inv_Changed(p);
}

void Inv_Use(entity p, entity it)
{
	if (it.it_kind == SLOT_GEM)
		return;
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
		float forc = Item_ForClass(it.it_base);
		if (forc && forc != p.qdc_class)
		{
			sprint(p, strcat("Only a ", Class_Name(forc), " can use that\n"));
			centerprint(p, strcat("Only a ", Class_Name(forc), " can use that"));
			return;
		}
		slot = Inv_SlotFor(p, it);
		// A two-handed weapon needs the other hand empty as well.
		entity second = (slot == SLOT_WEAPON && !Item_OneHanded(it.it_base)) ? Inv_Equipped(p, SLOT_OFF) : world;
		if (second)
		{
			second.it_equip = 0;
			if (!Inv_Place(p, second))
			{
				second.it_equip = SLOT_OFF;
				centerprint(p, "No room in your pack for your other weapon");
				return;
			}
		}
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
				if (second)
					second.it_equip = SLOT_OFF;
				sprint(p, "No room in your pack to swap\n");
				return;
			}
		}
		sound(p, CHAN_ITEM, "weapons/lock4.wav", 0.7, ATTN_NORM);
	}
	Inv_Changed(p);
}

// Dragged to another place in the pack. What lies there changes places with it, or
// makes room somewhere else.
void Inv_Move(entity p, entity it, float gx, float gy)
{
	entity e, o = world;
	float n = 0, ox = it.it_gx, oy = it.it_gy, was = it.it_equip, x, y;
	gx = bound(0, gx, INV_W - it.it_w);
	gy = bound(0, gy, INV_H - it.it_h);
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.owner == p && e != it && !e.it_equip && gx < e.it_gx + e.it_w && e.it_gx < gx + it.it_w && gy < e.it_gy + e.it_h && e.it_gy < gy + it.it_h)
		{
			o = e;
			n++;
		}
	if (n > 1 || (n && was))
	{
		if (was)
			Inv_Use(p, it);         // off it comes, wherever there is room
		return;
	}
	it.it_equip = 0;
	it.it_gx = gx;
	it.it_gy = gy;
	if (o)
	{
		vector ow = [o.it_gx, o.it_gy, 0];
		o.it_gx = o.it_gy = -9;            // out of its own way
		if (Inv_Fits(p, ox, oy, o.it_w, o.it_h, o))
		{
			o.it_gx = ox;
			o.it_gy = oy;
		}
		else
			for (y = 0; y < INV_H && o.it_gx < 0; y++)
				for (x = 0; x < INV_W && o.it_gx < 0; x++)
					if (Inv_Fits(p, x, y, o.it_w, o.it_h, o))
					{
						o.it_gx = x;
						o.it_gy = y;
					}
		if (o.it_gx < 0)
		{
			// Nowhere to go: everything stays where it was
			o.it_gx = ow_x;
			o.it_gy = ow_y;
			it.it_gx = ox;
			it.it_gy = oy;
			return;
		}
	}
	if (was)
		Inv_Changed(p);
	else
		Inv_Send(p);
}

void Inv_Drop(entity p, entity it)
{
	Save_Soon();
	makevectors([0, p.angles_y, 0]);
	it.loot_kind = LOOT_ITEM;
	Loot_Place(it, p.origin + v_forward * 40 + '0 0 8');
	Inv_Changed(p);
}

// What a medkit does. FALSE if there is nothing to mend, or it is too soon.
float Medkit_Heal(entity p)
{
	if (p.health <= 0 || p.health >= p.max_health || time < p.potion_time)
		return FALSE;
	p.potion_time = time + 1;
	Hero_Heal(p, max(60, p.max_health * 0.4) * (Has_Part(p, PT_SPINES) ? 0.5 : 1) * ((p.st_set & pow(2, SET_HOUSE)) ? 0.5 : 1));
	p.stamina = p.stam_max;
	p.winded = FALSE;
	sound(p, CHAN_ITEM, "items/health1.wav", 1, ATTN_NORM);
	particle(p.origin, '0 0 3', 73, 40);
	return TRUE;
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
	if (Medkit_Heal(p))
		p.qdc_potions -= 1;
}

float Class_Starter(float c)
{
	if (c == CLASS_WARDEN) return ITEM_WARAXE;
	if (c == CLASS_HEXBLADE) return ITEM_LONGSWORD;
	if (c == CLASS_VOIDCALLER) return ITEM_STAFF;
	if (c == CLASS_STALKER) return ITEM_BOLTCASTER;
	return ITEM_CLEAVER;
}

// Something plain in the hand of a hero who has lost their weapon
void Class_Arm(entity p)
{
	if (p.qdc_class && !Inv_Equipped(p, SLOT_WEAPON))
		Inv_Give(p, Item_Create(Class_Starter(p.qdc_class), RARITY_COMMON), TRUE);
}

void Class_Aside(entity p, float was, float now);     // wardrobe.qc
void Class_Ask(entity p);

// Starting weapon for each class, already in hand. Not for one who has a weapon.
void Class_GiveStarter(entity p)
{
	if (Inv_Equipped(p, SLOT_WEAPON))
		return;
	float b = Class_Starter(p.qdc_class);
	entity it = Item_Create(b, RARITY_COMMON);
	vector st = Item_BaseStats(b);
	it.it_ipow = 0;
	it.it_dmg = st_x;   // starters always have the plain base damage
	it.it_sock = 1;     // and one socket, so the first gem has a home
	Item_BuildText(it, "", "");
	Inv_Give(p, it, TRUE);
	if (p.qdc_class != CLASS_HEXBLADE || Inv_Equipped(p, SLOT_OFF))
		return;
	// The Hexblade starts with a blade in each hand.
	it = Item_Create(b, RARITY_COMMON);
	it.it_dmg = rint(st_x * 0.8);
	it.it_sock = 0;
	Item_BuildText(it, "", "");
	Inv_Give(p, it, TRUE);
	it.it_equip = SLOT_OFF;
}

float Hero_Expected(entity p);        // heroes.qc
void Player_SetClass(entity p, float c)
{
	float was = p.qdc_class;
	if (c < CLASS_WARDEN || c > CLASS_STALKER)
		return;
	if (was == c || Hero_Expected(p))
		return;
	p.qdc_class = c;
	p.qdc_classstat = c;
	Class_ApplyLook(p);
	Class_Aside(p, was, c);
	Class_GiveStarter(p);
	p.health = 9999;
	Inv_Changed(p);              // (brings the health down to what they have)
	sound(p, CHAN_AUTO, "items/protect.wav", 1, ATTN_NORM);
	particle(p.origin, '0 0 4', 15, 80);
	centerprint(p, strcat("You are a ", Class_Name(c), (place_num != PLACE_TOWN) ? "" : "\nStep into the gate to begin"));
}

void Forge_Ask(entity p, entity it, float type, string said);     // forge.qc
void Forge_Do(entity p, entity it, float type, float work, float a, float price);
float Word_Fits(entity it, float n);
void Word_Learn(entity p, float n);
void Shop_Buy(entity p, float n);
void Shop_Sell(entity p, float n);
void Stash_Put(entity p, entity it, float gx, float gy);     // stash.qc
void Stash_Take(entity p, entity it, float gx, float gy);
void Stash_Move(entity p, entity it, float gx, float gy);
void Skill_Cast(entity p, float n);
void Hero_Handover(entity host, float n, string whom);     // heroes.qc
void Save_Write();
void Rule_Set(entity p, string what, float v);        // rules.qc

// Client console commands ("cmd ...") sent by the client code.
// Testing: the plan of the place you're standing, in the console.
void Goto_Plan()
{
	float tx, ty;
	for (ty = 14; ty > -14; ty--)
	{
		string row = "";
		for (tx = -22; tx < 22; tx++)
			row = strcat(row, (tx || ty) ? chr2str(max(32, Grid_At(floor((self.origin_x - gd_ox) / QDC_TILE) + tx, floor((self.origin_y - gd_oy) / QDC_TILE) + ty))) : "@");
		dprint("PLAN ", row, "\n");
	}
}

void Title_Go(entity p, string what);     // title.qc
void Leave_Command(entity p, float yes);  // leave.qc
void Leave_Forget(entity p);
void SV_ParseClientCommand(string cmd)
{
	float n = tokenize(cmd);
	string c = argv(0);
	if (place_num == PLACE_TITLE)
	{
		if (c == "qdc_title")
			Title_Go(self, argv(1));
		else
			clientcommand(self, cmd);     // "drop" is one: without it nobody hears that somebody left
		return;
	}
	if (c == "qdc_leave")
	{
		Leave_Command(self, stof(argv(1)));
		return;
	}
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
	if (c == "qdc_move")
	{
		entity moved = edict_num(stof(argv(1)));
		if (moved.classname == "invitem" && moved.owner == self && self.health > 0)
			Inv_Move(self, moved, floor(stof(argv(2))), floor(stof(argv(3))));
		return;
	}
	if (c == "qdc_give")
	{
		Player_Give(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_slip")
	{
		Slip_Said(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_word")
	{
		Slip_Word(self, argv(1));
		return;
	}
	if (c == "qdc_sliptest" && cvar("sv_cheats"))
	{
		// Testing: 1 turns the slipgate on, 0 off, 2 says its word
		Slip_Test(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_time")
	{
		// The host may turn the clock: qdc_time 22
		if (self == edict_num(1) && argv(1) != "")
			Clock_Set(stof(argv(1)));
		return;
	}
	if (c == "qdc_rule")
	{
		Rule_Set(self, argv(1), stof(argv(2)));
		return;
	}
	if (c == "qdc_fish")
	{
		Fish_Command(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_pick")
	{
		entity l = edict_num(stof(argv(1)));
		entity had = self.pick_target;
		if (stof(argv(1)) && self.health > 0 && l.classname != "loot" && l.classname != "chest" && l.classname != "townsfolk" && l.classname != "housedoor")
			centerprint(self, "Somebody else has that already");
		self.pick_target = (l && (l.classname == "loot" || l.classname == "townsfolk" || l.classname == "housedoor" || (l.classname == "chest" && l.clickable)) && self.health > 0) ? l : world;
		self.pick_until = time + 12;
		if (self.pick_target != had)
			self.pick_still = 0;         // (clicking the same thing again is no fresh start)
		return;
	}
	if (c == "qdc_store")
	{
		Stash_Put(self, edict_num(stof(argv(1))), (argv(2) != "") ? stof(argv(2)) : -1, stof(argv(3)));
		return;
	}
	if (c == "qdc_fetch")
	{
		Stash_Take(self, edict_num(stof(argv(1))), (argv(2) != "") ? floor(stof(argv(2))) : -1, floor(stof(argv(3))));
		return;
	}
	if (c == "qdc_restow")
	{
		if (argv(3) != "")
			Stash_Move(self, edict_num(stof(argv(1))), stof(argv(2)), stof(argv(3)));
		return;
	}
	if (c == "qdc_socket")
	{
		entity g = edict_num(stof(argv(1)));
		entity t = edict_num(stof(argv(2)));
		if (g.classname == "invitem" && g.owner == self && t.classname == "invitem" && t.owner == self)
			Inv_Socket(self, g, t);
		return;
	}
	if (c == "qdc_forge")
	{
		Forge_Ask(self, edict_num(stof(argv(1))), stof(argv(2)), "");
		return;
	}
	if (c == "qdc_forge_do")
	{
		// (all of them read first: what follows splits up strings of its own)
		float fe = stof(argv(1)), ft = stof(argv(2)), fw = stof(argv(3)), fa = stof(argv(4)), fc = stof(argv(5));
		Forge_Do(self, edict_num(fe), ft, fw, fa, fc);
		return;
	}
	if (c == "qdc_page" && cvar("sv_cheats"))
	{
		// Testing: qdc_page 3 teaches the third runeword, qdc_page 0 leaves a page on the floor,
		// and qdc_runes 4 5 puts five of each rune of the fourth quality in the pack
		if (stof(argv(1)))
			Word_Learn(self, stof(argv(1)));
		else
			Word_Drop(self.origin + '80 0 0');
		return;
	}
	if (c == "qdc_runes" && cvar("sv_cheats"))
	{
		float rq = stof(argv(1)), rn = stof(argv(2)), ri, rk;
		for (ri = 0; ri < rn; ri++)
			for (rk = ITEM_RUBY; rk <= ITEM_DIAMOND; rk++)
				Inv_Give(self, Gem_Create(rk, rq), FALSE);
		Inv_Changed(self);
		return;
	}
	if (c == "qdc_blank" && cvar("sv_cheats"))
	{
		// Testing: qdc_blank 4 2 3 hands over something fit for the fourth runeword and its
		// runes, of the second quality, with the first three of them set in it already
		float bn = stof(argv(1)), bq = max(1, stof(argv(2))), bs = stof(argv(3)), bk;
		string br = Word_Runes(bn);
		entity bi, bg;
		bi = Item_Create(Item_BaseFor(self), 1);
		while (!Word_Fits(bi, bn))
		{
			remove(bi);
			bi = Item_Create(Item_BaseFor(self), 1);
		}
		bi.it_sock = strlen(br);
		Item_Describe(bi);
		Inv_Give(self, bi, FALSE);
		for (bk = 0; bk < strlen(br); bk++)
		{
			bg = Gem_Create(18 + str2chr(br, bk) - '0', bq);
			Inv_Give(self, bg, FALSE);
			if (bk < bs)
				Inv_Socket(self, bg, bi);
		}
		Inv_Changed(self);
		return;
	}
	if (c == "qdc_sheet")
	{
		self.sheet_open = stof(argv(1));
		Sheet_Send(self);
		return;
	}
	if (c == "qdc_talk")
	{
		Folk_Command(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_buy" || c == "qdc_sell")
	{
		if (c == "qdc_buy")
			Shop_Buy(self, stof(argv(1)));
		else
			Shop_Sell(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_savenow")              // the host is about to leave (src/menu)
	{
		if (self == edict_num(1))
			Save_Write();
		return;
	}
	if (c == "qdc_hello")
	{
		Leave_Forget(self);
		Inv_Unsent(self);            // their screen has only just begun
		Inv_Send(self);
		return;
	}
	if (c == "qdc_waiting" || c == "qdc_handover")
	{
		Hero_Handover(self, stof(argv(1)), argv(2));
		return;
	}
	if (c == "qdc_class")
	{
		if (self.qdc_class)
			Class_Ask(self);
		else
			Player_SetClass(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_carve")
	{
		Graft_Key(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_tear")
	{
		Graft_Tear(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_graft" && cvar("sv_cheats"))
	{
		// Testing: qdc_graft 4 2 wears part 4 at grade 2; qdc_graft 4 2 1 leaves it on the ground instead
		vector gv = [stof(argv(1)), stof(argv(2)), stof(argv(3))];
#ifdef TOWER_TEST
		if (gv_z == 2)       // into the weapon
		{
			Flesh_Weapon(self, gv_x, gv_y, "Somebody");
			return;
		}
#endif
		if (gv_z)
			Carcass_Make(self.origin + '70 30 0', gv_x, gv_y, "Somebody");
		else
			Graft_Attach(self, gv_x, gv_y, "Somebody");
		return;
	}
	if (c == "qdc_nemesis" && cvar("sv_cheats"))
	{
		// Testing: the nearest monster kills you (1), or the nemesis comes now (2)
		if (stof(argv(1)) == 2)
			Nem_Comes(self);
		else
		{
			entity nk = Leg_Nearest(self.origin + '0 0 10', 900);
			if (nk)
				T_Damage(self, nk, 9999, '1 0 0', 0, 0, FALSE);
		}
		return;
	}
	if (c == "qdc_cast")
	{
		Skill_Cast(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_wield" && cvar("sv_cheats"))
	{
		// Testing: put these in the hands. qdc_wield 4 1 2 = mace, cleaver, Accursed
		// (read first: making an item splits up strings of its own)
		vector want = [stof(argv(1)), stof(argv(2)), stof(argv(3))];
		float hand;
		for (hand = 0; hand < 2; hand++)
		{
			entity was = Inv_Equipped(self, hand ? SLOT_OFF : SLOT_WEAPON);
			if (was)
				remove(was);
		}
		for (hand = 0; hand < 2; hand++)
			if (hand ? want_y : want_x)
			{
				entity w = Item_Create(hand ? want_y : want_x, want_z);
				Inv_Give(self, w, TRUE);
				w.it_equip = (Item_BaseKind(w.it_base) == SLOT_FOUND) ? SLOT_FOUND : (hand ? SLOT_OFF : SLOT_WEAPON);
				self.qdc_rockets = self.qdc_nails = 50;
			}
		Inv_Changed(self);
		return;
	}
#ifdef TOWER_TEST            // (only in a build made with -DTOWER_TEST: nobody who plays has these)
	if (c == "qdc_ready" && cvar("sv_cheats"))
	{
		Pilot_Ready(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_pilot" && cvar("sv_cheats"))
	{
		Pilot_Start(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_bite" && cvar("sv_cheats") && Made_Bite(self))
		return;           // (testing: a fifth of what the doctor made)
	if (c == "qdc_at" && cvar("sv_cheats"))
	{
		self.max_health = self.health = 9999;
		setorigin(self, [stof(argv(1)), stof(argv(2)), stof(argv(3))]);
		self.safe_org = self.origin;
		return;
	}
	if (c == "qdc_storey" && cvar("sv_cheats") && place_num == PLACE_TOWER)
	{
		Tower_Skip(stof(argv(1)));       // (testing: 1 the lift, 2 the climb, 3 the roof)
		return;
	}
#endif
	if (c == "qdc_goto" && cvar("sv_cheats"))
	{
		// Testing: stand in front of the nth thing of a class, or with a model:
		// qdc_goto trap_crush 2      qdc_goto progs/qdc_cross.mdl
		string wanted = argv(1);
		float nth = stof(argv(2));
		entity g2 = world;
		if (wanted == "place")
		{
			// or in the nth room of a sort:  qdc_goto place R 1
			float pl = str2chr(argv(2), 0), pc;
			nth = stof(argv(3));
			for (pc = 0; pc < cw * ch; pc++)
				if (cell_place[pc] == pl && --nth == 0)
				{
					vector po = [gd_ox + ((pc % cw) * CELL + 8) * QDC_TILE + stof(argv(4)), gd_oy + (floor(pc / cw) * CELL + 3.5) * QDC_TILE + stof(argv(5)), 0];
					setorigin(self, [po_x, po_y, Grid_Height(Grid_AtPoint(po)) + 30]);
				}
			Goto_Plan();
			return;
		}
		if (wanted == "room")
		{
			// or in the nth room made from a drawing in tools/rooms.py, so many units from its middle:
			// qdc_goto room span 1 0 -100
			float rc;
			nth = max(1, stof(argv(3)));
			for (rc = 0; rc < cw * ch; rc++)
				if (cell_room[rc] >= 0 && kit_name[cell_room[rc]] == argv(2) && --nth == 0)
				{
					vector ro = [gd_ox + ((rc % cw) * CELL + 8) * QDC_TILE + stof(argv(4)), gd_oy + (floor(rc / cw) * CELL + 8) * QDC_TILE + stof(argv(5)), 0];
					setorigin(self, [ro_x, ro_y, Grid_Height(Grid_AtPoint(ro)) + 30]);
				}
			return;
		}
		if (wanted == "at")
		{
			// or anywhere on the map:  qdc_goto at -1120 -1696 40
			setorigin(self, [nth, stof(argv(3)), stof(argv(4))]);
			self.velocity = '0 0 0';
			Goto_Plan();
			return;
		}
		if (wanted == "wade")
		{
			// or nowhere: say how many places there are where somebody could stand in water
			vector wv = '0 0 0';
			float wet = 0, stood = 0;
			for (wv_y = world.absmin_y; wv_y < world.absmax_y; wv_y += 24)
				for (wv_x = world.absmin_x; wv_x < world.absmax_x; wv_x += 24)
				{
					wv_z = -9;
					if (pointcontents(wv) != CONTENT_WATER)
						continue;
					wet++;
					wv_z = 9;                 // (its feet on the bed)
					tracebox(wv, VEC_HULL_MIN, VEC_HULL_MAX, wv, MOVE_NOMONSTERS, self);
					if (!trace_startsolid)
					{
						stood++;
						if (stood < nth)
							dprint(sprintf("wade %v\n", wv));
					}
				}
			sprint(self, sprintf("%g spots of water, you can stand in %g\n", wet, stood));
			return;
		}
		if (wanted == "tile")
		{
			// or in front of the nth square of a kind:  qdc_goto tile n 3   (S: a wall inside a room)
			float tx, ty, kind = str2chr(argv(2), 0);
			nth = stof(argv(3));
			for (ty = 0; ty < gd_h; ty++)
				for (tx = 0; tx < gd_w; tx++)
					if ((kind == 'S' ? Grid_Stands(tx, ty) : Grid_At(tx, ty) == kind) && --nth == 0)
						setorigin(self, [gd_ox + (tx + 0.5) * QDC_TILE + stof(argv(4)), gd_oy + (ty + 0.5) * QDC_TILE + stof(argv(5)), Grid_Height(kind) + 30]);
			Goto_Plan();
			return;
		}
		// or by what it has to do with a job (.qu_tag in quests.qc):  qdc_goto tag 101
		if (wanted == "tag")
			g2 = findfloat(world, qu_tag, nth);
		// or by the large chests, 1 to 3 (hoard.qc). One more word opens it:  qdc_goto hoard 2 0 0 open
		else if (wanted == "hoard")
		{
			g2 = findfloat(world, ch_hoard, nth);
			if (g2 && argv(5) == "open")
				Chest_Open(g2);
		}
		else
		{
			do
			{
				g2 = (substring(wanted, 0, 6) == "progs/") ? find(g2, model, wanted) : find(g2, classname, wanted);
				nth--;
			} while (g2 && nth > 0);
		}
		if (g2 && g2.trap_plate && argv(5) == "plate")
			g2 = g2.trap_plate;          // on what sets it off
		if (g2)
		{
			setorigin(self, g2.origin + [stof(argv(3)), stof(argv(4)) - 80, 30]);
			Goto_Plan();
			self.velocity = '0 0 0';
		}
		else
			sprint(self, "none of those here\n");
		return;
	}
	if (c == "qdc_mob" && cvar("sv_cheats"))
	{
		// Testing: monsters from kind a to kind b in rows in front of you, and
		// qdc_kill to blow up everything within reach.
		// A third number, 1 to 3, dresses each in a set of parts and a weapon.
		float mk, last = stof(argv(2)), mi = 0, set = stof(argv(3)), at;
		for (mk = stof(argv(1)); mk <= last; mk++)
		{
			entity mm = Mon_Create(mk, self.origin + [(mi % 5 - 2) * 90, 90 + floor(mi / 5) * 100, 10], 0, FALSE);
			if (set)
			{
				for (at = 0; at < PLACES; at++)
					mm.gr_k[at] = at * 3 + set;
				mm.worn_base = ITEM_WARAXE;
				mm.angles = '0 290 0';
				Worn_Show(mm);
			}
			mi++;
		}
		return;
	}
	if (c == "qdc_power" && cvar("sv_cheats"))
	{
		// Testing: qdc_power 13 makes the nearest monster lay mines (PW_ in defs.qc)
		entity pm = Leg_Nearest(self.origin, 900);
		if (pm)
		{
			pm.enemy = self;
			if (argv(1) == "mine")           // just one, a little way up the screen
				Power_Mine(pm, self.origin + '0 220 0', 20);
			else
				Power_Cast(pm, stof(argv(1)), self.origin, 10);
		}
		return;
	}
	if (c == "qdc_pack" && cvar("sv_cheats"))
	{
		// Testing: a pack with some of everything in it. Experience too.
		float pi, pn = stof(argv(1));
		Xp_Give(self, stof(argv(2)));
		for (pi = 0; pi < pn; pi++)
			Inv_Give(self, Item_Create(1 + (pi * 5) % 23, 1 + pi % 3), pi < 5);
		Inv_Changed(self);
		return;
	}
	if (c == "qdc_kill" && cvar("sv_cheats"))
	{
		entity mv;
		if (argv(1) == "lock")           // or only the lock on the way out
		{
			for (mv = find(world, classname, "exit"); mv; mv = find(mv, classname, "exit"))
				mv.trap_state = 1;
			return;
		}
		for (mv = findradius(self.origin, 600); mv; mv = mv.chain)
			if (mv.flags & FL_MONSTER)
				T_Damage(mv, self, mv.health + 200, normalize(mv.origin - self.origin), 0, 0, 0);
		return;
	}
	if (c == "qdc_set" && cvar("sv_cheats"))
	{
		// Testing: a whole set, put on. qdc_set <1 to 4> [how many pieces]
		float sp, sn = stof(argv(2));
		if (!sn) sn = 4;
		for (sp = 0; sp < sn; sp++)
			Inv_Give(self, Set_Create(100 + stof(argv(1)) * 10 + sp), TRUE);
		Inv_Changed(self);
		return;
	}
	if (c == "qdc_spill" && cvar("sv_cheats"))
	{
		// Testing: one of every weapon on the ground, in a ring.
		float b, a = 0;
		for (b = 1; b <= ITEM_ROCKETS; b++)
			if (Item_BaseKind(b) == SLOT_WEAPON || Item_BaseKind(b) == SLOT_FOUND)
			{
				Loot_Drop(Item_Create(b, a % 4), self.origin + [cos(a * 0.524) * 130, sin(a * 0.524) * 110, 10]);
				a++;
			}
		return;
	}
	if (c == "qdc_learn")
	{
		Skill_Buy(self, stof(argv(1)));
		return;
	}
	if (c == "qdc_unlearn")
	{
		if (level_num)
			centerprint(self, "You can only do that in the town");
		else
		{
			Skill_Reset(self);
			Inv_Changed(self);
		}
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
