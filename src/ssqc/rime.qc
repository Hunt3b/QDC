// rime.qc
// The mountain, north past the farms, and the cave at the top of it. (The same
// advice as in fell.qc: it is better walked into than read.)
//
//
//
//
//
//
// The mountain was climbed by a winter party of rangers, who meant to put a base
// in the cave. The beast let them. It wears a strap on one leg that it did not
// put on itself, and it does what it does because it was taught to.
//
// The map is drawn by tools/rime.py, everybody in it by tools/make_north.py.
// The Long Cold and the Red Larder are built like the levels (tools/plans.py).

.entity note_at;
.float note_next, gust_hit;
void Icicle_Wait();
void Boss_Gone_Hall(entity lair);
void Rune_Drop(vector o, float n);              // runes.qc
void Epic_Drop(vector o, float chance);         // sets.qc

// ---------------------------------------------------------------------------
// A place with stones round it that nothing gets past (the outpost, and the
// town below the castle). Map entity: its corner, and its size.
// ---------------------------------------------------------------------------
void Haven_Ward(vector o)
{
	entity e = spawn();
	e.classname = "ward";
	setorigin(e, o);
}

void qdc_haven()
{
	town_min = self.origin;
	town_max = self.origin + self.qdc_size;
	vector mid = (town_min + town_max) * 0.5 + '0 0 120';
	Haven_Ward([mid_x, town_min_y, mid_z]);
	Haven_Ward([mid_x, town_max_y, mid_z]);
	Haven_Ward([town_min_x, mid_y, mid_z]);
	Haven_Ward([town_max_x, mid_y, mid_z]);
	remove(self);
}

// ---------------------------------------------------------------------------
// What the dead had on them. count: which one
// ---------------------------------------------------------------------------
string Note_Title(float n)
{
	switch (n)
	{
	case 1: return "Winter Party, Camp One";
	case 2: return "Camp Two";
	case 3: return "Camp Three";
	case 4: return "Pinned to a sleeping bag";
	case 5: return "In the lining of a glove";
	case 6: return "Under a stone, by a burnt gate";
	case 7: return "A steward's letter, not sent";
	case 8: return "Base, day 3";
	case 9: return "Base, day 9";
	case 10: return "Scratched into a mess tin";
	case 11: return "On a wall, at the height of a man sitting down";
	case 12: return "The gaoler's book";
	case 13: return "Everything known here about dragons";
	case 14: return "Chalked inside a hull";
	case 15: return "Harbour log, the last page";
	case 16: return "A caulker's tally";
	case 17: return "In a dead man's collecting tin";
	case 18: return "Scratched on the wall by the last rope";
	}
	return "";
}

string Note_Text(float n)
{
	switch (n)
	{
	case 1: return "Fourteen of us, two sledges and the relay. The people in the hall below won't sell us rope. They will sell us an axe, and they look at us as if we had asked the price of a coffin. The captain says the signal comes from inside the mountain. A base in the cave by Sunday. Cpl. Stroud.";
	case 2: return "We put the beacons out and it walked round them. It took Okoro's tent with Okoro in it, and then it put the tent back. Twelve. The relay says the signal is quite regular. Marsh says it sounds like somebody calling a dog.";
	case 3: return "We shot it. I want that written down. Four hundred rounds and all the grenades, and it stood there and changed. Where we had burned it, it came up ice. Where we had cut it, it grew something to cut with. Then it went off up the hill with Lindqvist under one arm, like a loaf. Nine.";
	case 4: return "We're going in. It isn't bravery. The captain says it can't come at us from behind in a cave, and there's heat down there. Bunks, a mess, a door that shuts. If you find this: the door code is the captain's birthday. None of us ever knew it.";
	case 5: return "It has a strap on its leg. Old leather, old as anything, grown right into it, and a ring on the strap with a name filed off. It didn't put that on itself. I told the captain. He said not to tell the others. So I'm telling you.";
	case 6: return "Counted this morning. Forty ewes gone, six cows burnt where they stood, and it has eaten none of them. It isn't hungry. My lad watched it at work. He says it does one field at a time, and looks up after each, like a dog that wants to be told it's good.";
	case 7: return "My lord won't come down from the tower. He had the whole household below, and put their armour on them himself, one after another, with his own hands, and they let him. He says there is a guest coming who used to hunt here. He has sent for the best glove. God forgive me, I laid the table for two.";
	case 8: return "Block A has bunks, a heater and a door. We have a mess tent, indoors. Cook made soup. I'd forgotten soup. It's very quiet. The captain says quiet is good.";
	case 9: return "It has learned the door. It knocks. It does Lindqvist's knock. Nobody sleeps in Block A now and nobody says why. Ames still counts the stores every evening and reads out all fourteen names, in case somebody wants a blanket.";
	case 10: return "If it wanted us dead we'd be dead. It's keeping us. It brings us things. Yesterday it brought us the captain, and put him down, and waited. When we didn't do anything it looked so disappointed.";
	case 11: return "You can tell what's coming. It shakes itself first, like a dog out of water, and then look at the fur. White: that's the cold. Sparks: get off the open floor when it lifts its arms. Red: don't let it get hold of you. Black: keep your feet moving. I got as far as black.";
	case 12: return "Cell four, the priest, for saying it is not a dragon but a message. Cell five, the falconer, who wept when he saw what it had on its leg. Cell six, empty. My lord says it is to be kept empty, and clean, and there are to be flowers.";
	case 13: return "When it breathes in, run sideways, never back. When it goes up, watch the floor and not the sky. When it comes down it must fold its wings, and a dragon folding its wings is as helpless as a man with his shirt over his head. The rest of the page has been eaten.";
	case 14: return "Three nights aground. The mate says stay with the ship, it's what the ship is for. Last night something walked round us, slowly, and leaned on the side, and then it knocked. The way you'd knock on a melon.";
	case 15: return "Low water 6.10. Low water 6.20. Low water 6.30. Low water. All vessels aground, all hands walking in, no loss. Forty hulls at the deep end. Meridian lying oddly. Nobody has come in from the Meridian.";
	case 16: return "Sound hulls left out east: three. Would have been four. I went to knock on it, and it had turned round. If I had a team and a cart of powder I'd break up those three before I went anywhere near the other one. You don't leave good boots out for a thing with cold feet.";
	case 17: return "Notes upon the Grey Wethers. That they are sandstone. That they lie with the grass and all face up the hill. That there are eleven in this field, where on Tuesday there were nine. That the shepherd, when asked, said he does not count them, because they do not like it.";
	case 18: return "Three swings and let go at the top. Not before the top. Brother Anselm let go before the top. If you can read this you are across, and it is only the other thing now. It was asleep when I came past it. I have been past it four times, and I do not think it is ever asleep.";
	}
	return "";
}

