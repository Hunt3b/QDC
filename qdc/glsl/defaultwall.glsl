!!ver 100 450
!!permu FULLBRIGHT
!!permu FOG
!!permu LIGHTSTYLED
!!cvarf qdc_cut_depth
!!cvarf qdc_cut_drop
!!cvarf qdc_cut_sin
!!cvarf qdc_cut_cos
!!samps diffuse
!!samps =FULLBRIGHT fullbright
!!samps lightmap
!!samps =LIGHTSTYLED lightmap1 lightmap2 lightmap3

// QDC's wall shader. It replaces the engine's for every brush surface and
// does two jobs: ordinary lightmapped walls, and the cut-away.
//
// The cut-away: walls between the camera and the hero are sliced off just
// above the floor, so you can always see the room. Floors, crates and
// anything else low is never cut, all the way to the bottom of the screen.
// camera.qc works the numbers out:
//   qdc_cut_depth  nothing nearer the camera than this is a full-height wall
//   qdc_cut_drop   how far the hero's floor is below the camera
//   qdc_cut_sin, qdc_cut_cos   the camera's downward angle

#include "sys/defs.h"
#include "sys/fog.h"

uniform float cvar_qdc_cut_depth;
uniform float cvar_qdc_cut_drop;
uniform float cvar_qdc_cut_sin;
uniform float cvar_qdc_cut_cos;

varying vec2 tc;
varying vec2 lm0;
#ifdef LIGHTSTYLED
varying vec2 lm1, lm2, lm3;
#endif
varying float cut_depth;     // distance in front of the camera
varying float cut_height;    // height above the hero's floor
varying float cut_limit;     // anything lower than this always stays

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
	cut_depth = rel.y * cvar_qdc_cut_cos - rel.z * cvar_qdc_cut_sin;
	cut_height = rel.z + cvar_qdc_cut_drop;
	// Brush models (crates, switches) have an origin of their own; the world
	// doesn't. The rooms of a random level are brush models too, but
	// tools/rooms.py puts their origins far below the floor.
	cut_limit = (dot(m_model[3].xyz, m_model[3].xyz) > 1.0 && m_model[3].z > -400.0) ? 72.0 : 12.0;
	gl_Position = ftetransform();
}
#endif

#ifdef FRAGMENT_SHADER
void main()
{
	if (cut_depth < cvar_qdc_cut_depth && cut_height > cut_limit)
		discard;

	vec4 col = texture2D(s_diffuse, tc);
	vec3 light;
	#ifdef LIGHTSTYLED
		light = texture2D(s_lightmap0, lm0).rgb * e_lmscale[0].rgb;
		light += texture2D(s_lightmap1, lm1).rgb * e_lmscale[1].rgb;
		light += texture2D(s_lightmap2, lm2).rgb * e_lmscale[2].rgb;
		light += texture2D(s_lightmap3, lm3).rgb * e_lmscale[3].rgb;
	#else
		light = texture2D(s_lightmap, lm0).rgb * e_lmscale.rgb;
	#endif
	col.rgb *= light;
	#ifdef FULLBRIGHT
		vec4 glow = texture2D(s_fullbright, tc);
		col.rgb += glow.rgb * glow.a;
	#endif
	gl_FragColor = fog4(col * e_colourident);
}
#endif
