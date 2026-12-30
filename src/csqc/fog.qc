// fog.qc
// Fog, in two parts: a haze the engine lays over everything by distance, and
// sheets of ground mist that drift through the trees, thin where the hero stands.
// In the Tithewood it closes in when something is near (STAT_QDC_DREAD).

var float autocvar_qdc_fog = 1;           // 0 = none; anything between thins it

#define FOG_UNIT 0.08
#define FOG_BIAS 640

float fog_was, fog_hour;
float fog_dread;

vector fog_col, mist_col;
float fog_dense, mist_dense;
void Fog_Place(float lv)
{
	fog_dense = mist_dense = 0;
	fog_col = mist_col = '0 0 0';
	switch (lv)
	{
	case 4: fog_dense = 0.35; fog_col = '0.07 0.075 0.05'; mist_dense = 0.24; mist_col = '0.24 0.25 0.17'; return;
	case PLACE_BARROW: mist_dense = 0.2; mist_col = '0.3 0.27 0.22'; return;
	case PLACE_CHAPEL: fog_dense = 0.35; fog_col = '0.05 0.13 0.13'; mist_dense = 0.42; mist_col = '0.24 0.44 0.42'; return;
	case PLACE_PITS: fog_dense = 0.4; fog_col = '0.12 0.055 0.03'; mist_dense = 0.24; mist_col = '0.24 0.17 0.14'; return;
	case PLACE_WOODS:
		fog_dense = 0.5 + 1.0 * fog_dread;
		fog_col = '0.23 0.32 0.33';
		mist_dense = 0.34 + 0.56 * fog_dread;
		mist_col = '0.42 0.54 0.55';
		return;
	case PLACE_FAR:
		fog_dense = 0.42 + 0.9 * fog_dread;
		fog_col = '0.05 0.15 0.17';
		mist_dense = 0.26 + 0.4 * fog_dread;
		mist_col = '0.24 0.46 0.46';
		return;
	case PLACE_FELL:
		fog_dense = 0.36 + 0.8 * fog_dread;
		fog_col = '0.21 0.2 0.2';
		mist_dense = 0.24 + 0.5 * fog_dread;
		mist_col = '0.46 0.43 0.41';
		return;
	case PLACE_POST: fog_dense = 0.25; fog_col = '0.06 0.09 0.06'; mist_dense = 0.12; mist_col = '0.24 0.3 0.24'; return;
	case PLACE_MEWS: fog_dense = 0.25; fog_col = '0.1 0.075 0.05'; mist_dense = 0.16; mist_col = '0.34 0.28 0.2'; return;
	case PLACE_RIME:
		fog_dense = 0.42 + 0.8 * fog_dread;
		fog_col = '0.36 0.41 0.48';
		mist_dense = 0.24 + 0.5 * fog_dread;
		mist_col = '0.66 0.72 0.8';
		return;
	case PLACE_COLD: fog_dense = 0.3; fog_col = '0.07 0.1 0.14'; mist_dense = 0.26; mist_col = '0.42 0.52 0.62'; return;
	case PLACE_LARDER: fog_dense = 0.34; fog_col = '0.09 0.045 0.055'; mist_dense = 0.24; mist_col = '0.42 0.24 0.26'; return;
	case PLACE_ASH:
		fog_dense = 0.4 + 0.8 * fog_dread;
		fog_col = '0.24 0.17 0.13';
		mist_dense = 0.24 + 0.5 * fog_dread;
		mist_col = '0.42 0.34 0.29';
		return;
	case PLACE_UNDER: fog_dense = 0.3; fog_col = '0.05 0.06 0.05'; mist_dense = 0.26; mist_col = '0.24 0.27 0.23'; return;
	case PLACE_HALLS: fog_dense = 0.2; fog_col = '0.09 0.065 0.045'; mist_dense = 0.12; mist_col = '0.3 0.26 0.22'; return;
	case PLACE_ASK:
		fog_dense = 0.3 + 0.4 * fog_dread;
		fog_col = '0.06 0.05 0.1';
		mist_dense = 0.3 + 0.4 * fog_dread;
		mist_col = '0.26 0.22 0.36';
		return;
	case PLACE_ROOST: fog_dense = 0.36; fog_col = '0.3 0.15 0.08'; mist_dense = 0.2; mist_col = '0.42 0.27 0.2'; return;
	case PLACE_MINE: fog_dense = 0.24; fog_col = '0.075 0.06 0.045'; mist_dense = 0.14; mist_col = '0.3 0.24 0.17'; return;
	case PLACE_CLINTS:
		fog_dense = 0.22 + 0.8 * fog_dread;
		fog_col = '0.36 0.42 0.44';
		mist_dense = 0.1 + 0.5 * fog_dread;
		mist_col = '0.62 0.7 0.72';
		return;
	case PLACE_GRIKE: fog_dense = 0.24; fog_col = '0.05 0.08 0.09'; mist_dense = 0.16; mist_col = '0.3 0.4 0.42'; return;
	case PLACE_SALT: fog_dense = 0.32; fog_col = '0.12 0.07 0.075'; mist_dense = 0.26; mist_col = '0.44 0.32 0.33'; return;
	case PLACE_PANS:
		fog_dense = 0.38 + 0.8 * fog_dread;
		fog_col = '0.33 0.28 0.28';
		mist_dense = 0.22 + 0.5 * fog_dread;
		mist_col = '0.6 0.52 0.52';
		return;
	case PLACE_TOWER: fog_dense = 0.5; fog_col = '0.035 0.045 0.075'; return;            // the bottom is lost in it
	case PLACE_MARROW: fog_dense = 0.42; fog_col = '0.2 0.25 0.31'; mist_dense = 0.26; mist_col = '0.4 0.47 0.54'; return;
	}
}

