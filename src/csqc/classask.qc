// classask.qc
// "Change class?" A hero who has a class already and steps onto a shrine is asked
// first (ssqc/wardrobe.qc keeps what the old one held). Nothing changes without a yes.

float ask_class;             // the one on offer, 0 = nobody is asking
vector ask_from;             // where we stood: walking away is an answer too
vector ask_pos, ask_size;
float ask_hover;             // 1 yes, 2 no

string Class_Title(float c);
vector Class_Color(float c);
float Set_Button(vector p, string t, float u, float draw);

void Ask_Read()
{
	ask_class = readbyte();
	ask_from = player_org;
	has_dest = FALSE;            // stand still a moment
	localsound("misc/menu2.wav", 0, 0.5);
}

void Ask_Answer(float yes)
{
	if (yes)
		localcmd(strcat("cmd qdc_class ", ftos(ask_class), " yes\n"));
	ask_class = 0;
}

// Escape says no. Everything else goes on as usual, so it can't be answered by accident.
float Ask_Key(float k)
{
	if (!ask_class || k != K_ESCAPE)
		return FALSE;
	Ask_Answer(FALSE);
	return TRUE;
}

float Ask_Click()
{
	if (!ask_class)
		return FALSE;
	if (ask_hover)
		Ask_Answer(ask_hover == 1);
	else if (!Inv_CursorIn(ask_pos, ask_size))
		return FALSE;            // walking off: it goes away by itself
	return TRUE;
}

void Ask_Draw(float w, float h, float u)
{
	float now = getstatf(STAT_QDC_CLASS);
	ask_hover = 0;
	if (!ask_class)
		return;
	if (!now || now == ask_class || vlen(player_org - ask_from) > 110)
	{
		ask_class = 0;
		return;
	}
	string to = Class_Title(ask_class), from = Class_Title(now);
	float wide = 214 * u;
	ask_size = [wide, 74 * u, 0];
	ask_pos = [(w - wide) / 2, h * 0.24, 0];
	drawfill(ask_pos + [4 * u, 5 * u, 0], ask_size, '0 0 0', 0.45, 0);
	drawfill(ask_pos, ask_size, '0.055 0.038 0.032', 0.97, 0);
	Frame_Draw(ask_pos, ask_size, u, 1);
	Inv_Text(ask_pos + [10 * u, 9 * u, 0], strcat("Change from ", from, " to ", to, "?"), 8.6 * u, Class_Color(ask_class));
	Hud_Wrap(ask_pos + [10 * u, 24 * u, 0], strcat("The ", from, "'s weapons and skills are kept, and are there again when you change back. Armour and rings stay on."), 6.4 * u, wide - 20 * u, '0.88 0.8 0.67');
	string yes = strcat("Become a ", to), no = strcat("Stay a ", from);
	if (Set_Button(ask_pos + [10 * u, 53 * u, 0], no, u, TRUE))
		ask_hover = 2;
	if (Set_Button(ask_pos + [wide - 22 * u - Text_Width(yes, FALSE, [7 * u, 7 * u, 0]), 53 * u, 0], yes, u, TRUE))
		ask_hover = 1;
}
