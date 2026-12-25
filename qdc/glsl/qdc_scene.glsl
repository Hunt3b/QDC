!!ver 100 450
!!cvarf qdc_fx
!!cvarv qdc_fx_eye
!!cvarv qdc_fx_look
!!cvarv qdc_fx_lens
!!cvarv qdc_fx_wet
!!cvarv qdc_fx_dark
!!cvarv qdc_fx_light
!!cvarf qdc_fx_heat
!!samps scene=0 deep=1

// The finished picture goes through here before it reaches the screen, together
// with how far away every pixel of it is ("Extra effects" in the settings,
// src/csqc/effects.qc). From the two it works out, for each pixel, where in the
// world it is and which way it faces, and adds what a lightmap can't:
//   - shade where things meet: in corners, under crates, around feet
//   - wet floors: puddles, and blood, that mirror whatever stands behind them
//   - heat over lava, the colours of each place, and darker edges
// qdc_fx: 1 = all but the mirrors, 2 = everything

#include "sys/defs.h"

varying vec2 tc;

#ifdef VERTEX_SHADER
void main()
{
	tc = vec2(v_texcoord.x, 1.0 - v_texcoord.y);
	gl_Position = ftetransform();
}
#endif

#ifdef FRAGMENT_SHADER
uniform vec2 e_sourcesize;
uniform float cvar_qdc_fx;
uniform vec3 cvar_qdc_fx_eye;       // the camera
uniform vec3 cvar_qdc_fx_look;      // its pitch and yaw, and the nearest it can see
uniform vec3 cvar_qdc_fx_lens;      // how wide and how high it sees, and the floor the hero is on
uniform vec3 cvar_qdc_fx_wet;       // puddles, wet blood, ripples
uniform vec3 cvar_qdc_fx_dark;      // a tint for the dark parts
uniform vec3 cvar_qdc_fx_light;     // and for the light ones
uniform float cvar_qdc_fx_heat;

vec3 fwd, right, up;

