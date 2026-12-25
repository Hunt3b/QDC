!!ver 100 450
!!permu FRAMEBLEND
!!permu FULLBRIGHT
!!permu FOG
!!cvarf qdc_cut_ahead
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
	if (stays((m_model * vec4(0.0, 0.0, 0.0, 1.0)).xy) > 1.5)
		cut_north = 9999.0;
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
