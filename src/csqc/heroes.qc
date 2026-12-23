// heroes.qc
// Things drawn around a hero that their model doesn't have: the weapon in
// their other hand, the blades that circle a Hexblade, the ring of a spinning
// Warden. The server says what (Hero_Send in ssqc/skills.qc); everything here
// moves smoothly at the screen's own rate.

.float hv_ent, hv_base, hv_class, hv_swing, hv_hand, hv_time, hv_at;
.float hv_spin, hv_blades, hv_nblade;

string Offhand_Model(float b)
{
	if (b == 3) return "progs/qdc_cleaver.mdl";
	if (b == 6 || b == 5) return "progs/qdc_mace.mdl";
	return "progs/qdc_sword.mdl";
}

// Draw a model for this frame only.
entity hv_tmp;
void Hero_Part(string mdl, vector o, vector ang, float sc, vector tint, float a)
{
	entity e = hv_tmp;
	if (!e)
		e = hv_tmp = spawn();
	setmodel(e, mdl);
	e.scale = sc;
	e.origin = o;
	e.angles = ang;
	e.colormod = tint;
	e.alpha = a;
	e.effects = EF_FULLBRIGHT;
	addentity(e);
}

float Hero_Predraw()
{
	entity e = self;
	if (!(float)getentity(e.hv_ent, GE_ACTIVE))
		return PREDRAW_NEXT;
	vector o = (vector)getentity(e.hv_ent, GE_ORIGIN), an = (vector)getentity(e.hv_ent, GE_ANGLES);
	float yaw = an_y;
	if (e.hv_ent == player_localentnum)
		o = player_org;
	vector f = [cos(yaw * M_PI / 180), sin(yaw * M_PI / 180), 0];
	vector l = [-f_y, f_x, 0];
	float i, a;
	vector d;
	if (e.hv_base && time > e.hv_spin)
	{
		// Held low at the side; raised and brought round for its own swing.
		float k = bound(0, (time - e.hv_at) / max(0.1, e.hv_time), 1), s = 0, out = 13, up = 2, pitch = 25, turn = 20;
		if (k < 1 && (e.hv_hand == 2 || e.hv_hand == 3))
		{
			s = (k < 0.35) ? k / 0.35 : 1 - (k - 0.35) / 0.65;
			if (e.hv_hand == 3)        // overhead with both
			{
				pitch = 25 + ((k < 0.35) ? 95 * s : 95 - 160 * min(1, (k - 0.35) * 5));
				up = 2 + 20 * s;
				turn = 5;
			}
			else                       // across from the left
			{
				turn = (k < 0.35) ? 20 + 90 * s : 110 - 190 * min(1, (k - 0.35) * 4);
				up = 2 + 12 * s;
				pitch = 5;
			}
		}
		if (k >= 1)
			up += sin(time * 2) * 0.6;
		vector hand = o + f * (7 + 6 * s) + l * (out - 6 * s) + [0, 0, up];
		Hero_Part(Offhand_Model(e.hv_base), hand, [pitch, yaw + turn, 0], 1, (e.hv_class == 2) ? '1.15 0.55 0.5' : '0.75 0.78 0.85', 1);
	}
	if (time < e.hv_spin)
	{
		// Whirlwind: the weapons smear into a ring
		for (i = 0; i < 8; i++)
		{
			a = time * 1100 + ((e.hv_base) ? (i % 2) * 180 + floor(i / 2) * 17 : i * 15);
			d = [cos(a * M_PI / 180), sin(a * M_PI / 180), 0];
			Hero_Part(e.hv_base ? Offhand_Model(e.hv_base) : "progs/qdc_axe.mdl", o + d * 22 + '0 0 6', [0, a, 0], 1.5, '1.2 1.2 1.3', 0.85 - floor(i / (e.hv_base ? 2 : 1)) * (e.hv_base ? 0.2 : 0.1));
		}
	}
	if (time < e.hv_blades)
	{
		float r = 74 + 14 * sin(time * 2.1), grow = min(1, (e.hv_blades - time) * 2);
		for (i = 0; i < e.hv_nblade; i++)
		{
			a = time * 260 + i * 360 / e.hv_nblade;
			d = [cos(a * M_PI / 180), sin(a * M_PI / 180), 0];
			Hero_Part("progs/qdc_sword.mdl", o + d * r + [0, 0, 4 + 5 * sin(time * 3 + i)], [0, a + 72, 0], 1.7 * grow, '2.6 1.1 0.35', 1);
		}
		dynamiclight_add(o, 220, '1.4 0.5 0.15');
	}
	return PREDRAW_NEXT;
}

void Hero_Update(float isnew)
{
	self.hv_ent = readshort();
	self.hv_base = readbyte();
	self.hv_class = readbyte();
	float n = readbyte();
	self.hv_hand = readbyte();
	self.hv_time = readbyte() / 50;
	if (n != self.hv_swing || isnew)
	{
		self.hv_swing = n;
		self.hv_at = isnew ? -10 : time;
	}
	self.hv_spin = time + readbyte() / 25;
	self.hv_blades = time + readbyte() / 20;
	self.hv_nblade = readbyte();
	if (isnew)
	{
		self.classname = "heroview";
		self.drawmask = MASK_QDC;
		self.predraw = Hero_Predraw;
	}
}
