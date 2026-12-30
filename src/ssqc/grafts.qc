// grafts.qc
// Cutting parts off named monsters and bosses and sewing them onto heroes.
// What each part is called and what it says is in shared/grafts.qc; this file
// is what it does.
//
//   Harvest   a named monster shows its part while it lives, and leaves a
//             carcass when it dies. Hold G beside it to cut the part out.
//   Attach    it goes on there and then, and costs some of your health.
//   Corrupt   the more you wear, the less the town likes you (town.qc,
//             vendor.qc). With all four you can let the beast out.

#define BEAST_TIME 12
#define BEAST_REST 70

.float gr_next, gr_pod, gr_hear, gr_sense, gr_spine, gr_rose;

float Sight_At(float x, float y);
float In_Town(vector o);
void Hero_View(entity p);

float Has_Part(entity p, float k)
{
	float s = Part_Place(k);
	return (p.gr_k[s] == k) ? max(1, p.gr_g[s]) + p.gr_plus : 0;
}

float Graft_Count(entity p)
{
	float i, n = 0;
	for (i = 0; i < PLACES; i++)
		if (p.gr_k[i])
			n++;
	return n;
}

float Graft_ArmTaken(entity p) { return p.gr_k[PLACE_ARM] != 0; }

void Graft_Pack(entity p)
{
	float i, a = 0, b = 0;
	for (i = 0; i < PLACES; i++)
	{
		a += Parts_Bits(p.gr_k[i]);
		b += (p.gr_k[i] ? min(15, p.gr_g[i] + p.gr_plus) : 0) * pow(16, i);
	}
	p.gr_pack = p.qdc_graftstat = a;
	p.qdc_gradestat = b;
	if (p.hero_view)
		p.hero_view.SendFlags = 1;
	if (p.worn_view)
		p.worn_view.SendFlags = 1;
}

// ---------------------------------------------------------------------------
// Numbers: called at the end of Player_RecalcStats
// ---------------------------------------------------------------------------
void Graft_Stats(entity p, float bothhands)
{
	float g = Has_Part(p, PT_HUNTER);
	if (g) p.st_crit += Part_Num(PT_HUNTER, g) / 100;
	if (Graft_ArmTaken(p) && bothhands) p.st_swingtime = p.st_swingtime * 1.15;
	if (Has_Part(p, PT_WINGS)) p.st_armor = p.st_armor * 0.75;
	if (Has_Part(p, PT_LEGS)) p.st_move = p.st_move * 0.9;
	if (Has_Part(p, PT_WIDOW)) p.st_swingtime = p.st_swingtime * 1.1;
	if (Has_Part(p, PT_HANDS)) p.st_armor = rint(p.st_armor * 0.8);
	g = Has_Part(p, PT_SHELL);
	if (g) p.st_armor += Part_Num(PT_SHELL, g);
	if (time < p.beast_until)
	{
		p.st_dmg = p.st_dmg * 1.6;
		p.st_offdmg = p.st_offdmg * 1.6;
		p.st_leech += 3;
		p.st_move = p.st_move * 1.25;
		p.st_swingtime = p.st_swingtime * 0.85;
	}
	float c = p.qdc_class, full = p.stam_max ? p.stamina / p.stam_max : 1;
	p.stam_max = (c == CLASS_WARDEN) ? 6 : ((c == CLASS_STALKER) ? 10 : 7);
	g = Has_Part(p, PT_HOUND);
	if (g) p.stam_max = p.stam_max * (1 + Part_Num(PT_HOUND, g) / 100);
	if (Has_Part(p, PT_SHELL)) p.stam_max = p.stam_max * 0.5;
	p.stam_max = p.stam_max * (1 + p.st_stam / 100);
	p.stamina = p.stam_max * full;
	g = ((p.st_leg & LP_SKIN) ? 0 : Graft_Count(p) * GRAFT_COST) + p.st_flesh * FLESH_COST;
	p.max_health = max(20, rint(p.max_health * (1 - g / 100)));
}

// ---------------------------------------------------------------------------
// Carcasses
// ---------------------------------------------------------------------------

