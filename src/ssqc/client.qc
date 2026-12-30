// client.qc
// Connecting, spawning and respawning players.

// Come back at the lit checkpoint, or at the level's start.
// The team arrives together. Up to round 55 there were four places at every way
// in, and whoever found them taken (by a friend who had taken a step, by a monster) was sent
// to where the map begins, which can be the other end of the country. Now they stand beside.
float start_from;            // which of them: came_from, or -1 = where the map begins
float Start_Is(entity e)
{
	return (start_from < 0) ? e.classname == "info_player_start" : (e.classname == "arrive" && e.qdc_to == start_from);
}

entity Start_Next(entity e)
{
	string c = (start_from < 0) ? "info_player_start" : "arrive";
	for (e = find(e, classname, c); e; e = find(e, classname, c))
		if (Start_Is(e))
			return e;
	return world;
}

// Room for one more at o, or a little above it where the ground isn't level. '0 0 0' = no
vector Start_Room(vector o)
{
	float z;
	for (z = 0; z <= 32; z += 8)
		if (Skill_CanStand(world, o + [0, 0, z]))
			return o + [0, 0, z];
	return '0 0 0';
}

// The nearest place to o with room for one more. '0 0 0' = there is none
vector Start_Beside(vector o)
{
	float r, a;
	vector at;
	for (r = 0; r <= 280; r += 20)
		for (a = 0; a < (r ? 6.28 : 0.1); a += 0.3927)
		{
			at = o + [cos(a) * r, sin(a) * r, 0];
			traceline(o + '0 0 20', at + '0 0 20', MOVE_NOMONSTERS, world);
			if (trace_fraction < 1)
				continue;
			at = Start_Room(at);
			if (at != '0 0 0')
				return at;
		}
	return '0 0 0';
}

vector Pick_PlayerStart()
{
	entity spot;
	float i;
	vector o;
	if (checkpoint)
	{
		for (i = 0; i < 8; i++)
		{
			float a = i * 0.785 + 3.93;
			o = checkpoint.origin + [cos(a) * 60, sin(a) * 60, 4];
			tracebox(o, VEC_HULL_MIN, VEC_HULL_MAX, o, FALSE, world);
			if (!trace_startsolid && !Spot_Occupied(o))
				return o;
		}
		o = Start_Beside(checkpoint.origin + '0 0 4');
		if (o != '0 0 0')
			return o;
	}
	start_from = came_from;
	if (came_from < 0 || !Start_Next(world))
		start_from = -1;
	if (!Start_Next(world))
		error("The map has no info_player_start");
	// Room to spare, then just room, then next to it
	for (spot = Start_Next(world); spot; spot = Start_Next(spot))
		if (!Spot_Occupied(spot.origin))
			return spot.origin + '0 0 1';
	for (spot = Start_Next(world); spot; spot = Start_Next(spot))
	{
		o = Start_Room(spot.origin + '0 0 1');
		if (o != '0 0 0')
			return o;
	}
	for (spot = Start_Next(world); spot; spot = Start_Next(spot))
	{
		o = Start_Beside(spot.origin + '0 0 1');
		if (o != '0 0 0')
			return o;
	}
	return Start_Next(world).origin + '0 0 1';
}

void Player_Respawn()
{
	if (level_ending)
	{
		self.respawn_time = time + 1;      // wait for the level change
		if (self.deadflag) return;
	}
	vector where = Pick_PlayerStart();

	self.classname = "player";
	self.takedamage = DAMAGE_AIM;
	self.solid = SOLID_SLIDEBOX;
	self.movetype = MOVETYPE_WALK;
	self.flags = FL_CLIENT | (self.flags & FL_GODMODE);
	self.deadflag = DEAD_NO;
	self.th_pain = Player_Pain;
	self.th_die = Player_Die;
	self.attack_finished = 0;
	self.swing_hit_time = 0;
	self.combo = 0;
	self.qdc_combo = 0;
	self.hitstop_until = 0;
	self.view_ofs = '0 0 22';
	self.velocity = '0 0 0';

	Fx_Clear(self);
	Class_ApplyLook(self);
	if (self.raise_at != '0 0 0' && Skill_CanStand(self, self.raise_at))
		where = self.raise_at;           // Last Light
	self.raise_at = '0 0 0';
	self.down_until = 0;
	setorigin(self, where);
	self.safe_org = where;
	self.angles = '0 90 0';
	self.fixangle = TRUE;
	self.in_dungeon = (place_num != PLACE_TOWN);
	self.qdc_invillage = (place_num == PLACE_TOWN);
	self.qdc_classstat = self.qdc_class;
	self.xp_level = max(1, self.xp_level);
	Growth_Stats(self);
	Hero_View(self);
	self.spin_until = self.blade_until = self.dash_until = self.cry_until = 0;
	self.oath_until = self.haste_until = self.shroud_until = self.ambush = 0;
	Player_RecalcStats(self);
	self.health = self.max_health;
	self.qdc_potions = max(1, self.qdc_potions);
	// a moment to find your feet (longer at the slipgate in the fields: there is a crowd round it)
	self.protect_until = time + ((place_num == PLACE_TOWN && came_from == PLACE_SLIP) ? 9 : 3);
	Graft_Hands(self);
	Player_RecalcStats(self);
	Inv_Send(self);

	// Teleport-in flash
	particle(self.origin, '0 0 2', 15, 60);
}

