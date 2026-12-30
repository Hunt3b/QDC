// prince.qc
// The Brave Prince of Mirkwood, who is out in the open country now and then, on his way
// to somewhere braver. He skips about with a lute and sings about himself, and the nearer
// you come the better you hear him. He stops to give anybody he meets a verse or two. When
// there is a monster he goes another way, at some speed.
//
// The songs are tools/make_prince.py's, the look of him tools/make_folk.py's.

var float autocvar_qdc_prince = 0.25;      // how often he is about, from 0 to 1

#define PR_BREATH 5          // seconds between the end of one song and the beginning of the next

entity prince;
.float pr_since;             // him: when his song began, or would have, had nothing got in the way
.float pr_song;             // which one (shared/songs.qc)
.float pr_lost;              // how much of it he had sung when something did (-1: he is singing)
.float pr_rest;              // no more verses for anybody before this
.float pr_verse;             // singing to somebody until this
.float pr_stuck, pr_n;

string Prince_Line(float n)
{
	switch (n % 12)
	{
	case 0: return "You may stand there. No, a little further back. The light is for me.";
	case 1: return "Yes, it's really me. Breathe through the nose. It passes.";
	case 2: return "I've slain eleven dragons. This year. Before breakfast. They were asleep, but so was I, nearly.";
	case 3: return "The song has ninety-four more verses. The next forty are about my chin.";
	case 4: return "I'm looking for a quest worthy of me. Is there one with cushions?";
	case 5: return "The sword? It's stuck. It's been stuck since I got it. It knows I don't need it.";
	case 6: return "My father says I may come home when I've done something. I've done a song.";
	case 7: return "I don't run away. I lead from the other direction.";
	case 8: return "People weep when I leave a town. They hold on to each other and weep. They dance, some of them.";
	case 9: return "It's a small crown because it's a travelling crown. There's a bigger one. You wouldn't cope.";
	case 10: return "If you see a horse, white, very embarrassed, tell him I forgive him.";
	}
	return "Is there something on my nose? Apart from admiration?";
}

string Prince_Charge(float n)
{
	switch (n % 7)
	{
	case 0: return "CHARGE! This way! No! THIS way!";
	case 1: return "I'll go and warn the others! In the next kingdom!";
	case 2: return "Not the face! Not the FACE!";
	case 3: return "You hold it there! I'll hold everything over here!";
	case 4: return "I've left something on the fire! In Mirkwood!";
	case 5: return "It's luring me! No! I'm luring IT!";
	}
	return "Mother!";
}

// Every hero's own game plays the song (csqc/bard.qc), from where he has got to, so that
// a whole party hears the same words. All it wants to know is who sings, and since when.
void Prince_Sing()
{
	entity p;
	float on = self.pr_lost < 0;
	if (on && time - self.pr_since > Bard_Long(self.pr_song) + PR_BREATH)
	{
		self.pr_since = time;
		self.pr_song = (self.pr_song + 1) % BARD_SONGS;
	}
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		p.qdc_bardstat = (on && !p.qdc_tavernstat) ? num_for_edict(self) + 65536 * self.pr_song : 0;
		p.qdc_bardsince = self.pr_since;
	}
}

entity Prince_Foe()
{
	entity e, best = world;
	float d, near = 360;
	for (e = findradius(self.origin, near); e; e = e.chain)
	{
		if (e.classname != "enemy" || e.health <= 0)
			continue;
		d = FlatDist(e.origin, self.origin);
		if (d > near || (!e.enemy && d > 230))        // (one that is asleep he only has to tiptoe past)
			continue;
		traceline(self.origin + '0 0 20', e.origin + '0 0 20', MOVE_NOMONSTERS, self);
		if (trace_fraction < 1)
			continue;
		near = d;
		best = e;
	}
	return best;
}

// Somewhere else to be
void Prince_Whither(entity from)
{
	float n;
	for (n = 0; n < 40; n++)
	{
		vector o = Spot_At(floor(random() * open_n * 0.9999));
		float d = FlatDist(o, self.origin);
		if (d < 180 || d > 1000)
			continue;
		if (from && normalize([o_x - self.origin_x, o_y - self.origin_y, 0]) * normalize([from.origin_x - self.origin_x, from.origin_y - self.origin_y, 0]) > 0.1)
			continue;
		tracebox(self.origin + '0 0 14', '-14 -14 -8', '14 14 24', o + '0 0 14', MOVE_NOMONSTERS, self);
		if (trace_fraction < 1)
			continue;
		self.fk_to = o;
		return;
	}
	// Nothing in sight: any way that isn't this one
	float a = random() * 6.283;
	if (from)
		a = vectoyaw(self.origin - from.origin) * 0.01745 + crandom() * 0.9;
	self.fk_to = self.origin + [cos(a), sin(a), 0] * 300;
}

