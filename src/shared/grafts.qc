// grafts.qc (shared)
// The parts that can be cut off a monster and sewn onto a hero: what they are
// called, what they give and what they take. What they do is in
// ssqc/grafts.qc, how they look in csqc/grafts.qc and tools/make_grafts.py.
//
// A body has four places for one: arm, eyes, heart, back. Four kinds fit each,
// and the number of a part also says where it goes: 1 to 3 the arm, 4 to 6 the
// eyes and so on, then a fourth of each from 13 on, and from 17 on the four that only the
// Masterpiece has (ssqc/crake.qc). Nothing else ever wears or drops those.
//
// A part can go into the weapon in your hand instead. What it does there is
// something else (Flesh_Text below).

#define PT_SHAMBLER 1
#define PT_SAW      2
#define PT_GUN      3
#define PT_STITCHED 4
#define PT_HUNTER   5
#define PT_CLUSTER  6
#define PT_HEART    7
#define PT_FURNACE  8
#define PT_HOUND    9
#define PT_WINGS    10
#define PT_LEGS     11
#define PT_SPINES   12
#define PT_TENTACLE 13
#define PT_WIDOW    14
#define PT_CELL     15
#define PT_SHELL    16
#define PT_COUNT    16        // the ones that can turn up on anybody
#define PT_FIST     17
#define PT_ROD      18
#define PT_STORM    19
#define PT_HANDS    20
#define PT_ALL      20

#define PLACE_ARM   0
#define PLACE_EYES  1
#define PLACE_HEART 2
#define PLACE_BACK  3
#define PLACES      4

#define GRADE_MAX   9
#define GRAFT_COST  8          // percent of your health, for every part you wear
#define CARVE_TIME  2.6        // seconds of holding still
#define CARVE_REACH 100
#define FLESH_COST  4          // and for a weapon that has been fed one, while you hold it
#define CORRUPT_PRICE 3        // with this many, vendors charge more
#define CORRUPT_BEAST 4        // with this many the wards burn you, and the beast is yours

float Part_Place(float k) { return (k > 16) ? k - 17 : (k > 12) ? k - 13 : floor((k - 1) / 3); }

string Place_Name(float s)
{
	if (s == PLACE_ARM) return "Arm";
	if (s == PLACE_EYES) return "Eyes";
	if (s == PLACE_HEART) return "Heart";
	return "Back";
}

string Part_Name(float k)
{
	switch (k)
	{
	case PT_SHAMBLER: return "Shambler Arm";
	case PT_SAW: return "Butcher's Saw";
	case PT_GUN: return "Soldier's Gun Arm";
	case PT_STITCHED: return "Stitched Eyes";
	case PT_HUNTER: return "Hunter's Eyes";
	case PT_CLUSTER: return "Hatched Eyes";
	case PT_HEART: return "Second Heart";
	case PT_FURNACE: return "Furnace Heart";
	case PT_HOUND: return "Hound's Heart";
	case PT_WINGS: return "Scrag Wings";
	case PT_LEGS: return "Vore Legs";
	case PT_SPINES: return "Spines";
	case PT_TENTACLE: return "Drowned Arm";
	case PT_WIDOW: return "Widow's Eyes";
	case PT_CELL: return "Enforcer's Cell";
	case PT_SHELL: return "Carapace";
	case PT_FIST: return "Thunder Fist";
	case PT_ROD: return "Lightning Rod";
	case PT_STORM: return "Storm Heart";
	case PT_HANDS: return "Spare Hands";
	}
	return "Nothing";
}

string Part_Model(float k)
{
	switch (k)
	{
	case PT_SHAMBLER: return "progs/qdc_g_shambler.mdl";
	case PT_SAW: return "progs/qdc_g_saw.mdl";
	case PT_GUN: return "progs/qdc_g_gun.mdl";
	case PT_STITCHED: return "progs/qdc_g_stitched.mdl";
	case PT_HUNTER: return "progs/qdc_g_hunter.mdl";
	case PT_CLUSTER: return "progs/qdc_g_cluster.mdl";
	case PT_HEART: return "progs/qdc_g_heart.mdl";
	case PT_FURNACE: return "progs/qdc_g_furnace.mdl";
	case PT_HOUND: return "progs/qdc_g_hound.mdl";
	case PT_WINGS: return "progs/qdc_g_wings.mdl";
	case PT_LEGS: return "progs/qdc_g_legs.mdl";
	case PT_TENTACLE: return "progs/qdc_g_tentacle.mdl";
	case PT_WIDOW: return "progs/qdc_g_widow.mdl";
	case PT_CELL: return "progs/qdc_g_cell.mdl";
	case PT_SHELL: return "progs/qdc_g_shell.mdl";
	case PT_FIST: return "progs/qdc_g_fist.mdl";
	case PT_ROD: return "progs/qdc_g_rod.mdl";
	case PT_STORM: return "progs/qdc_g_storm.mdl";
	case PT_HANDS: return "progs/qdc_g_hands.mdl";
	}
	return "progs/qdc_g_spines.mdl";
}

