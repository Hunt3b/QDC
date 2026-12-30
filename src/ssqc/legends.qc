// legends.qc
// The legendary items. Each is one of a kind: fixed bonuses, and a power of
// its own that changes how you play. The boss always drops one; named
// monsters often do.

#define LEG_COUNT 50         // number 39 isn't lying about anywhere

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
	case 40: return "The Glass Saint";
	case 41: return "The Ferryman's Purse";
	case 42: return "The Long Way Down";
	case 43: return "The Patient Hands";
	case 44: return "The Stopped Watch";
	case 45: return "Kingsfall";
	case 46: return "Red Arithmetic";
	case 47: return "The Hush";
	case 48: return "Once Bitten";
	case 49: return "The Endless Argument";
	case 50: return "What Follows";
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
	case 40: return ITEM_RING;
	case 41: return ITEM_BELT;
	case 42: return ITEM_GREAVES;
	case 43: return ITEM_GAUNTLETS;
	case 44: return ITEM_AMULET;
	case 45: return ITEM_MACE;
	case 46: return ITEM_LONGSWORD;
	case 47: return ITEM_STAFF;
	case 48: return ITEM_REPEATER;
	case 49: return ITEM_ROCKETS;
	case 50: return ITEM_HELM;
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
	case 40: return LP_GLASS;
	case 41: return LP_COIN;
	case 42: return LP_SLAM;
	case 43: return LP_PATIENT;
	case 44: return LP_STILL;
	case 45: return LP_REAP;
	case 46: return LP_COUNT;
	case 47: return LP_QUIET;
	case 48: return LP_BITE;
	case 49: return LP_REFUND;
	case 50: return LP_GHOST;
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
	case LP_GLASS: return "You deal 30% more damage, and take 30% more";
	case LP_COIN: return "A blow that would kill you costs you 400 gold instead. The price doubles every time, until you leave the place";
	case LP_SLAM: return "When you land from a jump the ground breaks: 130% of your damage all round, and they stagger";
	case LP_PATIENT: return "Every second you hold back makes your next attack a third stronger, up to three times as strong";
	case LP_STILL: return "Below a third of your health, everything near you stops for 4 seconds. Once a minute";
	case LP_REAP: return "Whatever you leave with less than a sixth of its health dies. Bosses don't";
	case LP_COUNT: return "Every seventh blow that lands strikes four times as hard";
	case LP_QUIET: return "Whatever your lightning finds three times stands silent for a moment";
	case LP_BITE: return "Every bolt in the same body goes in a tenth deeper than the last, up to twice as deep";
	case LP_REFUND: return "A kill gives you a rocket back";
	case LP_GHOST: return "Every fourth thing you kill gets up again as a ghost and goes for the next";
	}
	return "Fires three at once";
}

