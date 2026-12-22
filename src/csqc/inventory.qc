// inventory.qc
// The inventory screen (I or Tab), Diablo 2 style:
//   equipment slots on top, a 10 x 4 grid below, stats at the bottom.
// The pictures are made by tools/make_art.py (qdc/gfx/qdc/*.tga).
// Left click an item to equip or unequip it. Right click to drop it.
// The game does not pause while it's open.

#define INV_MAX 64
#define INV_W 10
#define INV_H 4

float inv_count;
float inv_ent[INV_MAX];
float inv_base[INV_MAX];
float inv_rarity[INV_MAX];
float inv_gx[INV_MAX];
float inv_gy[INV_MAX];
float inv_w[INV_MAX];
float inv_h[INV_MAX];
float inv_equip[INV_MAX];
string inv_name[INV_MAX];
string inv_desc[INV_MAX];
string inv_stats;

float inv_open;
float inv_hover;        // index of the item under the cursor, -1 = none
vector inv_panel_pos;
vector inv_panel_size;
float inv_cell;

// Server -> client messages
void CSQC_Parse_Event()
{
	float type = readbyte();
	if (type == 1)
	{
		inv_count = readbyte();
		float i;
		for (i = 0; i < inv_count; i++)
		{
			float n = readshort();
			float b = readbyte();
			float r = readbyte();
			float gx = readbyte();
			float gy = readbyte();
			float w = readbyte();
			float h = readbyte();
			float eq = readbyte();
			string nm = readstring();
			string ds = readstring();
			if (i < INV_MAX)
			{
				inv_ent[i] = n; inv_base[i] = b; inv_rarity[i] = r;
				inv_gx[i] = gx; inv_gy[i] = gy; inv_w[i] = w; inv_h[i] = h;
				inv_equip[i] = eq; inv_name[i] = nm; inv_desc[i] = ds;
			}
		}
		if (inv_count > INV_MAX)
			inv_count = INV_MAX;
		inv_stats = readstring();
	}
}

// Where each equipment slot sits, in cells from the panel's top-left. The
// panel picture has the slots painted in, so tools/make_art.py must agree.
// Slots: 1 weapon, 2 head, 3 chest, 4 hands, 5 feet, 6 ring, 7 ring, 8 amulet,
//        9 found weapon
vector Slot_Pos(float s)
{
	if (s == 1) return '0.25 0.1 0';
	if (s == 2) return '3.4 0.1 0';
	if (s == 3) return '3.4 2.4 0';
	if (s == 4) return '0.25 4.5 0';
	if (s == 5) return '7.75 4.5 0';
	if (s == 6) return '7.65 0.6 0';
	if (s == 7) return '8.95 0.6 0';
	if (s == 9) return '5.8 2.2 0';
	return '6.25 0.6 0';   // amulet
}
vector Slot_Size(float s)
{
	if (s == 1) return '2 4 0';
	if (s == 2 || s == 4 || s == 5) return '2 2 0';
	if (s == 3) return '2 3 0';
	if (s == 9) return '4 2 0';
	return '1 1 0';
}
#define INV_TOP 1.35       // cells from the panel's top to the slots
#define INV_GRID 7.1       // cells from the slots' top to the grid

// Screen rectangle of item i. Returns its top-left in inv_rect_pos/size.
vector inv_rect_pos, inv_rect_size;
void Inv_ItemRect(float i)
{
	float c = inv_cell;
	vector o = inv_panel_pos + [c / 2, INV_TOP * c, 0];
	if (inv_equip[i])
	{
		vector sp = Slot_Pos(inv_equip[i]);
		vector ss = Slot_Size(inv_equip[i]);
		inv_rect_pos = o + sp * c;
		inv_rect_size = ss * c;
	}
	else
	{
		inv_rect_pos = o + [0, INV_GRID * c, 0] + [inv_gx[i] * c, inv_gy[i] * c, 0];
		inv_rect_size = [inv_w[i] * c, inv_h[i] * c, 0];
	}
}

float Inv_CursorIn(vector p, vector s)
{
	return (cursor_pos_x >= p_x && cursor_pos_x < p_x + s_x && cursor_pos_y >= p_y && cursor_pos_y < p_y + s_y);
}

