// monsters.qc
// Every ordinary monster. They all share one brain (stand, chase, attack,
// flinch, die); what makes each one different is its line in Mon_Setup and
// its attack in Mon_AttackFrame.
//
// The models and sounds are Quake's own. The attacks are QDC's: most have a
// wind-up you can read from above and can be side-stepped.
//
// Monsters are placed in the map and never respawn: a cleared room stays clear.

#define MON_KNIGHT    1    // grave knight: rushes in, sword
#define MON_GRUNT     2    // keeps its distance, fires a fan of slugs
#define MON_ENFORCER  3    // two hot slugs, then moves
#define MON_DOG       4    // very fast, weak, comes in packs, leaps
#define MON_ZOMBIE    5    // throws its own flesh, gets back up unless gibbed
#define MON_OGRE      6    // lobs grenades where you stand, chainsaw up close
#define MON_SCRAG     7    // flies, spits acid
#define MON_FIEND     8    // leaps across the room
#define MON_SPAWN     9    // bouncing blob that explodes when it dies
#define MON_VORE      10   // homing pods: break line of sight to lose them
#define MON_SHAMBLER  11   // huge; claws, and lightning at where you were standing
#define MON_HELLKNIGHT 12  // heavy swordsman, sweeps a fan of fire
// Out in the fields around the town (models by tools/make_horrors.py):
#define MON_HUSK     13    // what's left of a farmhand: flails, coughs up spores
#define MON_CRAB     14    // scuttles in, pinches, pounces
#define MON_TREANT   15    // slow; slams the ground, sends roots along it
#define MON_FLOATER  16    // drifts overhead weeping slow tears of fire
#define MON_MARINE   17    // one of the first through the portals: plasma and grenades
// The Tithewood's own (tools/make_flock.py):
#define MON_LAMB     18    // the Fleeced: people under wet wool, on all fours; comes in flocks, leaps
#define MON_HANGER   19    // the Unburied: drifts at the end of its own rope, and has another for you
#define MON_WOSE     20    // the Woodwose: masked, slow; an arm of logs, and throws the forest
// from far.qc:
#define MON_HAND     21    // hooks you, and hauls; breathes cold water
#define MON_LURE     22    // only its light shows, until you are near enough
#define MON_PLUMB    23    // slow; a harpoon along the line you can see
// Under the Tithewood (tools/make_cult.py):
#define MON_CARVER   24    // feeds the congregation; throws one cleaver, keeps another. What it cuts off you, it eats
// Kept on the high ground (tools/make_fell.py):
#define MON_HOOD     25    // blind: hears you. Rakes, and leaps
// The snow, and the burnt castle: beasts.qc
#define MON_WHELP    26
#define MON_YETI     27
#define MON_BLOODMANE 28
#define MON_RIMED    29
#define MON_MACER    30
#define MON_BULWARK  31
#define MON_CENSER   32
#define MON_WYRMLING 33
#define MON_DELVER   34    // these five: deep.qc
#define MON_POWDER   35
#define MON_IRONCLAD 36
#define MON_CURED    37
#define MON_FLENSER  38
#define MON_WETHER   39    // a stone in a field, until you are near enough: clints.qc
#define MON_COUNT    39
.float puff_next;
float Beast_Leaps(float t);
float Beast_Slow(float t);
void Beast_Setup(entity e, float t);
float Beast_Pace();
float Beast_Melee(float t, float f);
float Beast_Shoot(float t, float f);
void Beast_Lands();
void Beast_Dies(entity e);

#define MS_STAND 0
#define MS_RUN 1
#define MS_ATTACK 2
#define MS_PAIN 3
#define MS_DIE 4
#define MS_DOWN 5          // zombie lying on the floor, about to rise
#define MS_LEAP 6

.float m_state, m_f;       // state, and frame counter inside it
.float fr_stand, fn_stand, fr_run, fn_run, fr_pain, fn_pain, fr_stag, fn_stag;
.float fr_die, fn_die, fr_die2, fn_die2;
.float fr_att, fn_att, m_tick;    // current attack: first frame, count, seconds per frame
.float m_attack;           // which attack is playing (1 = melee, 2 = ranged, 3 = leap)
.float m_speed;            // units per tenth of a second
.float m_melee;            // melee reach from the edge of its body (0 = none)
.float m_far;              // ranged/leap attack distance (0 = none)
.float m_near;             // won't use the ranged attack closer than this
.float m_cool;             // seconds between ranged attacks
.float m_next;             // ranged attack ready at this time
.float m_flinch;           // chance a normal hit interrupts it
.string m_head, snd_sight, snd_pain, snd_die;
.vector m_aim;             // where a telegraphed attack is aimed
.float m_revives;
.float m_strafe;

void Mon_Think();
float Far_Melee(float t, float f);
float Far_Shoot(float t, float f);
void Lure_Hide(entity e);
void Lure_Up();
.float lure_hid;
float Hood_Hears(entity p, float d);       // fell.qc
float Hood_Lost();
void Hood_Melee(float f);
entity Boom_Later(vector org, entity by, float dmg, float radius, float delay, float mode);
.float wood_id;
void Quest_Monster(entity e);
float Wood_Gone(entity e);
void Shuffle_Gone(entity e);
float Town_Holds(entity e);
void Power_Cast(entity by, float p, vector at, float dmg);
void Light_Update(entity e);
.float light_time;
void Named_Frame();
float Mut_Try(float d);
void Mut_Frame(float f);
void Mut_Make(entity e, float p);
float Mut_Random();
void Mount_Up(entity rider, entity mount);
void Named_Hurt();
void Nem_Think();             // nemesis.qc
float Nem_Rises(entity e);
void Nem_Dies(entity e, entity killer);
void Graft_Named(entity e);   // grafts.qc
void Graft_NamedDies(entity e, entity killer);
void Named_Die();
void Named_Make(entity e, float n);
float Named_Kind(float n);
void Mon_Lesser(entity e);
void Group_Check(float group);

void Mon_Frames(entity e, float sf, float sn, float rf, float rn, float pf, float pn)
{
	e.fr_stand = sf; e.fn_stand = sn;
	e.fr_run = rf;   e.fn_run = rn;
	e.fr_pain = pf;  e.fn_pain = pn;
	e.fr_stag = pf;  e.fn_stag = pn;
}

void Mon_DeathFrames(entity e, float df, float dn, float d2, float d2n)
{
	e.fr_die = df;  e.fn_die = dn;
	e.fr_die2 = d2; e.fn_die2 = d2n;
}

void Mon_Sounds(entity e, string s, string p, string d, string head)
{
	e.snd_sight = s; e.snd_pain = p; e.snd_die = d; e.m_head = head;
}

string Mon_Name(float t)
{
	switch (t)
	{
	case MON_KNIGHT: return "Grave Knight";
	case MON_GRUNT: return "Grunt";
	case MON_ENFORCER: return "Enforcer";
	case MON_DOG: return "Rot Hound";
	case MON_ZOMBIE: return "Zombie";
	case MON_OGRE: return "Ogre";
	case MON_SCRAG: return "Scrag";
	case MON_FIEND: return "Fiend";
	case MON_SPAWN: return "Spawn";
	case MON_VORE: return "Vore";
	case MON_SHAMBLER: return "Shambler";
	case MON_HELLKNIGHT: return "Hell Knight";
	case MON_HUSK: return "Blighted Farmhand";
	case MON_CRAB: return "Star Crab";
	case MON_TREANT: return "Weeping Oak";
	case MON_FLOATER: return "Drifter";
	case MON_MARINE: return "Lost Marine";
	case MON_LAMB: return "Fleeced One";
	case MON_HANGER: return "The Unburied";
	case MON_WOSE: return "Woodwose";
	case MON_HAND: return "Drowned Hand";
	case MON_LURE: return "Lantern-Jaw";
	case MON_WETHER: return "Grey Wether";
	case MON_PLUMB: return "Deep Walker";
	case MON_CARVER: return "Carver";
	case MON_HOOD: return "Hooded One";
	case MON_WHELP: return "Snow Whelp";
	case MON_YETI: return "Yeti";
	case MON_BLOODMANE: return "Bloodmane";
	case MON_RIMED: return "Rimed Ranger";
	case MON_MACER: return "Mace Knight";
	case MON_BULWARK: return "Bulwark";
	case MON_CENSER: return "Ash Censer";
	case MON_WYRMLING: return "Wyrmling";
	case MON_DELVER: return "Delver";
	case MON_POWDER: return "Powderman";
	case MON_IRONCLAD: return "Ironclad";
	case MON_CURED: return "Cured One";
	case MON_FLENSER: return "Flenser";
	}
	return "Monster";
}

