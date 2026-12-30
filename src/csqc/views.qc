// views.qc
// Places in the open country where the camera does something: it comes round a little on a
// bridge, so that you see more of the gorge and the falls, or it sinks and steps back in front
// of something tall. The map says where (view() in tools/qmap.py writes
// qdc/data/maps/<map>_views.txt).
//
// Up to round 56 it went by every step of the hero, a third of the way round, and people lost
// their way. Now it does what it does below ground (Views_Look): it comes round a few degrees,
// always the same way, and steps back, once, when the hero is well on the bridge. Then it keeps
// still until they have left the place altogether. Only at the rope swings does it still go by
// where the hero is: half way there it is half way round. So it never moves under a hero who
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
var float vw_held = -1;       // the place out there that has the camera
vector vw_room;              // what the room they are in wants (below ground)
float vw_across;             // it goes to another side altogether here
string vw_sent;

void Views_Load()
{
	string s;
	vw_map = strzone(mapname);
	vw_n = 0;
	vw_held = -1;
	vw_now = vw_room = '0 0 0';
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
// sort of room it is. In the big ones the camera steps back, and over the deep ones it also comes
// round a little, always the same way. It does so once, when the hero is well inside, and then
// keeps still until they are well inside a room of another kind: nothing moves with every step,
// nor on a doorstep. More than a few degrees and the keys, which go on meaning north, no longer
// go the way the screen does; people lost their way.
#define ROOM_TURN 9
#define ROOM_IN 0.36             // how far from the middle is well inside (0.5 = the wall)
#define ROOM_SPEED 7             // degrees a second at most
#define PLACE_IN 0.6             // out in the open: 1 = on the spot, 0 = where it begins
#define PLACE_SINK 10            // degrees flatter at most
vector Views_Look(float c)
{
	switch (kit_name[cell_room[c]])
	{
	case "span": case "river": case "well": case "highway": case "catwalk":
		return [ROOM_TURN, -3, 0.34];                         // over the deep places
	case "gorge": case "causeway": case "quarry": case "arenapit": case "ziggurat":
	case "flooded": case "throne": case "nave":
		return [0, -4, 0.28];
	case "towers": case "gantry": case "perches": case "trenches": case "spine": case "islands":
	case "pool": case "arena": case "commons": case "colonnade": case "cloister":
		return [0, -2, 0.18];
	}
	return '0 0 0';
}

vector Views_Rooms(vector p, float now)
{
	float x = (p_x - gd_ox) / CELL_UNITS, y = (p_y - gd_oy) / CELL_UNITS;
	float cx = floor(x), cy = floor(y), i, j, c = cy * cw + cx;
	if (cx < 0 || cy < 0 || cx >= cw || cy >= ch || cell_room[c] < 0)
		return vw_room;
	// Four squares of a boss's hall: no walls between them to keep away from
	for (j = 0; j < 2; j++)
		for (i = 0; i < 2; i++)
		{
			float b = c - i - j * cw;
			if (cx < i || cy < j || cell_room[b] < 0 || (kit_name[cell_room[b]] != "boss" && kit_name[cell_room[b]] != "boss2"))
				continue;
			if (now || max(fabs(x - (cx - i) - 1), fabs(y - (cy - j) - 1)) < 0.5 + ROOM_IN)
				vw_room = [0, -4, 0.3];
			return vw_room;
		}
	if (now || max(fabs(x - cx - 0.5), fabs(y - cy - 0.5)) < ROOM_IN)
		vw_room = Views_Look(c);
	return vw_room;
}

void Views_Update()
{
	float i, k, all = 0, jump = vlen(player_org - cam_was) > 200;
	vector want = '0 0 0', p = player_org;
	if (mapname != vw_map)
		Views_Load();
	float best = PLACE_IN, now = -1, left = TRUE;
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
			vector look = vw_look[i];
			if (fabs(look_x) > 45)
			{
				vw_across = TRUE;
				all += k;
				want += look * k;
				continue;
			}
			if (i == vw_held)
				left = FALSE;
			if (k >= best || (jump && now < 0))
			{
				best = max(best, k);
				now = i;
			}
		}
	if (left)
		vw_held = now;
	if (vw_held >= 0 && !vw_across)
	{
		want = vw_look[vw_held];
		want_x = want_x ? ROOM_TURN : 0;
		want_y = max(want_y, -PLACE_SINK);
	}
	float rooms = (gd_w && kit_n && autocvar_qdc_cam_turn);
	if (rooms)
		want = Views_Rooms(p, jump);
	want = want * ((1 - cam_pull) / max(1, all));      // (a boss gets the usual view)
	if (jump)
		vw_now = want;
	else
	{
		// (coming back from the ropes it goes as fast as it went there)
		float slow = !vw_across && fabs(vw_now_x) < ROOM_TURN + 3;
		vector step = (want - vw_now) * min(1, frametime * (slow ? 2 : 3.2));
		k = max(fabs(step_x), fabs(step_y));
		if (slow && k > ROOM_SPEED * frametime)
			step = step * (ROOM_SPEED * frametime / k);
		vw_now += step;
	}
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
