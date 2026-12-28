// threat.qc
// How dangerous a place is, all in one number: 0 on the first level, one more for each
// level after it, four more for every time the campaign was beaten, and one for every
// step of Nightmare. The server makes monsters by it (ssqc/growth.qc); the settings
// screen says with it what a step would mean.

float Threat_Of(float place, float run, float tier)
{
	float t = 0;
	if (place >= 1 && place <= 4)
		t = place - 1;
	else if (place == PLACE_MARROW)
		t = 1;
	else if (place == PLACE_WOODS)
		t = 1.8;
	else if (place == PLACE_FAR)
		t = 3.6;
	else if (place == PLACE_FELL)
		t = 2.9;
	else if (place == PLACE_ASK)
		t = 6.3;
	else if (place >= PLACE_UNDER)
		t = 5.2 + (place - PLACE_UNDER) * 0.5;
	else if (place >= PLACE_RIME)
		t = (place == PLACE_ASH) ? 4.7 : 4.1 + (place - PLACE_RIME) * 0.4;
	else if (place >= PLACE_POST)
		t = 3.2 + (place - PLACE_POST) * 0.4;
	else if (place)
		t = 2.3 + (place - PLACE_BARROW) * 0.5;
	return t + run * 4 + tier;
}

float Threat_Health(float t) { return 1.4 + 0.62 * t + 0.045 * t * t; }
float Threat_Damage(float t) { return 0.9 * (1 + 0.25 * t); }
// What a kill teaches: harder places more, and Nightmare a good deal more
float Threat_Xp(float t, float tier) { return (1 + 0.16 * t) * (1 + 0.15 * tier); }
