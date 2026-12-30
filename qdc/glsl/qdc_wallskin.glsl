!!ver 100 450
!!permu FRAMEBLEND
!!permu FULLBRIGHT
!!permu FOG
!!cvarf qdc_cut_ahead
!!cvarf qdc_cut_drop
!!cvarv qdc_cut_turn
!!cvarf qdc_cut_open
!!cvarf qdc_seen_wide
!!cvarf qdc_areas
!!cvarv qdc_area0
!!cvarv qdc_area1
!!cvarv qdc_area2
!!cvarv qdc_area3
!!cvarv qdc_area4
!!cvarv qdc_area5
!!cvarv qdc_area6
!!cvarv qdc_area7
!!cvarv qdc_area8
!!cvarv qdc_area9
!!cvarv qdc_areain0
!!cvarv qdc_areain1
!!cvarv qdc_areain2
!!cvarv qdc_areain3
!!samps diffuse
!!samps =FULLBRIGHT fullbright

// For things that hang on walls (torch flames, faces, sheets of blood). They
// are cut away together with the wall behind them: see defaultwall.glsl.
// scripts/qdc_wall.shader says which models use this.

#include "sys/defs.h"
#include "sys/fog.h"

uniform float cvar_qdc_cut_ahead;
uniform float cvar_qdc_cut_drop;
uniform vec3 cvar_qdc_cut_turn;      // the camera has swung round (csqc/views.qc): cos and sin of how far, and how flat it looks

varying vec2 tc;
varying vec3 light;
varying vec3 cut_at;         // east and north of the hero, and height over their floor

varying vec3 area_at;
varying vec2 cut_eye;        // where the camera is

#ifdef VERTEX_SHADER
#include "sys/skeletal.h"
void main()
{
	vec3 n, s, t, w;
	gl_Position = skeletaltransform_wnst(w, n, s, t);
	area_at = (m_model * vec4(w, 1.0)).xyz;
	cut_eye = (m_model * vec4(e_eyepos, 1.0)).xy;
	float d = dot(normalize(n), e_light_dir);
	light = e_light_ambient + ((d < 0.0) ? d * 0.3 : d) * e_light_mul;
	tc = v_texcoord;
	vec3 rel = (m_model * vec4(w, 1.0)).xyz - (m_model * vec4(e_eyepos, 1.0)).xyz;
	rel.xy = vec2(cvar_qdc_cut_turn.x * rel.x + cvar_qdc_cut_turn.y * rel.y, cvar_qdc_cut_turn.x * rel.y - cvar_qdc_cut_turn.y * rel.x);
	cut_at = vec3(rel.x, rel.y - cvar_qdc_cut_ahead, rel.z + cvar_qdc_cut_drop);
}
#endif

