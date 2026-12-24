// Every wall and floor (glsl/defaultwall.glsl). The rooms themselves throw no
// shadows: only what stands in them does.
defaultwall
{
	surfaceparm noshadows
	program defaultwall
	{
		map $diffuse
	}
}
