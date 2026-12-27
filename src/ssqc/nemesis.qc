// nemesis.qc
// The monster that killed you. It gets a name, tears off one of your grafts
// (or takes your weapon, if you wear none) and uses it. Then it leaves, and
// comes back: on a later level, or on a later run, stronger, and shaped by how
// you last fought it. Killing it is the only way to be rid of it, and gives you
// back what it took, better than it was.
//
// There is one at a time, for the whole team. While it lives, other monsters
// only kill you; but it takes something from everybody it kills.
//
// It is written down in qdc/data/qdc_nemesis.txt on the computer that hosts,
// every time something changes, so it outlives the game being closed.

#define NEM_FILE "qdc_nemesis.txt"
#define NEM_MAX 6           // things it can carry
#define NEM_WEAPON 100      // nem_part: a weapon, not a graft

#define SCAR_NONE  0        // you never touched it
#define SCAR_FIRE  1        // burned: fire only half works any more
#define SCAR_COLD  2
#define SCAR_POIS  3
#define SCAR_SHOT  4        // shot from far away: now it is suddenly next to you
#define SCAR_BLADE 5        // cut up: scar tissue, and it strikes back

float nem_on;               // there is one
string nem_name;
float nem_mon, nem_rank, nem_kills, nem_scar, nem_mods, nem_wait;
float nem_hurt;             // how much of its health it still lacks from last time, 0 to 1
float nem_n;
float nem_part[NEM_MAX], nem_grade[NEM_MAX];
string nem_who[NEM_MAX], nem_item[NEM_MAX];

entity nem_here;            // it, while it is in the level
float nem_due, nem_when, nem_warned, nem_leave, nem_told;
float nem_look, nem_lost, nem_half;

.vector hurt_how;           // damage heroes did to this monster: fire, cold, poison
.vector hurt_way;           // from afar, up close
.float nm_gun, nm_pod, nm_arm, nm_rose;

float sight_1, sight_2, sight_3;
.string saved_pack;           // campaign.qc
string Item_Save(entity e);
entity Item_Load(entity p, string s);
void Say_At(entity who, string name, string line, float secs);

// ---------------------------------------------------------------------------
// The file
// ---------------------------------------------------------------------------
void Nem_Save()
{
	float f = fopen(NEM_FILE, FILE_WRITE), i;
	if (f < 0)
		return;
	if (nem_on)
	{
		fputs(f, "QDC nemesis 1\n");
		fputs(f, strcat("N|", nem_name, sprintf("|%g|%g|%g|%g", nem_mon, nem_rank, nem_kills, nem_scar), sprintf("|%g|%g|%g\n", nem_mods, nem_wait, nem_hurt)));
		for (i = 0; i < nem_n; i++)
			fputs(f, strcat(sprintf("P|%g|%g|", nem_part[i], nem_grade[i]), nem_who[i], "\n"), (nem_part[i] == NEM_WEAPON) ? strcat(nem_item[i], "\n") : "");
	}
	fclose(f);
}

void Nem_Load()
{
	nem_on = nem_n = nem_hurt = 0;
	float f = fopen(NEM_FILE, FILE_READ);
	if (f < 0)
		return;
	string s = fgets(f);
	if (s == "QDC nemesis 1")
		while ((s = fgets(f)))
		{
			float n = tokenizebyseparator(s, "|");
			if (argv(0) == "N" && n >= 8)
			{
				nem_name = argv(1);
				nem_mon = stof(argv(2));
				nem_rank = stof(argv(3));
				nem_kills = stof(argv(4));
				nem_scar = stof(argv(5));
				nem_mods = stof(argv(6));
				nem_wait = stof(argv(7));
				nem_hurt = (n > 8) ? bound(0, stof(argv(8)), 0.5) : 0;      // (not before round 32)
				nem_on = (nem_mon >= 1 && nem_mon <= MON_COUNT);
			}
			else if (argv(0) == "P" && n >= 4 && nem_n < NEM_MAX)
			{
				nem_part[nem_n] = stof(argv(1));
				nem_grade[nem_n] = stof(argv(2));
				nem_who[nem_n] = argv(3);
				if (nem_part[nem_n] == NEM_WEAPON)
					nem_item[nem_n] = fgets(f);
				nem_n++;
			}
		}
	fclose(f);
}

