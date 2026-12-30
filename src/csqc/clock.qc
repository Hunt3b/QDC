// clock.qc
// The time of day as you see it: the hour in a corner of the small map, and what the sky
// and the haze take from it. (The light on the ground comes from the server.)
//   qdc_skytint   what the sky's own colours are multiplied by (glsl/defaultsky.glsl)
//   qdc_moon      how much of the moon there is, 0 to 1, for whoever draws it

vector clock_light;           // this frame's, for the haze (fog.qc)
float clock_told;
float clock_taken;            // how much of the light is gone, 0 to 7 / 12

void Clock_Init()
{
	registercvar("qdc_skytint", "1 1 1");
	registercvar("qdc_moon", "1");
	registercommand("qdc_time");
	clock_told = -1;
	clock_light = '1 1 1';
}

// Once a frame, before the haze
void Clock_Update()
{
	float v = getstatf(STAT_QDC_CLOCK), h = Clock_Hour(v), lv = getstatf(STAT_QDC_LEVEL);
	clock_taken += (Clock_Taken(v) - clock_taken) * min(1, frametime * 2);
	if (fabs(Clock_Taken(v) - clock_taken) < 0.004)
		clock_taken = Clock_Taken(v);
	clock_light = Clock_Light(lv, h) * (1 - clock_taken);
	float key = Place_Sky(lv) ? floor(h * 50) + 2000 * floor(clock_taken * 100) : -2;
	if (key == clock_told)
		return;
	clock_told = key;
	vector c = clock_light;
	cvar_set("qdc_skytint", sprintf("%.3f %.3f %.3f", c_x, c_y, c_z));
	cvar_set("qdc_moon", Place_Sky(lv) ? sprintf("%.3f", (1 - Clock_Sun(h)) * (1 - clock_taken)) : "1");
}

// A sun or a moon and the hour. pos: the lower left corner
void Clock_Draw(vector pos, float u, float a)
{
	float h = Clock_Hour(getstatf(STAT_QDC_CLOCK)), day = (h >= 6.5 && h < 20), px = max(1, u * 0.5), r = floor(3.6 * u / px), y;
	vector mid = pos + [10 * u, -7 * u, 0], col = day ? '1 0.82 0.35' : '0.8 0.88 1';
	for (y = -r; y <= r; y++)
	{
		float half = sqrt(max(0, r * r + r * 0.6 - y * y)), left = -half;
		if (!day)               // the moon has a bite out of it
			left = max(left, sqrt(max(0, r * r * 0.8 - y * y)) - r * 0.85);
		if (half > left)
			drawfill(mid + [left * px, y * px, 0], [(half - left) * px, px, 0], col, a, 0);
	}
	Inv_Text(pos + [17 * u, -10.5 * u, 0], Clock_Text(h), 7 * u, '0.95 0.88 0.72');
}
