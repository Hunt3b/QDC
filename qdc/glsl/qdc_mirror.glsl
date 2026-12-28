!!ver 100 450
!!samps reflect=0
!!cvarv qdc_ring0
!!cvarv qdc_ring1
!!cvarv qdc_ring2

// The black water of the title screen (scripts/qdc_title.shader). What stands round it
// is mirrored, pulled about by a slow swell, and rings spread from wherever something
// has just broken the surface (qdc_ring0 to 2: where, and how long ago).

#include "sys/defs.h"

varying vec4 tf;
varying vec3 at;

#ifdef VERTEX_SHADER
void main()
{
	at = v_position.xyz;
	tf = ftetransform();
	gl_Position = tf;
}
#endif

#ifdef FRAGMENT_SHADER
uniform vec3 cvar_qdc_ring0;
uniform vec3 cvar_qdc_ring1;
uniform vec3 cvar_qdc_ring2;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p)
{
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float swell(vec2 p)
{
	float t = e_time;
	return noise(p * vec2(0.012, 0.034) + vec2(t * 0.11, t * 0.17)) * 1.5 + noise(p * vec2(0.03, 0.09) - vec2(t * 0.16, t * 0.21)) * 0.8
		+ noise(p * vec2(0.08, 0.2) + vec2(t * 0.3, -t * 0.34)) * 0.35;
}

float ring(vec3 r)
{
	if (r.z <= 0.0 || r.z > 7.0)
		return 0.0;
	float d = distance(at.xy, r.xy), far = r.z * 26.0, off = d - far;
	return sin(off * 0.42) * exp(-off * off * 0.004) * exp(-r.z * 0.7) * 1.6;
}

void main()
{
	vec2 stc = (1.0 + tf.xy / tf.w) * 0.5;
	vec3 eye = e_eyepos - at;
	float far = length(eye);
	float h = swell(at.xy), rings = ring(cvar_qdc_ring0) + ring(cvar_qdc_ring1) + ring(cvar_qdc_ring2);
	vec2 slope = vec2(swell(at.xy + vec2(5.0, 0.0)) - h, swell(at.xy + vec2(0.0, 5.0)) - h);
	slope += vec2(dFdx(rings), dFdy(rings)) * 3.0;
	float calm = 1.0 / (1.0 + far * 0.0022);
	vec2 pull = vec2(slope.x * 0.030, slope.y * 0.060) * calm;
	vec3 c = texture2D(s_reflect, clamp(stc + pull, 0.002, 0.998)).rgb;
	// a little blurred, up and down, the way still water does it
	c += texture2D(s_reflect, clamp(stc + pull * 1.7 + vec2(0.0, 0.006 * calm), 0.002, 0.998)).rgb;
	c += texture2D(s_reflect, clamp(stc + pull * 0.5 - vec2(0.0, 0.006 * calm), 0.002, 0.998)).rgb;
	c *= 0.3333;
	float look = pow(1.0 - clamp(eye.z / far, 0.0, 1.0), 3.0);
	vec3 deep = vec3(0.010, 0.026, 0.032) + vec3(0.03, 0.05, 0.055) * clamp(h - 1.45, 0.0, 1.0);
	c = c * (0.34 + 0.58 * look) + deep;
	c += vec3(0.16, 0.24, 0.29) * rings * calm;                    // the side of a ring that faces the moon, and the side that doesn't
	gl_FragColor = vec4(mix(max(c, 0.0), vec3(0.085, 0.135, 0.16), clamp((far - 700.0) / 2600.0, 0.0, 0.55)), 1.0);
}
#endif
