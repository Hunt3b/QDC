// props.qc
// Things in the world you can break, open, press or pick up:
// crates, urns, exploding barrels, cracked walls hiding secret rooms,
// doors (locked, switched or sealed until a fight is won), switches, keys.
//
// The idea of destructible scenery comes from the QuakeVR mod; this is our
// own code written for an overhead game.

// ---------------------------------------------------------------------------
// Triggering: anything with a "target" uses everything with that "targetname"
// ---------------------------------------------------------------------------
void Use_All(string tn, entity activator)
{
	entity e, nx, oself = self;
	for (e = find(world, targetname, tn); e; e = nx)
	{
		nx = find(e, targetname, tn);
		if (e.used)
		{
			self = e;
			e.used(activator);
		}
	}
	self = oself;
}

void SUB_UseTargets(entity from, entity activator)
{
	if (from.target == "")
		return;
	Use_All(from.target, activator);
}

void Team_Print(string s)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		centerprint(p, s);
}

entity Player_Near(vector org, float r)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && FlatDist(p.origin, org) < r && fabs(p.origin_z - org_z) < 110)
			return p;
	return world;
}

vector Ent_Center(entity e) { return (e.absmin + e.absmax) * 0.5; }

// ---------------------------------------------------------------------------
// Breakables
// ---------------------------------------------------------------------------
#define BRK_CRATE 0
#define BRK_BARREL 1
#define BRK_WALL 2
#define BRK_URN 3

// Chunks of wood, stone or clay that fly off and settle on the floor.
void Debris_Throw(vector org, vector size, float n, vector col, vector dir, float force)
{
	float i;
	for (i = 0; i < n; i++)
	{
		entity g = spawn();
		g.classname = "debris";
		setmodel(g, "progs/lavaball.mdl");
		setsize(g, '-2 -2 -2', '2 2 2');
		setorigin(g, org + [crandom() * size_x * 0.4, crandom() * size_y * 0.4, crandom() * size_z * 0.4]);
		g.modelflags = 0;
		g.effects = EF_NOMODELFLAGS;
		g.scale = 0.18 + random() * 0.3;
		g.colormod = col * (0.7 + random() * 0.5);
		g.skin = 0;
		g.movetype = MOVETYPE_BOUNCE;
		g.solid = SOLID_NOT;
		g.velocity = dir * force * random() + randomvec() * 160 + [0, 0, 120 + random() * 200];
		g.avelocity = randomvec() * 600;
		g.angles = randomvec() * 180;
		g.think = SUB_Remove;
		g.nextthink = time + 5 + random() * 5;
	}
}

void Barrel_Blow()
{
	vector org = Ent_Center(self);
	entity who = self.enemy;
	Debris_Throw(org, '32 32 40', 6, '0.7 0.3 0.2', '0 0 0', 0);
	self.solid = SOLID_NOT;
	setmodel(self, "");
	Explode(org, who, 120, 170, self);
	remove(self);
}

void Break_Die(entity attacker, float overkill, float heavy)
{
	vector org = Ent_Center(self);
	vector sz = self.absmax - self.absmin;
	vector dir = FlatDir(attacker.origin, org);
	self.clickable = FALSE;

	if (self.qdc_kind == BRK_BARREL)
	{
		// A short fuse, so chains of barrels ripple.
		self.enemy = attacker;
		self.colormod = '4 1 0.5';
		self.flash_until = 0;
		sound(self, CHAN_VOICE, "weapons/tink1.wav", 1, ATTN_NORM);
		self.think = Barrel_Blow;
		Think_In(0.25);
		return;
	}
	if (self.qdc_kind == BRK_WALL)
	{
		Debris_Throw(org, sz, 26, '0.8 0.75 0.7', dir, 260);
		te_explosion(org);
		sound(self, CHAN_AUTO, "weapons/r_exp3.wav", 1, ATTN_NORM);
		secrets_found += 1;
		SUB_UseTargets(self, attacker);
		entity p;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			sound(p, CHAN_ITEM, "misc/secret.wav", 1, ATTN_NORM);
		Team_Print("You blasted open a secret room!");
		// Tell the clients so their minimap can draw the room behind it.
		self.qdc_kind = 100;
		setmodel(self, "");
		self.solid = SOLID_NOT;
		self.takedamage = DAMAGE_NO;
		return;
	}

	sound(self, CHAN_AUTO, (self.qdc_kind == BRK_URN) ? "weapons/tink1.wav" : "player/axhit2.wav", 1, ATTN_NORM);
	Debris_Throw(org, sz, 9, (self.qdc_kind == BRK_URN) ? '1.1 0.7 0.45' : '0.9 0.65 0.35', dir, 200);
	particle(org, '0 0 1', 20, 40);
	SUB_UseTargets(self, attacker);
	Loot_CrateDrop([org_x, org_y, self.absmin_z + 16]);
	setmodel(self, "");
	self.solid = SOLID_NOT;
	self.think = SUB_Remove;
	Think_In(0.1);
}

