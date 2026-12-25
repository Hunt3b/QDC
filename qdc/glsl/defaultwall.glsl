!!ver 100 450
!!permu FULLBRIGHT
!!permu FOG
!!permu LIGHTSTYLED
!!permu FAKESHADOWS
!!cvarf qdc_cut_ahead
!!cvarf qdc_cut_drop
!!cvarf qdc_madness
!!cvarf qdc_relief
!!cvarv qdc_seen_old
!!cvarv qdc_seen_new
!!cvarf qdc_seen_fade
!!cvarf qdc_seen_wide
!!cvarf qdc_seen_high
!!cvarv qdc_keep_at
!!cvarv qdc_keep1
!!cvarv qdc_keep2
!!cvarv qdc_keep3
!!cvarv qdc_keep4
!!cvarv qdc_tile1
!!cvarv qdc_tile2
!!cvarv qdc_tile3
!!cvarv qdc_tile4
!!samps diffuse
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
uniform float cvar_qdc_relief;      // 0 = flat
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

#ifdef VERTEX_SHADER
void main()
{
	tc = v_texcoord;
	lm0 = v_lmcoord;
	#ifdef LIGHTSTYLED
		lm1 = v_lmcoord2;
		lm2 = v_lmcoord3;
		lm3 = v_lmcoord4;
	#endif
	vec3 rel = v_position.xyz - e_eyepos;
	cut_north = (cvar_qdc_cut_ahead > 0.0) ? rel.y - cvar_qdc_cut_ahead : 9999.0;
	cut_height = rel.z + cvar_qdc_cut_drop;
	// Brush models (crates, switches) have an origin of their own; the world
	// doesn't. The rooms of a random level are brush models too, but
	// tools/rooms.py puts their origins far below the floor.
	cut_limit = (dot(m_model[3].xyz, m_model[3].xyz) > 1.0 && m_model[3].z > -400.0) ? 72.0 : 12.0;
	cut_east = rel.x;
	// (the tops of rails and ledges high up on a wall go with the wall)
	cut_floor = (m_model[3].z < -2155.0) ? 2.0 : ((v_normal.z > 0.7 && cut_height < 105.0) || m_model[3].z < -2100.0) ? 1.0 : 0.0;
	vec4 at_w = m_model * vec4(v_position.xyz - vec3(v_normal.xy, 0.0) * 6.0, 1.0);
	lit_from = vec2(dot(vec3(-0.55, 0.35, 0.75), v_svector), dot(vec3(-0.55, 0.35, 0.75), v_tvector));
	where = vec3(at_w.xy, (m_model[3].z < -400.0) ? 1.0 : 0.0);
	#ifdef FAKESHADOWS
		shadow_at = l_cubematrix * vec4(v_position.xyz, 1.0);
		shadow_face = clamp(v_normal.z * 1.4, 0.35, 1.0);
	#endif
	gl_Position = ftetransform();
}
#endif