#define LEG_MORE 1.25
entity Leg_Create(float l)
{
	entity it = Item_Create(Leg_Base(l), RARITY_COMMON);
	vector st = Item_BaseStats(it.it_base);
	it.it_rarity = RARITY_LEGENDARY;
	it.it_ipow = item_power;
	it.it_rmul = 0;
	it.it_leg = l;
	it.af_pow = Leg_Pow(l);
	it.af_dmg = it.af_spd = it.af_armor = it.af_hp = it.af_leech = it.af_move = it.af_crit = 0;
	it.af_fire = it.af_cold = it.af_pois = 0;
	it.af_graft = it.af_stam = it.af_thorn = it.af_feast = 0;
	it.af_rfire = it.af_rcold = it.af_rpois = it.af_rstorm = it.af_rall = 0;
	it.it_dmg = rint(st_x * ((it.it_kind == SLOT_WEAPON) ? 1.25 : 1) * ((it.it_kind == SLOT_WEAPON || it.it_kind == SLOT_FOUND) ? Iron(item_power) : item_power));
	if (Item_CanSocket(it))
		it.it_sock = 2;
	switch (l)
	{
	case 1: it.af_dmg = 18; it.af_hp = 20; break;
	case 2: it.af_dmg = 14; it.af_cold = 6; it.af_armor = 3; break;
	case 3: it.af_spd = 10; it.af_leech = 2; it.af_crit = 4; break;
	case 4: it.af_dmg = 14; it.af_fire = 6; break;
	case 5: it.af_pois = 8; it.af_chain = 2; break;
	case 6: it.af_spd = 13; it.af_chain = 2; it.af_crit = 4; break;
	case 7: it.af_split = 2; it.af_dmg = 4; break;
	case 8: it.af_split = 1; it.af_cold = 4; it.af_crit = 4; break;
	case 9: it.it_dmg += 2; it.af_hp = 28; it.af_crit = 3; break;
	case 10: it.it_dmg += 4; it.af_hp = 48; break;
	case 11: it.it_dmg += 2; it.af_dmg = 11; it.af_leech = 0.5; break;
	case 12: it.it_dmg += 1; it.af_move = 11; it.af_fire = 3; break;
	case 13: it.af_crit = 7; it.af_dmg = 7; break;
	case 14: it.af_hp = 40; it.af_armor = 3; break;
	case 15: it.af_fire = 8; break;
	case 16: it.af_pois = 10; break;
	case 17: it.af_dmg = 11; it.af_fire = 4; it.af_chain = 1; break;
	case 18: it.af_dmg = 16; it.af_leech = 1; break;
	case 19: it.af_spd = 8; it.af_dmg = 11; it.af_crit = 3; break;
	case 20: it.af_hp = 24; it.af_dmg = 9; break;
	case 21: it.af_spd = 8; it.af_split = 1; break;
	case 22: it.af_dmg = 9; it.af_cold = 3; it.af_chain = 1; break;
	case 24: it.af_fire = 4; break;
	case 25: it.af_dmg = 9; it.af_fire = 8; break;
	case 26: it.it_dmg += 1; it.af_graft = 2; it.af_crit = 4; it.af_hp = 15; break;
	case 27: it.it_dmg += 3; it.af_graft = 1; it.af_hp = 20; break;
	case 28: it.it_dmg += 1; it.af_graft = 1; it.af_crit = 5; break;
	case 29: it.af_dmg = 12; it.af_feast = 4; it.af_leech = 1; break;
	case 30: it.af_dmg = 10; it.af_spd = 7; it.af_feast = 2; break;
	case 31: it.it_dmg += 1; it.af_stam = 60; it.af_move = 8; break;
	case 32: it.af_thorn = 22; it.af_armor = 3; it.af_hp = 18; break;
	case 33: it.af_cold = 6; break;
	case 34: it.af_split = 1; it.af_pois = 6; it.af_dmg = 8; break;
	case 35: it.it_dmg += 1; it.af_hp = 30; it.af_stam = 30; break;
	case 36: it.it_dmg += 1; it.af_feast = 3; it.af_graft = 1; break;
	case 37: it.it_dmg += 3; it.af_hp = 36; it.af_thorn = 16; break;
	case 39: it.it_dmg += 2; it.af_hp = 40; it.af_move = 8; it.af_crit = 5; it.af_feast = 3; break;
	case 38: it.af_move = 6; it.af_stam = 35; it.af_hp = 16; break;
	case 40: it.af_crit = 8; it.af_dmg = 8; break;
	case 41: it.it_dmg += 1; it.af_hp = 34; it.af_move = 6; break;
	case 42: it.it_dmg += 2; it.af_move = 10; it.af_hp = 22; break;
	case 43: it.it_dmg += 2; it.af_dmg = 12; it.af_crit = 5; break;
	case 44: it.af_hp = 38; it.af_spd = 7; break;
	case 45: it.af_dmg = 18; it.af_hp = 26; break;
	case 46: it.af_spd = 10; it.af_dmg = 10; it.af_crit = 5; break;
	case 47: it.af_dmg = 10; it.af_chain = 2; it.af_hp = 20; break;
	case 48: it.af_spd = 10; it.af_dmg = 8; it.af_crit = 5; break;
	case 49: it.af_fire = 6; break;
	case 50: it.it_dmg += 2; it.af_hp = 32; it.af_dmg = 8; break;
	}
	// So that something this rare is still worth wearing at the far end of the world
	float pc = LEG_MORE * (1 + (item_power - 1) * 0.4);
	it.af_dmg = rint(it.af_dmg * pc);
	it.af_spd = rint(it.af_spd * pc);
	it.af_crit = rint(it.af_crit * pc);
	it.af_move = rint(it.af_move * (1 + (item_power - 1) * 0.4));
	it.af_armor = rint(it.af_armor * item_power);
	// The flat ones grow with the loot, like everyone else's.
	it.af_fire = rint(it.af_fire * item_power);
	it.af_cold = rint(it.af_cold * item_power);
	it.af_pois = rint(it.af_pois * item_power);
	it.af_hp = rint(it.af_hp * item_power * LEG_MORE);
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
		if (l == 39)
			continue;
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
float Skill_Blast(entity p, vector o, float r, float dmg, float knock, float stun);     // skills.qc
void Skill_Ring(vector o, float r, float col, float n);
entity Leg_Nearest(vector org, float range);
.float leg_count, leg_ghosts, leg_fares, leg_air, leg_slam, leg_still, leg_refund;
.float bit_n, bit_until, hush_n;     // monsters: bolts in it, and how often lightning found it
.entity bit_by;

// What a blow becomes on its way to a monster
float Leg_Strikes(entity e, entity p, float damage)
{
	if (p.st_leg & LP_GLASS)
		damage = damage * GLASS_MORE;
	if (p.st_leg & LP_COUNT)
	{
		p.leg_count += 1;
		if (p.leg_count >= 7)
		{
			p.leg_count = 0;
			damage = damage * 4;
			sound(e, CHAN_AUTO, "weapons/tink1.wav", 1, ATTN_NORM);
			particle(e.origin + '0 0 10', '0 0 2', 73, 50);
		}
	}
	if (p.st_leg & LP_BITE)
	{
		if (time > e.bit_until || e.bit_by != p)
			e.bit_n = 0;
		e.bit_by = p;
		e.bit_until = time + 4;
		damage = damage * (1 + 0.1 * e.bit_n);
		e.bit_n = min(10, e.bit_n + 1);
	}
	if (p.st_leg & LP_QUIET)
	{
		e.hush_n += 1;
		if (e.hush_n >= 3)
		{
			e.hush_n = 0;
			if (e != boss)
				e.stun_until = max(e.stun_until, time + (e.qdc_elite ? 0.4 : 1));
			particle(e.origin + '0 0 20', '0 0 1', 145, 20);
		}
	}
	if ((p.st_leg & LP_REAP) && e != boss && !e.nemesis && e.max_health && e.health - damage < e.max_health / 6)
	{
		damage = max(damage, e.health * 4);         // whatever armour it has
		particle(e.origin + '0 0 20', '0 0 3', 73, 40);
	}
	return damage;
}

// The Ferryman's Purse: somebody is dead unless they can pay.
void Leg_Fare(entity p)
{
	float price = 400 * pow(2, p.leg_fares);
	if (p.qdc_gold < price)
		return;
	p.leg_fares += 1;
	p.qdc_gold -= price;
	p.health = ceil(p.max_health * 0.35);
	p.protect_until = time + 1.5;
	centerprint(p, strcat("You pay ", ftos(price), " gold\n\nThe next time it is ", ftos(price * 2)));
	sound(p, CHAN_AUTO, "qdc/coins.ogg", 1, ATTN_NORM);
	Glory(p.origin, 45);
}

// What waiting has made of the attack that starts now (Player_StartSwing)
float Leg_Patience(entity p, float since)
{
	return (p.st_leg & LP_PATIENT) ? bound(1, 1 + (time - since) / 3, 3) : 1;
}

void Leg_Ghost(entity p, vector o)
{
	entity to = Leg_Nearest(o + '0 0 10', 480);
	if (!to)
		return;
	entity m = Missile_Fire(p, o + '0 0 20', FlatDir(o, to.origin) * 300, "progs/qdc_shade.mdl", 10 + p.st_dmg * 1.6);
	m.scale = 0.7;
	m.alpha = 0.6;
	m.effects = EF_FULLBRIGHT;
	m.mi_home = 0.45;
	m.count = 145;
	m.enemy = to;
	m.attack_finished = time + 3.5;
	m.think = Missile_Home;
	m.nextthink = time + 0.15;
	sound(p, CHAN_AUTO, "wizard/wsight.wav", 0.5, ATTN_NORM);
}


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
	if ((p.st_leg & LP_REFUND) && time > p.leg_refund)
	{
		p.leg_refund = time + 0.05;          // one for a shot, however many it kills
		p.qdc_rockets = min(30, p.qdc_rockets + 1);
	}
	if (p.st_leg & LP_GHOST)
	{
		p.leg_ghosts += 1;
		if (p.leg_ghosts >= 4)
		{
			p.leg_ghosts = 0;
			Leg_Ghost(p, victim.origin);
		}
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
	if (p.gr_pack || p.st_madek)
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
	if (self.st_leg & LP_SLAM)
	{
		// Up long enough to have jumped, and down again
		if (!(self.flags & FL_ONGROUND))
			self.leg_air = self.leg_air ? self.leg_air : time;
		else
		{
			if (self.leg_air && time > self.leg_air + 0.3 && time > self.leg_slam)
			{
				self.leg_slam = time + 1.2;
				Skill_Ring(self.origin, 150, 15, 22);
				te_explosion(self.origin - '0 0 20');
				sound(self, CHAN_AUTO, "weapons/r_exp3.wav", 0.7, ATTN_NORM);
				Skill_Blast(self, self.origin, 150, self.st_dmg * 1.3, 240, 0.8);
			}
			self.leg_air = 0;
		}
	}
	if ((self.st_leg & LP_STILL) && self.health > 0 && self.health < self.max_health / 3 && time > self.leg_still)
	{
		entity f, n;
		self.leg_still = time + 60;
		sound(self, CHAN_AUTO, "qdc/bell.ogg", 0.8, ATTN_NORM);
		Skill_Ring(self.origin, 340, 254, 34);
		for (f = findradius(self.origin, 340); f; f = n)
		{
			n = f.chain;
			if (f.classname == "enemy" && f.health > 0 && f != boss)
				f.stun_until = max(f.stun_until, time + (f.qdc_elite ? 2 : 4));
		}
	}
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
