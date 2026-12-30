// views.qc
// Places in the open country where the camera does something: it comes round as you cross a
// bridge, so that you look along the gorge to the falls, or it sinks and steps back in front
// of something tall. The map says where (view() in tools/qmap.py writes
// qdc/data/maps/<map>_views.txt).
//
// It goes by where the hero is and not by the clock. Half way on to the bridge it is half way
// round, and whoever turns back takes it back with them. So it never moves under a hero who
// stands still, in a fight or out of one. The keys go on meaning north, south, east and west
// but where it goes round to another side altogether (at the rope swings, which go across the
// screen). There they go by the screen, but a key that is held goes on the way it went, and so
// does a held mouse button (Views_Hold). Everybody has their own camera.
//
// The walls have to know (qdc_cut_turn): the window that opens in front of a hidden hero
// lies between them and the camera, wherever that is.
#define VIEWS 24
vector vw_lo[VIEWS], vw_hi[VIEWS];   // where, and in lo_z how far outside it begins
vector vw_look[VIEWS];               // degrees round (+ = to the left), degrees flatter, how much further off
float vw_n;
string vw_map;
vector vw_now;
float vw_across;             // it goes to another side altogether here
string vw_sent;

void Views_Load()
{
	string s;
	vw_map = strzone(mapname);
	vw_n = 0;
	vw_now = '0 0 0';
	float f = fopen(strcat("maps/", mapname, "_views.txt"), FILE_READ);
	if (f < 0)
		return;
	while ((s = fgets(f)) && vw_n < VIEWS)
		if (tokenize(s) == 8)
		{
			vw_lo[vw_n] = [stof(argv(0)), stof(argv(1)), max(1, stof(argv(4)))];
			vw_hi[vw_n] = [stof(argv(2)), stof(argv(3)), 0];
			vw_look[vw_n] = [stof(argv(5)), stof(argv(6)), stof(argv(7))];
			vw_n++;
		}
	fclose(f);
}

// Which way up is, for the keys
void Views_Keys()
{
	tn_to = vw_across ? cam_yaw : 90;
}

// Holding the button sends the hero to where the pointer is, and when the camera comes round
// the ground moves away under the pointer. They go on the way they were going, until the
// player moves the mouse.
#define HOLD_STILL 14
vector hold_pos, hold_way;
float hold_yaw, hold_on;
vector Views_Hold(float down, vector to)
{
	if (!down || cam_first)
	{
		hold_on = FALSE;
		return to;
	}
	if (hold_on && fabs(cam_yaw - hold_yaw) > 2 && vlen(cursor_pos - hold_pos) < HOLD_STILL)
		return player_org + hold_way;
	if (!hold_on || fabs(cam_yaw - hold_yaw) <= 2 || vlen(cursor_pos - hold_pos) >= HOLD_STILL)
	{
		if (!hold_on || vlen(cursor_pos - hold_pos) >= HOLD_STILL)
		{
			hold_pos = cursor_pos;
			hold_yaw = cam_yaw;
		}
		hold_on = TRUE;
		hold_way = to - player_org;
	}
	return to;
}

// Under the ground nobody draws the places: the rooms are dealt out afresh. So it goes by what
// sort of room it is. In the big ones the camera steps back and comes round as you walk in, one
// way in this room and the other way in the next. In a boss's hall it goes round with you: walk
// to one side and it looks across the hall at whatever is going to get up. Nothing on the way
// there, in corridors and small rooms.
vector Views_Look(float c)
{
	string n = kit_name[cell_room[c]];
	float side = ((cell_room[c] * 3 + c) % 2) ? 1 : -1;
	switch (n)
	{
	case "span": case "river": case "well": case "highway": case "catwalk":
		return [side * 34, -3, 0.34];                         // over the deep places
	case "gorge": case "causeway": case "quarry": case "arenapit": case "ziggurat":
	case "flooded": case "throne": case "nave":
		return [side * 26, -4, 0.28];
	case "towers": case "gantry": case "perches": case "trenches": case "spine": case "islands":
	case "pool": case "arena": case "commons": case "colonnade": case "cloister":
		return [side * 18, -2, 0.18];
	}
	return '0 0 0';
}

