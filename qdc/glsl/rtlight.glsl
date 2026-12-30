!!ver 100 300
!!permu BUMP
!!permu FRAMEBLEND
!!permu SKELETAL
!!permu UPPERLOWER
!!permu FOG
!!permu REFLECTCUBEMASK
!!cvarf r_glsl_offsetmapping_scale
!!cvardf r_glsl_pcf
!!cvarf qdc_cut_ahead
!!cvarf qdc_cut_drop
!!cvarf qdc_relief
!!cvarv qdc_seen_old
!!cvarv qdc_seen_new
!!cvarf qdc_seen_fade
!!cvarf qdc_seen_wide
!!cvarf qdc_seen_high
!!cvarf qdc_cut_open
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
!!samps diffuse normalmap specular upper lower reflectcube reflectmask
!!samps =PCF shadowmap
!!samps =CUBE projectionmap

#if defined(ORM) || defined(SG)
	#define PBR
#endif

#include "sys/defs.h"

// The shadows from above (defaultwall.glsl) are another picture, laid out
// another way. Lamps read their own.
#ifdef FAKESHADOWS
#undef FAKESHADOWS
#endif

// This file is not under QDC's MIT licence. It is adapted from the FTEQW engine, by the
// FTE team, and is under the GNU General Public License, version 2: COPYING-GPL2.txt.
// Changed for QDC in 2026.
//
// The engine's own shader for moving lights, plus one thing: walls
// that have faded out of the way take no light, or a lamp near them paints
// them back in as a coloured ghost. The sums are those of defaultwall.glsl.
uniform float cvar_qdc_cut_ahead;
uniform float cvar_qdc_cut_drop;
uniform float cvar_qdc_relief;       // 0 = flat
varying vec3 to_eye;
varying vec4 cut;            // north, height, limit, east
varying float cut_floor;

// Rooms nobody has been to aren't there (src/ssqc/sight.qc): a bit for each cell
uniform vec3 cvar_qdc_seen_old;      // seen a while ago
uniform vec3 cvar_qdc_seen_new;      // just now: these fade in
uniform float cvar_qdc_seen_fade;
uniform float cvar_qdc_seen_wide;    // cells across; 0 = show everything
uniform float cvar_qdc_seen_high;
varying vec3 where;                  // the wall or floor itself, and 1 for parts of rooms

//this is the main shader responsible for realtime dlights.

//texture units:
//s0=diffuse, s1=normal, s2=specular, s3=shadowmap
//custom modifiers:
//PCF(shadowmap)
//CUBEPROJ(projected cubemap)
//SPOT(projected circle
//CUBESHADOW

#if 0 && defined(GL_ARB_texture_gather) && defined(PCF) 
#extension GL_ARB_texture_gather : enable
#endif

#ifdef UPPERLOWER
#define UPPER
#define LOWER
#endif

//if there's no vertex normals known, disable some stuff.
//FIXME: this results in dupe permutations.
#ifdef NOBUMP
#undef SPECULAR
#undef BUMP
#undef OFFSETMAPPING
#endif

#if 1
	varying vec2 tcbase;
	varying vec3 lightvector;
	#if defined(VERTEXCOLOURS)
		varying vec4 vc;
	#endif
	#if defined(SPECULAR) || defined(OFFSETMAPPING) || defined(REFLECTCUBEMASK) || defined(PBR)
		varying vec3 eyevector;
	#endif
	#ifdef REFLECTCUBEMASK
		varying mat3 invsurface;
	#endif
	#if defined(PCF) || defined(CUBE) || defined(SPOT) || defined(ORTHO)
		varying vec4 vtexprojcoord;
	#endif
#endif


varying vec3 area_at;
varying vec2 cut_eye;        // where the camera is