// The parts a kind of monster can have
vector Part_Options(float mon)
{
	switch (mon)
	{
	case MON_GRUNT: return [PT_GUN, PT_GUN, 0];
	case MON_ENFORCER: return [PT_CELL, PT_GUN, 0];
	case MON_MARINE: return [PT_GUN, PT_CELL, 0];
	case MON_DOG: return [PT_HOUND, PT_HOUND, 0];
	case MON_KNIGHT: return [PT_STITCHED, PT_SHELL, 0];
	case MON_ZOMBIE: return [PT_STITCHED, PT_HEART, 0];
	case MON_HUSK: return [PT_TENTACLE, PT_STITCHED, 0];
	case MON_OGRE: return [PT_SAW, PT_HEART, 0];
	case MON_SCRAG: return [PT_WINGS, PT_WIDOW, 0];
	case MON_FIEND: return [PT_HUNTER, PT_SPINES, 0];
	case MON_SPAWN: return [PT_TENTACLE, PT_CLUSTER, 0];
	case MON_VORE: return [PT_LEGS, PT_WIDOW, 0];
	case MON_SHAMBLER: return [PT_SHAMBLER, PT_HEART, 0];
	case MON_HELLKNIGHT: return [PT_FURNACE, PT_HUNTER, 0];
	case MON_CRAB: return [PT_SHELL, PT_SPINES, 0];
	case MON_TREANT: return [PT_SPINES, PT_TENTACLE, 0];
	case MON_LAMB: return [PT_HOUND, PT_STITCHED, 0];
	case MON_HANGER: return [PT_WINGS, PT_STITCHED, 0];
	case MON_WOSE: return [PT_SAW, PT_HUNTER, 0];
	case MON_HAND: return [PT_HUNTER, PT_STITCHED, 0];
	case MON_CARVER: return [PT_SAW, PT_STITCHED, 0];
	case MON_HOOD: return [PT_HUNTER, PT_WINGS, 0];
	case MON_WHELP: return [PT_HOUND, PT_HUNTER, 0];
	case MON_YETI: return [PT_SHAMBLER, PT_STITCHED, 0];
	case MON_BLOODMANE: return [PT_HEART, PT_HUNTER, 0];
	case MON_RIMED: return [PT_GUN, PT_SHELL, 0];
	case MON_MACER: return [PT_SHELL, PT_SAW, 0];
	case MON_BULWARK: return [PT_SHELL, PT_HEART, 0];
	case MON_CENSER: return [PT_FURNACE, PT_CLUSTER, 0];
	case MON_WYRMLING: return [PT_WINGS, PT_FURNACE, 0];
	case MON_DELVER: return [PT_SAW, PT_STITCHED, 0];
	case MON_POWDER: return [PT_CLUSTER, PT_FURNACE, 0];
	case MON_IRONCLAD: return [PT_SHELL, PT_SHAMBLER, 0];
	case MON_CURED: return [PT_STITCHED, PT_HEART, 0];
	case MON_FLENSER: return [PT_HUNTER, PT_LEGS, 0];
	case MON_WETHER: return [PT_SHELL, PT_SHAMBLER, 0];
	case MON_LURE: return [PT_SPINES, PT_SHELL, 0];
	case MON_PLUMB: return [PT_SHELL, PT_GUN, 0];
	}
	return [PT_CLUSTER, PT_WINGS, 0];
}

float Part_WornByTeam(float k)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (Has_Part(p, k))
			return TRUE;
	return FALSE;
}

float Part_Pick(float mon)
{
	vector o = Part_Options(mon);
	float k = (random() < 0.6) ? o_x : o_y;
	if (Part_WornByTeam(k))              // rather something new
		k = (k == o_x) ? o_y : o_x;
	return k;
}

float Part_Grade() { return bound(1, 1 + floor(Threat() / 2.5) + (random() < 0.3), GRADE_MAX); }

float Carcass_Send(entity to, float flags)
{
	WriteByte(MSG_ENTITY, CSENT_CARCASS);
	WriteCoord(MSG_ENTITY, self.origin_x);
	WriteCoord(MSG_ENTITY, self.origin_y);
	WriteCoord(MSG_ENTITY, self.origin_z);
	WriteByte(MSG_ENTITY, self.count);
	WriteByte(MSG_ENTITY, self.height);
	WriteString(MSG_ENTITY, self.netname);
	return TRUE;
}

void Carcass_Think()
{
	self.nextthink = time + 0.4;
	if (Player_Near(self.origin, 500))
		particle(self.origin + [crandom() * 14, crandom() * 14, 14], '0 0 1', 73, 5);
}

entity Carcass_Make(vector org, float k, float grade, string whose)
{
	entity e = spawn();
	e.classname = "carcass";
	e.netname = whose;
	e.count = k;
	e.height = bound(1, grade, GRADE_MAX);
	setmodel(e, "progs/qdc_carcass.mdl");      // a size, so rooms can hide it
	setsize(e, '-16 -16 0', '16 16 16');
	setorigin(e, org + '0 0 6');
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NONE;
	e.pvsflags = PVSF_IGNOREPVS;
	entity oself = self;
	self = e;
	droptofloor();
	self = oself;
	e.SendEntity = Carcass_Send;
	e.SendFlags = 1;
	e.think = Carcass_Think;
	e.nextthink = time + 0.5;
	Blood_Kind(BLOOD_RED, e.origin + '0 0 10', '0 0 1', 30);
	return e;
}

