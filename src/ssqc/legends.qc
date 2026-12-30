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
	case LP_GHOST: return "Every second thing you kill gets up again as a ghost and fights for you for 20 seconds, up to three at once";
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

// What Follows: the dead get up again, on the side of whoever killed them. It is the
// monster itself, see-through and cold blue, with a small mind of its own: it goes for
// whatever is near its hero, and the living turn round and fight it.
#define GHOST_KILLS 2          // every so many kills
#define GHOST_MOST 3           // at once, for each hero
#define GHOST_SECS 20
#define GHOST_HEALTH 400       // some twenty-five blows: places don't make them any harder for it
#define GHOST_FAR 460          // how far off it looks for somebody
.float gh_until, gh_hit, gh_ranged, gh_stuck, gh_mult;
.vector gh_was;
.entity gh_ring;               // the light at its feet: this one is on your side

// Nobody may be left looking at one that is gone.
void Ghost_Leave()
{
	entity e;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
	{
		if (e.enemy == self)
			e.enemy = (self.owner.classname == "player" && self.owner.health > 0) ? self.owner : world;
		if (e.goalentity == self)
			e.goalentity = e.enemy;
	}
	for (e = find(world, classname, "missile"); e; e = find(e, classname, "missile"))
		if (e.enemy == self)
			e.enemy = self.owner;
	if (self.gh_ring)
		remove(self.gh_ring);
	self.gh_ring = world;
	particle(self.origin, '0 0 3', 44, 60);
	sound(self, CHAN_VOICE, "wizard/wdeath.wav", 0.4, ATTN_NORM);
	self.classname = "ghostgone";
	self.takedamage = DAMAGE_NO;
	self.think = SUB_Remove;
	self.nextthink = time + 0.05;
}
void Ghost_Die(entity attacker, float overkill, float heavy) { Ghost_Leave(); }

// Those close by have it to deal with now.
void Ghost_Taunt(float r)
{
	entity e;
	for (e = findradius(self.origin, r); e; e = e.chain)
		if (e.classname == "enemy" && e.health > 0 && e != boss && !e.nemesis && e.enemy && e.enemy.classname == "player" && random() < 0.6)
			e.enemy = e.goalentity = self;
}

void Ghost_Strike(entity e)
{
	entity p = self.owner;
	float dmg = (8 + p.st_dmg * 0.55) * self.gh_mult;
	vector d = FlatDir(self.origin, e.origin);
	if (self.gh_ranged)
	{
		vector from = self.origin + '0 0 16';
		entity m = Missile_Fire(p, from, normalize((e.absmin + e.absmax) * 0.5 - from) * 480, "progs/lavaball.mdl", dmg);
		m.scale = 0.35;
		m.colormod = '0.4 1 1.8';
		m.effects = EF_FULLBRIGHT | EF_BLUE;
		m.count = 44;
		m.enemy = e;
		m.mi_home = 0.35;
		m.attack_finished = time + 2;
		m.think = Missile_Home;
		m.nextthink = time + 0.1;
		sound(self, CHAN_WEAPON, "wizard/wattack.wav", 0.6, ATTN_NORM);
		return;
	}
	sound(self, CHAN_WEAPON, "demon/dhit2.wav", 0.7, ATTN_NORM);
	particle(e.origin + '0 0 10', d * 2, 44, 30);
	rune_busy = TRUE;               // its blows, not the hero's: they set off nothing else
	T_Damage(e, p, dmg, d, 0, 0, FALSE);
	// and half as much for whoever else stands in the way of it
	entity f, nx;
	for (f = findradius(self.origin, 130); f; f = nx)
	{
		nx = f.chain;
		if (f != e && f.classname == "enemy" && f.health > 0 && f.takedamage && FlatDir(self.origin, f.origin) * d > 0
			&& FlatDist(self.origin, BoxNearest(f, self.origin)) - self.maxs_x < 60 && CanSee(self.origin + '0 0 12', f))
			T_Damage(f, p, dmg * 0.5, d, 0, 0, FALSE);
	}
	rune_busy = FALSE;
	Ghost_Taunt(150);
}

