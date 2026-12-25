!!ver 100 450
!!cvarf qdc_fx
!!cvarf qdc_cut_ahead
!!cvarf qdc_cut_drop
!!cvarf qdc_cut_open
!!cvarv qdc_fx_eye
!!cvarv qdc_fx_look
!!cvarv qdc_fx_lens
!!cvarv qdc_fx_wet
!!cvarf qdc_fx_heat
!!cvarv qdc_fx_dark
!!cvarv qdc_fx_light
!!samps scene=0 deep=1

// The finished picture goes through here before it reaches the screen, together
// with how far away every pixel of it is ("Extra effects" in the settings,
// src/csqc/effects.qc). From the two it works out, for each pixel, where in the
// world it is and which way it faces, and adds what a lightmap can't:
//   - shade where things meet: in corners, under crates, around feet
//   - wet floors: puddles, and blood, that mirror whatever stands behind them
//   - hot air over lava, the colours of each place, and darker edges
// Nothing here may change from one frame to the next unless something in the
// world does: noise that moves with the screen shows as a flicker.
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
uniform vec3 cvar_qdc_fx_wet;       // puddles, wet blood, how much drips
uniform float cvar_qdc_fx_heat;     // hot air
uniform vec3 cvar_qdc_fx_dark;      // a tint for the dark parts
uniform vec3 cvar_qdc_fx_light;     // and for the light ones

vec3 fwd, right, up;

// How far away. Always from the middle of a pixel: between two pixels the graphics card
// would mix the two distances, and there would seem to be something in the air between
// the edge of a pillar and the floor behind it.
float deep(vec2 at) { return cvar_qdc_fx_look.z / max(1.0 - texture2D(s_deep, (floor(at * e_sourcesize) + 0.5) / e_sourcesize).r, 0.00001); }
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
float shade(vec3 p, vec3 n, float z)
{
	float dark = 0.0, reach = 40.0;
	float wide = reach / (z * cvar_qdc_fx_lens.x * 2.0);      // how much of the screen that is
	vec2 look = vec2(1.0, cvar_qdc_fx_lens.x / cvar_qdc_fx_lens.y) * min(wide, 0.16);
	for (int i = 0; i < 36; i++)
	{
		float k = (float(i) + 0.5) / 36.0, a = float(i) * 2.39996;
		vec2 at = tc + vec2(cos(a), sin(a)) * k * look;
		if (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0)
			continue;
		vec3 v = place(at) - p;
		float d = length(v) + 0.001;
		dark += max(0.0, dot(v, n) / d - 0.12) * max(0.0, 1.0 - d / reach);
	}
	return clamp(1.0 - dark * 0.116, 0.25, 1.0);
}

