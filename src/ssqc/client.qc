// client.qc
// Connecting, spawning and respawning players.

entity Pick_PlayerStart()
{
	entity spot;
	float count = 0;
	for (spot = find(world, classname, "info_player_start"); spot; spot = find(spot, classname, "info_player_start"))
		count++;
	for (spot = find(world, classname, "info_player_coop"); spot; spot = find(spot, classname, "info_player_coop"))
		count++;

	// Try a few random spots that nobody is standing on.
	float tries;
	for (tries = 0; tries < 8 && count; tries++)
	{
		float pick = floor(random() * count);
		for (spot = find(world, classname, "info_player_start"); spot && pick > 0; spot = find(spot, classname, "info_player_start"))
			pick--;
		if (!spot)
			for (spot = find(world, classname, "info_player_coop"); spot && pick > 0; spot = find(spot, classname, "info_player_coop"))
				pick--;
		if (spot && !Spot_Occupied(spot.origin))
			return spot;
	}

	spot = find(world, classname, "info_player_start");
	if (!spot)
		error("The map has no info_player_start");
	return spot;
}

void Player_Respawn()
{
	entity spot = Pick_PlayerStart();

	self.classname = "player";
	self.health = autocvar_qdc_player_health;
	self.max_health = self.health;
	self.takedamage = DAMAGE_AIM;
	self.solid = SOLID_SLIDEBOX;
	self.movetype = MOVETYPE_WALK;
	self.flags = FL_CLIENT;
	self.deadflag = DEAD_NO;
	self.effects = EF_DIMLIGHT;     // a little light around you in dark rooms
	self.th_pain = Player_Pain;
	self.th_die = Player_Die;
	self.attack_finished = 0;
	self.swing_hit_time = 0;
	self.combo = 0;
	self.qdc_combo = 0;
	self.qdc_kills = 0;
	self.hitstop_until = 0;
	self.colormod = '0 0 0';
	self.view_ofs = '0 0 22';
	self.velocity = '0 0 0';

	setmodel(self, "progs/player.mdl");
	setsize(self, VEC_HULL_MIN, VEC_HULL_MAX);
	setorigin(self, spot.origin + '0 0 1');
	self.angles = spot.angles;
	self.fixangle = TRUE;
	self.frame = PL_AXSTND1;

	// Teleport-in flash
	particle(self.origin, '0 0 2', 15, 60);
}

void PutClientInServer()
{
	Player_Respawn();
}

void ClientConnect()
{
	bprint(self.netname, " entered the crypt\n");
}

void ClientDisconnect()
{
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
	else if (self.impulse == 11)
	{
		// One enemy right in front of you (north), for quick tests.
		Enemy_Spawn(self.origin + '0 120 0');
	}
	self.impulse = 0;
}
