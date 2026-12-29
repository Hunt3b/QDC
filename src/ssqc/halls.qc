// halls.qc
// The hall is in the fight as well. Every so often, and whenever a third of it is gone,
// the thing in the hall stops trading blows and does something with the whole room:
//
//   the Colossus, the Broodmother and the Carrion Heap go up out of sight and come down
//     on somebody, two or three times. The floor jumps: so should you
//   the Procession goes under the floor and runs at people from below
//   the Watcher turns its light on: get behind a stone
//   the Choir sings, and only by some of the stones can you not hear it
//   the Hanging Tree puts roots out along the floor in every direction
//   the Furnace God goes under, the pit boils over one side of the hall at a time, and
//     then he comes up and breathes out: get behind a pillar
//
// Four stones stand in the hall. They stop light and roots. And whatever comes down on
// one, or runs into one from below, has it fall on its head.

#define GT_NONE 0
#define GT_CROUCH 1
#define GT_UP 2
#define GT_FALL 3
#define GT_REST 4
#define GT_DIG 5
#define GT_AIM 6
#define GT_LANE 7
#define GT_OUT 8
#define GT_GLIDE 9
#define GT_BEAM 10
#define GT_SING 11
#define GT_ROOTS 12
#define GT_SINK 13
#define GT_TIDE 14
#define GT_RISE 15
#define GT_BREATH 16
#define GT_HIGH 1000           // out of the picture
#define GT_DEEP -300
#define GT_LAND 230            // how much of the floor it covers when it comes down

.float gt_mode, gt_at, gt_next, gt_left, gt_told, gt_yaw;
.vector gt_to, gt_dir;

// Where it is safe to stand just now, if it is anywhere (and until when)
#define SAFE_MAX 8
vector hall_safe[SAFE_MAX];
float hall_safen, hall_until;

.float beam_dmg, beam_rate, beam_yaw;
void Gen_As(entity e, void() f);
void Debris_Throw(vector org, vector size, float n, vector tint, vector dir, float kind);
void Trap_Puff(string name, vector o, float n);
void Skill_Ring(vector o, float r, float col, float n);

// ---------------------------------------------------------------------------
// The stones
// ---------------------------------------------------------------------------
void Hall_StoneThink()
{
	self.nextthink = time + 0.05;
	self.count += 1;
	self.angles_x = min(86, self.count * self.count * 1.1);
	if (self.count == 9)
	{
		sound(self, CHAN_BODY, "weapons/r_exp3.wav", 1, ATTN_NONE);
		Debris_Throw(self.origin + '0 0 30', '40 40 30', 14, '0.5 0.5 0.55', '0 0 1', 240);
		Trap_Puff("qdc.dust", self.origin + '0 0 20', 50);
	}
	if (self.count > 40)
		setorigin(self, self.origin - '0 0 1.5');
	if (self.count > 70)
		remove(self);
}

// It goes over, towards whoever is under it
void Hall_StoneFall(entity e, vector to)
{
	e.classname = "hallstone_down";
	e.solid = SOLID_NOT;
	setorigin(e, e.origin);
	e.angles = [0, vectoyaw(FlatDir(e.origin, to)), 0];
	e.count = 0;
	sound(e, CHAN_AUTO, "qdc/rubble.ogg", 1, ATTN_NONE);
	Team_Shake(e.origin, 1500, 0.8);
	e.think = Hall_StoneThink;
	e.nextthink = time + 0.05;
}

entity Hall_StoneNear(vector o, float r)
{
	entity e;
	for (e = find(world, classname, "hallstone"); e; e = find(e, classname, "hallstone"))
		if (FlatDist(e.origin, o) < r)
			return e;
	return world;
}

// Is one of them between these two?
float Hall_Cover(vector a, vector b)
{
	entity e;
	float len = FlatDist(a, b), on;
	vector d = FlatDir(a, b), to, side = [-d_y, d_x, 0];
	for (e = find(world, classname, "hallstone"); e; e = find(e, classname, "hallstone"))
	{
		to = e.origin - a;
		on = to * d;
		if (on > 0 && on < len && fabs(to * side) < 42)
			return TRUE;
	}
	return FALSE;
}

