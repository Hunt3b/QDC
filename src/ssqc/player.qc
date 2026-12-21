// player.qc
// The player's cleaver: a 3-hit combo. Swings 1 and 2 are quick arcs that hit
// everything in front of you. Swing 3 is a slow heavy chop with a wider arc,
// huge knockback and a long hit stop. It is what makes bodies burst.

// Animation frames in progs/player.mdl
#define PL_AXRUN1    0    // 6 frames
#define PL_AXSTND1   17   // 12 frames
#define PL_AXPAIN1   29   // 6 frames
#define PL_AXDETH1   41   // 9 frames
#define PL_AXATT1    119  // 6 frames
#define PL_AXATTB1   125  // 6 frames
#define PL_AXATTC1   131  // 6 frames
#define PL_AXATTD1   137  // 6 frames

#define COMBO_WINDOW 1.1  // seconds between swings before the combo resets

.float last_hurt;
.float death_time;
.float pain_anim_end;
.float regen_accum;
.float debug_time;

var float autocvar_qdc_regen = 4;     // health per second after 3 seconds without being hit
var float autocvar_qdc_debug = 0;     // 1 = print what the server sees of your clicks

// ---------------------------------------------------------------------------
// Swinging
// ---------------------------------------------------------------------------

// Direction the player wants to swing: at the locked enemy, else the cursor.
vector Player_AimDir()
{
	entity t = self.cursor_trace_ent;
	if (t && t.classname == "enemy" && t.health > 0)
		return FlatDir(self.origin, t.origin);
	if (self.cursor_trace_endpos != '0 0 0')
		return FlatDir(self.origin, self.cursor_trace_endpos);
	makevectors(self.v_angle);
	return FlatDir('0 0 0', v_forward);
}

void Player_StartSwing()
{
	if (time - self.last_swing > COMBO_WINDOW)
		self.combo = 0;

	float heavy = (self.combo == 2);
	self.combo = heavy ? 0 : self.combo + 1;
	self.qdc_combo = self.combo;
	self.last_swing = time;

	self.swing_heavy = heavy;
	self.swing_dir = Player_AimDir();
	self.angles_y = vectoyaw(self.swing_dir);
	self.swing_start = time;

	// Class and weapon speed set the normal swing time; heavy is ~1.4x slower.
	float dur = self.st_swingtime;
	if (heavy)
		dur = dur * (autocvar_qdc_heavy_time / autocvar_qdc_swing_time);
	self.swing_frametime = dur / 6;
	self.attack_finished = time + dur;
	// Damage lands on the 3rd frame of the 6-frame swing.
	self.swing_hit_time = time + self.swing_frametime * 2.2;

	if (heavy)
		self.swing_baseframe = PL_AXATTD1;
	else if (self.combo == 1)
		self.swing_baseframe = PL_AXATT1;
	else
		self.swing_baseframe = PL_AXATTB1;

	sound(self, CHAN_WEAPON, "weapons/ax1.wav", 1, ATTN_NORM);
}

