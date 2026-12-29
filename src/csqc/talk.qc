// talk.qc
// Talking to people. Nobody speaks until they are spoken to: click on somebody (your hero
// walks up to them), or stand by them and press X. Some only say a line, over their heads
// (speech.qc). Those who know more get this window. What they can be asked is in lore.qc;
// what is on their mind today comes from the server (Folk_Address in ssqc/town.qc), which
// also keeps them standing still meanwhile.

#define TALK_WHO 64          // how many different people there is room for
#define TALK_BYE 99
#define TALK_ELSE 98
#define TALK_WORK 97         // something about work: ssqc/quests.qc says what
#define TALK_DEAL 80         // and up: something they have for you, for a price (ssqc/tavern.qc)
float talk_who;              // whom the window is about: Folk_Who in ssqc/town.qc
float talk_said;             // which answer is showing, -1 = the greeting, TALK_ELSE = what is on their mind
string talk_words;           // which is this
string talk_work;            // what you can say about work, "" = nothing
string talk_deals;           // what they have for you, with "|" between, "" = nothing
float talk_since, talk_began;
float talk_hover;            // the question under the cursor, or TALK_BYE or TALK_ELSE, -1 = none
float talk_top;              // where the window begins
float talk_n, talk_ask[9];   // the questions on show
float talk_asked[TALK_WHO];  // what has been asked of whom, a bit for each question
float talk_met[TALK_WHO];    // we have spoken to them before
vector talk_pos, talk_size;

float Talk_Near() { return getstatf(STAT_QDC_TALK) % 64; }

void Talk_Close()
{
	if (!talk_open)
		return;
	talk_open = FALSE;
	localcmd("cmd qdc_talk 0\n");
}

// They answer. A stranger says hello first; after that they say what is on their mind.
void Talk_Read()
{
	float who = readbyte() % TALK_WHO, more = readbyte();
	string s = readstring();
	talk_words = strzone(s);
	s = readstring();
	talk_work = (s == "") ? "" : strzone(s);
	s = readstring();
	talk_deals = (s == "") ? "" : strzone(s);
	if (more && (!talk_open || who != talk_who))
		return;
	if (!talk_open || who != talk_who)
		talk_began = time;
	talk_open = TRUE;
	inv_open = set_open = sk_open = sheet_open = FALSE;
	talk_who = who;
	talk_said = (more || talk_met[who]) ? TALK_ELSE : -1;
	talk_met[who] = TRUE;
	talk_since = time;
	has_dest = FALSE;
}

void Talk_Pick(float i)
{
	if (i < 0 || i >= talk_n)
		return;
	talk_said = talk_ask[i];
	talk_since = time;
	talk_asked[talk_who] |= pow(2, talk_said);
	localsound("misc/menu1.wav", 0, 0.5);
}

// X, a number, or escape. TRUE if it was for us.
float Talk_Key(float k, float act)
{
	if (act == ACT_ASK)
	{
		if (talk_open)
			Talk_Close();
		else
			localcmd("cmd qdc_talk 1\n");
		return TRUE;
	}
	if (!talk_open)
		return FALSE;
	if (k == K_ESCAPE)
	{
		Talk_Close();
		return TRUE;
	}
	if (k >= '1' && k <= '9')
	{
		Talk_Pick(k - '1');
		return TRUE;
	}
	if (act == ACT_INV || act == ACT_SKILLS || act == ACT_SETTINGS)
		Talk_Close();
	return FALSE;
}

float Talk_Click(float button)
{
	if (!talk_open)
		return FALSE;            // (a click on somebody is a click on the world: input.qc)
	if (!Inv_CursorIn(talk_pos, talk_size))
	{
		Talk_Close();
		return FALSE;
	}
	if (button == 1 && talk_hover == TALK_BYE)
		Talk_Close();
	else if (button == 1 && talk_hover == TALK_ELSE)
		localcmd("cmd qdc_talk 2\n");
	else if (button == 1 && talk_hover == TALK_WORK)
	{
		localsound("misc/menu1.wav", 0, 0.5);
		localcmd("cmd qdc_talk 3\n");
	}
	else if (button == 1 && talk_hover >= TALK_DEAL)
	{
		localsound("misc/menu1.wav", 0, 0.5);
		localcmd(sprintf("cmd qdc_talk %g\n", 10 + talk_hover - TALK_DEAL));
	}
	else if (button == 1)
		Talk_Pick(talk_hover);
	return TRUE;
}