void Break_Pain(entity attacker, float damage)
{
	if (self.qdc_kind == BRK_WALL)
	{
		if (dmg_explosive)
			return;
		// Only explosions open cracked walls. Ordinary hits give it away.
		self.health = self.max_health;
		sound(self, CHAN_AUTO, "weapons/tink1.wav", 1, ATTN_NORM);
		particle(Ent_Center(self), FlatDir(self.origin, attacker.origin), 6, 20);
		if (attacker.classname == "player" && time > self.pain_finished)
		{
			self.pain_finished = time + 4;
			centerprint(attacker, "The wall sounds hollow.\nSomething explosive might open it");
		}
		return;
	}
	sound(self, CHAN_AUTO, "player/axhit2.wav", 0.7, ATTN_NORM);
}

void Break_Think()
{
	Think_In(0.1);
	Flash_Update(self);
}

// Map entity (brush model). qdc_kind picks the type.
void qdc_breakable()
{
	setmodel(self, self.model);
	self.solid = SOLID_BSP;
	self.movetype = MOVETYPE_PUSH;
	self.classname = "breakable";
	self.qdc_solidprop = TRUE;
	self.takedamage = DAMAGE_YES;
	self.clickable = (self.qdc_kind != BRK_WALL);
	self.health = 30;
	if (self.qdc_kind == BRK_BARREL) self.health = 15;
	if (self.qdc_kind == BRK_URN) self.health = 8;
	if (self.qdc_kind == BRK_WALL)
	{
		self.health = 20;
		secrets_total += 1;
	}
	self.max_health = self.health;
	self.th_die = Break_Die;
	self.th_pain = Break_Pain;
	self.think = Break_Think;
	Think_In(0.1 + random() * 0.1);
}

// Darkness filling a secret room until its wall is opened.
void Cover_Used(entity activator) { remove(self); }
void qdc_cover()
{
	setmodel(self, self.model);
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.classname = "cover";
	self.used = Cover_Used;
}

// ---------------------------------------------------------------------------
// Doors sink into the floor and stay open.
// ---------------------------------------------------------------------------
void Door_Slide()
{
	Think_In(0.05);
	self.height += 7;
	setorigin(self, self.qdc_pos - [0, 0, self.height]);
	if (self.height >= self.size_z - 2)
	{
		self.solid = SOLID_NOT;
		setmodel(self, "");
		self.think = SUB_Remove;
		Think_In(0.1);
	}
}

.string plan_mark;            // the letter and place it has on the map (generate.qc)
.float rift_lock;             // which lock this key, switch or rift belongs to
void Plan_Mark(string mark, float on);
void Rift_Wake(float lock);

void Door_Open(entity activator)
{
	if (self.trap_state)
		return;
	Plan_Mark(self.plan_mark, FALSE);
	self.trap_state = 1;
	self.qdc_pos = self.origin;
	self.think = Door_Slide;
	Think_In(0.05);
	sound(self, CHAN_VOICE, "doors/stndr1.wav", 1, ATTN_NORM);
}

vector Mon_FreeSpot(vector o, float r, entity ignore);
void Mon_Alert(entity e, entity target, float spread);
void Group_Check(float group);

