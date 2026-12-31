// tower.qc
// Doctor Crake's tower (the map is made by tools/tower.py). There is no road to it yet: it is
// reached with "map qdc_tower".
//
//   the ground floor   when nothing is left alive on it, the lift has power
//   the lift           goes up when everybody is on it. The platform stands still, in a shaft
//                      of its own; the walls go by on everybody's own screen (csqc/crake.qc),
//                      by two numbers that are kept here: how high it has come, and how fast
//                      it is going. Monsters leap in from the doors they pass
//   the climb          a ledge once round the outside, and the camera turns with whoever goes
//                      round it (csqc/turn.qc). Drakes come at them out of the storm
//   the roof           crake.qc
//
// Like the slipgate level it counts as open country (level_num 0): there are no lives to lose,
// whoever falls gets up again at the last fire, and the saved game says Hallowmere.

#define TOWER_DROP 420           // further than this below where they stood: over the edge

.float qdc_lifth, qdc_liftt, qdc_liftv, qdc_liftdoor, qdc_stormstat, qdc_scenestat;
float lift_h, lift_at, lift_v, lift_door, storm_now, storm_want, scene_since;
entity tower_lift;
void Crake_Frame();
void Tower_Kill(entity e);
float Lift_Aboard(entity p);

void Tower_Stats()
{
	clientstat(STAT_QDC_LIFTH, EV_FLOAT, qdc_lifth);
	clientstat(STAT_QDC_LIFTT, EV_FLOAT, qdc_liftt);
	clientstat(STAT_QDC_LIFTV, EV_FLOAT, qdc_liftv);
	clientstat(STAT_QDC_LIFTDOOR, EV_FLOAT, qdc_liftdoor);
	clientstat(STAT_QDC_STORM, EV_FLOAT, qdc_stormstat);
	clientstat(STAT_QDC_SCENE, EV_FLOAT, qdc_scenestat);
}

// Fallen off, though the bottom is still a long way down. (campaign.qc puts them back)
// Only while they are dropping fast: somebody who was taken to a lower lap has not fallen.
float Tower_Fell(entity p)
{
	return place_num == PLACE_TOWER && p.safe_org != '0 0 0' && p.velocity_z < -500 && p.origin_z < p.safe_org_z - TOWER_DROP;
}

// Map entity: a torch on the wall. Its light is in the map
void qdc_sconce()
{
	makevectors([0, self.angles_y, 0]);
	Sconce_Put(self.origin, v_forward, TRUE);
	remove(self);
}

// Map entity: a piece of furniture, by its name in Decor_Named
void qdc_prop()
{
	float s = self.scale;
	Decor_Named(self.netname);
	self.netname = dk_model;
	self.scale = s;
	qdc_decor();
}

// Map entity: a place to be put (targetname)
void qdc_spot()
{
	self.classname = "spot";
	self.solid = SOLID_NOT;
}

// Map entity: over the low walls on the ground floor, up to the ceiling. It isn't drawn, but
// nobody looks or shoots through it: the wall is a whole one to them
void qdc_unseen()
{
	self.solid = SOLID_BSP;
	self.movetype = MOVETYPE_PUSH;
	setmodel(self, self.model);
	setorigin(self, self.origin);
}

// Map entity: a piece of the shaft. Only the client draws those
void qdc_ring() { remove(self); }

// Map entity: a coil as high as a man on another's shoulders. count: which one of the four on
// the roof (the doctor runs to those)
void Coil_Think()
{
	self.nextthink = time + 0.15 + random() * 0.5;
	if (random() < 0.4 && Player_Near(self.origin, 800))
	{
		vector o = self.origin + [0, 0, 62 * self.scale];
		te_lightning1(self, o, o + [crandom() * 44, crandom() * 44, crandom() * 30]);
	}
}
void qdc_bigcoil()
{
	if (!self.scale)
		self.scale = 2;
	self.classname = "bigcoil";
	setmodel(self, "progs/qdc_coil.mdl");
	setsize(self, '-18 -18 0', '18 18 100');
	self.solid = SOLID_BBOX;
	self.pvsflags = PVSF_IGNOREPVS;
	self.abslight = 0.4;
	setorigin(self, self.origin);
	self.think = Coil_Think;
	self.nextthink = time + 1 + random();
}