// A place for it where somebody can stand
vector Carcass_Spot(entity dead, entity killer)
{
	vector o = dead.origin;
	traceline(o + '0 0 8', o - '0 0 160', MOVE_NOMONSTERS, dead);
	if (trace_fraction == 1 || trace_startsolid || Contents_At(trace_endpos + '0 0 3') != CONTENT_EMPTY)
		o = (killer.classname == "player") ? killer.origin : dead.origin;
	return o;
}

entity Carcass_Near(entity p)
{
	entity e, best = world;
	float bd = CARVE_REACH;
	for (e = find(world, classname, "carcass"); e; e = find(e, classname, "carcass"))
		if (FlatDist(e.origin, p.origin) < bd && fabs(e.origin_z - p.origin_z) < 90)
		{
			best = e;
			bd = FlatDist(e.origin, p.origin);
		}
	return best;
}

// ---------------------------------------------------------------------------
// What a monster wears, for everybody's screen
// ---------------------------------------------------------------------------
float Hero_Look(entity it);
.float worn_look;           // a weapon it took from somebody

float Worn_Send(entity to, float flags)
{
	entity m = self.owner;
	WriteByte(MSG_ENTITY, CSENT_WORN);
	WriteShort(MSG_ENTITY, num_for_edict(m));
	WriteShort(MSG_ENTITY, m.gr_pack);
	WriteByte(MSG_ENTITY, m.qdc_mon);
	WriteByte(MSG_ENTITY, m.worn_base);
	WriteByte(MSG_ENTITY, m.worn_look);
	return TRUE;
}

void Worn_Think()
{
	self.nextthink = time + 0.1;
	entity m = self.owner;
	if (m.classname != "enemy" || m.worn_view != self)
	{
		remove(self);
		return;
	}
	setorigin(self, m.origin);
}

void Worn_Show(entity m)
{
	Graft_Pack(m);
	if (m.worn_view)
		return;
	entity e = spawn();
	e.classname = "worn";
	e.owner = m;
	e.pvsflags = PVSF_IGNOREPVS;
	e.SendEntity = Worn_Send;
	e.SendFlags = 1;
	e.think = Worn_Think;
	e.nextthink = time + 0.1;
	m.worn_view = e;
}

// A named monster gets the part you will see on it, and take off it.
void Graft_Named(entity e)
{
	if (e.nemesis)
		return;
	float k = Part_Pick(e.qdc_mon), s = Part_Place(k);
	e.gr_k[s] = k;
	e.gr_g[s] = Part_Grade();
	e.gr_who[s] = e.netname;
	Worn_Show(e);
}

void Graft_NamedDies(entity e, entity killer)
{
	float i;
	if (e.nemesis)
		return;            // nemesis.qc gives everything back
	for (i = 0; i < PLACES; i++)
		if (e.gr_k[i])
			Carcass_Make(Carcass_Spot(e, killer), e.gr_k[i], e.gr_g[i], e.netname);
}

// The boss leaves a better one than anything else on the way down.
void Graft_Boss(vector org, string whose)
{
	float k, i = 0;
	do
	{
		k = 1 + floor(random() * PT_COUNT);
		i++;
	} while (i < 12 && Part_WornByTeam(k));
	Carcass_Make(org, k, Part_Grade() + 2, whose);
}

// ---------------------------------------------------------------------------
// Cutting, and sewing
// ---------------------------------------------------------------------------
// A grafted arm leaves one hand for weapons, whichever way the hero came to have both:
// a level begun again gives back the pack it was entered with, but not the old arm.
void Graft_Hands(entity p)
{
	entity off = Inv_Equipped(p, SLOT_OFF);
	if (!off || !Graft_ArmTaken(p))
		return;
	off.it_equip = 0;
	if (Inv_Place(p, off))
		centerprint(p, strcat("Your new arm can't hold a weapon\n", off.netname, " is in your pack"));
	else
	{
		off.loot_kind = LOOT_ITEM;
		Loot_Place(off, p.origin - '0 0 16');
		centerprint(p, strcat("Your new arm can't hold a weapon\n", off.netname, " lies at your feet: your pack is full"));
	}
}

void Graft_Attach(entity p, float k, float grade, string whose)
{
	float s = Part_Place(k), frac = p.health / max(1, p.max_health);
	if (p.gr_k[s])
		// What was there comes off. Somebody else may want it.
		Carcass_Make(p.origin + [crandom() * 30, crandom() * 30, 0], p.gr_k[s], p.gr_g[s], p.gr_who[s]);
	p.gr_k[s] = k;
	p.gr_g[s] = bound(1, grade, GRADE_MAX);
	p.gr_who[s] = whose;
	string note = "";
	entity off = Inv_Equipped(p, SLOT_OFF);
	Graft_Pack(p);
	Inv_Changed(p);               // (frees the hand, if it was an arm)
	if (off && !off.it_equip)
		note = strcat("\nIt can't hold a weapon: ", off.netname, (off.classname == "loot") ? " lies at your feet" : " is in your pack");
	p.health = max(1, min(p.max_health, p.max_health * frac));
	sound(p, CHAN_VOICE, "player/pain3.wav", 1, ATTN_NORM);
	sound(p, CHAN_AUTO, "demon/dhit2.wav", 1, ATTN_NORM);
	sound(p, CHAN_AUTO, "misc/power.wav", 0.7, ATTN_NORM);
	Blood_Spray(p.origin, '0 0 1', 60);
	p.qdc_hitcount += 1;
	p.qdc_hitpow = 1;
	float n = Graft_Count(p);
	if (n == 1) note = strcat(note, "\n\nPeople will stare");
	if (n == CORRUPT_PRICE) note = strcat(note, "\n\nNo trader will give you an honest price now");
	if (n == CORRUPT_BEAST) note = strcat(note, "\n\nPress $carve$ to let it out");
	centerprint(p, strcat(whose, "'s ", Part_Name(k), "\nis part of you now", note));
}

