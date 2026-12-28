// ways.qc
// Getting about above ground: roads that lead off the edge of the map, cave
// mouths, the places you come in by, and what is written on the signposts.
// The team travels together, like through a portal, but nobody is taken by
// surprise: somebody has to stand there a moment.

float Fell_Open();           // fell.qc
.float qdc_to;               // PLACE_*

// Map entity, several for each way in: where the team stands when it comes
// from the place qdc_to.
void qdc_arrive()
{
	self.classname = "arrive";
	self.solid = SOLID_NOT;
}

entity Way_Start()
{
	entity e;
	for (e = find(world, classname, "arrive"); e; e = find(e, classname, "arrive"))
		if (e.qdc_to == came_from && !Spot_Occupied(e.origin))
			return e;
	return world;
}

#define WAY_WAIT 11          // tenths of a second

void Way_Think()
{
	entity p = Player_Near(self.origin, self.height);
	float a, i;
	self.nextthink = time + 0.1;
	if (level_ending)
		return;
	if (self.qdc_to == PLACE_MARROW && place_num == PLACE_TOWN && !(deeds & DEED_MARROW))
		return;              // the carter won't go where he hasn't been
	if (self.qdc_to == PLACE_FAR && Lamps_Lit() < 3)
		return;
	if (self.qdc_to == PLACE_FELL && place_num == PLACE_TOWN && !Fell_Open())
		return;
	if (place_num == PLACE_ASH && self.qdc_to == PLACE_HALLS)
	{
		if (!Keep_Open())
			return;
		if (deeds & DEED_HALLS)
		{
			// Somebody has already fought their way up. The stair is clear
			self.qdc_to = PLACE_ROOST;
			self.message = "the top of the castle";
		}
	}
	if (Mon_AudienceAt(self.origin, 900))
		for (i = 0; i < 2; i++)
		{
			a = random() * 6.283;
			particle(self.origin + [cos(a) * self.height * 0.7, sin(a) * self.height * 0.7, -20 + random() * 10], '0 0 1', 6 + floor(random() * 4), 2);
		}
	if (!p)
	{
		self.count = 0;
		self.trap_state = TRUE;      // nobody leaves by the way they came without stepping away from it
		return;
	}
	if (time < self.pain_finished || !self.trap_state)
		return;
	if (!p.qdc_class || boss)
	{
		self.pain_finished = time + 3;
		centerprint(p, boss ? "It will not let you go" : "Choose a class first:\nstep onto one of the four shrines");
		return;
	}
	self.count += 1;
	if (self.count == 1)
		centerprint(p, strcat("To ", self.message, "\n\nstay here to go on"));
	if (self.count < WAY_WAIT + 4)
		return;
	Team_Print(strcat("To ", self.message));
	sound(p, CHAN_AUTO, Place_Cave(self.qdc_to) ? "doors/stndr1.wav" : "misc/r_tele1.wav", 0.7, ATTN_NONE);
	Level_Goto(self.qdc_to, FALSE, 1.2);
}

// Map entity. Keys: qdc_to (where), message (its name), height (how near).
void qdc_way()
{
	self.classname = "way";
	self.solid = SOLID_NOT;
	self.pain_finished = time + 4;       // you've only just come out of it
	self.think = Way_Think;
	self.nextthink = time + 1;
}

// Map entity: somebody painted this on a board. Key: message.
void Sign_Think()
{
	self.nextthink = time + 0.3;
	entity p = Player_Near(self.origin, 80);
	if (!p)
	{
		self.count = 0;
		return;
	}
	if (self.count)
		return;
	self.count = 1;
	centerprint(p, self.message);
}
void qdc_sign()
{
	self.solid = SOLID_NOT;
	self.think = Sign_Think;
	self.nextthink = time + 1;
}

// Map entity: a thread of smoke.
void Smoke_Think()
{
	self.nextthink = time + 0.15;
	if (!Mon_AudienceAt(self.origin, 900))
	{
		self.nextthink = time + 1;
		return;
	}
	particle(self.origin + [crandom() * 6, crandom() * 6, 0], [0.4 + crandom() * 0.3, 0, 3.5], 4 + floor(random() * 4), 3);
	if (random() < 0.15)
		particle(self.origin, '0 0 3', 234, 2);
}
void qdc_smoke()
{
	self.think = Smoke_Think;
	self.nextthink = time + 1 + random();
}
