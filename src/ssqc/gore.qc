// gore.qc
// Blood, gibs and corpses.
// The rule from the design doc: overkill decides how a body breaks.
// A light kill drops a corpse; a heavy kill bursts the body into gibs.

// Everything that came out of Quake bleeds red. What came with the crash, and
// what it grew into, doesn't.
float Mon_Big(float t);
#define BLOOD_RED 0
#define BLOOD_GREEN 1
#define BLOOD_VIOLET 2
#define BLOOD_AMBER 3
#define BLOOD_BILE 4
.float blood;
.string gib_model;       // what it comes apart into (tools/make_gibs.py); every frame is another piece
.float gib_pieces;
.float gib_stony;        // it was a big rock: big pieces, and no wet noise

void Gore_Precache()
{
	precache_model("progs/qdc_cleaver.mdl");           // (the Carver throws his)
	float i, n = tokenize("knight hellknight soldier enforcer dog zombie ogre scrag fiend spawn vore shambler husk crab treant floater marine horror stone splat");
	for (i = 0; i < n; i++)
		precache_model(strcat("progs/qdc_gib_", argv(i), ".mdl"));
}

void Gore_Set(entity e, string kind, float colour)
{
	e.gib_model = strcat("progs/qdc_gib_", kind, ".mdl");
	e.gib_pieces = (kind == "husk") ? 3 : 4;
	e.blood = colour;
}

float Mon_Big(float t);
void Blood_Kind(float kind, vector org, vector dir, float amount)
{
	string s = "qdc.blood_red";
	if (kind == BLOOD_GREEN) s = "qdc.blood_green";
	if (kind == BLOOD_VIOLET) s = "qdc.blood_violet";
	if (kind == BLOOD_AMBER) s = "qdc.blood_amber";
	if (kind == BLOOD_BILE) s = "qdc.blood_bile";
	pointparticles(particleeffectnum(s), org, dir * 110 + '0 0 90', amount);
}
void Blood_Spray(vector org, vector dir, float amount) { Blood_Kind(BLOOD_RED, org, dir, amount); }

// Gibs can be kicked: walk into one and it flies away from you.
void Gib_Touch()
{
	if (other.classname == "player")
	{
		vector push = FlatDir(other.origin, self.origin);
		float speed = 220 + vlen(other.velocity) * 0.9;
		self.velocity = push * speed + '0 0 1' * (140 + random() * 120);
		self.avelocity = randomvec() * 700;
		self.flags = self.flags - (self.flags & FL_ONGROUND);
		if (time > self.splat_time)
		{
			Blood_Kind(self.blood, self.origin, push, 5);
			sound(self, CHAN_BODY, "zombie/z_miss.wav", 0.6, ATTN_NORM);
			self.splat_time = time + 0.25;
		}
		return;
	}

	// Smack into the world: leave a smear of blood if it hit hard.
	if (other == world && vlen(self.velocity) > 160 && time > self.splat_time)
	{
		Blood_Kind(self.blood, self.origin, '0 0 -0.6', 6);
		self.splat_time = time + 0.3;
	}
}

// There are never more than this many pieces lying about: the oldest go first.
#define GIBS_MAX 48
entity gib_ring[GIBS_MAX];
float gib_next;

// Pieces shrink away at the end rather than blink out.
void Gib_Fade()
{
	self.scale -= 0.12;
	if (self.scale <= 0.15)
	{
		self.classname = "";       // (ThrowGib still has it in its ring)
		remove(self);
		return;
	}
	self.nextthink = time + 0.05;
}

entity ThrowGib(string gibmodel, vector org, vector dir, float force)
{
	entity g = gib_ring[gib_next];
	if (g && g.classname == "gib" && g.count == 1 + gib_next)
		remove(g);
	g = spawn();
	gib_ring[gib_next] = g;
	g.count = 1 + gib_next;
	gib_next = (gib_next + 1) % GIBS_MAX;
	g.classname = "gib";
	setmodel(g, gibmodel);
	setsize(g, '-3 -3 -2', '3 3 3');
	setorigin(g, org + randomvec() * 8);
	g.scale = autocvar_qdc_gib_scale * (0.75 + random() * 0.45);
	g.movetype = MOVETYPE_BOUNCE;
	g.solid = SOLID_TRIGGER;
	g.touch = Gib_Touch;

	// Along the hit direction, and low: they shouldn't fly up in front of the
	// ones you are still fighting.
	g.velocity = dir * force * (0.4 + random() * 0.6)
		+ randomvec() * force * 0.35
		+ '0 0 1' * (90 + random() * 130);
	g.avelocity = randomvec() * 700;
	g.frame = 0;

	g.think = Gib_Fade;
	g.nextthink = time + autocvar_qdc_gib_time * (0.7 + random() * 0.6);
	return g;
}