// Or it goes into the weapon in their hand (hold H). What was in there is lost.
void Flesh_Weapon(entity p, float k, float grade, string whose)
{
	entity w = Inv_Equipped(p, SLOT_WEAPON);
	if (!w)
		return;
	float had = w.it_flesh;
	w.it_flesh = k;
	w.it_fgrade = bound(1, grade, GRADE_MAX);
	if (!had && !w.it_leg)
		w.netname = strcat("Fleshbound ", w.netname);
	Item_Describe(w);
	Inv_Changed(p);
	sound(p, CHAN_AUTO, "demon/dhit2.wav", 1, ATTN_NORM);
	sound(p, CHAN_AUTO, "misc/power.wav", 0.8, ATTN_NORM);
	Blood_Spray(p.origin + '0 0 16', '0 0 1', 50);
	p.qdc_hitcount += 1;
	p.qdc_hitpow = 0.7;
	centerprint(p, strcat(whose, "'s ", Part_Name(k), "\nis part of your ", Item_BaseName(w.it_base)), strcat(" now\n\n", Flesh_Text(k, w.it_fgrade), had ? "\n\nWhat it held before is gone" : ""));
}

// Tear one out (from the inventory). It's gone, and it hurts.
void Graft_Tear(entity p, float s)
{
	if (s < 0 || s >= PLACES || p.health <= 0 || !p.gr_k[s])
		return;
	centerprint(p, strcat("You tear out the ", Part_Name(p.gr_k[s])));
	Carcass_Make(p.origin, p.gr_k[s], p.gr_g[s], p.gr_who[s]);
	p.gr_k[s] = p.gr_g[s] = 0;
	Graft_Pack(p);
	Inv_Changed(p);
	p.health = max(1, floor(p.health * 0.7));
	sound(p, CHAN_VOICE, "player/pain2.wav", 1, ATTN_NORM);
	Blood_Spray(p.origin, '0 0 1', 50);
}

void Beast_Out(entity p)
{
	if (Graft_Count(p) < CORRUPT_BEAST || p.health <= 0 || time < p.beast_ready)
		return;
	p.beast_until = time + BEAST_TIME;
	p.beast_ready = p.beast_until + BEAST_REST;
	Inv_Changed(p);
	p.scale = 1.42;
	p.effects = EF_DIMLIGHT | EF_RED;
	p.qdc_tint = '1.5 0.75 0.7';
	p.stamina = p.stam_max;
	p.winded = FALSE;
	Hero_Heal(p, p.max_health * 0.3);
	sound(p, CHAN_VOICE, "shambler/ssight.wav", 1, 0.5);
	sound(p, CHAN_AUTO, "demon/sight2.wav", 1, 0.5);
	Skill_Ring(p.origin, 300, 73, 30);
	Blood_Spray(p.origin, '0 0 1', 80);
	entity e;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e.health > 0 && e != boss && vlen(e.origin - p.origin) < 300)
		{
			e.stun_until = max(e.stun_until, time + (e.qdc_elite ? 0.6 : 1.6));
			Mon_Alert(e, p, FALSE);
		}
	p.qdc_hitcount += 1;
	p.qdc_hitpow = 1;
}

// Client command: G went down or came up
float Piece_Refused(entity p, entity c);         // crake.qc
void Piece_Taken(entity p);
.float md_piece;
void Graft_Key(entity p, float down)
{
	p.carving = FALSE;
	if (!down || p.health <= 0 || !p.qdc_class)
		return;
	if (Carcass_Near(p))
	{
		if (down == 2 && !Inv_Equipped(p, SLOT_WEAPON))
			return;
		if (Piece_Refused(p, Carcass_Near(p)))
			return;
		p.carving = down;            // 1 for themselves, 2 for their weapon
	}
	else if (down != 2)
		Beast_Out(p);
}

