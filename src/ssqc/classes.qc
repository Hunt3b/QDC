#pragma warning disable F326
// classes.qc
// The four classes from the design doc, one per Gauntlet archetype.
// Each fights with its own kind of weapon, using Quake's own models:
//
//   Warden      (Warrior)  the axe: slowest swings, hits hardest, most health
//   Hexblade    (Valkyrie) the hell knight's sword and body: quick, heals from every hit
//   Voidcaller  (Wizard)   the shambler's lightning: jumps between enemies, least health
//   Stalker     (Elf)      an enforcer's laser, turned blue: long range, fast feet, crits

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

string Class_Model(float c)
{
	if (c == CLASS_HEXBLADE) return "progs/hknight.mdl";
	if (c == CLASS_STALKER) return "progs/enforcer.mdl";
	return "progs/player.mdl";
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

// Animation ranges of each class's model: first frame and number of frames.
.float pa_run, pa_runn, pa_stand, pa_standn, pa_pain, pa_painn, pa_die, pa_dien;
.float pa_att1, pa_att2, pa_att3, pa_attn, pa_attn3;

void Class_Anims(entity p)
{
	float c = p.qdc_class;
	if (c == CLASS_HEXBLADE)         // hell knight
	{
		p.pa_run = 29; p.pa_runn = 8; p.pa_stand = 0; p.pa_standn = 9;
		p.pa_pain = 37; p.pa_painn = 5; p.pa_die = 42; p.pa_dien = 12;
		p.pa_att1 = 112; p.pa_att2 = 133; p.pa_att3 = 122; p.pa_attn = 10; p.pa_attn3 = 11;
	}
	else if (c == CLASS_STALKER)     // enforcer
	{
		p.pa_run = 23; p.pa_runn = 8; p.pa_stand = 0; p.pa_standn = 7;
		p.pa_pain = 66; p.pa_painn = 4; p.pa_die = 41; p.pa_dien = 14;
		p.pa_att1 = 34; p.pa_att2 = 34; p.pa_att3 = 31; p.pa_attn = 4; p.pa_attn3 = 8;
	}
	else if (c == CLASS_VOIDCALLER)  // Quake's ranger, casting
	{
		p.pa_run = 6; p.pa_runn = 6; p.pa_stand = 12; p.pa_standn = 5;
		p.pa_pain = 35; p.pa_painn = 6; p.pa_die = 50; p.pa_dien = 11;
		p.pa_att1 = 107; p.pa_att2 = 107; p.pa_att3 = 113; p.pa_attn = 6; p.pa_attn3 = 6;
	}
	else                             // Quake's ranger with the axe
	{
		p.pa_run = 0; p.pa_runn = 6; p.pa_stand = 17; p.pa_standn = 12;
		p.pa_pain = 29; p.pa_painn = 6; p.pa_die = 41; p.pa_dien = 9;
		p.pa_att1 = 119; p.pa_att2 = 125; p.pa_att3 = 137; p.pa_attn = 6; p.pa_attn3 = 6;
	}
}

// The look: Quake shirt/pants colours, a whole-body tint, size and a glow.
void Class_ApplyLook(entity p)
{
	float c = p.qdc_class;
	setmodel(p, Class_Model(c));
	setsize(p, VEC_HULL_MIN, VEC_HULL_MAX);
	Class_Anims(p);
	p.frame = p.pa_stand;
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
		p.qdc_tint = '1.7 0.55 0.5';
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
		p.qdc_tint = '0.6 1.35 0.7';
		p.scale = 0.95;
	}
	else
	{
		setcolor(p, 1 * 16 + 1);           // drab brown: no class yet
		p.qdc_tint = '0 0 0';
	}
	if (!p.flash_until)
		p.colormod = p.qdc_tint;
}