#ifdef VERTEX_SHADER
#include "sys/skeletal.h"
void main ()
{
	vec3 n, s, t, w;
	gl_Position = skeletaltransform_wnst(w,n,s,t);
	cut_eye = (m_model * vec4(e_eyepos, 1.0)).xy;
n = normalize(n);
s = normalize(s);
t = normalize(t);
	area_at = (m_model * vec4(w + n * 2.0, 1.0)).xyz;
	tcbase = v_texcoord;	//pass the texture coords straight through
#ifdef ORTHO
	vec3 lightminusvertex = -l_lightdirection;
	lightvector.x = dot(lightminusvertex, s.xyz);
	lightvector.y = dot(lightminusvertex, t.xyz);
	lightvector.z = dot(lightminusvertex, n.xyz);
#else
	vec3 lightminusvertex = l_lightposition - w.xyz;
	#ifdef NOBUMP
		//the only important thing is distance
		lightvector = lightminusvertex;
	#else
		//the light direction relative to the surface normal, for bumpmapping.
		lightvector.x = dot(lightminusvertex, s.xyz);
		lightvector.y = dot(lightminusvertex, t.xyz);
		lightvector.z = dot(lightminusvertex, n.xyz);
	#endif
#endif
#if defined(VERTEXCOLOURS)
	vc = v_colour;
#endif
#if defined(SPECULAR)||defined(OFFSETMAPPING) || defined(REFLECTCUBEMASK) || defined(PBR)
	vec3 eyeminusvertex = e_eyepos - w.xyz;
	eyevector.x = dot(eyeminusvertex, s.xyz);
	eyevector.y = dot(eyeminusvertex, t.xyz);
	eyevector.z = dot(eyeminusvertex, n.xyz);
#endif
#ifdef REFLECTCUBEMASK
	invsurface = mat3(v_svector, v_tvector, v_normal);
#endif
#if defined(PCF) || defined(SPOT) || defined(CUBE) || defined(ORTHO)
	//for texture projections/shadowmapping on dlights
	vtexprojcoord = (l_cubematrix*vec4(w.xyz, 1.0));
#endif

	vec4 at_w = m_model * vec4(v_position.xyz - vec3(v_normal.xy, 0.0) * 6.0, 1.0);
	where = vec3(at_w.xy, (m_model[3].z < -400.0) ? 1.0 : 0.0);
	vec3 rel = v_position.xyz - e_eyepos;
	cut.x = (cvar_qdc_cut_ahead > 0.0) ? rel.y - cvar_qdc_cut_ahead : 9999.0;
	cut.y = rel.z + cvar_qdc_cut_drop;
	cut.z = (dot(m_model[3].xyz, m_model[3].xyz) > 1.0 && m_model[3].z > -400.0) ? 72.0 : 12.0;
	cut.w = rel.x;
	vec3 to_e = e_eyepos - w.xyz;
	to_eye = vec3(dot(to_e, s), dot(to_e, t), dot(to_e, n));
	cut_floor = (m_model[3].z < -2155.0) ? 2.0 : ((v_normal.z > 0.7 && cut.y < 105.0) || m_model[3].z < -2100.0) ? 1.0 : 0.0;
}
#endif

#ifdef FRAGMENT_SHADER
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

#include "sys/fog.h"
#include "sys/pcf.h"
#ifdef OFFSETMAPPING
#include "sys/offsetmapping.h"
#endif

#include "sys/pbr.h"