float deep(vec2 at) { return cvar_qdc_fx_look.z / max(1.0 - texture2D(s_deep, at).r, 0.00001); }
vec3 ray(vec2 at) { return fwd + right * ((at.x * 2.0 - 1.0) * cvar_qdc_fx_lens.x) + up * ((at.y * 2.0 - 1.0) * cvar_qdc_fx_lens.y); }
vec3 place(vec2 at) { return ray(at) * deep(at); }            // from the camera

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p)
{
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Shade: how much of what is above this spot is taken up by something close by
float shade(vec3 p, vec3 n, float z, float turn)
{
	float dark = 0.0, reach = 40.0;
	float wide = reach / (z * cvar_qdc_fx_lens.x * 2.0);      // how much of the screen that is
	vec2 look = vec2(1.0, cvar_qdc_fx_lens.x / cvar_qdc_fx_lens.y) * min(wide, 0.16);
	for (int i = 0; i < 16; i++)
	{
		float k = (float(i) + 0.5) / 16.0, a = turn + float(i) * 2.39996;
		vec2 at = tc + vec2(cos(a), sin(a)) * k * look;
		if (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0)
			continue;
		vec3 v = place(at) - p;
		float d = length(v) + 0.001;
		dark += max(0.0, dot(v, n) / d - 0.12) * max(0.0, 1.0 - d / reach);
	}
	return clamp(1.0 - dark * 0.26, 0.25, 1.0);
}

// What a flat wet spot shows: follow the light on from it, a step at a time, until it is behind something
vec4 mirror(vec3 p, vec3 n, float turn)
{
	vec3 way = reflect(normalize(p), n);
	float t = 3.0 + 3.0 * turn, last = 0.0;
	for (int i = 0; i < 44; i++)
	{
		vec3 q = p + way * t;
		float z = dot(q, fwd);
		vec2 at = vec2(dot(q, right) / cvar_qdc_fx_lens.x, dot(q, up) / cvar_qdc_fx_lens.y) / z * 0.5 + 0.5;
		if (z < cvar_qdc_fx_look.z || at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0)
			break;
		float into = z - deep(at);
		if (into > 0.0 && into < 12.0 + (t - last) * 0.9)
		{
			// go back to where it went in
			float a = last, b = t;
			for (int j = 0; j < 5; j++)
			{
				float m = (a + b) * 0.5;
				q = p + way * m;
				z = dot(q, fwd);
				at = vec2(dot(q, right) / cvar_qdc_fx_lens.x, dot(q, up) / cvar_qdc_fx_lens.y) / z * 0.5 + 0.5;
				if (z > deep(at)) b = m; else a = m;
			}
			if (z - deep(at) > 5.0)          // behind the edge of something, not on it
				return vec4(0.0);
			vec2 edge = smoothstep(vec2(0.0), vec2(0.08), at) * smoothstep(vec2(0.0), vec2(0.08), 1.0 - at);
			return vec4(texture2D(s_scene, at).rgb, edge.x * edge.y * (1.0 - smoothstep(180.0, 420.0, t)));
		}
		last = t;
		t = t * 1.08 + 2.2;
	}
	return vec4(0.0);
}

void main()
{
	float cp = cos(radians(cvar_qdc_fx_look.x)), sp = sin(radians(cvar_qdc_fx_look.x));
	float cy = cos(radians(cvar_qdc_fx_look.y)), sy = sin(radians(cvar_qdc_fx_look.y));
	fwd = vec3(cp * cy, cp * sy, -sp);
	right = vec3(sy, -cy, 0.0);
	up = vec3(sp * cy, sp * sy, cp);

	vec2 px = 1.0 / e_sourcesize, at = tc;
	float turn = fract(52.9829189 * fract(dot(floor(gl_FragCoord.xy), vec2(0.06711056, 0.00583715))));

	// Hot air: the picture swims above anything that glows red
	if (cvar_qdc_fx_heat > 0.0)
	{
		float hot = 0.0;
		for (int i = 1; i <= 4; i++)
		{
			vec3 under = texture2D(s_scene, tc - vec2(0.0, float(i) * 0.022)).rgb;
			hot += smoothstep(0.45, 0.8, under.r - under.b) * (1.0 - float(i) * 0.18);
		}
		at.x += min(hot, 1.0) * cvar_qdc_fx_heat * 0.0016 * sin(tc.y * 210.0 - e_time * 7.0 + 3.0 * noise(tc * 40.0));
	}

	vec4 col = texture2D(s_scene, at);
	float raw = texture2D(s_deep, tc).r, z = cvar_qdc_fx_look.z / max(1.0 - raw, 0.00001);

	if (raw < 0.9999 && z < 4000.0)
	{
		vec3 p = ray(tc) * z;
		// Which way it faces: from the neighbours that belong to the same thing
		vec3 l = p - place(tc - vec2(px.x, 0.0)), r = place(tc + vec2(px.x, 0.0)) - p;
		vec3 d = p - place(tc - vec2(0.0, px.y)), u = place(tc + vec2(0.0, px.y)) - p;
		vec3 n = normalize(cross(dot(l, l) < dot(r, r) ? l : r, dot(d, d) < dot(u, u) ? d : u));

		vec3 w = p + cvar_qdc_fx_eye;
		if (cvar_qdc_fx > 1.5 && n.z > 0.93)
		{
			// Only the floor itself: neither shelves nor shoulders are wet
			float low = min(min(abs(w.z - cvar_qdc_fx_lens.z), abs(w.z)), abs(w.z + 64.0));
			float flat_here = 1.0 - smoothstep(2.0, 5.0, low);
			float pool = noise(w.xy / 118.0) * 0.62 + noise(w.xy / 43.0 + 7.3) * 0.28 + noise(w.xy / 15.0) * 0.10;
			float wet = smoothstep(0.60 - 0.26 * cvar_qdc_fx_wet.x, 0.68 - 0.26 * cvar_qdc_fx_wet.x, pool) * step(0.01, cvar_qdc_fx_wet.x) * flat_here;
			// Blood: dark, and much redder than anything else
			float red = col.r - 2.6 * max(col.g, col.b);
			float gore = smoothstep(0.03, 0.12, red) * (1.0 - smoothstep(0.62, 0.85, col.r)) * cvar_qdc_fx_wet.y * (1.0 - smoothstep(5.0, 9.0, low));
			float much = max(wet, gore);
			if (much > 0.01)
			{
				// Not quite still, and rougher over the joints of the stones
				float lum = dot(col.rgb, vec3(0.3, 0.5, 0.2));
				vec2 rough = vec2(noise(w.xy / 7.0 + e_time * 0.35), noise(w.yx / 7.0 - e_time * 0.31)) - 0.5;
				vec2 drop = vec2(0.0);
				if (cvar_qdc_fx_wet.z > 0.0)
				{
					// Something drips: a ring that widens, now here and now there
					vec2 cell = floor(w.xy / 56.0), mid = (fract(w.xy / 56.0) - 0.5) * 56.0;
					float when = fract(e_time * 0.45 + hash(cell)), size = when * 26.0;
					float dist = length(mid);
					if (hash(cell + floor(e_time * 0.45 + hash(cell)) * 3.7) < cvar_qdc_fx_wet.z)
						drop = mid / (dist + 0.1) * sin((dist - size) * 1.3) * exp(-abs(dist - size) * 0.45) * (1.0 - when) * 0.10;
				}
				vec3 m = normalize(vec3(rough * 0.028 + drop, 1.0));
				vec4 seen = mirror(p + vec3(0.0, 0.0, 0.5), m, turn);
				float steep = pow(1.0 - abs(dot(normalize(p), m)), 3.0);
				vec3 under = col.rgb * mix(1.0, 0.62, wet);            // soaked stone is darker
				col.rgb = mix(col.rgb, under + seen.rgb * seen.a * (0.62 + 0.4 * steep) * mix(vec3(1.0), vec3(1.0, 0.45, 0.4), gore) + vec3(0.010, 0.012, 0.014) * wet, much);
				col.rgb += length(drop) * lum * wet * 2.5;
			}
		}
		float ao = shade(p, n, z, turn * 6.2832);
		// Lamps and fire are light themselves
		float self = smoothstep(0.65, 1.0, max(col.r, max(col.g, col.b)));
		col.rgb *= mix(ao, 1.0, self * 0.8);
	}

	// Colours: the dark and the light parts each lean their own way
	float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));
	col.rgb *= mix(cvar_qdc_fx_dark, cvar_qdc_fx_light, smoothstep(0.02, 0.45, lum));
	col.rgb = pow(col.rgb, vec3(0.92)) * 1.14;
	vec2 mid = (tc - 0.5) * vec2(1.0, 0.9);
	col.rgb *= 1.0 - 0.5 * smoothstep(0.2, 0.75, dot(mid, mid) * 1.6);
	col.rgb += (hash(gl_FragCoord.xy + fract(e_time) * 61.0) - 0.5) * 0.014 * (0.4 + lum);
	gl_FragColor = vec4(max(col.rgb, 0.0), 1.0);
}
#endif