void Evt_Begin(float type);
void Evt_End(entity p);
// (no title: they have walked on)
void Note_Show(entity p, string title, string words)
{
	Evt_Begin(EVT_NOTE);
	WriteString(MSG_MULTICAST, title);
	WriteString(MSG_MULTICAST, words);
	Evt_End(p);
}

// A page (count: which one), or a board with a message (qdc_sign in ways.qc).
#define NOTE_NEAR 80
void Note_Think()
{
	entity p;
	float d, at;
	self.nextthink = time + 0.2;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		d = (p.health > 0 && p.qdc_class && fabs(p.origin_z - self.origin_z) < 90) ? FlatDist(p.origin, self.origin) : 9999;
		if (d < NOTE_NEAR && p.note_at != self)
		{
			if (p.note_at || time < p.note_next)
				continue;
			p.note_at = self;
			if (self.message != "")
			{
				at = strstrofs(self.message, "\n");
				if (at < 0)
					Note_Show(p, self.message, "");
				else
					Note_Show(p, substring(self.message, 0, at), substring(self.message, at + 1, -1));
			}
			else
			{
				Note_Show(p, Note_Title(self.count), Note_Text(self.count));
				sound(p, CHAN_ITEM, "misc/medkey.wav", 0.3, ATTN_NORM);
			}
		}
		else if (p.note_at == self && d > NOTE_NEAR + 34)
		{
			p.note_at = world;
			p.note_next = time + 0.6;
			Note_Show(p, "", "");
		}
	}
}

void qdc_note()
{
	self.classname = "note";
	setmodel(self, "progs/qdc_page.mdl");
	self.solid = SOLID_NOT;
	self.pvsflags = PVSF_IGNOREPVS;
	self.scale = 1.25;
	self.abslight = 0.55;
	setorigin(self, self.origin);
	self.think = Note_Think;
	self.nextthink = time + 1 + random();
}

// ---------------------------------------------------------------------------
// Icy traps
//   icefall   icicles, and a floor that shakes them loose
//   thinice   a pool with a lid on it
//   (and cold vents, in traps.qc)
// ---------------------------------------------------------------------------
void Icicle_Land()
{
	entity e, nx;
	vector o = [self.origin_x, self.origin_y, self.trap_z];
	particle(o + '0 0 6', '0 0 3', 44, 40);
	sound(self, CHAN_AUTO, "qdc/icebreak.ogg", 0.5, ATTN_NORM);
	Debris_Throw(o + '0 0 12', '10 10 12', 3, '0.7 0.95 1.35', '0 0 0', 0);
	for (e = findradius(o, 120); e; e = nx)
	{
		nx = e.chain;
		if (!e.takedamage || e.health <= 0 || e.qdc_solidprop || FlatDist(e.origin, o) > self.mi_radius || fabs(e.origin_z + e.mins_z - o_z) > 50 || time < e.trap_hurt_time)
			continue;
		if (self.owner.classname == "enemy" && e.classname == "enemy")
			continue;
		e.trap_hurt_time = time + 0.5;
		Hit_Elements(0, 1, 0, FALSE);
		T_Damage(e, (self.owner.classname == "enemy") ? self.owner : self, self.mi_damage * ((e.classname == "player") ? 1 : 3), FlatDir(o, e.origin), 90, 0.04, FALSE);
		Hit_Clear();
	}
	remove(self);
}

// One icicle on this spot of floor, `delay` from now
void Icicle_Drop(entity by, vector o, float dmg, float r, float delay, float mark)
{
	traceline(o + '0 0 20', o - '0 0 200', MOVE_NOMONSTERS, by);
	o = trace_endpos;
	if (trace_fraction == 1 || Contents_At(o + '0 0 4') != CONTENT_EMPTY)
		return;
	if (mark)
		Mark(MARK_STORM, o + '0 0 2', r, delay);
	entity e = Trap_Model("progs/qdc_shard.mdl", o + '0 0 330', random() * 360);
	float up = 0.34;
	e.classname = "icicle";
	e.netname = "an icicle";
	e.owner = by;
	e.angles_x = 90;
	e.scale = 1.5 + random() * 0.5;
	e.abslight = 0.5;
	e.movetype = MOVETYPE_NOCLIP;
	e.trap_z = o_z;
	e.mi_damage = dmg;
	e.mi_radius = r;
	e.mi_kind = RES_COLD;
	e.velocity = [0, 0, -330 / delay];
	if (delay > up)
	{
		// It hangs there until the last moment
		e.velocity = '0 0 0';
		e.pw_until = time + delay;
		e.think = Icicle_Wait;
		e.nextthink = time + delay - up;
		return;
	}
	e.think = Icicle_Land;
	e.nextthink = time + delay;
}

void Icicle_Wait()
{
	float t = max(0.05, self.pw_until - time);
	self.velocity = [0, 0, (self.trap_z + 16 - self.origin_z) / t];
	self.think = Icicle_Land;
	self.nextthink = time + t;
}

