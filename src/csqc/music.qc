// music.qc
// Background music, made by tools/make_music.py. Every level has a track of
// its own, and the boss takes over while it is awake.
// Volume is a slider on the settings screen (qdc_music).

var float autocvar_qdc_music = 0.7;
string music_now;

void Music_Update()
{
	if (cvar("musicvolume") != autocvar_qdc_music)
		cvar_set("musicvolume", ftos(autocvar_qdc_music));
	float lv = getstatf(STAT_QDC_LEVEL);
	if (!getstatf(STAT_QDC_MAXHP))
		return;             // stats haven't arrived yet
	string want = (getstatf(STAT_QDC_BOSSHP) > 0) ? "qdc_boss" : (lv ? strcat("qdc_e", ftos(lv)) : "qdc_village");
	if (want == music_now)
		return;
	music_now = strzone(want);
	localcmd(strcat("music ", want, "\n"));
}