string Mon_Model(float t)
{
	switch (t)
	{
	case MON_GRUNT: return "progs/soldier.mdl";
	case MON_ENFORCER: return "progs/enforcer.mdl";
	case MON_DOG: return "progs/dog.mdl";
	case MON_ZOMBIE: return "progs/zombie.mdl";
	case MON_OGRE: return "progs/ogre.mdl";
	case MON_SCRAG: return "progs/wizard.mdl";
	case MON_FIEND: return "progs/demon.mdl";
	case MON_SPAWN: return "progs/tarbaby.mdl";
	case MON_VORE: return "progs/shalrath.mdl";
	case MON_SHAMBLER: return "progs/shambler.mdl";
	case MON_HELLKNIGHT: return "progs/hknight.mdl";
	case MON_HUSK: return "progs/qdc_husk.mdl";
	case MON_CRAB: return "progs/qdc_crab.mdl";
	case MON_TREANT: return "progs/qdc_treant.mdl";
	case MON_FLOATER: return "progs/qdc_floater.mdl";
	case MON_MARINE: return "progs/qdc_marine.mdl";
	case MON_LAMB: return "progs/qdc_lamb.mdl";
	case MON_HANGER: return "progs/qdc_hanger.mdl";
	case MON_WOSE: return "progs/qdc_woodwose.mdl";
	case MON_HAND: return "progs/qdc_hand.mdl";
	case MON_LURE: return "progs/qdc_lure.mdl";
	case MON_WETHER: return "progs/qdc_wether.mdl";
	case MON_PLUMB: return "progs/qdc_plumb.mdl";
	case MON_CARVER: return "progs/qdc_carver.mdl";
	case MON_HOOD: return "progs/qdc_hood.mdl";
	case MON_WHELP: return "progs/qdc_whelp.mdl";
	case MON_YETI: return "progs/qdc_yeti.mdl";
	case MON_BLOODMANE: return "progs/qdc_bloodmane.mdl";
	case MON_RIMED: return "progs/qdc_rimed.mdl";
	case MON_MACER: return "progs/qdc_macer.mdl";
	case MON_BULWARK: return "progs/qdc_bulwark.mdl";
	case MON_CENSER: return "progs/qdc_censer.mdl";
	case MON_WYRMLING: return "progs/qdc_wyrmling.mdl";
	case MON_DELVER: return "progs/qdc_delver.mdl";
	case MON_POWDER: return "progs/qdc_powder.mdl";
	case MON_IRONCLAD: return "progs/qdc_ironclad.mdl";
	case MON_CURED: return "progs/qdc_cured.mdl";
	case MON_FLENSER: return "progs/qdc_flenser.mdl";
	}
	return "progs/knight.mdl";
}

// Big monsters use a wider body.
float Mon_Big(float t)
{
	return (t == MON_OGRE || t == MON_FIEND || t == MON_VORE || t == MON_SHAMBLER || t == MON_TREANT || t == MON_WOSE || t == MON_PLUMB || t == MON_YETI || t == MON_BLOODMANE || t == MON_WETHER);
}