void Icefall_Think()
{
	float i;
	self.nextthink = time + 0.1;
	if (!self.trap_state)
	{
		if (Trap_Foot(self.origin, '66 66 0'))
		{
			self.trap_state = 1;
			sound(self, CHAN_VOICE, "qdc/icecrack.ogg", 1, ATTN_NORM);
			for (i = 0; i < 7; i++)
			{
				float a = i * 1.047, d = i ? 40 + random() * 30 : 0;
				Icicle_Drop(self, self.origin + [cos(a) * d, sin(a) * d, 4], autocvar_qdc_fall_damage * 0.75, 40, 0.75 + i * 0.09, !i);
			}
			Mark(MARK_STORM, self.origin + '0 0 2', 92, 0.95);
			self.enemy.count = 6;
			return;
		}
		if (!Player_Near(self.origin, 480))
			self.nextthink = time + 0.4;
		else if (random() < 0.12)
			particle(self.origin + [crandom() * 30, crandom() * 30, 130], '0 0 -3', 44, 3);
		return;
	}
	// What was hanging there isn't any more
	self.trap_state += 1;
	if (self.trap_state > 7)
	{
		if (self.enemy)
			remove(self.enemy);
		remove(self);
	}
}

void qdc_trap_icefall()
{
	self.classname = "trap_icefall";
	self.netname = "an icicle";
	self.solid = SOLID_NOT;
	setorigin(self, self.origin);
	self.enemy = Trap_Model("progs/qdc_icicle.mdl", self.origin, random() * 360);
	self.enemy.scale = 1.15;
	self.think = Icefall_Think;
	self.nextthink = time + 1 + random();
}

#define ICE_R 56
void Thinice_Think()
{
	entity p, q;
	self.nextthink = time + 0.1;
	if (self.trap_state == 0)
	{
		if (!Player_Near(self.origin, 480))
		{
			self.nextthink = time + 0.5;
			return;
		}
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && (p.flags & FL_ONGROUND) && FlatDist(p.origin, self.origin) < ICE_R && fabs(p.origin_z + p.mins_z - self.origin_z) < 20)
			{
				self.trap_state = 1;
				self.count = 0;
				sound(self, CHAN_VOICE, "qdc/icecrack.ogg", 1, ATTN_NORM);
				return;
			}
		return;
	}
	if (self.trap_state == 1)
	{
		self.count += 1;
		particle(self.origin + [crandom() * 40, crandom() * 40, 3], '0 0 1.5', 44, 8);
		if (self.count < 7)
			return;
		self.trap_state = 2;
		self.count = 0;
		setmodel(self, "progs/qdc_icehole.mdl");
		sound(self, CHAN_VOICE, "qdc/icebreak.ogg", 1, ATTN_NORM);
		sound(self, CHAN_BODY, "misc/h2ohit1.wav", 1, ATTN_NORM);
		particle(self.origin, '0 0 5', 44, 120);
		Debris_Throw(self.origin + '0 0 8', '60 60 8', 8, '0.7 0.95 1.35', '0 0 1', 140);
		for (p = findradius(self.origin, 130); p; p = q)
		{
			q = p.chain;
			if (p.takedamage && p.health > 0 && !p.qdc_solidprop && (p.flags & FL_ONGROUND) && FlatDist(p.origin, self.origin) < ICE_R + 4 && fabs(p.origin_z + p.mins_z - self.origin_z) < 20)
			{
				Hit_Elements(0, 2, 0, FALSE);
				hit_kind = RES_COLD;
				T_Damage(p, self, 30 * ((p.classname == "player") ? 1 : 3), '0 0 0', 0, 0.05, FALSE);
				Hit_Clear();
				p.velocity = '0 0 0';
			}
		}
		return;
	}
	// Open water: it is no quicker to wade than it looks
	self.count += 1;
	if (self.count % 4 == 0)
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && FlatDist(p.origin, self.origin) < ICE_R - 6 && (p.flags & FL_ONGROUND) && fabs(p.origin_z + p.mins_z - self.origin_z) < 20)
				Fx_Apply(p, self, 0, 1, 0, FALSE);
	if (self.count > 160)
	{
		// It doesn't take long, up here
		self.trap_state = 0;
		setmodel(self, "progs/qdc_thinice.mdl");
		sound(self, CHAN_VOICE, "qdc/icecrack.ogg", 0.4, ATTN_NORM);
	}
}

void qdc_trap_thinice()
{
	self.classname = "trap_thinice";
	self.netname = "cold water";
	setmodel(self, "progs/qdc_thinice.mdl");
	self.solid = SOLID_NOT;
	self.pvsflags = PVSF_IGNOREPVS;
	self.angles = [0, random() * 360, 0];
	setorigin(self, self.origin + '0 0 0.4');
	Light_Update(self);
	self.think = Thinice_Think;
	self.nextthink = time + 1 + random();
}

// ---------------------------------------------------------------------------
// The wind. Every so often it gets up, and then you want a fire, or something
// solid to the north of you.
// ---------------------------------------------------------------------------
float gust_next, gust_until, gust_tick, gust_told;

void Warm_Make(vector o)
{
	entity e = spawn();
	e.classname = "warm";
	setorigin(e, o);
}

float Gust_Sheltered(entity p)
{
	entity e;
	if (In_Town(p.origin))
		return TRUE;
	for (e = find(world, classname, "warm"); e; e = find(e, classname, "warm"))
		if (vlen(e.origin - p.origin) < 190)
			return TRUE;
	traceline(p.origin + '0 0 6', p.origin + '0 150 6', MOVE_NOMONSTERS, p);
	return trace_fraction < 1;
}

void Rime_Frame()
{
	entity p;
	if (!gust_next)
		gust_next = time + 50 + random() * 30;
	if (time > gust_next && !boss)
	{
		gust_next = time + 75 + random() * 50;
		gust_until = time + 10;
		gust_tick = time + 2.2;
		dread_want = 0.8;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.qdc_class && !In_Town(p.origin))
			{
				stuffcmd(p, "play qdc/gust.ogg\n");
				centerprint(p, gust_told ? "The wind is getting up" : "The wind is getting up\n\nFind a fire, or get something solid\nbetween you and the north");
			}
		gust_told = TRUE;
	}
	if (time > gust_until)
	{
		dread_want = 0.15;
		return;
	}
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0 || !p.qdc_class || time < gust_tick - 0.1 || Gust_Sheltered(p))
			continue;
		if (p.flags & FL_ONGROUND)
			p.velocity_y -= 260 * frametime;
		if (time > p.gust_hit)
		{
			p.gust_hit = time + 1;
			Fx_Apply(p, world, 0, 1, 0, FALSE);
			hit_kind = RES_COLD;
			T_Damage(p, world, 3, '0 0 0', 0, 0, FALSE);
			hit_kind = 0;
		}
	}
}

