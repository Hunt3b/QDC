// clock.qc
// Keeps the time of day (shared/clock.qc) and turns the daylight up and down with it.
// The clock runs everywhere, below ground too, so that it can be dark when you come up.
//
//   qdc_clock         the hour, 0 to 24. A cvar, so that it goes on from map to map;
//                     the saved game has it as well (save.qc)
//   qdc_day_minutes   how long a day and a night take together; 0 stops the clock
//
// Whatever hunts in the open is worse by night: it hits harder and takes more killing,
// and teaches more (Night_More). It goes with the light, so it is never all at once, and
// a monster's health isn't touched, for it may well live to see the morning.
//   qdc_night         how much of that there is: 1 = as intended, 0 = none
//
// Daylight is light style 0. Torches and fires have styles of their own and burn on.

var float autocvar_qdc_day_minutes = 24;
.float qdc_clockstat;
float clock_hour, clock_put, clock_sun;

var float autocvar_qdc_night = 1;
#define NIGHT_MORE 0.3        // at midnight: this much harder, both ways
#define NIGHT_BOSS 0.12       // bosses have their own measure (party.qc), so less of it
float clock_dark;             // how much of the light somebody has taken (calls.qc), 0 to 1
vector clock_was;

void Clock_Init()
{
	registercvar("qdc_clock", ftos(CLOCK_START));
	registercvar("qdc_day_minutes", "24");
	clock_hour = Hour_Wrap(cvar("qdc_clock"));
	registercvar("qdc_night", "1");
	clock_sun = Clock_Sun(clock_hour);
	clock_was = '-1 -1 -1';
	clientstat(STAT_QDC_CLOCK, EV_FLOAT, qdc_clockstat);
}

// The engine works the light on the ground out again whenever this changes, so it goes in
// small steps, and not at all in the middle of the day or the night.
void Clock_Shine(float now)
{
	vector c = Clock_Light(place_num, clock_hour) * (1 - clock_dark);
	float top = max(c_x, max(c_y, c_z));
	if (top < 0.38)               // the dark, at night: enough is enough
		c = c * (0.38 / top);
	vector d = c - clock_was;
	if (!now && max(fabs(d_x), max(fabs(d_y), fabs(d_z))) < 0.02)
		return;
	if (d == '0 0 0')
		return;
	clock_was = c;
	lightstyle(0, "m", c);
}

// 1 by day, and below ground
float Night_More(entity e)
{
	if (!Place_Sky(place_num))
		return 1;
	return 1 + ((e == boss) ? NIGHT_BOSS : NIGHT_MORE) * autocvar_qdc_night * (1 - clock_sun);
}

void Clock_Set(float h)
{
	clock_hour = Hour_Wrap(h);
	clock_sun = Clock_Sun(clock_hour);
	cvar_set("qdc_clock", ftos(clock_hour));
	Clock_Shine(TRUE);
}

void Clock_Dark(float part)
{
	clock_dark = part;
	Clock_Shine(TRUE);
}

entity Call_Who(float town);    // calls.qc
void Clock_Frame()
{
	entity p;
	if (autocvar_qdc_day_minutes > 0)
		clock_hour = Hour_Wrap(clock_hour + frametime * 24 / (autocvar_qdc_day_minutes * 60));
	if (time < clock_put)
		return;
	clock_put = time + 0.5;
	float sun = Clock_Sun(clock_hour);
	if (Place_Sky(place_num) && Call_Who(-1))
	{
		if (sun < 0.5 && clock_sun >= 0.5)
			Team_Print("Night is falling\n\nWhat hunts out here is stronger in the dark");
		if (sun >= 0.5 && clock_sun < 0.5)
			Team_Print("It is getting light");
	}
	clock_sun = sun;
	cvar_set("qdc_clock", ftos(clock_hour));
	Clock_Shine(FALSE);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		p.qdc_clockstat = clock_hour + 32 * rint(clock_dark * 12);
}
