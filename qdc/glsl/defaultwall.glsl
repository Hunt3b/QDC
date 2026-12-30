!!ver 100 450
!!permu FULLBRIGHT
!!permu FOG
!!permu BUMP
!!permu LIGHTSTYLED
!!permu FAKESHADOWS
!!cvarf qdc_cut_ahead
!!cvarf qdc_cut_drop
!!cvarv qdc_cut_turn
!!cvarf qdc_madness
!!cvarf qdc_relief
!!cvarv qdc_seen_old
!!cvarv qdc_seen_new
!!cvarf qdc_seen_fade
!!cvarf qdc_seen_wide
!!cvarf qdc_seen_high
!!cvarf qdc_cut_open
!!cvarf qdc_trims
!!cvarv qdc_trim0
!!cvarv qdc_trim1
!!cvarv qdc_trim2
!!cvarv qdc_trim3
!!cvarv qdc_trim4
!!cvarv qdc_trim5
!!cvarv qdc_trim6
!!cvarv qdc_trim7
!!cvarv qdc_trim8
!!cvarv qdc_trim9
!!cvarv qdc_trim10
!!cvarv qdc_trim11
!!cvarv qdc_trim12
!!cvarv qdc_trim13
!!cvarv qdc_trim14
!!cvarv qdc_trim15
!!cvarv qdc_trim16
!!cvarv qdc_trim17
!!cvarv qdc_trim18
!!cvarv qdc_trim19
!!cvarv qdc_trim20
!!cvarv qdc_trim21
!!cvarv qdc_trim22
!!cvarv qdc_trim23
!!cvarv qdc_trim24
!!cvarv qdc_trim25
!!cvarv qdc_trim26
!!cvarv qdc_trim27
!!cvarv qdc_trim28
!!cvarv qdc_trim29
!!cvarf qdc_areas
!!cvarv qdc_area0
!!cvarv qdc_area1
!!cvarv qdc_area2
!!cvarv qdc_area3
!!cvarv qdc_area4
!!cvarv qdc_area5
!!cvarv qdc_area6
!!cvarv qdc_area7
!!cvarv qdc_area8
!!cvarv qdc_area9
!!cvarv qdc_areain0
!!cvarv qdc_areain1
!!cvarv qdc_areain2
!!cvarv qdc_areain3
!!samps diffuse
!!samps =BUMP normalmap
!!samps =FULLBRIGHT fullbright
!!samps lightmap
!!samps =LIGHTSTYLED lightmap1 lightmap2 lightmap3
!!samps =FAKESHADOWS shadowmap

// QDC's wall shader. It replaces the engine's for every brush surface and
// does two jobs: ordinary lightmapped walls, and fading walls out of the way.
//
// Walls fade as you come level with them, so you can always see the room you
// are in. Everything low (floors, crates, the foot of each wall) stays.
// Floors and raised platforms are different: seen from below, they only open
// up where they would hide the hero.
// camera.qc works the numbers out:
//   qdc_cut_ahead  how far north of the camera the hero is; 0 = first person,
//                  where nothing fades
//   qdc_cut_drop   how far the hero's floor is below the camera
// qdc_wallskin.glsl does the same to the things that hang on walls.
//
// With FAKESHADOWS (r_shadows 2, the "Shadows" setting) the engine first draws
// every hero, monster and piece of furniture as seen from a light high above.
// Whatever is behind one of them there, is in its shadow here.

#include "sys/defs.h"
#include "sys/fog.h"
#ifdef FAKESHADOWS
#include "sys/pcf.h"
varying vec4 shadow_at;
varying float shadow_face;   // how much this surface faces up: walls hardly take shadows
#endif

uniform float cvar_qdc_cut_ahead;
uniform float cvar_qdc_cut_drop;
uniform vec3 cvar_qdc_cut_turn;      // the camera has swung round (csqc/views.qc): cos and sin of how far, and how flat it looks
uniform float cvar_qdc_relief;      // 0 = flat
#ifdef BUMP
varying vec3 eye_at, sky_at;
#endif
varying vec2 lit_from;               // the light high above, along the texture and across
uniform float cvar_qdc_madness;     // the last level: walls that won't keep still (madness.qc)