#define MIST_RINGS 7
#define MIST_SIDES 16
void Mist_Layer(float z, float a, float k, vector c)
{
	float i, j, r0, r1, a0, a1, t = cltime;
	vector sc = [t * 0.011 * (1 + k * 0.4) + k * 0.37, t * 0.007 * (1 - k * 0.7) + k * 0.61, 0];
	for (i = 0; i < MIST_RINGS; i++)
	{
		r0 = i * 118;
		r1 = r0 + 118;
		// Nothing to see through at your feet, more and more of it further out
		a0 = a * bound(0.16, (r0 - 40) / 300, 1) * bound(0, (800 - r0) / 160, 1);
		a1 = a * bound(0.16, (r1 - 40) / 300, 1) * bound(0, (800 - r1) / 160, 1);
		for (j = 0; j < MIST_SIDES; j++)
		{
			float p = j * 6.2832 / MIST_SIDES, q = (j + 1) * 6.2832 / MIST_SIDES;
			vector v1 = [player_org_x + cos(p) * r0, player_org_y + sin(p) * r0, z];
			vector v2 = [player_org_x + cos(p) * r1, player_org_y + sin(p) * r1, z];
			vector v3 = [player_org_x + cos(q) * r1, player_org_y + sin(q) * r1, z];
			vector v4 = [player_org_x + cos(q) * r0, player_org_y + sin(q) * r0, z];
			R_BeginPolygon("qdc_mist", 0);
			R_PolygonVertex(v1, v1 * (1 / 620) + sc, c, a0);
			R_PolygonVertex(v2, v2 * (1 / 620) + sc, c, a1);
			R_PolygonVertex(v3, v3 * (1 / 620) + sc, c, a1);
			R_PolygonVertex(v4, v4 * (1 / 620) + sc, c, a0);
			R_EndPolygon();
		}
	}
}

void Fog_Draw()
{
	float lv = getstatf(STAT_QDC_LEVEL);
	if (!player_localentnum)
		return;
	fog_dread += (getstatf(STAT_QDC_DREAD) - fog_dread) * min(1, frametime * 2);
	Fog_Place(lv);
	if (Place_Sky(lv))                     // the haze is lit like all the rest
	{
		vector cl = clock_light;
		fog_col = [fog_col_x * cl_x, fog_col_y * cl_y, fog_col_z * cl_z];
		mist_col = [mist_col_x * cl_x, mist_col_y * cl_y, mist_col_z * cl_z];
	}
	fog_dense *= autocvar_qdc_fog;
	mist_dense *= autocvar_qdc_fog;
	// From above the hero is a long way off, and should still be clear.
	float bias = cam_first ? 0 : FOG_BIAS;
	float key = rint(fog_dense * 50) + lv * 1000 + cam_first * 50000;
	float hour = Place_Sky(lv) ? floor(Clock_Hour(getstatf(STAT_QDC_CLOCK)) * 40) + 2000 * floor(clock_taken * 100) : 0;
	if (key != fog_was || hour != fog_hour)
	{
		fog_hour = hour;
		fog_was = key;
		if (fog_dense <= 0)
			localcmd("fog 0\n");
		else
			localcmd(sprintf("fog %g %g %g ", fog_dense * (cam_first ? 0.6 : 1) * FOG_UNIT, fog_col_x, fog_col_y), sprintf("%g 1 %g\n", fog_col_z, bias * fog_dense * FOG_UNIT / 64));
	}
	if (mist_dense <= 0)
		return;
	float ground = player_org_z - 24, low = cam_first ? 0.6 : 1;
	Mist_Layer(ground + 14, mist_dense * 0.6 * low, 0, mist_col);
	Mist_Layer(ground + 38, mist_dense * 0.55 * low, 1, mist_col);
	Mist_Layer(ground + (cam_first ? 84 : 66), mist_dense * 0.45 * low, 2, mist_col * 1.06);
}
