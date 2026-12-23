#pragma warning disable F326
// classes.qc
// The four classes from the design doc, one per Gauntlet archetype.
// Each fights with its own kind of weapon:
//
//   Warden      (Warrior)  axes, cleavers and maces: slowest swings, hits hardest, most health
//   Hexblade    (Valkyrie) swords, one in each hand or one huge one: quick, heals from every hit
//   Voidcaller  (Wizard)   staves and lightning: jumps between enemies, least health
//   Stalker     (Elf)      crossbows and repeaters: long range, fast feet, crits

string Class_Name(float c)
{
	if (c == CLASS_WARDEN) return "Warden";
	if (c == CLASS_HEXBLADE) return "Hexblade";
	if (c == CLASS_VOIDCALLER) return "Voidcaller";
	if (c == CLASS_STALKER) return "Stalker";
	return "Wanderer";
}

float Class_Health(float c)
{
	if (c == CLASS_WARDEN) return 200;
	if (c == CLASS_HEXBLADE) return 150;
	if (c == CLASS_VOIDCALLER) return 110;
	if (c == CLASS_STALKER) return 120;
	return 120;
}

// Multiplies swing time: above 1 is slower, below 1 is faster.
float Class_SwingTime(float c)
{
	if (c == CLASS_WARDEN) return 1.3;
	if (c == CLASS_HEXBLADE) return 0.9;
	if (c == CLASS_VOIDCALLER) return 1.4;
	if (c == CLASS_STALKER) return 0.95;
	return 1;
}

float Class_Damage(float c)
{
	if (c == CLASS_WARDEN) return 1.3;
	if (c == CLASS_HEXBLADE) return 1.12;
	return 1;
}

float Class_Style(float c)
{
	if (c == CLASS_VOIDCALLER) return STYLE_STORM;
	if (c == CLASS_STALKER) return STYLE_BOLT;
	return STYLE_MELEE;
}

float Class_Move(float c)
{
	if (c == CLASS_WARDEN) return 0.95;
	if (c == CLASS_STALKER) return 1.15;
	return 1;
}

float Class_Armor(float c)  { return (c == CLASS_WARDEN) ? 3 : ((c == CLASS_HEXBLADE) ? 2 : 0); }
float Class_Leech(float c)  { return (c == CLASS_HEXBLADE) ? 6 : 0; }
float Class_Crit(float c)   { return (c == CLASS_STALKER) ? 10 : 0; }

// The bodies, weapons and animation are all drawn by each player's own game
// (csqc/heroes.qc). What the server sends is a speck whose frame number says
// what the hero is up to.
#define HS_OK     0
#define HS_FROZEN 1      // hit stop: hold the swing where it is
#define HS_AIR    2
#define HS_PAIN   3
#define HS_DEAD   4
#define HS_DASH   5

void Class_ApplyLook(entity p)
{
	float c = p.qdc_class;
	setmodel(p, "progs/qdc_hero.mdl");
	setsize(p, VEC_HULL_MIN, VEC_HULL_MAX);
	p.frame = HS_OK;
	p.scale = 1;
	p.effects = EF_DIMLIGHT;
	p.qdc_tint = '1 1 1';
	if (c == CLASS_WARDEN)
		p.scale = 1.1;
	else if (c == CLASS_HEXBLADE)
		p.effects = EF_DIMLIGHT | EF_RED;
	else if (c == CLASS_VOIDCALLER)
		p.effects = EF_DIMLIGHT | EF_BLUE;
	else if (c == CLASS_STALKER)
		p.scale = 0.98;
	if (!p.flash_until)
		p.colormod = p.qdc_tint;
}