varying vec2 tc;
varying vec2 lm0;
#ifdef LIGHTSTYLED
varying vec2 lm1, lm2, lm3;
#endif
varying float cut_north;     // how far north of the hero
varying float cut_height;    // height above the hero's floor
varying float cut_limit;     // anything lower than this always stays
varying float cut_east;      // how far to the side of the hero
varying float cut_floor;     // 1 for floors, platforms and pillars, 2 for walls inside a room

// Rooms nobody has been to aren't there (src/ssqc/sight.qc): a bit for each cell
uniform vec3 cvar_qdc_seen_old;      // seen a while ago
uniform vec3 cvar_qdc_seen_new;      // just now: these fade in
uniform float cvar_qdc_seen_fade;
uniform float cvar_qdc_seen_wide;    // cells across; 0 = show everything
uniform float cvar_qdc_seen_high;
varying vec3 where;                  // the wall or floor itself, and 1 for parts of rooms

varying vec2 cut_eye;        // where the camera is

varying vec3 area_at;        // just in front of this surface
varying vec4 trim_at;        // the surface itself, and whether it is a floor

#ifdef VERTEX_SHADER
void main()
{
	area_at = (m_model * vec4(v_position.xyz + v_normal * 2.0, 1.0)).xyz;
	trim_at = vec4((m_model * vec4(v_position.xyz, 1.0)).xyz, step(0.5, v_normal.z));
	tc = v_texcoord;
	lm0 = v_lmcoord;
	#ifdef LIGHTSTYLED
		lm1 = v_lmcoord2;
		lm2 = v_lmcoord3;
		lm3 = v_lmcoord4;
	#endif
	vec3 rel = v_position.xyz - e_eyepos;
	vec2 swung = vec2(cvar_qdc_cut_turn.x * rel.x + cvar_qdc_cut_turn.y * rel.y, cvar_qdc_cut_turn.x * rel.y - cvar_qdc_cut_turn.y * rel.x);
	cut_north = (cvar_qdc_cut_ahead > 0.0) ? swung.y - cvar_qdc_cut_ahead : 9999.0;
	cut_height = rel.z + cvar_qdc_cut_drop;
	// Brush models (crates, switches) have an origin of their own; the world
	// doesn't. The rooms of a random level are brush models too, but
	// tools/rooms.py puts their origins far below the floor.
	cut_limit = (dot(m_model[3].xyz, m_model[3].xyz) > 1.0 && m_model[3].z > -400.0) ? 72.0 : 12.0;
	cut_east = swung.x;
	// (the tops of rails and ledges high up on a wall go with the wall)
	cut_floor = (m_model[3].z < -2155.0) ? 2.0 : ((v_normal.z > 0.7 && cut_height < 105.0) || m_model[3].z < -2100.0) ? 1.0 : 0.0;
	vec4 at_w = m_model * vec4(v_position.xyz - vec3(v_normal.xy, 0.0) * 6.0, 1.0);
	lit_from = vec2(dot(vec3(-0.55, 0.35, 0.75), v_svector), dot(vec3(-0.55, 0.35, 0.75), v_tvector));
	#ifdef BUMP
		eye_at = vec3(dot(-rel, v_svector), dot(-rel, v_tvector), dot(-rel, v_normal));
		sky_at = vec3(lit_from, dot(vec3(-0.55, 0.35, 0.75), v_normal));
	#endif
	where = vec3(at_w.xy, (m_model[3].z < -400.0) ? 1.0 : 0.0);
	#ifdef FAKESHADOWS
		shadow_at = l_cubematrix * vec4(v_position.xyz, 1.0);
		shadow_face = clamp(v_normal.z * 1.4, 0.35, 1.0);
	#endif
	gl_Position = ftetransform();
	cut_eye = (m_model * vec4(e_eyepos, 1.0)).xy;
}
#endif

