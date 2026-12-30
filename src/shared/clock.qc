// clock.qc
// The time of day. The server keeps it (ssqc/clock.qc) and everybody is told the same
// hour (STAT_QDC_CLOCK), so it is as late for one hero as for the next. What that does to
// a place is worked out here: the server turns the daylight up and down by it, and the
// client the haze and the sky.
//
// The light of every place was baked for one hour of its own: Hallowmere by moonlight, the
// Clints in the sun. So each has a colour for noon and one for midnight, to multiply that
// by. It never gets so dark that you can't see what is coming.

#define CLOCK_START 9         // when a new campaign begins

// What travels in the stat: the hour, + 32 x how much of the light somebody
// has taken, in twelfths ("the dark", ssqc/calls.qc)
#define Clock_Hour(v) ((v) - 32 * floor((v) / 32))
#define Clock_Taken(v) (floor((v) / 32) / 12)

float Hour_Wrap(float h) { return h - floor(h / 24) * 24; }

// 1 by day, 0 at night
float Clock_Sun(float h)
{
	float a = bound(0, (h < 13) ? (h - 5.5) / 2.5 : (21 - h) / 2.5, 1);
	return a * a * (3 - 2 * a);
}
// 1 when the sun is just coming up or going down
float Clock_Low(float h)
{
	float a = bound(0, 1 - fabs(h - ((h < 13) ? 6.9 : 19.6)) / 1.7, 1);
	return a * a * (3 - 2 * a);
}

vector Clock_Light(float place, float h)
{
	vector noon = '1.02 1.02 1.02', night = '0.62 0.66 0.82', low = '1 0.74 0.6';       // the burnt country and the Pans
	if (!Place_Sky(place))
		return '1 1 1';
	switch (place)
	{
	case PLACE_TOWN: noon = '1.5 1.3 1.02'; night = '0.66 0.7 0.82'; low = '1.4 1.02 0.8'; break;
	case PLACE_MARROW: noon = '1.35 1.14 0.96'; night = '0.72 0.76 0.9'; low = '1.3 0.9 0.72'; break;
	case PLACE_WOODS: noon = '1.4 1.18 1'; night = '0.74 0.78 0.9'; low = '1.35 0.95 0.75'; break;
	case PLACE_FAR: noon = '1.15 1.12 1.08'; night = '0.8 0.82 0.92'; low = '1.15 0.95 0.9'; break;
	case PLACE_RIME: noon = '1.18 1.08 0.98'; night = '0.5 0.56 0.7'; low = '1.18 0.8 0.68'; break;
	case PLACE_FELL: noon = '1.06 1.06 1.04'; night = '0.62 0.68 0.86'; low = '1.05 0.74 0.56'; break;
	case PLACE_ROOST: noon = '1.02 1.02 1.02'; night = '0.74 0.74 0.84'; low = '1.05 0.86 0.76'; break;
	case PLACE_CLINTS: noon = '1 1 1'; night = '0.44 0.54 0.74'; low = '1.05 0.76 0.56'; break;
	}
	vector c = night + (noon - night) * Clock_Sun(h);
	return c + (low - c) * 0.75 * Clock_Low(h);
}

// "9:40 pm", by tens of minutes: nobody out here has a better watch than that
string Clock_Text(float h)
{
	float m = floor(h * 6 + 0.001) * 10, hh = floor(m / 60) % 24;
	return sprintf("%d:%s%d %s", (hh % 12) ? hh % 12 : 12, (m % 60) ? "" : "0", m % 60, (hh < 12) ? "am" : "pm");
}
