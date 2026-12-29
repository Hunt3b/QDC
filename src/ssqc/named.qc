// named.qc
// Named monsters: tougher, stranger, and never alone. Each has two or three
// powers and a pack of weaker followers, and drops far better loot.
//
// generate.qc puts some of the ones below in every level (qdc_named = 1 to 15).
// On top of those, one or two ordinary monsters per level are picked
// at random and given a made-up name and powers, so no two runs are the same.

string Nem_Title();
entity Mon_Create(float t, vector org, float elite, float arrive);

string Named_Name(float n)
{
	switch (n)
	{
	case 1: return "Sergeant Maw";
	case 2: return "Old Rattler";
	case 3: return "Brother Ash";
	case 4: return "Sister Hollow";
	case 5: return "The Drowned King";
	case 6: return "Vexeth the Many";
	case 7: return "The Weeping Widow";
	case 8: return "Lord Cinder";
	case 9: return "Gash, Eater of Names";
	case 10: return "The Thrice-Crowned";
	case 11: return "Choirmaster Ulm";
	case 12: return "Pale Thirst";
	case 13: return "Tam Underhill, the King's Bell";
	case 14: return "The Prior";
	case 15: return "Happy Nol";
	case 16: return "Corporal Nobody";
	case 17: return "The Passager";
	case 18: return "The Haggard";
	case 19: return "Old Breath-in-the-Dark";
	case 20: return "Quartermaster Ames, Still at His Post";
	case 21: return "Mother of Nine";
	case 22: return "Sir Aldous the Unasked";
	case 23: return "The Gaoler";
	case 24: return "Canon Ember";
	case 25: return "The Fifth Egg";
	case 26: return "Overseer Brannoch";
	case 27: return "Short Fuse Orla";
	case 28: return "The Boiler";
	case 29: return "Able Seaman Pell";
	case 30: return "Mother Brack";
	case 31: return "Grumbling Hob, Who Was Here First";
	}
	tokenize("Gor Mal Vex Skar Ur Thul Rot Zeth Naz Hark Mor Ghul");
	string a = argv(floor(random() * 12));
	tokenize("fang maw gut rend skull wail bane spite tooth hex");
	a = strcat(a, argv(floor(random() * 10)));
	tokenize("Sleepless Flayed Hungry Unburied Blind Laughing Weeping Nameless Hollow Patient");
	return strcat(a, " the ", argv(floor(random() * 10)));
}

float Named_Kind(float n)
{
	switch (n)
	{
	case 1: return MON_GRUNT;
	case 2: return MON_DOG;
	case 3: return MON_KNIGHT;
	case 4: return MON_ZOMBIE;
	case 5: return MON_OGRE;
	case 6: return MON_SPAWN;
	case 7: return MON_VORE;
	case 8: return MON_HELLKNIGHT;
	case 9: return MON_FIEND;
	case 10: return MON_SHAMBLER;
	case 11: return MON_OGRE;
	case 12: return MON_SCRAG;
	case 13: return MON_HELLKNIGHT;
	case 14: return MON_HANGER;
	case 15: return MON_WOSE;
	case 16: return MON_MARINE;
	case 17:
	case 18: return MON_HOOD;
	case 19: return MON_YETI;
	case 20: return MON_RIMED;
	case 21: return MON_BLOODMANE;
	case 22: return MON_MACER;
	case 23: return MON_BULWARK;
	case 24: return MON_CENSER;
	case 25: return MON_WYRMLING;
	case 26: return MON_DELVER;
	case 27: return MON_POWDER;
	case 28: return MON_IRONCLAD;
	case 29: return MON_CURED;
	case 30: return MON_FLENSER;
	case 31: return MON_WETHER;
	}
	return 0;
}

