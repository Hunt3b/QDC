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
