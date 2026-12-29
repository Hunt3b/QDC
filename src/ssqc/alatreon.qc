// alatreon.qc
// Alatreon: a ranger in a green hood, who belongs to no town and keeps to no road.
// Now and then he is somewhere in the open country, taking arrows out and putting
// them back. He shoots at what comes near, gives away what he has "found", and can
// be asked things (14 in src/csqc/lore.qc). The model is tools/make_folk.py.

var float autocvar_qdc_alatreon = 0.1;     // how often he is about, from 0 to 1 (2: always, and already standing somewhere)

#define AR_SIGHT 620
#define AR_FULL 44          // the bow is drawn
.float ar_f;               // where he is in taking an arrow out, drawing it, and putting it back
.float ar_met, ar_bad;

string Archer_Line(float n)
{
	switch (n % 16)
	{
	case 0: return "Hold still. No, it's all right, it was behind you, and it isn't any more.";
	case 1: return "Alatreon. You'll have heard of me. No? Good. Keep it that way if anybody in a hat asks.";
	case 2: return "There was a toll on that bridge. There isn't now. There isn't a bridge now either, but it was the principle.";
	case 3: return "I had a map. I gave it to a boy who was lost. Then we were both better off, in a way.";
	case 4:
		if (place_num == PLACE_RIME) return "They asked me to leave my bow at the door. I left the door open instead. We compromised on shouting.";
		if (place_num == PLACE_CLINTS) return "They've taken a vow of silence. I've told them all about it. I don't believe I've ever been listened to so well.";
		if (place_num == PLACE_ASH) return "I shot at the dragon. It looked at me the way you'd look at a child with a spoon. I waved.";
		if (place_num == PLACE_WOODS) return "I like these woods. They don't like me. That's all right, I can like enough for two.";
		if (place_num == PLACE_FELL) return "Good wind up here. An arrow goes for miles. I've lost eleven, and I regret none of them.";
		return "Lovely fields. Shame about what's walking in them. Left a bit. Your left.";
	case 5: return "Out, nock, draw, breathe. And back. People ask why I don't stop. People have been eaten asking.";
	case 6: return "I never rob anybody poor. It isn't virtue. They've simply got nothing worth the walk.";
	case 7: return "A law's only somebody's opinion with a door that locks. I've met some very nice opinions. I've met a lot of doors.";
	case 8: return "If you see a goose, I was never here. If it's a grey one, tell it I'm sorry.";
	case 9: return "You're bleeding a bit. So's everyone. Walk it off, and then come back and shoot whoever did it.";
	case 10: return "I let a tax collector go this morning. I kept the taxes. Six villages had a very good breakfast.";
	case 11: return "Shh. Listen. Hear that? Nor do I. That's how you know it's a big one.";
	case 12: return "I was told that one of us has to be sensible. I looked round, and I was on my own, so it lapsed.";
	case 13: return "Somebody has to be on the side of whoever's losing. It keeps you fit.";
	case 14: return "I can put an arrow through a ring at two hundred paces. I'm not allowed at any more weddings.";
	}
	return "Off already? Mind how you go. Or don't! Go beautifully, and I'll mind it from here.";
}

string Archer_Gift(float n)
{
	switch (n % 4)
	{
	case 0: return "Here. A baron gave it to me. He was asleep, but I could tell that he wanted to.";
	case 1: return "Take this. It fell off a cart. I may have been standing on the cart.";
	case 2: return "You look as if you need this more than the quartermaster does. He has a whole locked room of them. Had.";
	}
	return "A present! Don't thank me. Truly, don't, not by name, and not in front of a magistrate.";
}

// In the middle of a fight, which is when he likes to talk
string Archer_Badly(float n)
{
	switch (n % 12)
	{
	case 0: return "Hello! Is this a bad time?";
	case 1: return "Don't mind me. You're doing very well. Duck.";
	case 2: return "I was just passing. Are all of these yours?";
	case 3: return "I'd have come sooner, but you looked as if you had it in hand. You don't, do you?";
	case 4: return "While I've got you: do you know anybody who wants a goose?";
	case 5: return "That one's got a friend behind it. Lovely to see people with friends.";
	case 6: return "Lean left! Your other left. Never mind, I've gone round you.";
	case 7: return "I make it a rule never to interfere. I also make it a rule to break one rule a day.";
	case 8: return "Remind me to tell you about the cheese. Not now. Unless now is good?";
	case 9: return "Oh, that looked as if it hurt. Did it hurt? You've gone a funny colour.";
	case 10: return "I'll take the ugly one! ...You'll have to be more specific, Alatreon. They're all the ugly one.";
	}
	return "No, no, you finish what you're doing. I'll just stand here and be helpful.";
}