// Map entity: bars that go into the floor and come out of it. height: how far. count: 1 = they
// are down to begin with. Used: the other way from how they are
void Bars_Move()
{
	float to = self.count ? -self.height : 0, step = 200 * frametime;
	self.nextthink = self.ltime + 0.01;          // (brush models have a clock of their own)
	setorigin(self, [0, 0, self.origin_z + bound(-step, to - self.origin_z, step)]);
	if (self.origin_z == to)
	{
		self.nextthink = 0;
		sound(self, CHAN_VOICE, "doors/drclos4.wav", 1, 0.5);
	}
}
void Bars_Used(entity activator)
{
	self.count = !self.count;
	sound(self, CHAN_VOICE, "doors/stndr1.wav", 1, 0.5);
	self.think = Bars_Move;
	self.nextthink = self.ltime + 0.01;
}
void Bars_Set(string name, float down)
{
	entity e;
	for (e = find(world, targetname, name); e; e = find(e, targetname, name))
		if (e.classname == "bars" && e.count != down)
		{
			entity oself = self;
			self = e;
			Bars_Used(world);
			self = oself;
		}
}
void qdc_bars()
{
	self.classname = "bars";
	setmodel(self, self.model);
	self.solid = SOLID_BSP;
	self.movetype = MOVETYPE_PUSH;
	self.pvsflags = PVSF_IGNOREPVS;
	self.used = Bars_Used;
	setorigin(self, [0, 0, self.count ? -self.height : 0]);
}

// ---------------------------------------------------------------------------
// From one part of the tower to another: it goes dark, they are somewhere else, it gets light
// ---------------------------------------------------------------------------
void Tower_Fade(float out, float hold, float in)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		Evt_Begin(EVT_TOWER);
		WriteByte(MSG_MULTICAST, 1);
		WriteByte(MSG_MULTICAST, out * 20);
		WriteByte(MSG_MULTICAST, hold * 20);
		WriteByte(MSG_MULTICAST, in * 20);
		Evt_End(p);
	}
}

void Tower_Put(entity p, vector o)
{
	setorigin(p, o);
	p.velocity = '0 0 0';
	p.safe_org = o;
	p.protect_until = max(p.protect_until, time + 1.5);
	p.flags = p.flags - (p.flags & FL_ONGROUND);
}

// Everybody who is alive goes to the spots of that name. keep: whoever is on the lift stays
// where they are on it
void Tower_Move(string to, float keep)
{
	entity p, s = world;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0 || !p.qdc_class)
			continue;
		do
			s = find(s, targetname, to);
		while (s && s.classname != "spot");
		if (!s)
			s = find(world, targetname, to);
		if (keep && Lift_Aboard(p))
			Tower_Put(p, p.origin + [LIFT_X - tower_lift.origin_x, 0, 26 - tower_lift.origin_z]);
		else
			Tower_Put(p, s.origin);
	}
	// Whoever dies from here on gets up here, and whoever comes late comes here
	entity c = spawn();
	c.classname = "checkpoint";
	setorigin(c, find(world, targetname, to).origin);
	checkpoint = c;
}

// ---------------------------------------------------------------------------
// Leaping in. It is out of reach until it has landed, and so is everybody of it
// ---------------------------------------------------------------------------
.vector lp_from, lp_to;
.float lp_at, lp_secs, lp_high;
void Leap_Think()
{
	float t = (time - self.lp_at) / self.lp_secs, i;
	self.nextthink = time + 0.02;
	if (t < 0)
		return;
	if (t < 1)
	{
		self.effects = self.effects - (self.effects & EF_NODRAW);
		vector o = self.lp_from + (self.lp_to - self.lp_from) * t;
		o_z += self.lp_high * 4 * t * (1 - t);
		setorigin(self, o);
		self.frame = self.fr_run + floor(time * 10) % 6;
		return;
	}
	// Down, but not on top of anybody
	vector at = self.lp_to;
	for (i = 0; i < 24; i++)
	{
		tracebox(at, self.mins, self.maxs, at, MOVE_NORMAL, self);
		if (!trace_startsolid)
			break;
		at = self.lp_to + [crandom() * (30 + i * 6), crandom() * (30 + i * 5), 0];
		at_x = bound(LIFT_X - 270, at_x, LIFT_X + 270);
		at_y = bound(LIFT_Y - 170, at_y, LIFT_Y + 170);
	}
	setorigin(self, at);
	self.solid = SOLID_SLIDEBOX;
	self.movetype = MOVETYPE_STEP;
	self.takedamage = DAMAGE_AIM;
	self.clickable = TRUE;
	self.velocity = '0 0 0';
	self.think = Mon_Think;
	self.nextthink = time + 0.25;
	sound(self, CHAN_BODY, (self.lp_high > 200) ? "shambler/smack.wav" : "player/land2.wav", 1, 0.6);
	particle(at - '0 0 20', '0 0 2', 10, 40);
	if (self.qdc_elite && self.lp_high < 30)      // (the big one)
	{
		Team_Shake(at, 900, 0.6);
		entity p;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && FlatDist(p.origin, at) < 120)
				BW_Hit(p, 16, 300);
	}
	entity t2 = Mon_FindTarget(1600);
	if (t2)
		Mon_Alert(self, t2, FALSE);
}

