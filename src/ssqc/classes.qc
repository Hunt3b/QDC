#pragma warning disable F326
// classes.qc
// The four classes from the design doc, one per Gauntlet archetype.
// For now everyone fights in melee; bows and magic come in later phases, so
// each class's weapon style shows up as different attack speed, damage,
// reach and toughness.
//
//   Warden      (Warrior)  heavy melee and armour: slowest swings, hits hardest, most health
//   Hexblade    (Valkyrie) melee + Blood magic:    quick swings, heals a little from every hit
//   Voidcaller  (Wizard)   Void and Storm magic:   slow staff with long reach, least health
//   Stalker     (Elf)      bows and light blades:  fastest swings and feet, frequent crits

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
	if (c == CLASS_VOIDCALLER) return 1.15;
	if (c == CLASS_STALKER) return 0.7;
	return 1;
}

float Class_Damage(float c)
{
	if (c == CLASS_WARDEN) return 1.3;
	if (c == CLASS_HEXBLADE) return 1.05;
	if (c == CLASS_VOIDCALLER) return 0.9;
	if (c == CLASS_STALKER) return 0.75;
	return 1;
}

float Class_Move(float c)
{
	if (c == CLASS_WARDEN) return 0.95;
	if (c == CLASS_STALKER) return 1.15;
	return 1;
}

float Class_Armor(float c)  { return (c == CLASS_WARDEN) ? 3 : 0; }
float Class_Leech(float c)  { return (c == CLASS_HEXBLADE) ? 6 : 0; }
float Class_Crit(float c)   { return (c == CLASS_STALKER) ? 15 : 0; }
float Class_Reach(float c)  { return (c == CLASS_VOIDCALLER) ? 12 : 0; }

// The look: Quake shirt/pants colours, a whole-body tint, size and a glow.
void Class_ApplyLook(entity p)
{
	float c = p.qdc_class;
	p.scale = 1;
	p.effects = EF_DIMLIGHT;
	if (c == CLASS_WARDEN)
	{
		setcolor(p, 0 * 16 + 13);          // steel grey and blue
		p.qdc_tint = '0.85 0.9 1.15';
		p.scale = 1.12;
	}
	else if (c == CLASS_HEXBLADE)
	{
		setcolor(p, 4 * 16 + 4);           // blood red
		p.qdc_tint = '1.3 0.75 0.75';
		p.effects = EF_DIMLIGHT | EF_RED;
	}
	else if (c == CLASS_VOIDCALLER)
	{
		setcolor(p, 9 * 16 + 8);           // violet
		p.qdc_tint = '0.85 0.65 1.35';
		p.effects = EF_DIMLIGHT | EF_BLUE;
	}
	else if (c == CLASS_STALKER)
	{
		setcolor(p, 3 * 16 + 11);          // forest green
		p.qdc_tint = '0.75 1.15 0.75';
		p.scale = 0.92;
	}
	else
	{
		setcolor(p, 1 * 16 + 1);           // drab brown: no class yet
		p.qdc_tint = '0 0 0';
	}
	if (!p.flash_until)
		p.colormod = p.qdc_tint;
}
