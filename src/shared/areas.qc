// areas.qc
// Levels with rooms above and beside rooms, seen from high up. Nothing in them is cut open:
// floors, catwalks and walls stay whole. Instead only the area the hero is in is drawn, and
// the ones they can see into from where they stand. An area is a few boxes that hold its air
// (they may reach into the rock round it, but not into another area's air), and between two
// areas there is a way: a flat box across the opening. A shut door in it hides what is behind.
//
// The server works out who sees what (src/ssqc/sight.qc), and doesn't send what stands in the
// other areas. The client's shaders leave their floors and walls out (glsl/defaultwall.glsl).
#define TOWER_MAP "qdc_tower"
#define TOWER_MID '400 1024 0'
#define TOWER_HALF 640           // from the middle to the wall: past that is the ledge (tools/tower.py)
#define TOWER_IN 0
#define TOWER_LIFT 1
#define TOWER_OUT 2
#define TOWER_TOP 1764           // the roof
#define LIFT_X 2520              // the middle of the lift, in its shaft
#define LIFT_Y 784
#define AREA_MAX 20
#define AREA_BOXES 40
#define AREA_WAYS 30

float areas_n, area_boxes, area_ways;
vector area_lo[AREA_BOXES], area_hi[AREA_BOXES];
float area_of[AREA_BOXES];
vector way_lo[AREA_WAYS], way_hi[AREA_WAYS];
float way_a[AREA_WAYS], way_b[AREA_WAYS];

// Frames that hang high under a hole in the ceiling, where nobody can get (src/csqc/trim.qc)
float area_wells;
vector well_lo[4], well_hi[4];
float well_of[4];
void Area_Well(float n, vector lo, vector hi)
{
	well_of[area_wells] = n;
	well_lo[area_wells] = lo;
	well_hi[area_wells++] = hi;
}

void Area_Box(float n, vector lo, vector hi)
{
	area_of[area_boxes] = n;
	area_lo[area_boxes] = lo;
	area_hi[area_boxes++] = hi;
	areas_n = max(areas_n, n + 1);
}
void Area_Way(float a, float b, vector lo, vector hi)
{
	way_a[area_ways] = a;
	way_b[area_ways] = b;
	way_lo[area_ways] = lo;
	way_hi[area_ways++] = hi;
}

// Which area a spot is in, -1 = none
float Area_At(vector o)
{
	float i;
	for (i = 0; i < area_boxes; i++)
	{
		vector a = area_lo[i], b = area_hi[i];
		if (o_x >= a_x && o_y >= a_y && o_z >= a_z && o_x < b_x && o_y < b_y && o_z < b_z)
			return area_of[i];
	}
	return -1;
}

// Is this box in one of these areas? Doors stand in two at once.
float Area_Touch(vector lo, vector hi, float bits)
{
	float i;
	for (i = 0; i < area_boxes; i++)
	{
		vector a = area_lo[i], b = area_hi[i];
		if ((bits & pow(2, area_of[i])) && hi_x > a_x && hi_y > a_y && hi_z > a_z && lo_x < b_x && lo_y < b_y && lo_z < b_z)
			return TRUE;
	}
	return FALSE;
}

void Areas_Init()
{
	areas_n = area_boxes = area_ways = area_wells = 0;
	if (mapname == TOWER_MAP)
	{
		// Indoors, the lift, and all of the outside (tools/tower.py). No way from one to another
		// that can be seen through: the lift takes everybody, and in the dark
		Area_Box(TOWER_IN, '-1020 -1020 -1020', '1980 1060 -590');
		Area_Box(TOWER_IN, '1980 -1020 -1020', '2740 283 -590');       // (its east wing, in front of the lift's chamber)
		Area_Box(TOWER_LIFT, '1980 -1020 -1020', '3068 3068 3068');
		Area_Box(TOWER_OUT, '-1020 -1020 -590', '1980 3068 3068');
		return;
	}
	if (mapname != "e1m1")
		return;
	// Quake's own first level (src/ssqc/classic.qc)
	Area_Box(0, '232 -448 -88', '640 56 304');           // where it begins, to the first door
	Area_Box(0, '232 56 -88', '744 784 304');
	Area_Box(13, '640 -448 -88', '860 56 304');           // the closet beside it
	Area_Box(1, '-470 440 -608', '232 784 304');           // the bridge, and the hall before it
	Area_Box(1, '-470 784 -608', '416 1100 304');
	Area_Box(1, '-470 1100 -608', '384 1330 304');
	Area_Box(1, '-620 1330 -608', '800 1800 304');
	Area_Box(2, '384 1100 -608', '1104 1330 -88');           // the tunnel behind the water
	Area_Box(2, '416 784 -608', '1104 1100 -88');
	Area_Box(2, '720 470 -608', '1104 784 -88');
	Area_Box(2, '744 440 -88', '860 784 304');
	Area_Box(3, '-620 1800 -608', '644 2112 304');           // past the double door
	Area_Box(3, '280 2112 -608', '644 2248 304');
	Area_Box(4, '-620 2112 -608', '-112 3072 304');           // the west hall
	Area_Box(5, '-112 2570 -608', '560 3072 304');           // the north hall
	Area_Box(6, '560 2592 -190', '912 2920 304');           // the way round to the pit
	Area_Box(6, '768 2384 -190', '912 2592 304');
	Area_Box(7, '-112 2160 0', '272 2570 304');           // the closet over it all
	Area_Box(7, '272 2248 0', '340 2570 304');
	Area_Box(8, '400 2248 -190', '768 2592 16');           // the secret way to the pit
	Area_Box(9, '650 1880 -608', '1440 2384 304');           // the pit with the catwalk
	Area_Box(9, '650 2384 -608', '1440 2650 -190');
	Area_Box(9, '912 2384 -190', '1440 2650 304');
	Area_Box(10, '720 1650 -608', '1440 1880 -150');           // the corridor out of it
	Area_Box(10, '1200 1168 -608', '1440 1650 304');
	Area_Box(11, '1104 776 -608', '1540 1168 304');           // the eight-sided room
	Area_Box(12, '1104 370 -608', '1540 776 304');           // the slipgate
	Area_Well(5, '-1 2671 120', '321 2977 258');
	Area_Way(0, 1, '232 513 1', '232 639 127');
	Area_Way(0, 2, '744 481 81', '744 543 191');
	Area_Way(0, 13, '657 56 49', '719 56 111');
	Area_Way(1, 2, '384 1152 -336', '384 1280 -210');
	Area_Way(1, 3, '70 1800 -205', '186 1800 -90');
	Area_Way(2, 11, '1104 993 -271', '1104 1055 -161');
	Area_Way(3, 4, '-490 2112 -170', '-128 2112 100');
	Area_Way(3, 8, '513 2248 -140', '575 2248 -60');
	Area_Way(4, 5, '-112 2660 -90', '-112 3000 150');
	Area_Way(4, 7, '-112 2320 34', '-112 2384 140');
	Area_Way(5, 6, '560 2756 -78', '560 2876 90');
	Area_Way(6, 8, '768 2436 -110', '768 2524 -4');
	Area_Way(6, 9, '772 2384 -110', '892 2384 60');
	Area_Way(6, 9, '912 2392 -126', '912 2470 -50');
	Area_Way(9, 10, '753 1880 -430', '895 1880 -322');
	Area_Way(10, 11, '1220 1168 -430', '1404 1168 -150');
	Area_Way(11, 12, '1220 776 -286', '1404 776 -130');
}