// All the numbers for one kind of monster.
void Mon_Setup(entity e, float t)
{
	e.m_flinch = 0.6;
	e.m_cool = 2.5;
	if (t >= MON_HUSK)
	{
		// QDC's own models all share one set of frames.
		Mon_Frames(e, 0, 8, 8, 8, 24, 4);
		Mon_DeathFrames(e, 28, 10, 28, 10);
	}
	if (t >= MON_WHELP)
		Beast_Setup(e, t);
	switch (t)
	{
	case MON_KNIGHT:
		Gore_Set(e, "knight", BLOOD_RED);
		e.health = 120; e.m_speed = 9; e.m_melee = 46;
		Mon_Frames(e, 0, 9, 9, 8, 28, 3); e.fr_stag = 31; e.fn_stag = 11;
		Mon_DeathFrames(e, 76, 10, 86, 11);
		Mon_Sounds(e, "knight/ksight.wav", "knight/khurt.wav", "knight/kdeath.wav", "progs/h_knight.mdl");
		break;
	case MON_GRUNT:
		Gore_Set(e, "soldier", BLOOD_RED);
		e.health = 70; e.m_speed = 7; e.m_far = 480; e.m_cool = 2.7;
		Mon_Frames(e, 0, 8, 73, 8, 40, 6); e.fr_stag = 46; e.fn_stag = 14;
		Mon_DeathFrames(e, 8, 10, 18, 11);
		Mon_Sounds(e, "soldier/sight1.wav", "soldier/pain1.wav", "soldier/death1.wav", "progs/h_guard.mdl");
		break;
	case MON_ENFORCER:
		Gore_Set(e, "enforcer", BLOOD_RED);
		e.health = 110; e.m_speed = 8; e.m_far = 560; e.m_cool = 2.4;
		Mon_Frames(e, 0, 7, 23, 8, 66, 4); e.fr_stag = 75; e.fn_stag = 8;
		Mon_DeathFrames(e, 41, 14, 55, 11);
		Mon_Sounds(e, "enforcer/sight1.wav", "enforcer/pain1.wav", "enforcer/death1.wav", "progs/h_guard.mdl");
		break;
	case MON_DOG:
		Gore_Set(e, "dog", BLOOD_RED);
		e.health = 45; e.m_speed = 14; e.m_melee = 40; e.m_far = 190; e.m_near = 90; e.m_cool = 3;
		Mon_Frames(e, 69, 9, 48, 12, 26, 6);
		Mon_DeathFrames(e, 8, 9, 17, 9);
		Mon_Sounds(e, "dog/dsight.wav", "dog/dpain1.wav", "dog/ddeath.wav", "progs/h_dog.mdl");
		break;
	case MON_ZOMBIE:
		Gore_Set(e, "zombie", BLOOD_RED);
		e.health = 100; e.m_speed = 4; e.m_far = 420; e.m_cool = 2.6; e.m_flinch = 0.35; e.m_revives = 2;
		Mon_Frames(e, 0, 15, 34, 18, 91, 12); e.fr_stag = 91;
		Mon_DeathFrames(e, 162, 11, 162, 11);
		Mon_Sounds(e, "zombie/z_idle.wav", "zombie/z_pain.wav", "zombie/z_fall.wav", "progs/h_zombie.mdl");
		break;
	case MON_OGRE:
		Gore_Set(e, "ogre", BLOOD_RED);
		e.health = 260; e.m_speed = 7; e.m_melee = 44; e.m_far = 520; e.m_near = 110; e.m_cool = 3; e.m_flinch = 0.3;
		e.m_heavybody = 0.45;
		Mon_Frames(e, 0, 9, 25, 8, 67, 5); e.fr_stag = 81; e.fn_stag = 16;
		Mon_DeathFrames(e, 112, 14, 126, 10);
		Mon_Sounds(e, "ogre/ogwake.wav", "ogre/ogpain1.wav", "ogre/ogdth.wav", "progs/h_ogre.mdl");
		break;
	case MON_SCRAG:
		Gore_Set(e, "scrag", BLOOD_RED);
		e.health = 90; e.m_speed = 8; e.m_far = 460; e.m_cool = 1.9; e.m_flinch = 0.7;
		Mon_Frames(e, 0, 15, 15, 14, 42, 4);
		Mon_DeathFrames(e, 46, 8, 46, 8);
		Mon_Sounds(e, "wizard/wsight.wav", "wizard/wpain.wav", "wizard/wdeath.wav", "progs/h_wizard.mdl");
		break;
	case MON_FIEND:
		Gore_Set(e, "fiend", BLOOD_RED);
		e.health = 230; e.m_speed = 10; e.m_melee = 48; e.m_far = 290; e.m_near = 110; e.m_cool = 3.8; e.m_flinch = 0.2;
		e.m_heavybody = 0.4;
		Mon_Frames(e, 0, 13, 21, 6, 39, 6);
		Mon_DeathFrames(e, 45, 9, 45, 9);
		Mon_Sounds(e, "demon/sight2.wav", "demon/dpain1.wav", "demon/ddeath.wav", "progs/h_demon.mdl");
		break;
	case MON_SPAWN:
		Gore_Set(e, "spawn", BLOOD_RED);
		e.health = 80; e.m_speed = 8; e.m_far = 420; e.m_cool = 0.7; e.m_flinch = 0;
		Mon_Frames(e, 0, 25, 25, 25, 0, 2);
		Mon_DeathFrames(e, 60, 1, 60, 1);
		Mon_Sounds(e, "blob/sight1.wav", "blob/hit1.wav", "blob/death1.wav", "");
		break;
	case MON_VORE:
		Gore_Set(e, "vore", BLOOD_RED);
		e.health = 340; e.m_speed = 6; e.m_far = 700; e.m_cool = 4.2; e.m_flinch = 0.25;
		e.m_heavybody = 0.35;
		Mon_Frames(e, 23, 1, 23, 12, 11, 5);
		Mon_DeathFrames(e, 16, 7, 16, 7);
		Mon_Sounds(e, "shalrath/sight.wav", "shalrath/pain.wav", "shalrath/death.wav", "progs/h_shal.mdl");
		break;
	case MON_SHAMBLER:
		Gore_Set(e, "shambler", BLOOD_RED);
		e.health = 390; e.m_speed = 7; e.m_melee = 60; e.m_far = 520; e.m_near = 130; e.m_cool = 5.4; e.m_flinch = 0.12;
		e.m_heavybody = 0.2;
		Mon_Frames(e, 0, 17, 29, 6, 77, 6);
		Mon_DeathFrames(e, 83, 11, 83, 11);
		Mon_Sounds(e, "shambler/ssight.wav", "shambler/shurt2.wav", "shambler/sdeath.wav", "progs/h_shams.mdl");
		break;
	case MON_HELLKNIGHT:
		Gore_Set(e, "hellknight", BLOOD_RED);
		e.health = 280; e.m_speed = 9; e.m_melee = 50; e.m_far = 420; e.m_near = 100; e.m_cool = 3; e.m_flinch = 0.25;
		e.m_heavybody = 0.7;
		e.qdc_tint = '0.75 0.6 0.95';
		Mon_Frames(e, 0, 9, 29, 8, 37, 5);
		Mon_DeathFrames(e, 42, 12, 54, 9);
		Mon_Sounds(e, "hknight/sight1.wav", "hknight/pain1.wav", "hknight/death1.wav", "progs/h_hellkn.mdl");
		break;
	case MON_HUSK:
		Gore_Set(e, "husk", BLOOD_BILE);
		e.health = 85; e.m_speed = 7; e.m_melee = 44; e.m_far = 330; e.m_near = 120; e.m_cool = 3.4;
		Mon_Sounds(e, "zombie/z_idle.wav", "zombie/z_pain.wav", "zombie/z_fall.wav", "");
		break;
	case MON_CRAB:
		Gore_Set(e, "crab", BLOOD_GREEN);
		e.health = 60; e.m_speed = 12; e.m_melee = 42; e.m_far = 240; e.m_near = 100; e.m_cool = 3;
		Mon_Sounds(e, "shalrath/sight.wav", "shalrath/pain.wav", "shalrath/death.wav", "");
		break;
	case MON_TREANT:
		Gore_Set(e, "treant", BLOOD_AMBER);
		e.health = 420; e.m_speed = 5; e.m_melee = 60; e.m_far = 460; e.m_near = 90; e.m_cool = 3.6; e.m_flinch = 0;
		e.m_heavybody = 0.15;
		Mon_Sounds(e, "shambler/ssight.wav", "shambler/shurt2.wav", "shambler/sdeath.wav", "");
		break;
	case MON_FLOATER:
		Gore_Set(e, "floater", BLOOD_VIOLET);
		e.health = 75; e.m_speed = 6; e.m_far = 460; e.m_cool = 2.6; e.m_flinch = 0.7;
		Mon_Sounds(e, "wizard/wsight.wav", "wizard/wpain.wav", "wizard/wdeath.wav", "");
		break;
	case MON_MARINE:
		Gore_Set(e, "marine", BLOOD_GREEN);
		e.health = 130; e.m_speed = 8; e.m_far = 540; e.m_cool = 2.5;
		Mon_Sounds(e, "enforcer/sight1.wav", "enforcer/pain1.wav", "enforcer/death1.wav", "");
		break;
	case MON_LAMB:
		Gore_Set(e, "zombie", BLOOD_RED);
		e.health = 65; e.m_speed = 12; e.m_melee = 42; e.m_far = 230; e.m_near = 100; e.m_cool = 3;
		Mon_Sounds(e, "qdc/lamb.ogg", "zombie/z_pain.wav", "zombie/z_fall.wav", "");
		break;
	case MON_HANGER:
		Gore_Set(e, "zombie", BLOOD_BILE);
		e.health = 95; e.m_speed = 6; e.m_melee = 40; e.m_far = 340; e.m_near = 90; e.m_cool = 3.8; e.m_flinch = 0.5;
		Mon_Sounds(e, "zombie/z_idle.wav", "wizard/wpain.wav", "zombie/z_fall.wav", "");
		break;
	case MON_WOSE:
		Gore_Set(e, "ogre", BLOOD_RED);
		e.health = 340; e.m_speed = 6; e.m_melee = 58; e.m_far = 500; e.m_near = 130; e.m_cool = 3.8; e.m_flinch = 0.08;
		e.m_heavybody = 0.25;
		Mon_Sounds(e, "shambler/ssight.wav", "ogre/ogpain1.wav", "ogre/ogdth.wav", "");
		break;
	case MON_HAND:
		Gore_Set(e, "zombie", BLOOD_BILE);
		e.health = 100; e.m_speed = 8; e.m_melee = 56; e.m_far = 340; e.m_near = 120; e.m_cool = 3.4;
		Mon_Sounds(e, "zombie/z_idle.wav", "zombie/z_pain.wav", "zombie/z_fall.wav", "");
		break;
	case MON_LURE:
		Gore_Set(e, "crab", BLOOD_GREEN);
		e.health = 130; e.m_speed = 11; e.m_melee = 46; e.m_far = 260; e.m_near = 70; e.m_cool = 3; e.m_flinch = 0.35;
		Mon_Sounds(e, "demon/sight2.wav", "demon/dpain1.wav", "demon/ddeath.wav", "");
		break;
	case MON_CARVER:
		Gore_Set(e, "knight", BLOOD_RED);
		e.health = 125; e.m_speed = 8; e.m_melee = 48; e.m_far = 380; e.m_near = 130; e.m_cool = 4;
		Mon_Sounds(e, "ogre/ogwake.wav", "ogre/ogpain1.wav", "zombie/z_fall.wav", "");
		break;
	case MON_HOOD:
		Gore_Set(e, "fiend", BLOOD_RED);
		e.health = 105; e.m_speed = 11; e.m_melee = 46; e.m_far = 290; e.m_near = 100; e.m_cool = 2.8; e.m_flinch = 0.5;
		Mon_Sounds(e, "qdc/jess.ogg", "wizard/wpain.wav", "demon/ddeath.wav", "");
		break;
	case MON_PLUMB:
		Gore_Set(e, "ogre", BLOOD_RED);
		e.health = 380; e.m_speed = 5; e.m_melee = 56; e.m_far = 560; e.m_near = 120; e.m_cool = 3.6; e.m_flinch = 0.06;
		e.m_heavybody = 0.2;
		Mon_Sounds(e, "shambler/ssight.wav", "weapons/ric1.wav", "ogre/ogdth.wav", "");
		break;
	}
}

// Damage helper: base damage with a little spread; elites hit 30% harder.
float Mon_Dmg(float base)
{
	return base * (0.85 + random() * 0.3) * (self.qdc_elite ? 1.3 : (self.qdc_lesser ? 0.6 : 1));
}

void Mon_Set(float state, float frames_from)
{
	self.m_state = state;
	self.m_f = 0;
	self.frame = frames_from;
}

void Mon_Run()
{
	Mon_Set(MS_RUN, self.fr_run);
}

// ---------------------------------------------------------------------------
// Finding targets
// ---------------------------------------------------------------------------

float Mon_Sees(entity p)
{
	traceline(self.origin + '0 0 20', p.origin + '0 0 16', MOVE_NOMONSTERS, self);
	return trace_fraction == 1;
}

entity Mon_FindTarget(float range)
{
	entity best = world, p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0 || !p.takedamage || time < p.shroud_until)
			continue;
		float d = vlen(p.origin - self.origin);
		if (self.qdc_mon == MON_HOOD && !Hood_Hears(p, d))
			continue;
		if (d < range && Mon_Sees(p))
		{
			best = p;
			range = d;
		}
	}
	return best;
}

// Is any player within r?
float Mon_Audience(float r)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (vlen(p.origin - self.origin) < r)
			return TRUE;
	return FALSE;
}

// Wake up and chase. Nearby friends in view wake up too.
void Mon_Alert(entity e, entity target, float spread)
{
	if (e.enemy && e.enemy.health > 0)
		return;
	if (e.lure_hid && FlatDist(e.origin, target.origin) > 260)
		return;                  // it can wait
	e.enemy = target;
	e.goalentity = target;
	e.m_next = max(e.m_next, time + 0.6 + random() * 1.2);
	entity oself = self;
	self = e;
	if (self.m_state == MS_STAND)
	{
		Mon_Run();
		if (random() < 0.7)
			sound(self, CHAN_VOICE, self.snd_sight, 1, ATTN_NORM);
	}
	if (spread)
	{
		entity f = findradius(self.origin, 320);
		while (f)
		{
			if (f.classname == "enemy" && !f.enemy && f != self && f != boss)
			{
				entity nx = f.chain;
				traceline(self.origin + '0 0 20', f.origin + '0 0 20', MOVE_NOMONSTERS, self);
				if (trace_fraction == 1)
					Mon_Alert(f, target, FALSE);
				f = nx;
				continue;
			}
			f = f.chain;
		}
	}
	self = oself;
}

void Mon_Face()
{
	self.ideal_yaw = vectoyaw(self.enemy.origin - self.origin);
	changeyaw();
}

