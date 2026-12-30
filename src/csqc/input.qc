// input.qc
// Diablo 2 style mouse controls.
//
// The keys named here are the ones you start with; all but the left button can be
// changed (keys.qc).
//
//   Left click on the ground   walk there (hold to keep walking toward the cursor)
//   Left click on an enemy     walk up to it and swing (hold to keep swinging)
//   Left click on a chest      walk up to it and open it
//   Left click on a person     walk up to them and talk
//   Ctrl + left click          swing where you stand, toward the cursor
//   Shift                      sprint while held
//   Right click                fire your gun: the one you found, or the old shotgun
//   Wheel                      look from closer or further off
//   Space                      jump
//   Alt                        show the names of everything lying about, while held
//   Alt + wheel                more or less of the big map, while that is up. Out past its
//                              end is the map of the whole country (worldmap.qc)
//   Left and right arrow       put the big map at that side of the screen, or in the middle
//   J                          that one, from anywhere
//   W A S D                    walk directly (optional; overrides clicking). The
//                              left button then only attacks, toward the cursor,
//                              and you keep walking while you do
//   I or Tab                   inventory;  1 or Q  drink a potion
//   O                          settings (minimap, camera)
//   M                          the big see-through map;  N  the small one in the corner
//   E, R, F (or 2, 3, 4)       the three abilities;  T (or 5)  the Voidcaller's fourth
//   G (hold)                   cut a part off a named monster's body and wear it;
//                              with four of them, let the beast out
//   H (hold)                   the same, but sew it into the weapon in your hand
//   K                          the skill tree
//   C                          the character screen: you, and all your numbers
//   X                          ask the person next to you something (or click on them, from anywhere)
//   1-4 (before picking a class)  choose a class
//   V                          first person on or off
//
// In first person the mouse looks around, W A S D walks the way you look, left
// click attacks and picks up, and everything else is the same.
//
// The server decides which enemy is under the cursor (it snaps to the
// nearest one) and sends that back as a stat. This file turns clicks into
// a movement direction and an "attack" button for each input packet, which
// keeps Quake's movement prediction working online.


float mouse1_down;
float mouse2_down;
float mouse1_clicked;       // set on press, cleared once handled
float shift_down, ctrl_down;
var float autocvar_qdc_run = 0;      // 1 = always sprint, and Shift walks
#define SPRINT 1.7
float picking;              // on our way to loot we clicked
float pick_time;            // when that was
float lock_open;            // what we walk up to is a chest: open it, don't hit it
float open_reach;           // how near to go: people are spoken to from a little further off
float press_open;           // this press of the button opened one, until it is let go

float pending_until;        // how long to hold the attack button for that swing
float local_swing_until;    // we stand still while our own swing plays
float keys_until;           // walking with the keys, or did a moment ago: clicks are attacks
float keys_fight;           // this press of the button is an attack until it is let go
float keys_slow;            // attacking on the move is a little slower than walking

float Class_CardClick();       // hud.qc
float Set_Click(float button);  // settings.qc
float Sk_Click(float button);   // skilltree.qc
float Sheet_Click(float button);   // sheet.qc
float Sheet_Key(float k, float act);
float Set_Key(float k);         // settings.qc: a key somebody is choosing
void Inv_Release();             // inventory.qc
void Stash_Release();           // stash.qc
void Sheet_Toggle();

float sheet_grab;
float map_alt;              // Alt itself is down, whatever key shows the names
float zoom_saved;           // the wheel was turned: write it down a little later

// Look from nearer or further off
void Input_Zoom(float k)
{
	if (cam_first)
		return;
	cvar_set("qdc_cam_dist", ftos(rint(bound(CAM_NEAR, autocvar_qdc_cam_dist * k, CAM_FAR))));
	zoom_saved = time + 1.5;
}

// Alt and the wheel, with the big map up: zoom that and leave the camera be
float Input_MapZoom(float k, float act)
{
	float in = (k == K_MWHEELUP || act == ACT_ZOOMIN);
	if (!map_alt || !Map_BigShown() || !(in || k == K_MWHEELDOWN || act == ACT_ZOOMOUT))
		return FALSE;
	if (time < world_shut + 0.35 && time >= world_shut)
		return TRUE;                // the rest of the turn that closed the other one
	if (!in && autocvar_qdc_big_tiles >= BIG_FAR)
		World_Beyond();
	else
	{
		world_edge = 0;
		Map_BigZoom(in ? 1 / 1.12 : 1.12);
	}
	names_off = TRUE;               // the names would cover it. They are back at the next press of Alt
	zoom_saved = time + 1.5;
	return TRUE;
}