void Ghost_To(vector o)
{
	particle(self.origin, '0 0 2', 44, 40);
	setorigin(self, o + '0 0 2');
	self.velocity = '0 0 0';
	particle(self.origin, '0 0 2', 44, 40);
	self.gh_stuck = time;
}

void Ghost_Think()
{
	entity p = self.owner, e = self.enemy;
	float d;
	Flash_Update(self);
	if (HitStop_Frozen())
		return;
	self.nextthink = time + 0.1;
	if (p.classname != "player" || time > self.gh_until)
	{
		Ghost_Leave();
		return;
	}
	self.alpha = 0.75 * bound(0.3, (self.gh_until - time) / 2, 1);
	self.gh_ring.alpha = 0.7 * self.alpha;
	setorigin(self.gh_ring, self.origin + [0, 0, self.mins_z + 3]);
	if (random() < 0.5)
		particle(self.origin + [crandom() * 14, crandom() * 14, crandom() * 20], '0 0 1', 44, 3);
	self.m_f += 1;

	if (self.m_state == MS_DOWN)
	{
		// Up again: it falls over backwards, in time as well
		self.frame = self.fr_die + max(0, self.fn_die - 1 - self.m_f);
		if (self.m_f >= self.fn_die)
		{
			self.m_state = MS_RUN;
			self.m_f = 0;
			self.takedamage = DAMAGE_AIM;
			self.gh_stuck = time;
			Ghost_Taunt(230);
		}
		return;
	}
	if (e && (e.classname != "enemy" || e.health <= 0 || !e.takedamage || vlen(e.origin - p.origin) > 800))
		e = self.enemy = world;
	if (self.m_state == MS_ATTACK)
	{
		self.frame = self.fr_att + self.m_f;
		if (e)
		{
			self.ideal_yaw = vectoyaw(e.origin - self.origin);
			changeyaw();
			if (self.m_f == self.gh_hit)
				Ghost_Strike(e);
		}
		if (self.m_f >= self.fn_att - 1)
		{
			self.m_state = MS_RUN;
			self.m_f = 0;
			self.gh_stuck = time;
		}
		return;
	}
	if (!e)
	{
		entity t = Leg_Nearest(self.origin + '0 0 10', GHOST_FAR);
		if (!t)
			t = Leg_Nearest(p.origin + '0 0 10', GHOST_FAR);
		if (t)
			e = self.enemy = t;
	}
	entity to = e ? e : p;
	d = FlatDist(self.origin, BoxNearest(to, self.origin)) - self.maxs_x;
	if (e && d < (self.gh_ranged ? 260 : 44) && fabs(e.origin_z - self.origin_z) < 100 && CanSee(self.origin + '0 0 12', e))
	{
		self.m_state = MS_ATTACK;
		self.m_f = 0;
		self.frame = self.fr_att;
		return;
	}
	if (!e && d < 70)
	{
		self.frame = self.fr_stand + (self.m_f % self.fn_stand);
		self.gh_stuck = time;
		return;
	}
	self.frame = self.fr_run + (self.m_f % self.fn_run);
	self.goalentity = to;
	self.ideal_yaw = vectoyaw(to.origin - self.origin);
	changeyaw();
	movetogoal(bound(13, self.m_speed * 1.4, 20));
	// Never lost, and never stuck behind something for long
	if (FlatDist(self.origin, self.gh_was) > 24)
	{
		self.gh_was = self.origin;
		self.gh_stuck = time;
	}
	if (time > self.gh_stuck + 1.5 || vlen(self.origin - p.origin) > 900)
		Ghost_To(p.origin);
}

// Which frames it strikes with, as in Mon_TryAttack
void Ghost_Attack(entity e, float ff, float n)
{
	e.fr_att = ff;
	e.fn_att = n;
	e.gh_hit = floor(n * 0.55);
}

