// camera.qc
// Fixed-angle overhead camera, like Diablo 2: it stays centred on your character and
// never rotates, but for Quake's own level, where it has four sides to look from (turn.qc).
//
// A wall between the camera and you opens round you: QDC's wall shader does it
// (qdc/glsl/defaultwall.glsl). Floors, crates and monsters never fade. Quake
// only draws the inside faces of a room, so ceilings seen from above are
// invisible anyway.
//
// First person (V, or the settings screen) puts the camera in the hero's eyes
// instead, and nothing fades. Any screen that needs the mouse pointer stops the
// view turning until it is closed.
//
// Console variables (type them in the ~ console to try other values):
//   qdc_cam_pitch  how steeply the camera looks down, in degrees (90 = straight down)
//   qdc_cam_dist   how far the camera is from you
//   qdc_cam_fov    field of view; smaller = flatter, more zoomed in

var float autocvar_qdc_cam_pitch = 50;
var float autocvar_qdc_cam_dist = 800;
var float autocvar_qdc_cam_fov = 46;
#define CAM_NEAR 420             // how close, and how far off, the wheel goes
#define CAM_FAR 1200
var float autocvar_qdc_shake = 1;
var float autocvar_qdc_fp = 0;            // 1 = first person
var float autocvar_qdc_fp_fov = 95;
var float autocvar_qdc_fp_sens = 1;       // how fast the mouse turns the view

var float autocvar_qdc_cam_turn = 1;      // it turns by itself in Quake's own level

vector cam_origin;
var float cam_yaw = 90;      // which way is up on the screen: 90 = north
float cam_focus_z;           // smoothed height the camera looks at
vector player_org;         // feet-ish position of our player
float cam_pull;              // 0 to 1: stepped back for a boss
float cam_begun;             // when the camera had found the hero
vector cam_was;              // where the hero was a frame ago
float cam_floor;             // height of the floor the hero stands on
float cut_sent;              // last settings given to the wall shader

