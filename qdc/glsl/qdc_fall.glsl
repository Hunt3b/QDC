!!ver 100 450
!!samps lightmap

// A waterfall (scripts/qdc_water.shader): an upright sheet. Strands that stretch as they
// drop, gaps between them, and white at the lip and where it lands. The texture runs once
// from the top of the fall (0) to the bottom (1), whatever its height.

#include "sys/defs.h"
#include "sys/fog.h"

#ifdef LAVA
#define FALL_SPEED 90.0
#else
#define FALL_SPEED 260.0
#endif
varying vec3 at;
varying vec2 tc, lm0;

#ifdef VERTEX_SHADER
void main()
{
	at = (m_model * vec4(v_position.xyz, 1.0)).xyz;
	tc = v_texcoord;
	lm0 = v_lmcoord;
	gl_Position = ftetransform();
}
#endif

#ifdef FRAGMENT_SHADER
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p)
{
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void main()
{
	float down = clamp(tc.y, 0.0, 1.0), t = e_time;
	// along the sheet, whichever way it faces, and down it: faster and faster
	float x = at.x + at.y + 6.0 * sin(at.z * 0.012);
	float y = at.z + t * FALL_SPEED;
	float broad = noise(vec2(x * 0.035, y * 0.0045));
	float strand = noise(vec2(x * 0.17, y * 0.011 + 5.0));
	float fine = noise(vec2(x * 0.46, y * 0.028 + 11.0));
	float body = broad * 0.40 + strand * 0.38 + fine * 0.22;
	float land = smoothstep(0.66, 0.97, down), lip = 1.0 - smoothstep(0.0, 0.10, down);
	// what it breaks up into, at the bottom
	float boil = noise(vec2(x * 0.09 + t * 0.7, at.z * 0.09 + t * 3.1)) * 0.6 + noise(vec2(x * 0.23 - t, at.z * 0.2 + t * 5.3)) * 0.4;
	float white = smoothstep(0.50, 0.78, body) * 0.75 + land * smoothstep(0.2, 0.6, boil) + lip * 0.25;
	float thick = clamp(0.40 + smoothstep(0.28, 0.55, body) * 0.45 + land * 0.4 * boil + lip * 0.3, 0.0, 0.96);
	vec3 c = mix(vec3(0.10, 0.23, 0.26), vec3(0.74, 0.86, 0.90), clamp(white, 0.0, 1.0));
	vec3 light = texture2D(s_lightmap, lm0).rgb * e_lmscale.rgb;
	c *= clamp(light * 1.3 + 0.24, 0.0, 1.15);
	// What hurts shines by itself (glsl/qdc_harm.glsl)
#ifdef BLOOD
	c = mix(vec3(0.20, 0.0, 0.005), vec3(1.0, 0.16, 0.09), clamp(white * 1.2, 0.0, 1.0));
	thick = min(thick + 0.25, 0.98);
#endif
#ifdef SLIME
	c = mix(vec3(0.03, 0.20, 0.05), vec3(0.62, 1.0, 0.30), clamp(white * 1.1, 0.0, 1.0));
	thick = min(thick + 0.25, 0.98);
#endif
#ifdef BRINE
	c = mix(vec3(0.34, 0.07, 0.10), vec3(1.0, 0.62, 0.60), clamp(white * 1.1, 0.0, 1.0));
	thick = min(thick + 0.2, 0.98);
#endif
#ifdef MELT
	c = mix(vec3(0.10, 0.09, 0.36), vec3(0.74, 0.76, 1.0), clamp(white * 1.1, 0.0, 1.0));
	thick = min(thick + 0.2, 0.98);
#endif
#ifdef VOID
	c = mix(vec3(0.05, 0.01, 0.12), vec3(0.72, 0.42, 1.0), clamp(white, 0.0, 1.0)) * 1.1;
#endif
#ifdef LAVA
	// slower to look at than it is, bright in the threads and crusted over between them
	float hot = smoothstep(0.30, 0.72, body) + land * 0.35 * boil + lip * 0.3;
	c = mix(vec3(0.16, 0.02, 0.0), vec3(1.0, 0.30, 0.04), smoothstep(0.0, 0.6, hot));
	c = mix(c, vec3(1.0, 0.82, 0.34), smoothstep(0.6, 1.25, hot));
	thick = 1.0;
#endif
	gl_FragColor = vec4(max(fog3(c * thick) - (1.0 - thick) * fog3(vec3(0.0)), 0.0), thick);
}
#endif
