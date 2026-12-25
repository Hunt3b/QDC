!!ver 100 450
!!permu FRAMEBLEND
!!permu FULLBRIGHT
!!permu FOG
!!cvarf qdc_cut_ahead
!!cvarf qdc_cut_drop
!!cvarf qdc_cut_open
!!samps diffuse
!!samps =FULLBRIGHT fullbright

// For things that hang on walls (torch flames, faces, sheets of blood). They
// fade out together with the wall behind them: see defaultwall.glsl.
// scripts/qdc_wall.shader says which models use this.

#include "sys/defs.h"
#include "sys/fog.h"

uniform float cvar_qdc_cut_ahead;
uniform float cvar_qdc_cut_drop;

varying vec2 tc;
varying vec3 light;
varying float cut_seen;      // how much of it to draw

#ifdef VERTEX_SHADER
#include "sys/skeletal.h"
// Walls are solid. Only when one of them hides the hero (Cut_Update in csqc/ceiling.qc
// says so, 0 to 1) does a window open in it, round where they are; it is measured by
// the floor that this bit of wall hides. Every wall and all that hangs on it goes by this.
uniform float cvar_qdc_cut_open;
float window(float east, float north, float high)
{
	if (cvar_qdc_cut_open <= 0.0)
		return 1.0;
	float off = length(vec2(east * 0.55, north + high * 0.84 - 24.0));
	float seen = mix(1.0, smoothstep(84.0, 132.0, off), cvar_qdc_cut_open);
	return mix(seen, 1.0, smoothstep(-4.0, 20.0, north));
}
void main()
{
	vec3 n, s, t, w;
	gl_Position = skeletaltransform_wnst(w, n, s, t);
	float d = dot(normalize(n), e_light_dir);
	light = e_light_ambient + ((d < 0.0) ? d * 0.3 : d) * e_light_mul;
	tc = v_texcoord;
	// The whole thing fades as one, by where it is fixed.
	vec3 rel = (m_model * vec4(0.0, 0.0, 0.0, 1.0)).xyz - (m_model * vec4(e_eyepos, 1.0)).xyz;
	cut_seen = (cvar_qdc_cut_ahead > 0.0) ? window(rel.x, rel.y - cvar_qdc_cut_ahead, rel.z + cvar_qdc_cut_drop) : 1.0;
}
#endif

#ifdef FRAGMENT_SHADER
void main()
{
	float seen = cut_seen, shade = 1.0;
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
