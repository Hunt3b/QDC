// ropes.qc
// The ropes in the Grike, and whoever is on them (src/ssqc/ropes.qc, src/shared/rope.qc).

.entity rp_who1, rp_who2;
.float rp_r1, rp_r2, rp_r3, rp_r4;
entity rope_mine;            // the one we are hanging from

float Rope_Rider(entity r, float n) { return n && (r.rp_r1 == n || r.rp_r2 == n || r.rp_r3 == n || r.rp_r4 == n); }

// Where a hero is who hangs from one: it is drawn from the clock, and so is he
float Rope_Holds(float n)
{
	entity r;
	for (r = find(world, classname, "rope"); r; r = find(r, classname, "rope"))
		if (Rope_Rider(r, n))
		{
			rope_mine = r;
			return TRUE;
		}
	return FALSE;
}
float rope_got, rope_seen;
vector rope_was;
// (org: where we would be without it)
vector Rope_Where(vector org)
{
	if (time > rope_seen + 0.1)
	{
		rope_got = time;
		rope_was = org;
	}
	rope_seen = time;
	return rope_was + (Rope_End(rope_mine, time) - ROPE_HANDS - rope_was) * min(1, (time - rope_got) / ROPE_SLIP);
}

void Rope_Strand(vector a, vector b, float w, vector c, float al)
{
	vector s = normalize(crossproduct(b - a, cam_origin - a)) * w;
	R_BeginPolygon("qdc_flat", 0);
	R_PolygonVertex(a - s, '0 0 0', c, al);
	R_PolygonVertex(a + s, '0 0 0', c, al);
	R_PolygonVertex(b + s, '0 0 0', c, al);
	R_PolygonVertex(b - s, '0 0 0', c, al);
	R_EndPolygon();
}

float Rope_Predraw()
{
	vector top = self.origin, end = Rope_End(self, time), was = top, p, side;
	float i, k, n = 26, busy = (self.rp_to > ROPE_IDLE);
	vector light = getlight(end) * (1 / 255);
	light = '1 1 1' * bound(0.5, max(light_x, light_y, light_z) * 1.3, 1.2);      // (hemp stays the colour of hemp)
	// It trails a little behind its own end
	side = [0, -cos(time * Rope_Rate(self) + self.rp_phase), 0] * (busy ? 5 : 9);
	for (i = 1; i <= n; i++)
	{
		k = i / n;
		p = top + (end - top) * k + side * sin(k * 3.1416);
		vector c = ((i & 1) ? '0.66 0.54 0.36' : '0.5 0.4 0.26');
		c = [c_x * light_x, c_y * light_y, c_z * light_z];
		float al = bound(0, (k - 0.04) * 2.2, 1);              // (out of the dark up there)
		Rope_Strand(was, p, 2.7, c * 0.45, al);
		Rope_Strand(was, p, 1.7, c, al);
		was = p;
	}
	entity e = spawn();
	setmodel(e, "progs/qdc_swingrope.mdl");
	setorigin(e, end);
	e.angles = [0, 90, 0];
	addentity(e);
	remove(e);
	return PREDRAW_NEXT;
}

void Rope_Update(float isnew)
{
	self.origin_x = readcoord();
	self.origin_y = readcoord();
	self.origin_z = readcoord();
	self.rp_len = readfloat();
	self.rp_phase = readfloat();
	self.rp_was = readfloat();
	self.rp_to = readfloat();
	self.rp_at = readfloat();
	self.rp_r1 = readentitynum();
	self.rp_r2 = readentitynum();
	self.rp_r3 = readentitynum();
	self.rp_r4 = readentitynum();
	if (isnew)
	{
		self.classname = "rope";
		self.drawmask = MASK_QDC;
		self.predraw = Rope_Predraw;
	}
	setorigin(self, self.origin);
}