// From worldspawn. Every level it stays away from is one fewer to wait.
void Nem_Level()
{
	Nem_Load();
	if (!level_num || !nem_on)
		return;
	nem_wait = max(0, nem_wait - 1);
	Nem_Save();
	nem_due = (nem_wait <= 0);
	if (level_num == 1 && !run_num && Mon_Big(nem_mon))
		nem_due = FALSE;             // too much for fresh heroes: it waits for them further down
	nem_when = 75 + random() * 75;
}

// ---------------------------------------------------------------------------
// What it says
// ---------------------------------------------------------------------------
string Nem_Owned(float i)
{
	return strcat(nem_who[i], "'s ", (nem_part[i] == NEM_WEAPON) ? "weapon" : Part_Name(nem_part[i]));
}

float Nem_Mods();
string Nem_Title()
{
	string s = "", can = "";
	float i, m = Nem_Mods();
	for (i = 0; i < NM_COUNT; i++)
		if (m & pow(2, i))
			can = strcat(can, (can == "") ? "" : ", ", Named_PowerName(pow(2, i)));
	for (i = 0; i < nem_n; i++)
		s = strcat(s, i ? ", " : "", Nem_Owned(i));
	return strcat("Nemesis: ", can, (s == "") ? "" : strcat(". Wears ", s));
}

// It licks its wounds between meetings, but not all of them: a quarter of what
// you did to it is still there when it comes back.
void Nem_Wounds()
{
	entity e = nem_here;
	if (!nem_on || !e || e.classname != "enemy" || !e.nemesis || e.health <= 0)
		return;
	nem_hurt = max(nem_hurt, bound(0, 1 - e.health / e.max_health, 1) * 0.25);
	Nem_Save();
}

string Nem_Gloat()             // over the body
{
	if (nem_scar == SCAR_NONE) return "You never even touched me.";
	switch (floor(random() * 4))
	{
	case 0: return "This is mine now. So is your name.";
	case 1: return "You won't be needing that.";
	case 2: return "It fits me better.";
	}
	return "Get up. I want to do it again.";
}

string Nem_Greeting()          // when it comes back
{
	if (nem_rank > 2 && random() < 0.4)
		return strcat("That's ", ftos(nem_kills), " times I have killed you. I counted.");
	if (nem_n && random() < 0.35)
		return strcat(Nem_Owned(floor(random() * nem_n)), " still remembers you.");
	switch (nem_scar)
	{
	case SCAR_FIRE: return "You burned me. Look. I like the fire now.";
	case SCAR_COLD: return "I am still cold from last time. Come and warm me.";
	case SCAR_POIS: return "I drank what you gave me. I got used to it.";
	case SCAR_SHOT: return "You kept your distance last time. Not this time.";
	case SCAR_BLADE: return "Count the scars. You made every one. Now they're armour.";
	}
	return "You didn't leave a mark on me. I'll leave some on you.";
}

string Nem_Half()              // when it is losing
{
	if (nem_n && random() < 0.5)
		return strcat("You want ", Nem_Owned(floor(random() * nem_n)), " back? Come and pull it off.");
	return (random() < 0.5) ? "Yes. Like that. I'll remember that too." : "If I live, I'll find you again. If I die, someone else will.";
}

// ---------------------------------------------------------------------------
// Making a monster into it
// ---------------------------------------------------------------------------
float Nem_Mods()
{
	float m = nem_mods, i;
	if (nem_scar == SCAR_SHOT) m |= NM_BLINK;
	if (nem_scar == SCAR_BLADE) m |= NM_STORM;
	for (i = 0; i < nem_n; i++)
	{
		if (nem_part[i] == PT_FURNACE) m |= NM_FIRE;
		if (nem_part[i] == PT_WINGS) m |= NM_BLINK;
	}
	return m ? m : NM_VAMP;
}

