// util.qc
// Small helpers used everywhere.

void SUB_Remove() { remove(self); }
void SUB_Null() {}
void Pain_None(entity attacker, float damage) {}

float crandom() { return 2 * (random() - 0.5); }

// Distance between two points ignoring height (what you see from above).
float FlatDist(vector a, vector b)
{
	a_z = 0;
	b_z = 0;
	return vlen(a - b);
}

// Flat unit direction from a to b.
vector FlatDir(vector a, vector b)
{
	vector d = b - a;
	d_z = 0;
	if (vlen(d) < 0.01)
		return '1 0 0';
	return normalize(d);
}

// ---------------------------------------------------------------------------
// Hit stop
// While an entity is frozen its think functions are pushed back, so its
// animation and AI pause. Any knockback is stored and released afterwards.
// ---------------------------------------------------------------------------

void HitStop(entity e, float duration)
{
	float until = time + duration;
	if (e.hitstop_until >= until)
		return;

	// If it wasn't already frozen, hold its velocity until the freeze ends.
	if (e.hitstop_until <= time)
	{
		e.hitstop_vel = e.velocity;
		if (e.classname != "player")
			e.velocity = '0 0 0';
	}

	// Push back anything the entity was timing so the pause doesn't eat it.
	if (e.classname == "player")
	{
		float extra = until - max(time, e.hitstop_until);
		e.attack_finished += extra;
		e.swing_start += extra;
		if (e.swing_hit_time)
			e.swing_hit_time += extra;
	}

	e.hitstop_until = until;
}

// Call at the top of an enemy think. Returns TRUE if the enemy is frozen
// (and has been told to think again when the freeze ends).
float HitStop_Frozen()
{
	if (time < self.hitstop_until)
	{
		self.nextthink = self.hitstop_until;
		return TRUE;
	}
	if (self.hitstop_until)
	{
		// Freeze just ended: release stored knockback.
		self.hitstop_until = 0;
		if (vlen(self.hitstop_vel) > 1)
		{
			self.velocity = self.hitstop_vel;
			self.flags = self.flags - (self.flags & FL_ONGROUND);
		}
		self.hitstop_vel = '0 0 0';
	}
	return FALSE;
}

vector Fx_Tint(entity e);

// Turns the white hit flash off once its time is up.
void Flash_Update(entity e)
{
	if (e.flash_until && time >= e.flash_until)
	{
		e.colormod = Fx_Tint(e);
		e.flash_until = 0;
	}
}

// What is at this point? Like pointcontents, but random levels are built from
// brush models, whose pits the engine's own function can't see.
float Grid_AtPoint(vector o);
float Grid_Deep(vector o);
float gd_w;
float Contents_At(vector o)
{
	if (!gd_w)
		return pointcontents(o);
	float c = Grid_AtPoint(o);
	if (c == '~' && o_z < -7 && o_z < 13 - Grid_Deep(o))
		return (level_num == 4 || level_num == PLACE_PITS || Place_Burnt(place_num)) ? CONTENT_LAVA : CONTENT_SLIME;
	if (c == 'w' && o_z < -2)
		return CONTENT_WATER;
	return CONTENT_EMPTY;
}
