!!ver 100 450
!!samps diffuse

// Whatever hurts to stand in (scripts/qdc_water.shader): lava, slime, brine, blood. The rule is
// the same everywhere: if it glows or bubbles, it hurts. Water that is safe is calm and clear
// (qdc_water.glsl), and never uses this.
//   KIND   1 lava, 2 slime, 3 blood, 4 brine, 5 oil, 6 the void, 7 what the ice has melted into
//   EDGE   the light along the edge of it, which the client lays there (src/csqc/harm.qc)

#include "sys/defs.h"
#include "sys/fog.h"

varying vec3 at;
varying vec2 tc;
varying vec4 vc;

#ifdef VERTEX_SHADER
void main()
{
	at = (m_model * vec4(v_position.xyz, 1.0)).xyz;
	tc = v_texcoord;
#ifdef EDGE
	vc = v_colour;
#endif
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

#ifdef EDGE
// tc.y: 1 where it meets the bank, 0 where the light has run out
void main()
{
	float lick = noise(vec2((at.x + at.y) * 0.045 + e_time * 0.35, (at.x - at.y) * 0.045 - e_time * 0.9));
	float k = clamp(tc.y - (1.0 - tc.y) * lick * 0.7, 0.0, 1.0);
	k = k * k * (0.72 + 0.55 * lick) + 0.75 * smoothstep(0.84, 0.97, tc.y);
	gl_FragColor = vec4(fog3additive(vc.rgb * k * vc.a), 1.0);
}
#else

// dark = what it is, glow = the light in it, hot = where that is brightest
#if KIND == 1
const vec3 dark = vec3(0.30, 0.055, 0.01), glow = vec3(1.0, 0.33, 0.05), hot = vec3(1.0, 0.86, 0.40);
#elif KIND == 2
const vec3 dark = vec3(0.02, 0.10, 0.035), glow = vec3(0.24, 0.80, 0.16), hot = vec3(0.82, 1.0, 0.42);
#elif KIND == 3
const vec3 dark = vec3(0.14, 0.0, 0.005), glow = vec3(0.80, 0.045, 0.03), hot = vec3(1.0, 0.46, 0.28);
#elif KIND == 4
const vec3 dark = vec3(0.20, 0.05, 0.07), glow = vec3(0.92, 0.30, 0.36), hot = vec3(1.0, 0.82, 0.76);
#elif KIND == 5
const vec3 dark = vec3(0.07, 0.035, 0.01), glow = vec3(0.88, 0.48, 0.08), hot = vec3(1.0, 0.86, 0.42);
#elif KIND == 6
const vec3 dark = vec3(0.025, 0.01, 0.06), glow = vec3(0.50, 0.20, 0.95), hot = vec3(0.92, 0.74, 1.0);
#else
const vec3 dark = vec3(0.05, 0.05, 0.17), glow = vec3(0.42, 0.42, 1.0), hot = vec3(0.86, 0.90, 1.0);
#endif

// Bubbles, one at a time in every square: it swells, shines, and bursts into a ring.
// x is the skin of it, y the light on it
vec2 bubbles(vec2 p, float size, float rate)
{
	vec2 q = p / size, c = floor(q), f = fract(q);
	float t = e_time * rate + hash(c + 3.7) * 17.0, turn = floor(t), life = fract(t);
	float r1 = hash(c + turn * 1.37), r2 = hash(c.yx + turn * 2.11 + 5.0), r3 = hash(c + turn * 0.73 + 9.0);
	if (r3 < 0.35)
		return vec2(0.0);
	float full = mix(0.10, 0.25, r2), grown = min(life / 0.72, 1.0);
	vec2 d = f - mix(vec2(0.30), vec2(0.70), vec2(r1, r2));
	float off = length(d), r = full * sqrt(grown);
	if (life < 0.72)
	{
		float in_it = 1.0 - smoothstep(r - 0.025, r + 0.01, off);
		float rim = smoothstep(r * 0.45, r, off) * in_it;
		float spark = 1.0 - smoothstep(0.0, r * 0.42, length(d - vec2(-0.32, 0.36) * r));
		return vec2(rim * 0.9 + in_it * 0.18, spark * in_it);
	}
	float gone = (life - 0.72) / 0.28;
	r = full * (1.0 + gone * 0.9);
	return vec2((1.0 - smoothstep(0.0, 0.05, abs(off - r))) * (1.0 - gone), 0.0);
}

void main()
{
	float t = e_time;
	vec2 p = at.xy;
	vec2 bend = vec2(noise(p * 0.012 + t * 0.11), noise(p.yx * 0.012 - t * 0.09)) * 2.0 - 1.0;
	vec3 tex = texture2D(s_diffuse, tc + bend * 0.16 + t * 0.012).rgb;
	// Bright threads that open and close
	float a = noise(p * 0.020 + bend * 1.6 + t * 0.06), b = noise(p * 0.047 - bend * 1.9 - t * 0.09);
	float vein = 1.0 - smoothstep(0.0, 0.17, abs(a * 0.62 + b * 0.38 - 0.5));
	float slow = 0.80 + 0.20 * sin(t * 1.5 + p.x * 0.006 + p.y * 0.004);
	vec3 c = dark + tex * (dark * 1.2 + glow * 0.20) + glow * (a * 0.13 + 0.05) * slow;
	c += (glow * 0.34 + hot * 0.07 * vein) * vein * slow;
	vec2 u = bubbles(p, 58.0, 0.42);
	vec2 w = bubbles(mat2(0.8, 0.6, -0.6, 0.8) * p + 31.0, 33.0, 0.63);
	c = mix(c, glow * 0.80 + hot * 0.12, clamp(u.x + w.x * 0.8, 0.0, 0.85));
	c += hot * (u.y + w.y * 0.8) * 0.85;
	gl_FragColor = vec4(fog3(min(c, 1.0)), 1.0);
}
#endif
#endif