// Someone is waiting at a sealed door. Wake whatever guards it, and if they
// can't come (stuck, lost, fell asleep in a corner) bring them here, so that
// the way out can always be won.
void Door_CallGuards(entity p)
{
	float group = self.qdc_group;
	self.count += 1;
	entity e;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
	{
		if (e.qdc_group != group || e.health <= 0)
			continue;
		Mon_Alert(e, p, FALSE);
		if (self.count < 3 || e.qdc_riding)
			continue;
		traceline(p.origin + '0 0 16', Ent_Center(e), MOVE_NOMONSTERS, p);
		if (vlen(e.origin - p.origin) < 500 && (trace_fraction == 1 || trace_ent == e))
			continue;
		vector s = Mon_FreeSpot(p.origin, 150, e);
		if (s == '0 0 0')
			continue;
		te_teleport(e.origin);
		setorigin(e, s);
		e.velocity = '0 0 0';
		te_teleport(s);
	}
	Group_Check(group);
}

void Door_Think()
{
	Think_In(0.15);
	entity p = Player_Near(Ent_Center(self), 100);
	if (!p)
		return;
	if (self.targetname != "" || self.qdc_group)
	{
		if (time > self.pain_finished)
		{
			self.pain_finished = time + 4;
			centerprint(p, self.qdc_group ? "Sealed while its guardians live" : "This door is opened from somewhere else");
			if (self.qdc_group)
				Door_CallGuards(p);
		}
		return;
	}
	if (self.qdc_key && !(team_keys & self.qdc_key))
	{
		if (time > self.pain_finished)
		{
			self.pain_finished = time + 4;
			centerprint(p, (self.qdc_key == 1) ? "You need the silver key" : "You need the gold key");
			sound(self, CHAN_VOICE, "doors/medtry.wav", 1, ATTN_NORM);
		}
		return;
	}
	if (self.qdc_key)
		sound(self, CHAN_ITEM, "doors/meduse.wav", 1, ATTN_NORM);
	Door_Open(p);
}

// Map entity (brush model). qdc_key, targetname or qdc_group decide what opens it.
void qdc_door()
{
	setmodel(self, self.model);
	self.solid = SOLID_BSP;
	self.movetype = MOVETYPE_PUSH;
	self.classname = "door";
	self.used = Door_Open;
	self.think = Door_Think;
	Think_In(0.5);
}

// Called when a monster with a group dies: opens doors sealed by that fight.
void Group_Check(float group)
{
	entity e;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e.qdc_group == group && e.health > 0)
			return;
	for (e = find(world, classname, "monster_waiting"); e; e = find(e, classname, "monster_waiting"))
		if (e.qdc_group == group)
			return;
	entity oself = self;
	for (e = find(world, classname, "door"); e; e = find(e, classname, "door"))
		if (e.qdc_group == group)
		{
			self = e;
			Door_Open(oself);
			Team_Print("A seal breaks...");
			sound(e, CHAN_ITEM, "misc/secret.wav", 1, ATTN_NONE);
		}
	self = oself;
}

// ---------------------------------------------------------------------------
// Switches: walk up to one to press it.
// ---------------------------------------------------------------------------
void Switch_Think()
{
	Think_In(0.1);
	entity p = Player_Near(Ent_Center(self), 72);
	if (!p)
		return;
	self.frame = 1;            // the pressed texture
	self.think = SUB_Null;
	self.nextthink = 0;
	self.trap_state = 1;
	sound(self, CHAN_VOICE, "buttons/switch21.wav", 1, ATTN_NORM);
	particle(Ent_Center(self), '0 0 2', 234, 40);
	Team_Print((self.message != "") ? self.message : "Something opens in the distance");
	SUB_UseTargets(self, p);
	Rift_Wake(self.rift_lock);
}

void qdc_switch()
{
	setmodel(self, self.model);
	self.solid = SOLID_BSP;
	self.movetype = MOVETYPE_PUSH;
	self.classname = "switch";
	self.think = Switch_Think;
	Think_In(0.5);
}

// ---------------------------------------------------------------------------
// Keys are shared by the whole team.
// ---------------------------------------------------------------------------
void Key_Think()
{
	Think_In(0.1);
	self.angles_y = anglemod(time * 90);
	float col = (self.qdc_key == 1) ? 15 : 111;
	particle(self.origin + [crandom() * 16, crandom() * 16, 0], '0 0 2', col, 3);
	entity p = Player_Near(self.origin, 84);
	if (!p)
		return;
	team_keys = team_keys | self.qdc_key;
	sound(p, CHAN_ITEM, "misc/medkey.wav", 1, ATTN_NORM);
	Team_Print((self.qdc_key == 1) ? "The silver key!\nIt opens the silver door" : "The gold key!\nIt opens the gold door");
	SUB_UseTargets(self, p);
	Rift_Wake(self.rift_lock);
	remove(self);
}

