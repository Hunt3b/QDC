// clints.qc
// The Clints: stones and grass, between the drove road and the snow. (The map is
// drawn by tools/clints.py, the cave under it by tools/grike.py; what the brothers
// answer when they are asked is src/csqc/lore.qc; the ropes are ropes.qc.)
//
//   three gorges, and something over each of them
//   the Priory of Saint Hush, where nobody speaks above a murmur, because of what
//     speaks back
//   baskets on ropes, from the Priory to both ends, for whoever has walked it once
//   five cairns, each a stone short. Stand by one and you'll find the stone
//   Grey Wethers: stones that lie about in a field, and then don't

// ---------------------------------------------------------------------------
// Water that falls
// ---------------------------------------------------------------------------
// Map entity, a brush: the sheet of it
void qdc_curtain()
{
	self.classname = "curtain";
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.angles = '0 0 0';
	self.pvsflags = PVSF_IGNOREPVS;
	setmodel(self, self.model);
	setorigin(self, self.origin);
	self.effects = EF_NOSHADOW;
}

// and what it sounds like from here
void qdc_fallnoise()
{
	precache_sound("ambience/water1.wav");
	ambientsound(self.origin, "ambience/water1.wav", 0.85, ATTN_STATIC);
	remove(self);
}

// ---------------------------------------------------------------------------
// The baskets. count: 0 stands at the Priory and goes south, 1 is the one at the
// south end, 2 stands at the Priory and goes north, 3 is at the north end.
// ---------------------------------------------------------------------------
#define CREEL_WAIT 9
float creel_seen;            // somebody has been to the Priory and told them who you are
.float ride_at;

float Creel_Bit(entity c) { return (c.count < 2) ? MARKS_CREEL_S : MARKS_CREEL_N; }

entity Creel_Num(float n)
{
	entity e;
	for (e = find(world, classname, "creel"); e; e = find(e, classname, "creel"))
		if (e.count == n)
			return e;
	return world;
}
entity Creel_Other(entity c) { return Creel_Num(c.count + ((c.count & 1) ? -1 : 1)); }

void Creel_Think()
{
	entity p = Player_Near(self.origin, 74), e, q;
	float i = 0;
	self.nextthink = time + 0.1;
	if (level_ending || !p || !p.qdc_class || time < self.pain_finished)
	{
		self.ride_at = 0;
		return;
	}
	if (!Marks_Have(Creel_Bit(self)))
	{
		centerprint(p, (self.count & 1) ? "A basket on a rope\n\nthe brothers don't know you yet" : "A basket on a rope\n\nthey won't haul you to a place you haven't walked to");
		self.pain_finished = time + 5;
		return;
	}
	self.ride_at += 1;
	if (self.ride_at == 1)
	{
		centerprint(p, strcat((self.count & 1) ? "The basket to the Priory" : ((self.count == 0) ? "The basket to the south end" : "The basket to the north end"), "\n\nstay in it, and hold on"));
		sound(self, CHAN_BODY, "qdc/creak.ogg", 1, ATTN_NORM);
	}
	if (self.ride_at < CREEL_WAIT)
		return;
	self.ride_at = 0;
	e = Creel_Other(self);
	if (!e)
		return;
	e.pain_finished = self.pain_finished = time + 5;
	for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
	{
		if (q.health <= 0 || q.deadflag || vlen(q.origin - self.origin) > 150)
			continue;
		te_teleport(q.origin);
		q.origin = e.origin + [(i & 1) ? 58 : -58, -70 - 44 * floor(i / 2), 30];
		tracebox(e.origin + '0 -64 60', q.mins, q.maxs, q.origin, MOVE_NOMONSTERS, q);
		setorigin(q, trace_startsolid ? e.origin + '0 -64 40' : trace_endpos);
		q.velocity = '0 0 0';
		q.safe_org = q.origin;
		sound(q, CHAN_ITEM, "qdc/creak.ogg", 1, ATTN_NORM);
		te_teleport(q.origin);
		i++;
	}
}

void qdc_creel()
{
	self.classname = "creel";
	self.think = Creel_Think;
	self.nextthink = time + 1;
}

// ---------------------------------------------------------------------------
// The Office of Stones. Five of them stand along the way, and each has lost the
// stone off the top. Put them back, and somebody down at the old ring is pleased.
// (qdc_office: which are done, for as long as you stay; 32 is that it has paid)
// ---------------------------------------------------------------------------
#define CAIRNS 5

