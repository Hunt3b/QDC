!!ver 100 450
!!permu FOG
!!cvarf r_wateralpha
!!cvarf qdc_areas
!!cvarf qdc_area_wet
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

// The engine's own shader for water, slime and the like, written again so that what is in an
// area the hero doesn't see is left out with its walls (glsl/defaultwall.glsl). QDC's own
// levels have better water (qdc_water.glsl).
#include "sys/defs.h"
#include "sys/fog.h"
varying vec2 tc;
varying vec3 area_at;
#ifdef VERTEX_SHADER
void main()
{
	area_at = (m_model * vec4(v_position.xyz, 1.0)).xyz;
	tc = v_texcoord;
	gl_Position = ftetransform();
}
#endif
#ifdef FRAGMENT_SHADER
uniform float cvar_r_wateralpha;
#ifndef ALPHA
#define ALPHA cvar_r_wateralpha
#endif
// Levels with rooms above rooms (shared/areas.qc): only what is in one of these boxes is there.
uniform float cvar_qdc_area_wet;      // the hero is in the water: then it is a veil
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
void main()
{
	float room = area(area_at);
	if (room <= 0.0 || (cvar_qdc_area_wet > 0.5 && cvar_qdc_areas > 0.5 && mod(floor(gl_FragCoord.x) + floor(gl_FragCoord.y), 2.0) > 0.5))
		discard;
	vec2 at = tc + sin(tc.yx * 3.14159 + e_time) * 0.0625;
	gl_FragColor = fog4(vec4(texture2D(s_diffuse, at).rgb * room, float(ALPHA)));
}
#endif