entity Archer_Mark()
{
	entity e, best = world;
	float d, near = AR_SIGHT;
	if (!Player_Near(self.origin, 1000))
		return world;
	for (e = findradius(self.origin, AR_SIGHT); e; e = e.chain)
	{
		if (e.classname != "enemy" || e.health <= 0 || !e.takedamage || e == boss)
			continue;
		d = FlatDist(e.origin, self.origin);
		if (d >= near)
			continue;
		traceline(self.origin + '0 0 16', e.origin, MOVE_NOMONSTERS, self);
		if (trace_fraction < 1)
			continue;
		best = e;
		near = d;
	}
	return best;
}

void Archer_Hits()
{
	entity e = self.enemy;
	if (e && !wasfreed(e) && e.classname == "enemy" && e.health > 1 && e.takedamage && vlen(e.origin - self.origin) < 90)
	{
		// (it hurts, and it is never what kills: the kill is somebody else's to have)
		float dmg = min(11 * Threat_Health(Threat()), e.health * 0.6);
		T_Damage(e, self.owner, dmg, FlatDir(self.owner.origin, e.origin), 40, 0, FALSE);
	}
	remove(self);
}

void Archer_Loose(entity at)
{
	entity b = spawn();
	vector org = self.origin + '0 0 18' + FlatDir(self.origin, at.origin) * 20;
	vector d = at.origin + '0 0 6' - org;
	setmodel(b, "progs/qdc_bolt.mdl");
	setorigin(b, org);
	b.solid = SOLID_NOT;
	b.movetype = MOVETYPE_NOCLIP;
	b.drawflags = 6;
	b.abslight = 0.7;
	b.owner = self;
	b.enemy = at;
	b.velocity = normalize(d) * 760;
	b.angles = vectoangles(d);
	b.think = Archer_Hits;
	b.nextthink = time + max(0.05, vlen(d) / 760);
	sound(self, CHAN_WEAPON, strcat("qdc/bow", ftos(1 + floor(random() * 2.99)), ".ogg"), 0.6, ATTN_NORM);
}

void Archer_Turn(vector to)
{
	self.ideal_yaw = vectoyaw(to - self.origin);
	self.yaw_speed = 26;
	changeyaw();
}

// Somebody spoke to him. The second thing he says to anybody comes with a present.
string Archer_Next(entity p)
{
	string s = Archer_Line(self.fk_say);
	self.fk_say += 1;
	if (Tavern_In(self.origin))
		return Tavern_Archer(self.fk_say);       // (nothing falls off a cart in there: it would be missed)
	self.ar_met += 1;
	if (self.ar_met == 2)
	{
		s = Archer_Gift(floor(random() * 4));
		if (random() < 0.5)
			Loot_Spawn(LOOT_POTION, self.origin + FlatDir(self.origin, p.origin) * 40, 1);
		else
			Loot_Spawn(LOOT_GOLD, self.origin + FlatDir(self.origin, p.origin) * 40, 40 + floor(random() * 50));
	}
	return s;
}

void Archer_Think()
{
	self.nextthink = time + 0.1;
	self.m_f += 1;
	if (Folk_Listen())
	{
		self.frame = 16 + self.m_f % 8;
		changeyaw();
		self.fk_until = self.ar_f = 0;
		self.fk_next = time + 6;
		return;
	}
	entity foe = Archer_Mark(), p = Player_Near(self.origin, 130);
	if (foe && time > self.fk_next && Player_Near(self.origin, 480))
	{
		string b = Archer_Badly(self.ar_bad);
		self.ar_bad += 1;
		self.fk_next = time + 9 + random() * 5;
		Say_At(self, "Alatreon", b, 2.4 + strlen(b) * 0.045);
	}
	// Out, onto the string, back, and then either away with it or home again
	if (foe)
		Archer_Turn(foe.origin);
	else if (p)
		Archer_Turn(p.origin);
	if (!foe && time < self.fk_until && self.ar_f <= 0)
	{
		self.frame = 16 + self.m_f % 8;
		return;
	}
	if (self.ar_f >= 24 + 100)       // the string let go
	{
		self.ar_f += 1;
		self.frame = self.ar_f - 100;
		if (self.ar_f >= 147)
			self.ar_f = 24;
		return;
	}
	if (self.ar_f > 0)
	{
		self.ar_f += 1;
		if (self.ar_f == AR_FULL && foe)
		{
			Archer_Loose(foe);
			self.ar_f = 145;
			self.frame = 45;
			return;
		}
		if (self.ar_f <= AR_FULL)
			self.frame = self.ar_f;
		else
			self.frame = max(24, AR_FULL * 2 + 5 - self.ar_f);       // (held for a breath, and back the way it came)
		if (self.frame > AR_FULL)
			self.frame = AR_FULL;
		if (self.ar_f >= AR_FULL * 2 + 5 - 24)
		{
			self.ar_f = 0;
			self.fk_walk = time + 1 + random() * 2.5;
		}
		return;
	}
	if (foe || time > self.fk_walk)
	{
		self.ar_f = 24;
		self.frame = 24;
		if (!foe && !p && random() < 0.6)
			self.ideal_yaw = random() * 360;
		return;
	}
	if (!p)
		changeyaw();
	self.frame = floor(self.m_f / 2) % 8;
}