#ifdef FRAGMENT_SHADER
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
	return (cvar_qdc_cut_ahead > 0.0 ? 2.0 : 1.1) * vec2(h - relief_high(at + vec2(d.x, 0.0)), h - relief_high(at + vec2(0.0, d.y)));
}
// Not every wall fades (Keep_Send in csqc/ceiling.qc). There are two bits for each of
// the tiles around the hero, 24 across and 12 up: 1 = rock that fades, 2 = rock that
// only opens around the hero, 3 = rock that nobody can be behind and that stays whole.
// What sticks out of a wall goes with the wall beside it.
uniform vec3 cvar_qdc_keep_at;       // the south-west corner of those tiles, and 1 if there are any
uniform vec3 cvar_qdc_keep1, cvar_qdc_keep2, cvar_qdc_keep3, cvar_qdc_keep4;
uniform vec3 cvar_qdc_tile1, cvar_qdc_tile2, cvar_qdc_tile3, cvar_qdc_tile4;
float keep_bit(vec3 a, vec3 b, vec3 c, vec3 d, vec2 p)
{
	vec2 g = floor((p - cvar_qdc_keep_at.xy) / 64.0);
	if (g.x < 0.0 || g.y < 0.0 || g.x > 23.0 || g.y > 11.0)
		return 0.0;
	vec3 m = (g.y < 3.0) ? a : ((g.y < 6.0) ? b : ((g.y < 9.0) ? c : d));
	float n = mod(g.y, 3.0), w = (n < 0.5) ? m.x : ((n < 1.5) ? m.y : m.z);
	return mod(floor(w / floor(exp2(g.x) + 0.5)), 2.0);
}
float kept(vec2 p)
{
	return 2.0 * keep_bit(cvar_qdc_keep1, cvar_qdc_keep2, cvar_qdc_keep3, cvar_qdc_keep4, p)
		+ keep_bit(cvar_qdc_tile1, cvar_qdc_tile2, cvar_qdc_tile3, cvar_qdc_tile4, p);
}
float stays(vec2 p)
{
	if (cvar_qdc_keep_at.z < 0.5)
		return 1.0;
	float k = kept(p);
	if (k > 0.5)
		return k;
	k = max(max(kept(p + vec2(30.0, 0.0)), kept(p - vec2(30.0, 0.0))), max(kept(p + vec2(0.0, 30.0)), kept(p - vec2(0.0, 30.0))));
	return (k > 1.5) ? 3.0 : k;
}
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
	// Eight looks around the spot, turned differently for each pixel: a soft edge
	float turn = 6.2832 * fract(52.9829189 * fract(dot(floor(gl_FragCoord.xy), vec2(0.06711056, 0.00583715))));
	vec2 a = vec2(cos(turn), sin(turn)) * 0.0021;
	vec2 b = vec2(a.y, -a.x);
	float lit = SHADOW_TAP(at.xy + a) + SHADOW_TAP(at.xy - a) + SHADOW_TAP(at.xy + b) + SHADOW_TAP(at.xy - b);
	a *= 0.45;
	b *= 0.45;
	lit += SHADOW_TAP(at.xy + a + b) + SHADOW_TAP(at.xy - a - b) + SHADOW_TAP(at.xy + a - b) + SHADOW_TAP(at.xy - a + b);
	return mix(1.0 - 0.68 * shadow_face * (1.0 - lit / 8.0), 1.0, gone);
}
#endif
void main()
{
	float shade = 1.0, room = seen_room();
	if (room <= 0.0)
		discard;
	if (cut_height > cut_limit)
	{
		// Faded pixels are left out in a fine even pattern, and the wall darkens
		// as it goes, so there is no edge to see.
		float seen = smoothstep(-48.0, 26.0, cut_north);
		seen *= seen;           // lamps shine on what is left of a fading wall, so leave less of it
		if (cut_floor > 0.5)
		{
			// How far this is, on the screen, from the middle of the hero
			vec2 off = vec2(cut_east, (cut_height - 24.0 + cut_north * 1.19) * 0.7);
			seen = (cut_north > 40.0 || cvar_qdc_cut_ahead <= 0.0) ? 1.0 : mix(0.36, 1.0, smoothstep(32.0, 66.0, length(off)));
			// A wall hides more than a pillar does: open it further, but not what is behind the hero
			if (cut_floor > 1.5 && cvar_qdc_cut_ahead > 0.0)
				seen = mix(mix(0.2, 1.0, smoothstep(52.0, 118.0, length(off))), 1.0, smoothstep(-4.0, 20.0, cut_north));
		}
		if (seen < 1.0 && where.z > 0.5 && (cut_floor < 0.5 || cut_floor > 1.5))
		{
			float k = stays(where.xy);
			if (k > 2.5)
				seen = 1.0;
			else if (k > 1.5)
				seen = mix(mix(0.2, 1.0, smoothstep(52.0, 118.0, length(vec2(cut_east, (cut_height - 24.0 + cut_north * 1.19) * 0.7)))), 1.0, smoothstep(-4.0, 20.0, cut_north));
			// Beside it is not behind it: the hero has to be in line with this tile
			if (k > 1.5 && k < 2.5)
			{
				float hero = mod(where.x - cvar_qdc_keep_at.x, 64.0) - cut_east;
				seen = mix(seen, 1.0, smoothstep(2.0, 14.0, max(-hero, hero - 64.0)));
			}
		}
		if (seen < 1.0)
		{
			vec2 px = floor(gl_FragCoord.xy);
			float grain = fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715))));
			if (seen <= grain)
				discard;
			shade = 0.35 + 0.65 * seen;
		}
	}

	vec2 at = tc;
	if (cvar_qdc_madness > 0.0)
	{
		float m = cvar_qdc_madness * (cut_floor > 0.5 ? 0.35 : 1.0);
		at += m * 0.055 * vec2(sin(tc.y * 5.1 + e_time * 0.9) + 0.5 * sin(tc.y * 11.7 - e_time * 1.7),
			sin(tc.x * 4.3 + e_time * 0.7) + 0.4 * sin((tc.x + tc.y) * 7.9 + e_time * 1.3));
	}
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
	if (cvar_qdc_madness > 0.0)          // and the light breathes
		light *= 1.0 + cvar_qdc_madness * 0.22 * sin(e_time * 1.1 + tc.x * 0.8 + tc.y * 0.6);
	if (cvar_qdc_relief > 0.0)
		light *= clamp(1.0 + cvar_qdc_relief * 2.4 * dot(relief(at, col.rgb), lit_from), 0.55, 1.7);
	#ifdef FAKESHADOWS
		light *= shadowed();
	#endif
	col.rgb *= light * shade;
	#ifdef FULLBRIGHT
		vec4 glow = texture2D(s_fullbright, at);
		col.rgb += glow.rgb * glow.a * shade;
	#endif
	col.rgb *= room;
	gl_FragColor = fog4(col * e_colourident);
}
#endif