void Player_SwingHit()
{
	float heavy = self.swing_heavy;
	float reach = heavy ? self.st_reach + 16 : self.st_reach;
	// Half-angle of the arc, as a cosine: 0.42 is about 65 degrees each side
	// (a 130 degree arc); 0.09 is about 85 degrees each side.
	float arc = heavy ? 0.09 : 0.42;
	float hits = 0;
	float anycrit = FALSE;

	entity e = findradius(self.origin, reach + 48);
	while (e)
	{
		if (e != self && e.takedamage && e.classname != "player")
		{
			vector d = FlatDir(self.origin, e.origin);
			float dist = FlatDist(self.origin, e.origin) - 16;
			if (dist <= reach && d * self.swing_dir >= arc && fabs(e.origin_z - self.origin_z) < 72)
			{
				float dmg;
				if (heavy)
					dmg = self.st_dmg * autocvar_qdc_heavy_mult * (0.85 + random() * 0.3);
				else
					dmg = self.st_dmg * (0.8 + random() * 0.4);
				if (random() < self.st_crit)
				{
					dmg = dmg * 1.75;
					anycrit = TRUE;
				}
				T_Damage(e, self, dmg, d,
					heavy ? autocvar_qdc_heavy_knockback : autocvar_qdc_swing_knockback,
					heavy ? autocvar_qdc_hitstop_heavy : autocvar_qdc_hitstop,
					heavy || anycrit);
				hits++;
				// Life steal (the Hexblade's blood magic, and items).
				if (self.st_leech > 0)
					self.health = min(self.max_health, self.health + dmg * self.st_leech / 100);
			}
		}
		e = e.chain;
	}

	if (hits)
	{
		sound(self, CHAN_AUTO, heavy ? "player/axhit2.wav" : "player/axhit1.wav", 1, ATTN_NORM);
		if (anycrit || heavy)
			sound(self, CHAN_BODY, "zombie/z_hit.wav", 1, ATTN_NORM);
		// Tell this player's client to shake the camera.
		self.qdc_hitcount = self.qdc_hitcount + 1;
		self.qdc_hitpow = heavy ? 1 : (anycrit ? 0.7 : 0.35);
		self.qdc_hitpow = min(1, self.qdc_hitpow + (hits - 1) * 0.1);
	}
}

// ---------------------------------------------------------------------------
// Taking damage
// ---------------------------------------------------------------------------

void Player_Pain(entity attacker, float damage)
{
	self.last_hurt = time;
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 0.5;
	float r = random();
	if (r < 0.33)
		sound(self, CHAN_VOICE, "player/pain1.wav", 1, ATTN_NORM);
	else if (r < 0.66)
		sound(self, CHAN_VOICE, "player/pain2.wav", 1, ATTN_NORM);
	else
		sound(self, CHAN_VOICE, "player/pain3.wav", 1, ATTN_NORM);
	// Shake our own camera a little when we get hit.
	self.qdc_hitcount = self.qdc_hitcount + 1;
	self.qdc_hitpow = 0.3;
	if (time >= self.attack_finished)
		self.pain_anim_end = time + 0.3;
}

void Player_Die(entity attacker, float overkill, float heavy)
{
	self.deadflag = DEAD_DYING;
	self.takedamage = DAMAGE_NO;
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_TOSS;
	self.death_time = time;
	self.respawn_time = time + autocvar_qdc_respawn_delay;
	self.swing_hit_time = 0;
	self.qdc_hover = 0;

	if (overkill >= autocvar_qdc_gib_overkill)
	{
		// Burst, but keep the player entity: only the look changes.
		vector dir = FlatDir(attacker.origin, self.origin);
		float i;
		sound(self, CHAN_VOICE, "player/udeath.wav", 1, ATTN_NORM);
		Blood_Spray(self.origin, dir, 60);
		for (i = 0; i < autocvar_qdc_gib_count; i++)
			ThrowGib((random() < 0.5) ? "progs/gib1.mdl" : "progs/gib3.mdl", self.origin, dir, 400);
		setmodel(self, "progs/h_player.mdl");
		setsize(self, VEC_HULL_MIN, VEC_HULL_MAX);
		self.frame = 0;
		self.deadflag = DEAD_DEAD;
	}
	else
	{
		sound(self, CHAN_VOICE, (random() < 0.5) ? "player/death1.wav" : "player/death2.wav", 1, ATTN_NORM);
	}
	// Death costs gold, never items.
	float lost = floor(self.qdc_gold * 0.1);
	self.qdc_gold -= lost;
	if (lost)
		centerprint(self, strcat("You died and lost ", ftos(lost), " gold"));
	else
		centerprint(self, "You died");
}

// ---------------------------------------------------------------------------
// Per-frame player logic
// ---------------------------------------------------------------------------