// ---------------------------------------------------------------------------
// A rope down the chimney: once you have been through the Long Cold, there is
// no need to do it twice.
// ---------------------------------------------------------------------------
void Drop_Think()
{
	entity p = Player_Near(self.origin, 54);
	self.nextthink = time + 0.1;
	if (!p || level_ending || !p.qdc_class)
	{
		self.count = 0;
		return;
	}
	if (!(deeds & DEED_COLD))
	{
		if (time > self.pain_finished)
			centerprint(p, "A chimney in the ice, going straight down\n\nThere is a hook here for a rope. The rope\nmust be at the other end.");
		self.pain_finished = time + 2;
		return;
	}
	self.count += 1;
	if (self.count == 1)
		centerprint(p, "The rope, and the Red Larder\n\nstay here to climb down");
	if (self.count < 16)
		return;
	sound(p, CHAN_AUTO, "doors/stndr1.wav", 0.7, ATTN_NONE);
	Team_Print("Down the rope");
	Level_Goto(PLACE_LARDER, FALSE, 1.2);
}

void qdc_drop()
{
	self.classname = "rope";
	setmodel(self, "progs/qdc_icehole.mdl");
	self.solid = SOLID_NOT;
	self.pvsflags = PVSF_IGNOREPVS;
	setorigin(self, self.origin - '0 0 23');
	self.think = Drop_Think;
	self.nextthink = time + 1;
}

// ---------------------------------------------------------------------------
// The Hoar-Father
// He is never the same for long. He stands still, shakes himself, and comes up
// as something else, and then you have a little while to work out what:
//   1  the cold: icicles where you stand, a ring of frost to jump, hail
//   2  the storm: a beam that hunts, bolts on everybody, a floor to be off
//   3  the butcher: gets hold of you, throws blood, calls the small ones
//   4  the avalanche: jumps, charges, and throws the mountain at you
// ---------------------------------------------------------------------------
#define HF_COME 0
#define HF_WALK 1
#define HF_SWIPE 2
#define HF_CHANGE 3
#define HF_A 4
#define HF_B 5
#define HF_C 6
#define HF_TIRED 7
#define HF_DIE 8
#define HF_HEALTH 7800

.float hf_form, hf_next, hf_mark, lk_form;

// Lightning on this spot, in a moment
void Bolt_Land()
{
	entity p, by = self.owner;
	if (by.health <= 0 || by.classname != "enemy")
	{
		remove(self);
		return;
	}
	te_lightning2(self, self.origin + '0 0 330', self.origin);
	sound(self, CHAN_AUTO, "shambler/sboom.wav", 0.8, 0.6);
	particle(self.origin, '0 0 5', 225, 50);
	entity oself = self;
	vector o = self.origin;
	float r = self.mi_radius, dmg = self.mi_damage;
	self = by;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && FlatDist(p.origin, o) < r && fabs(p.origin_z - o_z) < 90)
		{
			hit_kind = RES_STORM;
			BW_Hit(p, dmg, 60);
		}
	self = oself;
	remove(self);
}

void Bolt_Later(entity by, vector o, float dmg, float r, float delay)
{
	traceline(o + '0 0 20', o - '0 0 200', MOVE_NOMONSTERS, by);
	entity e = spawn();
	e.owner = by;
	e.mi_damage = dmg;
	e.mi_radius = r;
	setorigin(e, trace_endpos + '0 0 2');
	Mark(MARK_STORM, e.origin, r, delay);
	e.think = Bolt_Land;
	e.nextthink = time + delay;
}
void HLair_Think();

// The nearest point of a beam, for everybody: hurt whoever is in it
void Beam_Hurt(vector from, vector to, float wide, float dmg, float kind)
{
	entity p;
	vector dir = normalize(to - from);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.health <= 0 || !p.takedamage || time < p.bw_next)
			continue;
		float along = bound(0, (p.origin - from) * dir, vlen(to - from));
		if (vlen(from + dir * along - p.origin) < wide)
		{
			p.bw_next = time + 0.35;
			hit_kind = kind;
			BW_Hit(p, dmg, 40);
		}
	}
}

string HF_Say(float form)
{
	switch (form)
	{
	case 1: return "It comes up white, and the breath goes out of the room";
	case 2: return "It comes up crackling. The floor is humming";
	case 3: return "It comes up red, and not with its own";
	}
	return "It comes up black, and very big";
}

void HF_Become(float form)
{
	self.hf_form = form;
	setmodel(self, strcat("progs/qdc_hoar", ftos(form), ".mdl"));
	setsize(self, '-32 -32 -24', '32 32 64');
	self.effects = (form == 2) ? EF_DIMLIGHT : 0;
	self.hf_mark = self.health;
	self.hf_next = time + 32;
}

void HF_Slam(vector o, float dmg, float r)
{
	entity p;
	sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, 0.4);
	particle(o, '0 0 6', 100, 160);
	particle(o, '0 0 4', 44, 90);
	Team_Shake(o, 700, 0.6);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && FlatDist(p.origin, o) < r && fabs(p.origin_z - o_z) < 90)
			BW_Hit(p, dmg, 340);
}

void HF_Home()
{
	entity p, l = self.bw_lair;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = 0;
	l.health = min(1, self.health / self.max_health + 0.4);
	l.think = HLair_Think;
	l.nextthink = time + 6;
	boss = world;
	remove(self);
}

void HF_Choose(float d)
{
	float r = random();
	if (d < 110 && r < 0.55)
		BW_Set(HF_SWIPE, 0);
	else if (r < 0.7)
		BW_Set((self.count & 1) ? HF_A : HF_B, 0);
	else
		BW_Set(HF_C, 0);
	self.count += 1;
}