// The arrows, with the big map up: which side of the screen it is at. Not if you have
// given them something else to do.
float Input_MapSide(float k, float act)
{
	if (act != ACT_NONE || !Map_BigShown() || (k != K_LEFTARROW && k != K_RIGHTARROW))
		return FALSE;
	Map_BigSide((k == K_LEFTARROW) ? -1 : 1);
	zoom_saved = time + 1.5;
	return TRUE;
}

void Input_KeyUp(float act)
{
	switch (act)
	{
	case ACT_FIRE: mouse2_down = FALSE; return;
	case ACT_SPRINT: shift_down = FALSE; return;
	case ACT_STAND: ctrl_down = FALSE; return;
	case ACT_NAMES: alt_down = names_off = FALSE; return;
	case ACT_CARVE:
	case ACT_SEW:
		carve_held = FALSE;
		localcmd("cmd qdc_carve 0\n");
	}
}

// A key went down. TRUE if it was one of ours (keys.qc says which does what).
float Input_Key(float k)
{
	float act = Key_Act(k), cl = getstatf(STAT_QDC_CLASS);
	if (Set_Key(k))
		return TRUE;
	if (!inv_open && !sk_open && !set_open && Fish_Key(k, act))
		return TRUE;
	if (Sheet_Key(k, act) || Talk_Key(k, act))
		return TRUE;
	if (World_Key(k, act, map_alt) || Input_MapZoom(k, act) || Input_MapSide(k, act))
		return TRUE;
	if (k == K_ESCAPE && (set_open || inv_open || sk_open))
	{
		if (set_open)
			Set_Save();
		set_open = inv_open = sk_open = FALSE;
		return TRUE;
	}
	if (!cl && k >= '1' && k <= '4')
	{
		localcmd(strcat("cmd qdc_class ", ftos(k - '0'), "\n"));
		return TRUE;
	}
	switch (act)
	{
	case ACT_NONE:
		return k == K_MWHEELUP || k == K_MWHEELDOWN;       // never what Quake had there
	case ACT_FIRE:
		mouse2_down = TRUE;
		if (picking)
		{
			picking = FALSE;
			localcmd("cmd qdc_pick 0\n");
		}
		return TRUE;
	case ACT_SPRINT: shift_down = TRUE; return TRUE;
	case ACT_STAND: ctrl_down = TRUE; return TRUE;
	case ACT_NAMES: alt_down = TRUE; return TRUE;
	case ACT_CARVE:
	case ACT_SEW:
		if (!carve_held)
			localcmd((act == ACT_CARVE) ? "cmd qdc_carve 1\n" : "cmd qdc_carve 2\n");
		carve_held = TRUE;
		if (Carcass_Mine(CARVE_REACH))
			has_dest = pending_swing = lock_ent = 0;
		return TRUE;
	case ACT_TURN:
		Turn_Key();
		return TRUE;
	case ACT_FIRST:
		cvar_set("qdc_fp", autocvar_qdc_fp ? "0" : "1");
		Set_Save();
		has_dest = pending_swing = lock_ent = 0;
		return TRUE;
	case ACT_INV:
		inv_open = !inv_open;
		set_open = sk_open = FALSE;
		return TRUE;
	case ACT_SETTINGS:
		set_open = !set_open;
		if (!set_open)
			Set_Save();
		inv_open = sk_open = FALSE;
		return TRUE;
	case ACT_WORLD:
		World_Open();
		return TRUE;
	case ACT_BIGMAP:
		Map_Toggle();
		return TRUE;
	case ACT_MINIMAP:
		cvar_set("qdc_map", autocvar_qdc_map ? "0" : "1");
		Set_Save();
		return TRUE;
	case ACT_HELP:
		cvar_set("qdc_help", autocvar_qdc_help ? "0" : "1");
		Set_Save();
		return TRUE;
	case ACT_ZOOMIN: Input_Zoom(1 / 1.09); return TRUE;
	case ACT_ZOOMOUT: Input_Zoom(1.09); return TRUE;
	case ACT_SHEET:
		if (cl)
			Sheet_Toggle();
		return TRUE;
	case ACT_SKILLS:
		if (cl)
			sk_open = !sk_open;
		set_open = inv_open = FALSE;
		return TRUE;
	case ACT_AB1: case ACT_AB2: case ACT_AB3: case ACT_AB4:
		if (cl && Skill_Exists(cl, Skill_OnKey(act - ACT_AB1)))
			localcmd(strcat("cmd qdc_cast ", ftos(act - ACT_AB1), "\n"));
		return TRUE;
	case ACT_MEDKIT:
		localcmd("cmd qdc_drink\n");
		return TRUE;
	case ACT_GIVEKIT:
		localcmd("cmd qdc_give 3\n");
		return TRUE;
	case ACT_GIVEAMMO:
		localcmd("cmd qdc_give 0\n");
		return TRUE;
	}
	return FALSE;          // walking and jumping: the engine does those
}

