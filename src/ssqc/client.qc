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

	Class_ApplyLook(self);
	setorigin(self, where);
	self.safe_org = where;
	self.angles = '0 90 0';
	self.fixangle = TRUE;
	self.in_dungeon = (level_num != 0);
	self.qdc_invillage = !level_num;
	self.qdc_classstat = self.qdc_class;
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
	// Their gear goes with them.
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
		entity it = Item_Create(Item_RandomBase(), floor(random() * 3));
		it.loot_kind = LOOT_ITEM;
		Loot_Place(it, self.origin + self.swing_dir * 64);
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
	else if (self.impulse >= 100 && self.impulse <= 112)
		// Testing: one monster of any kind, 100 + its number (MON_* in monsters.qc).
		Mon_Create(self.impulse - 100, self.origin + '0 170 10', 0, TRUE);
	self.impulse = 0;
}
