// The smear of light behind a fast weapon (csqc/heroes.qc)
qdc_trail
{
	cull disable
	{
		map $whiteimage
		blendfunc add
		rgbgen vertex
		alphagen vertex
	}
}

// Ceilings, in first person only (csqc/ceiling.qc)
qdc_ceil1
{
	program qdc_ceil
	{
		map gfx/qdc/ceil1.tga
	}
}

qdc_ceil2
{
	program qdc_ceil
	{
		map gfx/qdc/ceil2.tga
	}
}

qdc_ceil3
{
	program qdc_ceil
	{
		map gfx/qdc/ceil3.tga
	}
}

qdc_ceil4
{
	program qdc_ceil
	{
		map gfx/qdc/ceil4.tga
	}
}

qdc_rock1
{
	program qdc_rock
	{
		map gfx/qdc/ceil1.tga
	}
}

qdc_rock2
{
	program qdc_rock
	{
		map gfx/qdc/ceil2.tga
	}
}

qdc_rock3
{
	program qdc_rock
	{
		map gfx/qdc/ceil3.tga
	}
}

qdc_rock4
{
	program qdc_rock
	{
		map gfx/qdc/ceil4.tga
	}
}

qdc_ceil5
{
	program qdc_ceil
	{
		map gfx/qdc/ceil5.tga
	}
}

qdc_rock5
{
	program qdc_rock
	{
		map gfx/qdc/ceil5.tga
	}
}

qdc_ceil6
{
	program qdc_ceil
	{
		map gfx/qdc/ceil6.tga
	}
}

qdc_rock6
{
	program qdc_rock
	{
		map gfx/qdc/ceil6.tga
	}
}

qdc_ceil7
{
	program qdc_ceil
	{
		map gfx/qdc/ceil7.tga
	}
}

qdc_rock7
{
	program qdc_rock
	{
		map gfx/qdc/ceil7.tga
	}
}

// Sheets of ground mist (csqc/fog.qc)
qdc_mist
{
	cull disable
	nopicmip
	{
		map gfx/qdc/mist.tga
		blendfunc blend
		rgbgen vertex
		alphagen vertex
	}
}


// The whole picture, on its way to the screen (csqc/effects.qc)
qdc_scene
{
	program qdc_scene
	affine
	{
		map $sourcecolour
		nodepthtest
	}
	{
		map $sourcedepth
		nodepthtest
	}
}