entity Archer_Make(vector org)
{
	entity e = spawn();
	setmodel(e, "progs/qdc_archer.mdl");
	setsize(e, VEC_HULL_MIN, VEC_HULL_MAX);
	setorigin(e, org);
	e.classname = "townsfolk";
	e.qdc_kind = FOLK_ARCHER;
	e.solid = SOLID_TRIGGER;            // you can push past him
	e.movetype = MOVETYPE_STEP;
	e.pvsflags = PVSF_IGNOREPVS;
	e.drawflags = 6;
	e.abslight = 0.35;
	e.angles_y = e.ideal_yaw = 270;
	e.fk_home = org;
	e.fk_say = floor(random() * 16);
	e.ar_bad = floor(random() * 12);
	e.fk_next = time + 2;
	e.think = Archer_Think;
	e.nextthink = time + 0.2;
	dprint(sprintf("Alatreon at %v\n", org));
	return e;
}

// Somewhere open, off the road but not far from trouble
void Archer_Place()
{
	float i;
	entity e;
	for (i = 0; i < 900; i++)
	{
		vector o;
		o_x = world.absmin_x + 420 + random() * (world.absmax_x - world.absmin_x - 840);
		o_y = world.absmin_y + 420 + random() * (world.absmax_y - world.absmin_y - 840);
		o_z = 170;
		traceline(o, o - '0 0 220', MOVE_NOMONSTERS, world);
		if (trace_startsolid || trace_fraction == 1 || trace_plane_normal_z < 0.9 || Contents_At(trace_endpos + '0 0 3') != CONTENT_EMPTY)
			continue;
		o = trace_endpos + '0 0 25';
		tracebox(o, '-40 -40 -20', '40 40 40', o, MOVE_NORMAL, world);
		if (trace_startsolid || trace_allsolid)
			continue;
		float busy = FALSE, near = FALSE;
		for (e = findradius(o, 1000); e; e = e.chain)
		{
			float d = vlen(e.origin - o);
			if (e.classname == "enemy" || e.classname == "monster_waiting")
			{
				near = TRUE;
				if (d < 260)
					busy = TRUE;
			}
			if (d < 420 && (e.classname == "way" || e.classname == "arrive" || e.classname == "askspot" || e.classname == "vendor" || e.classname == "townsfolk" || e.classname == "checkpoint" || e.classname == "scrawl"))
				busy = TRUE;
		}
		if (busy || !near)
			continue;
		Archer_Make(o);
		return;
	}
}

float Archer_Country()
{
	// (in Hallowmere he is in the Goose & Gallows, where he isn't allowed)
	return place_num == PLACE_WOODS || place_num == PLACE_FELL || place_num == PLACE_RIME || place_num == PLACE_ASH || place_num == PLACE_CLINTS;
}

float ar_drawn;             // 1: about, and waiting for a bad moment. 2: come, or not coming

// The worst possible moment: somebody hurt with a crowd round them, or a great crowd
void Archer_TurnUp()
{
	entity p, e;
	float n, i;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (!p.qdc_class || p.health <= 0)
			continue;
		n = 0;
		for (e = findradius(p.origin, 460); e; e = e.chain)
			if (e.classname == "enemy" && e.health > 0 && e.enemy)
				n++;
		if (n < ((p.health < p.max_health * 0.6) ? 3 : 7))
			continue;
		for (i = 0; i < 24; i++)
		{
			// (behind them, or beside: from the edge of the picture)
			float a = random() * 6.283;
			vector o = p.origin + [cos(a), sin(a), 0] * (170 + random() * 110) + '0 0 40';
			tracebox(p.origin + '0 0 40', '-10 -10 -8', '10 10 8', o, MOVE_NOMONSTERS, p);
			if (trace_fraction < 1 || trace_startsolid)
				continue;
			tracebox(o, VEC_HULL_MIN, VEC_HULL_MAX, o - '0 0 140', MOVE_NOMONSTERS, p);
			if (trace_startsolid || trace_allsolid || trace_fraction == 1 || trace_plane_normal_z < 0.7 || Contents_At(trace_endpos - '0 0 20') != CONTENT_EMPTY)
				continue;
			e = Archer_Make(trace_endpos + '0 0 1');
			e.fk_next = time + 0.4;
			particle(e.origin, '0 0 20', 58, 40);        // leaves
			ar_drawn = 2;
			return;
		}
	}
}

float ar_look;
void Archer_Frame()
{
	if (ar_drawn == 2 || time < 3.2 || time < ar_look)
		return;
	ar_look = time + 0.5;
	if (!ar_drawn)
	{
		ar_drawn = 2;
		if (!Archer_Country() || random() >= autocvar_qdc_alatreon)
			return;
		if (random() < 0.35 || autocvar_qdc_alatreon >= 2)
			Archer_Place();           // he is simply there, for whoever comes past
		else
			ar_drawn = 1;             // he waits until it is a bad time
		return;
	}
	Archer_TurnUp();
}
