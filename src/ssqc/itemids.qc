// itemids.qc
// A number for every base item. What they are is in items.qc.

// Base items
#define ITEM_CLEAVER   1
#define ITEM_LONGSWORD 2
#define ITEM_WARAXE    3
#define ITEM_MACE      4
#define ITEM_STAFF     5
#define ITEM_BOLTCASTER 6
#define ITEM_HELM      7
#define ITEM_HAUBERK   8
#define ITEM_GAUNTLETS 9
#define ITEM_GREAVES   10
#define ITEM_RING      11
#define ITEM_AMULET    12
#define ITEM_HELLBLADE 13
#define ITEM_STORMROD  14
#define ITEM_REPEATER  15
#define ITEM_GRENADES  16
#define ITEM_NAILGUN   17
#define ITEM_ROCKETS   18
// Seconds between two shots
#define NAILGUN_GAP 0.13
#define GRENADES_GAP 0.9
#define ROCKETS_GAP 1.1
// Gems, in the same order as Gem_Text below
#define ITEM_RUBY      19
#define ITEM_SAPPHIRE  20
#define ITEM_EMERALD   21
#define ITEM_TOPAZ     22
#define ITEM_AMETHYST  23
#define ITEM_DIAMOND   24
#define ITEM_BELT      25
#define ITEM_COUNT     25
// (26 is the shotgun everybody has, 30 to 35 are what shops sell)
#define ITEM_RUNEAXE   40        // these are only found in the north: runes.qc
#define ITEM_RUNESWORD 41
#define ITEM_RUNESTAFF 42
#define ITEM_WHALEBOW  43
#define ITEM_TALISMAN  44
#define ITEM_PELT      45
#define IS_GEM(b)      ((b) >= ITEM_RUBY && (b) <= ITEM_DIAMOND)
