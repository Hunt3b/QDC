// ropes.qc
// The ropes in the Grike. Jump at one and you have hold of it; it swings further with you
// on it; jump again and you let go, and go on the way it was going. As many as like can
// hang on the same one. Whoever misses falls a good long way, is hurt, and is put back
// where they last stood (Player_CheckHazard in campaign.qc).
// (The rope itself is drawn by src/csqc/ropes.qc.)

.entity rope_on;             // what a hero is hanging from
.float rope_free;            // won't take hold again before this
.float rope_jump;            // the key is still down from the jump that got them here
.float rope_told;
.vector rope_from;           // where they caught it,
.float rope_since;           // and when

float Rope_Send(entity to, float flags)
{
	entity p;
	float n = 0;
	WriteByte(MSG_ENTITY, CSENT_ROPE);
	WriteCoord(MSG_ENTITY, self.origin_x);
	WriteCoord(MSG_ENTITY, self.origin_y);
	WriteCoord(MSG_ENTITY, self.origin_z);
	WriteFloat(MSG_ENTITY, self.rp_len);
	WriteFloat(MSG_ENTITY, self.rp_phase);
	WriteFloat(MSG_ENTITY, self.rp_was);
	WriteFloat(MSG_ENTITY, self.rp_to);
	WriteFloat(MSG_ENTITY, self.rp_at);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.rope_on == self && n < ROPE_RIDERS)
		{
			WriteEntity(MSG_ENTITY, p);
			n++;
		}
	for (; n < ROPE_RIDERS; n++)
		WriteEntity(MSG_ENTITY, world);
	return TRUE;
}

float Place_Bottom() { return (place_num == PLACE_CLINTS || place_num == PLACE_GRIKE) ? -230 : -600; }

// Somebody has taken hold, or let go
void Rope_Weigh(entity r)
{
	entity p;
	float n = 0;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		n += (p.rope_on == r);
	r.rp_was = Rope_Reach(r, time);
	r.rp_at = time;
	r.rp_to = n ? ROPE_RIDE : ROPE_IDLE;
	r.SendFlags = 1;
}

void Rope_LetGo(entity p, float leap)
{
	entity r = p.rope_on;
	if (!r)
		return;
	p.rope_on = world;
	p.rope_free = time + 0.45;
	p.movetype = MOVETYPE_WALK;
	p.velocity = (Rope_End(r, time) - Rope_End(r, time - 0.03)) * (1 / 0.03);
	if (leap)
	{
		// On from wherever it was going, and a bit of a kick
		p.velocity_y *= 1.12;
		p.velocity_z = max(p.velocity_z, 0) * 0.6 + 215;
		sound(p, CHAN_VOICE, "player/plyrjmp8.wav", 0.7, ATTN_NORM);
	}
	Rope_Weigh(r);
}

void Rope_Take(entity p, entity r)
{
	p.rope_on = r;
	if (cvar("qt_rope")) bprint(sprintf("T%g took at %v rope end %v\n", time, p.origin, Rope_End(r, time))); // TEST
	p.rope_jump = TRUE;
	p.rope_from = p.origin;
	p.rope_since = time;
	p.movetype = MOVETYPE_NONE;
	p.flags -= p.flags & FL_ONGROUND;
	p.velocity = '0 0 0';
	p.dash_until = 0;
	sound(p, CHAN_ITEM, "qdc/creak.ogg", 0.8, ATTN_NORM);
	particle(Rope_End(r, time), '0 0 0', 109, 12);
	if (p.rope_told < 2)
		centerprint(p, "Jump again to let go\n\nwhen it is going your way");
	p.rope_told += 1;
	Rope_Weigh(r);
}

void Rope_Think()
{
	entity p;
	self.nextthink = time;
	vector e = Rope_End(self, time), d;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (p.rope_on == self && cvar("qt_rope")) // TEST
		{
			float th = Rope_Reach(self, time) * sin(time * Rope_Rate(self) + self.rp_phase), vv = cos(time * Rope_Rate(self) + self.rp_phase);
			if (vv > 0 && th > cvar("qt_rope")) { bprint(sprintf("T%g go at %v amp %g\n", time, p.origin, Rope_Reach(self, time))); Rope_LetGo(p, TRUE); bprint(sprintf("  v %v\n", p.velocity)); continue; }
		}
		if (p.rope_on == self)
		{
			if (p.health <= 0 || p.deadflag)
			{
				Rope_LetGo(p, FALSE);
				continue;
			}
			d = e - ROPE_HANDS;
			if (time < p.rope_since + ROPE_SLIP)
				d = p.rope_from + (d - p.rope_from) * ((time - p.rope_since) / ROPE_SLIP);
			setorigin(p, d);
			p.velocity = '0 0 0';
			continue;
		}
		if (p.rope_on || p.health <= 0 || time < p.rope_free || (p.flags & FL_ONGROUND) || p.origin_z < self.origin_z - self.rp_len - 90)
			continue;
		// Anywhere on the lower half of it, and they slide down to the knot
		d = p.origin + ROPE_HANDS;
		d = d - (e + (self.origin - e) * bound(0, (d_z - e_z) / max(1, self.origin_z - e_z), 0.62));
		if (fabs(d_x) < 48 && fabs(d_y) < 48 && fabs(d_z) < 48)
			Rope_Take(p, self);
	}
	if (floor(time * Rope_Rate(self) / 3.1416) != self.count)
	{
		self.count = floor(time * Rope_Rate(self) / 3.1416);
		if (self.rp_to > ROPE_IDLE)
			sound(self, CHAN_BODY, "qdc/creak.ogg", 0.35, ATTN_NORM);
	}
}

// From SV_RunClientCommand. TRUE: they are hanging, and don't walk
float Rope_Rides(entity p, float buttons)
{
	if (!p.rope_on)
		return FALSE;
	if (!(buttons & 2))
		p.rope_jump = FALSE;
	else if (!p.rope_jump)
	{
		Rope_LetGo(p, TRUE);
		return FALSE;
	}
	return TRUE;
}

float rope_n;
// Map entity: what it is tied to. height: how long it is
void qdc_rope()
{
	self.classname = "rope";
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.rp_len = self.height;
	// They keep time, all being the same length, so each is hung to be on its way back
	// for you about when you arrive from the one before (from the south, as the map has them)
	self.rp_phase = 40 - rope_n * 2.3;
	rope_n++;
	self.rp_was = self.rp_to = ROPE_IDLE;
	self.pvsflags = PVSF_IGNOREPVS;
	setmodel(self, "progs/qdc_swingrope.mdl");
	setorigin(self, self.origin);
	self.SendEntity = Rope_Send;
	self.SendFlags = 1;
	self.think = Rope_Think;
	self.nextthink = time + 0.5;
}