float Title_Key(float k, float c);      // title.qc
float ti_ctrl;                          // Ctrl is down, on the title screen
float Panel_Key(float k, float c);      // panel.qc
float Leave_Key(float k);               // leave.qc
float Leave_Click(float button);
float Input_Event(float evtype, float scanx, float chary, float devid)
{
	switch (evtype)
	{
	case IE_MOUSEABS:
		cursor_pos = [scanx, chary, 0];
		return TRUE;
	case IE_MOUSEDELTA:
		if (cam_look)
			return FALSE;           // the engine turns the view
		cursor_pos = cursor_pos + [scanx, chary, 0];
		cursor_pos_x = bound(0, cursor_pos_x, screen_size_x - 3);      // a bit of the pointer always shows
		cursor_pos_y = bound(0, cursor_pos_y, screen_size_y - 3);
		return TRUE;
	case IE_KEYDOWN:
		if (scanx == K_LALT || scanx == K_RALT)
			map_alt = TRUE;
		if (title_on)
			return Title_Key(scanx, chary);
		if (Panel_Key(scanx, chary) || Leave_Key(scanx))
			return TRUE;
		if (scanx == K_MOUSE1 || scanx == K_MOUSE2)
		{
			float b = (scanx == K_MOUSE1) ? 1 : 2;
			// Clicks on the inventory screen, class cards or loot labels come first.
			if (key_wait && scanx != K_MOUSE1 && Set_Key(scanx))
				return TRUE;
			if (Leave_Click(b) || World_Click() || Set_Click(b))
				return TRUE;
			if (Sheet_Click(b) || Sk_Click(b) || Talk_Click(b) || Body_Click(b) || Inv_Click(b) || Shop_Click(b))
				return TRUE;
			if ((b == 1) ? Fish_Click() : Fish_Key(scanx, ACT_NONE))
				return TRUE;
			if (b == 2)
				return Input_Key(scanx);
			if (b == 1 && Class_CardClick())
				return TRUE;
			if (cam_look && b == 1 && hover_loot && (hover_exact || !getstatf(STAT_QDC_HOVER)))
			{
				// Only what is in reach has a label under the crosshair.
				localcmd(strcat("cmd qdc_pick ", ftos(hover_loot.srv_ent), "\n"));
				return TRUE;
			}
			if (b == 1 && hover_loot && !cam_first)
			{
				// Walk over; the server hands it to us when we get there.
				localcmd(strcat("cmd qdc_pick ", ftos(hover_loot.srv_ent), "\n"));
				picking = TRUE;
				pick_time = time;
				dest = hover_loot.base_org;
				has_dest = TRUE;
				lock_ent = 0;
				pending_swing = FALSE;
				return TRUE;
			}
			if (b == 1 && picking && time < pick_time + 0.45)
				return TRUE;             // the second half of a double click: the label has slid away under the cursor
			if (picking)
			{
				picking = FALSE;
				localcmd("cmd qdc_pick 0\n");
			}
			mouse1_down = TRUE;
			mouse1_clicked = TRUE;
			press_open = FALSE;
			return TRUE;
		}
		return Input_Key(scanx);
	case IE_FOCUS:
		ti_ctrl = map_alt = FALSE;            // it may be let go of in another window
		return FALSE;
	case IE_KEYUP:
		if (scanx == K_LALT || scanx == K_RALT)
			map_alt = names_off = FALSE;
		if (scanx == K_LCTRL || scanx == K_RCTRL)
			ti_ctrl = FALSE;
		if (scanx == K_MOUSE1)
		{
			mouse1_down = press_open = fish_hold = FALSE;
			if (set_drag)
				Set_Save();
			set_drag = sheet_grab = 0;
			Inv_Release();
			Stash_Release();
			return TRUE;
		}
		if (scanx == K_SPACE)
			fish_hold = FALSE;
		Input_KeyUp(Key_Act(scanx));
		return FALSE;
	}
	return FALSE;
}

