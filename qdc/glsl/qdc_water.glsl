!!ver 100 450
!!cvarv qdc_rip0
!!cvarv qdc_rip1
!!cvarv qdc_rip2
!!cvarv qdc_rip3
!!cvarf qdc_moon
!!cvarv qdc_moonway
!!samps reflect=0

// Water you walk past (scripts/qdc_water.shader): the lake at Marrowby, becks, pools and
// bogs. It grew out of the title screen's (qdc_mirror.glsl). There the camera lies just
// over the water; here it looks down on it, so there is more to see of the water itself:
// the bed through it, a swell, the moon on the ripples.
//   MIRROR      what stands round it is mirrored. The engine draws the whole scene a
//               second time for that, so only the open country has it, and only while
//               "Water" in the settings is on Full. Without it the sky is made up.
//   RUNX, RUNY  which way it runs, if it does
//   CLEAR       a mountain stream, not a bog
//   BELOW       under a roof: glints, but no moon in it
// Rings spread from whoever wades (qdc_rip0 to 3: where, and how long ago; src/csqc/water.qc).

#include "sys/defs.h"
#include "sys/fog.h"

varying vec4 tf;
varying vec3 at, eye;

#ifdef VERTEX_SHADER
void main()
{
	at = (m_model * vec4(v_position.xyz, 1.0)).xyz;
	eye = e_eyepos - v_position.xyz;
	tf = ftetransform();
	gl_Position = tf;
}
#endif

