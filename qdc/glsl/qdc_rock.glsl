!!ver 100 450
!!permu FOG
!!cvarf qdc_cut_ahead
!!cvarf qdc_cut_drop
!!cvarf qdc_cut_open
!!samps tex=0

// The rock between the rooms, seen from above (src/csqc/ceiling.qc). What lies
// along the tops of the walls is cut away with them: see defaultwall.glsl. The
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
varying float cut_pillar;    // 1 for the top of a pillar

varying vec2 cut_eye;        // where the camera is

#ifdef VERTEX_SHADER
void main()
{
	tc = v_texcoord;
	tint = v_colour.rgb;
	vec3 rel = v_position.xyz - e_eyepos;
	cut_north = rel.y - cvar_qdc_cut_ahead;
	cut_height = rel.z + cvar_qdc_cut_drop;
	cut_east = rel.x;
	cut_pillar = (v_colour.a < 0.75) ? 1.0 : 0.0;
	gl_Position = ftetransform();
	cut_eye = e_eyepos.xy;
}
#endif

#ifdef FRAGMENT_SHADER
// Walls are solid. Only when one of them hides the hero (Cut_Update in csqc/ceiling.qc
// says so, 0 to 1) does a window open in it, round where they are; it is measured by
// the floor that this bit of wall hides. Every wall and all that hangs on it goes by this.
// What comes back is how far inside the wall this spot is; below 0 it is cut away. The cut
// is a clean one, with a dark rim: anything half there would have to be a pattern of
// dots, and that shimmers with every step.
uniform float cvar_qdc_cut_open;
float chip(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float broken(vec2 p)
{
	vec2 i = floor(p), f = fract(p);
	return mix(mix(chip(i), chip(i + vec2(1.0, 0.0)), f.x), mix(chip(i + vec2(0.0, 1.0)), chip(i + vec2(1.0, 1.0)), f.x), f.y);
}
float window(float east, float north, float high)
{
	if (cvar_qdc_cut_open <= 0.0)
		return 99.0;
	// (less of it towards the camera: there is only rock there)
	vec2 off = vec2(east * 0.55, north + high * 0.84 - 24.0);
	off.y *= (off.y < 0.0) ? 1.9 : 1.0;
	float d = length(off) - 112.0 * cvar_qdc_cut_open;
	if (d < 20.0)
	{
		// Broken stone, not a circle. The breaks belong to the place, so they stay put.
		vec2 at = vec2(east, north + high * 0.84 + cvar_qdc_cut_ahead) + cut_eye;
		d += (broken(at / 26.0) - 0.5) * 30.0 + (broken(at / 9.0 + 5.7) - 0.5) * 10.0;
	}
	return max(d, (north - 8.0) * 3.0);
}
// Pillars and raised floors only open where they cover the hero
float peephole(float east, float north, float high)
{
	return (north > 40.0) ? 99.0 : length(vec2(east, (high - 24.0 + north * 1.19) * 0.7)) - 46.0;
}
float rim(float d) { return mix(0.3, 1.0, smoothstep(0.0, 14.0, d)); }
void main()
{
	float shade = 1.0;
	if (cut_height > 30.0)     // the lower layer, just above the foot of the walls, stays
	{
		// as defaultwall.glsl does it for what is below
		float in_wall = (cut_pillar > 0.5) ? peephole(cut_east, cut_north, cut_height) : window(cut_east, cut_north, cut_height);
		if (in_wall < 0.0)
			discard;
		shade = rim(in_wall);
	}
	gl_FragColor = fog4(vec4(texture2D(s_tex, tc).rgb * tint * shade, 1.0));
}
#endif