float Office_Done()
{
	float i, n = 0;
	for (i = 0; i < CAIRNS; i++)
		n += (cvar("qdc_office") & pow(2, i)) != 0;
	return n;
}

void Office_Pay()
{
	entity c = find(world, classname, "officechest"), oself = self;
	if (!c)
		return;
	cvar_set("qdc_office", ftos(cvar("qdc_office") | 32));
	Marks_Set(MARKS_OFFICE);
	Team_Print("The last stone is on\n\nIn the old ring, down in the meadow,\nsomething has come up through the grass");
	sound(world, CHAN_AUTO, "qdc/bell.ogg", 0.8, ATTN_NONE);
	self = c;
	particle(self.origin + '0 0 16', '0 0 6', 100, 160);
	qdc_chest();
	self = oself;
	Save_Soon();
}

void Cairn_Put(float quiet)
{
	entity s = spawn();
	s.solid = SOLID_NOT;
	setmodel(s, "progs/qdc_boulder.mdl");
	s.scale = 0.2;
	s.angles = [12, random() * 360, 0];
	s.pvsflags = PVSF_IGNOREPVS;
	setorigin(s, self.origin + '0 0 54');
	if (quiet)
		return;
	particle(s.origin, '0 0 2', 100, 40);
	sound(s, CHAN_BODY, "qdc/rubble.ogg", 0.6, ATTN_NORM);
	sound(s, CHAN_ITEM, "misc/secret.wav", 0.6, ATTN_NORM);
}

void Cairn_Think()
{
	entity p = Player_Near(self.origin, 92);
	self.nextthink = time + 0.1;
	if (random() < 0.25 && Mon_AudienceAt(self.origin, 800))
		particle(self.origin + [crandom() * 16, crandom() * 16, 56 + random() * 14], '0 0 0.4', 111, 1);
	if (!p || !p.qdc_class)
	{
		self.ride_at = 0;
		return;
	}
	self.ride_at += 1;
	if (self.ride_at == 1)
		centerprint(p, "The top stone is missing\n\nstay here and look for it");
	if (self.ride_at < 16)
		return;
	cvar_set("qdc_office", ftos(cvar("qdc_office") | pow(2, self.count)));
	Cairn_Put(FALSE);
	float n = CAIRNS - Office_Done();
	if (n > 0)
		Team_Print(strcat("Said, and heard\n\n", (n == 1) ? "one cairn is" : strcat(ftos(n), " cairns are"), " still short of a stone"));
	else
		Office_Pay();
	self.think = SUB_Null;
	self.nextthink = 0;
}

// Map entity. count: which, from 0
void qdc_office()
{
	self.classname = "office";
	if (cvar("qdc_office") & pow(2, self.count))
	{
		Cairn_Put(TRUE);
		remove(self);
		return;
	}
	self.think = Cairn_Think;
	self.nextthink = time + 1 + random();
}

// Map entity: where the chest will be
void qdc_officechest()
{
	if (cvar("qdc_office") & 32)
	{
		remove(self);
		return;
	}
	self.classname = "officechest";
	self.solid = SOLID_NOT;
}

// From Level_Change. Down the hole and back again doesn't count as going away
void Clints_Leave()
{
	if ((place_num == PLACE_CLINTS || Place_Above(place_num) == PLACE_CLINTS) && (next_level == PLACE_CLINTS || Place_Above(next_level) == PLACE_CLINTS))
		return;
	cvar_set("qdc_office", "0");
}

// What has gone over the edge isn't coming back. (Four times a second, in every place with a gorge in it)
float gorge_next;
void Gorge_Frame()
{
	entity e, oself = self;
	if (time < gorge_next)
		return;
	gorge_next = time + 0.25;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e.health > 0 && e.origin_z < Place_Bottom() && !(e.flags & FL_FLY))
		{
			self = e;
			T_Damage(e, (e.enemy.classname == "player") ? e.enemy : world, e.health + 500, '0 0 -1', 0, 1, FALSE);
			self = oself;
		}
}

