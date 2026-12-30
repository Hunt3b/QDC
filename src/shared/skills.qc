// skills.qc
// The skill trees, shared by the server (which applies them) and the client
// (which draws them). Every class has twelve skills in four columns. The
// first three are mostly for hurting things. The fourth never is: it makes the
// hero, or everybody near, better for a while.
//
//   top row      an ability with a key of its own (E, R, F, T) and a cooldown
//   middle row   a lasting bonus
//   bottom row   something extra for the ability above
//
// A skill needs one point in the one above it, and enough levels. The
// numbers that matter are in Skill_Num: change them there and both the game
// and the text on the screen follow.

#define SKILLS 12              // 9, 10 and 11 are the fourth column
#define SKILL_MAX 5            // points a skill can take
#define LEVEL_MAX 40

float SK_COL(float i) { return (i > 8) ? 3 : i % 3; }
float SK_ROW(float i) { return (i > 8) ? i - 9 : floor(i / 3); }

// Does this class have it?
float Skill_Exists(float c, float i) { return c && i >= 0 && i < SKILLS; }

// The skill above it, -1 = it's an ability, at the top
float Skill_Above(float i) { return (i < 3 || i == 9) ? -1 : ((i > 9) ? i - 1 : i - 3); }

// Which skill the keys E, R, F and T use (0 to 3)
float Skill_OnKey(float n) { return (n == 3) ? 9 : n; }

// The level you need for each skill
float Skill_Level(float i)
{
	switch (i)
	{
	case 0: return 1;
	case 1: return 3;
	case 2: return 5;
	case 3: return 2;
	case 4: return 4;
	case 5: return 6;
	case 6: return 4;
	case 7: return 6;
	case 9: return 2;
	case 10: return 4;
	case 11: return 6;
	}
	return 8;
}

// Experience needed to go from this level to the next
// (about six levels in the first run through the four dungeons, then slower)
float Level_Need(float l) { return 400 + 620 * (l - 1); }

string Skill_Name(float c, float i)
{
	if (i > 8)
		switch ((i - 9) * 10 + c)
		{
		case 1: return "Iron Oath";
		case 11: return "Stone Blood";
		case 21: return "An Eye for an Eye";
		case 2: return "Blood Price";
		case 12: return "Red Thirst";
		case 22: return "Never Enough";
		case 3: return "Circle of Mending";
		case 13: return "Lifeline";
		case 23: return "Last Light";
		case 4: return "Grave Shroud";
		case 14: return "From the Dark";
		case 24: return "Pack Hunter";
		}
	switch (c * 10 + i)
	{
	case 10: return "Whirlwind";
	case 11: return "Ground Slam";
	case 12: return "War Cry";
	case 13: return "Butcher";
	case 14: return "Thick Hide";
	case 15: return "Old Blood";
	case 16: return "Red Harvest";
	case 17: return "Aftershock";
	case 18: return "Dread";
	case 20: return "Blood Dash";
	case 21: return "Hell Blades";
	case 22: return "Blood Nova";
	case 23: return "Keen Edge";
	case 24: return "Quick Hands";
	case 25: return "Blood Pact";
	case 26: return "Open Veins";
	case 27: return "More Blades";
	case 28: return "Boiling Blood";
	case 30: return "Frost Nova";
	case 31: return "Blink";
	case 32: return "Storm Call";
	case 33: return "Conductor";
	case 34: return "Grounding";
	case 35: return "Quickening";
	case 36: return "Shatter";
	case 37: return "Afterimage";
	case 38: return "Eye of the Storm";
	case 40: return "Volley";
	case 41: return "Shadow Roll";
	case 42: return "Rain of Bolts";
	case 43: return "Marksman";
	case 44: return "Fleet";
	case 45: return "Steady Hand";
	case 46: return "Impaler";
	case 47: return "Caltrops";
	case 48: return "Venom Rain";
	}
	return "";
}

// The number a skill is worth at a rank (what the text calls #).
float Skill_Num(float c, float i, float r)
{
	if (r < 1)
		return 0;
	if (i > 8)
		switch ((i - 9) * 10 + c)
		{
		case 1: return 12 + 5 * r;     // % less damage taken
		case 11: return 0.3 + 0.3 * r; // % of full health a second
		case 21: return 20 + 15 * r;   // % of your damage
		case 2: return 10 + 5 * r;     // % attack speed
		case 12: return 0.6 * r;       // % life steal
		case 22: return 0.4 * r;       // seconds
		case 3: return 2.5 + 0.5 * r;  // % of full health a second
		case 13: return 0.8 * r;       // % of the damage dealt
		case 23: return 7 * r;         // % less damage taken
		case 4: return 2.5 + 0.7 * r;  // seconds
		case 14: return 30 + 20 * r;   // % more damage, once
		case 24: return 5 + 3 * r;     // % speed
		}
	switch (c * 10 + i)
	{
	case 10: return 24 + 9 * r;       // % of your damage, four times a second
	case 11: return 95 + 34 * r;     // % damage
	case 12: return 15 + 5 * r;       // % more damage
	case 13: return 5 * r;
	case 14: return 2 * r;
	case 15: return 12 * r;
	case 16: return 0.2 * r;          // % of health per monster struck
	case 17: return 2 + r;            // lines of spikes
	case 18: return 6 * r;            // % more damage taken
	case 20: return 70 + 28 * r;
	case 21: return 20 + 8 * r;
	case 22: return 80 + 34 * r;
	case 23: return 3 * r;
	case 24: return 4 * r;
	case 25: return 0.5 * r;
	case 26: return 20 * r;           // % of your damage as bleeding
	case 27: return r;
	case 28: return 12 * r;
	case 30: return 55 + 23 * r;
	case 31: return 7.5 - 0.5 * r;    // seconds
	case 32: return 42 + 17 * r;
	case 33: return 5 * r;
	case 34: return 2 * r;
	case 35: return 4 * r;
	case 36: return 10 * r;
	case 37: return 80 + 40 * r;
	case 38: return r;
	case 40: return 32 + 10 * r;
	case 41: return 6.5 - 0.5 * r;
	case 42: return 28 + 11 * r;
	case 43: return 3 * r;
	case 44: return 3 * r;
	case 45: return 5 * r;
	case 46: return r;
	case 47: return 1 + r;
	case 48: return 15 * r;
	}
	return 0;
}