void Carve_Frame(entity p)
{
	entity c = p.carving ? Carcass_Near(p) : world;
	if (!c || p.dash_until)
	{
		p.carve_t = p.qdc_carvestat = 0;
		return;
	}
	p.velocity = [0, 0, p.velocity_z];
	p.carve_t += frametime / CARVE_TIME;
	p.qdc_carvestat = min(1, p.carve_t);
	p.attack_finished = max(p.attack_finished, time + 0.1);
	if (time > p.carve_beat)
	{
		p.carve_beat = time + 0.34;
		float r = random();
		sound(p, CHAN_WEAPON, (r < 0.4) ? "player/axhit1.wav" : ((r < 0.7) ? "zombie/z_miss.wav" : "zombie/z_hit.wav"), 1, ATTN_NORM);
		Blood_Kind(BLOOD_RED, c.origin + '0 0 14', FlatDir(c.origin, p.origin), 14);
		if (p.carve_t > 0.55 && p.carving != 2)
		{
			// The second half is done to yourself.
			Blood_Kind(BLOOD_RED, p.origin + '0 0 12', randomvec(), 16);
			p.health = max(1, p.health - p.max_health * 0.012);
			p.qdc_hitcount += 1;
			p.qdc_hitpow = 0.3;
			if (random() < 0.5)
				sound(p, CHAN_VOICE, (random() < 0.5) ? "player/pain1.wav" : "player/pain2.wav", 1, ATTN_NORM);
		}
	}
	if (p.carve_t < 1)
		return;
	float into = p.carving;
	p.carving = FALSE;
	p.carve_t = p.qdc_carvestat = 0;
	float k = c.count, g = c.height;
	string whose = c.netname;
	if (c.md_piece)
		Piece_Taken(p);
	remove(c);
	if (p.st_leg & LP_FLAY)
		g += 2;
	if (into == 2)
		Flesh_Weapon(p, k, g, whose);
	else
		Graft_Attach(p, k, g, whose);
}

// ---------------------------------------------------------------------------
// Blows given and taken (from T_Damage)
// ---------------------------------------------------------------------------

// The four that only the Masterpiece has. On a body or in the weapon: how much of it, in
// percent of this hero's damage
float Made_Has(entity p, float k)
{
	float n = 0, g = Has_Part(p, k);
	if (g)
		n = Part_Num(k, g);
	if (p.st_madek == k)
		n += Flesh_Num(k, p.st_madeg);
	return n;
}

#define STORM_FULL 0.35       // of their health: what it takes to fill it
#define STORM_REACH 230
#define STORM_HEAL 0.15
#define ROD_EVERY 4
.float gr_charge, gr_rod, gr_life, gr_most;

// (from Graft_Frame, and not from inside the blow that filled it)
void Storm_Loose(entity p)
{
	entity e, nx;
	float dmg = p.st_dmg * Made_Has(p, PT_STORM) / 100, i;
#ifdef TOWER_TEST
	dprint(sprintf("GRAFT storm %g life %g\n", dmg, p.health));
#endif
	p.gr_charge = 0;
	sound(p, CHAN_AUTO, "shambler/sboom.wav", 1, 0.6);
	Skill_Ring(p.origin, STORM_REACH, 225, 34);
	Team_Shake(p.origin, 500, 0.35);
	Hero_Heal(p, p.max_health * STORM_HEAL);
	for (i = 0; i < 5; i++)
		te_lightning1(p, p.origin + '0 0 8', p.origin + [cos(i * 1.2566) * 150, sin(i * 1.2566) * 150, 4]);
	for (e = findradius(p.origin, STORM_REACH + 40); e; e = nx)
	{
		nx = e.chain;
		if (e.classname != "enemy" || e.health <= 0 || !e.takedamage || FlatDist(BoxNearest(e, p.origin), p.origin) > STORM_REACH)
			continue;
		hit_kind = RES_STORM;
		T_Damage(e, p, dmg, FlatDir(p.origin, e.origin), 220, 0.2, FALSE);
	}
}

// Whatever a hero loses goes into the storm heart
void Storm_Charge(entity p)
{
	if (p.health < p.gr_life && p.max_health == p.gr_most && p.health > 0)
		p.gr_charge += (p.gr_life - p.health) / p.max_health;
	p.gr_life = p.health;
	p.gr_most = p.max_health;
	if (p.gr_charge >= STORM_FULL)
		Storm_Loose(p);
}