#ifdef FRAGMENT_SHADER
uniform vec3 cvar_qdc_rip0;
uniform vec3 cvar_qdc_rip1;
uniform vec3 cvar_qdc_rip2;
uniform vec3 cvar_qdc_rip3;
uniform float cvar_qdc_moon;          // how bright it is, 0 to 1
uniform vec3 cvar_qdc_moonway;        // the way to it (src/csqc/water.qc)

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p)
{
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

#ifdef RUNX
#define RUNS
const vec2 way = vec2(float(RUNX), float(RUNY));
#endif

// How high the surface stands here, in units or so
float swell(vec2 p)
{
	float t = e_time;
#ifdef RUNS
	// drawn out along the current, and carried by it. The middle of it goes fastest.
	vec2 q = vec2(dot(p, way), dot(p, vec2(-way.y, way.x)));
	q.y += 5.0 * sin(q.x * 0.021);
	return noise(q * vec2(0.020, 0.060) - vec2(t * 1.1, 0.0)) * 2.0 + noise(q * vec2(0.045, 0.14) - vec2(t * 2.9, t * 0.2)) * 1.1
		+ noise(q * vec2(0.11, 0.26) - vec2(t * 6.2, -t * 0.4)) * 0.45;
#else
	return noise(p * vec2(0.013, 0.021) + vec2(t * 0.13, t * 0.17)) * 2.4 + noise(p * vec2(0.034, 0.052) - vec2(t * 0.22, t * 0.25)) * 1.1
		+ noise(p * vec2(0.10, 0.13) + vec2(t * 0.42, -t * 0.47)) * 0.36;
#endif
}

// A ring that spreads: how it tilts the water, and how high it stands
vec3 ring(vec3 r)
{
	if (r.z <= 0.0 || r.z > 2.6)
		return vec3(0.0);
	vec2 to = at.xy - r.xy;
	float d = length(to) + 0.01, off = d - 8.0 - r.z * 46.0;
	float h = exp(-off * off * 0.010) * exp(-r.z * 1.3) * smoothstep(0.0, 0.12, r.z);
	return vec3(to / d * cos(off * 0.42) * h, sin(off * 0.42) * h);
}

void main()
{
	float far = length(eye);
	vec3 look = eye / far;
	float h = swell(at.xy);
	vec2 slope = vec2(swell(at.xy + vec2(3.0, 0.0)) - h, swell(at.xy + vec2(0.0, 3.0)) - h) / 3.0;
	vec3 rings = ring(cvar_qdc_rip0) + ring(cvar_qdc_rip1) + ring(cvar_qdc_rip2) + ring(cvar_qdc_rip3);
	slope += rings.xy * 0.30;
	vec3 n = normalize(vec3(-slope * 1.6, 1.0));

	// More of a mirror the flatter you look at it. From above real water shows next to
	// nothing, so this begins higher than it should.
	float shine = 0.30 + 0.62 * pow(1.0 - clamp(dot(look, n), 0.0, 1.0), 2.5);
#ifdef BELOW
	shine *= 0.42;                        // no sky here, and the bottom matters more
#endif
	vec3 back = reflect(-look, n);
#ifdef MIRROR
	vec2 stc = (1.0 + tf.xy / tf.w) * 0.5;
	vec2 pull = -slope * vec2(0.085, 0.13) / (1.0 + far * 0.0008);
	vec3 seen = texture2D(s_reflect, clamp(stc + pull, 0.002, 0.998)).rgb * 0.5;
	// a little drawn out, up and down, the way water does it
	seen += texture2D(s_reflect, clamp(stc + pull * 1.5 + vec2(0.0, 0.005), 0.002, 0.998)).rgb * 0.25;
	seen += texture2D(s_reflect, clamp(stc + pull * 0.6 - vec2(0.0, 0.005), 0.002, 0.998)).rgb * 0.25;
	seen *= 1.25;
#else
	vec3 seen = vec3(0.0);
#endif
	vec3 to = normalize(vec3(-0.12, 0.66, 0.74));
	float bright = 1.0;
#ifndef BELOW
	if (length(cvar_qdc_moonway) > 0.0)
	{
		to = normalize(cvar_qdc_moonway);
		bright = cvar_qdc_moon;
	}
#endif
	float off = length(back - to);        // how far from the moon in the mirror
#ifdef MIRROR
	// It is far brighter than a screen can say, so it keeps more of that than cloud does
	seen *= 1.0 + 1.15 * smoothstep(0.62, 0.92, dot(seen, vec3(0.30, 0.55, 0.15))) * (1.0 - smoothstep(0.10, 0.20, off)) * bright;
#endif
	// Night sky, thin cloud in it
	float cloud = noise(at.xy * 0.004 + back.xy * 3.0 + e_time * 0.01) * 0.6 + noise(at.xy * 0.011 + back.xy * 6.0) * 0.4;
	vec3 sky = mix(vec3(0.030, 0.050, 0.065), vec3(0.12, 0.17, 0.20), cloud * cloud);
#ifdef MIRROR
	seen += sky * 0.5;
#else
	seen += sky;
#endif

	// The moon, on every ripple that faces it: finer ones than the mirror goes by
	// (two layers at an angle to the map and to each other, or they show as a grid)
	vec2 q = mat2(0.80, 0.60, -0.60, 0.80) * at.xy * 0.13 + slope * 3.0 + e_time * vec2(0.8, 0.4);
	vec2 r = mat2(0.42, -0.91, 0.91, 0.42) * at.xy * 0.19 - slope * 2.0 + e_time * vec2(-0.5, 0.9);
	vec2 fine = vec2(noise(q + vec2(0.5, 0.0)) - noise(q - vec2(0.5, 0.0)), noise(q + vec2(0.0, 0.5)) - noise(q - vec2(0.0, 0.5)))
		+ vec2(noise(r + vec2(0.5, 0.0)) - noise(r - vec2(0.5, 0.0)), noise(r + vec2(0.0, 0.5)) - noise(r - vec2(0.0, 0.5)));
	vec3 m = normalize(vec3(-slope * 1.2 - fine * 0.24, 1.0));
	float glint = pow(max(dot(reflect(-look, m), to), 0.0), 150.0) * bright;
	// (broken up, so that they are sparks and not threads, and in patches, as a breeze leaves them)
	glint *= smoothstep(0.45, 0.85, noise(r * 1.9 + 7.0)) * smoothstep(0.35, 0.8, noise(at.xy * 0.012 + e_time * 0.07));

#ifdef CLEAR
	vec3 deep = vec3(0.028, 0.092, 0.098);
	float murk = 0.44;
#elif defined(BELOW)
	// Shallow, and safe to stand in: you see the bottom
	vec3 deep = vec3(0.050, 0.200, 0.250);
	float murk = 0.24;
#else
	vec3 deep = vec3(0.012, 0.036, 0.040);
	float murk = 0.66;
#endif
	// Shallower in some places than in others
	float bank = noise(at.xy * 0.009) * 0.65 + noise(at.xy * 0.031 + 9.0) * 0.35;
	murk = clamp(murk + (bank - 0.5) * 0.45, 0.0, 0.96);
	deep *= 0.75 + 0.22 * h * 0.5;

	vec3 c = deep * murk + seen * shine + vec3(0.42, 0.52, 0.56) * glint * 0.70;
#ifndef MIRROR
#if !defined(RUNS) && !defined(BELOW)
	// No mirror: the moon by itself, with nothing ever before it
	off = length(reflect(-look, normalize(vec3(-slope * 0.13, 1.0))) - to) / 0.027;
	c += vec3(0.36, 0.41, 0.45) * ((1.0 - smoothstep(0.75, 1.15, off)) + 0.14 * exp(-off * 0.5)) * bright;
#endif
#endif
	c += vec3(0.16, 0.22, 0.24) * max(rings.z, 0.0);
#ifdef BELOW
	// The light the ripples throw on the bottom
	vec2 w = at.xy * 0.030 + vec2(noise(at.xy * 0.017 + e_time * 0.10), noise(at.yx * 0.017 - e_time * 0.12)) * 2.4;
	float net = 1.0 - abs(noise(w + e_time * 0.05) + noise(w * 1.7 - e_time * 0.06) - 1.0) * 4.0;
	c += vec3(0.020, 0.040, 0.042) * max(net, 0.0);
#endif
#ifdef RUNS
	// White where it breaks
	float white = smoothstep(2.35, 2.95, h);
	c += vec3(0.20, 0.25, 0.26) * white;
#endif
	float hide = 1.0 - (1.0 - murk) * (1.0 - shine);
	// (the haze over the part you see through is on the bed already)
	gl_FragColor = vec4(max(fog3(max(c, 0.0)) - (1.0 - hide) * fog3(vec3(0.0)), 0.0), hide);
}
#endif