// ---------------------------------------------------------------------------
// Every frame, there and in the Grike
// ---------------------------------------------------------------------------
float clint_next;
void Clints_Frame()
{
	entity e;
	if (time < clint_next)
		return;
	clint_next = time + 0.25;
	// Whoever has walked in at one end and got as far as the Priory has the basket back
	if (place_num == PLACE_CLINTS)
		for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
			if (e.qdc_class && e.health > 0)
			{
				if (In_Town(e.origin) && !creel_seen)
				{
					creel_seen = TRUE;
					if (came_from == PLACE_TOWN)
						Marks_Set(MARKS_CREEL_S);
					else if (came_from == PLACE_RIME)
						Marks_Set(MARKS_CREEL_N);
				}
				// ... and the other one as soon as they've been to the other end
				if (creel_seen && !Marks_Have(MARKS_CREEL_S) && vlen(e.origin - Creel_Num(1).origin) < 700)
					Marks_Set(MARKS_CREEL_S);
				if (creel_seen && !Marks_Have(MARKS_CREEL_N) && vlen(e.origin - Creel_Num(3).origin) < 700)
					Marks_Set(MARKS_CREEL_N);
			}
}

// ---------------------------------------------------------------------------
// The Grey Wether: slow, and there is a great deal of it. Slams, and throws
// what it is made of, which it can spare.
// ---------------------------------------------------------------------------
void Wether_Setup(entity e)
{
	Gore_Set(e, "stone", BLOOD_AMBER);
	e.gib_stony = TRUE;
	e.health = 340;
	e.m_speed = 6;
	e.m_melee = 62;
	e.m_far = 480;
	e.m_near = 150;
	e.m_cool = 4.2;
	e.m_flinch = 0.06;
	e.m_heavybody = 0.15;
	Mon_Sounds(e, "qdc/rubble.ogg", "qdc/tread.ogg", "qdc/rubble.ogg", "");
}

void Wether_Up()
{
	sound(self, CHAN_VOICE, "qdc/rubble.ogg", 1, ATTN_NORM);
	particle(self.origin - '0 0 16', '0 0 8', 100, 120);
	Team_Shake(self.origin, 420, 0.4);
}

float Wether_Melee(float f)
{
	if (f == 1)
	{
		Mon_Face();
		Mark(MARK_STORM, self.origin - '0 0 22', 96, 0.45);
	}
	if (f == 4)
	{
		sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, ATTN_NORM);
		particle(self.origin - '0 0 20', '0 0 5', 100, 70);
		Stomp_Under(self, self.origin, 17, 100, 0, 330);
		Team_Shake(self.origin, 360, 0.4);
	}
	return TRUE;
}

void Stone_Touch()
{
	if (other == self.owner || other.solid == SOLID_TRIGGER)
		return;
	sound(self, CHAN_AUTO, "qdc/rubble.ogg", 0.8, ATTN_NORM);
	particle(self.origin + '0 0 8', '0 0 4', 100, 70);
	Debris_Throw(self.origin + '0 0 8', '14 14 8', 7, '0.8 0.8 0.75', '0 0 1', 150);
	T_RadiusDamage(self.origin + '0 0 6', self.owner, self.mi_splash, self.mi_radius, world);
	Team_Shake(self.origin, 300, 0.3);
	remove(self);
}

float Wether_Shoot(float f)
{
	entity m;
	if (f < 5)
	{
		Mon_Face();
		self.m_aim = self.enemy.origin + self.enemy.velocity * 0.4;
	}
	if (f == 1)
		sound(self, CHAN_VOICE, "qdc/tread.ogg", 1, ATTN_NORM);
	if (f == 5)
	{
		sound(self, CHAN_WEAPON, "weapons/grenade.wav", 0.8, ATTN_NORM);
		m = Grenade_Lob(self, self.origin + '0 0 66', self.m_aim, 24 * (self.qdc_elite ? 1.3 : 1), 92, 3);
		setmodel(m, "progs/qdc_boulder.mdl");
		setsize(m, '0 0 0', '0 0 0');
		m.scale = 0.36;
		m.touch = Stone_Touch;
		m.think = SUB_Remove;
	}
	return TRUE;
}

// ---------------------------------------------------------------------------
// The brothers
// ---------------------------------------------------------------------------
string Clint_Name(float k)
{
	switch (k)
	{
	case FOLK_PRIOR: return "Prior Ambrose";
	case FOLK_CUDDY: return "Brother Cuddy, Bridges";
	case FOLK_TOBIT: return "Brother Tobit, Cellarer";
	case FOLK_LULL: return "Brother Lull, Infirmarian";
	case FOLK_WREN: return "Wren, on Trial";
	case FOLK_BROTHER: return "A Brother";
	}
	return "Guest-house Guard";
}