// The rod: the sky picks somebody. Mostly it is who the hero is fighting
void Rod_Strike(entity p)
{
	entity t = p.cursor_trace_ent, e;
	float n = Made_Has(p, PT_ROD), d = 520;
	if (!t || t.classname != "enemy" || t.health <= 0 || !t.takedamage || vlen(t.origin - p.origin) > d)
	{
		t = world;
		for (e = findradius(p.origin, d); e; e = e.chain)
			if (e.classname == "enemy" && e.health > 0 && e.takedamage && e.enemy && vlen(e.origin - p.origin) < d && CanSee(p.origin + '0 0 20', e))
			{
				t = e;
				d = vlen(e.origin - p.origin);
			}
	}
	p.gr_rod = time + (t ? ROD_EVERY : 0.4);
	if (!t)
		return;
	if (Has_Part(p, PT_ROD) && random() < 1 / 6)
		t = p;
#ifdef TOWER_TEST
	dprint(sprintf("GRAFT rod %g on %s, life %g\n", p.st_dmg * n / 100, t.netname, t.health));
#endif
	vector at = (t.absmin + t.absmax) * 0.5;
	traceline(at, at + '0 0 420', MOVE_NOMONSTERS, t);
	te_lightning2(t, trace_endpos, at - '0 0 10');
	particle(at, '0 0 2', 225, 40);
	sound(t, CHAN_AUTO, "shambler/sboom.wav", 0.8, ATTN_NORM);
	hit_kind = RES_STORM;
	if (t == p)
	{
		// (it never kills anybody)
		p.health = max(1, p.health - p.max_health * 0.07);
		p.qdc_hitcount += 1;
		p.qdc_hitpow = 0.5;
		hit_kind = 0;
	}
	else
		T_Damage(t, p, p.st_dmg * n / 100, '0 0 1', 0, 0.15, FALSE);
}

// The fist, with every heavy attack
void Fist_Slam(entity p)
{
	entity e, nx;
	float dmg = p.st_dmg * Made_Has(p, PT_FIST) / 100;
#ifdef TOWER_TEST
	dprint(sprintf("GRAFT fist %g, hands %g, stamina %g\n", dmg, Made_Has(p, PT_HANDS), p.stamina));
#endif
	if (Has_Part(p, PT_FIST))
		p.stamina = max(0, p.stamina - p.stam_max * 0.25);
	sound(p, CHAN_BODY, "shambler/smack.wav", 1, ATTN_NORM);
	Skill_Ring(p.origin, 170, 100, 24);
	particle(p.origin - '0 0 20', '0 0 5', 100, 60);
	Team_Shake(p.origin, 350, 0.25);
	for (e = findradius(p.origin, 210); e; e = nx)
	{
		nx = e.chain;
		if (e.classname == "enemy" && e.health > 0 && e.takedamage && FlatDist(BoxNearest(e, p.origin), p.origin) < 170 && fabs(e.origin_z - p.origin_z) < 100)
			T_Damage(e, p, dmg, FlatDir(p.origin, e.origin), 420, 0.4, FALSE);
	}
}

// The damage after what either side wears. Below 0: it missed.
float Graft_Damage(entity targ, entity attacker, float damage)
{
	float g;
	if (targ.classname == "player")
	{
		if (attacker.classname == "enemy")
		{
			g = Has_Part(targ, PT_CLUSTER);
			if (g && random() * 100 < Part_Num(PT_CLUSTER, g))
			{
				particle(targ.origin + '0 0 20', '0 0 1', 145, 16);
				return -1;
			}
			if (Has_Part(targ, PT_CELL) && time > targ.gr_cell && damage > 2)
			{
				targ.gr_cell = time + Part_Num(PT_CELL, Has_Part(targ, PT_CELL));
				targ.stamina = 0;
				targ.stam_rest = time + 0.8;
				sound(targ, CHAN_AUTO, "weapons/ric1.wav", 1, ATTN_NORM);
				Skill_Ring(targ.origin, 70, 208, 16);
				return -1;
			}
		}
		else
		{
			g = Has_Part(targ, PT_WINGS);
			if (g && attacker != targ) damage = damage * (1 - Part_Num(PT_WINGS, g) / 100);
		}
		if (Has_Part(targ, PT_HOUND)) damage = damage * 1.12;
		if (Has_Part(targ, PT_STORM)) damage = damage * 1.15;
		if (time < targ.beast_until) damage = damage * 0.7;
	}
	else if (attacker.classname == "player" && targ.classname == "enemy")
	{
		g = Has_Part(attacker, PT_WIDOW);
		if (g && time < max(targ.fx_burn_until, targ.fx_pois_until, targ.fx_cold_until, targ.fx_frozen_until))
			damage = damage * (1 + Part_Num(PT_WIDOW, g) / 100);
		g = Made_Has(attacker, PT_HANDS);
		if (g && damage > 1)
		{
			damage = damage * (1 + g / 100);
			Blood_Kind(targ.blood, (targ.absmin + targ.absmax) * 0.5, randomvec(), 5);
		}
		if (targ.enemy || targ == boss)
			return damage;
		g = Has_Part(attacker, PT_STITCHED);
		if (g) damage = damage * (1 + Part_Num(PT_STITCHED, g) / 100);
	}
	return damage;
}

