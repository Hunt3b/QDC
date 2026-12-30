!!ver 100 450
!!samps pic=0

// Only the edge of what is in the picture: monsters behind walls (red) and heroes
// behind anything (green), drawn on black into a picture as large as the screen (src/csqc/signs.qc). A pixel just outside one
// is coloured, everything else is left alone.
// The vertex colour's alpha is how wide it is, in tens of pixels.

#include "sys/defs.h"

varying vec2 tc;
varying vec4 vc;

#ifdef VERTEX_SHADER
void main()
{
	tc = v_texcoord;
	vc = v_colour;
	gl_Position = ftetransform();
}
#endif

#ifdef FRAGMENT_SHADER
void main()
{
	// The picture has a pixel for each pixel of the screen
	vec2 px = vec2(dFdx(tc.x), dFdy(tc.y)) * vc.a * 10.0;
	vec2 in_it = texture2D(s_pic, tc).rg, near = vec2(0.0), far = vec2(0.0);
	for (int i = 0; i < 12; i++)
	{
		vec2 d = vec2(cos(float(i) * 0.5236), sin(float(i) * 0.5236)) * px;
		near = max(near, texture2D(s_pic, tc + d * 0.55).rg);
		far = max(far, texture2D(s_pic, tc + d).rg);
	}
	// Red for monsters, green for heroes, and where the two meet the hero's goes first
	bool hero = far.g > 0.02;
	if (max(in_it.r, in_it.g) > 0.02 || max(far.r, far.g) < 0.02)
		discard;
	float n = hero ? near.g : near.r, f = hero ? far.g : far.r;
	gl_FragColor = vec4(hero ? vec3(0.2, 1.0, 0.35) : vec3(1.0, 0.13, 0.08), n * 0.55 + f * 0.4);
}
#endif