void qdc_hallstone()
{
	precache_sound("qdc/rubble.ogg");
	self.classname = "hallstone";
	setmodel(self, "progs/qdc_monolith.mdl");
	self.scale = 1.7;
	self.solid = SOLID_BBOX;
	self.movetype = MOVETYPE_NONE;
	self.pvsflags = PVSF_IGNOREPVS;
	self.drawflags = 6;
	self.abslight = 0.3;
	setsize(self, '-32 -32 0', '32 32 140');
	setorigin(self, self.origin);
}

// From Gen_Boss
void Hall_Stones(vector pit)
{
	float i;
	entity e;
	for (i = 0; i < 4; i++)
	{
		e = spawn();
		setorigin(e, pit + [((i & 1) ? 7 : -7) * QDC_TILE, ((i & 2) ? 6.5 : -6.5) * QDC_TILE, 0]);
		e.angles = [0, 45 + i * 90, 0];
		Gen_As(e, qdc_hallstone);
	}
}

// ---------------------------------------------------------------------------
// What they have in common
// ---------------------------------------------------------------------------
void Hall_Tell(entity b, string s)
{
	if (!b.gt_told)
		Team_Print(s);
	b.gt_told = TRUE;
}

// Everybody's blow: what it does to a hero is worked out in T_Damage
void Hall_Hit(entity p, float dmg, float knock, float stun)
{
	T_Damage(p, self, dmg, FlatDir(self.origin, p.origin), knock, 0.06, FALSE);
	if (stun)
		Player_Daze(p, stun);
}

void Hall_Touchable(entity b, float on)
{
	entity e;
	b.takedamage = on ? DAMAGE_AIM : DAMAGE_NO;
	b.clickable = on;
	b.solid = !on ? SOLID_NOT : ((b.hz_kind == HZ_FURNACE) ? SOLID_SLIDEBOX : SOLID_CORPSE);
	setorigin(b, b.origin);
	for (e = b.hz_next; e; e = e.hz_next)
		if (e.hz_seg)
		{
			e.takedamage = b.takedamage;
			e.clickable = on;
			e.solid = on ? SOLID_CORPSE : SOLID_NOT;
			setorigin(e, e.origin);
		}
	if (!on)
		Fx_Clear(b);
}

vector Hall_Within(entity b, vector o)
{
	float reach = 9 * QDC_TILE;
	return [bound(b.hz_home_x - reach, o_x, b.hz_home_x + reach), bound(b.hz_home_y - reach, o_y, b.hz_home_y + reach), b.hz_home_z];
}

void Hall_Done(entity b)
{
	b.gt_mode = GT_NONE;
	b.hz_lift = 0;
	b.hz_hop = 0;
	hall_until = 0;
	b.beam = world;
	b.gt_next = time + 36 - b.bs_phase * 4;
	b.bs_next = time + 0.8;
	b.hz_hopnext = max(b.hz_hopnext, time + 6);
}

// A stone has come down on it: it lies there and feels everything
void Hall_Stunned(entity b, entity stone)
{
	entity p = Player_Near(b.origin, 4000);
	Hall_StoneFall(stone, b.origin);
	Hall_Done(b);
	b.gt_next += 6;
	b.bs_mode = BS_SHOCK;
	b.m_f = 0;
	Team_Print("The stone comes down on it");
	sound(b, CHAN_VOICE, "boss1/pain.wav", 1, ATTN_NONE);
	T_Damage(b, p, b.max_health * 0.05, '0 0 0', 0, 0, TRUE);
}

// ---------------------------------------------------------------------------
// Up, and down
// ---------------------------------------------------------------------------
void Hall_Aim(entity b, entity t)
{
	b.gt_to = Hall_Within(b, t.origin + t.velocity * 0.3);
	setorigin(b, b.gt_to);
	b.gt_mode = GT_FALL;
	b.gt_at = time + 1.6;
	Mark(MARK_FIRE, b.gt_to - '0 0 22', GT_LAND, 1.6);
	sound(b, CHAN_VOICE, "demon/djump.wav", 1, ATTN_NONE);
}