// ---- the cold
float HF_Cold(entity t, float f, float ph)
{
	float i;
	entity p;
	if (self.bw_mode == HF_A)
	{
		// Icicles, where everybody is and where they are about to be
		self.frame = 16 + min(7, f % 8);
		if (f == 2 || f == 9 || (f == 16 && ph > 1))
		{
			sound(self, CHAN_VOICE, "qdc/icecrack.ogg", 1, 0.3);
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0)
				{
					Icicle_Drop(self, p.origin, 24, 52, 1, TRUE);
					for (i = 0; i < 2 + ph; i++)
						Icicle_Drop(self, p.origin + p.velocity * 0.6 + [crandom() * 130, crandom() * 130, 0], 20, 46, 1 + random() * 0.4, TRUE);
				}
		}
		return f < ((ph > 1) ? 24 : 18);
	}
	if (self.bw_mode == HF_B)
	{
		// A ring of it, along the floor. Jump
		self.frame = 16 + min(7, floor(f * 0.6));
		if (f == 2)
			sound(self, CHAN_VOICE, "qdc/yeti.ogg", 1, 0.3);
		if (f == 9 || (f == 17 && ph > 1) || (f == 25 && ph > 2))
			Power_Cast(self, PW_FROST, t.origin, 24);
		return f < 12 + ph * 8;
	}
	// Hail: all over, except beside him
	self.frame = f % 8;
	if (f == 1)
		sound(self, CHAN_VOICE, "qdc/gust.ogg", 1, 0.3);
	if (f > 6 && f % 2 == 0)
		for (i = 0; i < 2 + ph; i++)
		{
			vector o = self.bw_lair.origin + [crandom() * 520, crandom() * 520, 0];
			if (vlen(o - self.origin) > 170)
				Icicle_Drop(self, o, 19, 44, 0.9, TRUE);
		}
	if (f == 6)
		Mark(MARK_GOOD, self.origin - '0 0 22', 150, 3);
	return f < 38;
}

// ---- the storm
float HF_Storm(entity t, float f, float ph)
{
	entity p;
	vector from = self.origin + '0 0 90';
	if (self.bw_mode == HF_A)
	{
		// A beam. It turns after you, but not as fast as you can run
		self.frame = 16 + min(5, f);
		if (f == 1)
		{
			self.bw_dir = FlatDir(self.origin, t.origin);
			sound(self, CHAN_VOICE, "shambler/sattck1.wav", 1, 0.3);
		}
		if (f < 8)
		{
			self.bw_dir = FlatDir(self.origin, t.origin);
			float i;
			for (i = 1; i < 14; i++)
				particle(self.origin + self.bw_dir * i * 50 - '0 0 18', '0 0 1', 225, 3);
		}
		else if (f < 26 + ph * 4)
		{
			float want = vectoyaw(t.origin - self.origin), now = vectoyaw(self.bw_dir), turn = want - now;
			while (turn > 180) turn -= 360;
			while (turn < -180) turn += 360;
			now += bound(-5 - ph, turn, 5 + ph);
			self.bw_dir = [cos(now * M_PI / 180), sin(now * M_PI / 180), 0];
			self.angles_y = now;
			vector low = self.origin + '0 0 6';
			traceline(low, low + self.bw_dir * 900, MOVE_NOMONSTERS, self);
			vector end = trace_endpos;
			te_lightning2(self, from, end);
			particle(end, '0 0 2', 225, 10);
			if (f % 5 == 3)
				sound(self, CHAN_WEAPON, "shambler/sboom.wav", 1, 0.4);
			Beam_Hurt(low, end, 34, 12, RES_STORM);
		}
		return f < 30 + ph * 4;
	}
	if (self.bw_mode == HF_B)
	{
		// One each, three times over
		self.frame = 16 + f % 8;
		if (f == 1)
			sound(self, CHAN_VOICE, "qdc/yeti.ogg", 1, 0.3);
		if (f % 9 == 3 && f < 30)
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0)
				{
					Bolt_Later(self, p.origin + p.velocity * 0.3, 25, 70, 0.75);
					if (ph > 1)
						Bolt_Later(self, p.origin + p.velocity * 0.9, 25, 70, 1.05);
				}
		return f < 32;
	}
	// The whole floor, except right under his nose
	self.frame = 16 + min(4, floor(f / 4));
	if (f == 1)
	{
		sound(self, CHAN_VOICE, "shambler/sattck1.wav", 1, 0.2);
		Mark(MARK_STORM, self.origin - '0 0 22', 560, 1.9);
		Mark(MARK_GOOD, self.origin - '0 0 21', 130, 1.9);
	}
	if (f < 19)
	{
		float a = random() * 6.283, r = 140 + random() * 420;
		particle(self.origin + [cos(a) * r, sin(a) * r, -18], '0 0 5', 225, 14);
	}
	if (f == 19)
	{
		self.frame = 23;
		sound(self, CHAN_WEAPON, "ambience/thunder1.wav", 1, 0.2);
		Team_Shake(self.origin, 900, 0.7);
		float k;
		for (k = 0; k < 12; k++)
		{
			vector q = self.origin + [cos(k * 0.5236) * 430, sin(k * 0.5236) * 430, -10];
			te_lightning2(self, from, q);
		}
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && (p.flags & FL_ONGROUND) && FlatDist(p.origin, self.origin) > 130 && FlatDist(p.origin, self.origin) < 560)
			{
				hit_kind = RES_STORM;
				BW_Hit(p, 34, 120);
			}
	}
	return f < 27;
}