// The one number that grows with a part's grade.
float Part_Num(float k, float g)
{
	switch (k)
	{
	case PT_SHAMBLER: return 90 + 25 * g;
	case PT_SAW: return 75 + 20 * g;
	case PT_GUN: return 40 + 12 * g;
	case PT_STITCHED: return 70 + 30 * g;
	case PT_HUNTER: return 10 + 3 * g;
	case PT_CLUSTER: return 14 + 3 * g;
	case PT_HEART: return 25 + 7 * g;
	case PT_FURNACE: return 4 + 3 * g;
	case PT_HOUND: return 60 + 20 * g;
	case PT_WINGS: return min(95, 45 + 8 * g);
	case PT_LEGS: return 70 + 25 * g;
	case PT_SPINES: return 60 + 30 * g;
	case PT_TENTACLE: return 50 + 20 * g;
	case PT_WIDOW: return 18 + 7 * g;
	case PT_CELL: return max(5, 17 - 1.5 * g);
	case PT_SHELL: return 4 + 3 * g;
	case PT_FIST: return 80 + 25 * g;
	case PT_ROD: return 60 + 30 * g;
	case PT_STORM: return 150 + 60 * g;
	case PT_HANDS: return 8 + 3 * g;
	}
	return 0;
}

// What it gives, with # for the number
string Part_Gift(float k)
{
	switch (k)
	{
	case PT_SHAMBLER: return "Heavy attacks throw lightning for #% of your damage";
	case PT_SAW: return "Heavy attacks send a saw blade out and back, #% damage";
	case PT_GUN: return "Fires at whatever is near by itself, #% damage a burst";
	case PT_STITCHED: return "You see monsters through walls. Those that haven't noticed you take #% more damage";
	case PT_HUNTER: return "+#% critical chance";
	case PT_CLUSTER: return "#% of blows miss you: you saw them coming";
	case PT_HEART: return "Once a level you get up after dying, with #% health";
	case PT_FURNACE: return "Everything near you burns for # a second";
	case PT_HOUND: return "+#% stamina, and every kill gives you your breath back";
	case PT_WINGS: return "You glide when you jump. Traps and burning floors hurt #% less";
	case PT_LEGS: return "Throws a pod that hunts down monsters, #% damage";
	case PT_SPINES: return "Whatever strikes you up close takes #% of your damage";
	case PT_TENTACLE: return "Heavy attacks drag everything in front of you closer, for #% of your damage";
	case PT_WIDOW: return "Whatever is burning, poisoned or frozen takes #% more damage from you";
	case PT_CELL: return "A field swallows one blow whole, every # seconds";
	case PT_SHELL: return "+# armour, and nothing pushes you about";
	case PT_FIST: return "Heavy attacks break the floor: everything round you takes #% of your damage and is thrown back";
	case PT_ROD: return "In a fight, lightning strikes your enemy every 4 seconds for #% of your damage";
	case PT_STORM: return "What hurts you charges it. Full, it goes off round you for #% of your damage, and heals you";
	case PT_HANDS: return "They hit whatever you hit: every blow lands a second time, for #% of it";
	}
	return "";
}

string Part_Price(float k)
{
	switch (k)
	{
	case PT_SHAMBLER: return "That hand can't hold a weapon. Two-handed ones swing 15% slower";
	case PT_SAW: return "That hand can't hold a weapon, and every swing costs stamina";
	case PT_GUN: return "That hand can't hold a weapon, and the noise wakes things up";
	case PT_STITCHED: return "Bright light blinds you";
	case PT_HUNTER: return "You can no longer read a map";
	case PT_CLUSTER: return "The dark closes in around you";
	case PT_HEART: return "Monsters can hear it beating";
	case PT_FURNACE: return "Your wounds no longer close by themselves";
	case PT_HOUND: return "You bleed: 12% more damage taken";
	case PT_WINGS: return "A quarter less armour, and blows throw you twice as far";
	case PT_LEGS: return "You walk 10% slower";
	case PT_SPINES: return "Medkits only heal half as much";
	case PT_TENTACLE: return "That hand can't hold a weapon, and coins slip out of it: a quarter less gold";
	case PT_WIDOW: return "You see everything eight times over: attacks are 10% slower";
	case PT_CELL: return "Every blow it swallows takes your breath with it";
	case PT_SHELL: return "Half the stamina";
	case PT_FIST: return "That hand can't hold a weapon, and every heavy attack takes a quarter of your breath";
	case PT_ROD: return "One bolt in six picks you instead";
	case PT_STORM: return "Everything hurts you 15% more";
	case PT_HANDS: return "They won't leave the straps alone: a fifth less armour";
	}
	return "";
}

