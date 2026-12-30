// bounty.qc
// How much there is to find, and how rare the rare things are. Every chance that has to
// do with loot is in this file, so this is the place to turn it up or down.
//
//   qdc_loot   multiplies gear and runes from monsters and chests (1 = as intended)
//   qdc_rare   multiplies the chance of a legendary and of a piece of a set
//
// Each row below is what a monster of that rank leaves behind: BY_LESSER is one of the
// small ones that come in numbers, BY_PLAIN an ordinary one, BY_ELITE one that glows, and
// BY_NAMED one with a name.

var float autocvar_qdc_loot = 1;
var float autocvar_qdc_rare = 1;

#define BY_LESSER -1
#define BY_PLAIN 0
#define BY_ELITE 1
#define BY_NAMED 2

float By(float rank, float lesser, float plain, float elite, float named)
{
	return (rank < 0) ? lesser : ((rank == 0) ? plain : ((rank == 1) ? elite : named));
}

// Chances, before the size of the team comes into it (party.qc)
float Bounty_Gear(float rank)   { return By(rank, 0.010, 0.034, 0.36, 0.85) * autocvar_qdc_loot; }
float Bounty_Rune(float rank)   { return By(rank, 0.008, 0.018, 0.18, 0.6) * autocvar_qdc_loot; }
float Bounty_Medkit(float rank) { return By(rank, 0.012, 0.03, 0.4, 1); }
float Bounty_Ammo(float rank)   { return By(rank, 0.014, 0.12, 0.5, 1); }
float Bounty_Legend(float rank) { return By(rank, 0, 0.003, 0.006, 0.025); }
float Bounty_Page(float rank)   { return By(rank, 0, 0.0004, 0.006, 0.05) * autocvar_qdc_loot; }
float Bounty_Set(float rank)    { return By(rank, 0, 0, 0.006, 0.04); }

// How often what a chest was going to hold is really in it. A good chest (a purple one)
// inside a level always has its first thing.
#define CHEST_GEAR 0.25
#define CHEST_GEAR_GOOD 0.4
#define CHEST_OPEN 0.55           // out in the open, where the good ones are marked on every map,
#define CHEST_OPEN_PURPLE 0.35    // and how often what is in there is as good as it looks
#define CHEST_RUNE 0.35
#define CHEST_LAUNCHER 0.5
#define CHEST_MEDKIT 0.42
#define CHEST_NAILS 0.6

// Of the gear that falls, how much is a gun, and how much likelier one nobody has is than
// the others (Gun_Kind, items.qc)
#define GUN_SHARE 0.06
#define GUN_NEW 4

// How soon something falls that is picked for the hero who has waited longest: at once this
// often, and so much oftener for each piece that was of no use to them (Item_Lucky, items.qc)
#define LUCK_FIRST 0.08
#define LUCK_STEP 0.05
#define LUCK_MOST 0.35            // but never oftener than this
#define LUCK_WORTH 1.06           // it makes them this much stronger, all in all,
#define LUCK_TRIES 12             // or it is the best of so many,
#define LUCK_PURPLE 9             // the last of which are purple
#define LUCK_POWER 1.04           // and forged as if the place were half a level further on

// Of the lowest quality of rune, how many are left lying (Gem_Drop, items.qc)
#define RUNE_CHIPPED 0.6

// Pages with a runeword on them (forge.qc)
#define BOSS_PAGE_FIRST 0.6
#define BOSS_PAGE_AGAIN 0.3
float Hoard_Page(float k) { return (k == 1) ? 0.05 : ((k == 2) ? 0.25 : 0); }      // (a boss has its own)

#define GOLD_SHARE 0.5            // of what there was before round 39

#define BOSS_LEGEND_FIRST 0.5     // the first time a boss falls,
#define BOSS_LEGEND_AGAIN 0.15    // and every time after that
#define BOSS_SET_FIRST 0.6
#define BOSS_SET_AGAIN 0.25

// The large chest at the end of a place (hoard.qc): one piece for every hero, picked for
// them and as strong as if the place were a level and a half further on
#define HOARD_CORNER 1            // a corner of the country, with one piece or so
#define HOARD_DEEP 2              // the end of a dungeon
#define HOARD_BOSS 3              // where a boss has died, besides what it drops
#define HOARD_BETTER 1.5
#define HOARD_CORNER_MORE 0.35    // a second piece there, and so on, for each hero after the first
float Hoard_Legend(float k)   { return (k == HOARD_CORNER) ? 0.04 : ((k == HOARD_DEEP) ? 0.10 : 0.12); }
float Hoard_Set(float k)      { return (k == HOARD_CORNER) ? 0.05 : ((k == HOARD_DEEP) ? 0.15 : 0.20); }
float Hoard_Launcher(float k) { return (k == HOARD_CORNER) ? 0.1 : 0.25; }
float Hoard_Gold(float k)     { return (k == HOARD_CORNER) ? 90 : ((k == HOARD_DEEP) ? 220 : 320); }

// ---------------------------------------------------------------------------
// The long dry spell: how many pieces of gear have come and gone since the last
// legendary. Nothing for the first few places, and after that the odds climb with
// every one. It is kept with the saved game (qdc_dry, save.qc).
// ---------------------------------------------------------------------------
#define DRY_FREE 50
#define DRY_STEP 25               // this many more double the odds, and again, and so on

float Dry() { return cvar("qdc_dry"); }
void Dry_Set(float n) { cvar_set("qdc_dry", ftos(n)); }
float Dry_Odds() { return 1 + max(0, Dry() - DRY_FREE) / DRY_STEP; }

// Is this one a legendary?
float Legend_Roll(float chance)
{
	if (!Rare_May() || random() >= chance * Dry_Odds() * autocvar_qdc_rare)
		return FALSE;
	Dry_Set(0);
	return TRUE;
}

float Set_Roll(float chance) { return Rare_May() && random() < chance * autocvar_qdc_rare; }

// Blue or purple, for what one of these leaves
float Bounty_Rarity(float rank)
{
	float r = random(), th = min(14, Threat());
	if (rank == BY_NAMED)
		return (r < 0.12 + 0.38 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED;
	if (rank == BY_ELITE)
		return (r < 0.04 + 0.22 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED;
	if (r < 0.01 + th * 0.01)
		return RARITY_ACCURSED;
	return (r < 0.24 + th * 0.04) ? RARITY_ENCHANTED : RARITY_COMMON;
}

// Rockets do more each and are used up faster, and two launchers in three eat them: twice
// as many of those packs as of nails. What the team is carrying counts for more than that.
#define PACK_ROCKETS 3
#define PACK_NAILS 25
float Ammo_Kind()
{
	entity e;
	float r = 2, n = 1;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.it_equip == SLOT_FOUND)
		{
			if (e.it_base == ITEM_NAILGUN) n += 2;
			else r += 2;
		}
	return (random() * (r + n) < r) ? LOOT_ROCKETS : LOOT_NAILS;
}