entity Tower_Leap(float kind, vector from, vector to, float wait, float secs, float high, float elite)
{
	entity e = Mon_Create(kind, to, elite, FALSE);
	monsters_total += 1;
	e.xp_base *= 0.7;                    // (there are a good many of them)
	e.lp_from = from;
	e.lp_to = e.origin;
	e.lp_at = time + wait;
	e.lp_secs = secs;
	e.lp_high = high;
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NONE;
	e.takedamage = DAMAGE_NO;
	e.clickable = FALSE;
	e.effects = e.effects | EF_NODRAW;
	e.angles_y = vectoyaw(to - from);
	setorigin(e, from);
	e.think = Leap_Think;
	e.nextthink = time + 0.02;
	return e;
}

// ---------------------------------------------------------------------------
// The lift
// ---------------------------------------------------------------------------
#define LIFT_DEAD 0
#define LIFT_READY 1
#define LIFT_LEAVE 2
#define LIFT_RIDE 3
#define LIFT_THERE 4
#define LIFT_OUT 5
#define LIFT_FAST 170
#define LIFT_SLOW 34             // past a door that somebody comes out of
#define LIFT_WAVES 6
.float lf_wave, lf_until, lf_left, lf_sent, lf_told;

// On the platform on the ground floor?
float Lift_Aboard(entity p)
{
	return fabs(p.origin_x - tower_lift.origin_x) < 306 && p.origin_y > 584 && p.origin_y < 1000 && fabs(p.origin_z - tower_lift.origin_z) < 80;
}

float Tower_Alive(float area)
{
	entity e;
	float n = 0;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		n += (e.health > 0 && Area_At(e.origin) == area);
	for (e = find(world, classname, "monster_waiting"); e; e = find(e, classname, "monster_waiting"))
		n += (Area_At(e.origin) == area);
	return n;
}

float Wave_Ring(float w)
{
	switch (w)
	{
	case 1: return RING_NORTH;
	case 2: return RING_SIDES;
	case 3: return RING_PLAIN;
	case 4: return RING_ALL;
	case 5: return RING_NORTH;
	}
	return RING_ALL;
}