// What a wet spot shows: follow the light on from it, a step at a time, until it is
// behind something. Nothing in here is yes or no: a mirror that finds something in one
// frame and misses it in the next sparkles as the camera moves. So a near miss counts in
// part, what it finds is blurred (more so the further away it is), and nothing is
// brighter than a wet stone can be.
vec2 screen(vec3 q) { return vec2(dot(q, right) / cvar_qdc_fx_lens.x, dot(q, up) / cvar_qdc_fx_lens.y) / dot(q, fwd) * 0.5 + 0.5; }
vec3 soft(vec2 at, float t)
{
	vec2 d = (0.0010 + 0.0060 * smoothstep(10.0, 260.0, t)) * vec2(1.0, cvar_qdc_fx_lens.x / cvar_qdc_fx_lens.y);
	vec3 c = min(texture2D(s_scene, at).rgb, 0.5) * 2.0;
	for (int i = 0; i < 8; i++)
	{
		float a = (float(i) + 0.5) * 2.39996;
		c += min(texture2D(s_scene, at + vec2(cos(a), sin(a)) * d * sqrt((float(i) + 0.5) / 8.0)).rgb, 0.5);
	}
	return c * 0.1;
}
// A wall that is opening round the hero (defaultwall.glsl) is a grid of holes, and so are
// the tops of walls round there. A mirror would catch every other one of them: it leaves
// those out. at = where that bit is, from the camera.
uniform float cvar_qdc_cut_ahead, cvar_qdc_cut_drop, cvar_qdc_cut_open;
float whole(vec3 at)
{
	if (cvar_qdc_cut_ahead <= 0.0)
		return 1.0;
	float north = at.y - cvar_qdc_cut_ahead, high = at.z + cvar_qdc_cut_drop;
	float seen = 1.0;
	if (high > 12.0)
		seen = max(smoothstep(132.0, 150.0, length(vec2(at.x * 0.55, north + high * 0.84 - 24.0))), smoothstep(20.0, 30.0, north));
	return mix(1.0, seen, step(0.001, cvar_qdc_cut_open)) * (1.0 - smoothstep(140.0, 172.0, high));
}
vec4 mirror(vec3 p, vec3 n)
{
	vec3 way = reflect(normalize(p), n);
	float t = 4.0, last = 0.0, left = 1.0;
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 40; i++)
	{
		vec3 q = p + way * t;
		vec2 at = screen(q);
		if (dot(q, fwd) < cvar_qdc_fx_look.z || at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0)
			break;
		float into = dot(q, fwd) - deep(at);
		if (into > 0.0 && into < 16.0 + (t - last))
		{
			// go back to where it went in
			float a = last, b = t;
			for (int j = 0; j < 6; j++)
			{
				float m = (a + b) * 0.5;
				q = p + way * m;
				if (dot(q, fwd) > deep(screen(q))) b = m; else a = m;
			}
			q = p + way * b;
			at = screen(q);
			// How sure that is: past the edge of something, less and less
			float sure = left * (1.0 - smoothstep(2.0, 10.0, dot(q, fwd) - deep(at))) * whole(q);
			vec2 edge = smoothstep(vec2(0.0), vec2(0.1), at) * smoothstep(vec2(0.0), vec2(0.1), 1.0 - at);
			sum += vec4(soft(at, b), 1.0) * sure * edge.x * edge.y * (1.0 - smoothstep(160.0, 420.0, b));
			left -= sure;
			if (left < 0.06)
				break;
		}
		last = t;
		t = t * 1.09 + 2.4;
	}
	return sum;           // (already multiplied by how sure it is)
}

