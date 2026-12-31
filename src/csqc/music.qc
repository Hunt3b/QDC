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

string Music_Boss(float lv)
{
	if (lv == 4) return "qdc_boss4";
	if (lv == PLACE_WOODS) return "qdc_boss5";
	if (lv == PLACE_FAR) return "qdc_boss6";
	if (lv == PLACE_FELL) return "qdc_boss7";
	if (lv == PLACE_LARDER) return "qdc_boss8";
	if (lv == PLACE_ROOST) return "qdc_boss9";
	if (lv == PLACE_ASK) return "qdc_boss10";
	if (lv == PLACE_MINE) return "qdc_boss11";
	if (lv == PLACE_PANS) return "qdc_boss12";
	if (lv == PLACE_TOWER) return "qdc_boss13";
	return "qdc_boss";
}

string Music_Place(float lv)
{
	if (getstatf(STAT_QDC_TAVERN)) return (getstatf(STAT_QDC_TAVERN) == 2) ? "qdc_brawl" : "qdc_tavern";
	if (lv == 0) return (getstatf(STAT_QDC_INVILLAGE) == 2) ? "qdc_wilds" : "qdc_village";
	if (lv == PLACE_SLIP) return "qdc_e1";
	if (lv == PLACE_TOWER) return "qdc_vambrace";
	if (Place_North(lv)) return "qdc_rime";
	if (lv == PLACE_UNDER || lv == PLACE_HALLS) return "qdc_vambrace";
	if (Place_Burnt(lv)) return "qdc_ash";
	if (lv == PLACE_ASK) return "qdc_far";
	if (lv == PLACE_MINE) return "qdc_mine";
	if (lv == PLACE_CLINTS) return "qdc_clints";
	if (lv == PLACE_GRIKE) return "qdc_caves";
	if (lv == PLACE_PANS || lv == PLACE_SALT) return "qdc_pans";
	if (lv >= PLACE_FELL) return "qdc_fell";
	if (lv == PLACE_WOODS) return "qdc_woods";
	if (lv == PLACE_FAR) return "qdc_far";
	if (lv == PLACE_MARROW) return "qdc_marrow";
	return Place_Cave(lv) ? "qdc_caves" : strcat("qdc_e", ftos(lv));
}

void Music_Update()
{
	if (!getstatf(STAT_QDC_MAXHP))
		return;             // stats haven't arrived yet
	float lv = getstatf(STAT_QDC_LEVEL), isboss = (getstatf(STAT_QDC_BOSSHP) > 0);
	string want = isboss ? Music_Boss(lv) : Music_Place(lv);
	if (want != music_want)
	{
		music_want = strzone(want);
		music_since = time;
	}
	// Out of the gate and straight back in shouldn't restart anything.
	float fight = (want == "qdc_brawl" || music_now == "qdc_brawl");       // (the bard doesn't wait either)
	float settled = (isboss || fight || !music_now || time - music_since > 0.8 || time < music_since);
	if (music_want != music_now && settled)
	{
		music_fade -= frametime / ((isboss || fight) ? 0.25 : 1.6);
		if (music_fade <= 0 || !music_now)
		{
			music_now = music_want;
			localcmd(strcat("music ", music_now, "\n"));
			music_fade = (isboss || fight) ? 1 : 0.05;
		}
	}
	else
		music_fade += frametime / 1.6;
	music_fade = bound(0, music_fade, 1);
	float sung = Bard_Update(isboss), vol = autocvar_qdc_music * music_fade;
	Air_Update(music_now, vol * sung);
	vol *= 1 - 0.93 * sung;
	if (fabs(cvar("musicvolume") - vol) > 0.004)
		cvar_set("musicvolume", ftos(vol));
}
