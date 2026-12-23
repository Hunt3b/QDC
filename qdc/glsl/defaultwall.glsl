!!ver 100 450
!!permu FULLBRIGHT
!!permu FOG
!!permu LIGHTSTYLED
!!cvarf qdc_cut_ahead
!!cvarf qdc_cut_drop
!!cvarf qdc_madness
!!samps diffuse
!!samps =FULLBRIGHT fullbright
!!samps lightmap
!!samps =LIGHTSTYLED lightmap1 lightmap2 lightmap3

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

#include "sys/defs.h"
#include "sys/fog.h"

uniform float cvar_qdc_cut_ahead;
uniform float cvar_qdc_cut_drop;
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
varying float cut_floor;     // 1 for floors and platforms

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
	cut_floor = (v_normal.z > 0.7 || m_model[3].z < -2100.0) ? 1.0 : 0.0;
	gl_Position = ftetransform();
}
#endif

#ifdef FRAGMENT_SHADER
void main()
{
	float shade = 1.0;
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
			seen = (cut_north > 40.0 || cvar_qdc_cut_ahead <= 0.0) ? 1.0 : mix(0.3, 1.0, smoothstep(42.0, 88.0, length(off)));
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
	col.rgb *= light * shade;
	#ifdef FULLBRIGHT
		vec4 glow = texture2D(s_fullbright, at);
		col.rgb += glow.rgb * glow.a * shade;
	#endif
	gl_FragColor = fog4(col * e_colourident);
}
#endif
