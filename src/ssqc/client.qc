// client.qc
// Connecting, spawning and respawning players.

// Come back at the lit checkpoint, or at the level's start.
vector Pick_PlayerStart()
{
	entity spot;
	float i;
	if (checkpoint)
		for (i = 0; i < 8; i++)
		{
			float a = i * 0.785 + 3.93;
			vector o = checkpoint.origin + [cos(a) * 60, sin(a) * 60, 4];
			tracebox(o, VEC_HULL_MIN, VEC_HULL_MAX, o, FALSE, world);
			if (!trace_startsolid && !Spot_Occupied(o))
				return o;
		}
	spot = Way_Start();
	if (spot)
		return spot.origin + '0 0 1';
	for (spot = find(world, classname, "info_player_start"); spot; spot = find(spot, classname, "info_player_start"))
		if (!Spot_Occupied(spot.origin))
			return spot.origin + '0 0 1';
	spot = find(world, classname, "info_player_start");
	if (!spot)
		error("The map has no info_player_start");
	return spot.origin + '0 0 1';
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
	self.flags = FL_CLIENT;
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
	Player_RecalcStats(self);
	self.health = self.max_health;
	self.qdc_potions = max(1, self.qdc_potions);
	self.protect_until = time + 3;      // a moment to find your feet
	Inv_Send(self);

	// Teleport-in flash
	particle(self.origin, '0 0 2', 15, 60);
}

void PutClientInServer()
{
	Player_Respawn();
}

void ClientConnect()
{
	Hero_FromParms();
	bprint(self.netname, " joined\n");
}

void ClientDisconnect()
{
	// Their gear goes with them, but the saved game remembers it.
	Save_Write();
	entity e;
	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
		if (e.owner == self)
			remove(e);
	bprint(self.netname, " fled\n");
}

// Typing "kill" in the console restarts you (and costs a life).
void ClientKill()
{
	if (self.deadflag)
		return;
	self.health = 0;
	self.takedamage = DAMAGE_NO;
	Player_Die(self, 0, FALSE);
}

// Testing: plays three whole runs on paper. Rolls the loot a level gives, wears
// whatever is better, and prints how long monsters take to kill.
void Balance_Report(entity p)
{
	float r, l, i, k, olr = run_num, oll = level_num, olp = item_power;
	float score, best;
	entity it, old, old2;
	bprint(strcat(Class_Name(p.qdc_class), sprintf(" run 0 level 0: dps %g hp %g swing %g dmg %g off %g\n", Player_Dps(p), p.max_health, p.st_swingtime, p.st_dmg, p.st_offdmg)));
	for (r = 0; r < 3; r++)
		for (l = 1; l <= 4; l++)
		{
			run_num = r;
			level_num = l;
			float t = Threat();
			item_power = Threat_Loot(t);
			for (i = 0; i < 45; i++)
			{
				k = random();
				it = (k < 0.02 && r) ? Leg_Random() : Item_Create(Item_RandomBase(), (k < 0.04 + t * 0.02) ? RARITY_ACCURSED : ((k < 0.6) ? RARITY_ENCHANTED : RARITY_COMMON));
				float forc = Item_ForClass(it.it_base);
				if (it.it_kind >= SLOT_FOUND && it.it_kind != SLOT_OFF || (forc && forc != p.qdc_class))
				{
					remove(it);
					continue;
				}
				Player_RecalcStats(p);
				best = Player_Dps(p) * pow(p.max_health * (1 + p.st_armor * 0.03) * (1 + p.st_leech * 0.02), 0.6);
				float slot = Inv_SlotFor(p, it);
				old = Inv_Equipped(p, slot);
				old2 = (slot == SLOT_WEAPON && !Item_OneHanded(it.it_base)) ? Inv_Equipped(p, SLOT_OFF) : world;
				if (old) old.it_equip = 0;
				if (old2) old2.it_equip = 0;
				it.classname = "invitem";
				it.owner = p;
				it.it_equip = slot;
				Player_RecalcStats(p);
				score = Player_Dps(p) * pow(p.max_health * (1 + p.st_armor * 0.03) * (1 + p.st_leech * 0.02), 0.6);
				if (score > best)
				{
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
			p.xp_level += (r == 0) ? (1 + (l % 2)) : 1;      // about what the pace in Level_Need gives
			for (i = 8; i >= 0; i--)
				while (Skill_Points(p) && p.sk[i] < SKILL_MAX && p.xp_level >= Skill_Level(i) && random() < 0.5)
					p.sk[i] += 1;
			Player_RecalcStats(p);
			float d = Player_Dps(p), hm = Threat_Health(t) * autocvar_qdc_enemy_health;
			bprint(strcat(Class_Name(p.qdc_class), sprintf(" run %g level %g: hero level %g", r + 1, l, p.xp_level), sprintf(" dps %g hp %g armour %g", rint(d), p.max_health, p.st_armor), sprintf(" leech %g crit %g", rint(p.st_leech), rint(p.st_crit * 100)), sprintf(" | grunt %.2f s, knight %.2f s,", 30 * hm / d, 75 * hm / d), sprintf(" ogre %.2f s; hits to die %.1f  [dmg %g off %g", 200 * hm / d, p.max_health / (20 * Threat_Damage(t) * (20 + 3 * t) / (20 + 3 * t + p.st_armor)), p.st_dmg, p.st_offdmg), sprintf(" swing %.2f el %g %g %g]\n", p.st_swingtime, p.st_fire, p.st_cold, p.st_pois)));
		}
	run_num = olr;
	level_num = oll;
	item_power = olp;
}

// Impulse commands: small testing helpers, typed in the console (impulse 21 etc.)
void ImpulseCommands()
{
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
	else if (self.impulse >= 171 && self.impulse <= 204)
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
	else if (self.impulse >= 211 && self.impulse <= 222)
	{
		// Testing: a rider. 210 + the mount's number; the rider is any other.
		entity mt = Mon_Create(self.impulse - 210, self.origin + '0 130 10', 0, TRUE);
		Mount_Up(Mon_Create(1 + floor(random() * 3), self.origin + '0 130 90', 0, FALSE), mt);
	}
	else if (self.impulse >= 100 && self.impulse <= 100 + MON_COUNT)
		// Testing: one monster of any kind, 100 + its number (MON_* in monsters.qc).
		Mon_Create(self.impulse - 100, self.origin + '0 170 10', 0, TRUE);
	self.impulse = 0;
}