// Relief: light parts of a texture stand up from it, dark ones lie deeper. What
// comes back is how steeply it rises at this spot, along the texture and across.
float relief_high(vec2 at) { return dot(texture2D(s_diffuse, at).rgb, vec3(0.45, 0.4, 0.15)); }
vec2 relief(vec2 at, vec3 here)
{
#if __VERSION__ >= 130
	vec2 d = 1.0 / vec2(textureSize(s_diffuse, 0));
#else
	vec2 d = vec2(1.0 / 96.0);
#endif
	float h = dot(here, vec3(0.45, 0.4, 0.15));
	// On a wall seen from the side many grains share a pixel, and each frame would show another
	vec2 many = max(abs(dFdx(at)), abs(dFdy(at))) / d;
	float near = 1.0 - smoothstep(1.2, 3.0, max(many.x, many.y));
	return near * (cvar_qdc_cut_ahead > 0.0 ? 2.0 : 1.1) * vec2(h - relief_high(at + vec2(d.x, 0.0)), h - relief_high(at + vec2(0.0, d.y)));
}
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
	// (less of it towards the camera: there is only rock there. Outdoors it is narrower:
	// a cliff to one side hides nobody, and has nothing in it)
	vec2 off = vec2(east * (cvar_qdc_seen_wide > 0.0 ? 0.55 : 1.05), north + high * 0.84 - 24.0);
	off.y *= (off.y < 0.0) ? 1.9 : 1.0;
	float d = length(off) - 112.0 * cvar_qdc_cut_open;
	if (d < 20.0)
	{
		// Broken stone, not a circle. The breaks belong to the place, so they stay put.
		vec2 at = vec2(east, north + high * 0.84 + cvar_qdc_cut_ahead) + cut_eye;
		d += (broken(at / 26.0) - 0.5) * 30.0 + (broken(at / 9.0 + 5.7) - 0.5) * 10.0;
	}
	// (and rocks beside the hero stay whole out there: only what is south of them is in the way)
	return max(d, (north - (cvar_qdc_seen_wide > 0.0 ? 8.0 : -12.0)) * 3.0);
}
// Pillars and raised floors only open where they cover the hero. Low things never do.
float peephole(float east, float north, float high)
{
	return (north > 40.0 || high < 44.0) ? 99.0 : length(vec2(east, (high - 24.0 + north * 1.19) * 0.7)) - 46.0;
}
float rim(float d) { return mix(0.3, 1.0, smoothstep(0.0, 14.0, d)); }
float seen_bit(vec3 m, float c)
{
	float w = (c < 16.0) ? m.x : ((c < 32.0) ? m.y : m.z);
	return mod(floor(w / floor(exp2(mod(c, 16.0)) + 0.5)), 2.0);
}
float seen_room()
{
	if (cvar_qdc_seen_wide < 1.0 || where.z < 0.5)
		return 1.0;
	vec2 g = floor(where.xy / 1024.0 + vec2(cvar_qdc_seen_wide, cvar_qdc_seen_high) * 0.5);
	float c = floor(g.y * cvar_qdc_seen_wide + g.x + 0.5);
	return max(seen_bit(cvar_qdc_seen_old, c), seen_bit(cvar_qdc_seen_new, c) * cvar_qdc_seen_fade);
}
#ifdef BUMP
// Stone with real depth (sharp/*_norm.tga, made by tools/sharpen_textures.py): r and g are
// which way it leans, b how it shines and a how far it stands out
vec2 sunk(vec2 at, vec3 eye)
{
	if (cvar_qdc_relief <= 0.0)
		return at;
	vec3 v = normalize(eye);
	vec2 far = v.xy / max(v.z, 0.35) * 1.8 * min(cvar_qdc_relief, 1.5) * 4.0 / vec2(textureSize(s_normalmap, 0));   // 1.8 units deep, 4 grains a unit
	vec2 dx = dFdx(at), dy = dFdy(at);
	float deep = 0.0, was = 0.0, h = 1.0 - textureGrad(s_normalmap, at, dx, dy).a, h_was = h;
	for (int i = 0; i < 14; i++)
	{
		if (deep >= h)
			break;
		was = deep; h_was = h;
		deep += 1.0 / 14.0;
		h = 1.0 - textureGrad(s_normalmap, at - far * deep, dx, dy).a;
	}
	float k = clamp((h_was - was) / max((h_was - was) + (deep - h), 0.0001), 0.0, 1.0);
	return at - far * mix(was, deep, k);
}
vec3 lean(vec4 n) { vec2 a = n.xy * 2.0 - 1.0; return normalize(vec3(a, sqrt(max(1.0 - dot(a, a), 0.05)))); }
#endif
void main ()
{
	float room = seen_room() * area(area_at);
	if (room <= 0.0)
		discard;
	float rimmed = 1.0;
	if (cut.y > cut.z && cvar_qdc_cut_ahead > 0.0 && cvar_qdc_areas < 0.5)
	{
		float in_wall = (cut_floor > 0.5 && cut_floor < 1.5) ? peephole(cut.w, cut.x, cut.y) : window(cut.w, cut.x, cut.y);
		if (in_wall < 0.0)
			discard;
		rimmed = rim(in_wall);
	}
#ifdef ORTHO
	float colorscale = 1.0;
#else
	float colorscale = max(1.0 - (dot(lightvector, lightvector)/(l_lightradius*l_lightradius)), 0.0);
#endif
	colorscale *= rimmed;
	if (colorscale <= 0.0)       // out of its reach: don't work out the rest
		discard;
#ifdef PCF
	/*filter the light by the shadowmap. logically a boolean, but we allow fractions for softer shadows*/
	colorscale *= ShadowmapFilter(s_shadowmap, vtexprojcoord);
#endif
#if defined(SPOT)
	/*filter the colour by the spotlight. discard anything behind the light so we don't get a mirror image*/
	if (vtexprojcoord.w < 0.0) discard;
	vec2 spot = ((vtexprojcoord.st)/vtexprojcoord.w);
	colorscale*=1.0-(dot(spot,spot));
#endif

//read raw texture samples (offsetmapping munges the tex coords first)
#ifdef OFFSETMAPPING
	vec2 tcoffsetmap = offsetmap(s_normalmap, tcbase, eyevector);
#define tcbase tcoffsetmap
#endif
#if defined(FLAT)
	vec4 bases = vec4(FLAT, FLAT, FLAT, 1.0);
#else
	#ifdef BUMP
	vec2 at = sunk(tcbase, to_eye);
	vec4 stone = texture2D(s_normalmap, at);
	vec3 bumps = normalize(mix(vec3(0.0, 0.0, 1.0), lean(stone), min(cvar_qdc_relief, 1.0)));
	#define tcbase at
	#endif
	vec4 bases = texture2D(s_diffuse, tcbase);
	#ifdef VERTEXCOLOURS
		bases.rgb *= bases.a;
	#endif
#endif
#ifdef UPPER
	vec4 uc = texture2D(s_upper, tcbase);
	bases.rgb += uc.rgb*e_uppercolour*uc.a;
#endif
#ifdef LOWER
	vec4 lc = texture2D(s_lower, tcbase);
	bases.rgb += lc.rgb*e_lowercolour*lc.a;
#endif
#if defined(BUMP) || defined(SPECULAR) || defined(REFLECTCUBEMASK) || defined(PBR)
	#ifndef BUMP
	vec3 bumps = vec3(0.0, 0.0, 1.0);
	#endif
#elif defined(REFLECTCUBEMASK)
	vec3 bumps = vec3(0.0,0.0,1.0);
#endif
#ifdef SPECULAR
	vec4 specs = texture2D(s_specular, tcbase);
#endif

	#define dielectricSpecular 0.04
	#ifdef SPECULAR
		#ifdef ORM	//pbr-style occlusion+roughness+metalness
			#define occlusion specs.r
			#define roughness clamp(specs.g, 0.04, 1.0)
			#define metalness specs.b
			#define gloss 1.0 //sqrt(1.0-roughness)
			#define ambientrgb (specrgb+col.rgb)
			vec3 specrgb = mix(vec3(dielectricSpecular), bases.rgb, metalness);
			bases.rgb = bases.rgb * (1.0 - dielectricSpecular) * (1.0-metalness);
		#elif defined(SG) //pbr-style specular+glossiness
			//occlusion needs to be baked in. :(
			#define roughness (1.0-specs.a)
			#define gloss specs.a
			#define specrgb specs.rgb
			#define ambientrgb (specs.rgb+col.rgb)
		#else   //blinn-phong
			#define roughness (1.0-specs.a)
			#define gloss specs.a
			#define specrgb specs.rgb
			#define ambientrgb col.rgb
		#endif
	#else
		#define roughness 0.3
		#define specrgb bases.rgb //vec3(dielectricSpecular)
	#endif

#ifdef PBR
	vec3 diff = DoPBR(bumps, normalize(eyevector), normalize(lightvector), roughness, bases.rgb, specrgb, l_lightcolourscale);
#else
	vec3 diff;
	#ifdef NOBUMP
		//surface can only support ambient lighting, even for lights that try to avoid it.
		diff = bases.rgb * (l_lightcolourscale.x+l_lightcolourscale.y);
	#else
		vec3 nl = normalize(lightvector);
		#ifdef BUMP
			diff = bases.rgb * (l_lightcolourscale.x + l_lightcolourscale.y * max(dot(bumps, nl), 0.0));
			float wet = max(dot(normalize(normalize(to_eye) + nl), bumps), 0.0);
			// Only what is really smooth shines, like metal: stone, wood, plaster and soil are dry
			diff += cvar_qdc_relief * (0.036 + 1.7 * bases.rgb) * max(stone.b - 0.17, 0.0) * pow(wet, 30.0);
		#else
			//we still do bumpmapping even without bumps to ensure colours are always sane. light.exe does it too.
			vec3 up = vec3(0.0, 0.0, 1.0);
			if (cvar_qdc_relief > 0.0)
				up = normalize(vec3(relief(tcbase, bases.rgb) * 3.2 * cvar_qdc_relief, 1.0));
			diff = bases.rgb * (l_lightcolourscale.x + l_lightcolourscale.y * max(dot(up, nl), 0.0));
		#endif
	#endif
	#ifdef SPECULAR
		vec3 halfdir = normalize(normalize(eyevector) + nl);
		float spec = pow(max(dot(halfdir, bumps), 0.0), FTE_SPECULAR_EXPONENT * gloss)*float(SPECMUL);
		diff += l_lightcolourscale.z * spec * specrgb;
	#endif
#endif

#ifdef REFLECTCUBEMASK
	vec3 rtc = reflect(-eyevector, bumps);
	rtc = rtc.x*invsurface[0] + rtc.y*invsurface[1] + rtc.z*invsurface[2];
	rtc = (m_model * vec4(rtc.xyz,0.0)).xyz;
	diff += texture2D(s_reflectmask, tcbase).rgb * textureCube(s_reflectcube, rtc).rgb;
#endif

#ifdef CUBE
	/*filter the colour by the cubemap projection*/
	diff *= textureCube(s_projectionmap, vtexprojcoord.xyz).rgb;
#endif

#if defined(PROJECTION)
	/*2d projection, not used*/
//	diff *= texture2d(s_projectionmap, shadowcoord);
#endif
#if defined(occlusion) && !defined(NOOCCLUDE)
	diff *= occlusion;
#endif
#if defined(VERTEXCOLOURS)
	diff *= vc.rgb * vc.a;
#endif

	diff *= colorscale*l_lightcolour;
	gl_FragColor = vec4(fog3additive(diff), 1.0);
}
#endif