void PutClientInServer()
{
	if (place_num == PLACE_TITLE)
	{
		Title_Player();
		return;
	}
	Player_Respawn();
}

void ClientConnect()
{
	if (place_num == PLACE_TITLE)
		return;
	Leave_Forget(self);
	Hero_Blank(self);
	Hero_FromParms();
	bprint(self.netname, " joined\n");
}

void ClientDisconnect()
{
	if (place_num == PLACE_TITLE)
	{
		Title_Gone();
		return;
	}
	Leave_Gone(self);
	// They have their hero as they were at the last save, and what is newer waits here.
	Save_Write();
	entity e;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.owner == self)
			remove(e);
	Stash_Clear(self);
	Aside_Clear(self);
	bprint(self.netname, " fled\n");
}

// Typing "kill" in the console restarts you (and costs a life).
void ClientKill()
{
	if (place_num == PLACE_TITLE)
		return;
	if (self.deadflag)
		return;
	self.health = 0;
	self.takedamage = DAMAGE_NO;
	Player_Die(self, 0, FALSE);
}

// Testing: plays three whole runs on paper. Rolls the loot each place gives, wears
// whatever is better, sets the gems, and prints how long monsters take to
// kill. A line a place, easy to average over many tries (impulse 31 to 34).
#define REPORT_FINDS 14       // about what a hero alone finds in one place
float Balance_Worth(entity p)
{
	Player_RecalcStats(p);
	return Player_Dps(p) * pow(p.max_health * (1 + p.st_armor * 0.03) * (1 + p.st_leech * 0.02), 0.6);
}

// Which gem would do the most in this item?
void Balance_Gem(entity p, entity it, float q)
{
	float g, best = 0, pick = 0, was = Item_GemCount(it);
	for (g = 0; g < 6; g++)
	{
		if (was == 0) it.it_g1 = g * 10 + 10 + q;
		else if (was == 1) it.it_g2 = g * 10 + 10 + q;
		else it.it_g3 = g * 10 + 10 + q;
		float w = Balance_Worth(p);
		if (w > best)
		{
			best = w;
			pick = g * 10 + 10 + q;
		}
	}
	if (was == 0) it.it_g1 = pick;
	else if (was == 1) it.it_g2 = pick;
	else it.it_g3 = pick;
}

