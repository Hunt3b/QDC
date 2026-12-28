// The title screen (src/csqc/title.qc)

// Sky, moon and the far side of the water, painted
qdc_night
{
	cull disable
	nopicmip
	{
		clampmap title/night.tga
		rgbgen vertex
	}
}

// Light that hangs in the air: round lamps, fireflies, the moon
qdc_halo
{
	cull disable
	nopicmip
	{
		clampmap title/halo.tga
		blendfunc add
		rgbgen vertex
		alphagen vertex
	}
}

// The water: a mirror with a slow swell on it (glsl/qdc_mirror.glsl)
*tit_water
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	{
		program qdc_mirror
		map $reflection
	}
}