// Is there a clear shot from us to this point?
float Input_ClearShot(vector at)
{
	traceline(player_org + '0 0 16', at + '0 0 8', MOVE_NOMONSTERS, world);
	return (trace_fraction == 1 || vlen(trace_endpos - at) < 60);
}

// Would the next step in this direction land in a lava or acid pit? Walking
// at a target stops at the edge; walking where you clicked does not (you may
// be about to jump).
float Input_PitAhead(vector dir)
{
	vector o = player_org + dir * 34;
	traceline(o, o - '0 0 64', MOVE_NOMONSTERS, world);
	return (trace_fraction == 1);
}

// How fast to go this moment
float Input_Speed()
{
	float speed = getstatf(STAT_QDC_MOVESPEED);
	if (speed <= 0)
		speed = 140;
	if (shift_down != (autocvar_qdc_run != 0) && getstatf(STAT_QDC_STAMINA) > 0)       // below 0: out of breath
		speed *= SPRINT;
	return speed;
}

// A door's origin is its hinge. This is the middle of it, as it hangs now.
vector Door_Middle(float n, float hung)
{
	vector way = (vector)getentity(n, GE_ANGLES);
	float leaf = way_y * M_PI / 180;
	return (vector)getentity(n, GE_ORIGIN) + [cos(leaf), sin(leaf), 0] * ((hung == 3) ? -30 : 30);
}

// Ask for this chest to be opened, or for a word with this person: the server does it as
// soon as we stand next to them.
float open_hung;         // 3 or 4 if it is a door: which side it hangs on
void Input_Open(float chest)
{
	open_hung = getstatf(STAT_QDC_HOVEROPEN);
	localcmd(strcat("cmd qdc_pick ", ftos(chest), "\n"));
	picking = press_open = TRUE;
	open_reach = (getstatf(STAT_QDC_HOVEROPEN) >= 2) ? 62 : 44;
}

// First person: Quake's own controls, at the hero's speed.
void Input_First()
{
	vector keys = [input_movevalues_x, input_movevalues_y, 0];
	float jump = input_buttons & 2;
	if (Fish_On())
	{
		if (keys != '0 0 0')
			Fish_Leave();
		keys = '0 0 0';
		jump = mouse1_down = mouse1_clicked = FALSE;
	}
	float attack = (mouse1_down && cam_look), fire = (mouse2_down && cam_look && getstatf(STAT_QDC_FOUND));
	if (mouse1_clicked && cam_look && getstatf(STAT_QDC_HOVEROPEN))
		Input_Open(getstatf(STAT_QDC_HOVER));
	mouse1_clicked = FALSE;
	if (press_open)
		attack = FALSE;
	has_dest = pending_swing = picking = FALSE;
	lock_ent = 0;
	float speed = Input_Speed();
	if (attack || fire)
		speed = getstatf(STAT_QDC_MOVESPEED) * 0.75;      // no sprinting while you swing
	input_movevalues = (keys != '0 0 0' && !set_open) ? normalize(keys) * speed : '0 0 0';
	input_buttons = set_open ? 8 : ((attack ? 1 : 0) | jump | (fire ? 4 : 0) | 8);   // 8 tells the server we aim by looking
	// (with a window open the pointer is about: that somebody moves it says they are there, ssqc/leave.qc)
	input_cursor_screen = cam_look ? '0 0 0' : [cursor_pos_x / screen_size_x * 2 - 1, cursor_pos_y / screen_size_y * 2 - 1, 0];
	input_cursor_trace_start = cam_origin;
	input_cursor_trace_endpos = cursor_world;
	input_cursor_entitynumber = 0;
}