void qdc_keyitem()
{
	self.classname = "keyitem";
	setmodel(self, (self.qdc_key == 1) ? "progs/w_s_key.mdl" : "progs/w_g_key.mdl");
	setsize(self, '-16 -16 -24', '16 16 32');
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.scale = 1.4;
	self.effects = EF_DIMLIGHT;
	self.think = Key_Think;
	Think_In(0.5);
}

// ---------------------------------------------------------------------------
// Rifts: two doorways with nothing behind them. They stand unseen until the key
// or switch they belong to is found, and then one leads to the other, so that
// nobody has to walk all the way back.
// ---------------------------------------------------------------------------
.float rift_until;

// Where somebody stepping out of this one stands: in front of it if there is room,
// or else wherever beside it there is, on the same floor.
vector Rift_Landing(entity o, entity p)
{
	float i, d;
	vector to, up = '0 0 28';
	for (d = 74; d > 40; d -= 14)
		for (i = 0; i < 12; i++)
		{
			makevectors([0, o.angles_y + ((i % 2) ? -30 : 30) * ceil(i / 2), 0]);
			to = o.origin + v_forward * d + up;
			makevectors(o.angles);
			if (vlen(to - o.origin - v_forward * 14 - up) < 46)
				continue;                    // it would only send you back
			makevectors([0, o.angles_y + ((i % 2) ? -30 : 30) * ceil(i / 2), 0]);
			tracebox(to, p.mins, p.maxs, to, MOVE_NORMAL, p);
			if (trace_startsolid && trace_ent.classname != "enemy")
				continue;
			tracebox(o.origin + up + v_forward * 8, '-4 -4 -4', '4 4 4', to, MOVE_NOMONSTERS, p);
			if (trace_fraction < 1)
				continue;                    // the other side of a wall
			traceline(to, to - '0 0 60', MOVE_NOMONSTERS, p);
			if (trace_fraction < 1 && Contents_At(trace_endpos + '0 0 3') == CONTENT_EMPTY)
				return to;
		}
	return p.origin;                             // nowhere at all: stay where you are
}

void Rift_Think()
{
	Think_In(0.1);
	float a = random() * 6.283, d = 12 + random() * 14;
	makevectors(self.angles);
	particle(self.origin + v_right * cos(a) * d + v_up * (46 + sin(a) * d * 1.6), v_forward * 2, 44, 3);
	entity p = Player_Near(self.origin + v_forward * 14 + '0 0 28', 40), o, m;
	if (!p)
		return;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0 || vlen(p.origin - self.origin - v_forward * 14 - '0 0 28') > 40 || time < p.rift_until)
			continue;
		for (o = find(world, classname, "rift"); o; o = find(o, classname, "rift"))
			if (o != self && o.rift_lock == self.rift_lock)
				break;
		if (!o)
			return;
		vector to = Rift_Landing(o, p);
		makevectors([0, vectoyaw(to - o.origin), 0]);
		for (m = findradius(to, 60); m; m = m.chain)
			if (m.classname == "enemy" && m.health > 0)
				m.velocity = v_forward * 200 + v_right * crandom() * 250 + '0 0 120';
		te_teleport(p.origin);
		p.rift_until = time + 1.2;
		p.velocity = v_forward * 60;
		setorigin(p, to);
		p.protect_until = max(p.protect_until, time + 1);
		te_teleport(to);
		sound(p, CHAN_AUTO, "misc/r_tele3.wav", 0.8, ATTN_NORM);
		makevectors(self.angles);
	}
}

void Rift_Wake(float lock)
{
	entity e;
	float any = FALSE;
	if (!lock)
		return;
	for (e = find(world, classname, "rift"); e; e = find(e, classname, "rift"))
	{
		if (e.rift_lock != lock || e.trap_state)
			continue;
		e.trap_state = any = TRUE;
		setmodel(e, "progs/qdc_lonedoor.mdl");
		e.colormod = '0.5 1.1 1.4';
		e.effects = EF_DIMLIGHT | EF_BLUE;
		e.think = Rift_Think;
		e.nextthink = time + 0.6;
		te_teleport(e.origin + '0 0 30');
		sound(e, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NORM);
		Plan_Mark(e.plan_mark, TRUE);
	}
	if (any)
		Team_Print("A rift opens beside you,\nback to the door it belongs to");
}

