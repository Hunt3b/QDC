// fishing.qc
// The float, the line to it, and the game of getting the fish out (src/ssqc/fishing.qc).
// Click when the float goes under. Then hold the button to pull, let go to give line, and
// keep the mark on the fish: when the bar below is full, it is yours.

.float fs_who, fs_state, fs_fight, fs_since;
.vector fs_tip;
entity fish_mine;                 // our own float, if we are fishing
float fish_hold;                  // the button is down
float fish_pull, fish_speed;      // where our mark is, 0 to 1, and how fast it moves
float fish_at, fish_to, fish_turn;     // where the fish is, where it is going, and until when
float fish_done, fish_told;       // how tired it is; we have said how it went
float fish_first;                 // when we began: the help shows for a while

#define FISH_HALF 0.115           // how much of the bar the mark covers, either side

void Fish_Tell(float n) { localcmd(sprintf("cmd qdc_fish %g\n", n)); }

float Fish_On() { return fish_mine != world; }

// They would rather walk
float fish_left;
void Fish_Leave()
{
	if (time < fish_first + 0.6 || time < fish_left)
		return;
	fish_left = time + 0.4;
	Fish_Tell(5);
}

void Fish_Line(vector a, vector b, vector rgb, float alpha)
{
	// It hangs a little
	float i;
	vector was = a, p, side = normalize(crossproduct(b - a, cam_origin - a)) * 0.45;
	for (i = 1; i <= 8; i++)
	{
		float k = i / 8;
		p = a + (b - a) * k - [0, 0, 14 * k * (1 - k) * ((self.fs_state == FISH_REEL) ? 0 : 4)];
		R_BeginPolygon("qdc_flat", 0);
		R_PolygonVertex(was - side, '0 0 0', rgb, alpha);
		R_PolygonVertex(was + side, '0 0 0', rgb, alpha);
		R_PolygonVertex(p + side, '0 0 0', rgb, alpha);
		R_PolygonVertex(p - side, '0 0 0', rgb, alpha);
		R_EndPolygon();
		was = p;
	}
}

float Fish_Predraw()
{
	float t = time - self.fs_since;
	vector o = self.base_org;
	o_z += sin(time * 1.9 + o_x) * 0.9;
	self.angles = [sin(time * 1.3) * 7, 0, cos(time * 1.6) * 7];
	if (self.fs_state == FISH_NIBBLE)
	{
		o_z -= fabs(sin(t * 14)) * 4;
		self.angles_x += sin(t * 30) * 12;
	}
	else if (self.fs_state == FISH_BITE)
		o_z -= min(17, t * 110) + sin(t * 22) * 1.5;
	else if (self.fs_state == FISH_REEL)
	{
		float k = (self == fish_mine) ? fish_at * 2 - 1 : sin(time * 1.7) * 0.7;
		o += [k * 34, sin(time * 2.3) * 14, -7 + sin(time * 9) * 2];
	}
	if (self.fs_state != FISH_REST)
	{
		setorigin(self, o);
		addentity(self);
		// Rings on the water: slow ones, and quick ones when there is something at it
		float busy = (self.fs_state != FISH_WAIT), i;
		for (i = 0; i < 2; i++)
		{
			float r = (time * (busy ? 1.6 : 0.4) + i * 0.5) % 1;
			Flat_Ring([o_x, o_y, self.base_org_z - 1], 5 + r * (busy ? 26 : 14), 6.5 + r * (busy ? 28 : 15), '0.75 0.95 1', (1 - r) * (busy ? 0.7 : 0.35), (1 - r) * (busy ? 0.7 : 0.35));
		}
		Fish_Line(self.fs_tip, o + '0 0 16', '0.8 0.82 0.78', 0.75);
	}
	return PREDRAW_NEXT;
}

void Fish_Gone()
{
	if (self == fish_mine)
		fish_mine = world;
}

void Fish_Update(float isnew)
{
	float was = self.fs_state;
	self.fs_who = readbyte();
	self.fs_state = readbyte();
	self.fs_fight = readbyte();
	self.base_org_x = readcoord();
	self.base_org_y = readcoord();
	self.base_org_z = readcoord();
	self.fs_tip_x = readcoord();
	self.fs_tip_y = readcoord();
	self.fs_tip_z = readcoord();
	if (isnew)
	{
		self.classname = "float";
		setmodel(self, "progs/qdc_bobber.mdl");
		self.drawmask = MASK_QDC;
		self.predraw = Fish_Predraw;
		self.effects = EF_NOSHADOW;
		self.scale = 1.7;
		self.drawflags = 6;
		self.abslight = 0.8;
		if (self.fs_who == player_localentnum)
		{
			fish_mine = self;
			fish_first = time;
			fish_hold = FALSE;
			talk_open = FALSE;
			has_dest = FALSE;
			lock_ent = 0;
		}
	}
	if (isnew || was != self.fs_state)
	{
		self.fs_since = time;
		if (self == fish_mine)
		{
			fish_told = FALSE;
			if (self.fs_state == FISH_REEL)
			{
				fish_pull = fish_at = fish_to = 0.3;
				fish_speed = 0;
				fish_done = 0.3;
				fish_turn = time + 0.8;
			}
		}
	}
}

