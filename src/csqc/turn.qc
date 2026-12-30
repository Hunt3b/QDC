// turn.qc
// The four sides the camera can look from in Quake's own level (shared/areas.qc). When the
// hero comes into an area the camera turns to the side from which the least of its floor is
// behind something, the floor round the hero before all, and stays there until the next one. It doesn't turn in a fight, nor while
// a mouse button is held: the pointer would slide over the floor. A key turns it by hand, and
// then it stays so for that area. QDC's own maps were built to be
// seen from the south; what the camera does in them is in views.qc.
#define TURN_TIME 0.9            // how long a turn takes
#define TURN_CALM 2              // how long after the last blow
#define TURN_SPOTS 160
#define TURN_NEAR 200            // what is this far off counts half
#define TURN_GAIN 0.05           // how much more has to be seen, for a turn to be worth it

float Hunters_Near(float far);   // signs.qc
float mouse1_down, mouse2_down;  // input.qc

float tn_seen[4];                // from each side: how much of the floor is in sight
float tn_area, tn_since;         // where the hero is, and since when
float tn_done;                   // the area it has turned for
float tn_hand;                   // it was turned by hand
float tn_from, tn_to, tn_at;     // the turn that is going on
var float tn_long = TURN_TIME;   // and how long it takes
float tn_fight, tn_hp, tn_hits;
float tn_keysx, tn_keysy, tn_keysyaw;
vector tn_spot[TURN_SPOTS];

float tw_side;
vector tw_go;
void Turn_Init()
{
	tw_side = -1;
	tw_go = '0 0 0';
	cam_yaw = tn_from = tn_to = tn_keysyaw = 90;
	tn_area = tn_done = -1;
	tn_hand = tn_at = tn_fight = tn_since = 0;
}

// ---------------------------------------------------------------------------
// The tower (tools/tower.py). There the camera looks at the side of it the hero is on, and
// turns as they round a corner, in the middle of a fight too: that is when it matters most.
// Everybody has their own camera, so heroes on two sides each see their own.
// It goes by where the hero will be in a moment, so the next side is in view by the time they
// are round the corner, whichever way they are going. A corner has to be passed by some way
// before it turns back, and it never turns twice in a hurry: somebody who fights on the
// corner itself has the camera stand still.
// ---------------------------------------------------------------------------
#define TOWER_AHEAD 0.65         // seconds
#define TOWER_PAST 40            // how far past the corner
#define TOWER_BACK 170           // and how far before it goes back to the side it came from
#define TOWER_REST 4             // from one turn to the next
#define TOWER_TIME 2.4           // and it takes its time over it
float tw_was;                    // the side before this one
float tw_side;                   // 0 south, 1 east, 2 north, 3 west; -1 = not known yet
vector tw_go;                    // which way the hero is going, evened out

void Turn_Go(float yaw);
float Tower_On() { return mapname == TOWER_MAP && Area_At(player_org + '0 0 22') == TOWER_OUT; }

// How far out on that side this is
float Tower_Out(float side, vector d)
{
	return (side == 0) ? -d_y : (side == 1) ? d_x : (side == 2) ? d_y : -d_x;
}

