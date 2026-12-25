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
!!cvarv qdc_keep_at
!!cvarv qdc_keep1
!!cvarv qdc_keep2
!!cvarv qdc_keep3
!!cvarv qdc_keep4
!!cvarv qdc_tile1
!!cvarv qdc_tile2
!!cvarv qdc_tile3
!!cvarv qdc_tile4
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

// The engine's own shader for moving lights (FTEQW, GPL 2), plus one thing: walls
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


#ifdef VERTEX_SHADER
#include "sys/skeletal.h"
void main ()
{
	vec3 n, s, t, w;
	gl_Position = skeletaltransform_wnst(w,n,s,t);
n = normalize(n);
s = normalize(s);
t = normalize(t);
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
	return (cvar_qdc_cut_ahead > 0.0 ? 2.0 : 1.1) * vec2(h - relief_high(at + vec2(d.x, 0.0)), h - relief_high(at + vec2(0.0, d.y)));
}
// Not every wall fades (Keep_Send in csqc/ceiling.qc). There are two bits for each of
// the tiles around the hero, 24 across and 12 up: 1 = rock that fades, 2 = rock that
// only opens around the hero, 3 = rock that nobody can be behind and that stays whole.
// What sticks out of a wall goes with the wall beside it.
uniform vec3 cvar_qdc_keep_at;       // the south-west corner of those tiles, and 1 if there are any
uniform vec3 cvar_qdc_keep1, cvar_qdc_keep2, cvar_qdc_keep3, cvar_qdc_keep4;
uniform vec3 cvar_qdc_tile1, cvar_qdc_tile2, cvar_qdc_tile3, cvar_qdc_tile4;
float keep_bit(vec3 a, vec3 b, vec3 c, vec3 d, vec2 p)
{
	vec2 g = floor((p - cvar_qdc_keep_at.xy) / 64.0);
	if (g.x < 0.0 || g.y < 0.0 || g.x > 23.0 || g.y > 11.0)
		return 0.0;
	vec3 m = (g.y < 3.0) ? a : ((g.y < 6.0) ? b : ((g.y < 9.0) ? c : d));
	float n = mod(g.y, 3.0), w = (n < 0.5) ? m.x : ((n < 1.5) ? m.y : m.z);
	return mod(floor(w / floor(exp2(g.x) + 0.5)), 2.0);
}
float kept(vec2 p)
{
	return 2.0 * keep_bit(cvar_qdc_keep1, cvar_qdc_keep2, cvar_qdc_keep3, cvar_qdc_keep4, p)
		+ keep_bit(cvar_qdc_tile1, cvar_qdc_tile2, cvar_qdc_tile3, cvar_qdc_tile4, p);
}
float stays(vec2 p)
{
	if (cvar_qdc_keep_at.z < 0.5)
		return 1.0;
	float k = kept(p);
	if (k > 0.5)
		return k;
	k = max(max(kept(p + vec2(30.0, 0.0)), kept(p - vec2(30.0, 0.0))), max(kept(p + vec2(0.0, 30.0)), kept(p - vec2(0.0, 30.0))));
	return (k > 1.5) ? 3.0 : k;
}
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
void main ()
{
	float room = seen_room();
	if (room <= 0.0)
		discard;
	if (cut.y > cut.z && cvar_qdc_cut_ahead > 0.0)
	{
		float seen = smoothstep(-48.0, 26.0, cut.x);
		seen *= seen;
		float off = length(vec2(cut.w, (cut.y - 24.0 + cut.x * 1.19) * 0.7));
		if (cut_floor > 0.5)
			seen = (cut.x > 40.0) ? 1.0 : mix(0.36, 1.0, smoothstep(32.0, 66.0, off));
		if (cut_floor > 1.5)
			seen = mix(mix(0.2, 1.0, smoothstep(52.0, 118.0, off)), 1.0, smoothstep(-4.0, 20.0, cut.x));
		if (seen < 1.0 && where.z > 0.5 && (cut_floor < 0.5 || cut_floor > 1.5))
		{
			float k = stays(where.xy);
			if (k > 2.5)
				seen = 1.0;
			else if (k > 1.5)
				seen = mix(mix(0.2, 1.0, smoothstep(52.0, 118.0, off)), 1.0, smoothstep(-4.0, 20.0, cut.x));
			// Beside it is not behind it: the hero has to be in line with this tile
			if (k > 1.5 && k < 2.5)
			{
				float hero = mod(where.x - cvar_qdc_keep_at.x, 64.0) - cut.w;
				seen = mix(seen, 1.0, smoothstep(2.0, 14.0, max(-hero, hero - 64.0)));
			}
		}
		if (seen < 1.0 && seen <= fract(52.9829189 * fract(dot(floor(gl_FragCoord.xy), vec2(0.06711056, 0.00583715)))))
			discard;
	}
#ifdef ORTHO
	float colorscale = 1.0;
#else
	float colorscale = max(1.0 - (dot(lightvector, lightvector)/(l_lightradius*l_lightradius)), 0.0);
#endif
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
	vec3 bumps = normalize(vec3(texture2D(s_normalmap, tcbase)) - 0.5);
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
		#else
			//we still do bumpmapping even without bumps to ensure colours are always sane. light.exe does it too.
			vec3 up = vec3(0.0, 0.0, 1.0);
			if (cvar_qdc_relief > 0.0)
				up = normalize(vec3(relief(tcbase, bases.rgb) * 3.2 * cvar_qdc_relief, 1.0));
			diff = bases.rgb * (l_lightcolourscale.x + l_lightcolourscale.y * max(dot(up, nl), 0.0));
			// A wet glint, where the stone is smooth and bright
			diff += bases.rgb * (0.9 * cvar_qdc_relief * pow(max(dot(normalize(normalize(to_eye) + nl), up), 0.0), 24.0));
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