#ifdef FRAGMENT_SHADER
// Levels with rooms above rooms (shared/areas.qc): only what is in one of these boxes is there.
uniform float cvar_qdc_areas;         // how many boxes, 0 = another sort of level
uniform vec3 cvar_qdc_area0;
uniform vec3 cvar_qdc_area1;
uniform vec3 cvar_qdc_area2;
uniform vec3 cvar_qdc_area3;
uniform vec3 cvar_qdc_area4;
uniform vec3 cvar_qdc_area5;
uniform vec3 cvar_qdc_area6;
uniform vec3 cvar_qdc_area7;
uniform vec3 cvar_qdc_area8;
uniform vec3 cvar_qdc_area9;
uniform vec3 cvar_qdc_areain0, cvar_qdc_areain1, cvar_qdc_areain2, cvar_qdc_areain3;     // how far each is out of the dark
// Each number holds both ends of the box
float area_box(vec3 p, vec3 box)
{
	vec3 hi = floor(box / 4096.0), lo = box - hi * 4096.0;
	vec3 a = step(lo, p + 1024.0) * step(p + 1024.0, hi);
	return a.x * a.y * a.z;
}
float area(vec3 p)
{
	float n = cvar_qdc_areas, a = 0.0;
	if (n < 0.5)
		return 1.0;
	if (n > 0.5) a = max(a, area_box(p, cvar_qdc_area0) * cvar_qdc_areain0.x);
	if (n > 1.5) a = max(a, area_box(p, cvar_qdc_area1) * cvar_qdc_areain0.y);
	if (n > 2.5) a = max(a, area_box(p, cvar_qdc_area2) * cvar_qdc_areain0.z);
	if (n > 3.5) a = max(a, area_box(p, cvar_qdc_area3) * cvar_qdc_areain1.x);
	if (n > 4.5) a = max(a, area_box(p, cvar_qdc_area4) * cvar_qdc_areain1.y);
	if (n > 5.5) a = max(a, area_box(p, cvar_qdc_area5) * cvar_qdc_areain1.z);
	if (n > 6.5) a = max(a, area_box(p, cvar_qdc_area6) * cvar_qdc_areain2.x);
	if (n > 7.5) a = max(a, area_box(p, cvar_qdc_area7) * cvar_qdc_areain2.y);
	if (n > 8.5) a = max(a, area_box(p, cvar_qdc_area8) * cvar_qdc_areain2.z);
	if (n > 9.5) a = max(a, area_box(p, cvar_qdc_area9) * cvar_qdc_areain3.x);
	return min(a, 1.0);
}
// Walls are solid. Only when one of them hides the hero (Cut_Update in csqc/ceiling.qc
// says so, 0 to 1) does a window open in it, round where they are; it is measured by
// the floor that this bit of wall hides. Every wall and all that hangs on it goes by this.
// What comes back is how far inside the wall this spot is; below 0 it is cut away. The cut
// is a clean one, with a dark rim: anything half there would have to be a pattern of
// dots, and that shimmers with every step.
uniform float cvar_qdc_cut_open;
uniform float cvar_qdc_seen_wide;
vec2 swing_back(vec2 p) { return vec2(cvar_qdc_cut_turn.x * p.x - cvar_qdc_cut_turn.y * p.y, cvar_qdc_cut_turn.y * p.x + cvar_qdc_cut_turn.x * p.y); }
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
	// (less of it towards the camera: there is only rock there. Outdoors it is narrower:
	// a cliff to one side hides nobody, and has nothing in it)
	vec2 off = vec2(east * (cvar_qdc_seen_wide > 0.0 ? 0.55 : 1.05), north + high * cvar_qdc_cut_turn.z - 24.0);
	off.y *= (off.y < 0.0) ? 1.9 : 1.0;
	float d = length(off) - 112.0 * cvar_qdc_cut_open;
	if (d < 20.0)
	{
		// Broken stone, not a circle. The breaks belong to the place, so they stay put.
		vec2 at = swing_back(vec2(east, north + high * cvar_qdc_cut_turn.z + cvar_qdc_cut_ahead)) + cut_eye;
		d += (broken(at / 26.0) - 0.5) * 30.0 + (broken(at / 9.0 + 5.7) - 0.5) * 10.0;
	}
	// (and rocks beside the hero stay whole out there: only what is south of them is in the way)
	return max(d, (north - (cvar_qdc_seen_wide > 0.0 ? 8.0 : -12.0)) * 3.0);
}
// Pillars and raised floors only open where they cover the hero. Low things never do.
float peephole(float east, float north, float high)
{
	return (north > 40.0 || high < 44.0) ? 99.0 : length(vec2(east, (high - 24.0 + north / cvar_qdc_cut_turn.z) * 0.7)) - 46.0;
}
float rim(float d) { return mix(0.3, 1.0, smoothstep(0.0, 14.0, d)); }
void main()
{
	float shade = 1.0, room = area(area_at);
	if (room <= 0.0)
		discard;
	if (cvar_qdc_areas < 0.5 && cvar_qdc_cut_ahead > 0.0 && cut_at.z > 12.0)
	{
		// it is cut with the wall behind it
		float in_wall = window(cut_at.x, cut_at.y, cut_at.z);
		if (in_wall < 0.0)
			discard;
		shade = rim(in_wall);
	}
	vec4 col = texture2D(s_diffuse, tc);
	if (col.a < 0.5)
		discard;
	col.rgb *= light;
	#ifdef FULLBRIGHT
		vec4 glow = texture2D(s_fullbright, tc);
		col.rgb += glow.rgb * glow.a;
	#endif
	gl_FragColor = fog4(vec4(col.rgb * shade * room, 1.0) * e_colourident);
}
#endif
