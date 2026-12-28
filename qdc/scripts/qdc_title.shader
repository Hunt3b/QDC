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

// Dark things against the sky, four beats of the wing in a row
qdc_wings
{
	cull disable
	nopicmip
	{
		clampmap title/wings.tga
		blendfunc blend
		rgbgen vertex
		alphagen vertex
	}
}

// Rust, for the Q that is cut out of the player's own Quake
qdc_rust
{
	cull disable
	nopicmip
	nodepthtest
	{
		map title/rust.tga
		rgbgen vertex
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

// The shade under the choices: colour and strength from the corners alone
qdc_shade
{
	cull disable
	{
		map $whiteimage
		blendfunc blend
		rgbgen vertex
		alphagen vertex
	}
}
