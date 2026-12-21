// gore.qc
// Blood, gibs and corpses.
// The rule from the design doc: overkill decides how a body breaks.
// A light kill drops a corpse; a heavy kill bursts the body into gibs.

void Blood_Spray(vector org, vector dir, float amount)
{
	te_blood(org, dir * 120 + '0 0 60', amount);
	particle(org, dir * 6 + '0 0 4', 73, amount * 2);
}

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
			Blood_Spray(self.origin, push, 6);
			sound(self, CHAN_BODY, "zombie/z_miss.wav", 0.6, ATTN_NORM);
			self.splat_time = time + 0.25;
		}
		return;
	}

	// Smack into the world: leave a smear of blood if it hit hard.
	if (other == world && vlen(self.velocity) > 160 && time > self.splat_time)
	{
		particle(self.origin, '0 0 0', 73, 24);
		self.splat_time = time + 0.3;
	}
}

entity ThrowGib(string gibmodel, vector org, vector dir, float force)
{
	entity g = spawn();
	g.classname = "gib";
	setmodel(g, gibmodel);
	setsize(g, '-3 -3 -2', '3 3 3');
	setorigin(g, org + randomvec() * 10);
	g.scale = autocvar_qdc_gib_scale * (0.8 + random() * 0.5);
	g.movetype = MOVETYPE_BOUNCE;
	g.solid = SOLID_TRIGGER;
	g.touch = Gib_Touch;

	// Mostly along the hit direction, with a big random spread and lift.
	g.velocity = dir * force * (0.5 + random() * 0.8)
		+ randomvec() * force * 0.55
		+ '0 0 1' * (150 + random() * 220);
	g.avelocity = randomvec() * 900;
	g.frame = 0;

	g.think = SUB_Remove;
	g.nextthink = time + autocvar_qdc_gib_time + random() * 10;
	return g;
}

// Blow an entity apart. The entity itself becomes its flying head.
void GibExplode(entity victim, string headmodel, vector dir, float force)
{
	vector org = victim.origin + '0 0 8';
	float i;
	float count = autocvar_qdc_gib_count;

	sound(victim, CHAN_VOICE, "player/udeath.wav", 1, ATTN_NORM);

	// Huge bursts of blood in several directions.
	Blood_Spray(org, dir, 60);
	Blood_Spray(org + '0 0 16', randomvec(), 40);
	Blood_Spray(org - '0 0 12', -dir, 30);

	for (i = 0; i < count; i++)
	{
		float r = random();
		if (r < 0.4)
			ThrowGib("progs/gib1.mdl", org, dir, force);
		else if (r < 0.75)
			ThrowGib("progs/gib2.mdl", org, dir, force);
		else
			ThrowGib("progs/gib3.mdl", org, dir, force);
	}

	// The victim's entity becomes its head, which keeps flying.
	setmodel(victim, headmodel);
	setsize(victim, '-4 -4 -2', '4 4 6');
	victim.frame = 0;
	victim.scale = autocvar_qdc_gib_scale;
	victim.classname = "gib";
	victim.takedamage = DAMAGE_NO;
	victim.solid = SOLID_TRIGGER;
	victim.movetype = MOVETYPE_BOUNCE;
	victim.touch = Gib_Touch;
	victim.th_pain = Pain_None;
	victim.velocity = dir * force * 1.2 + '0 0 1' * (300 + random() * 200);
	victim.avelocity = randomvec() * 600;
	victim.flags = victim.flags - (victim.flags & FL_ONGROUND);
	victim.hitstop_until = 0;
	victim.colormod = '0 0 0';
	victim.flash_until = 0;
	victim.think = SUB_Remove;
	victim.nextthink = time + autocvar_qdc_gib_time + random() * 10;
}