void Hall_Jump(entity b, entity t)
{
	entity st;
	float left = b.gt_at - time;
	switch (b.gt_mode)
	{
	case GT_CROUCH:
		if (left > 0)
			return;
		Hall_Touchable(b, FALSE);
		b.gt_mode = GT_UP;
		b.gt_at = time + 0.8;
		Skill_Ring(b.origin, 260, 100, 30);
		sound(b, CHAN_BODY, "weapons/r_exp3.wav", 0.8, ATTN_NONE);
		return;
	case GT_UP:
		b.hz_lift = GT_HIGH * pow(bound(0, 1 - left / 0.8, 1), 2);
		if (left <= 0)
			Hall_Aim(b, t);
		return;
	case GT_FALL:
		b.hz_lift = GT_HIGH * bound(0, left / 0.35, 1);
		if (left > 0)
			return;
		b.hz_lift = 0;
		Hall_Touchable(b, TRUE);
		te_explosion(b.origin);
		if (b.hz_kind == HZ_HEAP)
			for (left = 0; left < 7; left++)
				Patch_Leave(b, b.origin + [cos(left * 0.9) * 190, sin(left * 0.9) * 190, 0], 0, 6, 5);
		Stomp_Under(b, b.origin, 26, GT_LAND, 1.2, 480);
		st = Hall_StoneNear(b.origin, 190);
		if (st)
		{
			Hall_Stunned(b, st);
			return;
		}
		Stomp(b, b.origin, 13, 860, 1.2);
		b.gt_left -= 1;
		b.gt_mode = GT_REST;
		b.gt_at = time + ((b.gt_left > 0) ? 1.7 : 2);
		return;
	case GT_REST:
		if (left > 0)
			return;
		if (b.gt_left <= 0)
		{
			Hall_Done(b);
			return;
		}
		Hall_Touchable(b, FALSE);
		b.gt_mode = GT_UP;
		b.gt_at = time + 0.8;
	}
}

// ---------------------------------------------------------------------------
// Under the floor
// ---------------------------------------------------------------------------
void Hall_Lane(entity b, entity t)
{
	float i, far;
	vector o;
	b.gt_dir = FlatDir(b.origin, t.origin + t.velocity * 0.3);
	if (FlatDist(b.origin, t.origin) < 160)
		b.gt_dir = FlatDir(b.origin, b.hz_home + [crandom() * 200, crandom() * 200, 0]);
	far = min(1500, FlatDist(b.origin, t.origin) + 420);
	b.gt_to = Hall_Within(b, b.origin + b.gt_dir * far);
	b.gt_dir = FlatDir(b.origin, b.gt_to);
	far = FlatDist(b.origin, b.gt_to);
	for (i = 60; i < far; i += 125)
	{
		o = b.origin + b.gt_dir * i;
		Mark(MARK_FIRE, [o_x, o_y, b.hz_home_z - 22], 78, 1 + i / 1000);
	}
	b.gt_mode = GT_LANE;
	b.gt_at = time + 1;
	sound(b, CHAN_VOICE, "boss1/out1.wav", 0.8, ATTN_NONE);
}

void Hall_Burrow(entity b, entity t)
{
	entity p, st;
	float left = b.gt_at - time;
	switch (b.gt_mode)
	{
	case GT_DIG:
		b.hz_lift = GT_DEEP * bound(0, 1 - left / 0.9, 1);
		if (b.m_f % 4 == 0)
			particle(b.origin - '0 0 16', '0 0 5', 100, 60);
		if (left <= 0)
			Hall_Lane(b, t);
		return;
	case GT_LANE:
		if (left > 0)
			return;
		setorigin(b, b.origin + b.gt_dir * 50);
		b.angles_y = vectoyaw(b.gt_dir);
		particle(b.origin - '0 0 16', '0 0 9', 100, 60);
		particle(b.origin - '0 0 16', '0 0 6', 234, 20);
		if (b.m_f % 3 == 0)
			Debris_Throw(b.origin, '30 30 10', 3, '0.5 0.45 0.4', '0 0 220', 0);
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && p.takedamage && time > p.bw_next && FlatDist(p.origin, b.origin) < 82)
			{
				p.bw_next = time + 1.2;
				Hall_Hit(p, 26, 340, 0);
			}
		st = Hall_StoneNear(b.origin, 70);
		if (st)
		{
			b.hz_lift = 0;
			setorigin(b, Hall_Within(b, b.origin - b.gt_dir * 60));
			Hall_Touchable(b, TRUE);
			Hall_Stunned(b, st);
			return;
		}
		if ((b.gt_to - b.origin) * b.gt_dir > 0)
			return;
		b.gt_left -= 1;
		if (b.gt_left > 0)
		{
			Hall_Lane(b, t);
			return;
		}
		b.gt_mode = GT_OUT;
		b.gt_at = time + 1.1;
		Mark(MARK_FIRE, b.origin - '0 0 22', 200, 1.1);
		return;
	case GT_OUT:
		b.hz_lift = GT_DEEP * bound(0, left / 0.4, 1);
		if (left > 0)
			return;
		Hall_Touchable(b, TRUE);
		Stomp_Under(b, b.origin, 24, 200, 1.2, 480);
		Stomp(b, b.origin, 13, 760, 1.2);
		te_explosion(b.origin);
		Hall_Done(b);
	}
}