void main()
{
	float cp = cos(radians(cvar_qdc_fx_look.x)), sp = sin(radians(cvar_qdc_fx_look.x));
	float cy = cos(radians(cvar_qdc_fx_look.y)), sy = sin(radians(cvar_qdc_fx_look.y));
	fwd = vec3(cp * cy, cp * sy, -sp);
	right = vec3(sy, -cy, 0.0);
	up = vec3(sp * cy, sp * sy, cp);

	vec2 px = 1.0 / e_sourcesize;

	vec4 col = texture2D(s_scene, tc);
	float z = deep(tc);

	if (z < 4000.0)
	{
		vec3 p = ray(tc) * z;
		// Which way it faces: from the neighbours that belong to the same thing
		vec3 l = p - place(tc - vec2(px.x, 0.0)), r = place(tc + vec2(px.x, 0.0)) - p;
		vec3 d = p - place(tc - vec2(0.0, px.y)), u = place(tc + vec2(0.0, px.y)) - p;
		vec3 n = normalize(cross(dot(l, l) < dot(r, r) ? l : r, dot(d, d) < dot(u, u) ? d : u));

		vec3 w = p + cvar_qdc_fx_eye;
		if (cvar_qdc_fx_heat > 0.0 && cvar_qdc_cut_ahead > 0.0)
		{
			// Hot air: the picture sways, slowly, just above anything that glows red. The
			// waves belong to the place, not to the screen.
			float hot = 0.0;
			for (int i = 1; i <= 4; i++)
			{
				vec3 under = texture2D(s_scene, tc - vec2(0.0, float(i) * 0.018)).rgb;
				hot += smoothstep(0.35, 0.9, under.r - under.b) * (1.0 - float(i) * 0.18);
			}
			vec2 to = tc + vec2(min(hot, 1.0) * cvar_qdc_fx_heat * 0.0014 * sin(w.y * 0.35 + w.z * 0.35 - e_time * 2.6 + 3.0 * noise(w.xy / 24.0)), 0.0);
			col = texture2D(s_scene, to);
		}
		if (cvar_qdc_fx > 1.5 && n.z > 0.93)
		{
			// Only the floor itself: neither shelves nor shoulders are wet
			float low = min(min(abs(w.z - cvar_qdc_fx_lens.z), abs(w.z)), abs(w.z + 64.0));
			float flat_here = 1.0 - smoothstep(2.0, 5.0, low);
			float pool = noise(w.xy / 118.0) * 0.62 + noise(w.xy / 43.0 + 7.3) * 0.28 + noise(w.xy / 15.0) * 0.10;
			float wet = smoothstep(0.60 - 0.26 * cvar_qdc_fx_wet.x, 0.68 - 0.26 * cvar_qdc_fx_wet.x, pool) * step(0.01, cvar_qdc_fx_wet.x) * flat_here;
			// Blood: a patch of floor much redder than anything else, whatever light falls on
			// it. A patch, not a pixel: there are single dark red grains all over the stones,
			// and mirrors that small would glitter with every step. How bright it is must
			// hardly matter either: lamps flicker.
			vec3 patch_col = col.rgb;
			vec2 wide = vec2(4.0 / (z * cvar_qdc_fx_lens.x * 2.0), 4.0 / (z * cvar_qdc_fx_lens.y * 2.0));
			for (int i = 0; i < 8; i++)
			{
				float a = float(i) * 2.39996;
				patch_col += texture2D(s_scene, tc + vec2(cos(a), sin(a)) * wide * sqrt((float(i) + 1.0) / 8.0)).rgb;
			}
			patch_col /= 9.0;
			float red = 1.0 - 2.6 * max(patch_col.g, patch_col.b) / max(patch_col.r, 0.004);
			float gore = smoothstep(0.25, 0.65, red) * smoothstep(0.02, 0.10, patch_col.r) * cvar_qdc_fx_wet.y * (1.0 - smoothstep(5.0, 9.0, low));
			float much = max(wet, gore);
			if (much > 0.01)
			{
				// Not quite flat. Three looks, a little apart, make one soft one.
				vec2 rough = (vec2(noise(w.xy / 17.0), noise(w.yx / 17.0 + 31.0)) - 0.5) * 0.030;
				float ring = 0.0;
				if (cvar_qdc_fx_wet.z > 0.0)
				{
					// Something drips: a ring that widens and dies away, now here and now there
					vec2 cell = floor(w.xy / 64.0), mid = (fract(w.xy / 64.0) - 0.5) * 64.0;
					float turn = e_time * 0.4 + hash(cell), when = fract(turn), dist = length(mid), size = when * 26.0;
					if (hash(cell + floor(turn) * 3.7) < cvar_qdc_fx_wet.z)
						ring = sin((dist - size) * 0.8) * exp(-(dist - size) * (dist - size) * 0.03) * (1.0 - when) * smoothstep(0.0, 0.15, when);
					rough += mid / (dist + 1.0) * ring * 0.05;
				}
				vec3 m = normalize(vec3(rough, 1.0)), from = p + vec3(0.0, 0.0, 0.5);
				vec4 seen = (mirror(from, normalize(vec3(rough + vec2(0.0, 0.009), 1.0)))
					+ mirror(from, normalize(vec3(rough + vec2(0.008, -0.005), 1.0)))
					+ mirror(from, normalize(vec3(rough + vec2(-0.008, -0.005), 1.0)))) / 3.0;
				float steep = pow(1.0 - abs(dot(normalize(p), m)), 3.0);
				vec3 under = col.rgb * mix(1.0, 0.62, wet);            // soaked stone is darker
				col.rgb = mix(col.rgb, under + seen.rgb * (0.62 + 0.4 * steep) * mix(vec3(1.0), vec3(1.0, 0.45, 0.4), gore) + vec3(0.010, 0.012, 0.014) * wet, much);
				col.rgb *= 1.0 + 0.5 * ring * wet;
			}
		}
		float ao = shade(p, n, z);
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
	gl_FragColor = vec4(max(col.rgb, 0.0), 1.0);
}
#endif