void Tower_Turn(float put)
{
	vector d = player_org - TOWER_MID;
	float k, best = 0;
	if (put || tw_side < 0)
	{
		// The furthest out. On a corner it is the side that goes up from there
		for (k = 1; k < 4; k++)
			if (Tower_Out(k, d) > Tower_Out(best, d) + 1)
				best = k;
		for (k = 0; k < 4; k++)
			if (Tower_Out(k, d) > TOWER_HALF && fabs(Tower_Out(k, d) - Tower_Out((k + 3) % 4, d)) < TOWER_PAST)
				best = k;
		if (max(fabs(d_x), fabs(d_y)) < TOWER_HALF)
			best = 0;                  // on the roof: as it is when they come up to it
		tw_side = tw_was = best;
		tw_go = '0 0 0';
		Turn_Go(90 + best * 90);
		tn_at = -10;
		return;
	}
	if (frametime > 0)
	{
		vector go = (player_org - cam_was) * (1 / frametime);
		go_z = 0;
		if (vlen(go) > 900)
			go = '0 0 0';                  // (put somewhere else)
		else if (vlen(go) > 320)
			go = normalize(go) * 320;      // (knocked about, or a dash)
		tw_go += (go - tw_go) * min(0.5, frametime * 4);
	}
	if (max(fabs(d_x), fabs(d_y)) < TOWER_HALF || time < tn_at + TOWER_REST)
		return;
	d += tw_go * TOWER_AHEAD;
	best = tw_side;
	for (k = 0; k < 4; k++)
		if (Tower_Out(k, d) > Tower_Out(best, d) + ((best != tw_side) ? 0 : (k == tw_was) ? TOWER_BACK : TOWER_PAST))
			best = k;
	if (best == tw_side)
		return;
	tw_was = tw_side;
	tw_side = best;
	tn_hand = FALSE;
	Turn_Go(90 + best * 90);
	tn_long = TOWER_TIME;
}

// ---------------------------------------------------------------------------
// The roof, while they fight up there. The view stays the usual one, from above and from the
// south, whichever side they run to: it leans a little toward the middle, slowly, and that is
// all the turning there is. What it does do is draw back, further the nearer they are to the
// edge, so that the whole fight is in the picture. Everybody has their own.
// ---------------------------------------------------------------------------
#define ROOF_AT '380 1084 0'     // the table, near enough
#define ROOF_WIDE 480            // so far from it, it has gone as far as it goes
#define ROOF_LEAN 8              // degrees to either side
#define ROOF_SPEED 5             // degrees a second at the most
#define ROOF_OUT 0.2             // how much further off, as soon as it is up
#define ROOF_OUTER 0.3           // and how much more at the edge
float rf_on, rf_yaw, rf_out, rf_tilt;
float ctrl_down;                 // input.qc
#ifdef TOWER_TEST
float rf_tell;
#endif
float Roof_On()
{
	vector d = player_org - TOWER_MID;
	return mapname == TOWER_MAP && player_org_z > 1700 && max(fabs(d_x), fabs(d_y)) < TOWER_HALF;
}

void Roof_Turn(float put)
{
	float want = 90, out = 0, tilt = 0;
	vector d = (player_org - ROOF_AT) * (1 / ROOF_WIDE);
	d_z = 0;
	if (!Roof_On() || !autocvar_qdc_cam_turn)
	{
		if (rf_on)
			view_pitch = view_far = 0;
		rf_on = FALSE;
		return;
	}
	if (!rf_on)
	{
		rf_on = TRUE;
		rf_yaw = cam_yaw;
		rf_out = rf_tilt = 0;
	}
	if (getstatf(STAT_QDC_BOSSHP) > 0)
	{
		want = 90 + ROOF_LEAN * bound(-1, d_x, 1);
		out = ROOF_OUT + ROOF_OUTER * min(1, vlen(d));
		tilt = 5 * bound(-1, d_y, 1);       // on the far side it looks down more: the fight is below them on the screen
	}
	if (put)
		rf_yaw = want;
	want = (anglemod(want - rf_yaw + 180) - 180) * min(1, frametime * 0.8);
	rf_yaw = anglemod(rf_yaw + bound(-ROOF_SPEED * frametime, want, ROOF_SPEED * frametime));
	rf_out += (out - rf_out) * min(1, frametime * 0.8);
	rf_tilt += (tilt - rf_tilt) * min(1, frametime * 0.8);
	cam_yaw = rf_yaw;
#ifdef TOWER_TEST
	if (time > rf_tell && getstatf(STAT_QDC_BOSSHP) > 0)
	{
		rf_tell = time + 0.1;
		print(sprintf("ROOF %g %g %g %g %g %g\n", time, -d_x * ROOF_WIDE, -d_y * ROOF_WIDE, rf_yaw, 0, getstatf(STAT_HEALTH)));
	}
#endif
	view_far = rf_out;
	view_pitch = rf_tilt;
}

