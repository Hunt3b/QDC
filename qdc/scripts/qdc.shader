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
