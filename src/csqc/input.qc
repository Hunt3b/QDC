// input.qc
// Diablo 2 style mouse controls.
//
//   Left click on the ground   walk there (hold to keep walking toward the cursor)
//   Left click on an enemy     walk up to it and swing (hold to keep swinging)
//   Left click on a chest      walk up to it and open it
//   Ctrl + left click          swing where you stand, toward the cursor
//   Shift                      sprint while held
//   Right click                fire your found weapon (grenade launcher etc.)
//   Space                      jump
//   Alt                        show the names of everything lying about, while held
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
//   X                          ask the person next to you something (or click on them)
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
float Sheet_Key(float k);
void Sheet_Toggle();

float sheet_grab;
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
		cursor_pos_x = bound(0, cursor_pos_x, screen_size_x);
		cursor_pos_y = bound(0, cursor_pos_y, screen_size_y);
		return TRUE;
	case IE_KEYDOWN:
		if (scanx == K_MOUSE1 || scanx == K_MOUSE2)
		{
			float b = (scanx == K_MOUSE1) ? 1 : 2;
			// Clicks on the inventory screen, class cards or loot labels come first.
			if (Set_Click(b))
				return TRUE;
			if (Sheet_Click(b) || Sk_Click(b) || Talk_Click(b) || Body_Click(b) || Inv_Click(b) || Shop_Click(b))
				return TRUE;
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
			if (b == 1)
			{
				mouse1_down = TRUE;
				mouse1_clicked = TRUE;
				press_open = FALSE;
			}
			else
				mouse2_down = TRUE;
			return TRUE;
		}
		if (scanx == K_LSHIFT || scanx == K_RSHIFT)
		{
			shift_down = TRUE;
			return TRUE;
		}
		if (scanx == K_LCTRL || scanx == K_RCTRL)
		{
			ctrl_down = TRUE;
			return TRUE;
		}
		if (scanx == K_LALT || scanx == K_RALT)
		{
			alt_down = TRUE;
			return TRUE;
		}
		if (Sheet_Key(scanx) || Talk_Key(scanx))
			return TRUE;
		if (scanx == 'g' || scanx == 'h')
		{
			if (!carve_held)
				localcmd((scanx == 'g') ? "cmd qdc_carve 1\n" : "cmd qdc_carve 2\n");
			carve_held = TRUE;
			if (Carcass_Mine(CARVE_REACH))
				has_dest = pending_swing = lock_ent = 0;
			return TRUE;
		}
		if (scanx == 'v')
		{
			cvar_set("qdc_fp", autocvar_qdc_fp ? "0" : "1");
			Set_Save();
			has_dest = FALSE;
			lock_ent = 0;
			pending_swing = FALSE;
			return TRUE;
		}
		if (scanx == 'i' || scanx == K_TAB)
		{
			inv_open = !inv_open;
			set_open = FALSE;
			sk_open = FALSE;
			return TRUE;
		}
		if (scanx == 'o' || (scanx == K_ESCAPE && (set_open || inv_open || sk_open)))
		{
			set_open = (scanx == 'o') ? !set_open : FALSE;
			if (!set_open)
				Set_Save();
			inv_open = FALSE;
			sk_open = FALSE;
			return TRUE;
		}
		if (scanx == 'm')
		{
			Map_Toggle();
			return TRUE;
		}
		if (scanx == 'n')
		{
			cvar_set("qdc_map", autocvar_qdc_map ? "0" : "1");
			Set_Save();
			return TRUE;
		}
		if (!getstatf(STAT_QDC_CLASS) && scanx >= '1' && scanx <= '4')
		{
			localcmd(strcat("cmd qdc_class ", ftos(scanx - '0'), "\n"));
			return TRUE;
		}
		if ((scanx == 'b' || (scanx == 'c' && !getstatf(STAT_QDC_CLASS))) && saved_game && !getstatf(STAT_QDC_LEVEL))
		{
			cvar_set("qdc_newgame", "0");
			localcmd("cmd qdc_continue\n");
			saved_game = __NULL__;
			return TRUE;
		}
		if (scanx == 'c' && getstatf(STAT_QDC_CLASS))
		{
			Sheet_Toggle();
			return TRUE;
		}
		if (scanx == 'k' && getstatf(STAT_QDC_CLASS))
		{
			sk_open = !sk_open;
			set_open = inv_open = FALSE;
			return TRUE;
		}
		float ab = (scanx == 'e' || scanx == '2') ? 0 : ((scanx == 'r' || scanx == '3') ? 1 : ((scanx == 'f' || scanx == '4') ? 2 : ((scanx == 't' || scanx == '5') ? 3 : -1)));
		if (ab >= 0 && getstatf(STAT_QDC_CLASS) && Skill_Exists(getstatf(STAT_QDC_CLASS), Skill_OnKey(ab)))
		{
			localcmd(strcat("cmd qdc_cast ", ftos(ab), "\n"));
			return TRUE;
		}
		if (scanx == '1' || scanx == 'q')
		{
			localcmd("cmd qdc_drink\n");
			return TRUE;
		}
		return FALSE;
	case IE_KEYUP:
		if (scanx == K_MOUSE1)
		{
			mouse1_down = press_open = FALSE;
			set_drag = sheet_grab = 0;
			return TRUE;
		}
		if (scanx == K_MOUSE2)
		{
			mouse2_down = FALSE;
			return TRUE;
		}
		if (scanx == 'g' || scanx == 'h')
		{
			carve_held = FALSE;
			localcmd("cmd qdc_carve 0\n");
			return TRUE;
		}
		if (scanx == K_LSHIFT || scanx == K_RSHIFT)
			shift_down = FALSE;
		if (scanx == K_LCTRL || scanx == K_RCTRL)
			ctrl_down = FALSE;
		if (scanx == K_LALT || scanx == K_RALT)
			alt_down = FALSE;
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

// Ask for this chest to be opened: the server does it as soon as we stand next to it.
void Input_Open(float chest)
{
	localcmd(strcat("cmd qdc_pick ", ftos(chest), "\n"));
	picking = press_open = TRUE;
}

// First person: Quake's own controls, at the hero's speed.
void Input_First()
{
	vector keys = [input_movevalues_x, input_movevalues_y, 0];
	float jump = input_buttons & 2;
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
	input_cursor_screen = '0 0 0';
	input_cursor_trace_start = cam_origin;
	input_cursor_trace_endpos = cursor_world;
	input_cursor_entitynumber = 0;
}

// Called once for every input packet sent to the server.
void Input_Frame()
{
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

	if (mouse1_down && !press_open && !lock_ent && !ctrl_down && !keys_fight)
	{
		dest = cursor_world;
		has_dest = TRUE;
	}

	if (keys_fight)
	{
		lock_ent = 0;
		pending_swing = FALSE;
		has_dest = FALSE;
		want_attack = TRUE;
		face = hover ? (vector)getentity(hover, GE_ORIGIN) : cursor_world;
		have_face = TRUE;
		if (key_moving)
			move = normalize([keys_y, keys_x, 0]);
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
		move = normalize([keys_y, keys_x, 0]);   // moveright -> east (+X), forward -> north (+Y)
	}
	else if (lock_ent)
	{
		vector tpos = (vector)getentity(lock_ent, GE_ORIGIN);
		vector to = tpos - player_org;
		to_z = 0;
		face = tpos;
		have_face = TRUE;
		// Big monsters are reached at their edge, not their middle.
		float dist = vlen(to) - getstatf(STAT_QDC_LOCKRAD);
		float range = getstatf(STAT_QDC_RANGE);
		if (lock_open)
			range = 44;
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