// Is this spot behind something that is on the screen, seen from there?
float Turn_Covered(vector p, vector from, float area)
{
	vector dir = normalize(p - from);
	float i;
	for (i = 0; i < 12; i++)
	{
		traceline(from, p, MOVE_NOMONSTERS, world);
		if (trace_fraction >= 1 || trace_allsolid)
			return FALSE;
		vector front = trace_endpos + trace_plane_normal * 2;
		float in_a = Area_At(front);
		if (trace_plane_normal * dir < 0 && (in_a == area || (in_a >= 0 && area_in[in_a] > 0)) && !Trim_Gone(trace_endpos))
		{
			float in = pointcontents(front);
			if (in != CONTENT_SOLID && in != CONTENT_SKY)
				return TRUE;
		}
		from = trace_endpos + dir * 3;
		if ((p - from) * dir < 4)
			return FALSE;
	}
	return FALSE;
}

// Look at an area from all four sides
void Turn_Learn(float area)
{
	float b, n = 0, x, y, i, k, wide = 48;
	// Places to stand in it
	for (; wide < 400; wide *= 1.4)
	{
		n = 0;
		for (b = 0; b < area_boxes && n < TURN_SPOTS; b++)
		{
			if (area_of[b] != area)
				continue;
			vector lo = area_lo[b], hi = area_hi[b];
			for (x = lo_x + 20; x < hi_x && n < TURN_SPOTS; x += wide)
				for (y = lo_y + 20; y < hi_y && n < TURN_SPOTS; y += wide)
				{
					vector o = [x, y, hi_z - 1];
					for (i = 0; i < 80 && o_z > lo_z && n < TURN_SPOTS; i++)
					{
						if (pointcontents(o) != CONTENT_EMPTY)
						{
							o_z -= 16;
							continue;
						}
						traceline(o, [x, y, lo_z], MOVE_NOMONSTERS, world);
						if (trace_fraction >= 1)
							break;
						vector at = trace_endpos + '0 0 24';
						if (trace_plane_normal_z > 0.7 && o_z - trace_endpos_z > 56 && pointcontents(trace_endpos + '0 0 2') == CONTENT_EMPTY)
							tn_spot[n++] = at;
						o_z = trace_endpos_z - 8;
					}
				}
		}
		if (n < TURN_SPOTS)
			break;
	}
	if (n < TURN_SPOTS)
		tn_spot[n++] = player_org;
	float down = autocvar_qdc_cam_pitch * M_PI / 180;
	for (k = 0; k < 4; k++)
	{
		float seen = 0, all = 0;
		vector back = [-cos(k * M_PI / 2) * cos(down), -sin(k * M_PI / 2) * cos(down), sin(down)] * 800;
		for (i = 0; i < n; i++)
		{
			float w = vlen(tn_spot[i] - player_org) / TURN_NEAR;
			w = 1 / (1 + w * w);
			all += w;
			if (!Turn_Covered(tn_spot[i], tn_spot[i] + back, area))
				seen += w;
		}
		tn_seen[k] = all ? seen / all : 1;
		if (Turn_Covered(player_org, player_org + back, area))
			tn_seen[k] -= 0.1;       // (the hero is what matters most)
	}
	dprint(sprintf("turn: area %g, %g spots, seen looking east %.2f north %.2f west %.2f south %.2f\n", area, n, tn_seen[0], tn_seen[1], tn_seen[2], tn_seen[3]));
}

