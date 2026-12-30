// Water (glsl/qdc_water.glsl). What each number does is there.
//   qdc_watermode  1 = simple, 2 = with mirrors (src/csqc/water.qc sets it). A mirror costs
//                  the whole scene over again for every height there is water at, so keep
//                  that to one or two in a map, and use only *water_qdc in the levels that are
//                  made of small pieces.
//
// The empty "deformvertexes" does nothing you can see. A mirror makes the engine keep the
// corners of a surface at hand, and it falls over when a shader stops needing them in the
// middle of a map. This way it always does, whatever the setting is changed to.
//
//   *vil_marsh      lakes, pools and bogs in the open      *water_clints  clear water that stands
//   *water_run_n    a clear stream that runs north (_e, _s, _w the other ways), *marsh_run_n a
//                   dark one. Water that moves shows no more than the sky, so these cost little
//   *water_qdc      shallow water below ground, and in the well: never a mirror
//   water_fall      a waterfall: an upright sheet, not a volume. The texture's height is the
//                   height of the fall

*vil_marsh
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	sort blend
	deformvertexes wave 1000 sin 0 0 0 0      // (see above)
	if $qdc_watermode > 1
	{
		program qdc_water#MIRROR
		map $reflection
		blendfunc gl_one gl_one_minus_src_alpha
	}
	else
	{
		program qdc_water
		map $whiteimage
		blendfunc gl_one gl_one_minus_src_alpha
	}
	endif
}

*water_clints
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	sort blend
	deformvertexes wave 1000 sin 0 0 0 0      // (see above)
	if $qdc_watermode > 1
	{
		program qdc_water#MIRROR#CLEAR
		map $reflection
		blendfunc gl_one gl_one_minus_src_alpha
	}
	else
	{
		program qdc_water#CLEAR
		map $whiteimage
		blendfunc gl_one gl_one_minus_src_alpha
	}
	endif
}

*water_run_n
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	sort blend
	{
		program qdc_water#CLEAR#RUNX=0#RUNY=1
		map $whiteimage
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

*marsh_run_n
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	sort blend
	{
		program qdc_water#RUNX=0#RUNY=1
		map $whiteimage
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

*water_run_e
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	sort blend
	{
		program qdc_water#CLEAR#RUNX=1#RUNY=0
		map $whiteimage
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

*marsh_run_e
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	sort blend
	{
		program qdc_water#RUNX=1#RUNY=0
		map $whiteimage
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

*water_run_s
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	sort blend
	{
		program qdc_water#CLEAR#RUNX=0#RUNY=-1
		map $whiteimage
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

*marsh_run_s
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	sort blend
	{
		program qdc_water#RUNX=0#RUNY=-1
		map $whiteimage
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

*water_run_w
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	sort blend
	{
		program qdc_water#CLEAR#RUNX=-1#RUNY=0
		map $whiteimage
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

*marsh_run_w
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	sort blend
	{
		program qdc_water#RUNX=-1#RUNY=0
		map $whiteimage
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

*water_qdc
{
	surfaceparm nodlight
	surfaceparm nomarks
	surfaceparm nolightmap
	sort blend
	{
		program qdc_water#BELOW
		map $whiteimage
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

water_fall
{
	cull disable
	surfaceparm nodlight
	surfaceparm nomarks
	{
		program qdc_fall
		map $diffuse
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

// the same, of something hotter
lava_fall
{
	cull disable
	surfaceparm nodlight
	surfaceparm nomarks
	{
		program qdc_fall#LAVA
		map $diffuse
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

// what comes down the walls of the Flesh Temple, and of the Hollow Star
blood_fall
{
	cull disable
	surfaceparm nodlight
	surfaceparm nomarks
	{
		program qdc_fall#BLOOD
		map $diffuse
		blendfunc gl_one gl_one_minus_src_alpha
	}
}

void_fall
{
	cull disable
	surfaceparm nodlight
	surfaceparm nomarks
	{
		program qdc_fall#VOID
		map $diffuse
		blendfunc gl_one gl_one_minus_src_alpha
	}
}
