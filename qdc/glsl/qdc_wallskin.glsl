!!ver 100 450
!!permu FRAMEBLEND
!!permu FULLBRIGHT
!!permu FOG
!!cvarf qdc_cut_ahead
!!samps diffuse
!!samps =FULLBRIGHT fullbright

// For things that hang on walls (torch flames, faces, sheets of blood). They
// fade out together with the wall behind them: see defaultwall.glsl.
// scripts/qdc_wall.shader says which models use this.

#include "sys/defs.h"
#include "sys/fog.h"

uniform float cvar_qdc_cut_ahead;

varying vec2 tc;
varying vec3 light;
varying float cut_north;     // how far north of the hero

#ifdef VERTEX_SHADER
#include "sys/skeletal.h"
void main()
{
	vec3 n, s, t, w;
	gl_Position = skeletaltransform_wnst(w, n, s, t);
	float d = dot(normalize(n), e_light_dir);
	light = e_light_ambient + ((d < 0.0) ? d * 0.3 : d) * e_light_mul;
	tc = v_texcoord;
	// The whole thing fades as one, by where it is fixed. On a wall inside a room it
	// doesn't: e_glowmod is 0.5 there (On_Wall in ssqc/generate.qc).
	float ahead = (m_model * vec4(0.0, 0.0, 0.0, 1.0)).y - (m_model * vec4(e_eyepos, 1.0)).y;
	cut_north = (cvar_qdc_cut_ahead > 0.0 && e_glowmod.x > 0.75) ? ahead - cvar_qdc_cut_ahead : 9999.0;
}
#endif

#ifdef FRAGMENT_SHADER
void main()
{
	float seen = smoothstep(-48.0, 26.0, cut_north), shade = 1.0;
	if (seen < 1.0)
	{
		vec2 px = floor(gl_FragCoord.xy);
		if (seen <= fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715)))))
			discard;
		shade = 0.35 + 0.65 * seen;
	}
	vec4 col = texture2D(s_diffuse, tc);
	if (col.a < 0.5)
		discard;
	col.rgb *= light;
	#ifdef FULLBRIGHT
		vec4 glow = texture2D(s_fullbright, tc);
		col.rgb += glow.rgb * glow.a;
	#endif
	gl_FragColor = fog4(vec4(col.rgb * shade, 1.0) * e_colourident);
}
#endif