// ---- the butcher
float HF_Butcher(entity t, float f, float ph)
{
	float i;
	entity e;
	if (self.bw_mode == HF_A)
	{
		// It comes for one of you, and doesn't let go at once
		if (!self.ag_loosed)
		{
			self.frame = 8 + f % 8;
			if (f == 1)
				sound(self, CHAN_VOICE, "qdc/yeti.ogg", 1, 0.3);
			Mon_Face();
			movetogoal(17 + ph * 2);
			movetogoal(6);
			if (FlatDist(self.origin, t.origin) < 92 && fabs(t.origin_z - self.origin_z) < 60 && t.takedamage && time > t.protect_until)
			{
				self.ag_loosed = 1;
				self.ag_bird = t;
				self.m_f = 0;
				sound(self, CHAN_WEAPON, "demon/dhit2.wav", 1, 0.4);
				centerprint(t, "It has got hold of you");
			}
			return f < 26;
		}
		e = self.ag_bird;
		self.frame = 20 + (f % 3);
		if (e.health <= 0 || e.classname != "player")
		{
			self.ag_loosed = 0;
			return FALSE;
		}
		makevectors([0, self.angles_y, 0]);
		e.flags = e.flags - (e.flags & FL_ONGROUND);
		e.velocity = (self.origin + v_forward * 62 + '0 0 40' - e.origin) * 8;
		if (f % 4 == 2)
		{
			BW_Hit(e, 9, 0);
			Blood_Kind(BLOOD_RED, e.origin, '0 0 1', 40);
			self.health = min(self.max_health, self.health + self.max_health * 0.006);
		}
		if (f >= 13)
		{
			// Away with it
			self.ag_loosed = 0;
			e.velocity = v_forward * 520 + '0 0 260';
			sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, 0.5);
			return FALSE;
		}
		return TRUE;
	}
	if (self.bw_mode == HF_B)
	{
		// What is in its mouth, over everybody in front of it
		self.frame = 16 + min(7, floor(f * 0.7));
		if (f < 6)
		{
			Mon_Face();
			self.bw_dir = FlatDir(self.origin, t.origin);
		}
		if (f == 6 || f == 10 || (f == 14 && ph > 1))
		{
			sound(self, CHAN_WEAPON, "zombie/z_shot1.wav", 1, 0.4);
			for (i = 0; i < 9; i++)
			{
				entity m = Mon_Shoot('40 0 40', self.origin + self.bw_dir * 300 - '0 0 10', 330, "progs/zom_gib.mdl", 11, (i - 4) * 12 + ((f == 10) ? 6 : 0));
				m.mi_pois = 4;
				m.avelocity = '300 500 0';
				m.noise = "zombie/z_miss.wav";
			}
		}
		return f < 14 + ph * 2;
	}
	// The small ones are always hungry
	self.frame = 16 + min(5, floor(f / 3));
	if (f == 2)
		sound(self, CHAN_VOICE, "qdc/whelp.ogg", 1, 0);
	if (f == 12)
	{
		float n = 0;
		for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
			if (e != self && e.health > 0 && vlen(e.origin - self.origin) < 1100)
				n++;
		for (i = 0; i < 3 + party_size && n < 9; i++)
		{
			vector at = BW_Spot(t.origin, 250 + random() * 110);
			if (Spot_Occupied(at))
				continue;
			e = Mon_Create(MON_WHELP, at, 0, TRUE);
			Mon_Lesser(e);
			monsters_total += 1;
			n++;
		}
	}
	return f < 18;
}

// ---- the avalanche
float HF_Avalanche(entity t, float f, float ph)
{
	entity p;
	float g;
	if (self.bw_mode == HF_A)
	{
		// Three jumps, each at whoever is nearest. The mark is where it lands
		g = f % 13;
		if (g == 1)
		{
			t = self.enemy;
			self.bw_dir = t.origin + t.velocity * 0.35;
			if (vlen(self.bw_dir - self.bw_lair.origin) > self.bw_lair.height)
				self.bw_dir = t.origin;
			Mark(MARK_FIRE, self.bw_dir - '0 0 22', 140, 1);
			self.angles_y = vectoyaw(self.bw_dir - self.origin);
			self.frame = 16;
		}
		if (g == 4)
		{
			sound(self, CHAN_VOICE, "demon/djump.wav", 1, 0.4);
			self.flags = self.flags - (self.flags & FL_ONGROUND);
			setorigin(self, self.origin + '0 0 1');
			self.velocity = (self.bw_dir - self.origin) * (1 / 0.62);
			self.velocity_z = 250;
		}
		if (g > 4 && g < 11)
			self.frame = 19;
		if (g > 4 && g < 11 && (self.flags & FL_ONGROUND) && !self.ag_loosed)
		{
			self.ag_loosed = 1;
			self.velocity = '0 0 0';
			HF_Slam(self.origin - '0 0 20', 29, 142);
			self.frame = 23;
			// The last of them shakes the hall: off the ground, or seeing stars
			if (f > 13 * (1 + (ph > 1)))
				Stomp(self, self.origin, 16, 560, 1.3);
			else if (ph > 1)
				Bell_Ring(self, self.origin, 16, 420);
		}
		if (g == 12)
			self.ag_loosed = 0;
		return f < 13 * (2 + (ph > 1));
	}
	if (self.bw_mode == HF_B)
	{
		// Straight through, and it can't turn
		if (f == 1)
			sound(self, CHAN_VOICE, "qdc/yeti.ogg", 1, 0.3);
		if (f < 9)
		{
			self.frame = 16;
			Mon_Face();
			self.bw_dir = FlatDir(self.origin, t.origin);
			for (g = 1; g < 15; g++)
				particle(self.origin + self.bw_dir * g * 50 - '0 0 18', '0 0 0.6', 251, 3);
			return TRUE;
		}
		self.frame = 8 + f % 8;
		for (g = 0; g < 4; g++)
			if (!walkmove(vectoyaw(self.bw_dir), 15))
			{
				// Into the wall, and it takes a moment to remember who it is
				HF_Slam(self.origin + self.bw_dir * 30 - '0 0 20', 18, 120);
				sound(self, CHAN_VOICE, "qdc/yetihurt.ogg", 1, 0.3);
				BW_Set(HF_TIRED, 0);
				return TRUE;
			}
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && time > p.bw_next && FlatDist(p.origin, self.origin) < 70 && fabs(p.origin_z - self.origin_z) < 80)
			{
				p.bw_next = time + 0.8;
				BW_Hit(p, 32, 480);
			}
		return f < 26;
	}
	// The mountain, in pieces
	self.frame = 16 + min(7, f % 8);
	Mon_Face();
	if (f % 8 == 5)
	{
		sound(self, CHAN_WEAPON, "weapons/grenade.wav", 1, 0.4);
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0)
			{
				vector o = p.origin + p.velocity * 0.6;
				Mark(MARK_FIRE, o - '0 0 22', 90, 0.9);
				entity m = Ice_Lob(self, self.origin + '0 0 110', o, 24, 100, (ph > 1) ? 6 : 0);
				m.scale = 0.6;
			}
	}
	return f < 24;
}

