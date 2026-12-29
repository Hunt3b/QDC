// shadows.qc
// Shadows under heroes, monsters and furniture, in two ways that work together:
//  1. A light high above. The engine draws everything that moves or stands
//     about as seen from up there (r_shadows 2), and the wall shader darkens
//     the floor behind it (qdc/glsl/defaultwall.glsl).
//  2. The nearest lamps. Whatever comes near one throws a long shadow away from
//     it. The lamps themselves don't (EF_NOSHADOW in ssqc/decor.qc), because
//     their light sits inside them.
// Glow and relief are switched here as well, and all of it is turned down by
// itself on a computer that can't keep up.
// The settings screen (O) picks both, only the first, or none.

var float autocvar_qdc_shadows = 2;        // 0 = none, 1 = from above, 2 = from lamps too
var float autocvar_qdc_bloom = 0.3;        // light that spills over the edges of bright things
var float autocvar_qdc_shadow_lamps = 5;   // lamps that throw shadows at the same time

var float autocvar_qdc_auto = 1;           // 1 = turn things down if the game runs slowly

#define SHADOW_LAMPS 6
#define SHADOW_REACH 760                   // how far from the hero they are drawn

float shadow_light[SHADOW_LAMPS];          // the engine's number for each of these lights
float shadow_used;                         // lamps lit this frame
float shadow_was;                          // the setting the engine last heard about
float shadow_far;
float bloom_was;

void Shadow_Init()
{
	shadow_was = bloom_was = -1;
}

void Feed_Add(string s, float chat);       // team.qc

// Too few pictures a second, for five seconds on end: do without something.
float slow_t, slow_n, slow_from;
float Water_Near();                         // water.qc
void Slow_Watch()
{
	float now = cltime;
	if (!autocvar_qdc_auto || !player_localentnum || time < 12)
	{
		slow_t = 0;
		return;
	}
	if (!slow_t || now - slow_from > 0.5)        // a pause, or something loading
	{
		slow_t = now;
		slow_n = 0;
	}
	slow_from = now;
	slow_n++;
	if (now - slow_t < 5)
		return;
	float fps = slow_n / (now - slow_t);
	slow_t = 0;
	if (cvar("qdc_fpslog"))
	{
		print(sprintf("FPS %.2f\n", fps));          // (for testing: say it, and turn nothing down)
		return;
	}
	// The dearest things go first, and sooner: they are for fast graphics cards
	float dear = (cvar("qdc_edges") > 0 || cvar("qdc_fx") > 1 || (cvar("qdc_water") > 1 && Water_Near()));
	if (fps >= (dear ? 42 : 28))
		return;
	string what;
	if (cvar("qdc_edges") > 0)
	{
		what = (cvar("qdc_edges") > 1) ? "smooth edges are simple" : "smooth edges are off";
		cvar_set("qdc_edges", (cvar("qdc_edges") > 1) ? "1" : "0");
	}
	else if (cvar("qdc_water") > 1 && Water_Near())
	{
		what = "water is simple";
		cvar_set("qdc_water", "1");
	}
	else if (cvar("qdc_fx") > 0)
	{
		what = (cvar("qdc_fx") > 1) ? "extra effects are simple" : "extra effects are off";
		cvar_set("qdc_fx", (cvar("qdc_fx") > 1) ? "1" : "0");
	}
	else if (cvar("qdc_bloom") > 0)
	{
		cvar_set("qdc_bloom", "0");
		what = "glow is off";
	}
	else if (cvar("qdc_relief") > 0)
	{
		cvar_set("qdc_relief", "0");
		what = "relief in stone is off";
	}
	else if (cvar("qdc_shadows") > 0)
	{
		what = (cvar("qdc_shadows") > 1) ? "shadows are simple" : "shadows are off";
		cvar_set("qdc_shadows", (cvar("qdc_shadows") > 1) ? "1" : "0");
	}
	else
		return;
	Feed_Add(strcat("The game ran slowly, so ", what, " now (settings: O)"), FALSE);
}

// Once a frame, when the camera is in place
void Shadow_Frame()
{
	Slow_Watch();
	float on = autocvar_qdc_shadows;
	if (on != shadow_was)
	{
		shadow_was = on;
		cvar_set("r_shadows", on ? "2" : "0");
		cvar_set("r_shadow_realtime_world", (on > 1) ? "1" : "0");
		cvar_set("r_shadow_realtime_world_shadows", (on > 1) ? "1" : "0");
	}
	if (autocvar_qdc_bloom != bloom_was)
	{
		bloom_was = autocvar_qdc_bloom;
		cvar_set("r_bloom", ftos(bloom_was));
	}
	// The engine puts the middle of its picture this far along the view
	float ahead = SHADOW_REACH / 3 - (cam_first ? 200 : vlen(cam_origin - player_org));
	if (fabs(ahead - shadow_far) > 8)
	{
		shadow_far = ahead;
		cvar_set("r_shadows_focus", sprintf("0 0 %d", ahead));
	}
	shadow_used = 0;
}

// A lamp whose light throws shadows. FALSE if there are enough of those already.
float Shadow_Lamp(vector org, float radius, vector colour)
{
	if (autocvar_qdc_shadows < 2 || shadow_used >= min(autocvar_qdc_shadow_lamps, SHADOW_LAMPS))
		return FALSE;
	float n = shadow_light[shadow_used];
	if (!n)
		n = shadow_light[shadow_used] = dynamiclight_spawnstatic(org, radius, colour);
	else
	{
		dynamiclight_set(n, LFIELD_ORIGIN, org);
		dynamiclight_set(n, LFIELD_RADIUS, radius);
		dynamiclight_set(n, LFIELD_COLOUR, colour);
	}
	shadow_used++;
	return TRUE;
}

// Put out the ones nobody asked for
void Shadow_Done()
{
	for (float i = shadow_used; i < SHADOW_LAMPS; i++)
		if (shadow_light[i])
			dynamiclight_set(shadow_light[i], LFIELD_RADIUS, 0);
}