float Named_Powers(float n)
{
	switch (n)
	{
	case 1: return NM_SWIFT | NM_STORM;
	case 2: return NM_VAMP | NM_SUMMON;
	case 3: return NM_FIRE | NM_SOUL;
	case 4: return NM_POIS | NM_BLINK;
	case 5: return NM_COLD | NM_SUMMON;
	case 6: return NM_SPLIT | NM_POIS;
	case 7: return NM_BLINK | NM_COLD;
	case 8: return NM_FIRE | NM_STORM;
	case 9: return NM_VAMP | NM_BLINK;
	case 10: return NM_STORM | NM_SOUL;
	case 11: return NM_SUMMON | NM_POIS;
	case 12: return NM_VAMP | NM_COLD | NM_SWIFT;
	case 13: return NM_SOUL | NM_STORM;
	case 14: return NM_COLD | NM_BLINK;
	case 15: return NM_FIRE | NM_SWIFT;
	case 16: return NM_BLINK | NM_SUMMON;
	case 17: return NM_SWIFT | NM_VAMP;
	case 18: return NM_STORM | NM_SUMMON | NM_COLD;
	case 19: return NM_COLD | NM_BLINK;
	case 20: return NM_COLD | NM_SUMMON;
	case 21: return NM_SUMMON | NM_VAMP;
	case 22: return NM_FIRE | NM_SWIFT;
	case 23: return NM_SOUL | NM_VAMP;
	case 24: return NM_FIRE | NM_SPLIT;
	case 25: return NM_FIRE | NM_BLINK;
	case 26: return NM_SWIFT | NM_SUMMON;
	case 27: return NM_FIRE | NM_BLINK;
	case 28: return NM_FIRE | NM_STORM;
	case 29: return NM_COLD | NM_VAMP;
	case 30: return NM_POIS | NM_SUMMON;
	case 31: return NM_STORM | NM_SUMMON;
	}
	// Two at random
	float a = pow(2, floor(random() * NM_COUNT)), b = pow(2, floor(random() * NM_COUNT));
	return a | b;
}

// Which followers come along
float Named_Follower(float kind)
{
	switch (kind)
	{
	case MON_GRUNT:
	case MON_ENFORCER: return MON_GRUNT;
	case MON_DOG: return MON_DOG;
	case MON_ZOMBIE: return MON_ZOMBIE;
	case MON_SPAWN: return MON_SPAWN;
	case MON_SCRAG:
	case MON_VORE: return MON_SCRAG;
	case MON_LAMB:
	case MON_WOSE: return MON_LAMB;
	case MON_HANGER: return MON_HANGER;
	case MON_CARVER: return MON_HANGER;
	case MON_HOOD: return MON_HOOD;
	case MON_WHELP:
	case MON_YETI:
	case MON_BLOODMANE: return MON_WHELP;
	case MON_RIMED: return MON_RIMED;
	case MON_MACER:
	case MON_BULWARK:
	case MON_CENSER: return MON_MACER;
	case MON_WYRMLING: return MON_WYRMLING;
	case MON_POWDER:
	case MON_IRONCLAD:
	case MON_DELVER: return MON_DELVER;
	case MON_FLENSER:
	case MON_CURED: return MON_CURED;
	case MON_WETHER: return MON_DELVER;
	case MON_MARINE: return MON_MARINE;
	case MON_LURE:
	case MON_HAND:
	case MON_PLUMB: return MON_HAND;
	}
	return MON_KNIGHT;
}

string Named_PowerName(float b)
{
	switch (b)
	{
	case NM_FIRE: return "Burning";
	case NM_COLD: return "Freezing";
	case NM_POIS: return "Plagued";
	case NM_SWIFT: return "Swift";
	case NM_SPLIT: return "Splits";
	case NM_SUMMON: return "Summoner";
	case NM_BLINK: return "Flickering";
	case NM_STORM: return "Retaliates";
	case NM_SOUL: return "Soulbound";
	}
	return "Vampiric";
}

// ---------------------------------------------------------------------------

// Somewhere near org that a monster fits, with solid floor. '0 0 0' if none.
vector Mon_FreeSpot(vector org, float r, entity size)
{
	float i;
	for (i = 0; i < 14; i++)
	{
		float a = random() * 6.28, d = r * (0.7 + random() * 0.6);
		vector o = org + [cos(a) * d, sin(a) * d, 12];
		tracebox(o, size.mins, size.maxs, o, FALSE, size);
		if (trace_startsolid || trace_allsolid)
			continue;
		traceline(org + '0 0 12', o, MOVE_NOMONSTERS, size);
		if (trace_fraction < 1)
			continue;
		traceline(o, o - '0 0 90', MOVE_NOMONSTERS, size);
		if (trace_fraction == 1 || Contents_At(trace_endpos + '0 0 3') != CONTENT_EMPTY)
			continue;
		return o;
	}
	return '0 0 0';
}

// Turn a monster into a weak one of its kind.
void Mon_Lesser(entity e)
{
	e.qdc_lesser = TRUE;
	e.health = ceil(e.health * 0.42);
	e.max_health = e.health;
	e.scale = 0.88;
	e.m_flinch = 1;
	e.m_cool = e.m_cool * 1.4;
	e.m_revives = 0;
}

void Named_Call(entity lead, float n, float arrive)
{
	float i;
	for (i = 0; i < n; i++)
	{
		vector o = Mon_FreeSpot(lead.origin, 100, lead);
		if (o == '0 0 0')
			continue;
		entity e = Mon_Create(Named_Follower(lead.qdc_mon), o, 0, arrive);
		Mon_Lesser(e);
		e.nm_boss = lead;
		e.qdc_group = lead.qdc_group;
		// They wear their leader's colours.
		e.qdc_tint = lead.qdc_tint * 0.85;
		e.colormod = e.qdc_tint;
	}
}