void HF_Think()
{
	entity p, t = self.enemy;
	float d, f, ph = BW_Phase(), i, on;
	self.nextthink = time + 0.1;
	self.hitstop_until = 0;
	Flash_Update(self);
	if (self.bw_mode == HF_DIE)
	{
		self.m_f += 1;
		f = self.m_f;
		self.velocity = '0 0 0';
		self.frame = 28 + min(9, floor(f / 4));
		// Through all of them once more, and out
		if (f < 24 && f % 5 == 1)
		{
			setmodel(self, strcat("progs/qdc_hoar", ftos(1 + floor(f / 5) % 4), ".mdl"));
			setsize(self, '-32 -32 -24', '32 32 64');
			particle(self.origin + '0 0 40', '0 0 4', 44, 120);
		}
		if (f == 40)
			Boss_Gone_Hall(self.bw_lair);
		if (f == 60)
			MakeCorpse(self, "");
		return;
	}
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = bound(0.001, self.health / self.max_health, 1);
	if (time > self.bs_pillar)
	{
		self.bs_pillar = time + 6;
		Boss_Tell();
	}
	if (!t || t.health <= 0 || t.classname != "player" || (self.bw_mode == HF_WALK && random() < 0.02))
	{
		t = world;
		d = 99999;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (p.health > 0 && vlen(p.origin - self.bw_lair.origin) < self.bw_lair.height + 300 && vlen(p.origin - self.origin) * (0.6 + random()) < d)
			{
				t = p;
				d = vlen(p.origin - self.origin);
			}
		self.enemy = self.goalentity = t;
	}
	if (!t)
	{
		if (!self.kp_last)
			self.kp_last = time;
		self.frame = floor(time * 8) % 8;
		if (time > self.kp_last + 4)
			HF_Home();
		return;
	}
	self.kp_last = 0;
	d = FlatDist(self.origin, t.origin) - 32;
	self.m_f += 1;
	f = self.m_f;
	switch (self.bw_mode)
	{
	case HF_COME:
		self.frame = f % 8;
		Mon_Face();
		if (f == 6)
		{
			sound(self, CHAN_VOICE, "qdc/yeti.ogg", 1, 0);
			Team_Shake(self.origin, 900, 0.5);
		}
		if (f > 18)
		{
			self.takedamage = DAMAGE_AIM;
			BW_Set(HF_CHANGE, 0);
		}
		return;

	case HF_WALK:
		self.frame = 8 + f % 8;
		self.yaw_speed = 34;
		Mon_Face();
		// A fifth of its health, or half a minute: it has had enough of being this
		if (time > self.hf_next || self.health < self.hf_mark - self.max_health * 0.17)
		{
			BW_Set(HF_CHANGE, 0);
			return;
		}
		if (d > 70)
			movetogoal((7 + ph + (self.hf_form == 4) * 2) * autocvar_qdc_enemy_speed);
		if (time > self.bw_next)
			HF_Choose(d);
		return;

	case HF_SWIPE:
		self.frame = 16 + min(7, floor(f * 0.8));
		if (f < 4)
			Mon_Face();
		if (f == 5 || f == 9)
		{
			makevectors([0, self.angles_y, 0]);
			sound(self, CHAN_WEAPON, "shambler/smack.wav", 1, 0.5);
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && FlatDist(p.origin, self.origin) < 128 && FlatDir(self.origin, p.origin) * v_forward > 0.1 && fabs(p.origin_z - self.origin_z) < 80)
				{
					if (self.hf_form == 1) hit_cold = 1;
					if (self.hf_form == 2) hit_kind = RES_STORM;
					BW_Hit(p, 22, 260);
				}
		}
		if (f >= 12)
		{
			self.bw_next = time + 0.7;
			BW_Set(HF_WALK, 0);
		}
		return;

	case HF_CHANGE:
		// Shaking. Nothing you do to it now counts for much
		self.velocity = [0, 0, self.velocity_z];
		self.frame = 24 + (f & 3);
		self.angles_y += (f & 1) ? 14 : -14;
		if (f == 1)
		{
			sound(self, CHAN_VOICE, "qdc/yetihurt.ogg", 1, 0.2);
			self.st_armor = 60;
			// not the same as the last two times
			i = 1 + floor(random() * 4);
			while (i == self.hf_form || i == self.bw_fade)
				i = 1 + floor(random() * 4);
			self.bw_fade = self.hf_form;
			self.ag_loosed = 0;
			self.lk_form = i;
		}
		i = self.lk_form;
		particle(self.origin + [crandom() * 40, crandom() * 40, random() * 90], randomvec() * 6, (i == 1) ? 44 : ((i == 2) ? 225 : ((i == 3) ? 73 : 4)), 40);
		if (f == 13)
		{
			HF_Become(i);
			particle(self.origin + '0 0 40', '0 0 5', (i == 1) ? 44 : ((i == 2) ? 225 : ((i == 3) ? 73 : 4)), 250);
			sound(self, CHAN_VOICE, "qdc/yeti.ogg", 1, 0);
			sound(self, CHAN_BODY, "qdc/icebreak.ogg", 1, 0.2);
			Team_Shake(self.origin, 900, 0.5);
			Team_Print(HF_Say(i));
			for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
				if (p.health > 0 && FlatDist(p.origin, self.origin) < 150)
					BW_Hit(p, 12, 420);
		}
		if (f >= 22)
		{
			self.st_armor = 0;
			self.bw_next = time + 0.5;
			BW_Set(HF_WALK, 0);
		}
		return;

	case HF_TIRED:
		self.frame = 24 + min(3, floor(f / 5));
		self.velocity = [0, 0, self.velocity_z];
		if (f % 3 == 0)
			particle(self.origin + [crandom() * 20, crandom() * 20, 100], '0 0 1', 111, 6);
		if (f >= 20)
		{
			self.bw_next = time + 0.3;
			BW_Set(HF_WALK, 0);
		}
		return;
	}
	// One of the things only this form does
	if (self.bw_mode != HF_B || self.hf_form != 4)
		if (self.flags & FL_ONGROUND)
			self.velocity = [0, 0, self.velocity_z];
	if (self.hf_form <= 2)
		Mon_Face();
	if (self.hf_form == 1) on = HF_Cold(t, f, ph);
	else if (self.hf_form == 2) on = HF_Storm(t, f, ph);
	else if (self.hf_form == 3) on = HF_Butcher(t, f, ph);
	else on = HF_Avalanche(t, f, ph);
	if (!on)
	{
		self.ag_loosed = 0;
		self.bw_next = time + 1.5 - ph * 0.3;
		BW_Set(HF_WALK, 0);
	}
}

