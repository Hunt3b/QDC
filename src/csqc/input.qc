// input.qc
// Diablo 2 style mouse controls.
//
//   Left click on the ground   walk there (hold to keep walking toward the cursor)
//   Left click on an enemy     walk up to it and swing (hold to keep swinging)
//   Shift + left click         swing where you stand, toward the cursor
//   Space                      same as shift + click
//   W A S D                    walk directly (optional; overrides clicking)
//
// The server decides which enemy is under the cursor (it snaps to the
// nearest one) and sends that back as a stat. This file turns clicks into
// a movement direction and an "attack" button for each input packet, which
// keeps Quake's movement prediction working online.

var float autocvar_qdc_movespeed = 280;

vector cursor_pos;          // mouse position on screen
vector cursor_world;        // world point under the mouse
float mouse1_down;
float mouse1_clicked;       // set on press, cleared once handled
float shift_down;
float space_down;

float lock_ent;             // enemy we're attacking (entity number), 0 = none
float pending_swing;        // a single click on an enemy still owes one swing
float pending_until;        // how long to hold the attack button for that swing
vector dest;                // where we're walking to
float has_dest;
float local_swing_until;    // we stand still while our own swing plays

float Input_Event(float evtype, float scanx, float chary, float devid)
{
	switch (evtype)
	{
	case IE_MOUSEABS:
		cursor_pos = [scanx, chary, 0];
		return TRUE;
	case IE_MOUSEDELTA:
		cursor_pos = cursor_pos + [scanx, chary, 0];
		cursor_pos_x = bound(0, cursor_pos_x, screen_size_x);
		cursor_pos_y = bound(0, cursor_pos_y, screen_size_y);
		return TRUE;
	case IE_KEYDOWN:
		if (scanx == K_MOUSE1)
		{
			mouse1_down = TRUE;
			mouse1_clicked = TRUE;
			return TRUE;
		}
		if (scanx == K_LSHIFT || scanx == K_RSHIFT)
			shift_down = TRUE;
		if (scanx == K_SPACE)
		{
			space_down = TRUE;
			return TRUE;
		}
		return FALSE;
	case IE_KEYUP:
		if (scanx == K_MOUSE1)
		{
			mouse1_down = FALSE;
			return TRUE;
		}
		if (scanx == K_LSHIFT || scanx == K_RSHIFT)
			shift_down = FALSE;
		if (scanx == K_SPACE)
		{
			space_down = FALSE;
			return TRUE;
		}
		return FALSE;
	}
	return FALSE;
}

// Called once for every input packet sent to the server.
void Input_Frame()
{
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
		if (getstatf(STAT_QDC_LOCKDEAD) == lock_ent || !(float)getentity(lock_ent, GE_ACTIVE))
		{
			lock_ent = 0;
			pending_swing = FALSE;
		}
	}

	float stand_attack = (space_down || (shift_down && mouse1_down));

	if (mouse1_clicked)
	{
		mouse1_clicked = FALSE;
		if (!shift_down)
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

	if (mouse1_down && !lock_ent && !shift_down)
	{
		dest = cursor_world;
		has_dest = TRUE;
	}

	if (stand_attack)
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
		if (vlen(to) <= QDC_MELEE_RANGE)
		{
			if (mouse1_down)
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
		else if (mouse1_down || pending_swing)
			move = normalize(to);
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

	if (want_attack)
	{
		move = '0 0 0';
		if (time >= local_swing_until)
			local_swing_until = time + 0.3;
	}
	// Stand still while our swing plays out, and during hit stop.
	if (time < local_swing_until || time < hitstop_until)
		move = '0 0 0';

	// Turn the wish into Quake input: face a yaw and walk forward.
	float yaw = input_angles_y;
	if (move != '0 0 0')
		yaw = vectoyaw(move);
	else if (have_face)
	{
		vector fd = face - player_org;
		fd_z = 0;
		if (vlen(fd) > 1)
			yaw = vectoyaw(fd);
	}

	input_angles = [0, yaw, 0];
	input_movevalues = (move != '0 0 0') ? [autocvar_qdc_movespeed, 0, 0] : '0 0 0';
	input_buttons = want_attack ? 1 : 0;   // button0 = attack, never jump

	// Tell the server where the cursor is and what we're attacking.
	input_cursor_screen = [cursor_pos_x / screen_size_x * 2 - 1, cursor_pos_y / screen_size_y * 2 - 1, 0];
	input_cursor_trace_start = cam_origin;
	input_cursor_trace_endpos = cursor_world;
	input_cursor_entitynumber = lock_ent;

	setproperty(VF_CL_VIEWANGLES, input_angles);
}
