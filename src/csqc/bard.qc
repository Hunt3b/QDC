// bard.qc
// The songs of the Prince of Mirkwood (ssqc/prince.qc). The server says who sings, what, and since
// when; it is played here, from him, and from the word he has got to. (The server could
// play it itself, but it can't start a sound more than half a minute in.)

#define BARD_FAR 1150        // he can be heard from here
#define BARD_ATTN 0.87       // (the engine's: silent at 1000 / this)
#define BARD_CHAN 5

entity bard;                 // stands where he does
float bard_on;
float bard_song;             // which one (shared/songs.qc)
float bard_look;
float bard_near;             // 0 to 1: how much the music makes room for him

void Bard_Stop()
{
	if (bard_on)
		sound(bard, BARD_CHAN, "qdc/hush.ogg", 0.1, BARD_ATTN);      // (one sound to a channel)
	bard_on = FALSE;
}

// Every frame, from music.qc. How far the music is to be turned down.
float Bard_Update(float isboss)
{
	float who = getstatf(STAT_QDC_BARD), song = floor(who / 65536), n, at = time - getstatf(STAT_QDC_BARDSINCE), want = 0;
	if (!bard)
	{
		for (n = 0; n < BARD_SONGS; n++)
			precache_sound(Bard_File(n));
		precache_sound("qdc/hush.ogg");
		bard = spawn();
	}
	who -= song * 65536;
	if (song != bard_song)
		Bard_Stop();
	bard_song = song;
	if (who && (float)getentity(who, GE_ACTIVE) && at >= 0 && at < Bard_Long(song) - 0.3)
	{
		vector o = (vector)getentity(who, GE_ORIGIN);
		float far = vlen(o - player_org);
		setorigin(bard, o + '0 0 24');
		if (far > BARD_FAR + 150)
			Bard_Stop();
		else if (far < BARD_FAR && (!bard_on || time > bard_look))
		{
			// A slow computer falls behind the song. A little doesn't matter.
			if (!bard_on || fabs(getsoundtime(bard, BARD_CHAN) - at) > 1.5)
				sound(bard, BARD_CHAN, Bard_File(song), 1, BARD_ATTN, 100, SOUNDFLAG_FOLLOW, at);
			bard_on = TRUE;
			bard_look = time + 2;
		}
		if (bard_on && !isboss)
			want = bound(0, 1.3 - far / 850, 1);
	}
	else
		Bard_Stop();
	bard_near += bound(-frametime, want - bard_near, frametime);
	return bard_near;
}