// One step of dist towards where he is going. Round things, if there are things.
void Prince_Step(float dist, entity from)
{
	if (FlatDist(self.origin, self.fk_to) < 40 || self.pr_stuck > 4)
	{
		self.pr_stuck = 0;
		Prince_Whither(from);
	}
	if (time > self.fk_turn)
		self.ideal_yaw = vectoyaw(self.fk_to - self.origin);
	self.yaw_speed = 34;
	changeyaw();
	if (walkmove(self.angles_y, dist))
		return;
	self.pr_stuck += 1;
	self.ideal_yaw = self.angles_y + ((random() < 0.5) ? 70 : -70);
	self.fk_turn = time + 0.5;
}

void Prince_Think()
{
	self.nextthink = time + 0.1;
	self.m_f += 1;
	Prince_Sing();

	entity foe = (self.m_f % 3 == 0 || time < self.fk_flee) ? Prince_Foe() : world, p;
	if (foe)
	{
		if (time > self.fk_flee)
		{
			self.pr_stuck = 9;           // (a new way to go, now)
			self.fk_turn = 0;
		}
		self.fk_flee = time + 2.2;
	}
	if (time < self.fk_flee)
	{
		if (self.pr_lost < 0)
			self.pr_lost = min(time - self.pr_since, Bard_Long(self.pr_song));
		if (time > self.fk_next && Player_Near(self.origin, 620))
		{
			string c = Prince_Charge(self.pr_n);
			self.pr_n += 1;
			self.fk_next = time + 6 + random() * 3;
			Say_At(self, "The Brave Prince of Mirkwood", c, 2.2 + strlen(c) * 0.04);
		}
		self.frame = 24 + self.m_f * 2 % 8;
		Prince_Step(21, foe);
		self.pr_verse = 0;
		self.pr_rest = time + 3;
		return;
	}
	if (self.pr_lost >= 0)
	{
		// He takes it up where he was, as if nothing had happened
		self.pr_since = time - self.pr_lost;
		self.pr_lost = -1;
	}
	if (time < self.fk_until)
	{
		self.frame = 16 + self.m_f % 8;
		if (self.enemy && self.enemy.classname == "player")
			self.ideal_yaw = vectoyaw(self.enemy.origin - self.origin);
		self.yaw_speed = 24;
		changeyaw();
		return;
	}
	p = Player_Near(self.origin, 250);
	if (p && time > self.pr_rest && !self.pr_verse)
		self.pr_verse = time + 11;
	if (self.pr_verse)
	{
		if (p && time < self.pr_verse)
		{
			self.frame = floor(self.m_f * 0.8) % 8;
			self.ideal_yaw = vectoyaw(p.origin - self.origin);
			self.yaw_speed = 20;
			changeyaw();
			return;
		}
		self.pr_verse = 0;
		self.pr_rest = time + 9 + random() * 8;
	}
	self.frame = 8 + self.m_f % 8;
	Prince_Step(12, world);
}

entity Prince_Make(vector org)
{
	entity e = spawn(), oself = self;
	self = prince = e;
	setmodel(e, "progs/qdc_prince.mdl");
	setsize(e, VEC_HULL_MIN, VEC_HULL_MAX);
	setorigin(e, org);
	e.classname = "townsfolk";
	e.qdc_kind = FOLK_PRINCE;
	e.solid = SOLID_TRIGGER;
	e.movetype = MOVETYPE_STEP;
	e.pvsflags = PVSF_IGNOREPVS;
	e.drawflags = 6;
	e.abslight = 0.15;
	e.colormod = '0.55 0.55 0.55';         // (his clothes are bright enough to dazzle people under a lamp)
	e.fk_home = e.fk_to = org;
	e.fk_say = floor(random() * 12);
	e.pr_n = floor(random() * 7);
	e.pr_song = floor(random() * BARD_SONGS * 0.9999);
	e.pr_since = time - random() * 60;
	e.pr_lost = -1;
	e.flags |= FL_ONGROUND;
	droptofloor();
	e.think = Prince_Think;
	e.nextthink = time + 0.2;
	self = oself;
	dprint(sprintf("The Brave Prince of Mirkwood at %v\n", org));
	return e;
}

// Out in the open, not in a town, not on top of anybody and not where they come in
void Prince_Place()
{
	float n;
	entity e;
	for (n = 0; n < 200; n++)
	{
		vector o = Spot_At(floor(random() * open_n * 0.9999));
		if (!Shuffle_Room(o, o, 28))
			continue;
		float busy = Player_Near(o, 900) != world;
		for (e = findradius(o, 520); e && !busy; e = e.chain)
			if (e.classname == "enemy" || e.classname == "monster_waiting" || e.classname == "way" || e.classname == "arrive" || e.classname == "vendor" || e.classname == "townsfolk")
				busy = TRUE;
		if (busy)
			continue;
		Prince_Make(o);
		return;
	}
}

float pr_drawn;
void Prince_Frame()
{
	if (pr_drawn || time < 3)
		return;
	pr_drawn = TRUE;
	// Any country with room in it (shuffle.qc knows where), except where nobody would sing
	if (!open_n || Place_Random(place_num) || place_num == PLACE_FAR || random() >= autocvar_qdc_prince)
		return;
	Prince_Place();
}