// One of victim's own pieces
void Gib_Piece(entity victim, float n, vector org, vector dir, float force)
{
	entity g;
	if (victim.gib_model == "")
	{
		g = ThrowGib((n & 1) ? "progs/gib1.mdl" : "progs/gib3.mdl", org, dir, force);
		g.scale = g.scale * 0.6;            // Quake's own are large
		return;
	}
	g = ThrowGib(victim.gib_model, org, dir, force);
	g.frame = n % victim.gib_pieces;
	g.blood = victim.blood;
	g.angles = [0, random() * 360, 0];
	if (Mon_Big(victim.qdc_mon) || victim.qdc_elite)
		g.scale = g.scale * 1.25;
	if (victim.qdc_lesser)
		g.scale = g.scale * 0.85;
	if (victim.gib_stony)
		g.scale = g.scale * 1.7;            // there was a great deal of it
}

// And what it leaves on the floor, in its own colour. These stay longer than the
// pieces do, but there is a limit to them too.
#define SPLATS_MAX 40
entity splat_ring[SPLATS_MAX];
float splat_next;
void Splat(vector org, float kind, float size)
{
	traceline(org, org - '0 0 90', MOVE_NOMONSTERS, world);
	if (trace_fraction == 1 || trace_startsolid || trace_plane_normal_z < 0.9 || (trace_ent && trace_ent.classname != "room"))
		return;
	entity g = splat_ring[splat_next];
	if (g && g.classname == "splat" && g.count == 1 + splat_next)
		remove(g);
	g = spawn();
	splat_ring[splat_next] = g;
	g.count = 1 + splat_next;
	splat_next = (splat_next + 1) % SPLATS_MAX;
	g.classname = "splat";
	setmodel(g, "progs/qdc_gib_splat.mdl");
	setsize(g, '0 0 0', '0 0 0');
	setorigin(g, trace_endpos + [0, 0, 0.1 + (splat_next % 5) * 0.06]);
	g.frame = kind;
	g.angles = [0, random() * 360, 0];
	g.scale = size * (0.85 + random() * 0.4);
	g.solid = SOLID_NOT;
	g.think = Gib_Fade;
	g.nextthink = time + autocvar_qdc_gib_time * 3;
}

// Blow an entity apart. The entity itself becomes its flying head.
void GibExplode(entity victim, string headmodel, vector dir, float force)
{
	vector org = victim.origin + '0 0 8';
	float i, first = floor(random() * 4);
	float count = victim.qdc_lesser ? autocvar_qdc_gib_count * 0.5 : autocvar_qdc_gib_count;

	sound(victim, CHAN_VOICE, (victim.gib_stony) ? "qdc/rubble.ogg" : "player/udeath.wav", 1, ATTN_NORM);
	Blood_Kind(victim.blood, org, dir, 34);
	Blood_Kind(victim.blood, org + '0 0 12', '0 0 0', 16);
	Splat(org, victim.blood, victim.qdc_lesser ? 0.8 : ((Mon_Big(victim.qdc_mon) || victim.qdc_elite) ? 1.8 : 1.15));
	for (i = 0; i < count; i++)
		Gib_Piece(victim, first + i, org, dir, force);

	// The victim's entity becomes its head, which keeps flying.
	setmodel(victim, (headmodel == "") ? victim.gib_model : headmodel);
	setsize(victim, '-4 -4 -2', '4 4 6');
	victim.frame = (headmodel == "" && victim.gib_pieces) ? victim.gib_pieces - 1 : 0;
	victim.scale = autocvar_qdc_gib_scale * ((headmodel == "") ? 1.2 : 0.75);
	if (victim.gib_stony)
		victim.scale = victim.scale * 1.6;
	victim.classname = "gib";
	victim.takedamage = DAMAGE_NO;
	victim.solid = SOLID_TRIGGER;
	victim.movetype = MOVETYPE_BOUNCE;
	victim.touch = Gib_Touch;
	victim.th_pain = Pain_None;
	victim.velocity = dir * force * 0.7 + '0 0 1' * (130 + random() * 120);
	victim.avelocity = randomvec() * 600;
	victim.flags = victim.flags - (victim.flags & FL_ONGROUND);
	victim.hitstop_until = 0;
	victim.colormod = '0 0 0';
	victim.flash_until = 0;
	victim.think = Gib_Fade;
	victim.nextthink = time + autocvar_qdc_gib_time * (0.8 + random() * 0.6);
}

// Gold sparks, rising: a level gained, something good found
void Glory(vector org, float amount)
{
	pointparticles(particleeffectnum("qdc.rise"), org, '0 0 40', amount);
}