// Drag a monster this far towards a point (ten times a second, by whatever pulls it).
// One that stands on the ground doesn't care about its velocity, so it is walked there,
// round whatever is in the way. That also keeps it out of pits. The bigger they are the
// less it moves them. TRUE if it has hold of this one.
float Mon_Drag(entity e, vector to, float step)
{
	if (e == boss || e.health <= 0 || !e.takedamage || e.lure_hid || e.qdc_riding || !e.fn_run)
		return FALSE;                  // (a rider comes along with its mount)
	if (e.m_heavybody)
		step = step * max(0.55, e.m_heavybody);
	if (e.qdc_elite)
		step = step * ((e.qdc_elite > 1) ? 0.5 : 0.75);
	float d = FlatDist(e.origin, to), yaw = vectoyaw(FlatDir(e.origin, to)), side = (num_for_edict(e) & 1) ? 1 : -1;
	if (d < 40 || time < e.hitstop_until)
		return TRUE;
	step = min(step, d - 30);
	entity oself = self;
	self = e;
	if (!(self.flags & (FL_ONGROUND | FL_FLY | FL_SWIM)))
	{
		vector v = FlatDir(self.origin, to) * step * 10;
		self.velocity = [v_x, v_y, self.velocity_z];
	}
	else if (!walkmove(yaw, step) && !walkmove(yaw + side * 45, step * 0.7) && !walkmove(yaw - side * 45, step * 0.7))
		walkmove(yaw, step * 0.35);
	self = oself;
	return TRUE;
}

// ---------------------------------------------------------------------------
// Attacks
// ---------------------------------------------------------------------------

void Mon_Hit(float reach, float damage, float knock)
{
	if (!self.enemy.takedamage)
		return;
	vector to = FlatDir(self.origin, self.enemy.origin);
	makevectors([0, self.angles_y, 0]);
	if (FlatDist(self.origin, BoxNearest(self.enemy, self.origin)) - self.maxs_x > reach + 14)
		return;
	if (to * v_forward < 0.25 || !Melee_Level(self, self.enemy))
		return;
	T_Damage(self.enemy, self, Mon_Dmg(damage), to, knock, 0.04, FALSE);
}

// Shoot a missile at a point, flat unless the target is well above/below.
entity Mon_Shoot(vector ofs, vector at, float sp, string mdl, float damage, float yawoff)
{
	makevectors([0, self.angles_y, 0]);
	vector org = self.origin + v_forward * ofs_x + v_right * ofs_y + v_up * ofs_z;
	vector ang = vectoangles(at - org);
	ang_y += yawoff;
	ang_x = -ang_x;
	makevectors(ang);
	entity m = Missile_Fire(self, org, v_forward * sp, mdl, Mon_Dmg(damage));
	m.count = 73;
	return m;
}

void Mon_LeapTouch()
{
	if (self.health <= 0)
		return;
	if (other.classname == "player" && other.takedamage && !self.mi_last)
	{
		self.mi_last = other;
		float dmg = (self.qdc_mon == MON_FIEND) ? 23 : ((self.qdc_mon == MON_DOG || self.qdc_mon == MON_LAMB || self.qdc_mon == MON_WHELP) ? 12 : ((self.qdc_mon == MON_HOOD) ? 15 : 18));
		T_Damage(other, self, Mon_Dmg(dmg), FlatDir(self.origin, other.origin), 260, 0.05, FALSE);
		if (self.qdc_mon == MON_SPAWN)
			sound(self, CHAN_WEAPON, "blob/hit1.wav", 1, ATTN_NORM);
	}
}

void Mon_Leap(float sp, float up)
{
	vector d = FlatDir(self.origin, self.enemy.origin);
	self.angles_y = vectoyaw(d);
	self.touch = Mon_LeapTouch;
	self.mi_last = world;
	self.velocity = d * sp + [0, 0, up];
	self.flags = self.flags - (self.flags & FL_ONGROUND);
	setorigin(self, self.origin + '0 0 1');
	self.m_state = MS_LEAP;
	self.attack_finished = time + 1.6;
	self.m_f = 0;
}

void Mon_StartAttack(float kind, float ff, float n, float tick)
{
	self.m_attack = kind;
	self.fr_att = ff;
	self.fn_att = n;
	self.m_tick = tick;
	Mon_Set(MS_ATTACK, ff);
	self.nextthink = time + tick;
	Mon_Face();
}

// Monsters take turns shooting at one player, so walking into a full room is
// a fight and not a firing squad. Elites ignore the queue.
var float autocvar_qdc_max_shooters = 2;
float Mon_MayShoot()
{
	if (self.qdc_elite)
		return TRUE;
	entity e;
	float n = 0;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e != self && e.enemy == self.enemy && e.m_state == MS_ATTACK && e.m_attack == 2 && e.health > 0)
			n++;
	return n < autocvar_qdc_max_shooters;
}

// Nobody should be shot at from off the screen. How far a monster strikes depends on
// how much its target can see: about as far as the edge of their view, whatever the
// monster could do otherwise.
#define SIGHT_MIN 250
#define SIGHT_MAX 360
float Mon_Sight(entity p)
{
	if (p.classname != "player" || p.first_person || p.cursor_trace_start == '0 0 0')
		return SIGHT_MAX;
	return bound(SIGHT_MIN, vlen(p.cursor_trace_start - p.origin) * 0.44, SIGHT_MAX);
}

// Pick an attack for this moment. TRUE if one was started.
float Mon_TryAttack(float d, float sees)
{
	float t = self.qdc_mon;
	if (sees && Mut_Try(d))
		return TRUE;
	if (self.m_melee && d < self.m_melee && Melee_Level(self, self.enemy))
	{
		if (t == MON_KNIGHT) Mon_StartAttack(1, 42, 11, 0.085);
		else if (t == MON_DOG) Mon_StartAttack(1, 0, 8, 0.09);
		else if (t == MON_OGRE) Mon_StartAttack(1, (random() < 0.5) ? 33 : 47, 14, 0.09);
		else if (t == MON_FIEND) Mon_StartAttack(1, 54, 15, 0.07);
		else if (t == MON_SHAMBLER) Mon_StartAttack(1, 35, 12, 0.095);
		else if (t == MON_HELLKNIGHT) Mon_StartAttack(1, (random() < 0.5) ? 112 : 122, 10, 0.09);
		else if (t >= MON_HUSK) Mon_StartAttack(1, 16, 8, (t == MON_TREANT || t == MON_WOSE || t == MON_PLUMB || Beast_Slow(t)) ? 0.13 : 0.09);
		if (t == MON_OGRE) sound(self, CHAN_WEAPON, "ogre/ogsawatk1.wav", 1, ATTN_NORM);
		if (t == MON_DOG) sound(self, CHAN_VOICE, "dog/dattack1.wav", 1, ATTN_NORM);
		if (t == MON_SHAMBLER) sound(self, CHAN_VOICE, "shambler/melee1.wav", 1, ATTN_NORM);
		return TRUE;
	}
	if (self.m_far && time >= self.m_next && sees && d < min(self.m_far, Mon_Sight(self.enemy)) && d >= self.m_near && Mon_MayShoot()
		&& !(self.qdc_riding && (t == MON_FIEND || t == MON_DOG || t == MON_SPAWN || t == MON_CRAB || t == MON_LAMB || t == MON_LURE || t == MON_HOOD || Beast_Leaps(t))))
	{
		self.m_next = time + self.m_cool * (0.8 + random() * 0.5);
		if (t == MON_GRUNT) Mon_StartAttack(2, 81, 9, 0.11);
		else if (t == MON_ENFORCER) Mon_StartAttack(2, 31, 10, 0.1);
		else if (t == MON_ZOMBIE) Mon_StartAttack(2, 52, 13, 0.085);
		else if (t == MON_OGRE) Mon_StartAttack(2, 61, 6, 0.13);
		else if (t == MON_SCRAG) Mon_StartAttack(2, 29, 13, 0.08);
		else if (t == MON_VORE) Mon_StartAttack(2, 0, 11, 0.11);
		else if (t == MON_SHAMBLER) Mon_StartAttack(2, 65, 12, 0.12);
		else if (t == MON_HELLKNIGHT) Mon_StartAttack(2, 79, 14, 0.08);
		else if (t == MON_FIEND) Mon_StartAttack(3, 27, 4, 0.2);
		else if (t == MON_DOG) Mon_StartAttack(3, 60, 3, 0.1);
		else if (t == MON_SPAWN) Mon_StartAttack(3, 50, 6, 0.07);
		else if (t == MON_CRAB || t == MON_LAMB || t == MON_LURE || t == MON_HOOD || Beast_Leaps(t)) Mon_StartAttack(3, 16, 4, 0.12);
		else if (t >= MON_HUSK) Mon_StartAttack(2, 16, 8, (t == MON_TREANT || t == MON_WOSE || t == MON_PLUMB || Beast_Slow(t)) ? 0.15 : 0.11);
		return TRUE;
	}
	return FALSE;
}