void qdc_rift()
{
	self.classname = "rift";
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
}

// ---------------------------------------------------------------------------
// Scenery that only needs a model: torches and the like.
// ---------------------------------------------------------------------------
void qdc_torch()
{
	setmodel(self, "progs/flame.mdl");
	self.effects = EF_FULLBRIGHT;
}
void qdc_bigflame()
{
	setmodel(self, "progs/flame2.mdl");
	self.frame = 1;
	self.effects = EF_FULLBRIGHT;
	self.pvsflags = PVSF_IGNOREPVS;       // (not makestatic: src/csqc/fire.qc has to know where it is)
	setorigin(self, self.origin);
}

// ---------------------------------------------------------------------------
// Lifts. Stand on one and it takes you to the other floor. It comes back down
// when everybody has got off, so nobody is left behind.
//   height   how far it travels
//   spot     where its top is when it is down
// Made by Gen_Lifts in generate.qc from the brushes in tools/rooms.py.
// ---------------------------------------------------------------------------
#define LIFT_DOWN 0
#define LIFT_RISING 1
#define LIFT_UP 2
#define LIFT_SINKING 3
#define LIFT_SPEED 62
.float lift_used;        // it has just carried someone: they must step off before it goes again

void Lift_Go(float state)
{
	self.trap_state = state;
	self.velocity = [0, 0, (state == LIFT_RISING) ? LIFT_SPEED : -LIFT_SPEED];
	sound(self, CHAN_VOICE, "plats/medplat1.wav", 0.8, ATTN_NORM);
}

void Lift_Think()
{
	Think_In(0.05);
	entity p;
	float riders = 0, under = FALSE;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0)
			continue;
		vector d = p.origin - self.origin;
		if (fabs(d_x) > 84 || fabs(d_y) > 84)
			continue;
		if (p.origin_z + p.mins_z > self.origin_z - 8 && d_z < 70)
		{
			if (fabs(d_x) < 58 && fabs(d_y) < 58)
				riders++;
		}
		else if (p.origin_z + p.mins_z < self.origin_z - 8)
			under = TRUE;
	}

	if (self.trap_state == LIFT_RISING || self.trap_state == LIFT_SINKING)
	{
		float goal = self.qdc_pos_z + ((self.trap_state == LIFT_RISING) ? self.height : 0);
		float left = (goal - self.origin_z) * ((self.trap_state == LIFT_RISING) ? 1 : -1);
		if (left > LIFT_SPEED * 0.05)
			return;
		if (left > 0.1)
		{
			// The last bit, at the speed that ends exactly there
			self.velocity_z = (goal - self.origin_z) / 0.05;
			return;
		}
		self.velocity = '0 0 0';
		self.trap_state = (self.trap_state == LIFT_RISING) ? LIFT_UP : LIFT_DOWN;
		self.lift_used = TRUE;
		self.count = 0;
		self.attack_finished = time + 3;
		sound(self, CHAN_VOICE, "plats/medplat2.wav", 0.8, ATTN_NORM);
		return;
	}

	if (!riders)
	{
		self.lift_used = FALSE;
		self.count = 0;
		if (self.trap_state == LIFT_UP && (time > self.attack_finished || under))
			Lift_Go(LIFT_SINKING);
		return;
	}
	if (self.trap_state == LIFT_UP)
		self.attack_finished = time + 1.5;
	if (self.lift_used)
		return;
	self.count += 0.05;
	if (self.count > 0.35)
		Lift_Go((self.trap_state == LIFT_DOWN) ? LIFT_RISING : LIFT_SINKING);
}

// Something is in the way: go back.
void Lift_Blocked()
{
	if (self.trap_state == LIFT_SINKING)
		Lift_Go(LIFT_RISING);
	else if (self.trap_state == LIFT_RISING)
		Lift_Go(LIFT_SINKING);
}

void qdc_lift()
{
	setmodel(self, self.model);
	self.solid = SOLID_BSP;
	self.movetype = MOVETYPE_PUSH;
	self.classname = "lift";
	self.qdc_pos = self.origin;
	self.blocked = Lift_Blocked;
	self.think = Lift_Think;
	Think_In(0.2 + random() * 0.1);
}
