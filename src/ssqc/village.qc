// village.qc
// The village you start in: pick a class at one of the four shrines, then
// step into the gate at the north end (see qdc_exit in campaign.qc).

// ---------------------------------------------------------------------------
// Class shrines. Each shows a statue of its class (drawn by the client code)
// and makes you that class when you step onto it. Somebody who has one is asked first.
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

.entity shrine_at;            // the one that has asked them already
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

	entity e = findradius(self.origin, 90);
	while (e)
	{
		if (e.classname == "player" && e.health > 0 && e.qdc_class != self.qdc_class && !level_ending)
		{
			if (vlen(e.origin - self.origin) > 40)
			{
				if (vlen(e.origin - self.origin) > 60 && e.shrine_at == self)
					e.shrine_at = world;         // stepped off: it may ask again
			}
			else if (!e.qdc_class)
				Player_SetClass(e, self.qdc_class);
			else if (e.shrine_at != self)
			{
				e.shrine_at = self;
				Class_Ask(e, self.qdc_class);
			}
		}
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