void Balance_Report(entity p)
{
	float r, l, i, k, olr = run_num, oll = level_num, olp = item_power, opl = place_num, olv = p.xp_level;
	float score, best, finds, plain, ngems;
	entity it, old, old2, e;
	string pack = Pack_Save(p), what;
	for (i = 0; i < 14; i++)
	{
		// The first run takes in the woods and a cave on the way.
		r = (i < 6) ? 0 : ((i < 10) ? 1 : 2);
		l = (i < 6) ? stof(substring("120034", i, 1)) : (i - 6) % 4 + 1;
		place_num = l ? l : ((i == 2) ? PLACE_WOODS : PLACE_BARROW);
		what = l ? strcat("e", ftos(l)) : ((i == 2) ? "wd" : "cv");
		run_num = r;
		level_num = l;
		float t = Threat();
		item_power = Threat_Loot(t);
		finds = plain = 0;
		for (k = 0; k < REPORT_FINDS; k++)
		{
			score = random();
			it = (score < 0.004 && Rare_May()) ? Leg_Random() : Item_Create(Item_RandomBase(), (score < 0.03 + t * 0.012) ? RARITY_ACCURSED : ((score < 0.5) ? RARITY_ENCHANTED : RARITY_COMMON));
			float forc = Item_ForClass(it.it_base);
			if (it.it_kind == SLOT_FOUND || it.it_kind == SLOT_GEM || (forc && forc != p.qdc_class))
			{
				remove(it);
				continue;
			}
			best = Balance_Worth(p);
			float slot = Inv_SlotFor(p, it);
			old = Inv_Equipped(p, slot);
			old2 = (slot == SLOT_WEAPON && !Item_OneHanded(it.it_base)) ? Inv_Equipped(p, SLOT_OFF) : world;
			if (old) old.it_equip = 0;
			if (old2) old2.it_equip = 0;
			it.classname = "invitem";
			it.owner = p;
			it.it_equip = slot;
			score = Balance_Worth(p);
			if (score > best * 1.02)
			{
				finds++;
				if (it.it_kind == SLOT_WEAPON && it.it_rarity == RARITY_COMMON) plain++;
				if (old) remove(old);
				if (old2) remove(old2);
			}
			else
			{
				it.owner = world;
				remove(it);
				if (old) old.it_equip = slot;
				if (old2) old2.it_equip = SLOT_OFF;
			}
		}
		float bare = Balance_Worth(p), bd = Player_Dps(p);
		ngems = 1 + (random() < 0.5);
		for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
			while (e.owner == p && e.it_equip && ngems > 0 && Item_GemCount(e) < e.it_sock)
			{
				k = random() + run_num * 0.1;
				Balance_Gem(p, e, (k > 1.05) ? 3 : ((k > 0.7) ? 2 : 1));
				ngems--;
			}
		p.xp_level += (r == 0) ? (i % 2 + 0.5) : 1;
		for (k = 8; k >= 0; k--)
			while (Skill_Points(p) >= 1 && p.sk[k] < SKILL_MAX && p.xp_level >= Skill_Level(k) && random() < 0.5)
				p.sk[k] += 1;
		best = Balance_Worth(p);
		float d = Player_Dps(p), hm = Threat_Health(t) * autocvar_qdc_enemy_health;
		float el = p.st_fire + p.st_cold + p.st_pois, ex = p.st_explode;
		p.st_fire = p.st_cold = p.st_pois = 0;
		float noel = Player_Dps(p);
		p.st_explode = 0;
		float noex = Player_Dps(p);
		bprint(sprintf("BAL %g %g ", p.qdc_class, r + 1), what, sprintf(" %g %g %g ", d, rint(100 * (1 - noel / d)), rint(100 * (noel - noex) / d)), sprintf("%g %g %g ", p.max_health, p.st_armor, p.st_leech), sprintf("%.2f %.2f %.1f ", 30 * hm / d, 200 * hm / d, p.max_health / (20 * Threat_Damage(t) * (20 + 3 * t) / (20 + 3 * t + p.st_armor))), sprintf("%g %g ", finds, plain), sprintf("%g %g %g ", el, ex, p.st_split + p.st_chain), sprintf("%g %g\n", (p.st_pow != 0), rint(100 * (1 - bd / d))));
	}
	run_num = olr;
	level_num = oll;
	place_num = opl;
	item_power = olp;
	for (e = find(world, classname, "invitem"); e; e = old)
	{
		old = find(e, classname, "invitem");
		if (e.owner == p)
			remove(e);
	}
	p.xp_level = olv;
	for (k = 0; k < SKILLS; k++)
		p.sk[k] = 0;
	Pack_Load(p, pack);
	Player_RecalcStats(p);
}