// Which living enemy is under (or near) the cursor? Snaps to the closest one
// within reach of the cursor so clicks in a crowd land where you meant.
void Player_UpdateHover()
{
	vector p = self.cursor_trace_endpos;
	entity best = world;
	float bestd = 56;
	entity e = findradius(p, 120);
	while (e)
	{
		if (e.classname == "enemy" && e.health > 0 && fabs(e.origin_z - p_z) < 96)
		{
			float d = FlatDist(e.origin, p);
			if (d < bestd)
			{
				best = e;
				bestd = d;
			}
		}
		e = e.chain;
	}
	self.qdc_hover = best ? num_for_edict(best) : 0;
	if (autocvar_qdc_debug && time > self.debug_time) { self.debug_time = time + 0.5; bprint("cursor ", vtos(p), " org ", vtos(self.origin)); bprint(" hover ", ftos(self.qdc_hover), " lock ", ftos(num_for_edict(self.cursor_trace_ent)), "\n"); }

	// Tell the client when its locked target has died, so it stops chasing.
	entity t = self.cursor_trace_ent;
	if (t && (t.classname != "enemy" || t.health <= 0))
		self.qdc_lockdead = num_for_edict(t);
}

void Player_Respawn();
void ImpulseCommands();

void PlayerPreThink()
{
	if (self.impulse)
		ImpulseCommands();

	if (self.deadflag)
	{
		if (time >= self.respawn_time)
			Player_Respawn();
		return;
	}

	Player_UpdateHover();

	if (self.combo && time - self.last_swing > COMBO_WINDOW)
	{
		self.combo = 0;
		self.qdc_combo = 0;
	}

	// The client presses "attack" (button0) only when it wants a swing.
	if (self.button0 && time >= self.attack_finished && time >= self.hitstop_until)
		Player_StartSwing();

}

void PlayerPostThink()
{
	Flash_Update(self);

	if (self.deadflag)
	{
		if (self.deadflag == DEAD_DYING)
		{
			float df = floor((time - self.death_time) * 10);
			if (df > 8)
			{
				df = 8;
				self.deadflag = DEAD_DEAD;
			}
			self.frame = PL_AXDETH1 + df;
		}
		return;
	}

	// Frozen by hit stop: hold the current pose.
	if (time < self.hitstop_until)
		return;

	if (self.swing_hit_time && time >= self.swing_hit_time)
	{
		self.swing_hit_time = 0;
		Player_SwingHit();
	}

	// Slow regeneration so a test session keeps going.
	if (time - self.last_hurt > 3 && self.health < self.max_health)
	{
		self.regen_accum = self.regen_accum + autocvar_qdc_regen * frametime;
		if (self.regen_accum >= 1)
		{
			self.health = min(self.max_health, self.health + floor(self.regen_accum));
			self.regen_accum = self.regen_accum - floor(self.regen_accum);
		}
	}

	// Animation
	if (time < self.attack_finished)
	{
		self.angles_y = vectoyaw(self.swing_dir);
		float sf = floor((time - self.swing_start) / self.swing_frametime);
		self.frame = self.swing_baseframe + bound(0, sf, 5);
	}
	else if (time < self.pain_anim_end)
	{
		self.frame = PL_AXPAIN1 + bound(0, floor((0.3 - (self.pain_anim_end - time)) * 20), 5);
	}
	else
	{
		vector v = self.velocity;
		v_z = 0;
		if (vlen(v) > 30)
			self.frame = PL_AXRUN1 + (floor(time * 10) % 6);
		else
			self.frame = PL_AXSTND1 + (floor(time * 8) % 12);
	}
}

// Defining this tells FTE to use QuakeWorld-style player movement, which the
// client can predict. That keeps movement smooth when playing online.
void SV_RunClientCommand()
{
	// Remember the attack button for PlayerPreThink.
	self.button0 = input_buttons & 1;
	runstandardplayerphysics(self);
}