// Called once per animation frame of an attack. f counts from 0.
void Mon_AttackFrame(float f)
{
	float t = self.qdc_mon;
	vector at = self.enemy.origin + '0 0 4';
	entity m;
	float i;

	if (self.m_attack == 4)      // --- a strange one: powers.qc ---
	{
		Mut_Frame(f);
		return;
	}
	if (self.m_attack == 1)      // --- melee ---
	{
		if (f < 5) Mon_Face();
		if (t == MON_HOOD)
		{
			Hood_Melee(f);
			return;
		}
		if (t >= MON_WHELP && Beast_Melee(t, f))
			return;
		if (t >= MON_HAND && Far_Melee(t, f))
			return;
		if (t == MON_KNIGHT)
		{
			if (f >= 3 && f <= 6) walkmove(self.angles_y, 4);
			if (f == 4) sound(self, CHAN_WEAPON, (random() < 0.5) ? "knight/sword1.wav" : "knight/sword2.wav", 1, ATTN_NORM);
			if (f == 6) Mon_Hit(46, 18, 160);
		}
		else if (t == MON_DOG)
		{
			if (f == 4) Mon_Hit(40, 10, 60);
		}
		else if (t == MON_OGRE)
		{
			if (f == 6 || f == 8 || f == 10) Mon_Hit(48, 13, 90);
			walkmove(self.angles_y, 3);
		}
		else if (t == MON_FIEND)
		{
			if (f == 5 || f == 11) { Mon_Face(); Mon_Hit(52, 13, 100); sound(self, CHAN_WEAPON, "demon/dhit2.wav", 0.8, ATTN_NORM); }
			walkmove(self.angles_y, 4);
		}
		else if (t == MON_SHAMBLER)
		{
			if (f == 8) { Mon_Hit(70, 21, 230); sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, ATTN_NORM); }
		}
		else if (t == MON_HELLKNIGHT)
		{
			if (f >= 3 && f <= 7) walkmove(self.angles_y, 5);
			if (f == 4) sound(self, CHAN_WEAPON, "hknight/slash1.wav", 1, ATTN_NORM);
			if (f == 6) Mon_Hit(54, 27, 220);
		}
		else if (t == MON_CARVER)
		{
			if (f >= 2 && f <= 4) walkmove(self.angles_y, 4);
			if (f == 3) sound(self, CHAN_WEAPON, "knight/sword1.wav", 0.9, ATTN_NORM);
			if (f == 4)
			{
				// It eats as it goes
				entity meal = self.enemy;
				float whole = meal.health;
				Mon_Hit(54, 16, 110);
				if (meal.health < whole && self.health < self.max_health)
				{
					self.health = min(self.max_health, self.health + self.max_health * 0.12);
					sound(self, CHAN_VOICE, "demon/dhit2.wav", 0.7, ATTN_NORM);
				}
			}
		}
		else if (t == MON_HUSK)
		{
			if (f == 3 || f == 6) { Mon_Hit(46, 9, 70); sound(self, CHAN_WEAPON, "zombie/z_shot1.wav", 0.7, ATTN_NORM); }
			walkmove(self.angles_y, 3);
		}
		else if (t == MON_CRAB)
		{
			if (f == 4) { Mon_Hit(42, 12, 60); sound(self, CHAN_WEAPON, "weapons/tink1.wav", 1, ATTN_NORM); }
		}
		else if (t == MON_LAMB || t == MON_HANGER)
		{
			if (f == 3 || (f == 6 && t == MON_LAMB)) { Mon_Hit(44, 9, 60); sound(self, CHAN_WEAPON, "zombie/z_shot1.wav", 0.7, ATTN_NORM); }
			if (t == MON_LAMB) walkmove(self.angles_y, 4);
		}
		else if (t == MON_WOSE)
		{
			if (f == 5)
			{
				// The whole arm comes down: it's the ground that gets you
				Mon_Hit(66, 27, 300);
				sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, ATTN_NORM);
				vector gr = self.origin + v_forward * 62 - '0 0 20';
				Boom_Later(gr, self, Mon_Dmg(12), 100, 0.05, FALSE);
				particle(gr, '0 0 4', 100, 70);
			}
		}
		else if (t == MON_TREANT)
		{
			if (f == 5)
			{
				Mon_Hit(70, 34, 360);
				sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, ATTN_NORM);
				particle(self.origin + v_forward * 60 - '0 0 20', '0 0 3', 100, 60);
			}
		}
		return;
	}

	if (self.m_attack == 3)      // --- leaps: crouch first, then jump ---
	{
		Mon_Face();
		if (f == self.fn_att - 1)
		{
			if (t == MON_FIEND)
			{
				sound(self, CHAN_VOICE, "demon/djump.wav", 1, ATTN_NORM);
				Mon_Leap(430, 220);
			}
			else if (t == MON_DOG)
				Mon_Leap(330, 170);
			else if (t == MON_BLOODMANE)
			{
				sound(self, CHAN_VOICE, "qdc/yeti.ogg", 1, ATTN_NORM);
				Mon_Leap(bound(260, FlatDist(self.origin, self.enemy.origin) * 1.35, 430), 270);
			}
			else if (t == MON_WHELP)
			{
				sound(self, CHAN_VOICE, "qdc/whelp.ogg", 0.7, ATTN_NORM);
				Mon_Leap(370, 200);
			}
			else if (t == MON_MACER)
			{
				sound(self, CHAN_VOICE, "knight/ksight.wav", 0.8, ATTN_NORM);
				Mon_Leap(390, 110);
			}
			else if (t == MON_CRAB || t == MON_LAMB || t == MON_LURE || t == MON_HOOD)
			{
				sound(self, CHAN_VOICE, (t == MON_LAMB) ? "qdc/lamb.ogg" : "demon/djump.wav", 0.6, ATTN_NORM);
				Mon_Leap(360, 220);
			}
			else
				Mon_Leap(200 + random() * 160, 210 + random() * 90);
		}
		return;
	}

	// --- ranged ---
	if (t >= MON_WHELP && Beast_Shoot(t, f))
		return;
	if (t >= MON_HAND && Far_Shoot(t, f))
		return;
	if (t == MON_GRUNT)
	{
		if (f < 4) Mon_Face();
		if (f == 4)
		{
			sound(self, CHAN_WEAPON, "soldier/sattck1.wav", 1, ATTN_NORM);
			self.effects = self.effects | EF_MUZZLEFLASH;
			for (i = -1; i <= 1; i++)
			{
				m = Mon_Shoot('18 6 12', at, 400, "progs/spike.mdl", 6, i * 9);
				m.scale = 1.6;
			}
		}
	}
	else if (t == MON_ENFORCER)
	{
		if (f < 6) Mon_Face();
		if (f == 5 || f == 8)
		{
			sound(self, CHAN_WEAPON, "qdc/crossbow.ogg", 1, ATTN_NORM);
			m = Mon_Shoot('26 8 14', at, 420, "progs/qdc_slug.mdl", 12, crandom() * 3);
			Missile_Iron(m);
			m.effects = EF_DIMLIGHT;
		}
	}
	else if (t == MON_ZOMBIE)
	{
		if (f < 10) Mon_Face();
		if (f == 11)
		{
			sound(self, CHAN_WEAPON, "zombie/z_shot1.wav", 1, ATTN_NORM);
			makevectors([0, self.angles_y, 0]);
			vector org = self.origin + v_forward * 14 + '0 0 24';
			float ft = bound(0.4, FlatDist(org, at) / 300, 1.3);
			m = Missile_Fire(self, org, [(at_x - org_x) / ft, (at_y - org_y) / ft, (at_z - org_z) / ft + 400 * ft], "progs/zom_gib.mdl", Mon_Dmg(15));
			m.movetype = MOVETYPE_BOUNCE;
			m.avelocity = '600 200 300';
			m.scale = 1.4;
			m.noise = "zombie/z_miss.wav";
			m.count = 73;
		}
	}
	else if (t == MON_OGRE)
	{
		if (f < 3) Mon_Face();
		if (f == 3)
		{
			// Aims a little ahead of a moving target.
			sound(self, CHAN_WEAPON, "weapons/grenade.wav", 1, ATTN_NORM);
			at = self.enemy.origin + self.enemy.velocity * 0.35;
			m = Grenade_Lob(self, self.origin + '0 0 24', at, 42 * (self.qdc_elite ? 1.3 : 1), 110, 1.7);
		}
	}
	else if (t == MON_SCRAG)
	{
		if (f < 8) Mon_Face();
		if (f == 4 || f == 8)
		{
			sound(self, CHAN_WEAPON, "wizard/wattack.wav", 1, ATTN_NORM);
			// The second spit leads the target.
			if (f == 8) at = at + self.enemy.velocity * 0.6;
			m = Mon_Shoot([10, (f == 4) ? 14 : -14, 20], at, 360, "progs/w_spike.mdl", 11, 0);
			m.scale = 1.5;
			m.count = 56;
			m.noise = "wizard/hit.wav";
		}
	}
	else if (t == MON_VORE)
	{
		Mon_Face();
		if (f == 1) sound(self, CHAN_VOICE, "shalrath/attack.wav", 1, ATTN_NORM);
		if (f == 8)
		{
			sound(self, CHAN_WEAPON, "shalrath/attack2.wav", 1, ATTN_NORM);
			m = Mon_Shoot('20 0 24', at, 230, "progs/v_spike.mdl", 20, 0);
			m.mi_splash = 30;
			m.mi_radius = 90;
			m.mi_home = 0.28;
			m.scale = 0.7;
			Shot_Make(m, "Spiked pod");
			m.enemy = self.enemy;
			m.attack_finished = time + 5;
			m.think = Missile_Home;
			m.nextthink = time + 0.2;
			m.avelocity = '300 300 300';
			m.effects = EF_DIMLIGHT | EF_RED;
		}
	}
	else if (t == MON_SHAMBLER)
	{
		// It marks where you are at the start, then the bolt lands there.
		// Keep moving and it misses.
		if (f <= 2) { Mon_Face(); self.m_aim = self.enemy.origin; }
		if (f == 2) Mark(MARK_STORM, self.m_aim - '0 0 22', 44, 0.6);
		if (f == 0) sound(self, CHAN_WEAPON, "shambler/sattck1.wav", 1, ATTN_NORM);
		if (f >= 1 && f <= 5)
		{
			particle(self.origin + '0 0 60' + randomvec() * 24, '0 0 2', 225, 20);
			particle(self.m_aim - '0 0 20', '0 0 3', 225, 16);
			self.effects = self.effects | EF_BRIGHTLIGHT;
		}
		if (f >= 6 && f <= 9)
		{
			self.effects = self.effects - (self.effects & EF_BRIGHTLIGHT);
			vector from = self.origin + '0 0 48';
			vector dir = normalize(self.m_aim - from);
			traceline(from, from + dir * 640, MOVE_NOMONSTERS, self);
			vector end = trace_endpos;
			te_lightning1(self, from, end);
			if (f == 6) sound(self, CHAN_WEAPON, "shambler/sboom.wav", 1, ATTN_NORM);
			entity p;
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			{
				// Distance from the player to the beam.
				vector rel = p.origin - from;
				float along = bound(0, rel * dir, vlen(end - from));
				if (p.takedamage && vlen(from + dir * along - p.origin) < 40)
				{
					hit_kind = RES_STORM;
					T_Damage(p, self, Mon_Dmg(6), FlatDir(from, p.origin), 40, 0, FALSE);
				}
			}
		}
	}
	else if (t == MON_CARVER)
	{
		if (f < 4) Mon_Face();
		if (f == 4)
		{
			sound(self, CHAN_WEAPON, "knight/sword2.wav", 1, ATTN_NORM);
			m = Mon_Shoot('16 -8 22', at + self.enemy.velocity * 0.25, 330, "progs/qdc_cleaver.mdl", 13, 0);
			m.avelocity = '0 900 0';
			m.scale = 0.9;
			m.noise = "weapons/tink1.wav";
			m.count = 73;
		}
	}
	else if (t == MON_HUSK)
	{
		if (f < 4) Mon_Face();
		if (f == 4)
		{
			sound(self, CHAN_WEAPON, "zombie/z_miss.wav", 1, ATTN_NORM);
			for (i = -1; i <= 1; i++)
			{
				m = Mon_Shoot('16 0 20', at, 240 - fabs(i) * 40, "progs/w_spike.mdl", 6, i * 17);
				m.scale = 1.8;
				m.mi_pois = 4;
				m.count = 56;
				m.noise = "wizard/hit.wav";
			}
		}
	}
	else if (t == MON_TREANT)
	{
		if (f < 4) Mon_Face();
		if (f == 1) sound(self, CHAN_WEAPON, "shambler/melee1.wav", 1, ATTN_NORM);
		if (f == 5)
			Power_Cast(self, PW_SPIKES, self.enemy.origin, Mon_Dmg(15));
	}
	else if (t == MON_HANGER)
	{
		// The noose goes down where you stand. Be somewhere else.
		if (f == 0)
		{
			self.m_aim = self.enemy.origin;
			Mark(MARK_STORM, self.m_aim - '0 0 22', 46, 0.55);
			sound(self, CHAN_WEAPON, "knight/sword1.wav", 0.6, ATTN_NORM);
		}
		Mon_Face();
		if (f < 5)
			for (i = 0; i < 10; i++)
				particle(self.m_aim + [cos(i * 0.628 + f) * 44, sin(i * 0.628 + f) * 44, -20], '0 0 1', 100, 3);
		if (f == 5)
		{
			sound(self, CHAN_WEAPON, "zombie/z_shot1.wav", 1, ATTN_NORM);
			vector up = self.origin + '0 0 40';
			for (i = 0; i < 14; i++)
				particle(up + (self.m_aim - up) * (i / 14), '0 0 0', 100, 6);
			entity c;
			for (c = find(world, classname, "player"); c; c = find(c, classname, "player"))
				if (c.health > 0 && c.takedamage && FlatDist(c.origin, self.m_aim) < 46 && fabs(c.origin_z - self.m_aim_z) < 60)
				{
					T_Damage(c, self, Mon_Dmg(13), FlatDir(self.origin, c.origin), 0, 0.05, FALSE);
					c.flags = c.flags - (c.flags & FL_ONGROUND);
					c.velocity = FlatDir(c.origin, self.origin) * min(420, FlatDist(c.origin, self.origin) * 2.2) + '0 0 220';
				}
		}
	}
	else if (t == MON_WOSE)
	{
		if (f < 5) { Mon_Face(); self.m_aim = self.enemy.origin + self.enemy.velocity * 0.4; }
		if (f == 1) sound(self, CHAN_WEAPON, "shambler/melee1.wav", 1, ATTN_NORM);
		if (f == 5)
		{
			sound(self, CHAN_WEAPON, "weapons/grenade.wav", 1, ATTN_NORM);
			m = Grenade_Lob(self, self.origin + '0 0 60', self.m_aim, 30 * (self.qdc_elite ? 1.3 : 1), 105, 1.5);
			setmodel(m, "progs/qdc_deadfall.mdl");
			setsize(m, '0 0 0', '0 0 0');
			m.scale = 0.42;
			m.avelocity = '90 700 0';
		}
	}
	else if (t == MON_FLOATER)
	{
		Mon_Face();
		if (f == 2) sound(self, CHAN_WEAPON, "shalrath/attack.wav", 0.8, ATTN_NORM);
		if (f >= 3 && f <= 6)
		{
			m = Mon_Shoot('14 0 4', at, 200 + f * 14, "progs/lavaball.mdl", 9, crandom() * 14);
			m.scale = 0.35;
			m.mi_fire = 3;
			m.count = 234;
			m.effects = EF_DIMLIGHT;
		}
	}
	else if (t == MON_MARINE)
	{
		if (f < 3) { Mon_Face(); self.m_aim = self.enemy.origin; }
		if (f >= 3 && f <= 6)
		{
			// A burst that starts where you were and swings after you
			sound(self, CHAN_WEAPON, "qdc/crossbow.ogg", 0.8, ATTN_NORM);
			m = Mon_Shoot('30 7 12', self.m_aim + (self.enemy.origin - self.m_aim) * ((f - 3) / 3), 430, "progs/qdc_slug.mdl", 8, 0);
			Missile_Iron(m);
			m.effects = (f == 4) ? EF_DIMLIGHT : 0;
		}
		if (f == 7 && random() < 0.4)
		{
			sound(self, CHAN_WEAPON, "weapons/grenade.wav", 1, ATTN_NORM);
			Grenade_Lob(self, self.origin + '0 0 24', self.enemy.origin + self.enemy.velocity * 0.4, 32, 100, 1.5);
		}
	}
	else if (t == MON_HELLKNIGHT)
	{
		if (f < 5) Mon_Face();
		if (f == 2) sound(self, CHAN_WEAPON, "hknight/attack1.wav", 1, ATTN_NORM);
		if (f >= 6 && f <= 11)
		{
			// Sweep the fan from one side to the other: step through a gap.
			if (f == 6) self.m_aim = self.enemy.origin;
			m = Mon_Shoot('20 0 10', self.m_aim, 330, "progs/k_spike.mdl", 13, (f - 8.5) * 11);
			m.effects = EF_DIMLIGHT;
			m.count = 234;
		}
	}
}