string Part_Text(float k, float g)
{
	string s = Part_Gift(k);
	float at = strstrofs(s, "#");
	return strcat(substring(s, 0, at), ftos(Part_Num(k, g)), substring(s, at + 1, -1));
}

string Grade_Name(float g)
{
	tokenize("I II III IV V VI VII VIII IX X XI XII XIII XIV XV");
	return argv(bound(1, g, 15) - 1);
}

// Four parts in one number, three bits for each place: which of its kinds (0 = none).
float Parts_Get(float packed, float s)
{
	float i = floor(packed / pow(8, s)) % 8;
	return i ? ((i > 4) ? 17 + s : (i > 3) ? 13 + s : s * 3 + i) : 0;
}
float Parts_Bits(float k) { return k ? ((k > 16) ? 5 : (k > 12) ? 4 : 1 + (k - 1) % 3) * pow(8, Part_Place(k)) : 0; }

// ---------------------------------------------------------------------------
// The same parts, sewn into a weapon
// ---------------------------------------------------------------------------
#define MADE_FLESH 0.6         // the Masterpiece's do the same in a weapon, for this much
float Flesh_Num(float k, float g)
{
	switch (k)
	{
	case PT_STITCHED: return 5 + 2 * g;
	case PT_HUNTER: return 8 + 4 * g;
	case PT_HEART: return 0.5 + 0.5 * g;
	case PT_FURNACE: return 4 + 3 * g;
	case PT_HOUND: return 6 + 3 * g;
	case PT_WINGS: return 5 + 2 * g;
	case PT_TENTACLE: return 3 + 1.5 * g;
	case PT_WIDOW: return 5 + 3 * g;
	case PT_CELL: return 18 + 14 * g;
	case PT_SHELL: return 3 + 2 * g;
	case PT_FIST: case PT_ROD: case PT_STORM: case PT_HANDS: return rint(Part_Num(k, g) * MADE_FLESH);
	}
	return 3 + 3 * g;        // the ones with a terrible heavy attack add a little damage
}

string Flesh_Text(float k, float g)
{
	string n = ftos(Flesh_Num(k, g)), also = strcat(", +", n, "% damage");
	switch (k)
	{
	case PT_SHAMBLER: return strcat("Heavy attacks send lightning walking", also);
	case PT_SAW: return strcat("Heavy attacks throw a saw blade", also);
	case PT_GUN: return strcat("Heavy attacks loose a spiral of nails", also);
	case PT_CLUSTER: return strcat("Heavy attacks throw a cluster bomb", also);
	case PT_LEGS: return strcat("Heavy attacks open a vortex", also);
	case PT_SPINES: return strcat("Heavy attacks tear spikes from the floor", also);
	case PT_STITCHED: return strcat("+", n, "% critical chance");
	case PT_HUNTER: return strcat("+", n, "% damage");
	case PT_HEART: return strcat("+", n, "% life steal");
	case PT_FURNACE: return strcat("+", n, " fire damage, burns");
	case PT_HOUND: return strcat("+", n, "% attack speed");
	case PT_WINGS: return strcat("+", n, "% move speed");
	case PT_TENTACLE: return strcat("Every kill gives you ", n, " health");
	case PT_WIDOW: return strcat("+", n, " poison damage, weakens");
	case PT_FIST: return strcat("Heavy attacks break the floor round you, ", n, "% damage");
	case PT_ROD: return strcat("Lightning strikes your enemy every 4 seconds, ", n, "% damage");
	case PT_STORM: return strcat("What hurts you charges it, and then it goes off, ", n, "% damage");
	case PT_HANDS: return strcat("Every blow lands a second time, for ", n, "% of it");
	case PT_CELL: return strcat("Every 3rd attack explodes for ", n);
	}
	return strcat("+", n, " armour while you hold it");
}