void Talk_Draw(float w, float h, float u)
{
	float i, all;
	talk_top = h;
	if (talk_open && ((Talk_Near() != talk_who && time > talk_began + 1) || inv_open || set_open || sk_open || sheet_open))
		Talk_Close();                // one of you walked off
	if (!talk_open)
		return;

	// What can be asked: some things only come up once others have
	talk_n = 0;
	for (i = 0; i < 9 && Lore_Ask(talk_who, i) != ""; i++)
	{
		all = Lore_After(talk_who, i);
		if (all < 0 || (talk_asked[talk_who] & pow(2, all)))
			talk_ask[talk_n++] = i;
	}

	float face = 42 * u, wide = 262 * u, fs = 6.2 * u, row = 8.8 * u, textw = wide - face - 24 * u;
	string s;
	if (talk_said == TALK_ELSE)
		s = talk_words;
	else
		s = (talk_said < 0) ? Lore_Greeting(talk_who) : Lore_Answer(talk_who, talk_said);
	// As high as what is said needs it (written once where nobody sees it, to measure it)
	float body = max(face, 14 * u + Hud_Wrap('-9000 0 0', s, fs, textw, '1 1 1'));
	float work = (talk_work != "") ? 1 : 0, deals = (talk_deals != "") ? tokenizebyseparator(talk_deals, "|") : 0, rows = talk_n + deals + work + 2;
	float high = body + 17 * u + rows * row;
	talk_size = [wide, high, 0];
	talk_pos = [(w - wide) / 2, h - high - 52 * u, 0];
	talk_top = talk_pos_y;
	drawfill(talk_pos + [3 * u, 4 * u, 0], talk_size, '0 0 0', 0.45, 0);
	drawfill(talk_pos, talk_size, '0.055 0.038 0.032', 0.95, 0);
	Frame_Draw(talk_pos, talk_size, u, 1);
	vector p = talk_pos + [7 * u, 7 * u, 0];
	Face_Draw(p, Lore_Face(talk_who), face, u, 1);
	p_x += face + 9 * u;
	Inv_Text(p, Lore_Name(talk_who), 7.4 * u, '1 0.75 0.35');
	drawfill(p + [0, 10 * u, 0], [textw, max(1, 0.6 * u), 0], '0.42 0.3 0.18', 0.9, 0);
	// The words come as they are spoken
	Hud_Wrap(p + [0, 13.5 * u, 0], substring(s, 0, (time - talk_since) * 70 + 1), fs, textw, '0.9 0.83 0.7');

	p = talk_pos + [7 * u, body + 12.5 * u, 0];
	drawfill(p - [0, 2.6 * u, 0], [wide - 14 * u, max(1, 0.6 * u), 0], '0.42 0.3 0.18', 0.6, 0);
	talk_hover = -1;
	for (i = 0; i < rows; i++)
	{
		// The questions, what they have for you, work if there is any, and then two that are always there
		float what = i;
		if (i >= talk_n)
			what = (i < talk_n + deals) ? TALK_DEAL + i - talk_n : (work && i == talk_n + deals) ? TALK_WORK : ((i == rows - 1) ? TALK_BYE : TALK_ELSE);
		float over = Inv_CursorIn(p, [wide - 14 * u, row, 0]);
		if (over)
		{
			talk_hover = what;
			drawfill(p, [wide - 14 * u, row, 0], '0.55 0.1 0.05', 0.45, 0);
		}
		vector c = '0.88 0.72 0.45';
		if (i < talk_n && (talk_asked[talk_who] & pow(2, talk_ask[i])))
			c = '0.56 0.48 0.38';               // you know that already
		if (what == TALK_WORK)
			c = '1 0.85 0.25' * (0.9 + 0.1 * sin(time * 4));
		else if (what >= TALK_DEAL && what < TALK_WORK)
			c = '0.95 0.78 0.3';
		if (over)
			c = '1 0.92 0.75';
		if (what == TALK_WORK)
			s = strcat("!  ", talk_work);
		else if (what >= TALK_DEAL && what < TALK_WORK)
		{
			tokenizebyseparator(talk_deals, "|");
			s = strcat("-  ", argv(what - TALK_DEAL));
		}
		else if (i < talk_n)
			s = strcat(ftos(i + 1), ". ", Lore_Ask(talk_who, talk_ask[i]));
		else
			s = (what == TALK_ELSE) ? "What else is on your mind?" : strcat(Key_For(ACT_ASK), ". Goodbye.");
		Inv_Text(p + [4 * u, 1.4 * u, 0], s, fs, c);
		p_y += row;
	}
}