// ---------------------------------------------------------------------------
// The light
// ---------------------------------------------------------------------------
void Hall_Light(entity b, entity t)
{
	float left = b.gt_at - time;
	if (b.gt_mode == GT_GLIDE)
	{
		if (FlatDist(b.origin, b.hz_home) > 12)
			setorigin(b, b.origin + FlatDir(b.origin, b.hz_home) * min(11, FlatDist(b.origin, b.hz_home)));
		else if (!b.gt_left)
		{
			// It starts pointing away from you
			b.gt_left = 1;
			b.gt_at = time + 1.6;
			Beam_Make(b, 14, 2, 1150, 0, 0, 0).beam_yaw = vectoyaw(FlatDir(b.origin, t.origin)) + 90;
			sound(b, CHAN_VOICE, "qdc/beam.ogg", 1, ATTN_NONE);
			return;
		}
		if (!b.gt_left || left > 0)
			return;
		b.gt_mode = GT_BEAM;
		b.gt_at = time + 7.5 + b.bs_phase;
		b.beam.beam_dmg = 14;
		b.beam.beam_rate = ((random() < 0.5) ? 1 : -1) * (24 + b.bs_phase * 5);
		return;
	}
	b.angles_y = b.beam.beam_yaw;
	if (b.gt_left == 1 && left < 4)
	{
		b.gt_left = 2;
		b.beam.beam_rate = -b.beam.beam_rate;        // and back
	}
	if (left <= 0)
		Hall_Done(b);
}

// ---------------------------------------------------------------------------
// The song
// ---------------------------------------------------------------------------
#define SONG_SAFE 135
void Hall_Verse(entity b)
{
	entity e;
	float n = 0, skip, i = 0;
	for (e = find(world, classname, "hallstone"); e; e = find(e, classname, "hallstone"))
		n++;
	skip = (n > 2) ? floor(random() * n) : -1;          // not by all of them
	hall_safen = 0;
	for (e = find(world, classname, "hallstone"); e; e = find(e, classname, "hallstone"))
		if (i++ != skip)
			hall_safe[hall_safen++] = [e.origin_x, e.origin_y, b.hz_home_z];
	while (hall_safen < 2)
		hall_safe[hall_safen++] = b.hz_home + [(hall_safen ? 1 : -1) * 420, crandom() * 420, 0];
	hall_until = b.gt_at = time + 3.4;
	for (i = 0; i < hall_safen; i++)
		Mark(MARK_GOOD, hall_safe[i] - '0 0 22', SONG_SAFE, 3.4);
	sound(b, CHAN_VOICE, "qdc/bell.ogg", 1, ATTN_NONE);
}

void Hall_Sing(entity b, entity t)
{
	entity p;
	float i, ok, left = b.gt_at - time;
	if (b.m_f % 6 == 0 && left > 0)
		Skill_Ring(b.origin, 150 + (3.4 - left) * 190, 225, 34);
	if (left > 0)
		return;
	sound(b, CHAN_VOICE, "shalrath/sight.wav", 1, ATTN_NONE);
	Team_Shake(b.origin, 2000, 1);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0 || !p.takedamage)
			continue;
		ok = FALSE;
		for (i = 0; i < hall_safen; i++)
			if (FlatDist(p.origin, hall_safe[i]) < SONG_SAFE + 12)
				ok = TRUE;
		particle(p.origin, '0 0 3', ok ? 56 : 225, 50);
		if (!ok)
			Hall_Hit(p, 34, 200, 1.1);
	}
	b.gt_left -= 1;
	if (b.gt_left > 0)
		Hall_Verse(b);
	else
		Hall_Done(b);
}

