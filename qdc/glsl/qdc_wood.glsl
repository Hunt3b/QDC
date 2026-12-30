!!ver 100 450
!!permu FRAMEBLEND
!!permu FULLBRIGHT
!!permu FOG
!!cvarf qdc_cut_ahead
!!cvarf qdc_cut_drop
!!cvarv qdc_cut_turn
!!samps diffuse
!!samps =FULLBRIGHT fullbright

// Trees. Seen from above they would cover the paths and everybody on them, so
// whatever part of one stands between the camera and the ground around the hero
// fades to almost nothing. Further off they close up again.
// scripts/qdc_wood.shader says which models use this.

#include "sys/defs.h"
#include "sys/fog.h"

uniform float cvar_qdc_cut_ahead;
uniform float cvar_qdc_cut_drop;
uniform vec3 cvar_qdc_cut_turn;      // the camera has swung round (csqc/views.qc): cos and sin of how far, and how flat it looks

varying vec2 tc;
varying vec3 light;
varying vec4 rel;            // from the eye; w = height over the hero's floor

#ifdef VERTEX_SHADER
#include "sys/skeletal.h"
void main()
{
	vec3 n, s, t, w;
	gl_Position = skeletaltransform_wnst(w, n, s, t);
	n = normalize(n);
	float d = dot(n, e_light_dir);
	light = e_light_ambient + ((d < 0.0) ? d * 0.3 : d) * e_light_mul;
	tc = v_texcoord;
	vec3 at = (m_model * vec4(w, 1.0)).xyz, eye = (m_model * vec4(e_eyepos, 1.0)).xyz;
	rel.xyz = at - eye;
	rel.xy = vec2(cvar_qdc_cut_turn.x * rel.x + cvar_qdc_cut_turn.y * rel.y, cvar_qdc_cut_turn.x * rel.y - cvar_qdc_cut_turn.y * rel.x);
	rel.w = rel.z + cvar_qdc_cut_drop;
	light *= 0.75 + 0.75 * smoothstep(0.0, 190.0, w.z);     // dark underneath
}
#endif

#ifdef FRAGMENT_SHADER
void main()
{
	vec4 col = texture2D(s_diffuse, tc);
	if (col.a < 0.5)
		discard;
	float clear = 1.0;
	if (cvar_qdc_cut_ahead > 0.0)
	{
		// Where this bit of tree would fall on the floor, seen from here
		vec2 g = rel.xy * (cvar_qdc_cut_drop / max(1.0, -rel.z)) - vec2(0.0, cvar_qdc_cut_ahead);
		g.x *= 0.72;                      // the screen is wide
		clear = max(smoothstep(200.0, 400.0, length(g)), 1.0 - smoothstep(34.0, 84.0, rel.w));
		clear = max(clear, 0.07);
	}
	col.rgb *= light;
	#ifdef FULLBRIGHT
		vec4 glow = texture2D(s_fullbright, tc);
		col.rgb += glow.rgb * glow.a;
	#endif
	gl_FragColor = fog4blend(vec4(col.rgb, clear) * e_colourident);
}
#endif
