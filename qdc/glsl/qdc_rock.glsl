!!ver 100 450
!!permu FOG
!!cvarf qdc_cut_ahead
!!cvarf qdc_cut_drop
!!cvarf qdc_cut_open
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
varying float cut_east;      // how far to the side of the hero
varying float cut_pillar;    // 1 for the top of a pillar

#ifdef VERTEX_SHADER
void main()
{
	tc = v_texcoord;
	tint = v_colour.rgb;
	vec3 rel = v_position.xyz - e_eyepos;
	cut_north = rel.y - cvar_qdc_cut_ahead;
	cut_height = rel.z + cvar_qdc_cut_drop;
	cut_east = rel.x;
	cut_pillar = (v_colour.a < 0.75) ? 1.0 : 0.0;
	gl_Position = ftetransform();
}
#endif

#ifdef FRAGMENT_SHADER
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
	float shade = 1.0;
	if (cut_height > 30.0)     // the lower layer, just above the foot of the walls, stays
	{
		float seen;
		if (cut_pillar > 0.5)      // as defaultwall.glsl does it for what is below
			seen = (cut_north > 40.0) ? 1.0 : mix(0.36, 1.0, smoothstep(32.0, 66.0, length(vec2(cut_east, (cut_height - 24.0 + cut_north * 1.19) * 0.7))));
		else
			seen = window(cut_east, cut_north, cut_height);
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
