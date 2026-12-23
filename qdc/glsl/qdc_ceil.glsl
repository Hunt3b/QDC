!!ver 100 450
!!permu FOG
!!samps tex=0

// Ceilings in first person: lit by nothing but what comes up from below, so
// they sink into the dark a little way off. The vertex colour is the tint.

#include "sys/defs.h"
#include "sys/fog.h"

varying vec2 tc;
varying vec3 tint;
varying vec3 rel;

#ifdef VERTEX_SHADER
void main()
{
	tc = v_texcoord;
	tint = v_colour.rgb;
	rel = v_position.xyz - e_eyepos;
	gl_Position = ftetransform();
}
#endif

#ifdef FRAGMENT_SHADER
void main()
{
	vec3 col = texture2D(s_tex, tc).rgb * tint * exp(length(rel) * -0.0024);
	gl_FragColor = fog4(vec4(col, 1.0));
}
#endif
