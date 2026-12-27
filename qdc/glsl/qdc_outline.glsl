!!ver 100 450
!!samps pic=0

// Only the edge of what is in the picture: monsters behind walls, drawn white on black
// into a picture as large as the screen (src/csqc/signs.qc). A pixel just outside one
// is coloured, everything else is left alone.
// The vertex colour is the colour of the line; its alpha is how wide it is, in tens of pixels.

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
	float in_it = texture2D(s_pic, tc).r, near = 0.0, far = 0.0;
	for (int i = 0; i < 12; i++)
	{
		vec2 d = vec2(cos(float(i) * 0.5236), sin(float(i) * 0.5236)) * px;
		near = max(near, texture2D(s_pic, tc + d * 0.55).r);
		far = max(far, texture2D(s_pic, tc + d).r);
	}
	if (in_it > 0.02 || far < 0.02)
		discard;
	gl_FragColor = vec4(vc.rgb, near * 0.55 + far * 0.4);
}
#endif