void Nem_Dress(entity e)
{
	float i, k;
	e.nemesis = TRUE;
	e.qdc_elite = 2;
	e.qdc_lesser = FALSE;
	e.netname = nem_name;
	e.nm_title = Nem_Title();
	e.nm_mods = Nem_Mods();
	e.nm_boss = world;
	e.m_revives = 0;
	e.worn_base = e.worn_look = 0;
	for (i = 0; i < PLACES; i++)
		e.gr_k[i] = e.gr_g[i] = 0;
	for (i = 0; i < nem_n; i++)
	{
		k = nem_part[i];
		if (k == NEM_WEAPON)
		{
			tokenizebyseparator(nem_item[i], "|");
			e.worn_base = stof(argv(0));
			e.worn_look = stof(argv(1));
			if (stof(argv(18))) e.worn_look += 4;
			else if (stof(argv(19))) e.worn_look += 8;
			else if (stof(argv(20))) e.worn_look += 12;
			continue;
		}
		e.gr_k[Part_Place(k)] = k;
		e.gr_g[Part_Place(k)] = nem_grade[i];
	}
	// Scorched, frostbitten, sick, or scarred all over
	e.qdc_tint = '1.5 0.75 0.75';
	if (nem_scar == SCAR_FIRE) e.qdc_tint = '1.25 0.6 0.4';
	if (nem_scar == SCAR_COLD) e.qdc_tint = '0.8 1.05 1.7';
	if (nem_scar == SCAR_POIS) e.qdc_tint = '0.85 1.4 0.55';
	e.colormod = e.qdc_tint;
	e.effects = EF_DIMLIGHT;
	Worn_Show(e);
	if (e.worn_view)
		e.worn_view.SendFlags = 1;
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.tgt_last = world;       // the name on the screen has changed
}

// ---------------------------------------------------------------------------
// It takes from you
// ---------------------------------------------------------------------------
string Nem_Clean(string s)
{
	s = strreplace("|", "", s);
	return (s == "") ? "Somebody" : s;
}

// What it calls a hero. Most people never set a name: they go by their class.
string Nem_Hero(entity p)
{
	string s = Nem_Clean(p.netname), low = strtolower(s);
	if (substring(low, 0, 1) == "(" && substring(low, 2, 1) == ")")
		low = substring(low, 3, -1);          // the second "player" to join is "(1)player"
	if (low == "player" || low == "unnamed" || low == "somebody" || low == "lq player" || substring(low, 0, 8) == "player (")
		return Class_Name(p.qdc_class);
	return s;
}

float Nem_Has(string who, float part)
{
	float i;
	for (i = 0; i < nem_n; i++)
		if (nem_who[i] == who && (part ? nem_part[i] == part : TRUE))
			return TRUE;
	return FALSE;
}

void Nem_Take(float part, float grade, string who, string item)
{
	float i = 0;
	if (part != NEM_WEAPON)
		for (i = 0; i < nem_n; i++)
			if (nem_part[i] != NEM_WEAPON && Part_Place(nem_part[i]) == Part_Place(part))
				break;          // it only has one heart: this one replaces that one
	if (part == NEM_WEAPON || i == nem_n)
		i = nem_n;
	if (i >= NEM_MAX)
		return;
	if (i == nem_n)
		nem_n++;
	else
		Carcass_Make(self.origin, nem_part[i], nem_grade[i], nem_who[i]);
	nem_part[i] = part;
	nem_grade[i] = grade;
	nem_who[i] = who;
	nem_item[i] = item;
}