float Made_Proud();              // crake.qc
// Everybody in a wave. z: how high the doors are over the platform now
void TLift_Wave(float w, float z)
{
	float i, n = 0, side, strong = Made_Proud(), more = floor((party_size - 1) * 2 + 3 * strong), k;
	float m[24];
	vector from, to;
	for (i = 0; i < 24; i++)
		m[i] = 0;
	switch (w)
	{
	case 1: m[0] = MON_KNIGHT; m[1] = MON_KNIGHT; m[2] = MON_ZOMBIE; m[3] = MON_KNIGHT; m[4] = MON_HUSK; m[5] = MON_ZOMBIE; n = 6; break;
	case 2: m[0] = MON_ENFORCER; m[1] = MON_HUSK; m[2] = MON_KNIGHT; m[3] = MON_ENFORCER; m[4] = MON_HUSK; m[5] = MON_KNIGHT; n = 6; break;
	case 3: m[0] = MON_SCRAG; m[1] = MON_SCRAG; m[2] = MON_SCRAG; m[3] = MON_SCRAG; m[4] = MON_SCRAG; n = 5; break;
	case 4: m[0] = MON_FIEND; m[1] = MON_KNIGHT; m[2] = MON_FIEND; m[3] = MON_HUSK; m[4] = MON_KNIGHT; m[5] = MON_ZOMBIE; m[6] = MON_HUSK; n = 7; break;
	case 5: m[0] = MON_ENFORCER; m[1] = MON_ENFORCER; m[2] = MON_FIEND; m[3] = MON_ENFORCER; m[4] = MON_ZOMBIE; m[5] = MON_HUSK; m[6] = MON_ZOMBIE; n = 7; break;
	case 6: m[0] = MON_OGRE; m[1] = MON_KNIGHT; m[2] = MON_KNIGHT; m[3] = MON_ENFORCER; m[4] = MON_HUSK; m[5] = MON_HUSK; n = 6; break;
	}
	if (party_size < 2)
	{
		n--;                         // (one fewer for a hero alone)
		more = floor(2 * strong);
	}
	for (i = 0; i < more && n < 18; i++)
	{
		k = (i + w) % 4;
		m[n++] = (w == 3) ? MON_SCRAG : ((k == 0) ? MON_ZOMBIE : ((k == 1) ? MON_KNIGHT : ((k == 2) ? MON_HUSK : ((w > 3) ? MON_FIEND : MON_ENFORCER))));
	}
	for (i = 0; i < n; i++)
	{
		side = (i & 1) ? 1 : -1;
		if (w == 6 && !i)
		{
			// The big one doesn't bother with doors
			Tower_Leap(m[0], [LIFT_X, LIFT_Y + 20, 620], [LIFT_X, LIFT_Y + 20, 26], 2.2, 0.55, 20, 1);
			Mark(MARK_FIRE, [LIFT_X, LIFT_Y + 20, 2], 120, 2.7);
			continue;
		}
		if (w == 3)
		{
			// Up from below, all round the edge
			from = [LIFT_X + side * 380, LIFT_Y - 200 + (i % 5) * 90, -420 - floor(i / 5) * 60];
			to = [LIFT_X + side * 230, LIFT_Y - 120 + (i % 5) * 60, 40 + floor(i / 5) * 40];
			Tower_Leap(m[i], from, to, i * 0.35, 1.3, 90, 0);
			continue;
		}
		if (Wave_Ring(w) == RING_SIDES || (Wave_Ring(w) == RING_ALL && i % 4 > 1))
		{
			from = [LIFT_X + side * 344, LIFT_Y + crandom() * 24, z + 26];
			to = [LIFT_X + side * (120 + random() * 90), LIFT_Y - 60 + crandom() * 90, 26];
		}
		else
		{
			from = [LIFT_X + side * 170 + crandom() * 20, 1034, z + 26];
			to = [LIFT_X + side * (90 + random() * 130), LIFT_Y + 90 - random() * 130, 26];
		}
		Tower_Leap(m[i], from, to, 0.2 + floor(i / 2) * 0.75 + (i & 1) * 0.2, 0.62, 46, !i && w > 1);       // the first of them leads the rest
	}
}