void Storeys_Init();             // storeys.qc
void Turn_Init();                // turn.qc
void Turn_Update();
float view_yaw, view_pitch, view_far;     // views.qc: what a place adds to the angle and the distance
void Views_Update();
void Views_Keys();
float Area_Hidden(vector p);
void Camera_Init()
{
	// The wall shader reads these. They have to exist before the first map loads.
	registercvar("qdc_cut_ahead", "514");
	registercvar("qdc_cut_drop", "653");
	registercvar("qdc_cut_turn", "1 0 0.84");
	registercvar("qdc_seen_old", "0 0 0");
	registercvar("qdc_seen_new", "0 0 0");
	registercvar("qdc_seen_fade", "0");
	registercvar("qdc_seen_wide", "0");
	registercvar("qdc_seen_high", "0");
	registercvar("qdc_cut_open", "0");
	Storeys_Init();
	Turn_Init();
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
float talk_open;            // so is the window for asking questions (talk.qc)
float set_open;             // the settings screen is showing (settings.qc)
float inv_open, sk_open, sheet_open;     // the inventory, skill and character screens
float title_on;               // this is the title screen (title.qc)
float shop_open;             // which vendor is trading (1-3), 0 = none

float cam_first;            // looking through the hero's eyes this frame
float cam_look;             // ... and the mouse turns the view
vector cam_fwd, cam_right, cam_up;     // first person: which way we look

float crandom() { return 2 * (random() - 0.5); }

// Tell the wall shaders where the hero is, seen from the camera.
void Camera_SendCut(float ahead, float drop)
{
	if (ahead * 7919 + drop == cut_sent)
		return;
	cut_sent = ahead * 7919 + drop;
	cvar_set("qdc_cut_ahead", ftos(ahead));
	cvar_set("qdc_cut_drop", ftos(drop));
}

// How wide and how high the view is, for each step forward. Worked out here and not left
// to the engine (VF_AFOV): until it draws, it goes by the shape of the last picture it
// drew, and that is the small square portrait in the health bar. The effects would then
// be fitted to the wrong view. The same sum as the engine's: a 4:3 view, made wider.
vector cam_lens;
void Camera_Lens(float fov)
{
	cam_lens_y = tan(fov * M_PI / 360) * 0.75;
	cam_lens_x = cam_lens_y * screen_size_x / max(1, screen_size_y);
	if (screen_size_x * 3 < screen_size_y * 4)
	{
		cam_lens_y = tan(fov * M_PI / 360);
		cam_lens_x = cam_lens_y * screen_size_x / max(1, screen_size_y);
	}
	setproperty(VF_FOV, [atan(cam_lens_x) * 360 / M_PI, atan(cam_lens_y) * 360 / M_PI, 0]);
}

void Camera_First(vector eye)
{
	vector ang = (vector)getproperty(VF_CL_VIEWANGLES);
	if (shake && autocvar_qdc_shake)
		ang += [crandom(), crandom(), crandom()] * shake * 1.6 * autocvar_qdc_shake;
	makevectors(ang);
	cam_fwd = v_forward;
	cam_right = v_right;
	cam_up = v_up;
	cam_origin = eye;
	cam_focus_z = player_org_z;
	cam_floor = cam_focus_z - 40;
	setproperty(VF_ORIGIN, eye);
	setproperty(VF_ANGLES, ang);
	Camera_Lens(autocvar_qdc_fp_fov);
	setproperty(VF_MINDIST, 3);
	Camera_SendCut(0, 0);
	setproperty(VF_DRAWCROSSHAIR, FALSE);
	setproperty(VF_DRAWENGINESBAR, FALSE);
}

// What the middle of the view is on.
vector Camera_Ahead()
{
	traceline(cam_origin, cam_origin + cam_fwd * 3000, MOVE_NOMONSTERS, world);
	return trace_endpos - cam_fwd * 4;
}

var float cam_tilt = 50;                 // crake.qc
void Crake_Tilt();
void Scene_Camera();
float Rope_Holds(float n);       // ropes.qc
vector Rope_Where(vector org);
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
	if (Rope_Holds(player_localentnum))
		player_org = Rope_Where(player_org);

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

	// Overhead until a class is chosen (its cards need the pointer) and while
	// dead, so you see what became of you.
	cam_first = (autocvar_qdc_fp && getstatf(STAT_QDC_CLASS) && getstatf(STAT_HEALTH) > 0);
	cam_look = (cam_first && !set_open && !inv_open && !sk_open && !sheet_open && !shop_open && !talk_open);
	if (cam_first)
	{
		Camera_First(eye);
		return;
	}

	Turn_Update();
	Crake_Tilt();
	float pitch = bound(24, cam_tilt + view_pitch, 89);
	vector ang = [pitch, cam_yaw, 0];   // yaw 90: up on screen is north (+Y)
	makevectors(ang);

	// The camera follows height lazily, so a jump reads as the hero leaving
	// the floor instead of the whole floor dropping away
	if (!cam_begun && player_org != '0 0 0')
		cam_begun = time + 1;
	// (at once when they arrive, or are put somewhere else: the window in the walls goes by
	// this height, and would cut a black hole in the higher ground they now stand on)
	if (fabs(player_org_z - cam_focus_z) > 160 || time < cam_begun || vlen(player_org - cam_was) > 200)
		cam_focus_z = player_org_z;
	else
		cam_focus_z += (player_org_z - cam_focus_z) * min(1, frametime * 2.5);
	cam_was = player_org;
	// Step back when something enormous wakes up.
	float pull = (getstatf(STAT_QDC_BOSSHP) > 0) ? 1 : 0;
	if (cam_pull != pull)
	{
		cam_pull += bound(-frametime * 0.7, pull - cam_pull, frametime * 0.7);
		if (fabs(cam_pull - pull) < 0.01)
			cam_pull = pull;
	}
	float ease = cam_pull * cam_pull * (3 - 2 * cam_pull), dist = autocvar_qdc_cam_dist * (1 + 0.28 * ease) * (1 + view_far);
	vector focus = [player_org_x, player_org_y, cam_focus_z + 16] + [v_forward_x, v_forward_y, 0] * (70 * ease / max(0.1, cos(pitch * M_PI / 180)));
	cam_origin = focus - v_forward * dist;
	if (shake && autocvar_qdc_shake)
		cam_origin = cam_origin + (v_right * crandom() + v_up * crandom()) * shake * 7 * autocvar_qdc_shake;

	setproperty(VF_ORIGIN, cam_origin);
	setproperty(VF_ANGLES, ang);
	Camera_Lens(autocvar_qdc_cam_fov);
	setproperty(VF_MINDIST, 100);
	cam_floor = cam_focus_z - 40;
	float sp = sin(pitch * M_PI / 180), cp = cos(pitch * M_PI / 180);
	Camera_SendCut(dist * cp - 70 * ease, dist * sp + 40);
	Scene_Camera();
	setproperty(VF_DRAWCROSSHAIR, FALSE);
	setproperty(VF_DRAWENGINESBAR, FALSE);
}

// Nothing there but the dark outside a Quake level: then it's the spot level with the hero
vector Camera_Nothing(vector near, vector dir, vector end)
{
	if (!areas_n || dir_z > -0.1)
		return end;
	return near + dir * ((player_org_z - 24 - near_z) / dir_z);
}

// World point under a screen position.
// The trace starts where the walls have faded out and skips any surface that faces
// away from the camera (ceilings, the backs of walls), since those are
// invisible from up here and you should be able to click "through" them.
vector Camera_ScreenToWorld(vector scr)
{
	// unproject's z is screen depth (0 = just in front of the camera,
	// 1 = infinitely far). Two points give the direction of the ray.
	vector near = unproject([scr_x, scr_y, 0]);
	vector dir = normalize(unproject([scr_x, scr_y, 0.9]) - near);
	// Start where the ray enters what is drawn: level with the hero, or just
	// above the floor if it gets that low first.
	vector ahead = [cos(cam_yaw * M_PI / 180), sin(cam_yaw * M_PI / 180), 0];
	float t = ((player_org - cam_origin) * ahead - 10) / max(0.05, dir * ahead);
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
			return Camera_Nothing(near, dir, end);
		if (trace_plane_normal * dir > 0 || Area_Hidden(trace_endpos + trace_plane_normal * 2))
		{
			start = trace_endpos + dir * 2;
			continue;
		}
		return trace_endpos;
	}
	return Camera_Nothing(near, dir, end);
}
