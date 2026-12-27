// worth.qc
string Gfx(string n) { return strcat("gfx/qdc/", n, ".tga"); }

// Is it any good? One picture says so everywhere: on the floor, in the pack, in the
// shop. The server works it out (Inv_Worth) and puts it on the first line of the
// comparison:   @ which how-much attack defence
enum { WORTH_NONE, WORTH_BETTER, WORTH_WORSE, WORTH_SAME, WORTH_CLASS };
float cmp_worth, cmp_pct, cmp_att, cmp_def;
string Cmp_Read(string s)       // returns the lines after it
{
	cmp_worth = cmp_pct = cmp_att = cmp_def = 0;
	if (substring(s, 0, 1) != "@")
		return s;
	float at = strstrofs(s, "\n");
	string rest = substring(s, at + 1, -1);
	tokenizebyseparator(substring(s, 0, at), " ");
	cmp_worth = stof(argv(1));
	cmp_pct = stof(argv(2));
	cmp_att = stof(argv(3));
	cmp_def = stof(argv(4));
	return rest;
}

vector Worth_Color(float w)
{
	switch (w)
	{
	case WORTH_BETTER: return '0.3 1 0.35';
	case WORTH_WORSE: return '1 0.33 0.25';
	case WORTH_SAME: return '0.95 0.88 0.55';
	}
	return '0.6 0.6 0.6';
}
string Worth_Pic(float w)
{
	switch (w)
	{
	case WORTH_BETTER: return "gfx/qdc/ic_up.tga";
	case WORTH_WORSE: return "gfx/qdc/ic_down.tga";
	case WORTH_SAME: return "gfx/qdc/ic_same.tga";
	}
	return "gfx/qdc/ic_no.tga";
}
string Signed(float v) { return strcat((v > 0) ? "+" : "", ftos(v), "%"); }