// 1 in the middle of a room, 0 at its walls
float Views_In(float x, float y, float half, float soft)
{
	float k = 1 - max(0, vlen([max(0, fabs(x) - half), max(0, fabs(y) - half), 0]) / soft);
	return (k <= 0) ? 0 : k * k * (3 - 2 * k);
}

vector Views_Rooms(vector p)
{
	float x = (p_x - gd_ox) / CELL_UNITS, y = (p_y - gd_oy) / CELL_UNITS;
	float cx = floor(x), cy = floor(y), i, j, c;
	if (cx < 0 || cy < 0 || cx >= cw || cy >= ch)
		return '0 0 0';
	c = cy * cw + cx;
	if (cell_room[c] < 0)
		return '0 0 0';
	// Four squares of a boss's hall: which is the first of them?
	for (j = 0; j < 2; j++)
		for (i = 0; i < 2; i++)
		{
			float b = c - i - j * cw;
			if (cx < i || cy < j || cell_room[b] < 0 || (kit_name[cell_room[b]] != "boss" && kit_name[cell_room[b]] != "boss2"))
				continue;
			x = x - (cx - i) - 1;
			y = y - (cy - j) - 1;
			return [bound(-1, x * 1.6, 1) * 32, -4, 0.3] * Views_In(x, y, 0.55, 0.42);
		}
	x = x - cx - 0.5;
	y = y - cy - 0.5;
	return Views_Look(c) * Views_In(x, y, 0.14, 0.33);
}

void Views_Update()
{
	float i, k, all = 0;
	vector want = '0 0 0', p = player_org;
	if (mapname != vw_map)
		Views_Load();
	vw_across = FALSE;
	if (autocvar_qdc_cam_turn)
		for (i = 0; i < vw_n; i++)
		{
			vector a = vw_lo[i], b = vw_hi[i];
			vector out = [max(a_x - p_x, p_x - b_x, 0), max(a_y - p_y, p_y - b_y, 0), 0];
			k = 1 - vlen(out) / a_z;
			if (k <= 0)
				continue;
			k = k * k * (3 - 2 * k);
			all += k;
			vector look = vw_look[i];
			if (fabs(look_x) > 45)
				vw_across = TRUE;
			want += vw_look[i] * k;
		}
	if (gd_w && kit_n && autocvar_qdc_cam_turn)
		want = Views_Rooms(p);
	want = want * ((1 - cam_pull) / max(1, all));      // (a boss gets the usual view)
	if (vlen(p - cam_was) > 200)
		vw_now = want;
	else
		vw_now += (want - vw_now) * min(1, frametime * 3.2);
	if (vlen(want - vw_now) < 0.002)
		vw_now = want;
	view_yaw = vw_now_x;
	view_pitch = vw_now_y;
	view_far = vw_now_z;

	// 0.84: what the walls have always gone by, for a camera that looks down at 50 degrees
	float t = view_yaw * M_PI / 180, flat = bound(24, autocvar_qdc_cam_pitch + view_pitch, 89) * M_PI / 180;
	string s = "1 0 0.84";
	if (vw_now != '0 0 0')
		s = sprintf("%.4f %.4f %.4f", cos(t), sin(t), 0.84 * (cos(flat) / sin(flat)) / (cos(autocvar_qdc_cam_pitch * M_PI / 180) / sin(autocvar_qdc_cam_pitch * M_PI / 180)));
	if (s != vw_sent)
	{
		if (vw_sent)
			strunzone(vw_sent);
		vw_sent = strzone(s);
		cvar_set("qdc_cut_turn", s);
	}
}
