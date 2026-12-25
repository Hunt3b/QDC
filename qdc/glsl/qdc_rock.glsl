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
varying float cut_east;      // how far to the side of the hero
varying float cut_pillar;    // 1 for the top of a pillar, 2 for a wall inside a room, 2.4 for one with a doorway behind, 3 for what never fades

#ifdef VERTEX_SHADER
void main()
{
	tc = v_texcoord;
	tint = v_colour.rgb;
	vec3 rel = v_position.xyz - e_eyepos;
	cut_north = rel.y - cvar_qdc_cut_ahead;
	cut_height = rel.z + cvar_qdc_cut_drop;
	cut_east = rel.x;
	cut_pillar = (v_colour.a < 0.15) ? 3.0 : (v_colour.a < 0.22) ? 2.4 : (v_colour.a < 0.4) ? 2.0 : (v_colour.a < 0.75) ? 1.0 : 0.0;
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
		seen *= seen;
		if (cut_pillar > 0.5)      // as defaultwall.glsl does it for what is below
		{
			vec2 off = vec2(cut_east, (cut_height - 24.0 + cut_north * 1.19) * 0.7);
			seen = (cut_north > 40.0) ? 1.0 : mix(0.36, 1.0, smoothstep(32.0, 66.0, length(off)));
			if (cut_pillar > 1.5)
				seen = mix(mix(0.2, 1.0, smoothstep(52.0, 118.0, length(off))), 1.0, smoothstep(-4.0, 20.0, cut_north));
			if (cut_pillar > 2.2)       // only if the hero is in line with this tile
			{
				float hero = fract(tc.x) * 64.0 - cut_east;
				seen = mix(seen, 1.0, smoothstep(2.0, 14.0, max(-hero, hero - 64.0)));
			}
			if (cut_pillar > 2.7)
				seen = 1.0;
		}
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
