// client.qc
// Connecting, spawning and respawning players.

// Pick a free spot of the given kind (info_player_start in the village,
// qdc_dungeon_start in the crypt).
entity Pick_Start(string kind)
{
	entity spot;
	float count = 0;
	for (spot = find(world, classname, kind); spot; spot = find(spot, classname, kind))
		count++;
	float tries;
	for (tries = 0; tries < 8 && count; tries++)
	{
		float pick = floor(random() * count);
		for (spot = find(world, classname, kind); spot && pick > 0; spot = find(spot, classname, kind))
			pick--;
		if (spot && !Spot_Occupied(spot.origin))
			return spot;
	}
	return find(world, classname, kind);
}

entity Pick_PlayerStart()
{
	entity spot = world;
	if (self.in_dungeon)
		spot = Pick_Start("qdc_dungeon_start");
	if (!spot)
	{
		self.in_dungeon = FALSE;
		spot = Pick_Start("info_player_start");
	}
	if (!spot)
		error("The map has no info_player_start");
	return spot;
}

void Player_Respawn()
{
	entity spot = Pick_PlayerStart();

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
	self.qdc_kills = 0;
	self.hitstop_until = 0;
	self.view_ofs = '0 0 22';
	self.velocity = '0 0 0';

	setmodel(self, "progs/player.mdl");
	setsize(self, VEC_HULL_MIN, VEC_HULL_MAX);
	setorigin(self, spot.origin + '0 0 1');
	self.angles = spot.angles;
	self.fixangle = TRUE;
	self.frame = PL_AXSTND1;
	self.qdc_invillage = !self.in_dungeon;
	self.qdc_classstat = self.qdc_class;

	Class_ApplyLook(self);
	Player_RecalcStats(self);
	self.health = self.max_health;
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
	self.qdc_class = CLASS_NONE;
	self.in_dungeon = FALSE;
	self.qdc_gold = 0;
	self.qdc_potions = 2;
	bprint(self.netname, " entered the crypt\n");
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

// Typing "kill" in the console (bound to R) restarts you.
void ClientKill()
{
	if (self.deadflag)
		return;
	self.health = 0;
	self.takedamage = DAMAGE_NO;
	Player_Die(self, 0, FALSE);
	self.respawn_time = time + 0.5;
}

void SetNewParms() {}
void SetChangeParms() {}

// Impulse commands: small testing helpers bound in default.cfg
void ImpulseCommands()
{
	if (self.impulse == 10)
	{
		Enemy_Wave(6);
		sprint(self, "A pack of six is coming\n");
	}
	else if (self.impulse == 12)
	{
		// Testing: drop a random item at your feet.
		entity it = Item_Create(1 + floor(random() * ITEM_COUNT), floor(random() * 3));
		it.loot_kind = LOOT_ITEM;
		makevectors([0, self.angles_y, 0]);
		Loot_Place(it, self.origin + v_forward * 64);
	}
	else if (self.impulse == 11)
	{
		// One enemy right in front of you (north), for quick tests.
		Enemy_Spawn(self.origin + '0 120 0');
	}
	self.impulse = 0;
}
