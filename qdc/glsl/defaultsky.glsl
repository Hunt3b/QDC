!!ver 100 450
!!permu FOG
!!cvarf qdc_areas
!!cvarf qdc_moon
!!cvarv qdc_moonway
!!cvarv qdc_skytint
!!samps 2

// The engine's own shader for Quake's drifting skies, written again so that in levels with
// rooms above rooms (shared/areas.qc) the sky isn't drawn from above: seen from there it is
// a blue lid on the room. In first person it is, for then there are no areas.
// QDC's own country has a slower sky and a moon in it: qdc_moonway is the way to it,
// "0 0 0" = Quake's sky, as Quake has it; qdc_moon is how bright it is, 0 to 1 (src/csqc/water.qc).
#include "sys/defs.h"
#include "sys/fog.h"
#define MOON_SIZE 0.027           // (of its half, in radians)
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
uniform float cvar_qdc_moon;
uniform vec3 cvar_qdc_moonway;
uniform vec3 cvar_qdc_skytint;       // the time of day (src/csqc/clock.qc)
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p)
{
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void main()
{
	if (cvar_qdc_areas > 0.5)
		discard;
	float ours = length(cvar_qdc_moonway), bright = (ours > 0.0) ? cvar_qdc_moon : 0.0;
	float t = e_time * ((ours > 0.0) ? 0.006 : 0.03125);
	vec3 look = normalize(pos - e_eyepos);
	vec3 dir = e_eyepos - pos;
	dir.z *= 3.0;                    // a flat dome
	dir.xy /= 0.5 * length(dir);
	vec3 far = texture2D(s_t0, dir.xy + t).rgb;
	vec4 near = texture2D(s_t1, dir.xy + t * 2.0);
	vec3 c = mix(far, near.rgb, near.a) * cvar_qdc_skytint;
	vec3 shown = fog3(c);
	if (bright > 0.0)
	{
		vec3 to = cvar_qdc_moonway / ours;
		vec3 side = normalize(cross(to, vec3(0.0, 0.0, 1.0))), up = cross(side, to);
		vec2 at = vec2(dot(look, side), dot(look, up)) / MOON_SIZE;     // 1 = its edge
		float d = (dot(look, to) > 0.0) ? length(at) : 99.0;
		// Seas on it, a softer edge, and what it lights up in the cloud before it
		float seas = noise(at * 2.1 + 3.7) * 0.6 + noise(at * 5.0 + 11.0) * 0.4;
		float disc = 1.0 - smoothstep(0.93, 1.03, d);
		float veil = 1.0 - 0.22 * near.a * clamp(dot(near.rgb, vec3(1.2)), 0.0, 1.0);
		vec3 moon = vec3(0.88, 0.98, 1.12) * (1.0 - 0.17 * smoothstep(0.42, 0.62, seas)) * (1.0 - 0.12 * d * d);
		shown = mix(shown, moon * veil, disc * min(bright, 1.0));
		float halo = exp(-max(d - 1.0, 0.0) * 1.3) * 0.34 + exp(-max(d - 1.0, 0.0) * 0.40) * 0.20;
		shown += (0.12 + c) * vec3(0.62, 0.78, 1.0) * halo * (1.0 - disc) * bright;
	}
	gl_FragColor = vec4(shown, 1.0);
}
#endif