// ---------------------------------------------------------------------------
// The roots
// ---------------------------------------------------------------------------
void Hall_RootUp()
{
	self.nextthink = time + 0.05;
	self.count += 1;
	self.frame = self.count % 16;
	setorigin(self, self.gt_to + [0, 0, -90 + min(self.count, 5) * 18 - max(0, self.count - 14) * 12]);
	if (self.count > 22)
		remove(self);
}

float Hall_RootEnd(entity b, vector d)        // how far it gets
{
	float i;
	for (i = 100; i < 1050; i += 50)
	{
		vector o = b.origin + d * i;
		if (Hall_StoneNear(o, 44) || fabs(o_x - b.hz_home_x) > 12.4 * QDC_TILE || fabs(o_y - b.hz_home_y) > 12.4 * QDC_TILE)
			return i;
	}
	return i;
}

float Hall_RootCount(entity b) { return 5 + b.bs_phase; }
void Hall_RootMarks(entity b)
{
	float i, j, n = Hall_RootCount(b), far;
	for (i = 0; i < n; i++)
	{
		makevectors([0, b.gt_yaw + i * 360 / n, 0]);
		vector d = v_forward;
		far = Hall_RootEnd(b, d);
		for (j = 130; j < far; j += 115)
			Mark(MARK_FIRE, [b.origin_x + d_x * j, b.origin_y + d_y * j, b.hz_home_z - 22], 54, 1.5);
	}
	b.gt_at = time + 1.5;
	sound(b, CHAN_VOICE, self.snd_sight, 0.9, ATTN_NONE);
}

void Hall_Roots(entity b, entity t)
{
	entity p, e;
	float i, j, n = Hall_RootCount(b), far, on;
	vector to;
	if (time < b.gt_at)
		return;
	sound(b, CHAN_WEAPON, "weapons/r_exp3.wav", 1, ATTN_NONE);
	Team_Shake(b.origin, 1500, 0.6);
	for (i = 0; i < n; i++)
	{
		makevectors([0, b.gt_yaw + i * 360 / n, 0]);
		vector d = v_forward, side = v_right;
		far = Hall_RootEnd(b, d);
		for (j = 130; j < far; j += 175)
		{
			e = spawn();
			e.solid = SOLID_NOT;
			e.movetype = MOVETYPE_NONE;
			setmodel(e, "progs/qdc_tentacle.mdl");
			e.pvsflags = PVSF_IGNOREPVS;
			e.colormod = '0.7 0.5 0.4';
			e.gt_to = [b.origin_x + d_x * j, b.origin_y + d_y * j, b.hz_home_z - 24];
			setorigin(e, e.gt_to - '0 0 90');
			e.angles = [10, random() * 360, 0];
			e.scale = 0.7;
			e.think = Hall_RootUp;
			e.nextthink = time + 0.05 + j / 4000;
			particle(e.gt_to + '0 0 6', '0 0 6', 100, 24);
		}
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		{
			to = p.origin - b.origin;
			on = to * d;
			if (p.health > 0 && p.takedamage && time > p.bw_next && on > 40 && on < far + 20 && fabs(to * side) < 54)
			{
				p.bw_next = time + 0.5;
				Hall_Hit(p, 24, 0, 1.2);
			}
		}
	}
	b.gt_left -= 1;
	if (b.gt_left <= 0)
	{
		Hall_Done(b);
		return;
	}
	b.gt_yaw += 180 / n;             // between the last ones
	Hall_RootMarks(b);
}

// ---------------------------------------------------------------------------
// The Furnace God
// ---------------------------------------------------------------------------
#define TIDE_SECS 2.4
float Hall_Floor(vector o)
{
	float c = Grid_AtPoint(o);
	return c != '#' && c != '~' && c != 'O';
}