string Nem_Rob(entity p)
{
	string who = Nem_Hero(p), what;
	float i, n = Graft_Count(p), pick = floor(random() * n);
	if (n)
	{
		for (i = 0; i < PLACES; i++)
			if (p.gr_k[i] && pick-- == 0)
				break;
		what = Part_Name(p.gr_k[i]);
		Nem_Take(p.gr_k[i], p.gr_g[i], who, "");
		// Starting the level over mustn't bring back what it has
		p.saved_pack = strreplace(strcat(sprintf("G|%g|%g|", p.gr_k[i], p.gr_g[i]), p.gr_who[i], "\n"), "", p.saved_pack);
		p.gr_k[i] = p.gr_g[i] = 0;
		Graft_Pack(p);
		Blood_Spray(p.origin, '0 0 1', 60);
		return strcat("tears off ", who, "'s ", what);
	}
	entity w = Inv_Equipped(p, SLOT_WEAPON);
	if (!w || Nem_Has(who, NEM_WEAPON))
		return "";
	what = w.netname;
	string kept = Item_Save(w);
	Nem_Take(NEM_WEAPON, 1, who, kept);
	p.saved_pack = strreplace(strcat(kept, "\n"), "", p.saved_pack);     // starting the level over won't bring it back
	remove(w);
	// Something plain to be going on with. A second weapon changes hands.
	entity off = Inv_Equipped(p, SLOT_OFF);
	if (off)
		off.it_equip = SLOT_WEAPON;
	else
		Class_Arm(p);
	return strcat("takes ", who, "'s ", what);
}

// From Player_Die
void Nem_Killed(entity p, entity killer)
{
	if (!level_num || killer.classname != "enemy" || killer == boss || killer.health <= 0 || !killer.qdc_mon || level_ending)
		return;
	if (nem_on && !killer.nemesis)
		return;                  // you are spoken for
	entity oself = self;
	self = killer;
	if (!nem_on)
	{
		nem_on = TRUE;
		nem_name = Nem_Clean(killer.nm_mods ? killer.netname : Named_Name(99));
		nem_mon = killer.qdc_mon;
		nem_mods = killer.nm_mods ? killer.nm_mods : pow(2, floor(random() * NM_COUNT));
		if (nem_mods & NM_SOUL) nem_mods = nem_mods - NM_SOUL;      // it comes alone, or nearly
		nem_rank = nem_kills = nem_n = 0;
		// What it was wearing anyway
		float i;
		for (i = 0; i < PLACES; i++)
			if (killer.gr_k[i])
				Nem_Take(killer.gr_k[i], killer.gr_g[i], nem_name, "");
	}
	nem_rank = min(10, nem_rank + 1);
	nem_kills += 1;

	vector h = killer.hurt_how, v = killer.hurt_way;
	nem_scar = SCAR_NONE;
	float most = killer.max_health * 0.04;
	if (v_x > most) { nem_scar = SCAR_SHOT; most = v_x; }
	if (v_y > most) { nem_scar = SCAR_BLADE; most = v_y; }
	most = most * 0.3;           // an element counts for more than how it got there
	if (h_x > most) { nem_scar = SCAR_FIRE; most = h_x; }
	if (h_y > most) { nem_scar = SCAR_COLD; most = h_y; }
	if (h_z > most) { nem_scar = SCAR_POIS; most = h_z; }

	string did = Nem_Rob(p);
	if (killer.nm_rider)
		Mount_Off(killer.nm_rider);
	if (killer.qdc_riding)
		Mount_Off(killer);
	Nem_Dress(killer);
	nem_here = killer;
	Nem_Wounds();
	killer.health = killer.max_health;
	Fx_Clear(killer);
	nem_wait = 1 + (random() < 0.35);
	nem_due = FALSE;
	nem_here = killer;
	nem_leave = time + 6;
	killer.nm_seen = TRUE;          // what it did is announced below
	Nem_Save();
	Inv_Changed(p);
	sound(killer, CHAN_AUTO, "qdc/nemesis.ogg", 1, ATTN_NONE);
	if (killer.snd_sight != "")
		sound(killer, CHAN_VOICE, killer.snd_sight, 1, ATTN_NORM);
	nem_did = strcat(nem_name, "\n", (did == "") ? "will remember this" : did, "\n\n");
	Say_At(killer, nem_name, Nem_Gloat(), 5);
	self = oself;
}