// ---------------------------------------------------------------------------
// Something somebody wrote. It is up for as long as you stand over it.
// ---------------------------------------------------------------------------
string note_title, note_text;
float note_since, note_gone;

void Note_Read()
{
	string a = readstring(), b = readstring();
	if (a == "")
	{
		if (!note_gone)
			note_gone = time;
		return;
	}
	note_title = strzone(a);
	note_text = strzone(b);
	note_since = time;
	note_gone = 0;
}

void Note_Draw(float w, float h, float u)
{
	if (!note_since || (note_gone && time > note_gone + 0.4) || talk_open || inv_open || set_open || sk_open || sheet_open || shop_open)
		return;
	float a = bound(0, (time - note_since) * 5, 1), wide = 250 * u, fs = 7.2 * u, lines, i;
	if (note_gone)
		a = bound(0, 1 - (time - note_gone) * 2.5, 1);
	lines = 5 + ceil(Text_Width(note_text, FALSE, [fs, fs, 0]) / (wide - 34 * u));
	vector size = [wide, 24 * u + lines * fs * 1.25 - 26 * u, 0];
	vector p = [(w - wide) / 2, h - size_y - (56 + (1 - a) * 10) * u, 0];
	drawfill(p + [3 * u, 4 * u, 0], size, '0 0 0', 0.5 * a, 0);
	drawfill(p, size, '0.6 0.5 0.34', 0.97 * a, 0);
	// Old paper: darker towards the edges, and folded twice
	for (i = 1; i < 7; i++)
	{
		drawfill(p, [i * 2 * u, size_y, 0], '0.2 0.11 0.05', 0.11 * a, 0);
		drawfill(p + [wide - i * 2 * u, 0, 0], [i * 2 * u, size_y, 0], '0.2 0.11 0.05', 0.11 * a, 0);
		drawfill(p, [wide, i * 1.6 * u, 0], '0.2 0.11 0.05', 0.09 * a, 0);
		drawfill(p + [0, size_y - i * 1.6 * u, 0], [wide, i * 1.6 * u, 0], '0.2 0.11 0.05', 0.09 * a, 0);
	}
	for (i = 1; i < 3; i++)
	{
		drawfill(p + [wide * i / 3, 0, 0], [max(1, 0.7 * u), size_y, 0], '0.25 0.16 0.08', 0.35 * a, 0);
		drawfill(p + [wide * i / 3 + max(1, 0.7 * u), 0, 0], [max(1, 0.7 * u), size_y, 0], '0.95 0.86 0.62', 0.3 * a, 0);
	}
	if (a < 0.6)
		return;
	text_plain = TRUE;
	Inv_Text(p + [14 * u, 9 * u, 0], note_title, 8.4 * u, '0.36 0.05 0.03');
	Hud_Wrap(p + [14 * u, 22 * u, 0], substring(note_text, 0, (time - note_since) * 160), fs, wide - 28 * u, '0.13 0.075 0.04');
	text_plain = FALSE;
}