string Skill_Text(float c, float i)
{
	if (i > 8)
		switch ((i - 9) * 10 + c)
		{
		case 1: return "You swear to stand: for 9 seconds you and friends nearby take #% less damage, and every monster that hears it turns on you.";
		case 11: return "Whoever stands under your Iron Oath gets back #% of their health a second.";
		case 21: return "Whatever strikes somebody under your Iron Oath up close is struck back for #% of your damage.";
		case 2: return "Pay a tenth of your health. For 10 seconds you attack #% faster and move 15% faster.";
		case 12: return "+#% life steal for as long as Blood Price lasts.";
		case 22: return "Every kill makes Blood Price last # seconds longer.";
		case 3: return "A circle of pale light where you point, for 7 seconds. Every hero standing in it gets back #% of their health a second, attacks 12% faster, and stops burning or being poisoned.";
		case 13: return "#% of the damage you do goes to whichever hero nearby is worst hurt, you included.";
		case 23: return "Heroes in your Circle of Mending take #% less damage, and one who has fallen gets up again there at once. It costs the team no life.";
		case 4: return "Fade from sight for # seconds. Monsters lose you, and you move 20% faster. Attacking ends it. Only bosses still know where you are.";
		case 14: return "The attack that ends your Grave Shroud deals #% more damage.";
		case 24: return "When your Grave Shroud ends, you and friends nearby attack and move #% faster for 6 seconds.";
		}
	switch (c * 10 + i)
	{
	case 10: return "Spin through the crowd for 2 seconds, striking everything around you four times a second for #% damage. You can walk while you spin.";
	case 11: return "Smash the ground: #% damage to everything near you, thrown back and stunned.";
	case 12: return "You and friends nearby deal #% more damage and gain 5 armour for 8 seconds. Monsters that hear it hit weaker.";
	case 13: return "+#% damage";
	case 14: return "+# armour";
	case 15: return "+# health";
	case 16: return "Whirlwind heals #% of your health for every monster it strikes.";
	case 17: return "Ground Slam sends # lines of spikes out through the floor.";
	case 18: return "Monsters that hear your War Cry take #% more damage from everyone.";
	case 20: return "Cut through everything between you and the cursor for #% damage. Nothing can touch you on the way.";
	case 21: return "Four burning swords circle you for 8 seconds. Each strike deals #% damage.";
	case 22: return "A ring of blood bursts from you for #% damage. Every monster it hits heals you 1.5%.";
	case 23: return "+#% critical chance";
	case 24: return "+#% attack speed";
	case 25: return "+#% life steal and 5 health for each point";
	case 26: return "Blood Dash leaves wounds that bleed for #% damage a second.";
	case 27: return "Hell Blades calls # more swords.";
	case 28: return "Blood Nova sets fire to all it hits for # a second and burns the floor.";
	case 30: return "A burst of cold: #% damage around you, and most things freeze solid.";
	case 31: return "Step through the void to the cursor, over pits too. Ready again in # seconds.";
	case 32: return "A storm hangs where you point for 6 seconds. Each bolt deals #% damage.";
	case 33: return "+#% damage";
	case 34: return "+# armour and 5 health for each point";
	case 35: return "+#% attack speed";
	case 36: return "Slowed and frozen monsters take #% more damage from you.";
	case 37: return "Blink leaves an image of you behind that explodes for #% damage.";
	case 38: return "Storm Call lasts # seconds longer and drags in monsters from far around it.";
	case 40: return "Loose a wide fan of nine bolts for #% damage each.";
	case 41: return "Roll towards the cursor. Nothing can touch you while you roll. Ready again in # seconds.";
	case 42: return "Bolts rain where you point for 4 seconds, five times a second, for #% damage.";
	case 43: return "+#% critical chance";
	case 44: return "+#% move speed";
	case 45: return "+#% damage";
	case 46: return "Volley's bolts fly through # more bodies.";
	case 47: return "Shadow Roll scatters # mines behind you.";
	case 48: return "Rain of Bolts poisons what it hits for #% damage a second.";
	}
	return "";
}

// Seconds before an ability is ready again
float Skill_Cooldown(float c, float i, float r)
{
	if (i == 9) return (c == 3) ? 18 : 24;
	switch (c * 10 + i)
	{
	case 10: return 10;
	case 11: return 11;
	case 12: return 22;
	case 20: return 7;
	case 21: return 18;
	case 22: return 13;
	case 30: return 10;
	case 31: return Skill_Num(3, 1, r);
	case 32: return 20;
	case 40: return 8;
	case 41: return Skill_Num(4, 1, r);
	case 42: return 16;
	}
	return 10;
}