void Leg_Ghost(entity p, entity v)
{
	entity e, old = world;
	float n = 0, t = v.qdc_mon;
	if (v == boss || !v.fn_run || !v.fn_die || p.health <= 0)
		return;
	for (e = find(world, classname, "ghost"); e; e = find(e, classname, "ghost"))
		if (e.owner == p)
		{
			n++;
			if (!old || e.gh_until < old.gh_until)
				old = e;
		}
	if (n >= GHOST_MOST)
	{
		entity oself = self;
		self = old;
		Ghost_Leave();
		self = oself;
	}
	e = spawn();
	e.classname = "ghost";
	e.owner = p;
	e.netname = v.netname;
	e.qdc_mon = t;
	Mon_Setup(e, t);
	e.m_heavybody = 0.1;             // it stands its ground
	e.gh_ranged = !e.m_melee;
	e.gh_mult = Mon_Big(t) ? 1.5 : 1;
	if (t == MON_KNIGHT) Ghost_Attack(e, 42, 11);
	else if (t == MON_DOG) Ghost_Attack(e, 0, 8);
	else if (t == MON_OGRE) Ghost_Attack(e, 33, 14);
	else if (t == MON_FIEND) Ghost_Attack(e, 54, 15);
	else if (t == MON_SHAMBLER) Ghost_Attack(e, 35, 12);
	else if (t == MON_HELLKNIGHT) Ghost_Attack(e, 112, 10);
	else if (t == MON_ZOMBIE) Ghost_Attack(e, 52, 13);
	else if (t == MON_GRUNT) Ghost_Attack(e, 81, 9);
	else if (t == MON_ENFORCER) Ghost_Attack(e, 31, 10);
	else if (t == MON_SCRAG) Ghost_Attack(e, 29, 13);
	else if (t == MON_VORE) Ghost_Attack(e, 0, 11);
	else if (t == MON_SPAWN) Ghost_Attack(e, 50, 6);
	else Ghost_Attack(e, 16, 8);
	setmodel(e, Mon_Model(t));
	Mon_Size(e);
	e.solid = SOLID_NOT;             // heroes, bolts and the living go right through it
	e.movetype = MOVETYPE_STEP;
	e.flags = FL_MONSTER | (v.flags & FL_FLY);
	e.yaw_speed = 45;
	e.angles_y = v.angles_y;
	e.scale = bound(0.9, v.scale, 1.25);
	e.health = e.max_health = GHOST_HEALTH;
	e.th_die = Ghost_Die;
	e.qdc_tint = '0.5 1.3 2.4';
	e.colormod = e.qdc_tint;
	e.alpha = 0.75;
	e.drawflags = 6;
	e.abslight = 1;                  // it shines a little by itself
	e.effects = EF_NOSHADOW;
	e.pvsflags = PVSF_IGNOREPVS;
	entity g = spawn();
	e.gh_ring = g;
	setmodel(g, "progs/qdc_ring.mdl");
	g.movetype = MOVETYPE_NOCLIP;
	g.solid = SOLID_NOT;
	g.colormod = '0.3 0.9 1.6';
	g.effects = EF_FULLBRIGHT | EF_NOSHADOW;
	g.scale = Mon_Big(t) ? 2.6 : 1.7;
	g.alpha = 0.5;
	setorigin(g, v.origin + '0 0 -21');
	e.gh_until = time + GHOST_SECS;
	e.gh_was = v.origin;
	e.m_state = MS_DOWN;
	e.frame = e.fr_die + e.fn_die - 1;
	e.think = Ghost_Think;
	e.nextthink = time + 0.35;       // the body falls first
	// Whatever fell into a pit or a fire gets up beside its hero
	vector o = v.origin;
	traceline(o, o - '0 0 90', MOVE_NOMONSTERS, v);
	float c = Contents_At(trace_endpos + '0 0 3');
	if ((!(v.flags & FL_FLY) && trace_fraction == 1) || c == CONTENT_LAVA || c == CONTENT_SLIME)
		o = p.origin;
	setorigin(e, o + '0 0 1');
	Skill_Ring(o, 90, 44, 16);
	particle(o, '0 0 4', 44, 90);
	sound(e, CHAN_VOICE, v.snd_sight, 1, ATTN_NORM);
	sound(e, CHAN_AUTO, "wizard/wsight.wav", 0.8, ATTN_NORM);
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
		if (p.leg_ghosts >= GHOST_KILLS)
		{
			p.leg_ghosts = 0;
			Leg_Ghost(p, victim);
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