// Something hit this hero.
void Graft_Struck(entity p, entity attacker)
{
	float g = Has_Part(p, PT_SPINES);
	if (!g || attacker.classname != "enemy" || attacker.health <= 0 || !attacker.takedamage || time < p.gr_spine)
		return;
	if (vlen(BoxNearest(attacker, p.origin) - p.origin) > 80)
		return;
	p.gr_spine = time + 0.35;
	Blood_Kind(attacker.blood, attacker.origin + '0 0 8', FlatDir(p.origin, attacker.origin), 16);
	T_Damage(attacker, p, p.st_dmg * Part_Num(PT_SPINES, g) / 100, FlatDir(p.origin, attacker.origin), 160, 0, FALSE);
}

// The second heart. TRUE if they get up again.
float Graft_Rise(entity p)
{
	float g = Has_Part(p, PT_HEART);
	if (!g || p.gr_rose || p.classname != "player")
		return FALSE;
	p.gr_rose = TRUE;
	p.health = ceil(p.max_health * Part_Num(PT_HEART, g) / 100);
	p.protect_until = time + 2.5;
	centerprint(p, "Your second heart goes on beating");
	sound(p, CHAN_AUTO, "misc/secret.wav", 1, ATTN_NORM);
	sound(p, CHAN_AUTO, "qdc/heartbeat.ogg", 1, ATTN_NORM);
	Skill_Ring(p.origin, 160, 73, 20);
	Blood_Spray(p.origin, '0 0 1', 80);
	return TRUE;
}

// Every heavy attack
void Graft_Heavy(entity p, vector dir)
{
	float g = Has_Part(p, PT_SHAMBLER);
	if (g)
	{
		float left = p.qdc_range;
		p.qdc_range = max(p.qdc_range, 300);
		Storm_Cast(p, dir, p.st_dmg * Part_Num(PT_SHAMBLER, g) / 100, 1 + floor(g / 2), FALSE);
		p.qdc_range = left;
	}
	if (Made_Has(p, PT_FIST))
		Fist_Slam(p);
	g = Has_Part(p, PT_SAW);
	if (g)
		Power_Saw(p, dir, p.st_dmg * Part_Num(PT_SAW, g) / 100, 460, 380);
	g = Has_Part(p, PT_TENTACLE);
	if (g)
	{
		entity e = findradius(p.origin, 300), nx;
		float caught = 0, i;
		while (e)
		{
			nx = e.chain;
			if (e.classname == "enemy" && e.health > 0 && e.takedamage && FlatDir(p.origin, e.origin) * dir > 0.55 && fabs(e.origin_z - p.origin_z) < 90 && CanSee(p.origin + '0 0 12', e))
			{
				vector to = e.origin - p.origin;
				for (i = 1; i < 9; i++)
					particle(p.origin + to * (i / 9) + [crandom() * 5, crandom() * 5, 6], '0 0 0', 52, 3);
				T_Damage(e, p, p.st_dmg * Part_Num(PT_TENTACLE, g) / 100, dir, 0, 0, FALSE);
				if (e.health > 0 && e != boss && FlatDist(e.origin, p.origin) > 70)
				{
					e.flags = e.flags - (e.flags & FL_ONGROUND);
					e.velocity = FlatDir(e.origin, p.origin) * min(420, FlatDist(e.origin, p.origin) * 2.4) * (e.m_heavybody ? 0.6 : 1) + '0 0 130';
				}
				caught++;
			}
			e = nx;
		}
		if (caught)
			sound(p, CHAN_BODY, "zombie/z_miss.wav", 1, ATTN_NORM);
	}
}

// ---------------------------------------------------------------------------
// Every frame, for heroes (from PlayerPreThink)
// ---------------------------------------------------------------------------

// Stitched Eyes: where everything alive is that they couldn't see otherwise
void Graft_Sense(entity p)
{
	entity e;
	float n = 0;
	vector eye = p.origin + '0 0 22';
	for (e = find(world, classname, "enemy"); e && n < 24; e = find(e, classname, "enemy"))
	{
		if (e.health <= 0 || vlen(e.origin - p.origin) > 1100)
			continue;
		if (p.first_person)
		{
			traceline(eye, e.origin + '0 0 16', MOVE_NOMONSTERS, p);
			if (trace_fraction == 1)
				continue;
		}
		else if (!gd_w || Sight_At(e.origin_x, e.origin_y))
			continue;
		if (!n)
			Evt_Begin(EVT_SENSE);
		n++;
		WriteByte(MSG_MULTICAST, 1 + min(2, e.qdc_elite) + (e.enemy ? 4 : 0));
		WriteCoord(MSG_MULTICAST, e.origin_x);
		WriteCoord(MSG_MULTICAST, e.origin_y);
		WriteCoord(MSG_MULTICAST, e.origin_z + e.maxs_z * 0.7);
	}
	if (!n)
		return;
	WriteByte(MSG_MULTICAST, 0);
	msg_entity = p;
	multicast('0 0 0', MULTICAST_ONE);
}

