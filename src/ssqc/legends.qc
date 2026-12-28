// legends.qc
// The legendary items. Each is one of a kind: fixed bonuses, and a power of
// its own that changes how you play. The boss always drops one; named
// monsters often do.

#define LEG_COUNT 38         // and one more that isn't lying about anywhere

string Leg_Name(float l)
{
	if (l > 100)
		return Set_Piece(l);
	switch (l)
	{
	case 1: return "Gravemaker";
	case 2: return "The Bell of Thorn Hollow";
	case 3: return "Weeping Edge";
	case 4: return "Kindred of Ash";
	case 5: return "Choir of the Drowned";
	case 6: return "The Shambler's Spine";
	case 7: return "Mother of Nails";
	case 8: return "Whisper in the Walls";
	case 9: return "Crown of the Nameless";
	case 10: return "Skin of the Furnace";
	case 11: return "The Butcher's Hands";
	case 12: return "Cinder Treads";
	case 13: return "Eye of the Deep";
	case 14: return "Last Breath";
	case 15: return "Hymn of Ruin";
	case 16: return "The Plague Pot";
	case 17: return "Starfall";
	case 18: return "The Long Teeth";
	case 19: return "Widow's Wheel";
	case 20: return "The Hungry Dark";
	case 21: return "Hail of Needles";
	case 22: return "The Walking Storm";
	case 23: return "Mother of Many";
	case 24: return "The Seeking Choir";
	case 25: return "Furnace Breath";
	case 26: return "The Surgeon's Hands";
	case 27: return "Second Skin";
	case 28: return "Crown of Many Eyes";
	case 29: return "Marrowdrinker";
	case 30: return "The Flayer";
	case 31: return "The Last Mile";
	case 32: return "Barrow Ring";
	case 33: return "Winter's Teeth";
	case 34: return "Saltwife";
	case 35: return "The Hangman's Slack";
	case 36: return "Girdle of Small Bones";
	case 37: return "The Pallbearers' Strap";
	case 38: return "Cartridge Saint";
	case 39: return "The Creance";
	}
	return "Relic";
}

float Leg_Base(float l)
{
	switch (l)
	{
	case 1: return ITEM_WARAXE;
	case 2: return ITEM_MACE;
	case 3: return ITEM_LONGSWORD;
	case 4: return ITEM_HELLBLADE;
	case 5: return ITEM_STAFF;
	case 6: return ITEM_STORMROD;
	case 7: return ITEM_BOLTCASTER;
	case 8: return ITEM_REPEATER;
	case 9: return ITEM_HELM;
	case 10: return ITEM_HAUBERK;
	case 11: return ITEM_GAUNTLETS;
	case 12: return ITEM_GREAVES;
	case 13: return ITEM_RING;
	case 14: return ITEM_AMULET;
	case 15: return ITEM_ROCKETS;
	case 17: return ITEM_STAFF;
	case 18: return ITEM_WARAXE;
	case 19: return ITEM_LONGSWORD;
	case 20: return ITEM_AMULET;
	case 21: return ITEM_REPEATER;
	case 22: return ITEM_STORMROD;
	case 24: return ITEM_ROCKETS;
	case 25: return ITEM_HELLBLADE;
	case 26: return ITEM_GAUNTLETS;
	case 27: return ITEM_HAUBERK;
	case 28: return ITEM_HELM;
	case 29: return ITEM_MACE;
	case 30: return ITEM_CLEAVER;
	case 31: return ITEM_GREAVES;
	case 32: return ITEM_RING;
	case 33: return ITEM_NAILGUN;
	case 34: return ITEM_BOLTCASTER;
	case 35: case 36: case 37: case 38: case 39: return ITEM_BELT;
	}
	return ITEM_GRENADES;
}