void TLift_Think()
{
	entity p;
	float n, on, d, want;
	self.nextthink = time + 0.05;
	switch (self.trap_state)
	{
	case LIFT_DEAD:
		self.nextthink = time + 0.4;
		n = Tower_Alive(TOWER_IN);
		p = world;
		for (on = 0, p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.qdc_class)
			{
				on++;
				if (n && p.origin_y > 440 && Area_At(p.origin) == TOWER_IN && fabs(p.origin_x - self.origin_x) < 180 && time > self.lf_told)
				{
					self.lf_told = time + 8;
					centerprint(p, sprintf("The lift is dead\n\nSomething on this floor is keeping it so.\nStill standing: %g", n));
				}
			}
		if (!on)
			return;
		if (n && n <= 3 && n != self.lf_left)
			Team_Print((n == 1) ? "One of them left on this floor" : sprintf("%g of them left on this floor", n));
		self.lf_left = n;
		if (n)
			return;
		self.trap_state = LIFT_READY;
		self.lf_told = time + 6;
		sound(self, CHAN_VOICE, "doors/runetry.wav", 1, ATTN_NONE);
		Bars_Set("lift", TRUE);
		Team_Print("The floor is quiet, and the lift hums\n\nEverybody aboard");
		for (p = find(world, classname, "bigcoil"); p; p = find(p, classname, "bigcoil"))
			particle(p.origin + '0 0 110', '0 0 4', 225, 80);
		return;

	case LIFT_READY:
		n = on = 0;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && p.qdc_class)
			{
				n++;
				on += Lift_Aboard(p);
			}
		if (!on)
		{
			self.lf_until = 0;
			return;
		}
		if (!self.lf_until)
		{
			self.lf_until = time + 1.2;
			self.lf_sent = time + 20;            // nobody holds up the rest for longer
		}
		if (on < n && time < self.lf_sent)
		{
			self.lf_until = max(self.lf_until, time + 0.6);
			if (time > self.lf_told)
			{
				self.lf_told = time + 6;
				Team_Print(sprintf("%g of %g aboard\n\nThe lift waits for everybody", on, n));
			}
			return;
		}
		if (time < self.lf_until)
			return;
		self.trap_state = LIFT_LEAVE;
		self.lf_until = time + 1.5;
		Bars_Set("lift", FALSE);
		sound(self, CHAN_VOICE, "plats/plat1.wav", 1, ATTN_NONE);
		Team_Shake(self.origin, 1200, 0.5);
		Tower_Fade(1.4, 0.35, 0.9);
		return;

	case LIFT_LEAVE:
		if (time < self.lf_until)
			return;
		Tower_Move("ride", TRUE);
		self.trap_state = LIFT_RIDE;
		self.lf_wave = 0;
		self.lf_until = time + 3;
		lift_h = 1;
		lift_v = LIFT_FAST;
		lift_at = time;
		lift_door = 0;
		return;

	case LIFT_RIDE:
		lift_h += lift_v * (time - lift_at);
		lift_at = time;
		if (time > self.count)
		{
			self.count = time + 2.2;
			for (p = find(world, classname, "spot"); p; p = find(p, classname, "spot"))
				if (p.targetname == "ride")
				{
					sound(p, CHAN_VOICE, "plats/plat1.wav", 0.4, 0.3);
					break;
				}
		}
		want = LIFT_FAST;
		if (lift_door)
		{
			d = floor(lift_door / 8) * 256 - lift_h;       // the doors are this far above the platform
			if (lift_door % 8 == RING_OUT)
			{
				want = bound(12, d * 1.1, LIFT_FAST);
				if (d < 1)
				{
					lift_h = floor(lift_door / 8) * 256;
					lift_v = 0;
					self.trap_state = LIFT_THERE;
					sound(self, CHAN_VOICE, "plats/plat2.wav", 1, ATTN_NONE);
					Team_Shake([LIFT_X, LIFT_Y, 0], 900, 0.4);
					Team_Print("The top\n\nOut of the door, and up the outside");
					return;
				}
			}
			else if (d < 330 && d > 40)
				want = LIFT_SLOW + max(0, d - 200) * 0.9;
			if (lift_door % 8 != RING_OUT && !self.lf_sent && d < 190)
			{
				self.lf_sent = TRUE;
				TLift_Wave(self.lf_wave, d);
				self.lf_until = time + 5;
			}
			if (d < -700)
				lift_door = 0;                          // out of sight, below
		}
		lift_v += bound(-14, want - lift_v, 9);
		// Whoever has gone over the edge after all
		for (p = find(world, classname, "enemy"); p; p = find(p, classname, "enemy"))
			if (p.health > 0 && Area_At(p.origin) == TOWER_LIFT && p.origin_z < -100 && !(p.flags & FL_FLY) && p.think != Leap_Think)
				Tower_Kill(p);
		if (lift_door || time < self.lf_until)
			return;
		n = Tower_Alive(TOWER_LIFT);
		if (n > ((self.lf_wave >= LIFT_WAVES) ? 0 : 2))      // the next lot doesn't wait for the last two
			return;
		self.lf_wave += 1;
		self.lf_sent = FALSE;
		on = ceil((lift_h + 720) / 256);                    // (from where it can't be seen yet)
		lift_door = on * 8 + ((self.lf_wave > LIFT_WAVES) ? RING_OUT : Wave_Ring(self.lf_wave));
		if (self.lf_wave == LIFT_WAVES)
			Team_Print("Something heavy is walking about up there");
		return;

	case LIFT_THERE:
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && Area_At(p.origin) == TOWER_LIFT && p.origin_y > 962 && fabs(p.origin_x - LIFT_X) < 84)
				break;
		if (!p)
			return;
		self.trap_state = LIFT_OUT;
		self.lf_until = time + 0.5;
		Tower_Fade(0.45, 0.25, 0.7);
		sound(p, CHAN_AUTO, "doors/drclos4.wav", 1, ATTN_NORM);
		return;

	case LIFT_OUT:
		if (time < self.lf_until)
			return;
		Tower_Move("door", FALSE);
		lift_h = lift_v = lift_door = 0;
		storm_want = 0.3;
		Team_Print("There is weather coming\n\nSomebody up there is shouting at it");
		self.think = SUB_Null;
		self.nextthink = 0;
		return;
	}
}

