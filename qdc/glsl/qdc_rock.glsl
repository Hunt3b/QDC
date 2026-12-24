!!ver 100 450
!!permu FOG
!!cvarf qdc_cut_ahead
!!cvarf qdc_cut_drop
!!samps tex=0

// The rock between the rooms, seen from above (src/csqc/ceiling.qc). What lies
// along the tops of the walls fades out with them: see defaultwall.glsl. The
// vertex colour is the tint.

#include "sys/defs.h"
#include "sys/fog.h"

uniform float cvar_qdc_cut_ahead;
uniform float cvar_qdc_cut_drop;

varying vec2 tc;
varying vec3 tint;
varying float cut_north;     // how far north of the hero
varying float cut_height;    // height above the hero's floor

#ifdef VERTEX_SHADER
void main()
{
	tc = v_texcoord;
	tint = v_colour.rgb;
	vec3 rel = v_position.xyz - e_eyepos;
	cut_north = rel.y - cvar_qdc_cut_ahead;
	cut_height = rel.z + cvar_qdc_cut_drop;
	gl_Position = ftetransform();
}
#endif

#ifdef FRAGMENT_SHADER
void main()
{
	float shade = 1.0;
	if (cut_height > 30.0)     // the lower layer, just above the foot of the walls, stays
	{
		float seen = smoothstep(-48.0, 26.0, cut_north);
		if (seen < 1.0)
		{
			vec2 px = floor(gl_FragCoord.xy);
			if (seen <= fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715)))))
				discard;
			shade = 0.35 + 0.65 * seen;
		}
	}
	gl_FragColor = fog4(vec4(texture2D(s_tex, tc).rgb * tint * shade, 1.0));
}
#endif