string Gfx(string n) { return strcat("gfx/qdc/", n, ".tga"); }

// How big each item's picture is, in cells (matches Item_BaseSize on the server).
vector Item_ArtSize(float b)
{
	switch (b)
	{
	case 3: case 8: return '2 3 0';
	case 5: case 13: return '1 4 0';
	case 6: case 7: case 9: case 10: case 15: return '2 2 0';
	case 11: case 12: return '1 1 0';
	case 16: case 17: return '3 2 0';
	case 18: return '4 2 0';
	}
	return '1 3 0';
}

// Draw an item's picture centred in a box, as large as fits.
void Item_Art(float b, vector pos, vector size, float cell, float alpha)
{
	vector a = Item_ArtSize(b) * cell;
	float k = min(1, size_x / a_x, size_y / a_y);
	a = a * k;
	drawpic(pos + (size - a) * 0.5, Gfx(strcat("item", ftos(b))), a, '1 1 1', alpha, 0);
}

void Inv_Text(vector p, string s, float sz, vector rgb)
{
	drawstring(p + [sz * 0.12, sz * 0.12, 0], s, [sz, sz, 0], '0 0 0', 0.9, 0);
	drawstring(p, s, [sz, sz, 0], rgb, 1, 0);
}

void Inv_Draw(float w, float h, float u)
{
	inv_hover = -1;
	if (!inv_open)
		return;

	float c = floor(20 * u);
	inv_cell = c;
	inv_panel_size = [11 * c, 17 * c, 0];
	inv_panel_pos = [w - inv_panel_size_x - 8 * u, max(4 * u, (h - inv_panel_size_y) * 0.4), 0];
	vector o = inv_panel_pos + [c / 2, INV_TOP * c, 0];
	vector go = o + [0, INV_GRID * c, 0];
	float i, n;

	drawfill(inv_panel_pos + [4 * u, 5 * u, 0], inv_panel_size, '0 0 0', 0.45, 0);   // shadow
	drawpic(inv_panel_pos, Gfx("inv"), inv_panel_size, '1 1 1', 0.97, 0);
	string t = "INVENTORY";
	float ts = 9 * u;
	Inv_Text(inv_panel_pos + [(inv_panel_size_x - stringwidth(t, FALSE, [ts, ts, 0])) / 2, c * 0.33, 0], t, ts, '1 0.88 0.6');

	// What you're carrying in the middle of the slots
	vector mp = o + [2.45 * c, 5.6 * c, 0];
	float ms = c * 0.8;
	float fs = 7 * u;
	drawpic(mp, Gfx("gold"), [ms, ms, 0], '1 1 1', 1, 0);
	Inv_Text(mp + [ms + u, ms * 0.3, 0], ftos(getstatf(STAT_QDC_GOLD)), fs, '1 0.85 0.4');
	drawpic(mp + [2.05 * c, 0, 0], Gfx("potion"), [ms, ms, 0], '1 1 1', 1, 0);
	Inv_Text(mp + [2.05 * c + ms + u, ms * 0.3, 0], ftos(getstatf(STAT_QDC_POTIONS)), fs, '1 0.5 0.45');
	mp = o + [5.9 * c, 4.5 * c, 0];
	drawpic(mp, Gfx("rocket"), [ms, ms, 0], '1 1 1', 1, 0);
	Inv_Text(mp + [ms, ms * 0.3, 0], ftos(getstatf(STAT_QDC_ROCKETS)), fs * 0.9, '1 0.7 0.5');
	mp = o + [5.9 * c, 5.5 * c, 0];
	drawpic(mp, Gfx("nails"), [ms, ms, 0], '1 1 1', 1, 0);
	Inv_Text(mp + [ms, ms * 0.3, 0], ftos(getstatf(STAT_QDC_NAILS)), fs * 0.9, '0.8 0.9 1');

	// Items
	for (i = 0; i < inv_count; i++)
	{
		Inv_ItemRect(i);
		vector col = Rarity_Color(inv_rarity[i]);
		float over = Inv_CursorIn(inv_rect_pos, inv_rect_size);
		if (over)
			inv_hover = i;
		vector ip = inv_rect_pos + [u, u, 0], is = inv_rect_size - [2 * u, 2 * u, 0];
		// Rarity shows as a soft glow behind the item and a coloured edge.
		drawfill(ip, is, col, (inv_rarity[i] ? 0.2 : 0.07) + (over ? 0.16 : 0), 0);
		if (inv_rarity[i] || over)
		{
			drawfill(ip, [is_x, u, 0], col, 0.7, 0);
			drawfill(ip + [0, is_y - u, 0], [is_x, u, 0], col, 0.7, 0);
			drawfill(ip, [u, is_y, 0], col, 0.7, 0);
			drawfill(ip + [is_x - u, 0, 0], [u, is_y, 0], col, 0.7, 0);
		}
		Item_Art(inv_base[i], inv_rect_pos, inv_rect_size, c, 1);
	}

	// Stats
	vector tp = go + [c * 0.1, (INV_H + 0.4) * c, 0];
	n = tokenizebyseparator(inv_stats, "\n");
	for (i = 0; i < n; i++)
		Inv_Text(tp + [0, i * 9 * u, 0], argv(i), i ? 6.5 * u : 8 * u, i ? '0.9 0.85 0.75' : Class_Color(getstatf(STAT_QDC_CLASS)));

	// Tooltip
	if (inv_hover >= 0)
	{
		i = inv_hover;
		float lines = tokenizebyseparator(inv_desc[i], "\n");
		fs = 6.5 * u;
		float tw = stringwidth(inv_name[i], FALSE, [fs + u, fs + u, 0]);
		float k;
		for (k = 0; k < lines; k++)
			tw = max(tw, stringwidth(argv(k), FALSE, [fs, fs, 0]));
		vector tsz = [max(tw + 10 * u, 130 * u), (lines + 1) * (fs + 2 * u) + 18 * u, 0];
		vector tpos = cursor_pos - [tsz_x + 6 * u, 0, 0];
		if (tpos_x < 0) tpos_x = cursor_pos_x + 10 * u;
		if (tpos_y + tsz_y > h) tpos_y = h - tsz_y;
		vector rc = Rarity_Color(inv_rarity[i]);
		drawfill(tpos - [u, u, 0], tsz + [2 * u, 2 * u, 0], rc * 0.6, 1, 0);
		drawfill(tpos, tsz, '0.05 0.04 0.05', 1, 0);
		drawfill(tpos, [tsz_x, fs + 6 * u, 0], rc, 0.18, 0);
		drawstring(tpos + [5 * u, 3 * u, 0], inv_name[i], [fs + u, fs + u, 0], Rarity_Color(inv_rarity[i]), 1, 0);
		for (k = 0; k < lines; k++)
		{
			string line = argv(k);
			vector lc = '0.85 0.85 0.85';
			if (substring(line, 0, 1) == "+") lc = '0.5 0.7 1';
			if (substring(line, 0, 1) == "-" || substring(line, 0, 5) == "Curse") lc = '1 0.35 0.3';
			drawstring(tpos + [5 * u, 4 * u + (k + 1) * (fs + 2 * u) + 3 * u, 0], line, [fs, fs, 0], lc, 1, 0);
		}
		drawstring(tpos + [5 * u, tsz_y - 8 * u, 0], inv_equip[i] ? "Click: unequip   Right click: drop" : "Click: equip   Right click: drop", [4.5 * u, 4.5 * u, 0], '0.6 0.55 0.5', 1, 0);
	}
}

// Mouse clicks while the screen is open. Returns TRUE if the click was ours.
float Inv_Click(float button)
{
	if (!inv_open || !Inv_CursorIn(inv_panel_pos, inv_panel_size))
		return FALSE;
	if (inv_hover >= 0)
	{
		if (button == 1)
			localcmd(strcat("cmd qdc_use ", ftos(inv_ent[inv_hover]), "\n"));
		else
			localcmd(strcat("cmd qdc_drop ", ftos(inv_ent[inv_hover]), "\n"));
	}
	return TRUE;
}