void Tower_Kill(entity e)
{
	entity oself = self;
	self = e;
	T_Damage(e, (e.enemy.classname == "player") ? e.enemy : world, e.health + 5000, '0 0 -1', 0, 1, FALSE);
	self = oself;
}

// ---------------------------------------------------------------------------
// On the climb: drakes, out of the storm. They go round outside, spit fire at whoever is
// below, and come down along a line that is marked first. After that they are low and slow
// for a moment, within reach of a sword. Whoever gets as far as the roof is rid of them.
// ---------------------------------------------------------------------------
#define DRAKE_ROUND 0
#define DRAKE_AIM 1
#define DRAKE_DIVE 2
#define DRAKE_LOW 3
#define DRAKE_OFF 4
#define DRAKE_WAVES 4

float drake_wave;
.float dk_mode, dk_f, dk_side, dk_turns;
.vector dk_to;

// Away from the tower, on the side where this is
vector Drake_Out(vector o)
{
	vector d = o - TOWER_MID;
	if (fabs(d_x) > fabs(d_y))
		return [(d_x > 0) ? 1 : -1, 0, 0];
	return [0, (d_y > 0) ? 1 : -1, 0];
}

float Drake_Prey(entity p)
{
	return p.health > 0 && p.qdc_class && Area_At(p.origin) == TOWER_OUT && p.origin_z < TOWER_TOP - 60;
}

entity Drake_Target()
{
	entity p, best = world;
	float d, near = 99999;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		d = vlen(p.origin - self.origin) + random() * 250;
		if (Drake_Prey(p) && d < near)
		{
			near = d;
			best = p;
		}
	}
	return best;
}

void Drake_Mode(float m)
{
	self.dk_mode = m;
	self.dk_f = 0;
}

// Toward a place, turning gently
void Drake_Fly(vector to, float fast)
{
	vector go = to - self.origin;
	go = normalize(go) * min(fast, vlen(go) * 3);
	self.velocity += (go - self.velocity) * 0.35;
}