void HF_Pain(entity attacker, float damage)
{
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 3;
	sound(self, CHAN_BODY, "qdc/yetihurt.ogg", 0.8, 0.5);
}

// Everything it called goes with it, and what it was worth is on the floor.
void Lair_Spoils(entity attacker, vector o, float n, float first)
{
	entity e, nx;
	float i;
	Fx_Clear(self);
	if (attacker.classname == "player")
		attacker.qdc_kills += 1;
	Xp_Kill(self);
	for (e = find(world, classname, "enemy"); e; e = nx)
	{
		nx = find(e, classname, "enemy");
		if (e != self && vlen(e.origin - o) < 1300)
		{
			dmg_explosive = TRUE;
			T_Damage(e, world, 5000, '0 0 1', 200, 0, TRUE);
			dmg_explosive = FALSE;
		}
	}
	for (i = 0; i < n; i++)
		Loot_EnemyDrop(o + [crandom() * 90, crandom() * 90, 10], 1, 0);
	Boss_Prize(o + '40 0 16', first);
	Loot_Drop(Gem_Random(0.7), o + '0 30 16');
}

void Boss_Gone_Hall(entity lair)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_bossstat = 0;
	boss = world;
	if (lair.target != "")
		Use_All(lair.target, world);
}

void HF_Die(entity attacker, float overkill, float heavy)
{
	vector o = self.origin;
	self.bw_mode = HF_DIE;
	self.m_f = 0;
	self.clickable = FALSE;
	self.solid = SOLID_NOT;
	self.takedamage = DAMAGE_NO;
	self.effects = 0;
	self.nextthink = time + 0.1;
	sound(self, CHAN_VOICE, "qdc/yetidie.ogg", 1, 0);
	Lair_Spoils(attacker, o, 6, !(deeds & DEED_FATHER));
	Rune_Drop(o + '-40 20 16', 1);
	Letter_Drop(o + '0 -90 16', 0);
	Epic_Drop(o + '0 -50 16', (deeds & DEED_FATHER) ? 0.15 : 0.5);
	Graft_Boss(o + '-60 -40 16', "The Hoar-Father");
	Team_Print((deeds & DEED_FATHER) ? "The Hoar-Father is dead\n\nagain. There was another one waiting" : "The Hoar-Father is dead\n\nThe strap on its leg has a ring on it, and\nthe ring has a name on it, and somebody\nhas gone to the trouble of filing it off");
	Deeds_Set(deeds | DEED_FATHER);
}

void HLair_Think()
{
	self.nextthink = time + 0.2;
	entity p = Player_Near(self.origin, self.height - 60), e;
	if (!p || !p.qdc_class || boss)
		return;
	e = spawn();
	boss = e;
	e.classname = "enemy";
	e.netname = "The Hoar-Father";
	e.bw_lair = self;
	e.qdc_mon = MON_YETI;
	setmodel(e, "progs/qdc_hoar1.mdl");
	setsize(e, '-32 -32 -24', '32 32 64');
	Gore_Set(e, "horror", BLOOD_RED);
	e.solid = SOLID_SLIDEBOX;
	e.movetype = MOVETYPE_STEP;
	e.flags = FL_MONSTER;
	e.pvsflags = PVSF_IGNOREPVS;
	e.takedamage = DAMAGE_NO;
	e.clickable = TRUE;
	e.health = HF_HEALTH * BOSS_TOUGH * autocvar_qdc_enemy_health * Threat_Health(Threat()) / Threat_Health(1);
	Boss_Ready(e);
	e.max_health = e.health;
	if (self.health)
		e.health = e.max_health * self.health;
	e.m_heavybody = 0.001;
	e.xp_base = 480;
	e.enemy = e.goalentity = p;
	e.th_pain = HF_Pain;
	e.th_die = HF_Die;
	e.colormod = e.qdc_tint = '1 1 1';
	e.hf_form = 0;
	e.hf_mark = e.health;
	entity oself = self;
	self = e;
	setorigin(self, self.bw_lair.origin + '0 60 4');
	droptofloor();
	self.angles_y = vectoyaw(p.origin - self.origin);
	BW_Set(HF_COME, 0);
	self.think = HF_Think;
	self.nextthink = time + 0.1;
	Boss_Tell();
	self = oself;
	Team_Print("THE HOAR-FATHER\n\nWatch it when it shakes. Look what comes up");
	self.think = SUB_Null;
	self.nextthink = 0;
}

// height: how far it goes from here. target: what opens when it is dead
void qdc_hoarlair()
{
	float i;
	for (i = 1; i <= 4; i++)
		precache_model(strcat("progs/qdc_hoar", ftos(i), ".mdl"));
	self.classname = "hoarlair";
	self.solid = SOLID_NOT;
	self.think = HLair_Think;
	self.nextthink = time + 2;
}