// Impulse commands: small testing helpers, typed in the console (impulse 21 etc.)
// after "sv_cheats 1" and a restart of the map.
void ImpulseCommands()
{
	if (!cvar("sv_cheats"))
	{
		// Quake's own keys (the wheel sent 10 and 12) do nothing here
		self.impulse = 0;
		return;
	}
	if (self.impulse >= 20 && self.impulse <= 24)
	{
		// Testing: jump straight to a level (20 = village, 21-24 = levels 1-4).
		if (!self.qdc_class)
			Player_SetClass(self, 1);
		Level_Goto(self.impulse - 20, FALSE, 0.1);
	}
	else if (self.impulse == 12)
	{
		// Testing: drop a random item in front of you.
		Loot_Item(self.origin + self.swing_dir * 64, floor(random() * 3));
	}
	else if (self.impulse >= 13 && self.impulse <= 15)
	{
		// Testing: a found weapon and plenty of ammo. 13 = grenades, 14 = nailgun, 15 = rockets.
		float base = ITEM_GRENADES;
		if (self.impulse == 14)
			base = ITEM_NAILGUN;
		else if (self.impulse == 15)
			base = ITEM_ROCKETS;
		if (!Inv_Equipped(self, SLOT_FOUND))
			Inv_Give(self, Item_Create(base, 0), TRUE);
		self.qdc_rockets = 30;
		self.qdc_nails = 250;
		self.qdc_potions = 6;
		Inv_Changed(self);
	}
	else if (self.impulse == 16)
	{
		// Testing: a legendary, two gems and a lot of gold.
		Loot_Item(self.origin + self.swing_dir * 64, RARITY_LEGENDARY);
		Loot_Drop(Gem_Random(0.3), self.origin + self.swing_dir * 64);
		Loot_Drop(Gem_Random(0.3), self.origin + self.swing_dir * 64);
		self.qdc_gold += 5000;
	}
	else if (self.impulse == 17)
	{
		// Testing: kill everything nearby.
		entity ke, kn;
		for (ke = find(world, classname, "enemy"); ke; ke = kn)
		{
			kn = find(ke, classname, "enemy");
			if (vlen(ke.origin - self.origin) < 900)
				T_Damage(ke, self, 9000, '0 0 1', 0, 0, TRUE);
		}
	}
	else if (self.impulse == 27)
	{
		// Testing: a random item for this class, straight into the pack.
		entity ri;
		do
		{
			ri = Item_Create(Item_RandomBase(), 1 + (random() < 0.4));
			float rc = Item_ForClass(ri.it_base);
			if (rc && rc != self.qdc_class)
			{
				remove(ri);
				ri = world;
			}
		} while (!ri);
		Inv_Give(self, ri, FALSE);
		Inv_Changed(self);
	}
	else if (self.impulse == 26)
		Xp_Give(self, Level_Need(self.xp_level));       // Testing: one level up
	else if (self.impulse >= 31 && self.impulse <= 34)
	{
		// Testing: the balance report for a class (30 + its number).
		entity bi, bn;
		for (bi = find(world, classname, "invitem"); bi; bi = bn)
		{
			bn = find(bi, classname, "invitem");
			remove(bi);
		}
		self.xp_level = 1;
		Player_SetClass(self, self.impulse - 30);
		Balance_Report(self);
		self.qdc_class = 0;         // so that another can be tried
	}
	else if (self.impulse == 28)
	{
		// Testing: straight to the boss.
		entity bw = find(world, classname, "boss_waiting");
		if (bw)
		{
			setorigin(self, bw.qdc_pos + '0 -200 16');
			self.safe_org = self.origin;
			dprint("boss spot ", vtos(self.origin), " ", ftos(Contents_At(self.origin)), " ", ftos(Contents_At(self.origin - '0 0 60')), "\n");
			Use_All("boss", self);
		}
		// or to what waits in the outer country
		for (bw = findfloat(world, movetype, MOVETYPE_NONE); bw; bw = findfloat(bw, movetype, MOVETYPE_NONE))
			if (bw.classname == "lair" || bw.classname == "farlair" || bw.classname == "felllair")
			{
				setorigin(self, bw.origin + '0 -180 20');
				self.safe_org = self.origin;
			}
	}
	else if (self.impulse == 29 && boss)
		T_Damage(boss, self, boss.max_health * 0.35, '0 1 0', 0, 0, TRUE);     // Testing: hurt the boss
	else if (self.impulse == 25)
	{
		// Testing: back to the village as if the campaign were beaten.
		self.qdc_runs = run_num + 1;
		Level_Goto(0, FALSE, 0.1);
	}
	else if (self.impulse >= 121 && self.impulse <= 133)
	{
		// Testing: a named monster (120 + its number in named.qc, 133 = random).
		float nk = (self.impulse == 133) ? 0 : Named_Kind(self.impulse - 120);
		Named_Make(Mon_Create(nk ? nk : 1 + floor(random() * 12), self.origin + '0 220 10', 0, TRUE), nk ? self.impulse - 120 : 99);
	}
	else if (self.impulse >= 141 && self.impulse <= 160)
	{
		// Testing: a grunt that stands still and does one strange attack
		// (140 + its number, PW_* in defs.qc).
		entity ge = Mon_Create(MON_GRUNT, self.origin + '0 190 10', 0, TRUE);
		Mut_Make(ge, self.impulse - 140);
		ge.mut_next = time + 0.4;
		ge.m_next = time + 99;
		ge.m_speed = 0;
	}
	else if (self.impulse >= 171 && self.impulse <= 170 + LEG_COUNT)
	{
		// Testing: wear one particular legendary (170 + its number in legends.qc).
		entity li = Leg_Create(self.impulse - 170);
		entity lo = Inv_Equipped(self, li.it_kind);
		if (lo)
			remove(lo);
		Inv_Give(self, li, TRUE);
		Inv_Changed(self);
		self.qdc_rockets = 60;
	}
	else if (self.impulse >= 231 && self.impulse <= 242)
	{
		// Testing: a rider. 230 + the mount's number; the rider is any other.
		entity mt = Mon_Create(self.impulse - 230, self.origin + '0 130 10', 0, TRUE);
		Mount_Up(Mon_Create(1 + floor(random() * 3), self.origin + '0 130 90', 0, FALSE), mt);
	}
	else if (self.impulse >= 100 && self.impulse <= 100 + MON_COUNT)
		// Testing: one monster of any kind, 100 + its number (MON_* in monsters.qc).
		Mon_Create(self.impulse - 100, self.origin + '0 170 10', 0, TRUE);
	self.impulse = 0;
}