float Leg_Bits(float l)
{
	switch (l)
	{
	case 1: return LP_CORPSE;
	case 2: return LP_NOVA;
	case 3: return LP_ECHO;
	case 4: return LP_SKULLS;
	case 5: return LP_CORPSE;
	case 6: return LP_STORM;
	case 7: return LP_PIERCE;
	case 8: return LP_FRENZY;
	case 9: return LP_STORM;
	case 10: return LP_THORNS;
	case 11: return LP_FRENZY;
	case 12: return LP_TRAIL;
	case 13: return LP_ECHO;
	case 14: return LP_REVIVE;
	case 15:
	case 16:
	case 23:
	case 24: return LP_TRIPLE;
	case 27: return LP_SKIN;
	case 28: return LP_SKULLS;
	case 30: return LP_FLAY;
	case 31: return LP_FRENZY;
	case 32: return LP_NOVA;
	case 34: return LP_CORPSE;
	case 35: return LP_REVIVE;
	case 36: return LP_SKULLS;
	case 37: return LP_THORNS;
	case 39: return LP_ECHO;
	}
	return 0;
}

// Some have one of the strange attacks as well, or instead (powers.qc).
float Leg_Pow(float l)
{
	switch (l)
	{
	case 17: return PW_METEOR;
	case 18: return PW_SPIKES;
	case 19: return PW_SAW;
	case 20: return PW_VORTEX;
	case 21: return PW_SPIRAL;
	case 22: return PW_THUNDER;
	case 23: return PW_CLUSTER;
	case 24: return PW_HOMING;
	case 25: return PW_FAN;
	case 29: return PW_SPIKES;
	case 33: return PW_TRIPLE;
	case 38: return PW_SPIRAL;
	}
	return 0;
}

string Leg_Power(float l)
{
	switch (Leg_Bits(l))
	{
	case LP_CORPSE: return "Whatever you kill explodes";
	case LP_NOVA: return "Every heavy attack rings out a wave of frost";
	case LP_ECHO: return "One attack in four strikes twice";
	case LP_SKULLS: return "Every heavy attack looses three burning skulls";
	case LP_STORM: return "Lightning seeks out enemies near you";
	case LP_THORNS: return "Anything that hits you burns";
	case LP_FRENZY: return "Each kill speeds up your attacks for 6 seconds";
	case LP_TRAIL: return "You leave fire where you walk";
	case LP_REVIVE: return "Cheat death once every two minutes";
	case LP_PIERCE: return "Your bolts fly through three more bodies";
	case LP_SKIN: return "Your grafts cost you no health";
	case LP_FLAY: return "Parts you cut out are two grades better";
	}
	return "Fires three at once";
}