void Graft_Frame(entity p)
{
	float g, i;
	entity e, t, m;
	Carve_Frame(p);
	p.qdc_beaststat = p.beast_until;
	p.qdc_beastcdstat = p.beast_ready;
	if (p.beast_until && time > p.beast_until)
	{
		p.beast_until = 0;
		Class_ApplyLook(p);
		Inv_Changed(p);
		sound(p, CHAN_VOICE, "player/pain3.wav", 0.7, ATTN_NORM);
	}
	if (place_num != PLACE_TOWN && time > p.gr_rod && Made_Has(p, PT_ROD))
		Rod_Strike(p);
	if (Made_Has(p, PT_STORM))
		Storm_Charge(p);
	else
		p.gr_charge = 0;
	if (!p.gr_pack)
		return;

	g = Has_Part(p, PT_GUN);
	if (g && place_num != PLACE_TOWN && time > p.gr_next)
	{
		t = Leg_Nearest(p.origin + '0 0 12', 400);
		p.gr_next = time + (t ? 1.5 : 0.3);
		if (t)
		{
			vector d = normalize((t.absmin + t.absmax) * 0.5 - p.origin - '0 0 12'), side = [-d_y, d_x, 0] * 11;
			sound(p, CHAN_BODY, "qdc/crossbow.ogg", 0.7, ATTN_NORM);
			for (i = 0; i < 2; i++)
			{
				m = Missile_Fire(p, p.origin + '0 0 12' + side + d * (16 - i * 22), normalize(d + randomvec() * 0.03) * 620, "progs/qdc_slug.mdl", p.st_dmg * Part_Num(PT_GUN, g) / 200);
				Missile_Iron(m);
				m.effects = i ? 0 : EF_DIMLIGHT;
				m.nextthink = time + 1.2;
			}
		}
	}

	g = Has_Part(p, PT_LEGS);
	if (g && place_num != PLACE_TOWN && time > p.gr_pod)
	{
		t = Leg_Nearest(p.origin + '0 0 30', 520);
		p.gr_pod = time + (t ? 4.5 : 0.4);
		if (t)
		{
			sound(p, CHAN_BODY, "shalrath/attack2.wav", 0.8, ATTN_NORM);
			m = Missile_Fire(p, p.origin + '0 0 34', FlatDir(p.origin, t.origin) * 260 + '0 0 60', "progs/v_spike.mdl", p.st_dmg * Part_Num(PT_LEGS, g) / 100);
			m.mi_splash = m.mi_damage * 0.6;
			m.mi_radius = 80;
			m.mi_home = 0.4;
			m.enemy = t;
			m.attack_finished = time + 4;
			m.think = Missile_Home;
			m.nextthink = time + 0.2;
			m.avelocity = '300 300 300';
			m.effects = EF_DIMLIGHT | EF_RED;
		}
	}

	if (time > p.gr_hear)
	{
		p.gr_hear = time + 0.5;
		g = Has_Part(p, PT_FURNACE);
		if (g)
		{
			for (e = findradius(p.origin, 125); e; e = e.chain)
				if (e.classname == "enemy" && e.takedamage)
					Fx_Apply(e, p, Part_Num(PT_FURNACE, g) * item_power, 0, 0, FALSE);
			particle(p.origin + [crandom() * 30, crandom() * 30, -10], '0 0 3', 234, 8);
		}
		if (level_num && (Has_Part(p, PT_HEART) || Has_Part(p, PT_GUN)))
		{
			// They hear it: everything asleep in the rooms that are open
			for (e = findradius(p.origin, 520); e; e = e.chain)
				if (e.classname == "enemy" && !e.enemy && e.health > 0 && e != boss && (!gd_w || Sight_At(e.origin_x, e.origin_y)))
					Mon_Alert(e, p, FALSE);
		}
	}

	if (time > p.gr_sense && Has_Part(p, PT_STITCHED))
	{
		p.gr_sense = time + 0.12;
		if (level_num && clienttype(p) == CLIENTTYPE_REAL)
			Graft_Sense(p);
	}
}

// ---------------------------------------------------------------------------
// From one level to the next: a line in the saved pack for each part
// ---------------------------------------------------------------------------
string Graft_Save(entity p)
{
	string s = "";
	float i;
	for (i = 0; i < PLACES; i++)
		if (p.gr_k[i])
			s = strcat(s, sprintf("G|%g|%g|", p.gr_k[i], p.gr_g[i]), p.gr_who[i], "\n");
	return s;
}

float Graft_Load(entity p, string s)
{
	if (substring(s, 0, 2) != "G|")
		return FALSE;
	tokenizebyseparator(s, "|");
	float k = stof(argv(1)), at = Part_Place(k);
	if (k < 1 || k > PT_ALL)
		return TRUE;
	p.gr_k[at] = k;
	p.gr_g[at] = stof(argv(2));
	p.gr_who[at] = argv(3);
	return TRUE;
}