// Which way to look there: as it is now, unless another side shows clearly more
float Turn_Best(float area)
{
	float k, now = floor(anglemod(tn_to + 1) / 90), best = now;
	Turn_Learn(area);
	// (from the south if there is nothing in it, for that is what everybody is used to)
	if (tn_seen[1] >= tn_seen[now])
		best = 1;
	for (k = 0; k < 4; k++)
		if (tn_seen[k] > tn_seen[best] + ((best == now || best == 1) ? TURN_GAIN : 0))
			best = k;
	return best * 90;
}

void Turn_Go(float yaw)
{
	if (yaw == tn_to)
		return;
	tn_from = anglemod(cam_yaw);
	tn_to = yaw;
	tn_at = time;
	tn_long = TURN_TIME;
	dprint(sprintf("turn: area %g, %g to %g, hero at %v\n", tn_area, tn_from, yaw, player_org));
}

void Turn_Key()
{
	if (!areas_n || cam_first)
		return;
	tn_hand = TRUE;
	Turn_Go(anglemod(tn_to + 90));
}

// The way the keys go, on this screen. Keys that are held go on the same way while the camera
// turns, or the hero would walk in a bend.
vector Turn_Way(float ahead, float right)
{
	if (Tower_On() || Roof_On())
	{
		// Along with the camera, there: "right" is on up the tower all the way round
		tn_keysyaw = cam_yaw;
	}
	else if (ahead != tn_keysx || right != tn_keysy)
	{
		tn_keysx = ahead;
		tn_keysy = right;
		tn_keysyaw = tn_to;
	}
	float a = tn_keysyaw * M_PI / 180;
	return normalize([cos(a) * ahead + sin(a) * right, sin(a) * ahead - cos(a) * right, 0]);
}

void Turn_Update()
{
	if (!areas_n)
	{
		Views_Update();
		cam_yaw = 90 + view_yaw;
		Views_Keys();
		return;
	}
	float hp = getstatf(STAT_HEALTH), hits = getstatf(STAT_QDC_HITCOUNT), a, k;
	if (hp < tn_hp || hits != tn_hits || lock_ent || Hunters_Near(700))
		tn_fight = time;
	tn_hp = hp;
	tn_hits = hits;
	if (!tr_ready || player_org == '0 0 0')
		return;

	float put = (vlen(player_org - cam_was) > 200);           // they came, or were put somewhere else
	a = Area_At(player_org + '0 0 22');
	if (Tower_On())
	{
		Tower_Turn(put);
		tn_done = tn_area = a;
		tn_since = time;
	}
	if (a != tn_area && a >= 0)
	{
		tn_area = a;
		tn_since = time;
		if (autocvar_qdc_cam_turn)
			tn_hand = FALSE;
	}
	if (mapname == TOWER_MAP && !Tower_On())
	{
		// Indoors there it was built to be seen from the south
		if (tn_to != 90)
		{
			Turn_Go(90);
			tn_at = -10;
		}
		tw_side = -1;
		tn_done = tn_area;
	}
	else if (!Tower_On() && !tn_hand && tn_area >= 0)
	{
		if (!autocvar_qdc_cam_turn)
			Turn_Go(90);
		else if (tn_done != tn_area)
		{
			if (put || tn_done < 0)
			{
				Turn_Go(Turn_Best(tn_area));
				tn_at = -10;
				tn_done = tn_area;
			}
			else if (time > tn_since + 0.5 && time > tn_fight + TURN_CALM && !mouse1_down && !mouse2_down && hp > 0)
			{
				Turn_Go(Turn_Best(tn_area));
				tn_done = tn_area;
			}
		}
	}
	else
		tn_done = tn_area;
	if (hp <= 0)
		tw_side = -1;                  // (they get up again somewhere else)
	k = bound(0, (time - tn_at) / tn_long, 1);
	k = k * k * (3 - 2 * k);
	cam_yaw = (k >= 1) ? tn_to : tn_from + (anglemod(tn_to - tn_from + 180) - 180) * k;
	Roof_Turn(put);
}