// The button went down. TRUE if it was for the rod.
float Fish_Click()
{
	if (!Fish_On())
		return FALSE;
	fish_hold = TRUE;
	if (fish_told)
		return TRUE;
	if (fish_mine.fs_state == FISH_BITE)
	{
		fish_told = TRUE;
		Fish_Tell(1);
	}
	else if ((fish_mine.fs_state == FISH_WAIT || fish_mine.fs_state == FISH_NIBBLE) && time > fish_first + 0.7 && time > fish_mine.fs_since + 0.25)
	{
		fish_told = TRUE;
		Fish_Tell(4);
	}
	return TRUE;
}

// Any key. TRUE if it was for the rod.
float Fish_Key(float k, float act)
{
	if (!Fish_On())
		return FALSE;
	if (k == K_SPACE)
		return Fish_Click();
	if (k == K_ESCAPE || k == K_MOUSE2 || act == ACT_ASK)
	{
		Fish_Tell(5);
		return TRUE;
	}
	return FALSE;
}

// The fish swims about, and our mark follows the button
void Fish_Play()
{
	float dt = min(frametime, 0.05), hard = fish_mine.fs_fight;
	if (time > fish_turn)
	{
		fish_to = 0.06 + random() * 0.88;
		if (!hard)
			fish_to = 0.3 + random() * 0.4;
		fish_turn = time + (1.7 - hard * 0.3) * (0.5 + random() * 0.8);
	}
	float go = fish_to - fish_at, most = (0.22 + hard * 0.13) * dt;
	fish_at += bound(-most, go * dt * 4, most);
	fish_speed += (fish_hold ? 1.5 : -1.35) * dt;
	fish_speed *= 1 - 1.6 * dt;
	fish_pull += fish_speed * dt;
	if (fish_pull < 0 || fish_pull > 1)
	{
		fish_pull = bound(0, fish_pull, 1);
		fish_speed *= -0.25;
	}
	if (fish_told)
		return;
	if (fabs(fish_pull - fish_at) < FISH_HALF)
		fish_done += (0.36 - hard * 0.045) * dt;
	else if (time > fish_mine.fs_since + 1.2)
		fish_done -= (0.08 + hard * 0.03) * dt;
	if (fish_done >= 1 || fish_done <= 0)
	{
		fish_told = TRUE;
		Fish_Tell((fish_done >= 1) ? 2 : 3);
	}
}

void Fish_Draw(float w, float h, float u)
{
	if (!Fish_On())
		return;
	float wide = 190 * u, st = fish_mine.fs_state, fs = 7.4 * u;
	vector p = [(w - wide) / 2, h * 0.17, 0];           // up here, clear of the float and of what is said below
	string s = "", stop = strcat("Walk off or press ", Key_For(ACT_ASK), " to stop");
	if (st == FISH_REEL)
	{
		Fish_Play();
		drawfill(p - [2 * u, 2 * u, 0], [wide + 4 * u, 24 * u, 0], '0 0 0', 0.7, 0);
		drawfill(p, [wide, 12 * u, 0], '0.07 0.16 0.2', 0.95, 0);
		float on = fabs(fish_pull - fish_at) < FISH_HALF, x0 = max(0, fish_pull - FISH_HALF), x1 = min(1, fish_pull + FISH_HALF);
		drawfill(p + [wide * x0, 0, 0], [wide * (x1 - x0), 12 * u, 0], on ? '0.35 0.75 0.3' : '0.75 0.5 0.2', 0.75, 0);
		// the fish: a body and a tail, facing the way it is going
		vector f = p + [wide * fish_at, 6 * u, 0];
		float way = (fish_to > fish_at) ? 1 : -1;
		drawfill(f - [4.5 * u, 2.2 * u, 0], [9 * u, 4.4 * u, 0], '0.85 0.92 0.95', 1, 0);
		drawfill(f - [(way > 0) ? 7.5 * u : -4.5 * u, 3.4 * u, 0], [3 * u, 6.8 * u, 0], '0.6 0.72 0.78', 1, 0);
		drawfill(f + [way * 2.6 * u - 0.6 * u, -1.2 * u, 0], [1.2 * u, 1.2 * u, 0], '0 0 0', 1, 0);
		drawfill(p + [0, 15 * u, 0], [wide, 4 * u, 0], '0.12 0.1 0.08', 0.95, 0);
		drawfill(p + [0, 15 * u, 0], [wide * bound(0, fish_done, 1), 4 * u, 0], (fish_done < 0.2) ? '0.8 0.2 0.1' : '0.95 0.75 0.3', 1, 0);
		s = "Hold the left button to pull right, let go to drift left. Stay on the fish!";
	}
	else if (st == FISH_BITE)
	{
		if (!fish_told)
		{
			fs = 15 * u;
			Text_Draw([(w - Text_Width("NOW! CLICK!", FALSE, [fs, fs, 0])) / 2, p_y - 4 * u, 0], "NOW! CLICK!", [fs, fs, 0], '1 0.85 0.3', 1, 0);
		}
		return;
	}
	else if (st == FISH_WAIT || st == FISH_NIBBLE)
		s = "Watch the float. Click when it goes right under, not when it bobs";
	if (s != "")
		Text_Draw([(w - Text_Width(s, FALSE, [fs, fs, 0])) / 2, p_y + 25 * u, 0], s, [fs, fs, 0], '1 0.95 0.85', 1, 0);
	fs = 6 * u;
	Text_Draw([(w - Text_Width(stop, FALSE, [fs, fs, 0])) / 2, p_y + 34 * u, 0], stop, [fs, fs, 0], '0.75 0.68 0.56', 0.9, 0);
}