void Drake_Think()
{
	entity t = self.enemy, p;
	vector out, o;
	self.nextthink = time + 0.1;
	Flash_Update(self);
	if (level_ending || time < self.fx_frozen_until || time < self.stun_until)
	{
		self.velocity = '0 0 0';
		return;
	}
	self.hitstop_until = 0;
	self.dk_f += 1;
	float f = self.dk_f;
	self.frame = 56 + (f + self.dk_side * 3) % 12;
	if (f % 6 == 1)
		sound(self, CHAN_WEAPON, "qdc/wing.ogg", 0.5, ATTN_NORM);
	if (self.dk_mode == DRAKE_OFF)
	{
		self.velocity = Drake_Out(self.origin) * 500 + '0 0 260';
		self.angles_y = vectoyaw(self.velocity);
		if (f > 25)
			remove(self);
		return;
	}
	if (!t || !Drake_Prey(t) || (!self.dk_mode && f == 1))
		t = self.enemy = self.goalentity = Drake_Target();
	if (!t)
	{
		// Nobody there: they are dead, and come back, or they are on the roof
		self.velocity = self.velocity * 0.8;
		if (self.dk_mode != DRAKE_ROUND)
			Drake_Mode(DRAKE_ROUND);
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && p.origin_z >= TOWER_TOP - 60)
				Drake_Mode(DRAKE_OFF);
		return;
	}
	out = Drake_Out(t.origin);
	switch (self.dk_mode)
	{
	case DRAKE_ROUND:
		makevectors(vectoangles(out));
		o = t.origin + out * 130 + v_right * (self.dk_side * 260 + ((self.dk_side < 0) ? -90 : 90) + 60 * sin(time * 1.3 + self.dk_side)) + [0, 0, 130 + 24 * sin(time * 2 + self.dk_side * 2)];
		Drake_Fly(o, 420);
		self.angles_y = vectoyaw(t.origin - self.origin);
		if (f == 12 && self.dk_turns % 2 && vlen(o - self.origin) < 260)
		{
			sound(self, CHAN_VOICE, "qdc/whelp.ogg", 1, ATTN_NORM);
			p = Mon_Shoot('30 0 0', t.origin + t.velocity * 0.4, 380, "progs/lavaball.mdl", 11, 0);
			p.scale = 0.6;
			p.effects = EF_DIMLIGHT;
		}
		if (f > 20 + self.dk_side * 6 && vlen(o - self.origin) < 260)
		{
			self.dk_turns += 1;
			Drake_Mode(DRAKE_AIM);
		}
		return;

	case DRAKE_AIM:
		self.velocity = self.velocity * 0.6;
		if (f == 1)
		{
			self.dk_to = t.origin + t.velocity * 0.35;
			Mark(MARK_FIRE, self.dk_to - '0 0 22', 72, 1.1);
			sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 0.8, ATTN_NORM);
		}
		self.angles_y = vectoyaw(self.dk_to - self.origin);
		if (f >= 7)
			Drake_Mode(DRAKE_DIVE);
		return;

	case DRAKE_DIVE:
		self.frame = 68 + f % 12;
		o = self.dk_to + '0 0 14' - self.origin;
		self.velocity = normalize(o) * 760;
		self.angles_y = vectoyaw(o);
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && time > p.bw_next && vlen(p.origin - self.origin) < 70)
			{
				p.bw_next = time + 0.8;
				hit_kind = RES_FIRE;
				BW_Hit(p, 15, 160);
				Fx_Apply(p, self, 3 * Threat_Blow(Threat()), 0, 0, FALSE);
			}
		if (vlen(o) < 80 || f > 12)
		{
			self.velocity = '0 0 0';
			particle(self.origin - '0 0 20', '0 0 2', 235, 30);
			Drake_Mode(DRAKE_LOW);
		}
		return;

	case DRAKE_LOW:
		// It has to get its breath and its height back
		self.velocity = Drake_Out(self.origin) * 40;
		if (f > 14)
			Drake_Mode(DRAKE_ROUND);
		return;
	}
}

void Drake_Pain(entity attacker, float damage)
{
	if (random() < 0.4)
		sound(self, CHAN_VOICE, "qdc/roarhurt.ogg", 0.7, ATTN_NORM);
	if (attacker.classname == "player" && self.dk_mode == DRAKE_ROUND)
		self.enemy = attacker;
}

// It never lies about as a body: there is nothing under it
void Drake_Die(entity attacker, float overkill, float heavy)
{
	sound(self, CHAN_AUTO, "qdc/roarhurt.ogg", 1, ATTN_NORM);
	Mon_Die(attacker, 9999, heavy);
}

void Drake_Spawn(entity p, float n, float elite)
{
	vector out = Drake_Out(p.origin);
	makevectors(vectoangles(out));
	entity e = Mon_Create(MON_SCRAG, p.origin + out * 480 + v_right * (n * 260) + '0 0 420', elite, FALSE);
	setmodel(e, "progs/qdc_dragon.mdl");
	e.scale = elite ? 0.34 : 0.27;
	e.abslight = 0.75;               // against a dark wall, in the rain
	e.qdc_tint = e.colormod = elite ? '1.8 1.3 0.6' : '1.7 0.95 0.75';
	setsize(e, '-30 -30 -20', '30 30 34');
	e.netname = "Storm Drake";
	e.snd_pain = e.snd_die = "qdc/roarhurt.ogg";
	e.m_head = "";
	e.health = e.max_health = e.max_health * 1.2;
	e.solid = SOLID_CORPSE;          // they fly over people, not into them
	e.movetype = MOVETYPE_NOCLIP;
	e.th_pain = Drake_Pain;
	e.th_die = Drake_Die;
	e.think = Drake_Think;
	e.dk_side = n;
	e.dk_turns = floor(random() * 2);
	e.enemy = e.goalentity = p;
	e.nextthink = time + 0.1;
}

// Every so far up, a few of them
void Drake_Watch(entity p)
{
	float i, n = 2 + (party_size > 2);
	if (drake_wave >= DRAKE_WAVES || !Drake_Prey(p) || p.origin_z < 980 + drake_wave * 185)
		return;
	drake_wave += 1;
	n += (drake_wave == DRAKE_WAVES);
	for (i = 0; i < n; i++)
		Drake_Spawn(p, i - (n - 1) / 2, i == 0 && drake_wave == DRAKE_WAVES);
	sound(p, CHAN_AUTO, "qdc/roar.ogg", 0.6, 0.4);
	if (drake_wave == 1)
		Team_Print("Something comes down out of the storm");
}

