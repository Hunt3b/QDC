!!ver 100 450
!!permu FOG
!!cvarf r_wateralpha
!!cvarf qdc_areas
!!cvarv qdc_area_lo0
!!cvarv qdc_area_hi0
!!cvarv qdc_area_lo1
!!cvarv qdc_area_hi1
!!cvarv qdc_area_lo2
!!cvarv qdc_area_hi2
!!cvarv qdc_area_lo3
!!cvarv qdc_area_hi3
!!cvarv qdc_area_lo4
!!cvarv qdc_area_hi4
!!cvarv qdc_area_lo5
!!cvarv qdc_area_hi5
!!cvarv qdc_area_lo6
!!cvarv qdc_area_hi6
!!cvarv qdc_area_lo7
!!cvarv qdc_area_hi7
!!cvarv qdc_area_lo8
!!cvarv qdc_area_hi8
!!cvarv qdc_area_lo9
!!cvarv qdc_area_hi9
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
// How far each has come out of the dark is the fraction in its first number (csqc/storeys.qc).
uniform float cvar_qdc_areas;         // how many boxes, 0 = another sort of level
uniform vec3 cvar_qdc_area_lo0, cvar_qdc_area_hi0;
uniform vec3 cvar_qdc_area_lo1, cvar_qdc_area_hi1;
uniform vec3 cvar_qdc_area_lo2, cvar_qdc_area_hi2;
uniform vec3 cvar_qdc_area_lo3, cvar_qdc_area_hi3;
uniform vec3 cvar_qdc_area_lo4, cvar_qdc_area_hi4;
uniform vec3 cvar_qdc_area_lo5, cvar_qdc_area_hi5;
uniform vec3 cvar_qdc_area_lo6, cvar_qdc_area_hi6;
uniform vec3 cvar_qdc_area_lo7, cvar_qdc_area_hi7;
uniform vec3 cvar_qdc_area_lo8, cvar_qdc_area_hi8;
uniform vec3 cvar_qdc_area_lo9, cvar_qdc_area_hi9;
float area_box(vec3 p, vec3 lo, vec3 hi)
{
	vec3 a = step(vec3(floor(lo.x), lo.yz), p) * step(p, hi);
	return a.x * a.y * a.z * fract(lo.x) / 0.9;
}
float area(vec3 p)
{
	float n = cvar_qdc_areas, a = 0.0;
	if (n < 0.5)
		return 1.0;
	if (n > 0.5) a = max(a, area_box(p, cvar_qdc_area_lo0, cvar_qdc_area_hi0));
	if (n > 1.5) a = max(a, area_box(p, cvar_qdc_area_lo1, cvar_qdc_area_hi1));
	if (n > 2.5) a = max(a, area_box(p, cvar_qdc_area_lo2, cvar_qdc_area_hi2));
	if (n > 3.5) a = max(a, area_box(p, cvar_qdc_area_lo3, cvar_qdc_area_hi3));
	if (n > 4.5) a = max(a, area_box(p, cvar_qdc_area_lo4, cvar_qdc_area_hi4));
	if (n > 5.5) a = max(a, area_box(p, cvar_qdc_area_lo5, cvar_qdc_area_hi5));
	if (n > 6.5) a = max(a, area_box(p, cvar_qdc_area_lo6, cvar_qdc_area_hi6));
	if (n > 7.5) a = max(a, area_box(p, cvar_qdc_area_lo7, cvar_qdc_area_hi7));
	if (n > 8.5) a = max(a, area_box(p, cvar_qdc_area_lo8, cvar_qdc_area_hi8));
	if (n > 9.5) a = max(a, area_box(p, cvar_qdc_area_lo9, cvar_qdc_area_hi9));
	return min(a, 1.0);
}
void main()
{
	float room = area(area_at);
	if (room <= 0.0)
		discard;
	vec2 at = tc + sin(tc.yx * 3.14159 + e_time) * 0.0625;
	gl_FragColor = fog4(vec4(texture2D(s_diffuse, at).rgb * room, float(ALPHA)));
}
#endif