// ---------------------------------------------------------------------------
// The brain
// ---------------------------------------------------------------------------

float Mon_InHazard()
{
	float c = Contents_At(self.origin + [0, 0, self.mins_z + 4]);
	return (c == CONTENT_LAVA || c == CONTENT_SLIME);
}

void Mon_Brain()
{
	float d, sees;
	Flash_Update(self);
	if (HitStop_Frozen())
		return;
	self.nextthink = time + 0.1;

	// Knocked into lava or acid: gone.
	if (self.health > 0 && !(self.flags & FL_FLY) && Mon_InHazard())
	{
		dmg_explosive = TRUE;
		T_Damage(self, world, 5000, '0 0 0', 0, 0, TRUE);
		dmg_explosive = FALSE;
		return;
	}

	switch (self.m_state)
	{
	case MS_STAND:
		// Nobody anywhere near: sleep.
		if (!Mon_Audience(1500))
		{
			self.nextthink = time + 0.6 + random() * 0.4;
			return;
		}
		self.m_f += 1;
		self.frame = self.fr_stand + (self.m_f % self.fn_stand);
		if (self.m_f % 3 == 0)
		{
			entity t = Mon_FindTarget(self.lure_hid ? 190 : 620);
			if (t)
				Mon_Alert(self, t, TRUE);
		}
		return;

	case MS_RUN:
		if (!self.enemy || self.enemy.health <= 0 || !self.enemy.takedamage || (time < self.enemy.shroud_until && self != boss))
		{
			self.enemy = Mon_FindTarget(1000);
			self.goalentity = self.enemy;
			if (!self.enemy)
			{
				Mon_Set(MS_STAND, self.fr_stand);
				return;
			}
		}
		if (self.qdc_mon == MON_HOOD && self != boss && Hood_Lost())
		{
			self.enemy = world;
			Mon_Set(MS_STAND, self.fr_stand);
			return;
		}
		self.m_f += 1;
		self.frame = self.fr_run + (self.m_f % self.fn_run);
		d = FlatDist(self.origin, BoxNearest(self.enemy, self.origin)) - self.maxs_x;
		sees = Mon_Sees(self.enemy);
		if (Mon_TryAttack(d, sees))
			return;
		Mon_Face();
		if (self.qdc_riding)
			return;             // its mount does the walking
		float sp = self.m_speed * autocvar_qdc_enemy_speed * (self.qdc_elite ? 1.1 : 1) * Beast_Pace();
		// Shooters keep their distance: circle instead of walking into you.
		if (sees && !self.m_melee && self.m_far && self.qdc_mon != MON_SPAWN && d < self.m_far * 0.5)
		{
			if (random() < 0.06) self.m_strafe = -self.m_strafe;
			float yaw = self.angles_y + self.m_strafe * ((d < 130) ? 140 : 90);
			if (!walkmove(yaw, sp * 0.8))
				self.m_strafe = -self.m_strafe;
			return;
		}
		movetogoal(sp);
		return;

	case MS_ATTACK:
		self.nextthink = time + self.m_tick;
		Mon_AttackFrame(self.m_f);
		if (self.m_state != MS_ATTACK)
			return;
		self.m_f += 1;
		if (self.m_f >= self.fn_att)
		{
			self.effects = self.effects - (self.effects & EF_BRIGHTLIGHT);
			Mon_Run();
			return;
		}
		self.frame = self.fr_att + self.m_f;
		return;

	case MS_LEAP:
		self.m_f += 1;
		if (self.qdc_mon == MON_FIEND) self.frame = 27 + min(4 + self.m_f, 9);
		else if (self.qdc_mon == MON_DOG) self.frame = 60 + min(3 + self.m_f, 8);
		else if (self.qdc_mon == MON_CRAB || self.qdc_mon == MON_LAMB || self.qdc_mon == MON_LURE || self.qdc_mon == MON_HOOD || Beast_Leaps(self.qdc_mon)) self.frame = 19 + (self.m_f % 3);
		else self.frame = 56 + (self.m_f % 4);
		if ((self.m_f > 2 && (self.flags & FL_ONGROUND)) || time > self.attack_finished)
		{
			self.touch = SUB_Null;
			Mon_Run();
			if (self.qdc_mon >= MON_WHELP)
				Beast_Lands();
		}
		return;

	case MS_PAIN:
		self.nextthink = time + 0.08;
		self.m_f += 1;
		if (self.m_f >= self.fn_att)
			Mon_Run();
		else
			self.frame = self.fr_att + self.m_f;
		return;

	case MS_DIE:
		self.nextthink = time + 0.09;
		self.m_f += 1;
		if (self.m_f >= self.fn_att)
		{
			self.scale = max(self.scale, 1);
			MakeCorpse(self, self.m_head);
			return;
		}
		self.frame = self.fr_att + self.m_f;
		return;

	case MS_DOWN:
		// Zombies: fall over, lie there, get back up. Hit them while they're
		// down to burst them for good.
		self.m_f += 1;
		if (self.m_f < 11)
			self.frame = 162 + self.m_f;
		else if (self.m_f < 50)
			self.frame = 172;
		else if (self.m_f < 69)
		{
			self.frame = 173 + (self.m_f - 50);
			if (self.m_f == 50)
				sound(self, CHAN_VOICE, "zombie/z_idle.wav", 1, ATTN_NORM);
		}
		else
		{
			self.health = self.max_health * 0.6;
			setsize(self, VEC_HULL_MIN, '16 16 40');
			self.solid = SOLID_SLIDEBOX;
			Mon_Run();
		}
		return;
	}
}