// ---------------------------------------------------------------------------
// It goes, and it comes back
// ---------------------------------------------------------------------------
void Nem_Go(entity e)
{
	float group = e.qdc_group;
	Nem_Wounds();
	te_teleport(e.origin);
	sound(e, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NORM);
	particle(e.origin, '0 0 2', 73, 100);
	e.classname = "gone";
	e.health = 0;
	nem_here = world;
	remove(e);
	if (group)
		Group_Check(group);
}

// How much more health than an ordinary one of its kind
float Nem_Health(float base)
{
	return ((base > 500) ? 1.8 : ((base > 220) ? 2.8 : 4.4)) * (1 + 0.22 * min(8, nem_rank - 1, (level_deep + run_num * 4) * 1.5 - 1));
}

entity Nem_Create(vector org)
{
	entity e = Mon_Create(nem_mon, org, 0, TRUE);
	float i;
	e.health = e.health * Nem_Health(mon_basehealth);
	e.max_health = e.health;
	e.health = ceil(e.health * (1 - nem_hurt));
	nem_hurt = 0;
	Nem_Dress(e);
	e.scale = (Mon_Big(nem_mon) ? 1.22 : 1.4) + min(0.2, nem_rank * 0.03);
	e.m_flinch = 0.05;
	e.m_heavybody = min(e.m_heavybody ? e.m_heavybody : 1, 0.25);
	e.m_cool = e.m_cool * 0.7;
	e.m_speed = e.m_speed * ((e.nm_mods & NM_SWIFT) ? 1.4 : 1.15);
	if (Has_Part(e, PT_HOUND)) e.m_speed = e.m_speed * 1.25;
	e.nm_seen = TRUE;               // it brings its own words
	e.nm_next = time + 6;
	e.nm_blink = time + 5;
	e.nm_gun = time + 3;
	e.nm_pod = time + 5;
	e.nm_arm = time + 4;
	nem_here = e;
	nem_leave = 0;
	nem_half = FALSE;
	nem_lost = time;
	i = min(3, nem_rank);
	if (level_num > 1 || run_num)
		Named_Call(e, i, TRUE);
	return e;
}

float Nem_Comes(entity p)
{
	// A spot as wide as it is
	entity d = spawn();
	d.qdc_mon = nem_mon;
	Mon_Size(d);
	vector o = Mon_FreeSpot(p.origin, 250, d);
	if (o == '0 0 0')
		o = Mon_FreeSpot(p.origin, 150, d);
	remove(d);
	if (o == '0 0 0')
		return FALSE;
	entity e = Nem_Create(o);
	Mon_Alert(e, p, FALSE);
	Skill_Ring(o, 200, 73, 24);
	sound(e, CHAN_BODY, "ambience/thunder1.wav", 1, ATTN_NONE);
	Say_At(e, nem_name, Nem_Greeting(), 6);
	return TRUE;
}

float bitsum(float m)
{
	float n = 0;
	for (; m >= 1; m = floor(m / 2))
		n += m % 2;
	return n;
}

