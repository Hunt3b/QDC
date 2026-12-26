// music.qc
// Background music, made by tools/make_music.py. Every level has a track of
// its own, the town's tune turns into something else outside the walls, and
// a boss gets guitars the moment it wakes. One track fades out before the
// next begins; for a boss that takes no time at all.
// Volume is a slider on the settings screen (qdc_music).

var float autocvar_qdc_music = 0.7;
string music_now;
float music_fade;           // 1 = full volume
float music_since;          // when the wanted track last changed
string music_want;

void Music_Update()
{
	if (!getstatf(STAT_QDC_MAXHP))
		return;             // stats haven't arrived yet
	float lv = getstatf(STAT_QDC_LEVEL), isboss = (getstatf(STAT_QDC_BOSSHP) > 0);
	string want = isboss ? ((lv == 4) ? "qdc_boss4" : ((lv == PLACE_WOODS) ? "qdc_boss5" : ((lv == PLACE_FAR) ? "qdc_boss6" : ((lv == PLACE_FELL) ? "qdc_boss7" : "qdc_boss")))) : ((lv >= PLACE_FELL) ? "qdc_fell" : (Place_Cave(lv) ? "qdc_caves" : ((lv == PLACE_WOODS) ? "qdc_woods" : (lv == PLACE_FAR) ? "qdc_far" : ((lv == PLACE_MARROW) ? "qdc_marrow" : (lv ? strcat("qdc_e", ftos(lv)) : ((getstatf(STAT_QDC_INVILLAGE) == 2) ? "qdc_wilds" : "qdc_village"))))));
	if (want != music_want)
	{
		music_want = strzone(want);
		music_since = time;
	}
	// Out of the gate and straight back in shouldn't restart anything.
	float settled = (isboss || !music_now || time - music_since > 0.8 || time < music_since);
	if (music_want != music_now && settled)
	{
		music_fade -= frametime / (isboss ? 0.25 : 1.6);
		if (music_fade <= 0 || !music_now)
		{
			music_now = music_want;
			localcmd(strcat("music ", music_now, "\n"));
			music_fade = isboss ? 1 : 0.05;
		}
	}
	else
		music_fade += frametime / 1.6;
	music_fade = bound(0, music_fade, 1);
	float vol = autocvar_qdc_music * music_fade;
	if (fabs(cvar("musicvolume") - vol) > 0.004)
		cvar_set("musicvolume", ftos(vol));
}
