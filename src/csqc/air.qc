// air.qc
// What hangs in the air: dust in the outpost, damp in the dungeon, embers and
// ash in the flesh temple, and things that fall upward in the last level.
// Only specks of light, drawn around the hero; the server knows nothing of them.
// "Dust and embers" on the settings screen turns them off.

var float autocvar_qdc_air = 1;

#define MOTES 90
#define AIR_WIDE 900         // the box of air around the hero
#define AIR_HIGH 190

float Air_Wrap(float v, float size) { return v - floor(v / size) * size; }

void Air_Draw()
{
	if (!autocvar_qdc_air || !player_localentnum)
		return;
	float lv = getstatf(STAT_QDC_LEVEL), i, n = MOTES, size = 0.9, glow = 0.5;
	vector drift = '7 4 -5', c = '0.75 0.68 0.55';
	switch (lv)
	{
	case 0: drift = '14 -6 -7'; c = '0.9 0.75 0.45'; n = 50; break;                  // the village: sparks off the torches
	case 2: drift = '3 5 4'; c = '0.4 0.65 0.75'; n = 70; break;
	case 3: drift = '9 6 26'; c = '1.3 0.42 0.12'; size = 0.95; glow = 0.6; break;
	case 4: drift = '-2 2 -120'; c = '0.42 0.5 0.3'; size = 0.7; glow = 0.5; break;            // it drips
	case PLACE_CHAPEL: drift = '1 1 -105'; c = '0.4 0.75 0.75'; size = 0.7; break;
	case PLACE_PITS: drift = '6 4 24'; c = '1.3 0.5 0.15'; glow = 0.6; break;
	case PLACE_WOODS: drift = '16 -5 -3'; c = '0.65 0.85 0.5'; size = 1.1; glow = 0.6; n = 70; break;    // something that glows, and drifts
	case PLACE_FAR: drift = '5 3 9'; c = '0.4 0.95 0.85'; size = 1; glow = 0.65; n = 80; break;
	case PLACE_FELL: drift = '62 -14 -10'; c = '0.7 0.62 0.5'; size = 0.9; glow = 0.55; n = 90; break;             // the wind never stops
	case PLACE_POST: drift = '3 4 3'; c = '0.5 0.75 0.45'; n = 60; break;
	case PLACE_MEWS: drift = '5 3 -9'; c = '0.85 0.78 0.62'; size = 1.1; break;                                   // down, and dust
	case PLACE_RIME: drift = '46 -22 -58'; c = '0.8 0.86 0.95'; size = 1.5; glow = 0.9; n = 130; break;            // snow
	case PLACE_COLD: drift = '8 -5 -16'; c = '0.6 0.8 0.95'; size = 1; break;
	case PLACE_LARDER: drift = '3 2 -9'; c = '0.8 0.5 0.5'; n = 60; break;
	case PLACE_ASH: drift = '20 -9 -15'; c = '0.62 0.55 0.5'; size = 1.3; glow = 0.7; n = 110; break;                // ash
	case PLACE_UNDER: drift = '2 3 -4'; c = '0.8 0.55 0.3'; n = 60; break;
	case PLACE_HALLS: drift = '4 3 8'; c = '1.1 0.6 0.25'; n = 70; break;
	case PLACE_ASK: drift = '2 -3 15'; c = '0.95 0.72 0.5'; size = 1.2; glow = 0.6; n = 100; break;            // up
	case PLACE_ROOST: drift = '30 -12 22'; c = '1.3 0.5 0.15'; size = 1.2; glow = 0.8; n = 130; break;
	case PLACE_MINE: drift = '3 2 -6'; c = '0.95 0.72 0.35'; size = 0.8; n = 70; break;                             // gold, or near enough
	case PLACE_PANS: drift = '54 12 -4'; c = '0.95 0.86 0.84'; size = 0.9; glow = 0.6; n = 110; break;              // salt
	case PLACE_CLINTS: drift = '26 -8 3'; c = '0.95 0.95 0.72'; size = 1.05; glow = 0.55; n = 70; break;           // seed, going somewhere
	case PLACE_GRIKE: drift = '1 1 -88'; c = '0.5 0.72 0.8'; size = 0.7; n = 60; break;
	case PLACE_SALT: drift = '2 2 -14'; c = '0.9 0.72 0.72'; n = 60; break;
	case PLACE_MARROW: drift = '-14 4 -14'; c = '0.55 0.6 0.65'; n = 50; break;
	}
	makevectors(getproperty(VF_ANGLES));
	vector rt = v_right, up = v_up;
	float t = time % 1000;
	for (i = 0; i < n; i++)
	{
		// Every speck has a place, a way of swaying and a time to shine of its own
		float h1 = (i * 0.61803) % 1, h2 = (i * 0.75488) % 1, h3 = (i * 0.56984) % 1, sp = 0.6 + h2 * 0.9;
		vector o;
		o_x = h1 * AIR_WIDE + drift_x * sp * t + 16 * sin(t * (0.5 + h3) + i);
		o_y = h2 * AIR_WIDE + drift_y * sp * t + 16 * sin(t * (0.4 + h1) + i * 2);
		o_z = h3 * AIR_HIGH + drift_z * sp * t;
		// It stays where it is in the world while you walk
		o_x = Air_Wrap(o_x - player_org_x, AIR_WIDE) - AIR_WIDE / 2;
		o_y = Air_Wrap(o_y - player_org_y, AIR_WIDE) - AIR_WIDE / 2;
		o_z = Air_Wrap(o_z, AIR_HIGH);
		float a = bound(0, (AIR_WIDE / 2 - max(fabs(o_x), fabs(o_y))) / 90, 1) * bound(0, min(o_z, AIR_HIGH - o_z) / 30, 1);
		a *= glow * (0.45 + 0.55 * sin(t * (0.9 + h2 * 2) + i * 1.7));
		if (a <= 0.02)
			continue;
		o += [player_org_x, player_org_y, player_org_z - 24];
		float s = size * (0.7 + h1 * 0.8);
		if (cam_first)
			s *= 0.4;
		R_BeginPolygon("qdc_trail", 1);
		R_PolygonVertex(o - rt * s - up * s, '0 0 0', c, a);
		R_PolygonVertex(o - rt * s + up * s, '0 1 0', c, a);
		R_PolygonVertex(o + rt * s + up * s, '1 1 0', c, a);
		R_PolygonVertex(o + rt * s - up * s, '1 0 0', c, a);
		R_EndPolygon();
	}
}
