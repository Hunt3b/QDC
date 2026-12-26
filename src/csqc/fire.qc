// fire.qc
// Fire that stands still: torches in their brackets, braziers and bonfires. The server
// says where they are. The flame on a bracket is drawn here, and every fire near the
// hero throws up tongues of flame, sparks and smoke (particles/qdc.cfg).
// "Dust and embers" on the settings screen turns the particles off.

#define FIRE_SEEN 128
#define FIRE_LIVE 14           // the nearest this many have particles
vector fire_org[FIRE_SEEN];     // the root of the flame
vector fire_wall[FIRE_SEEN];    // the glowmod that lets it fade with its wall
float fire_big[FIRE_SEEN], fire_own[FIRE_SEEN], fire_near[FIRE_SEEN], fire_size[FIRE_SEEN];
float fire_n, fire_at, fire_ready, fire_sconce, fire_small, fire_large;
float fire_torch, fire_spark, fire_smoke, fire_last;
float fire_star[3], fire_plume, fire_mote;       // what fell from the sky smokes as well
entity fire_ent;

// Told by glow.qc about everything that there is
void Fire_Is(float i, float m)
{
	if (!fire_ready)
	{
		fire_ready = TRUE;
		fire_sconce = getmodelindex("progs/qdc_sconce.mdl");
		fire_small = getmodelindex("progs/flame.mdl");
		fire_large = getmodelindex("progs/flame2.mdl");
		fire_star[0] = getmodelindex("progs/qdc_meteor1.mdl");
		fire_star[1] = getmodelindex("progs/qdc_meteor2.mdl");
		fire_star[2] = getmodelindex("progs/qdc_meteor3.mdl");
		fire_plume = particleeffectnum("qdc.plume");
		fire_mote = particleeffectnum("qdc.mote");
		fire_torch = particleeffectnum("qdc.torch");
		fire_spark = particleeffectnum("qdc.spark");
		fire_smoke = particleeffectnum("qdc.torchsmoke");
	}
	float star = (m && (m == fire_star[0] || m == fire_star[1] || m == fire_star[2]));
	if (!m || fire_at >= FIRE_SEEN || (m != fire_sconce && m != fire_small && m != fire_large && !star))
		return;
	vector o = (vector)getentity(i, GE_ORIGIN);
	if (m == fire_sconce)
	{
		makevectors((vector)getentity(i, GE_ANGLES));
		fire_size[fire_at] = (float)getentity(i, GE_SCALE);
		o += v_forward * 8 * fire_size[fire_at];
	}
	fire_org[fire_at] = o;
	fire_wall[fire_at] = (vector)getentity(i, GE_GLOWMOD);
	if (star)
		fire_size[fire_at] = (float)getentity(i, GE_SCALE);
	fire_big[fire_at] = star ? 2 : (m == fire_large);
	fire_own[fire_at] = (m == fire_sconce);
	fire_at++;
}

void Fire_Found()
{
	fire_n = fire_at;
	fire_at = 0;
}

// so many a second, however fast the game runs
void Fire_Puff(float what, vector o, vector way, float many)
{
	many = floor(many + random());
	if (many)
		pointparticles(what, o, way, many);
}

void Fire_Draw()
{
	float i, n, best;
	if (!fire_ent)
	{
		fire_ent = spawn();
		fire_ent.classname = "flame";
	}
	entity e = fire_ent;
	for (i = 0; i < fire_n; i++)
	{
		vector d = fire_org[i] - player_org;
		d_z = 0;
		fire_near[i] = vlen(d);
		if (!fire_own[i] || fire_near[i] > 1500)
			continue;
		setmodel(e, "progs/flame.mdl");
		d = fire_org[i];
		setorigin(e, d);
		e.angles = [0, (d_x * 3 + d_y * 7) % 360, 0];
		e.scale = fire_size[i];
		e.effects = EF_FULLBRIGHT | EF_NOSHADOW;
		e.glowmod = fire_wall[i];
		addentity(e);
	}

	float dt = time - fire_last;
	fire_last = time;
	if (!autocvar_qdc_air || dt <= 0 || dt > 1)
		return;
	for (n = 0; n < FIRE_LIVE; n++)
	{
		best = -1;
		for (i = 0; i < fire_n; i++)
			if (fire_near[i] < 800 && (best < 0 || fire_near[i] < fire_near[best]))
				best = i;
		if (best < 0)
			return;
		vector o = fire_org[best];
		float big = fire_big[best] ? 2.2 : 1.5;
		if (fire_big[best] == 2)
		{
			big = fire_size[best];
			fire_near[best] = 9999;
			Fire_Puff(fire_plume, o + [0, 0, 46 * big], '9 5 34', dt * 7 * big);
			Fire_Puff(fire_mote, o + '0 0 14', '0 0 20', dt * 11 * big);
			Fire_Puff(fire_spark, o + [crandom() * 30, crandom() * 30, 30 * big], [crandom() * 30, crandom() * 30, 50 + random() * 50], dt * 3 * big);
			continue;
		}
		fire_near[best] = 9999;
		// Nothing from a fire that a wall is in front of
		traceline(player_org + '0 0 30', o + '0 0 12', MOVE_NOMONSTERS, world);
		if (trace_fraction < 1 && vlen(trace_endpos - o - '0 0 12') > 14)
			continue;
		Fire_Puff(fire_torch, o + [0, 0, 6 * big], '0 0 26' * big, dt * 16 * big);
		Fire_Puff(fire_spark, o + [0, 0, 12 * big], [crandom() * 14, crandom() * 14, 52 + random() * 40], dt * 3.5 * big);
		Fire_Puff(fire_smoke, o + [0, 0, 24 * big], '3 2 22', dt * 5 * big);
	}
}