// From StartFrame
void Nem_Frame()
{
	if (!nem_on || !level_num || time < nem_look)
		return;
	nem_look = time + 0.2;
	entity e = nem_here, p, who = world;
	if (e)
	{
		if (e.classname != "enemy" || !e.nemesis || e.health <= 0)
		{
			nem_here = world;
			return;
		}
		if (nem_leave && time > nem_leave)
		{
			// It has what it wanted. If somebody is still fighting it, that comes first.
			if (time < e.pain_finished + 2.5 && time < nem_leave + 25)
				return;
			nem_told = time + 1.5;
			Say_At(e, nem_name, "I will find you.", 3);
			nem_leave = 0;
			return;
		}
		if (nem_told && time > nem_told)
		{
			nem_told = 0;
			Nem_Go(e);
			return;
		}
		// It doesn't lose you.
		p = e.enemy;
		if (p.health > 0 && vlen(p.origin - e.origin) < 700)
		{
			traceline(e.origin + '0 0 20', p.origin + '0 0 10', MOVE_NOMONSTERS, e);
			if (trace_fraction == 1)
				nem_lost = time;
		}
		if (time > nem_lost + (Has_Part(e, PT_STITCHED) ? 5 : 9) && p.classname == "player" && p.health > 0 && !nem_leave && !nem_told)
		{
			nem_lost = time;
			vector o = Mon_FreeSpot(p.origin, 260, e);
			if (o == '0 0 0')
				return;
			te_teleport(e.origin);
			setorigin(e, o);
			e.velocity = '0 0 0';
			te_teleport(o);
		}
		return;
	}
	if (!nem_due || level_ending || boss || time < nem_when)
		return;
	if (bitsum(sight_1) + bitsum(sight_2) + bitsum(sight_3) < 4)
		return;                  // let them get going first
	float n = 0;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && p.qdc_class && p.last_hurt < time - 1)
		{
			n++;
			if (random() * n < 1)
				who = p;
		}
	if (!who)
		return;
	if (!nem_warned)
	{
		nem_warned = TRUE;
		nem_when = time + 5;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			stuffcmd(p, "play qdc/nemesis.ogg\n");
		Team_Print(strcat("Something down here knows you\n\n", nem_name));
		return;
	}
	if (Nem_Comes(who))
		nem_due = FALSE;
	else
		nem_when = time + 2;     // no room here: try again further on
}

// With every thought it has (from Mon_Think): what it took from you, used on you.
void Nem_Think()
{
	entity p = self.enemy;
	if (!p || p.health <= 0 || time < self.stun_until)
		return;
	if (!nem_half && self.health < self.max_health * 0.5)
	{
		nem_half = TRUE;
		Say_At(self, nem_name, Nem_Half(), 4);
	}
	if (vlen(p.origin - self.origin) > 620 || !Mon_Sees(p))
		return;
	entity m;
	float i;
	if (Has_Part(self, PT_GUN) && time > self.nm_gun)
	{
		self.nm_gun = time + 2.6;
		sound(self, CHAN_BODY, "qdc/crossbow.ogg", 1, ATTN_NORM);
		for (i = -1; i <= 1; i++)
		{
			m = Mon_Shoot('16 14 14', p.origin, 400, "progs/qdc_slug.mdl", 7, i * 8);
			Missile_Iron(m);
			m.effects = i ? 0 : EF_DIMLIGHT;
		}
	}
	if (Has_Part(self, PT_LEGS) && time > self.nm_pod)
	{
		self.nm_pod = time + 6.5;
		Power_Cast(self, PW_POD, p.origin, Mon_Dmg(9));
	}
	if (time > self.nm_arm)
	{
		self.nm_arm = time + 5.5;
		if (Has_Part(self, PT_SHAMBLER))
			Power_Cast(self, PW_THUNDER, p.origin, Mon_Dmg(10));
		else if (Has_Part(self, PT_SAW))
			Power_Saw(self, FlatDir(self.origin, p.origin), Mon_Dmg(13), 310, 420);
	}
}

// ---------------------------------------------------------------------------
// Fighting it (from T_Damage)
// ---------------------------------------------------------------------------

// Remember how heroes hurt a monster, in case it is the one that gets them.
void Nem_Remember(entity m, entity p, float damage, float fire, float cold, float pois)
{
	m.hurt_how += [fire, cold, pois * 4];
	if (vlen(p.origin - m.origin) > 150)
		m.hurt_way_x += damage;
	else
		m.hurt_way_y += damage;
}

float Nem_Takes(entity e, entity p, float damage, float fire, float cold, float heavy)
{
	if (Has_Part(e, PT_CLUSTER) && random() < 0.18)
	{
		particle(e.origin + '0 0 20', '0 0 1', 145, 16);
		return -1;
	}
	if (nem_scar == SCAR_FIRE) damage -= fire * 0.6;
	if (nem_scar == SCAR_COLD) damage -= cold * 0.6;
	if (nem_scar == SCAR_BLADE && vlen(p.origin - e.origin) < 150) damage = damage * 0.8;
	if (Has_Part(e, PT_SPINES) && p.classname == "player" && time > e.gr_spine && vlen(p.origin - e.origin) < 110)
	{
		e.gr_spine = time + 0.8;
		p.health = max(1, p.health - 5 * Threat_Damage(Threat()));
		Blood_Spray(p.origin, FlatDir(e.origin, p.origin), 14);
	}
	return max(1, damage);
}