void Hall_Tide(entity b)
{
	float x, y, dx, dy;
	vector o;
	b.gt_mode = GT_TIDE;
	b.gt_at = time + TIDE_SECS;
	for (y = -11.5; y <= 11.6; y += 2.3)
		for (x = -11.5; x <= 11.6; x += 2.3)
		{
			o = [x * QDC_TILE, y * QDC_TILE, 0];
			dx = fabs(x);
			dy = fabs(y);
			if (o * b.gt_dir < 60 || (dx < 4 && dy < 4))
				continue;
			o = b.hz_home + o;
			if (Hall_Floor(o))
				Mark(MARK_FIRE, o - '0 0 22', 86, TIDE_SECS);
		}
	sound(b, CHAN_VOICE, "boss1/out1.wav", 1, ATTN_NONE);
}

void Hall_Breath(entity b)
{
	// The pillars of the "boss" room (tools/rooms.py), and behind each a place to stand
	float i;
	vector o, d;
	hall_safen = 0;
	for (i = 0; i < 4; i++)
	{
		o = b.hz_home + [((i & 1) ? 4.5 : -7.5) * QDC_TILE, ((i & 2) ? 8.5 : -7.5) * QDC_TILE, 0];
		d = FlatDir(b.hz_home, o);
		o = o + d * 92;
		traceline(b.hz_home + '0 0 20', o, MOVE_NOMONSTERS, b);
		if (trace_fraction == 1)
			continue;
		hall_safe[hall_safen++] = o;
		Mark(MARK_GOOD, o - '0 0 22', 62, 3.2);
	}
	hall_until = b.gt_at = time + 3.2;
	b.gt_mode = GT_BREATH;
	sound(b, CHAN_VOICE, "qdc/roarhurt.ogg", 1, ATTN_NONE);
	Team_Print("He breathes in\n\nget behind a pillar");
}

// From Boss_Think. TRUE while he is at it
float Furnace_Turn(entity b, entity t)
{
	entity p;
	float left = b.gt_at - time, i, a;
	vector o;
	if (!b.gt_mode)
	{
		if (!t || time < b.gt_next || b.bs_mode != BS_IDLE)
			return FALSE;
		b.gt_mode = GT_SINK;
		b.gt_at = time + 1.2;
		b.gt_left = 1 + b.bs_phase;
		a = floor(random() * 4) * 90;
		b.gt_dir = [rint(cos(a * M_PI / 180)), rint(sin(a * M_PI / 180)), 0];
		Hall_Touchable(b, FALSE);
		te_lavasplash(b.origin);
		sound(b, CHAN_VOICE, "boss1/sight1.wav", 1, ATTN_NONE);
		Hall_Tell(b, "He goes under\n\nand the pit starts to rise");
		return TRUE;
	}
	switch (b.gt_mode)
	{
	case GT_SINK:
		b.frame = 17 + (b.m_f % 31);
		setorigin(b, b.gt_home - [0, 0, 330 * bound(0, 1 - left / 1.2, 1)]);
		if (left <= 0)
			Hall_Tide(b);
		return TRUE;
	case GT_TIDE:
		if (b.m_f % 3 == 0)
			te_lavasplash(b.hz_home + b.gt_dir * 150);
		if (left > 0)
			return TRUE;
		sound(b, CHAN_WEAPON, "qdc/breath.ogg", 1, ATTN_NONE);
		Team_Shake(b.hz_home, 2000, 0.7);
		for (i = 0; i < 26; i++)
		{
			o = b.hz_home + [crandom() * 780, crandom() * 780, 0];
			if ((o - b.hz_home) * b.gt_dir > 60 && Hall_Floor(o))
			{
				particle(o - '0 0 10', '0 0 9', 234, 90);
				Patch_Leave(b, o, 5, 0, 2.2);
			}
		}
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && p.takedamage && (p.origin - b.hz_home) * b.gt_dir > 40)
			{
				Hit_Elements(6, 0, 0, FALSE);
				Hall_Hit(p, 32, 160, 0);
				Hit_Clear();
			}
		b.gt_left -= 1;
		if (b.gt_left > 0)
		{
			// The other side, or round the corner
			b.gt_dir = (random() < 0.6) ? b.gt_dir * -1 : [-b.gt_dir_y, b.gt_dir_x, 0];
			Hall_Tide(b);
			return TRUE;
		}
		b.gt_mode = GT_RISE;
		b.gt_at = time + 1.2;
		return TRUE;
	case GT_RISE:
		setorigin(b, b.gt_home - [0, 0, 330 * bound(0, left / 1.2, 1)]);
		b.frame = min(16, floor((1.2 - left) * 13));
		if (left > 0)
			return TRUE;
		setorigin(b, b.gt_home);
		Hall_Touchable(b, TRUE);
		te_lavasplash(b.origin);
		Hall_Breath(b);
		return TRUE;
	case GT_BREATH:
		b.frame = 17 + (b.m_f % 31);
		o = randomvec() * 260;
		particle(b.hz_home + '0 0 90' + o, o * -0.06, 234, 40);
		if (left > 0)
			return TRUE;
		sound(b, CHAN_WEAPON, "qdc/breath.ogg", 1, ATTN_NONE);
		sound(b, CHAN_VOICE, "boss1/sight1.wav", 1, ATTN_NONE);
		Team_Shake(b.hz_home, 2000, 1);
		for (i = 0; i < 24; i++)
		{
			a = i * 0.2618;
			o = [cos(a), sin(a), 0];
			Puff(b, b.hz_home + o * 230 + '0 0 20', o * 760, 0, 0, 0.8, 1.1);
		}
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		{
			if (p.health <= 0 || !p.takedamage)
				continue;
			traceline(b.hz_home + '0 0 20', p.origin, MOVE_NOMONSTERS, b);
			if (trace_fraction < 1)
				continue;
			Hit_Elements(7, 0, 0, FALSE);
			Hall_Hit(p, 40, 420, 0);
			Hit_Clear();
		}
		Hall_Done(b);
		return TRUE;
	}
	return FALSE;
}