string Clint_Line(float k, float n)
{
	n = n % 6;
	switch (k * 10 + n)
	{
	case 250: return "Welcome to Saint Hush. Do keep your voice down. It isn't that we mind.";
	case 251: return "We used to sing the office at the edge, you know. Beautiful echo. Then one evening it came in before we did.";
	case 252: return "Silence is a gift. We are giving it to something. We'd rather it didn't ask for anything else.";
	case 253: return "You may ring the bell if you fall. Not before. Well, before, if you can manage it.";
	case 254: return "There were sixty of us. There are fewer now, but we're much quieter.";
	case 255: return (Marks_Have(MARKS_OFFICE)) ? "The stones are up. I slept. I had forgotten what it was like, sleep. It has pictures in it." : "There are five cairns between the road and the snow, and every one has lost its top. I'd go. It's my knees, and what is out there.";
	case 260: return "Three gorges, three bridges. I built two, and I'd rather you didn't ask which.";
	case 261: return "The rope one's fine. It's the ends of it I don't like.";
	case 262: return "The old bridge? That's not closed. That's just what's left. There's a chest on it, though. There would be.";
	case 263: return "Go over in the middle. Don't stop in the middle.";
	case 264: return "I dropped a hammer down there once. It said thank you.";
	case 265: return "The baskets go both ways, once you've walked it. I'm not hauling up anybody who hasn't walked it.";
	case 270: return "Sit, sit. There's cheese. There's always cheese. We ran out of anything else in the spring.";
	case 271: return "We age it in the Grike. Aged it. We don't go down for it any more, and it hasn't come up.";
	case 272: return "It's a vow of silence, not a vow of not eating. I did check. I checked before I took it.";
	case 273: return "Behind the waterfall. Four wheels of the ten-year. I think about them at night.";
	case 274: return "You swing over. Brother Anselm showed me. He showed me twice, and the second time he was wrong.";
	case 275: return "Would you like the rind? Good for the teeth. Bad for the teeth, but good for them.";
	case 280: return "What have you... ah. No, I don't mind it. That's a very neat join. Did it take, or did you have to argue with it?";
	case 281: return "Most people come to me for their ears. I give them wool. It isn't their ears, but it is wool.";
	case 282: return "The basin's good for feet. I couldn't tell you why. I wouldn't put your face in it.";
	case 283: return "Grey wethers. That's what the shepherds call the stones, because they look like sheep lying down. It's a nice name. I wish they'd go on lying down.";
	case 284: return "Bed four is empty. Don't lie in it. It's empty the way a mouth is.";
	case 285: return "He talks in his sleep, Brother Anselm did. We used to sit up and answer. We thought it was him.";
	case 290: return "I've been quiet for ELEVEN DAYS. Sorry. Ten days. Nine. Hello!";
	case 291: return "I'm not supposed to talk till I'm sure. How do you know when you're sure? Nobody will SAY.";
	case 292: return "I moved one of the big stones once. I went back for my hat and it had moved back.";
	case 293: return "If you shout your own name over the edge you get it back. If you shout somebody else's, you get them back. Tobit says that's not true. He whispered it, though.";
	case 294: return "Do the ropes! You have to jump off right at the top of it. I'm not allowed. I've done it six times.";
	case 295: return "I put ox-eyes on the graves. They turn round to look at the gorge. I turn them back.";
	case 300: return "...";
	case 301: return "(He puts a finger to his lips.)";
	case 302: return "(He looks at your boots, and then at the floor he has just swept.)";
	case 303: return "(He holds up a slate. It says GOOD MORNING. He turns it over. It says GOOD NIGHT.)";
	case 304: return "(He points at the gorge. He puts both hands over his ears. He smiles.)";
	case 305: return "Mmm. ...Oh, now look what you made me do.";
	}
	switch (n)
	{
	case 0: return "They pay me to stand here and not say anything. It's the easiest money I ever hated.";
	case 1: return "Nothing's come over the wall. It just sits out there in the grass, being a rock.";
	case 2: return "North's the snow. South's the farms. Down's quicker than either.";
	case 3: return "I sneezed on the bridge in March. Something said bless you.";
	case 4: return "Hallowmere's got an alehouse. I dream about it. In the dream it's LOUD.";
	}
	return "Go in. Wipe your feet. They won't tell you, but they'll look.";
}