void Mon_Think()
{
	// Frozen solid
	if (time < self.fx_frozen_until && self.classname == "enemy")
	{
		Flash_Update(self);
		self.velocity = [0, 0, self.velocity_z];
		self.nextthink = time + 0.1;
		return;
	}
	if (time < self.stun_until && self.classname == "enemy" && self.health > 0)
	{
		Flash_Update(self);
		if (random() < 0.4)
			particle(self.origin + [crandom() * 14, crandom() * 14, 44], '0 0 1', 111, 3);
		if (self.flags & FL_ONGROUND)
			self.velocity = self.velocity * 0.6;
		self.hitstop_until = 0;
		self.nextthink = time + 0.1;
		return;
	}
	if (self.lure_hid && (self.m_state != MS_STAND || self.health <= 0) && self.classname == "enemy")
		Lure_Up();
	Mon_Brain();
	if (gd_w && time > self.light_time)
	{
		self.light_time = time + 0.4;
		Light_Update(self);
	}
	if (self.classname != "enemy" || self.health <= 0)
		return;
	if ((place_num == PLACE_TOWN || place_num == PLACE_RIME || place_num == PLACE_ASH) && Town_Holds(self))
		return;
	if (self.nm_mods)
		Named_Frame();
	if (self.nemesis)
		Nem_Think();
	// Chilled: everything takes longer
	if (time < self.fx_cold_until && self.nextthink > time)
		self.nextthink = time + (self.nextthink - time) * (self.qdc_elite ? 1.35 : 1.9);
}

// ---------------------------------------------------------------------------
// Pain and death
// ---------------------------------------------------------------------------

void Mon_Pain(entity attacker, float damage)
{
	if (attacker.classname == "player")
	{
		if (!self.enemy)
			Mon_Alert(self, attacker, TRUE);
		else if (random() < 0.4)
		{
			self.enemy = attacker;
			self.goalentity = attacker;
		}
	}
	if (self.nm_mods)
		Named_Hurt();
	if (self.m_state == MS_DOWN || self.m_state == MS_LEAP || time < self.fx_frozen_until)
		return;
	if (time < self.pain_finished)
		return;
	float big = (damage >= 60 * Threat_Health(Threat()));
	if (random() < 0.5 || big)
		sound(self, CHAN_VOICE, self.snd_pain, 1, ATTN_NORM);
	if (!self.m_flinch || (!big && random() > self.m_flinch))
	{
		self.pain_finished = time + 0.4;
		return;
	}
	self.fr_att = big ? self.fr_stag : self.fr_pain;
	self.fn_att = big ? self.fn_stag : self.fn_pain;
	self.pain_finished = time + (big ? 1.6 : 1.1);
	self.effects = self.effects - (self.effects & EF_BRIGHTLIGHT);
	Mon_Set(MS_PAIN, self.fr_att);
	self.nextthink = max(time + 0.08, self.hitstop_until);
}

