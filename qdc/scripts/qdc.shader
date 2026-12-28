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
		if $qdc_sharp
			map sharp/ceil1.tga
		else
			map gfx/qdc/ceil1.tga
		endif
	}
}

qdc_ceil2
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil2.tga
		else
			map gfx/qdc/ceil2.tga
		endif
	}
}

qdc_ceil3
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil3.tga
		else
			map gfx/qdc/ceil3.tga
		endif
	}
}

qdc_ceil4
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil4.tga
		else
			map gfx/qdc/ceil4.tga
		endif
	}
}

qdc_rock1
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil1.tga
		else
			map gfx/qdc/ceil1.tga
		endif
	}
}

qdc_rock2
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil2.tga
		else
			map gfx/qdc/ceil2.tga
		endif
	}
}

qdc_rock3
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil3.tga
		else
			map gfx/qdc/ceil3.tga
		endif
	}
}

qdc_rock4
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil4.tga
		else
			map gfx/qdc/ceil4.tga
		endif
	}
}

qdc_ceil5
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil5.tga
		else
			map gfx/qdc/ceil5.tga
		endif
	}
}

qdc_rock5
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil5.tga
		else
			map gfx/qdc/ceil5.tga
		endif
	}
}

qdc_ceil6
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil6.tga
		else
			map gfx/qdc/ceil6.tga
		endif
	}
}

qdc_rock6
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil6.tga
		else
			map gfx/qdc/ceil6.tga
		endif
	}
}

qdc_ceil7
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil7.tga
		else
			map gfx/qdc/ceil7.tga
		endif
	}
}

qdc_rock7
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil7.tga
		else
			map gfx/qdc/ceil7.tga
		endif
	}
}

qdc_ceil12
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil8.tga
		else
			map gfx/qdc/ceil8.tga
		endif
	}
}

qdc_rock12
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil8.tga
		else
			map gfx/qdc/ceil8.tga
		endif
	}
}

qdc_ceil13
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil9.tga
		else
			map gfx/qdc/ceil9.tga
		endif
	}
}

qdc_rock13
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil9.tga
		else
			map gfx/qdc/ceil9.tga
		endif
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

qdc_ceil15
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil10.tga
		else
			map gfx/qdc/ceil10.tga
		endif
	}
}
qdc_rock15
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil10.tga
		else
			map gfx/qdc/ceil10.tga
		endif
	}
}
qdc_ceil16
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil10.tga
		else
			map gfx/qdc/ceil10.tga
		endif
	}
}
qdc_rock16
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil10.tga
		else
			map gfx/qdc/ceil10.tga
		endif
	}
}
qdc_ceil18
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil11.tga
		else
			map gfx/qdc/ceil11.tga
		endif
	}
}
qdc_rock18
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil11.tga
		else
			map gfx/qdc/ceil11.tga
		endif
	}
}
qdc_ceil19
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil12.tga
		else
			map gfx/qdc/ceil12.tga
		endif
	}
}
qdc_rock19
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil12.tga
		else
			map gfx/qdc/ceil12.tga
		endif
	}
}
qdc_ceil22
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil13.tga
		else
			map gfx/qdc/ceil13.tga
		endif
	}
}
qdc_rock22
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil13.tga
		else
			map gfx/qdc/ceil13.tga
		endif
	}
}
qdc_ceil24
{
	program qdc_ceil
	{
		if $qdc_sharp
			map sharp/ceil14.tga
		else
			map gfx/qdc/ceil14.tga
		endif
	}
}
qdc_rock24
{
	program qdc_rock
	{
		if $qdc_sharp
			map sharp/ceil14.tga
		else
			map gfx/qdc/ceil14.tga
		endif
	}
}
