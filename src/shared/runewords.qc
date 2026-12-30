// runewords.qc
// The runewords: certain runes, set in a certain order into a thing with exactly that many
// sockets, make something else of it. Both sides have the list: the server makes them
// (ssqc/forge.qc), and the pack shows the ones a hero has read about (csqc/forge.qc).
//
// A new one needs a line in each of the functions below, its powers in Word_Powers in
// ssqc/forge.qc, and WORDS counted up. Don't change the number of an old one: heroes and
// their things are saved with it. (There is room for 24.)

// Affixes
#define AFX_DMG   1
#define AFX_SPD   2
#define AFX_ARMOR 3
#define AFX_HP    4
#define AFX_LEECH 5
#define AFX_MOVE  6
#define AFX_CRIT  7
#define AFX_COUNT 7        // the ones any item can roll
#define AFX_EXPLODE 8      // weapons only: every third attack explodes
#define AFX_CHAIN 9        // Voidcaller weapons: lightning jumps further
#define AFX_SPLIT 10       // Stalker weapons: more bolts per shot
#define AFX_FIRE  11       // weapons only: burning, freezing, poison
#define AFX_COLD  12
#define AFX_POIS  13
#define AFX_GRAFT 14       // any item can roll these four as well
#define AFX_STAM  15
#define AFX_THORN 16
#define AFX_FEAST 17
#define AFX_RFIRE 18       // these five: anything you wear, never a weapon
#define AFX_RCOLD 19
#define AFX_RPOIS 20
#define AFX_RSTORM 21
#define AFX_RALL  22       // relics and rings only

#define WORDS 12
#define WORD_WEAPON 1
#define WORD_WORN 2            // a helmet or armour

string Word_Name(float n)
{
	switch (n)
	{
	case 1: return "Candlemas";
	case 2: return "Black Ice";
	case 3: return "Widow's Due";
	case 4: return "Thunderhead";
	case 5: return "Harvest Home";
	case 6: return "Say It Twice";
	case 7: return "The Last Word";
	case 8: return "No Rest";
	case 9: return "Shut Door";
	case 10: return "Warm Hearth";
	case 11: return "Not Today";
	case 12: return "Weathercock";
	}
	return "";
}

// 1 Fire, 2 Frost, 3 Venom, 4 Storm, 5 Blood, 6 Iron, from the first socket on
string Word_Runes(float n)
{
	switch (n)
	{
	case 1: return "16";
	case 2: return "24";
	case 3: return "53";
	case 4: return "442";
	case 5: return "561";
	case 6: return "464";
	case 7: return "665";
	case 8: return "352";
	case 9: return "62";
	case 10: return "15";
	case 11: return "52";
	case 12: return "43";
	}
	return "";
}

float Word_Where(float n) { return (n <= 8) ? WORD_WEAPON : WORD_WORN; }

// Its three bonuses, each AFX_* x 100 + how much of it, for ordinary runes
vector Word_Gives(float n)
{
	switch (n)
	{
	case 1: return [AFX_FIRE * 100 + 6, AFX_DMG * 100 + 12, 0];
	case 2: return [AFX_COLD * 100 + 5, AFX_SPD * 100 + 9, 0];
	case 3: return [AFX_POIS * 100 + 6, AFX_LEECH * 100 + 1, 0];
	case 4: return [AFX_SPD * 100 + 12, AFX_COLD * 100 + 4, AFX_CRIT * 100 + 4];
	case 5: return [AFX_DMG * 100 + 16, AFX_FIRE * 100 + 6, AFX_HP * 100 + 20];
	case 6: return [AFX_SPD * 100 + 10, AFX_CRIT * 100 + 6, 0];
	case 7: return [AFX_DMG * 100 + 18, AFX_LEECH * 100 + 1, 0];
	case 8: return [AFX_POIS * 100 + 7, AFX_COLD * 100 + 5, AFX_FEAST * 100 + 3];
	case 9: return [AFX_ARMOR * 100 + 5, AFX_RCOLD * 100 + 15, 0];
	case 10: return [AFX_HP * 100 + 30, AFX_RFIRE * 100 + 15, 0];
	case 11: return [AFX_HP * 100 + 26, AFX_ARMOR * 100 + 3, 0];
	case 12: return [AFX_MOVE * 100 + 8, AFX_CRIT * 100 + 4, AFX_RSTORM * 100 + 15];
	}
	return '0 0 0';
}

string Word_Power(float n)
{
	switch (n)
	{
	case 1: return "You leave fire where you walk";
	case 2: return "Every heavy attack rings out a wave of frost";
	case 3: return "Each kill speeds up your attacks for 6 seconds";
	case 4: return "Lightning seeks out enemies near you";
	case 5: return "Whatever you kill explodes";
	case 6: return "One attack in four strikes twice";
	case 7: return "Whatever you leave with less than a sixth of its health dies. Bosses don't";
	case 8: return "Every second thing you kill gets up again as a ghost and fights for you, up to three at once";
	case 9: return "Once every 10 seconds a blow does nothing to you";
	case 10: return "Anything that hits you burns";
	case 11: return "Cheat death once every two minutes";
	case 12: return "When you land from a jump the ground breaks: 130% of your damage all round, and they stagger";
	}
	return "";
}

// What a bonus is called, without a number
string Affix_Called(float a)
{
	switch (a)
	{
	case AFX_DMG: return "damage";
	case AFX_SPD: return "attack speed";
	case AFX_ARMOR: return "armour";
	case AFX_HP: return "health";
	case AFX_LEECH: return "life steal";
	case AFX_MOVE: return "move speed";
	case AFX_CRIT: return "critical chance";
	case AFX_EXPLODE: return "explosions";
	case AFX_CHAIN: return "lightning jumps";
	case AFX_SPLIT: return "more bolts";
	case AFX_FIRE: return "fire damage";
	case AFX_COLD: return "cold damage";
	case AFX_POIS: return "poison damage";
	case AFX_STAM: return "stamina";
	case AFX_THORN: return "harm to whatever strikes you";
	case AFX_FEAST: return "health for every kill";
	case AFX_RFIRE: return "fire resistance";
	case AFX_RCOLD: return "cold resistance";
	case AFX_RPOIS: return "poison resistance";
	case AFX_RSTORM: return "lightning resistance";
	}
	return "";
}

string Rune_Called(float type)
{
	switch (type)
	{
	case 1: return "Fire";
	case 2: return "Frost";
	case 3: return "Venom";
	case 4: return "Storm";
	case 5: return "Blood";
	}
	return "Iron";
}


float Word_Known(float bits, float n) { return floor(bits / pow(2, n - 1)) % 2; }

// "Blood, Iron, Fire"
string Word_Spelled(float n)
{
	string r = Word_Runes(n), s = "";
	float i;
	for (i = 0; i < strlen(r); i++)
		s = strcat(s, i ? ", " : "", Rune_Called(str2chr(r, i) - '0'));
	return s;
}
string Word_Into(float n) { return strcat((Word_Where(n) == WORD_WEAPON) ? "a weapon" : "a helmet or armour", sprintf(" with %g sockets", strlen(Word_Runes(n)))); }
