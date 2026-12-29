// Water that goes somewhere, plainly: until qdc_water.shader has something better to say about it.

water_fall
{
	surfaceparm noshadows
	{
		map $diffuse
		tcmod scroll 0 -0.9
	}
	{
		map $lightmap
		blendfunc filter
	}
}
