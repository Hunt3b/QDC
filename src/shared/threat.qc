// threat.qc
// How dangerous a place is, all in one number: 0 on the first level, one more for each
// level after it, four more for every time the campaign was beaten, and one for every
// step of Nightmare. The server makes monsters by it (ssqc/growth.qc); the settings
// screen says with it what a step would mean.
//
// The team's own level counts as well. Every place has the least it will ever be, and
// rises with whoever comes to it, so that nobody outgrows it. The four levels under the
// town, and the two old towns with what is round them, stay a step behind the country
// outside: heroes who come to them for the first time find them as they always were.

float team_level;             // the heroes' levels, averaged. 0 = nobody has said

// What the four levels ask of heroes of this level, near enough
float Threat_Level(float l) { return max(0, (l - 6) * 0.6); }

#define ROAD_EASE 1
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
	else if (place == PLACE_SLIP)
		t = 1.5;
	else if (place == PLACE_TOWER)
		t = 3.6;
	else if (place == PLACE_MINE)
		t = 4.6;
	else if (place >= PLACE_CLINTS)
		t = 3.1 + (place - PLACE_CLINTS) * 0.5;
	else if (place >= PLACE_PANS)
		t = 5.5 + (place - PLACE_PANS) * 0.4;
	else if (place >= PLACE_UNDER)
		t = 5.2 + (place - PLACE_UNDER) * 0.5;
	else if (place >= PLACE_RIME)
		t = (place == PLACE_ASH) ? 4.7 : 4.1 + (place - PLACE_RIME) * 0.4;
	else if (place >= PLACE_POST)
		t = 3.2 + (place - PLACE_POST) * 0.4;
	else if (place)
		t = 2.3 + (place - PLACE_BARROW) * 0.5;
	float least = t + run * 4;
	float grown = Threat_Level(team_level) + (t - 1.8) * 0.5;               // the far ones stay the worst
	if (place <= 4 || place == PLACE_MARROW)
		grown -= ROAD_EASE;
	least = max(least, grown);
	return least + tier;
}

float Threat_Health(float t) { return 1.7 + 0.95 * t + 0.06 * t * t; }
float Threat_Damage(float t) { return 1.0 * (1 + 0.3 * t); }
// The great blows, stomps, tolls and the like, are written for the second level, and grow
// faster than the rest: at first by as much again, and past what the outer country starts
// with by far less, or they would kill any strong team outright
float Threat_Blow(float t)
{
	float f = Threat_Damage(t) / Threat_Damage(1);
	return (f > 1.7) ? 1.7 + (f - 1.7) * 0.25 : f;
}
#define BOSS_BITE 1.1         // how much harder they hit than the rest
#define BOSS_TOUGH 0.9        // bosses: they have plenty already
// What a kill teaches: harder places more. Nightmare is for the fight and what it leaves
// behind, not for levels: a step is worth 3%, and no more than ten of them count.
float Threat_Xp(float t, float tier) { return (1 + 0.11 * (t - tier)) * (1 + 0.03 * min(tier, 10)); }