// ---------------------------------------------------------------------------
// From Horror_Think. TRUE while it is at it
// ---------------------------------------------------------------------------
float Hall_Turn(entity b, entity t)
{
	if (!b.gt_mode)
	{
		if (!t || time < b.gt_next || b.hz_hop || b.stomp_at)
			return FALSE;
		b.gt_left = 1 + b.bs_phase - (b.bs_phase == 3);
		if (b.hz_small)
			b.gt_left = min(2, b.gt_left);
		sound(b, CHAN_VOICE, "qdc/roarhurt.ogg", 1, ATTN_NONE);
		Skill_Ring(b.origin, 220, 73, 26);
		switch (b.hz_kind)
		{
		case HZ_SNAKE:
			b.gt_mode = GT_DIG;
			b.gt_at = time + 0.9;
			b.gt_left += 1;
			Hall_Touchable(b, FALSE);
			Hall_Tell(b, "It goes under\n\nIt can't see the stones from down there");
			break;
		case HZ_WATCHER:
			b.gt_mode = GT_GLIDE;
			b.gt_left = 0;
			Hall_Tell(b, "It opens all the way\n\nget behind a stone");
			break;
		case HZ_CHOIR:
			b.gt_mode = GT_SING;
			Hall_Verse(b);
			Hall_Tell(b, "It draws breath to sing\n\nSome of the stones aren't listening");
			break;
		case HZ_TREE:
			b.gt_mode = GT_ROOTS;
			b.gt_left += 1;
			b.gt_yaw = random() * 360;
			Hall_RootMarks(b);
			Hall_Tell(b, "The floor creaks\n\nstand between the roots, or behind a stone");
			break;
		default:
			b.gt_mode = GT_CROUCH;
			b.gt_at = time + 1;
			Hall_Tell(b, "It looks up\n\nWherever it comes down, a stone would be a good place for it");
		}
		return TRUE;
	}
	if (!t)
	{
		// Nobody left to do it to. It must not stay up there
		Hall_Touchable(b, TRUE);
		Hall_Done(b);
		return FALSE;
	}
	switch (b.hz_kind)
	{
	case HZ_SNAKE: Hall_Burrow(b, t); break;
	case HZ_WATCHER: Hall_Light(b, t); break;
	case HZ_CHOIR: Hall_Sing(b, t); break;
	case HZ_TREE: Hall_Roots(b, t); break;
	default: Hall_Jump(b, t);
	}
	return TRUE;
}
