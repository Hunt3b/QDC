// quests.qc
// The jobs the team has taken on: the list on the left of the screen, the marks over
// people's heads and the ones on the map (minimap.qc). The server sends all of it
// (ssqc/quests.qc) whenever something about it changes.

#define QL_MAX 3
#define QM_WORK 1             // somebody has work
#define QM_PAY 2              // somebody owes you
#define QM_GOAL 3             // it's here
#define QM_MAX 30

float ql_n;
float ql_done[QL_MAX], ql_since[QL_MAX];
string ql_title[QL_MAX], ql_line[QL_MAX];
float qm_n, qm_ent[QM_MAX], qm_t[QM_MAX];
vector qm_org[QM_MAX];

void Quests_Read()
{
	float i, t, e, d, n = readbyte();
	string a, b;
	vector o;
	for (i = 0; i < n; i++)
	{
		d = readbyte();
		a = readstring();
		b = readstring();
		if (i >= QL_MAX)
			continue;
		if (i >= ql_n || b != ql_line[i])
			ql_since[i] = time;           // it shines for a moment
		ql_done[i] = d;
		if (a != ql_title[i]) ql_title[i] = strzone(a);
		if (b != ql_line[i]) ql_line[i] = strzone(b);
	}
	ql_n = min(n, QL_MAX);
	n = readbyte();
	for (i = 0; i < n; i++)
	{
		t = readbyte();
		e = readshort();
		o_x = readcoord();
		o_y = readcoord();
		o_z = readcoord();
		if (i >= QM_MAX)
			continue;
		qm_t[i] = t;
		qm_ent[i] = e;
		qm_org[i] = o;
	}
	qm_n = min(n, QM_MAX);
}

vector Quest_MarkOrg(float i)
{
	if ((float)getentity(qm_ent[i], GE_ACTIVE))
		return (vector)getentity(qm_ent[i], GE_ORIGIN);
	return qm_org[i];
}

vector Quest_MarkColor(float t)
{
	if (t == QM_PAY) return '0.45 1 0.4';
	if (t == QM_GOAL) return '1 0.62 0.12';
	return '1 0.88 0.25';
}

// Over their heads
void Quest_Marks_Draw(float w, float h, float u)
{
	float i;
	if (inv_open || set_open || sk_open || sheet_open || shop_open || talk_open)
		return;
	for (i = 0; i < qm_n; i++)
	{
		if (qm_t[i] == QM_GOAL)
			continue;
		vector o = Quest_MarkOrg(i);
		if (cam_first && vlen(o - player_org) > 900)
			continue;
		vector p = project(o + [0, 0, 60 + 3 * sin(time * 3 + i)]);
		if (p_z <= 0 || p_x < 0 || p_x > w || p_y < 0 || p_y > h)
			continue;
		float s = 17 * u;
		string t = "!";
		Text_Draw([p_x - Text_Width(t, FALSE, [s, s, 0]) / 2, p_y - s, 0], t, [s, s, 0], Quest_MarkColor(qm_t[i]), 1, 0);
	}
}

// The list. Returns how much room it took.
float Quests_Draw(float u, float top)
{
	float i, y = top, fs = 5.4 * u;
	if (set_open || !ql_n)
		return 0;
	for (i = 0; i < ql_n; i++)
	{
		float new = bound(0, 1 - (time - ql_since[i]) / 3, 1);
		vector p = [12 * u, y, 0];
		float wide = max(Text_Width(ql_title[i], FALSE, [6.4 * u, 6.4 * u, 0]), Text_Width(ql_line[i], FALSE, [fs, fs, 0])) + 12 * u;
		drawfill(p, [wide, 18 * u, 0], [0.05 + new * 0.35, 0.04 + new * 0.24, 0.035], 0.6, 0);
		drawfill(p, [1.5 * u, 18 * u, 0], ql_done[i] ? '0.45 1 0.4' : '1 0.62 0.12', 0.9, 0);
		Inv_Text(p + [6 * u, 2 * u, 0], ql_title[i], 6.4 * u, '1 0.82 0.42');
		Inv_Text(p + [6 * u, 10.4 * u, 0], ql_line[i], fs, ql_done[i] ? '0.62 0.92 0.5' : '0.78 0.7 0.58');
		y += 20 * u;
	}
	return y - top;
}