void Mon_Die(entity attacker, float overkill, float heavy)
{
	if (self.nemesis && Nem_Rises(self))
		return;
	vector dir = FlatDir(attacker.origin, self.origin);
	if (attacker == world)
		dir = '0 0 0';
	float gib = (overkill >= autocvar_qdc_gib_overkill || dmg_explosive || (heavy && overkill >= autocvar_qdc_gib_overkill * 0.5));

	if (time < self.fx_frozen_until)
	{
		// Shatter
		gib = TRUE;
		particle(self.origin, dir * 6, 44, 120);
	}

	// Zombies that aren't blown apart only fall over.
	if (self.qdc_mon == MON_ZOMBIE && self.m_state != MS_DOWN && !gib && self.m_revives > 0)
	{
		self.m_revives -= 1;
		sound(self, CHAN_VOICE, "zombie/z_fall.wav", 1, ATTN_NORM);
		self.health = 25;
		self.takedamage = DAMAGE_AIM;
		self.solid = SOLID_TRIGGER;      // walk over it; it can still be hit
		setsize(self, '-16 -16 -24', '16 16 0');
		Mon_Set(MS_DOWN, 162);
		self.nextthink = time + 0.1;
		return;
	}

	if (attacker.classname == "player")
	{
		attacker.qdc_kills = attacker.qdc_kills + 1;
		Leg_Kill(attacker, self);
	}
	if (self.nm_mods)
	{
		Graft_NamedDies(self, attacker);
		Named_Die();
		if (self.nemesis)
			Nem_Dies(self, attacker);
	}
	Fx_Clear(self);
	self.colormod = self.qdc_tint;

	self.flags = self.flags - (self.flags & (FL_FLY | FL_ONGROUND));
	self.effects = 0;
	self.clickable = FALSE;
	self.touch = SUB_Null;
	if (Mon_InHazard())
		dir = '0 0 1';
	else
		Loot_EnemyDrop(self.origin, self.qdc_lesser ? -1 : self.qdc_elite, self.qdc_mon);

	if (attacker.classname == "player")
		Xp_Kill(self);
	float group = self.qdc_group;
	float t = self.qdc_mon;
	vector org = self.origin;
	Beast_Dies(self);

	if (gib || self.m_state == MS_DOWN || t == MON_SPAWN)
	{
		self.classname = "gib";
		GibExplode(self, self.m_head, dir, heavy ? 380 : 240);
		if (t == MON_SPAWN)
			Explode(org, self, 45, 130, self);
	}
	else
	{
		// A light kill: the body drops and stays.
		sound(self, CHAN_VOICE, self.snd_die, 1, ATTN_NORM);
		self.classname = "dying";
		self.solid = SOLID_NOT;
		self.deadflag = DEAD_DYING;
		self.movetype = MOVETYPE_STEP;
		float second = (random() < 0.5);
		self.fr_att = second ? self.fr_die2 : self.fr_die;
		self.fn_att = second ? self.fn_die2 : self.fn_die;
		Mon_Set(MS_DIE, self.fr_att);
		self.nextthink = max(time + 0.08, self.hitstop_until);
	}
	if (group)
		Group_Check(group);
}

// ---------------------------------------------------------------------------
// Spawning
// ---------------------------------------------------------------------------

void Mon_Size(entity e)
{
	if (Mon_Big(e.qdc_mon))
		setsize(e, '-32 -32 -24', '32 32 64');
	else
		setsize(e, VEC_HULL_MIN, '16 16 40');
}

float mon_basehealth;


entity Mon_Create(float t, vector org, float elite, float arrive)
{
	entity e = spawn();
	e.classname = "enemy";
	e.qdc_mon = t;
	e.qdc_elite = elite;
	e.m_flinch = 0.6;
	Mon_Setup(e, t);
	mon_basehealth = e.health;
	setmodel(e, Mon_Model(t));
	e.scale = 1;
	Mon_Size(e);
	setorigin(e, org);

	if (elite)
	{
		e.health = e.health * 2.2;
		e.scale = 1.25;
		e.effects = EF_DIMLIGHT;
		e.qdc_tint = '1.6 1.25 0.5';
		e.m_flinch = e.m_flinch * 0.4;
	}
	// More players and later runs, tougher monsters.
	e.health = e.health * autocvar_qdc_enemy_health * Threat_Health(Threat());
	Party_Ready(e);
	e.max_health = e.health;
	e.xp_base = 4 + pow(mon_basehealth, 0.75) * 0.32;
	e.netname = Mon_Name(t);

	e.colormod = e.qdc_tint;
	e.pvsflags = PVSF_IGNOREPVS;     // the camera sees over walls, so never hide one
	e.takedamage = DAMAGE_AIM;
	e.clickable = TRUE;
	e.solid = SOLID_SLIDEBOX;
	e.movetype = MOVETYPE_STEP;
	e.flags = FL_MONSTER;
	e.yaw_speed = 30;
	e.angles_y = random() * 360;
	e.th_pain = Mon_Pain;
	e.th_die = Mon_Die;
	e.m_state = MS_STAND;
	e.frame = e.fr_stand;
	e.m_f = floor(random() * 10);
	e.m_strafe = (random() < 0.5) ? 1 : -1;
	e.think = Mon_Think;
	e.nextthink = time + 0.1 + random() * 0.3;
	entity oself = self;
	self = e;
	if (t == MON_SCRAG || t == MON_FLOATER || t == MON_HANGER)
	{
		self.flags = self.flags | FL_FLY;
		setorigin(self, org + '0 0 34');
	}
	else
		droptofloor();
	self = oself;
	if ((t == MON_LURE || t == MON_WETHER) && !arrive && !elite)
		Lure_Hide(e);

	if (arrive)
	{
		te_teleport(e.origin);
		entity target = world;
		self = e;
		target = Mon_FindTarget(1600);
		if (!target) target = find(world, classname, "player");
		self = oself;
		if (target)
			Mon_Alert(e, target, FALSE);
	}
	return e;
}

float Spot_Occupied(vector org)
{
	entity e = findradius(org, 48);
	while (e)
	{
		if (e.solid == SOLID_SLIDEBOX || e.solid == SOLID_BBOX)
			return TRUE;
		e = e.chain;
	}
	return FALSE;
}

// Map entity. Keys: qdc_mon (which one), qdc_group, qdc_elite, angle.
// With a targetname it waits, unseen, until something triggers it.
void Mon_Arrive()
{
	if (Spot_Occupied(self.origin))
	{
		self.nextthink = time + 0.5;
		return;
	}
	entity e = Mon_Create(self.qdc_mon, self.origin, self.qdc_elite, TRUE);
	e.qdc_group = self.qdc_group;
	if (self.qdc_lesser)
		Mon_Lesser(e);
	remove(self);
}

void Mon_Used(entity activator)
{
	self.used = __NULL__;
	self.think = Mon_Arrive;
	self.nextthink = time + 0.2 + random() * 0.7;
}

// One or two ordinary monsters per level turn out to have a name.
float named_left;
float Far_FromStart(vector org)
{
	entity s = find(world, classname, "info_player_start");
	return (s && vlen(s.origin - org) > 900);
}

void Mon_Place()
{
	// In Nightmare more of them are elites
	if (tier_num && !self.qdc_elite && !self.qdc_lesser && !self.qdc_named && random() < min(0.25, tier_num * 0.03))
		self.qdc_elite = 1;
	entity e = Mon_Create((self.qdc_named && !self.qdc_mon) ? Named_Kind(self.qdc_named) : self.qdc_mon, self.origin, self.qdc_elite, FALSE);
	e.qdc_group = self.qdc_group;
	e.wood_id = self.wood_id;
	e.qu_tag = self.qu_tag;
	if (self.qdc_lesser)
		Mon_Lesser(e);
	if (self.qdc_named)
		Named_Make(e, self.qdc_named);
	else if (named_left > 0 && !self.qdc_lesser && !self.qdc_elite && !self.qdc_group && random() < 0.07 && Far_FromStart(self.origin))
	{
		named_left -= 1;
		Named_Make(e, 99);
	}
	if (e.qu_tag)
		Quest_Monster(e);
	Mut_Make(e, self.qdc_mutant);
	if (self.qdc_rider)
	{
		entity r = Mon_Create(self.qdc_rider, self.origin + '0 0 90', 0, FALSE);
		r.qdc_group = self.qdc_group;
		Mount_Up(r, e);
		if (random() < 0.35)
			Mut_Make(r, Mut_Random());
	}
	if (self.angles_y)
		e.angles_y = self.angles_y;
	remove(self);
}

entity Player_Near(vector org, float r);
void Mon_Await()
{
	// Around the town: how hard they are depends on the heroes, so wait for one.
	self.nextthink = time + 0.4;
	if (!find(world, classname, "player"))
		return;
	self.think = Mon_Place;
	self.nextthink = time + 0.2 + random() * 2;
}
void qdc_monster()
{
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.classname = "monster_waiting";
	self.shuffle = SHUFFLE_MONSTER;
	self.shuffle_n = ++shuffle_count;
	if (Wood_Gone(self))
	{
		Shuffle_Gone(self);
		return;
	}
	monsters_total += 1;
	if (self.targetname != "")
		self.used = Mon_Used;
	else
	{
		self.think = Mon_Place;
		// Named ones come last, so their followers find free floor.
		self.nextthink = time + (self.qdc_named ? 1 : 0.3 + random() * 0.4);
		if (!level_num)
			self.think = Mon_Await;
	}
}

// Monsters still to beat (alive or waiting in ambush).
float next_count;
void Count_Monsters()
{
	if (time < next_count)
		return;
	next_count = time + 0.5;
	entity e;
	enemies_alive = 0;
	Party_Count();
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
	{
		enemies_alive++;
		Party_Adjust(e);
	}
	for (e = find(world, classname, "monster_waiting"); e; e = find(e, classname, "monster_waiting"))
	{
		enemies_alive++;
		Party_Adjust(e);
	}
}