// Map entity: the middle of the platform on the ground floor
void qdc_towerlift()
{
	precache_model("progs/qdc_dragon.mdl");
	precache_model("progs/lavaball.mdl");
	precache_sound("qdc/wing.ogg");
	precache_sound("qdc/roar.ogg");
	precache_sound("qdc/roarhurt.ogg");
	precache_sound("qdc/whelp.ogg");
	self.classname = "towerlift";
	self.solid = SOLID_NOT;
	tower_lift = self;
	lift_h = lift_v = lift_door = storm_now = storm_want = scene_since = drake_wave = 0;
	self.think = TLift_Think;
	self.nextthink = time + 1.5;
}

// Testing: everybody goes to a part of it
void Tower_Skip(float n)
{
	entity e, nx;
	if (scene_since || boss)
		return;
	if (n == 1)
	{
		if (tower_lift.trap_state > LIFT_READY)
			return;
		for (e = find(world, classname, "enemy"); e; e = nx)
		{
			nx = find(e, classname, "enemy");
			if (Area_At(e.origin) == TOWER_IN)
				Tower_Kill(e);
		}
		for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
			if (e.health > 0 && e.qdc_class)
				Tower_Put(e, tower_lift.origin + [crandom() * 120, crandom() * 100, 0]);
		return;
	}
	tower_lift.trap_state = LIFT_OUT;
	tower_lift.think = SUB_Null;
	tower_lift.nextthink = 0;
	lift_h = lift_v = lift_door = 0;
	storm_want = 0.3;
	Tower_Move("door", FALSE);
	if (n == 3)
		for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
			if (e.health > 0 && e.qdc_class)
				Tower_Put(e, [300 + random() * 100, 250 + crandom() * 60, TOWER_TOP + 26]);
}

float tower_next;
void Tower_Frame()
{
	entity e, nx;
	Crake_Frame();
	storm_now += bound(-frametime * 0.25, storm_want - storm_now, frametime * 0.25);
	for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
	{
		float out = (Area_At(e.origin) == TOWER_OUT);
		e.qdc_lifth = lift_h;
		e.qdc_liftt = lift_at;
		e.qdc_liftv = lift_v;
		e.qdc_liftdoor = lift_door;
		e.qdc_stormstat = out ? rint(storm_now * 50) / 50 : 0;
		e.qdc_scenestat = scene_since;
	}
	if (time < tower_next)
		return;
	tower_next = time + 0.25;
	for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
		Drake_Watch(e);
	// Whoever is thrown over the edge stays down there
	for (e = find(world, classname, "enemy"); e; e = nx)
	{
		nx = find(e, classname, "enemy");
		if (e.health > 0 && !e.crk_mode && e.origin_z < 700 && Area_At(e.origin) == TOWER_OUT && !(e.flags & FL_FLY))
			Tower_Kill(e);
	}
}

// Map entity: the way out, on the roof. Open when it has been used
void Tower_ExitGo()
{
	Team_Print(sprintf("%s\n\nMonsters left behind: %g\n\nBack to the Clints", Level_Name(PLACE_TOWER), enemies_alive));
	te_teleport(leave_by.origin);
	sound(leave_by, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NONE);
	Level_Goto(PLACE_CLINTS, FALSE, 3);
}

void Tower_ExitThink()
{
	float a = time * 4, i;
	self.nextthink = time + 0.1;
	for (i = 0; i < 3; i++)
		particle(self.origin + [cos(a + i * 2.09) * 44, sin(a + i * 2.09) * 44, -18 + random() * 60], '0 0 1', 145, 4);
	if (level_ending)
		return;
	Leave_At(50, Level_Name(PLACE_CLINTS), "", Tower_ExitGo);
}
void Tower_ExitUsed(entity activator)
{
	self.think = Tower_ExitThink;
	self.nextthink = time + 0.1;
	sound(self, CHAN_VOICE, "misc/r_tele1.wav", 1, ATTN_NONE);
}
void qdc_towerexit()
{
	self.classname = "exit";
	self.solid = SOLID_NOT;
	self.used = Tower_ExitUsed;
}