#ifdef FRAGMENT_SHADER
// What hangs from ceilings that aren't seen is left out (src/csqc/trim.qc)
uniform float cvar_qdc_trims;
uniform vec3 cvar_qdc_trim0;
uniform vec3 cvar_qdc_trim1;
uniform vec3 cvar_qdc_trim2;
uniform vec3 cvar_qdc_trim3;
uniform vec3 cvar_qdc_trim4;
uniform vec3 cvar_qdc_trim5;
uniform vec3 cvar_qdc_trim6;
uniform vec3 cvar_qdc_trim7;
uniform vec3 cvar_qdc_trim8;
uniform vec3 cvar_qdc_trim9;
uniform vec3 cvar_qdc_trim10;
uniform vec3 cvar_qdc_trim11;
uniform vec3 cvar_qdc_trim12;
uniform vec3 cvar_qdc_trim13;
uniform vec3 cvar_qdc_trim14;
uniform vec3 cvar_qdc_trim15;
uniform vec3 cvar_qdc_trim16;
uniform vec3 cvar_qdc_trim17;
uniform vec3 cvar_qdc_trim18;
uniform vec3 cvar_qdc_trim19;
uniform vec3 cvar_qdc_trim20;
uniform vec3 cvar_qdc_trim21;
uniform vec3 cvar_qdc_trim22;
uniform vec3 cvar_qdc_trim23;
uniform vec3 cvar_qdc_trim24;
uniform vec3 cvar_qdc_trim25;
uniform vec3 cvar_qdc_trim26;
uniform vec3 cvar_qdc_trim27;
uniform vec3 cvar_qdc_trim28;
uniform vec3 cvar_qdc_trim29;
// Each number holds both ends of the box, and x is below nothing when the tops of things go
// too, not only their sides
bool in_trim(vec4 p, vec3 box)
{
	if (p.w > 0.5 && box.x > 0.0)
		return false;
	vec3 hi = floor(abs(box) / 4096.0), lo = abs(box) - hi * 4096.0;
	return all(greaterThanEqual(p.xyz, lo - vec3(1024.0, 1024.0, 1023.9))) && all(lessThanEqual(p.xyz, hi - vec3(1024.0, 1024.0, 1023.0)));
}
bool trimmed(vec4 p)
{
	float n = cvar_qdc_trims;
	if (n < 0.5)
		return false;
	if (n > 0.5 && in_trim(p, cvar_qdc_trim0)) return true;
	if (n > 1.5 && in_trim(p, cvar_qdc_trim1)) return true;
	if (n > 2.5 && in_trim(p, cvar_qdc_trim2)) return true;
	if (n > 3.5 && in_trim(p, cvar_qdc_trim3)) return true;
	if (n > 4.5 && in_trim(p, cvar_qdc_trim4)) return true;
	if (n > 5.5 && in_trim(p, cvar_qdc_trim5)) return true;
	if (n > 6.5 && in_trim(p, cvar_qdc_trim6)) return true;
	if (n > 7.5 && in_trim(p, cvar_qdc_trim7)) return true;
	if (n > 8.5 && in_trim(p, cvar_qdc_trim8)) return true;
	if (n > 9.5 && in_trim(p, cvar_qdc_trim9)) return true;
	if (n > 10.5 && in_trim(p, cvar_qdc_trim10)) return true;
	if (n > 11.5 && in_trim(p, cvar_qdc_trim11)) return true;
	if (n > 12.5 && in_trim(p, cvar_qdc_trim12)) return true;
	if (n > 13.5 && in_trim(p, cvar_qdc_trim13)) return true;
	if (n > 14.5 && in_trim(p, cvar_qdc_trim14)) return true;
	if (n > 15.5 && in_trim(p, cvar_qdc_trim15)) return true;
	if (n > 16.5 && in_trim(p, cvar_qdc_trim16)) return true;
	if (n > 17.5 && in_trim(p, cvar_qdc_trim17)) return true;
	if (n > 18.5 && in_trim(p, cvar_qdc_trim18)) return true;
	if (n > 19.5 && in_trim(p, cvar_qdc_trim19)) return true;
	if (n > 20.5 && in_trim(p, cvar_qdc_trim20)) return true;
	if (n > 21.5 && in_trim(p, cvar_qdc_trim21)) return true;
	if (n > 22.5 && in_trim(p, cvar_qdc_trim22)) return true;
	if (n > 23.5 && in_trim(p, cvar_qdc_trim23)) return true;
	if (n > 24.5 && in_trim(p, cvar_qdc_trim24)) return true;
	if (n > 25.5 && in_trim(p, cvar_qdc_trim25)) return true;
	if (n > 26.5 && in_trim(p, cvar_qdc_trim26)) return true;
	if (n > 27.5 && in_trim(p, cvar_qdc_trim27)) return true;
	if (n > 28.5 && in_trim(p, cvar_qdc_trim28)) return true;
	if (n > 29.5 && in_trim(p, cvar_qdc_trim29)) return true;
	return false;
}
// Levels with rooms above rooms (shared/areas.qc): only what is in one of these boxes is there.
uniform float cvar_qdc_areas;         // how many boxes, 0 = another sort of level
uniform vec3 cvar_qdc_area0;
uniform vec3 cvar_qdc_area1;
uniform vec3 cvar_qdc_area2;
uniform vec3 cvar_qdc_area3;
uniform vec3 cvar_qdc_area4;
uniform vec3 cvar_qdc_area5;
uniform vec3 cvar_qdc_area6;
uniform vec3 cvar_qdc_area7;
uniform vec3 cvar_qdc_area8;
uniform vec3 cvar_qdc_area9;
uniform vec3 cvar_qdc_areain0, cvar_qdc_areain1, cvar_qdc_areain2, cvar_qdc_areain3;     // how far each is out of the dark
// Each number holds both ends of the box
float area_box(vec3 p, vec3 box)
{
	vec3 hi = floor(box / 4096.0), lo = box - hi * 4096.0;
	vec3 a = step(lo, p + 1024.0) * step(p + 1024.0, hi);
	return a.x * a.y * a.z;
}
float area(vec3 p)
{
	float n = cvar_qdc_areas, a = 0.0;
	if (n < 0.5)
		return 1.0;
	if (n > 0.5) a = max(a, area_box(p, cvar_qdc_area0) * cvar_qdc_areain0.x);
	if (n > 1.5) a = max(a, area_box(p, cvar_qdc_area1) * cvar_qdc_areain0.y);
	if (n > 2.5) a = max(a, area_box(p, cvar_qdc_area2) * cvar_qdc_areain0.z);
	if (n > 3.5) a = max(a, area_box(p, cvar_qdc_area3) * cvar_qdc_areain1.x);
	if (n > 4.5) a = max(a, area_box(p, cvar_qdc_area4) * cvar_qdc_areain1.y);
	if (n > 5.5) a = max(a, area_box(p, cvar_qdc_area5) * cvar_qdc_areain1.z);
	if (n > 6.5) a = max(a, area_box(p, cvar_qdc_area6) * cvar_qdc_areain2.x);
	if (n > 7.5) a = max(a, area_box(p, cvar_qdc_area7) * cvar_qdc_areain2.y);
	if (n > 8.5) a = max(a, area_box(p, cvar_qdc_area8) * cvar_qdc_areain2.z);
	if (n > 9.5) a = max(a, area_box(p, cvar_qdc_area9) * cvar_qdc_areain3.x);
	return min(a, 1.0);
}
// Relief: light parts of a texture stand up from it, dark ones lie deeper. What
// comes back is how steeply it rises at this spot, along the texture and across.
float relief_high(vec2 at) { return dot(texture2D(s_diffuse, at).rgb, vec3(0.45, 0.4, 0.15)); }
vec2 relief(vec2 at, vec3 here)
{
#if __VERSION__ >= 130
	vec2 d = 1.0 / vec2(textureSize(s_diffuse, 0));
#else
	vec2 d = vec2(1.0 / 96.0);
#endif
	float h = dot(here, vec3(0.45, 0.4, 0.15));
	// On a wall seen from the side many grains share a pixel, and each frame would show another
	vec2 many = max(abs(dFdx(at)), abs(dFdy(at))) / d;
	float near = 1.0 - smoothstep(1.2, 3.0, max(many.x, many.y));
	return near * (cvar_qdc_cut_ahead > 0.0 ? 2.0 : 1.1) * vec2(h - relief_high(at + vec2(d.x, 0.0)), h - relief_high(at + vec2(0.0, d.y)));
}
// Walls are solid. Only when one of them hides the hero (Cut_Update in csqc/ceiling.qc
// says so, 0 to 1) does a window open in it, round where they are; it is measured by
// the floor that this bit of wall hides. Every wall and all that hangs on it goes by this.
// What comes back is how far inside the wall this spot is; below 0 it is cut away. The cut
// is a clean one, with a dark rim: anything half there would have to be a pattern of
// dots, and that shimmers with every step.
uniform float cvar_qdc_cut_open;
vec2 swing_back(vec2 p) { return vec2(cvar_qdc_cut_turn.x * p.x - cvar_qdc_cut_turn.y * p.y, cvar_qdc_cut_turn.y * p.x + cvar_qdc_cut_turn.x * p.y); }
float chip(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float broken(vec2 p)
{
	vec2 i = floor(p), f = fract(p);
	return mix(mix(chip(i), chip(i + vec2(1.0, 0.0)), f.x), mix(chip(i + vec2(0.0, 1.0)), chip(i + vec2(1.0, 1.0)), f.x), f.y);
}
float window(float east, float north, float high)
{
	if (cvar_qdc_cut_open <= 0.0)
		return 99.0;
	// (less of it towards the camera: there is only rock there. Outdoors it is narrower:
	// a cliff to one side hides nobody, and has nothing in it)
	vec2 off = vec2(east * (cvar_qdc_seen_wide > 0.0 ? 0.55 : 1.05), north + high * cvar_qdc_cut_turn.z - 24.0);
	off.y *= (off.y < 0.0) ? 1.9 : 1.0;
	float d = length(off) - 112.0 * cvar_qdc_cut_open;
	if (d < 20.0)
	{
		// Broken stone, not a circle. The breaks belong to the place, so they stay put.
		vec2 at = swing_back(vec2(east, north + high * cvar_qdc_cut_turn.z + cvar_qdc_cut_ahead)) + cut_eye;
		d += (broken(at / 26.0) - 0.5) * 30.0 + (broken(at / 9.0 + 5.7) - 0.5) * 10.0;
	}
	// (and rocks beside the hero stay whole out there: only what is south of them is in the way)
	return max(d, (north - (cvar_qdc_seen_wide > 0.0 ? 8.0 : -12.0)) * 3.0);
}
// Pillars and raised floors only open where they cover the hero. Low things never do.
float peephole(float east, float north, float high)
{
	return (north > 40.0 || high < 44.0) ? 99.0 : length(vec2(east, (high - 24.0 + north / cvar_qdc_cut_turn.z) * 0.7)) - 46.0;
}
float rim(float d) { return mix(0.3, 1.0, smoothstep(0.0, 14.0, d)); }
float seen_bit(vec3 m, float c)
{
	float w = (c < 16.0) ? m.x : ((c < 32.0) ? m.y : m.z);
	return mod(floor(w / floor(exp2(mod(c, 16.0)) + 0.5)), 2.0);
}
float seen_room()
{
	if (cvar_qdc_seen_wide < 1.0 || where.z < 0.5)
		return 1.0;
	vec2 g = floor(where.xy / 1024.0 + vec2(cvar_qdc_seen_wide, cvar_qdc_seen_high) * 0.5);
	float c = floor(g.y * cvar_qdc_seen_wide + g.x + 0.5);
	return max(seen_bit(cvar_qdc_seen_old, c), seen_bit(cvar_qdc_seen_new, c) * cvar_qdc_seen_fade);
}
#ifdef FAKESHADOWS
#ifdef USE_ARB_SHADOW
#define SHADOW_TAP(p) float(shadow2D(s_shadowmap, vec3(p, at.z)))
#else
#define SHADOW_TAP(p) float(texture2D(s_shadowmap, p).r >= at.z)
#endif
float shadowed()
{
	vec3 at = ShadowmapCoord(shadow_at);
	vec2 far = abs(at.xy - 0.5);
	float gone = smoothstep(0.38, 0.48, max(far.x, far.y));     // nothing outside the picture
	if (gone >= 1.0 || at.z >= 1.0 || at.z <= 0.0)
		return 1.0;
	// Eight looks around the spot, the same ones everywhere: a soft edge. (Turning them for
	// each pixel makes it softer, but grainy, and the grains crawl as you walk.)
	float turn = 0.4;
	vec2 a = vec2(cos(turn), sin(turn)) * 0.0021;
	vec2 b = vec2(a.y, -a.x);
	float lit = SHADOW_TAP(at.xy + a) + SHADOW_TAP(at.xy - a) + SHADOW_TAP(at.xy + b) + SHADOW_TAP(at.xy - b);
	a *= 0.45;
	b *= 0.45;
	lit += SHADOW_TAP(at.xy + a + b) + SHADOW_TAP(at.xy - a - b) + SHADOW_TAP(at.xy + a - b) + SHADOW_TAP(at.xy - a + b);
	return mix(1.0 - 0.68 * shadow_face * (1.0 - lit / 8.0), 1.0, gone);
}
#endif
#ifdef BUMP
// Stone with real depth (sharp/*_norm.tga, made by tools/sharpen_textures.py): r and g are
// which way it leans, b how it shines and a how far it stands out
vec2 sunk(vec2 at, vec3 eye)
{
	if (cvar_qdc_relief <= 0.0)
		return at;
	vec3 v = normalize(eye);
	vec2 far = v.xy / max(v.z, 0.35) * 1.8 * min(cvar_qdc_relief, 1.5) * 4.0 / vec2(textureSize(s_normalmap, 0));   // 1.8 units deep, 4 grains a unit
	vec2 dx = dFdx(at), dy = dFdy(at);
	float deep = 0.0, was = 0.0, h = 1.0 - textureGrad(s_normalmap, at, dx, dy).a, h_was = h;
	for (int i = 0; i < 14; i++)
	{
		if (deep >= h)
			break;
		was = deep; h_was = h;
		deep += 1.0 / 14.0;
		h = 1.0 - textureGrad(s_normalmap, at - far * deep, dx, dy).a;
	}
	float k = clamp((h_was - was) / max((h_was - was) + (deep - h), 0.0001), 0.0, 1.0);
	return at - far * mix(was, deep, k);
}
vec3 lean(vec4 n) { vec2 a = n.xy * 2.0 - 1.0; return normalize(vec3(a, sqrt(max(1.0 - dot(a, a), 0.05)))); }
#endif
void main()
{
	float shade = 1.0, room = seen_room() * area(area_at);
	if (room <= 0.0 || trimmed(trim_at))
		discard;
	if (cut_height > cut_limit && cvar_qdc_areas < 0.5)
	{
		float in_wall = 99.0;
		if (cvar_qdc_cut_ahead > 0.0)
			in_wall = (cut_floor > 0.5 && cut_floor < 1.5) ? peephole(cut_east, cut_north, cut_height) : window(cut_east, cut_north, cut_height);
		if (in_wall < 0.0)
			discard;
		shade = rim(in_wall);
	}

	// A roof that is half gone (Roof_Predraw in csqc/ents.qc) isn't glass: it breaks open
	// from where the hero stands, with the same edge as a window
	float whole = e_colourident.a;
	if (whole < 0.999)
	{
		vec2 spot = where.xy;
		float edge = length(vec2(cut_east, cut_north)) - (1.0 - whole) * 820.0
			+ (broken(spot / 26.0) - 0.5) * 60.0 + (broken(spot / 9.0 + 5.7) - 0.5) * 16.0;
		if (edge < 0.0)
			discard;
		shade *= rim(edge);
	}

	vec2 at = tc;
	if (cvar_qdc_madness > 0.0)
	{
		float m = cvar_qdc_madness * (cut_floor > 0.5 ? 0.35 : 1.0);
		at += m * 0.055 * vec2(sin(tc.y * 5.1 + e_time * 0.9) + 0.5 * sin(tc.y * 11.7 - e_time * 1.7),
			sin(tc.x * 4.3 + e_time * 0.7) + 0.4 * sin((tc.x + tc.y) * 7.9 + e_time * 1.3));
	}
	#ifdef BUMP
		at = sunk(at, eye_at);
	#endif
	vec4 col = texture2D(s_diffuse, at);
	vec3 light;
	#ifdef LIGHTSTYLED
		light = texture2D(s_lightmap0, lm0).rgb * e_lmscale[0].rgb;
		light += texture2D(s_lightmap1, lm1).rgb * e_lmscale[1].rgb;
		light += texture2D(s_lightmap2, lm2).rgb * e_lmscale[2].rgb;
		light += texture2D(s_lightmap3, lm3).rgb * e_lmscale[3].rgb;
	#else
		light = texture2D(s_lightmap, lm0).rgb * e_lmscale.rgb;
	#endif
	// The tops of beams and the like: nobody was ever to see them, so they were never lit
	if (cvar_qdc_areas > 0.5)
		light = max(light, vec3(0.16, 0.15, 0.14));
	if (cvar_qdc_madness > 0.0)          // and the light breathes
		light *= 1.0 + cvar_qdc_madness * 0.22 * sin(e_time * 1.1 + tc.x * 0.8 + tc.y * 0.6);
	vec3 glint = vec3(0.0);        // off metal and the like: most things are dry
	#ifdef BUMP
		vec4 stone = texture2D(s_normalmap, at);
		vec3 n = lean(stone), l = normalize(sky_at * vec3(1.0, 1.0, 1.0) + vec3(0.0, 0.0, 0.8)), v = normalize(eye_at);
		light *= clamp(1.0 + 1.05 * cvar_qdc_relief * (dot(n, l) - l.z), 0.5, 1.6);
		float edge = pow(1.0 - max(dot(n, v), 0.0), 4.0);
		glint = cvar_qdc_relief * light * mix(vec3(0.35), col.rgb * 2.2, 0.6) * max(stone.b - 0.17, 0.0) * 1.3 * (0.5 * pow(max(dot(n, normalize(l + v)), 0.0), 40.0) + 0.05 * edge);
	#else
	if (cvar_qdc_relief > 0.0)
		light *= clamp(1.0 + cvar_qdc_relief * 2.4 * dot(relief(at, col.rgb), lit_from), 0.55, 1.7);
	#endif
	#ifdef FAKESHADOWS
		float sun = shadowed();
		light *= sun;
		glint *= sun;
	#endif
	col.rgb = (col.rgb * light + glint) * shade;
	#ifdef FULLBRIGHT
		vec4 glow = texture2D(s_fullbright, at);
		col.rgb += glow.rgb * glow.a * shade;
	#endif
	col.rgb *= room;
	gl_FragColor = fog4(vec4(col.rgb * e_colourident.rgb, col.a));
}
#endif