float Named_Followers(entity lead)
{
	entity e;
	float n = 0;
	for (e = findentity(world, nm_boss, lead); e; e = findentity(e, nm_boss, lead))
		if (e.classname == "enemy" && e.health > 0)
			n++;
	return n;
}

// Turn a freshly made monster into a named one.
void Named_Make(entity e, float n)
{
	float m = Named_Powers(n), i, first = TRUE;
	e.qdc_elite = 2;
	e.nm_mods = m;
	e.netname = Named_Name(n);
	e.nm_title = "";
	for (i = 0; i < NM_COUNT; i++)
	{
		float b = pow(2, i);
		if (!(m & b))
			continue;
		e.nm_title = strcat(e.nm_title, first ? "" : ", ", Named_PowerName(b));
		first = FALSE;
	}
	// The biggest monsters are tough enough already.
	float base = e.health;
	e.health = base * ((base > 500) ? 2 : ((base > 220) ? 3 : 4.6));
	e.max_health = e.health;
	e.scale = Mon_Big(e.qdc_mon) ? 1.25 : 1.45;
	e.m_flinch = 0.08;
	e.m_heavybody = min(e.m_heavybody ? e.m_heavybody : 1, 0.3);
	e.m_cool = e.m_cool * 0.75;
	e.effects = EF_DIMLIGHT;
	e.qdc_tint = '1.7 1.1 1.5';
	if (m & NM_VAMP) e.qdc_tint = '2 0.45 0.55';
	if (m & NM_POIS) e.qdc_tint = '0.6 1.7 0.5';
	if (m & NM_FIRE) { e.qdc_tint = '2.2 1 0.4'; e.effects = EF_DIMLIGHT | EF_RED; }
	if (m & NM_COLD) { e.qdc_tint = '0.6 1 2.1'; e.effects = EF_DIMLIGHT | EF_BLUE; }
	if (m & NM_SWIFT) { e.m_speed = e.m_speed * 1.45; e.m_cool = e.m_cool * 0.7; }
	e.colormod = e.qdc_tint;
	e.nm_next = time + 5;
	e.nm_blink = time + 4;
	Graft_Named(e);
	Named_Call(e, (e.qdc_mon == MON_SHAMBLER) ? 4 : 5 + floor(random() * 2), FALSE);
}

// Soulbound: followers soak up most of the damage while any are left.
float Named_Guarded(entity e)
{
	return (e.nm_mods & NM_SOUL) && Named_Followers(e) > 0;
}

// Runs with every thought of a named monster that is awake.
void Named_Frame()
{
	float m = self.nm_mods, i;
	if (!self.enemy || self.enemy.health <= 0)
		return;
	if (!self.nm_seen)
	{
		self.nm_seen = TRUE;
		Team_Print(strcat(self.netname, "\n\n", self.nm_title));
		sound(self, CHAN_AUTO, "ambience/thunder1.wav", 1, ATTN_NONE);
	}
	if (time > self.nm_patch)
	{
		self.nm_patch = time + 0.7;
		if (m & NM_FIRE) Patch_Leave(self, self.origin, 7, 0, 3);
		if (m & NM_POIS) Patch_Leave(self, self.origin, 0, 7, 4);
		if (m & NM_COLD)
		{
			// The air around it slows you.
			entity p;
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && vlen(p.origin - self.origin) < 170)
					Fx_Apply(p, self, 0, 1, 0, FALSE);
			for (i = 0; i < 6; i++)
				particle(self.origin + [cos(time + i) * 130, sin(time + i) * 130, -16], '0 0 1', 44, 4);
		}
		if (Named_Guarded(self))
		{
			// Threads of light show who is protecting it.
			entity f;
			for (f = findentity(world, nm_boss, self); f; f = findentity(f, nm_boss, self))
				if (f.classname == "enemy" && f.health > 0)
					for (i = 1; i < 6; i++)
						particle(f.origin + (self.origin - f.origin) * (i / 6), '0 0 0.5', 145, 2);
		}
	}
	if ((m & NM_SUMMON) && time > self.nm_next)
	{
		self.nm_next = time + 9;
		if (Named_Followers(self) < 6)
		{
			sound(self, CHAN_VOICE, self.snd_sight, 1, ATTN_NORM);
			Named_Call(self, 2, TRUE);
		}
	}
	if ((m & NM_BLINK) && time > self.nm_blink && self.m_state == MS_RUN)
	{
		self.nm_blink = time + 4.5 + random() * 2;
		vector o = Mon_FreeSpot(self.enemy.origin, self.m_melee ? 90 : 220, self);
		if (o != '0 0 0')
		{
			te_teleport(self.origin);
			setorigin(self, o + '0 0 6');
			self.velocity = '0 0 0';
			te_teleport(self.origin);
		}
	}
}

