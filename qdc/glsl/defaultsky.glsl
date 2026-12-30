!!ver 100 450
!!permu FOG
!!cvarf qdc_areas
!!samps 2

// The engine's own shader for Quake's drifting skies, written again so that in levels with
// rooms above rooms (shared/areas.qc) the sky isn't drawn from above: seen from there it is
// a blue lid on the room. In first person it is, for then there are no areas.
#include "sys/defs.h"
#include "sys/fog.h"
varying vec3 pos;
#ifdef VERTEX_SHADER
void main()
{
	pos = v_position.xyz;
	gl_Position = ftetransform();
}
#endif
#ifdef FRAGMENT_SHADER
uniform float cvar_qdc_areas;
void main()
{
	if (cvar_qdc_areas > 0.5)
		discard;
	vec3 dir = e_eyepos - pos;
	dir.z *= 3.0;                    // a flat dome
	dir.xy /= 0.5 * length(dir);
	vec3 far = texture2D(s_t0, dir.xy + e_time * 0.03125).rgb;
	vec4 near = texture2D(s_t1, dir.xy + e_time * 0.0625);
	gl_FragColor = vec4(fog3(mix(far, near.rgb, near.a)), 1.0);
}
#endif