entity Leg_Create(float l)
{
	entity it = Item_Create(Leg_Base(l), RARITY_COMMON);
	vector st = Item_BaseStats(it.it_base);
	it.it_rarity = RARITY_LEGENDARY;
	it.it_ipow = it.it_rmul = 0;
	it.it_leg = l;
	it.af_pow = Leg_Pow(l);
	it.af_dmg = it.af_spd = it.af_armor = it.af_hp = it.af_leech = it.af_move = it.af_crit = 0;
	it.af_fire = it.af_cold = it.af_pois = 0;
	it.af_graft = it.af_stam = it.af_thorn = it.af_feast = 0;
	it.af_rfire = it.af_rcold = it.af_rpois = it.af_rstorm = it.af_rall = 0;
	it.it_dmg = rint(st_x * ((it.it_kind == SLOT_WEAPON) ? 1.15 : 1) * ((it.it_kind == SLOT_WEAPON || it.it_kind == SLOT_FOUND) ? Iron(item_power) : item_power));
	if (Item_CanSocket(it))
		it.it_sock = 2;
	switch (l)
	{
	case 1: it.af_dmg = 18; it.af_hp = 20; break;
	case 2: it.af_dmg = 14; it.af_cold = 6; it.af_armor = 3; break;
	case 3: it.af_spd = 10; it.af_leech = 4; it.af_crit = 4; break;
	case 4: it.af_dmg = 14; it.af_fire = 6; break;
	case 5: it.af_pois = 8; it.af_chain = 2; break;
	case 6: it.af_spd = 13; it.af_chain = 2; it.af_crit = 4; break;
	case 7: it.af_split = 2; it.af_dmg = 4; break;
	case 8: it.af_split = 1; it.af_cold = 4; it.af_crit = 4; break;
	case 9: it.it_dmg += 2; it.af_hp = 28; it.af_crit = 3; break;
	case 10: it.it_dmg += 4; it.af_hp = 48; break;
	case 11: it.it_dmg += 2; it.af_dmg = 11; it.af_leech = 1; break;
	case 12: it.it_dmg += 1; it.af_move = 11; it.af_fire = 3; break;
	case 13: it.af_crit = 7; it.af_dmg = 7; break;
	case 14: it.af_hp = 40; it.af_armor = 3; break;
	case 15: it.af_fire = 8; break;
	case 16: it.af_pois = 10; break;
	case 17: it.af_dmg = 11; it.af_fire = 4; it.af_chain = 1; break;
	case 18: it.af_dmg = 16; it.af_leech = 2; break;
	case 19: it.af_spd = 8; it.af_dmg = 11; it.af_crit = 3; break;
	case 20: it.af_hp = 24; it.af_dmg = 9; break;
	case 21: it.af_spd = 8; it.af_split = 1; break;
	case 22: it.af_dmg = 9; it.af_cold = 3; it.af_chain = 1; break;
	case 24: it.af_fire = 4; break;
	case 25: it.af_dmg = 9; it.af_fire = 8; break;
	case 26: it.it_dmg += 1; it.af_graft = 2; it.af_crit = 4; it.af_hp = 15; break;
	case 27: it.it_dmg += 3; it.af_graft = 1; it.af_hp = 20; break;
	case 28: it.it_dmg += 1; it.af_graft = 1; it.af_crit = 5; break;
	case 29: it.af_dmg = 12; it.af_feast = 7; it.af_leech = 2; break;
	case 30: it.af_dmg = 10; it.af_spd = 7; it.af_feast = 3; break;
	case 31: it.it_dmg += 1; it.af_stam = 60; it.af_move = 8; break;
	case 32: it.af_thorn = 22; it.af_armor = 3; it.af_hp = 18; break;
	case 33: it.af_cold = 6; break;
	case 34: it.af_split = 1; it.af_pois = 6; it.af_dmg = 8; break;
	case 35: it.it_dmg += 1; it.af_hp = 30; it.af_stam = 30; break;
	case 36: it.it_dmg += 1; it.af_feast = 5; it.af_graft = 1; break;
	case 37: it.it_dmg += 3; it.af_hp = 36; it.af_thorn = 16; break;
	case 39: it.it_dmg += 2; it.af_hp = 40; it.af_move = 8; it.af_crit = 5; it.af_feast = 5; break;
	case 38: it.af_move = 6; it.af_stam = 35; it.af_hp = 16; break;
	}
	// The flat ones grow with the loot, like everyone else's.
	it.af_fire = rint(it.af_fire * item_power);
	it.af_cold = rint(it.af_cold * item_power);
	it.af_pois = rint(it.af_pois * item_power);
	it.af_hp = rint(it.af_hp * item_power);
	it.af_thorn = rint(it.af_thorn * item_power);
	it.af_feast = rint(it.af_feast * item_power);
	Item_BuildText(it, "", "");
	return it;
}

// Somewhere a legendary might lie. On the first way down it is only something good.
entity Leg_May()
{
	return Rare_May() ? Leg_Random() : Item_Create(Item_RandomBase(), RARITY_ACCURSED);
}

// A legendary somebody in the party can use, and doesn't already carry.
entity Leg_Random()
{
	float l = 1, i;
	entity e;
	for (i = 0; i < 40; i++)
	{
		l = 1 + floor(random() * LEG_COUNT);
		float ok = TRUE, c = Item_ForClass(Leg_Base(l));
		if (c)
		{
			ok = FALSE;
			for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
				if (e.qdc_class == c) ok = TRUE;
		}
		for (e = findfloat(world, it_leg, l); e; e = findfloat(e, it_leg, l))
			ok = FALSE;
		if (ok)
			break;
	}
	return Leg_Create(l);
}

// ---------------------------------------------------------------------------
// What the powers do
// ---------------------------------------------------------------------------

