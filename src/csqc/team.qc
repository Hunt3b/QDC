// team.qc
// The other heroes: their names and health, over their heads and in a list at
// the left of the screen. And the messages the game prints, which are drawn
// here so that the engine's own notices (about certificates, connections and
// the like) can stay in the console, where nobody has to read them.

var float autocvar_qdc_team = 1;       // 0 hides the list and the bars

float Msg_Secs(string s, float secs);  // notices.qc
float Msg_Size(float sz);

#define FEED_MAX 6
#define FEED_TIME 6             // and more for what somebody says ("Message time" in the settings)
#define FEED_CHAT 9
string feed_text[FEED_MAX];
float feed_at[FEED_MAX], feed_chat[FEED_MAX];

void Feed_Add(string s, float chat)
{
	float i;
	s = strreplace("\n", "", s);
	if (s == "")
		return;
	if (feed_text[0])
		strunzone(feed_text[0]);
	for (i = 0; i < FEED_MAX - 1; i++)
	{
		feed_text[i] = feed_text[i + 1];
		feed_at[i] = feed_at[i + 1];
		feed_chat[i] = feed_chat[i + 1];
	}
	feed_text[i] = strzone(s);
	feed_at[i] = time;
	feed_chat[i] = chat;
}

// The engine hands us everything the server prints.
void CSQC_Parse_Print(string s, float level)
{
	s = Key_Words(s);
	print(s);                      // the console keeps all of it
	Feed_Add(s, level == 3);
}

void Feed_Draw(float h, float u)
{
	float i, y = h - 62 * u, fs;
	for (i = FEED_MAX - 1; i >= 0; i--)
	{
		float left = feed_at[i] - time;
		if (feed_text[i])
			left += Msg_Secs(feed_text[i], feed_chat[i] ? FEED_CHAT : FEED_TIME);
		if (!feed_text[i] || left <= 0 || feed_at[i] > time + 1)
			continue;
		fs = Msg_Size(feed_chat[i] ? 7 * u : 5.8 * u);
		Text_Draw([12 * u, y, 0], feed_text[i], [fs, fs, 0], feed_chat[i] ? '1 0.95 0.8' : '1 0.62 0.5', min(1, left * 2), 0);
		y -= max(fs * 1.4, 8 * u);
	}
}

// What to call them. Most people never set a name: those go by their class.
string Hero_Name(entity e)
{
	string s = getplayerkeyvalue(e.hv_ent - 1, "name"), low = strtolower(s);
	if (substring(low, 0, 1) == "(" && substring(low, 2, 1) == ")")
		low = substring(low, 3, -1);          // the second "player" to join is "(1)player"
	if (s == "" || low == "player" || low == "unnamed" || low == "lq player" || substring(low, 0, 8) == "player (")
		return e.hv_class ? Class_Title(e.hv_class) : "A newcomer";
	return s;
}

string Hero_NameOf(float ent)
{
	entity e;
	for (e = find(world, classname, "heroview"); e; e = find(e, classname, "heroview"))
		if (e.hv_ent == ent)
			return Hero_Name(e);
	return "a friend";
}

void Team_Bar(vector p, float bw, float bh, float hp, float u)
{
	vector col = (hp > 0.5) ? '0.62 0.1 0.07' : ((hp > 0.25) ? '0.8 0.32 0.05' : '0.95 0.12 0.06' * (0.75 + 0.25 * sin(time * 9)));
	drawfill(p - [u, u, 0], [bw + 2 * u, bh + 2 * u, 0], '0 0 0', 0.75, 0);
	drawfill(p, [bw, bh, 0], '0.16 0.07 0.06', 0.9, 0);
	drawfill(p, [bw * hp, bh, 0], col, 1, 0);
	drawfill(p, [bw * hp, bh * 0.35, 0], '1 0.6 0.5', 0.3, 0);
}

// Returns how much room the list took.
float Team_Draw(float w, float h, float u, float top)
{
	entity e;
	float n = 0, fs = 6 * u, rh = 25 * u;
	if (!autocvar_qdc_team || set_open)
		return 0;
	for (e = find(world, classname, "heroview"); e; e = find(e, classname, "heroview"))
	{
		if (e.hv_ent == player_localentnum || !e.hv_ent)
			continue;
		string who = Hero_Name(e);
		float hp = e.hv_health / 100, c = e.hv_class;
		vector col = c ? Class_Color(c) : '0.7 0.7 0.7';

		// Over the head
		if ((float)getentity(e.hv_ent, GE_ACTIVE) && hp > 0 && !inv_open)
		{
			vector q = project((vector)getentity(e.hv_ent, GE_ORIGIN) + '0 0 48');
			if (q_z > 0 && q_x > 0 && q_x < w && q_y > 0 && q_y < h)
			{
				Team_Bar([q_x - 17 * u, q_y, 0], 34 * u, 3 * u, hp, u * 0.7);
				float ws = Text_Width(who, FALSE, [fs * 0.9, fs * 0.9, 0]);
				Inv_Text([q_x - ws / 2, q_y - 7.5 * u, 0], who, fs * 0.9, col);
			}
		}

		// In the list
		vector p = [12 * u, top + n * rh, 0];
		drawfill(p, [112 * u, rh - 3 * u, 0], '0.05 0.04 0.035', 0.6, 0);
		drawfill(p, [1.5 * u, rh - 3 * u, 0], col, 0.9, 0);
		if (c)
			drawsubpic(p + [4 * u, 2 * u, 0], [18 * u, 18 * u, 0], Gfx(strcat("face", ftos(c), "_", (hp <= 0) ? "4" : ((hp > 0.75) ? "0" : ((hp > 0.5) ? "1" : ((hp > 0.25) ? "2" : "3"))))), [1 / 3, 0, 0], [1 / 3, 1, 0], '1 1 1', 1, 0);
		Inv_Text(p + [26 * u, 3 * u, 0], (strlen(who) > 14) ? strcat(substring(who, 0, 13), ".") : who, fs, col);
		string s = (hp <= 0) ? "DOWN" : strcat("LV ", ftos(e.hv_level));
		if (Down_Find(e.hv_ent) >= 0)
			s = strcat("DOWN  ", ftos(dn_left[Down_Find(e.hv_ent)]));
		Inv_Text(p + [109 * u - Text_Width(s, FALSE, [5 * u, 5 * u, 0]), 3.5 * u, 0], s, 5 * u, (hp <= 0) ? '1 0.25 0.15' : '0.62 0.53 0.4');
		Team_Bar(p + [26 * u, 13 * u, 0], 82 * u, 5 * u, hp, u);
		n++;
	}
	return n * rh;
}