// Called once for every input packet sent to the server.
float Scene_T();              // crake.qc
void Input_Frame()
{
	if (Scene_T())
	{
		input_movevalues = '0 0 0';
		input_buttons = input_buttons & 2;      // (a jump skips the rest of it)
		has_dest = lock_ent = pending_swing = mouse1_clicked = FALSE;
		return;
	}
	if (cam_first)
	{
		Input_First();
		if (carve_held && getstatf(STAT_QDC_CARVE))
			input_movevalues = '0 0 0';
		return;
	}
	float hover = getstatf(STAT_QDC_HOVER);
	float want_attack = FALSE;
	vector face = '0 0 0';
	float have_face = FALSE;
	vector move = '0 0 0';       // world-space direction to walk, flat

	// Keyboard movement (screen up = north).
	vector keys = input_movevalues;
	float key_moving = (keys_x != 0 || keys_y != 0);

	// Drop the lock if the target died or vanished.
	if (lock_ent)
	{
		if ((getstatf(STAT_QDC_LOCKDEAD) == lock_ent && !lock_open) || !(float)getentity(lock_ent, GE_ACTIVE))
		{
			lock_ent = 0;
			pending_swing = FALSE;
		}
	}

	// Fishing: the button is for the rod, and walking puts it down
	float rod = Fish_On();
	if (rod)
	{
		if (key_moving)
			Fish_Leave();
		keys = '0 0 0';
		key_moving = mouse1_clicked = mouse1_down = has_dest = lock_ent = pending_swing = FALSE;
	}

	if (mouse1_clicked && getstatf(STAT_QDC_HOVEROPEN) && !ctrl_down)
	{
		mouse1_clicked = FALSE;
		Input_Open(hover);
		if (!key_moving)
		{
			lock_ent = hover;
			lock_open = TRUE;
			has_dest = pending_swing = FALSE;
		}
	}
	else if (mouse1_clicked)
		lock_open = FALSE;
	if (!lock_ent)
		lock_open = FALSE;

	float stand_attack = (ctrl_down && mouse1_down && !press_open);

	// With the keys the left button never means "go there".
	if (key_moving)
		keys_until = time + 1.2;
	if ((mouse1_down && !press_open && key_moving) || (mouse1_clicked && time < keys_until))
		keys_fight = time + 0.1;          // a quick click counts as well
	else if (!mouse1_down && time > keys_fight)
		keys_fight = FALSE;

	if (mouse1_clicked)
	{
		mouse1_clicked = FALSE;
		if (!ctrl_down && !keys_fight)
		{
			if (hover)
			{
				lock_ent = hover;
				pending_swing = TRUE;
				pending_until = 0;
				has_dest = FALSE;
			}
			else
			{
				lock_ent = 0;
				pending_swing = FALSE;
				dest = cursor_world;
				has_dest = TRUE;
			}
		}
	}

	float going = (mouse1_down && !press_open && !lock_ent && !ctrl_down && !keys_fight);
	vector goal = Views_Hold(going, cursor_world);
	if (going)
	{
		dest = goal;
		has_dest = TRUE;
	}

	if (rod)
	{
		face = fish_mine.base_org;
		have_face = TRUE;
	}
	else if (keys_fight)
	{
		lock_ent = 0;
		pending_swing = FALSE;
		has_dest = FALSE;
		want_attack = TRUE;
		face = hover ? (vector)getentity(hover, GE_ORIGIN) : cursor_world;
		have_face = TRUE;
		if (key_moving)
			move = Turn_Way(keys_x, keys_y);
	}
	else if (stand_attack)
	{
		lock_ent = 0;
		pending_swing = FALSE;
		has_dest = FALSE;
		want_attack = TRUE;
		face = cursor_world;
		have_face = TRUE;
	}
	else if (key_moving)
	{
		lock_ent = 0;
		pending_swing = FALSE;
		has_dest = FALSE;
		move = Turn_Way(keys_x, keys_y);   // moveright -> east (+X), forward -> north (+Y), unless the camera has turned
	}
	else if (lock_ent)
	{
		vector tpos = (lock_open && open_hung > 2) ? Door_Middle(lock_ent, open_hung) : (vector)getentity(lock_ent, GE_ORIGIN);
		vector to = tpos - player_org;
		to_z = 0;
		face = tpos;
		have_face = TRUE;
		// Big monsters are reached at their edge, not their middle.
		float dist = vlen(to) - getstatf(STAT_QDC_LOCKRAD);
		float range = getstatf(STAT_QDC_RANGE);
		if (lock_open)
			range = open_reach;
		float ready = (dist <= range);
		if (ready && !lock_open && getstatf(STAT_QDC_RANGED) && !Input_ClearShot(tpos))
			ready = FALSE;
		if (ready)
		{
			if (lock_open)
				lock_ent = 0;
			else if (mouse1_down)
				want_attack = TRUE;
			else if (pending_swing)
			{
				if (!pending_until)
					pending_until = time + 0.15;
				want_attack = TRUE;
				if (time > pending_until)
				{
					pending_swing = FALSE;
					lock_ent = 0;
				}
			}
			else
				lock_ent = 0;
		}
		else if (mouse1_down || pending_swing || lock_open)
		{
			move = normalize(to);
			if (Input_PitAhead(move))
				move = '0 0 0';
		}
		else
			lock_ent = 0;
	}
	else if (has_dest)
	{
		vector td = dest - player_org;
		td_z = 0;
		if (vlen(td) < 12)
			has_dest = FALSE;
		else
		{
			move = normalize(td);
			face = dest;
			have_face = TRUE;
		}
	}

	// Right mouse: fire the found weapon at the cursor. Standing still, unless
	// the keys say otherwise.
	float want_fire = mouse2_down && getstatf(STAT_QDC_FOUND);
	if (want_fire)
	{
		face = cursor_world;
		have_face = TRUE;
		if (!key_moving)
			move = '0 0 0';
	}

	if (key_moving)
	{
		if (want_attack || want_fire)
			keys_slow = time + 0.25;
		local_swing_until = 0;
	}
	else
	{
		if (want_attack)
		{
			move = '0 0 0';
			if (time >= local_swing_until)
				local_swing_until = time + 0.3;
		}
		// Stand still while our swing plays out, and during hit stop.
		if (time < local_swing_until || time < hitstop_until)
			move = '0 0 0';
	}

	// Turn the wish into Quake input: face a yaw and walk forward, or face
	// what we are attacking and walk whichever way the keys say.
	float yaw = input_angles_y;
	if (move != '0 0 0' && !(want_attack || want_fire))
		yaw = vectoyaw(move);
	else if (have_face)
	{
		vector fd = face - player_org;
		fd_z = 0;
		if (vlen(fd) > 1)
			yaw = vectoyaw(fd);
	}

	float speed = Input_Speed();
	if (key_moving && time < keys_slow)
	{
		speed = getstatf(STAT_QDC_MOVESPEED) * 0.8;         // no sprinting while you swing
		if (time < hitstop_until)
			speed = speed * 0.45;          // a blow that lands is still felt
	}
	float jump = input_buttons & 2;   // Space is bound to +jump

	input_angles = [0, yaw, 0];
	makevectors(input_angles);
	input_movevalues = [move * v_forward, move * v_right, 0] * speed;
	input_buttons = (want_attack ? 1 : 0) | jump | (want_fire ? 4 : 0);   // 1 attack, 2 jump, 4 found weapon

	if (carve_held && getstatf(STAT_QDC_CARVE))
	{
		input_movevalues = '0 0 0';
		has_dest = pending_swing = lock_ent = 0;
	}
	if (set_open)
	{
		input_movevalues = '0 0 0';
		input_buttons = 0;
	}

	// Tell the server where the cursor is and what we're attacking.
	input_cursor_screen = [cursor_pos_x / screen_size_x * 2 - 1, cursor_pos_y / screen_size_y * 2 - 1, 0];
	input_cursor_trace_start = cam_origin;
	input_cursor_trace_endpos = cursor_world;
	input_cursor_entitynumber = keys_fight ? hover : lock_ent;

	setproperty(VF_CL_VIEWANGLES, input_angles);
}
