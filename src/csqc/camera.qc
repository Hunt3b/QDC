// camera.qc
// Fixed-angle overhead camera, like Diablo 2: it never rotates and stays
// centred on your character.
//
// Wall cut-away: walls between the camera and you are sliced off just above
// the floor by QDC's wall shader (qdc/glsl/defaultwall.glsl). Floors, crates
// and monsters are never cut. Quake only draws the inside faces of a room,
// so ceilings seen from above are invisible anyway.
//
// Console variables (type them in the ~ console to try other values):
//   qdc_cam_pitch  how steeply the camera looks down, in degrees (90 = straight down)
//   qdc_cam_dist   how far the camera is from you
//   qdc_cam_fov    field of view; smaller = flatter, more zoomed in
//   qdc_cam_cut    how far in front of you the wall cut-away starts; smaller cuts more

var float autocvar_qdc_cam_pitch = 50;
var float autocvar_qdc_cam_dist = 800;
var float autocvar_qdc_cam_fov = 46;
var float autocvar_qdc_cam_cut = 60;
var float autocvar_qdc_shake = 1;

vector cam_origin;
float cam_focus_z;           // smoothed height the camera looks at
vector cam_forward;
vector player_org;         // feet-ish position of our player
float cam_pull;              // 0 to 1: stepped back for a boss
float cam_mindist;           // walls nearer the camera than this are cut
float cam_floor;             // height of the floor the hero stands on
float cut_sent;              // last settings given to the wall shader

void Camera_Init()
{
	// The wall shader reads these. They have to exist before the first map loads.
	registercvar("qdc_cut_depth", "740");
	registercvar("qdc_cut_drop", "653");
	registercvar("qdc_cut_sin", "0.766");
	registercvar("qdc_cut_cos", "0.643");
}
float shake;               // current shake strength, 0..1, decays quickly
float flash_alpha;         // full-screen hit flash
float last_hitcount;
float hitstop_until;       // local copy for freezing input during hit stop

vector screen_size;

// Mouse and movement state shared by several files (see input.qc)
vector cursor_pos;          // mouse position on screen
vector cursor_world;        // world point under the mouse
float lock_ent;             // enemy we're attacking (entity number), 0 = none
float pending_swing;        // a single click on an enemy still owes one swing
vector dest;                // where we're walking to
float has_dest;
float set_open;             // the settings screen is showing (settings.qc)

float crandom() { return 2 * (random() - 0.5); }

void Camera_Update(float w, float h)
{
	screen_size = [w, h, 0];

	// clearscene() fills VF_ORIGIN with the engine's predicted eye position.
	vector eye = (vector)getproperty(VF_ORIGIN);
	float vh = getstatf(STAT_VIEWHEIGHT);
	if (!vh)
		vh = 22;
	player_org = eye - [0, 0, vh];
	if (eye == '0 0 0')
		player_org = (vector)getentity(player_localentnum, GE_ORIGIN);

	// Hit feedback from the server: shake, a short freeze, and a flash.
	float hc = getstatf(STAT_QDC_HITCOUNT);
	if (hc != last_hitcount)
	{
		float hpow = getstatf(STAT_QDC_HITPOW);
		if (last_hitcount)   // skip the first stat update after connecting
		{
			shake = max(shake, hpow);
			hitstop_until = time + 0.03 + hpow * 0.1;
			if (hpow >= 0.7)
				flash_alpha = 0.12;
		}
		last_hitcount = hc;
	}
	shake = shake * pow(0.0005, frametime);   // fast exponential decay
	if (shake < 0.01)
		shake = 0;
	flash_alpha = max(0, flash_alpha - frametime * 0.8);

	vector ang = [autocvar_qdc_cam_pitch, 90, 0];   // yaw 90: up on screen is north (+Y)
	makevectors(ang);
	cam_forward = v_forward;

	// The camera follows height lazily, so a jump reads as the hero leaving
	// the floor instead of the whole floor dropping away
	if (fabs(player_org_z - cam_focus_z) > 160)
		cam_focus_z = player_org_z;
	else
		cam_focus_z += (player_org_z - cam_focus_z) * min(1, frametime * 2.5);
	// Step back when something enormous wakes up.
	float pull = (getstatf(STAT_QDC_BOSSHP) > 0) ? 1 : 0;
	if (cam_pull != pull)
	{
		cam_pull += bound(-frametime * 0.7, pull - cam_pull, frametime * 0.7);
		if (fabs(cam_pull - pull) < 0.01)
			cam_pull = pull;
	}
	float ease = cam_pull * cam_pull * (3 - 2 * cam_pull), dist = autocvar_qdc_cam_dist * (1 + 0.28 * ease);
	vector focus = [player_org_x, player_org_y + 70 * ease, cam_focus_z + 16];
	cam_origin = focus - v_forward * dist;
	if (shake && autocvar_qdc_shake)
		cam_origin = cam_origin + (v_right * crandom() + v_up * crandom()) * shake * 7 * autocvar_qdc_shake;

	setproperty(VF_ORIGIN, cam_origin);
	setproperty(VF_ANGLES, ang);
	setproperty(VF_AFOV, autocvar_qdc_cam_fov);
	setproperty(VF_MINDIST, 100);
	cam_mindist = dist - autocvar_qdc_cam_cut;
	cam_floor = cam_focus_z - 40;
	float key = autocvar_qdc_cam_pitch * 7919 + dist * 31 + autocvar_qdc_cam_cut;
	if (key != cut_sent)
	{
		cut_sent = key;
		float sp = sin(autocvar_qdc_cam_pitch * M_PI / 180), cp = cos(autocvar_qdc_cam_pitch * M_PI / 180);
		cvar_set("qdc_cut_depth", ftos(cam_mindist));
		cvar_set("qdc_cut_drop", ftos(dist * sp + 40));
		cvar_set("qdc_cut_sin", ftos(sp));
		cvar_set("qdc_cut_cos", ftos(cp));
	}
	setproperty(VF_DRAWCROSSHAIR, FALSE);
	setproperty(VF_DRAWENGINESBAR, FALSE);
}

// World point under a screen position.
// The trace starts at the cut-away plane and skips any surface that faces
// away from the camera (ceilings, the backs of walls), since those are
// invisible from up here and you should be able to click "through" them.
vector Camera_ScreenToWorld(vector scr)
{
	// unproject's z is screen depth (0 = just in front of the camera,
	// 1 = infinitely far). Two points give the direction of the ray.
	vector near = unproject([scr_x, scr_y, 0]);
	vector dir = normalize(unproject([scr_x, scr_y, 0.9]) - near);
	// Start where the ray enters what is drawn: at the cut-away plane, or
	// just above the floor if it gets that low first.
	float along = max(0.1, dir * cam_forward);
	float t = cam_mindist / along;
	if (dir_z < -0.05)
		t = min(t, (cam_origin_z - cam_floor - 48) / -dir_z);
	vector start = cam_origin + dir * t;
	if (gd_w)
		return Grid_Ray(start, dir);
	vector end = start + dir * 4000;
	float i;
	for (i = 0; i < 40; i++)
	{
		traceline(start, end, MOVE_NOMONSTERS, world);
		if (trace_startsolid || trace_allsolid)
		{
			// Starting inside a wall or outside the level: step forward.
			start = start + dir * 8;
			continue;
		}
		if (trace_fraction >= 1)
			return end;
		if (trace_plane_normal * dir > 0)
		{
			start = trace_endpos + dir * 2;
			continue;
		}
		return trace_endpos;
	}
	return end;
}