// Retaliates: a ring of fire when struck.
void Named_Hurt()
{
	if (!(self.nm_mods & NM_STORM) || time < self.nm_next)
		return;
	self.nm_next = time + 2.6;
	float i;
	sound(self, CHAN_WEAPON, "hknight/attack1.wav", 1, ATTN_NORM);
	for (i = 0; i < 10; i++)
	{
		float a = i * 0.628 + random() * 0.2;
		entity m = Missile_Fire(self, self.origin + '0 0 6', [cos(a) * 260, sin(a) * 260, 0], "progs/k_spike.mdl", 9);
		m.effects = EF_DIMLIGHT;
		m.count = 234;
	}
}

void Named_Die()
{
	float m = self.nm_mods, i;
	sound(self, CHAN_AUTO, "ambience/thunder1.wav", 1, ATTN_NONE);
	if (!self.nemesis)          // (nemesis.qc has more to say about that)
		Team_Print(strcat(self.netname, " is slain\n\nCut something off it: hold $carve$"));
	if (m & NM_FIRE)
		Boom_Later(self.origin, self, 40, 150, 1.1, TRUE);
	if (m & NM_POIS)
		for (i = 0; i < 6; i++)
			Patch_Leave(self, self.origin + [cos(i * 1.05) * 60, sin(i * 1.05) * 60, 0], 0, 8, 6);
	if (m & NM_SPLIT)
		for (i = 0; i < 4; i++)
		{
			vector o = Mon_FreeSpot(self.origin, 50, self);
			if (o == '0 0 0')
				continue;
			entity e = Mon_Create(self.qdc_mon, o, 0, TRUE);
			Mon_Lesser(e);
			e.qdc_group = self.qdc_group;
			e.qdc_tint = self.qdc_tint;
			e.colormod = e.qdc_tint;
		}
	// The rest lose heart.
	entity f;
	for (f = findentity(world, nm_boss, self); f; f = findentity(f, nm_boss, self))
		if (f.classname == "enemy" && f.health > 0)
			f.health = max(1, f.health * 0.5);
}

// ---------------------------------------------------------------------------
// The name and health bar at the top of the screen: whatever is under your
// cursor, else the nearest named monster that is after someone.
// ---------------------------------------------------------------------------
string Folk_Name(float k);          // town.qc
void Player_UpdateTarget()
{
	if (time < self.tgt_time)
		return;
	self.tgt_time = time + 0.1;
	entity t = self.cursor_trace_ent, e;
	if (!t || t.classname != "enemy" || t.health <= 0)
		t = self.qdc_hover ? edict_num(self.qdc_hover) : world;
	if (t && ((t.classname != "enemy" && t.classname != "chest" && t.classname != "brawler") || t.health <= 0 || !t.clickable) && t.classname != "townsfolk" && t.classname != "housedoor")
		t = world;
	if (!t)
	{
		float bd = 700;
		for (e = findfloat(world, qdc_elite, 2); e; e = findfloat(e, qdc_elite, 2))
			if (e.classname == "enemy" && e.health > 0 && e.enemy && vlen(e.origin - self.origin) < bd)
			{
				t = e;
				bd = vlen(e.origin - self.origin);
			}
	}
	if (t == boss)
		t = world;          // the boss has a bar of its own
	self.qdc_tgthp = t ? ((t.classname == "townsfolk" || t.classname == "housedoor") ? 1 : bound(0.001, t.health / t.max_health, 1)) : 0;
	if (t == self.tgt_last)
		return;
	self.tgt_last = t;
	if (!t || clienttype(self) != CLIENTTYPE_REAL)
		return;
	self.qdc_tgtrank = min(2, t.qdc_elite);
	string n = t.netname, s = t.nm_title;
	if (t.qdc_elite == 1) n = strcat("Elite ", n);
	if (t.qdc_lesser) n = strcat("Lesser ", n);
	if (t.nm_boss) s = strcat("Follower of ", t.nm_boss.netname);
	if (t.classname == "townsfolk")
	{
		n = Folk_Name(t.qdc_kind);
		s = "Click to talk";
	}
	if (t.classname == "housedoor")
		s = t.qdc_lock ? "Click to knock" : t.hd_open ? "Click to shut it" : "Click to open it";
	Evt_Begin(EVT_TARGET);
	WriteString(MSG_MULTICAST, n);
	WriteString(MSG_MULTICAST, s);
	Evt_End(self);
}
