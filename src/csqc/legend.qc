// legend.qc
// A legendary on the ground. When it falls, light goes up out of the floor in one blow, with
// two rings running out from under it. After that a thinner beam stands there, taller than any
// wall, until somebody picks the thing up. Every player sees it. The server says which ones have
// only just fallen (LOOT_FELL, Loot_Send in ssqc/items.qc) and plays the sound.

#define LG_GOLD '1 0.46 0.07'
#define LG_PALE '1 0.8 0.45'
#define LG_HIGH 560          // how tall the beam that stays is
#define LG_BLOW 1.5          // how long the blow lasts
#define LG_MOTES 9

.float lg_fell;              // seen falling, and not just found lying there

// A piece of a beam, bright in the middle and gone at its edges
void Legend_Column(vector o, vector side, float z1, float z2, float w1, float w2, vector rgb, float a1, float a2)
{
	float s;
	for (s = -1; s <= 1; s += 2)
	{
		R_BeginPolygon("qdc_beam", 0);
		R_PolygonVertex(o + [0, 0, z1], '0 0 0', rgb, a1);
		R_PolygonVertex(o + [0, 0, z1] + side * s * w1, '0 0 0', rgb, 0);
		R_PolygonVertex(o + [0, 0, z2] + side * s * w2, '0 0 0', rgb, 0);
		R_PolygonVertex(o + [0, 0, z2], '0 0 0', rgb, a2);
		R_EndPolygon();
	}
}

// Solid for the lower part, and fading out from there on
void Legend_Beam(vector o, vector side, float high, float wide, vector rgb, float a)
{
	Legend_Column(o, side, 0, high * 0.45, wide, wide, rgb, a, a * 0.8);
	Legend_Column(o, side, high * 0.45, high, wide, wide * 0.7, rgb, a * 0.8, 0);
}

void Legend_Draw(entity e)
{
	vector o = e.base_org + '0 0 2', d = o - cam_origin, side, up;
	float age = time - e.spawntime, i, k, a, r, near, breath = 0.88 + 0.12 * sin(time * 2.3 + e.srv_ent);
	d_z = 0;
	// Through the hero's own eyes, standing in it: don't blind them
	near = cam_first ? bound(0.12, (vlen(d) - 40) / 160, 1) : 1;
	d = normalize(d);
	side = [d_y, -d_x, 0];

	float up_k = 1, blow = 0;
	if (e.lg_fell && age < LG_BLOW)
	{
		up_k = bound(0, age / 0.16, 1);                  // straight up,
		blow = (1 - age / LG_BLOW) * (1 - age / LG_BLOW);        // and then it settles
	}
	else if (!e.lg_fell)
		up_k = bound(0, age / 0.5, 1);

	// The beam: a wide glow, the gold, and a white-hot thread down the middle
	float high = LG_HIGH * up_k * (1 + 0.7 * blow);
	Legend_Beam(o, side, high, 30 + 70 * blow, LG_GOLD, (0.2 * breath + 0.4 * blow) * near);
	Legend_Beam(o, side, high, 11 + 22 * blow, LG_GOLD, (0.42 * breath + 0.35 * blow) * near);
	Legend_Beam(o, side, high * 0.94, 3 + 9 * blow, LG_PALE, (0.7 * breath + 0.2 * blow) * near);

	// Where it stands
	Flat_Ring(o, 0, 30, LG_GOLD, 0.5 * breath * near, 0);
	k = (time * 0.45 + e.srv_ent * 0.37) % 1;
	Flat_Ring(o, 12 + 26 * k, 15 + 27 * k, LG_GOLD, 0, 0.75 * (1 - k) * near);

	// Sparks going up round it
	up = '0 0 1';
	for (i = 0; i < LG_MOTES; i++)
	{
		k = (time * (0.22 + 0.03 * (i % 4)) + i * 0.618 + e.srv_ent * 0.21) % 1;
		a = sin(k * M_PI) * near;
		float an = i * 2.4 + time * (1.1 + 0.2 * (i % 3)), sz = 1.6 + 0.7 * (i % 3);
		r = 9 + 7 * (i % 3);
		vector p = o + [cos(an) * r, sin(an) * r, 8 + k * 230];
		R_BeginPolygon("qdc_beam", 0);
		R_PolygonVertex(p - up * sz * 2, '0 0 0', LG_PALE, a);
		R_PolygonVertex(p - side * sz, '0 0 0', LG_PALE, a);
		R_PolygonVertex(p + up * sz * 2, '0 0 0', LG_PALE, a);
		R_PolygonVertex(p + side * sz, '0 0 0', LG_PALE, a);
		R_EndPolygon();
	}

	if (e.lg_fell && age < LG_BLOW)
	{
		// The blow along the floor
		for (i = 0; i < 2; i++)
		{
			k = (age - i * 0.14) / 0.75;
			if (k <= 0 || k >= 1)
				continue;
			r = 24 + (230 - i * 70) * (1 - (1 - k) * (1 - k));
			Flat_Ring(o, r * 0.72, r, LG_GOLD, 0, 0.85 * (1 - k) * near);
		}
		if (age < 0.4)
			Flat_Ring(o, 0, 130, LG_PALE, 0.9 * (1 - age / 0.4) * near, 0);
	}
	// (gentle once it stands: a boss can leave several of these side by side)
	dynamiclight_add(o + '0 0 40', 130 + 10 * sin(time * 5 + e.srv_ent) + 390 * blow, LG_GOLD * (0.55 + 1.75 * blow));
}