// Something this player just hit or killed counts towards their powers.
void Leg_Kill(entity p, entity victim)
{
	Set_Kill(p);
	Rune_Kill(p);
	if (p.st_leg & LP_FRENZY)
	{
		p.frenzy = (time < p.frenzy_until) ? min(8, p.frenzy + 1) : 1;
		p.frenzy_until = time + 6;
	}
	// Never Enough
	if (p.haste_kind == HASTE_BLOOD && time < p.haste_until && p.sk[11])
		p.haste_until = min(time + 15, p.haste_until + Sk(p, 11));
	if (p.st_feast && p.health > 0)
		Hero_Heal(p, p.st_feast);
	if (Has_Part(p, PT_HOUND))
	{
		p.stamina = p.stam_max;
		p.winded = FALSE;
	}
	if (p.st_leg & LP_CORPSE)
		Boom_Later(victim.origin, p, 15 + p.st_dmg * 0.5, 120, 0.15, FALSE);
}

entity Leg_Nearest(vector org, float range)
{
	entity best = world, e = findradius(org, range);
	while (e)
	{
		if (e.classname == "enemy" && e.health > 0 && e.takedamage)
		{
			float d = vlen(e.origin - org);
			if (d < range)
			{
				traceline(org, (e.absmin + e.absmax) * 0.5, MOVE_NOMONSTERS, e);
				if (trace_fraction == 1 || trace_ent == e)
				{
					best = e;
					range = d;
				}
			}
		}
		e = e.chain;
	}
	return best;
}

void Power_Heavy(entity p, float pw, vector dir);
void Graft_Heavy(entity p, vector dir);
void Leg_Heavy(entity p, vector dir)
{
	if (p.gr_pack)
		Graft_Heavy(p, dir);
	if (p.st_pow)
		Power_Heavy(p, p.st_pow, dir);
	if (p.st_pow2 && p.st_pow2 != p.st_pow)
		Power_Heavy(p, p.st_pow2, dir);
	if (p.st_fleshpow && p.st_fleshpow != p.st_pow && p.st_fleshpow != p.st_pow2)
		Power_Heavy(p, p.st_fleshpow, dir);
	Rune_Heavy(p, dir);
	if (p.st_leg & LP_NOVA)
		Frost_Nova(p, 200, max(10, p.st_cold));
	if (p.st_leg & LP_SKULLS)
	{
		float i, yaw = vectoyaw(dir);
		sound(p, CHAN_BODY, "hknight/attack1.wav", 1, ATTN_NORM);
		for (i = -1; i <= 1; i++)
		{
			float a = (yaw + i * 40) * M_PI / 180;
			entity m = Missile_Fire(p, p.origin + '0 0 16', [cos(a) * 330, sin(a) * 330, 0], "progs/lavaball.mdl", p.st_dmg * 0.6);
			m.scale = 0.45;
			m.effects = EF_DIMLIGHT;
			m.mi_fire = 10;
			m.mi_home = 0.35;
			m.count = 234;
			m.enemy = Leg_Nearest(p.origin + '0 0 10' + dir * 120, 420);
			if (m.enemy)
			{
				m.attack_finished = time + 2.5;
				m.think = Missile_Home;
				m.nextthink = time + 0.15;
			}
			else
				m.nextthink = time + 1.5;
		}
	}
}

// Every frame, for powers that work by themselves.
void Leg_Frame()
{
	if ((self.st_leg & LP_STORM) && time > self.leg_ready)
	{
		entity t = Leg_Nearest(self.origin + '0 0 10', 280);
		self.leg_ready = time + (t ? 1.8 : 0.4);
		if (t)
		{
			te_lightning1(t, t.origin + '0 0 190', t.origin);
			sound(t, CHAN_BODY, "weapons/lstart.wav", 0.7, ATTN_NORM);
			T_Damage(t, self, 12 + self.st_dmg * 0.6, FlatDir(self.origin, t.origin), 60, 0, FALSE);
		}
	}
	if ((self.st_leg & LP_TRAIL) && time > self.trail_time && vlen(self.velocity) > 60 && (self.flags & FL_ONGROUND))
	{
		self.trail_time = time + 0.3;
		Patch_Leave(self, self.origin, 8 * item_power, 0, 2.6);
	}
}
