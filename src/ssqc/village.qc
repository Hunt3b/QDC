// village.qc
// The village you start in: pick a class at one of the four shrines, then
// walk through the portal into the crypt. A second portal in the crypt
// leads back.

// ---------------------------------------------------------------------------
// Class shrines. Each shows a statue of its class (drawn by the client code)
// and makes you that class when you step onto it.
// ---------------------------------------------------------------------------

float Shrine_Send(entity to, float sendflags)
{
	WriteByte(MSG_ENTITY, 2);   // entity type 2: class shrine
	WriteCoord(MSG_ENTITY, self.origin_x);
	WriteCoord(MSG_ENTITY, self.origin_y);
	WriteCoord(MSG_ENTITY, self.origin_z);
	WriteByte(MSG_ENTITY, self.qdc_class);
	return TRUE;
}

void Shrine_Think()
{
	self.nextthink = time + 0.15;
	// Rising motes in the class colour.
	float col = 15;
	if (self.qdc_class == CLASS_WARDEN) col = 208;      // pale blue
	if (self.qdc_class == CLASS_HEXBLADE) col = 73;     // red
	if (self.qdc_class == CLASS_VOIDCALLER) col = 145;  // purple
	if (self.qdc_class == CLASS_STALKER) col = 56;      // green
	particle(self.origin + [crandom() * 24, crandom() * 24, -20], '0 0 3', col, 3);

	entity e = findradius(self.origin, 40);
	while (e)
	{
		if (e.classname == "player" && e.health > 0 && e.qdc_class != self.qdc_class)
			Player_SetClass(e, self.qdc_class);
		e = e.chain;
	}
}

// Map entity. Key: qdc_class 1-4 (Warden, Hexblade, Voidcaller, Stalker).
void qdc_shrine()
{
	self.classname = "shrine";
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	setmodel(self, "progs/player.mdl");   // gives the client a size to cull with
	setsize(self, VEC_HULL_MIN, VEC_HULL_MAX);
	self.SendEntity = Shrine_Send;
	self.SendFlags = 1;
	self.think = Shrine_Think;
	self.nextthink = time + 0.5;
}

// ---------------------------------------------------------------------------
// Portals
// ---------------------------------------------------------------------------

void Portal_Think()
{
	self.nextthink = time + 0.1;
	// A swirl of particles.
	float a = time * 4;
	float i;
	for (i = 0; i < 3; i++)
	{
		float ang = a + i * 2.09;
		particle(self.origin + [cos(ang) * 44, sin(ang) * 44, -18 + random() * 40], '0 0 1', self.qdc_zone ? 145 : 208, 4);
	}

	entity e = findradius(self.origin, 56);
	while (e)
	{
		if (e.classname == "player" && e.health > 0 && time > e.trap_hurt_time)
		{
			if (self.qdc_zone && !e.qdc_class)
			{
				if (time > e.pain_finished + 1)
				{
					centerprint(e, "Choose a class first:\nstep onto one of the four shrines");
					e.pain_finished = time;
				}
			}
			else
			{
				te_teleport(e.origin);
				setorigin(e, self.qdc_pos);
				e.velocity = '0 0 0';
				e.angles = '0 90 0';
				e.fixangle = TRUE;
				e.flags = e.flags - (e.flags & FL_ONGROUND);
				e.in_dungeon = self.qdc_zone;
				e.qdc_invillage = !self.qdc_zone;
				e.trap_hurt_time = time + 1;
				te_teleport(e.origin);
				sound(e, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NORM);
				if (self.qdc_zone)
					centerprint(e, "The crypt");
				else
					centerprint(e, "The village");
			}
		}
		e = e.chain;
	}
}

// Map entity. Keys: qdc_pos (where it sends you), qdc_zone (1 = into the crypt).
void qdc_portal()
{
	self.classname = "portal";
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.think = Portal_Think;
	self.nextthink = time + 0.5;
}

// Where players reappear after dying in the crypt.
void qdc_dungeon_start() {}