float Nem_Deals(entity e, float damage)
{
	if (e.worn_base) damage = damage * 1.2;
	if (Has_Part(e, PT_HUNTER) && random() < 0.3) damage = damage * 1.6;
	if (level_num == 1 && !run_num) damage = damage * 0.7;      // they have nothing yet
	return damage;
}

// A second heart works for whoever has it. TRUE if it isn't dead after all.
float Nem_Rises(entity e)
{
	if (!Has_Part(e, PT_HEART) || e.nm_rose)
		return FALSE;
	e.nm_rose = TRUE;
	e.health = e.max_health * 0.35;
	e.takedamage = DAMAGE_AIM;
	e.protect_until = time + 1.2;
	sound(e, CHAN_AUTO, "qdc/heartbeat.ogg", 1, ATTN_NORM);
	sound(e, CHAN_VOICE, e.snd_sight, 1, ATTN_NORM);
	Skill_Ring(e.origin, 200, 73, 24);
	Say_At(e, nem_name, "Two hearts. You should know.", 3.5);
	return TRUE;
}

// ---------------------------------------------------------------------------
// You take it back
// ---------------------------------------------------------------------------
void Nem_GiveWeapon(float i, vector org)
{
	entity w = Item_Load(world, nem_item[i]);
	if (!w)
		return;
	float better = nem_kills;
	w.it_equip = 0;
	w.it_ipow = w.it_rmul = 0;       // sharper than any roll
	w.it_dmg = ceil(w.it_dmg * (1.15 + 0.08 * min(6, better)));
	w.af_dmg += 4 + 2 * min(6, better);
	w.af_leech += 1;
	if (w.it_rarity < RARITY_ACCURSED)
		w.it_rarity += 1;
	w.it_sock = min(3, w.it_sock + 1);
	if (!w.af_fire && !w.af_cold && !w.af_pois)
	{
		// What it had in its blood stays on the blade.
		if (nem_mods & NM_FIRE) w.af_fire = rint(4 * item_power);
		else if (nem_mods & NM_COLD) w.af_cold = rint(4 * item_power);
		else if (nem_mods & NM_POIS) w.af_pois = rint(4 * item_power);
	}
	if (substring(w.netname, 0, 9) != "Avenged: ")
		w.netname = strcat("Avenged: ", w.netname);
	Item_Describe(w);
	Loot_Drop(w, org);
}

// From Mon_Die
void Nem_Dies(entity e, entity killer)
{
	float i, a;
	vector o = Carcass_Spot(e, killer);
	for (i = 0; i < nem_n; i++)
	{
		a = i * 1.3;
		vector at = i ? o + [cos(a) * 44, sin(a) * 44, 0] : o;
		tracebox(at + '0 0 8', '-16 -16 0', '16 16 16', at + '0 0 8', MOVE_NOMONSTERS, e);
		if (trace_startsolid)
			at = o;
		if (nem_part[i] == NEM_WEAPON)
			Nem_GiveWeapon(i, at);
		else
			Carcass_Make(at, nem_part[i], nem_grade[i] + 1 + min(4, nem_kills), nem_who[i]);
	}
	Team_Print(strcat(nem_name, " is dead\n\n", nem_n ? "What it took is yours again, and better" : "It won't be back"));
	sound(e, CHAN_AUTO, "misc/secret.wav", 1, ATTN_NONE);
	nem_on = nem_n = nem_hurt = nem_due = nem_leave = nem_told = 0;
	nem_here = world;
	e.nemesis = FALSE;
	Nem_Save();
}
