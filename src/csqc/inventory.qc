// inventory.qc
// The inventory screen (I or Tab), Diablo 2 style:
//   equipment slots on top, a 10 x 4 grid below, stats at the bottom.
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

// Where each equipment slot sits, in cells from the panel's top-left: [x, y, w, h]
// Slots: 1 weapon, 2 head, 3 chest, 4 hands, 5 feet, 6 ring, 7 ring, 8 amulet
vector Slot_Pos(float s)
{
	if (s == 1) return '0.5 0.5 0';
	if (s == 2) return '4 0.5 0';
	if (s == 3) return '4 3 0';
	if (s == 4) return '0.5 5 0';
	if (s == 5) return '7.5 5 0';
	if (s == 6) return '2.75 4 0';
	if (s == 7) return '6.25 4 0';
	return '6.5 1 0';   // amulet
}
vector Slot_Size(float s)
{
	if (s == 1) return '2 4 0';
	if (s == 2 || s == 4 || s == 5) return '2 2 0';
	if (s == 3) return '2 3 0';
	return '1 1 0';
}
string Slot_Name(float s)
{
	if (s == 1) return "Weapon";
	if (s == 2) return "Head";
	if (s == 3) return "Chest";
	if (s == 4) return "Hands";
	if (s == 5) return "Feet";
	if (s == 8) return "Amulet";
	return "Ring";
}

// Screen rectangle of item i. Returns its top-left in inv_rect_pos/size.
vector inv_rect_pos, inv_rect_size;
void Inv_ItemRect(float i)
{
	float c = inv_cell;
	vector o = inv_panel_pos + [8 * c / 16, 18 * c / 16, 0];
	if (inv_equip[i])
	{
		vector sp = Slot_Pos(inv_equip[i]);
		vector ss = Slot_Size(inv_equip[i]);
		inv_rect_pos = o + sp * c;
		inv_rect_size = ss * c;
	}
	else
	{
		inv_rect_pos = o + [0, 7.5 * c, 0] + [inv_gx[i] * c, inv_gy[i] * c, 0];
		inv_rect_size = [inv_w[i] * c, inv_h[i] * c, 0];
	}
}

float Inv_CursorIn(vector p, vector s)
{
	return (cursor_pos_x >= p_x && cursor_pos_x < p_x + s_x && cursor_pos_y >= p_y && cursor_pos_y < p_y + s_y);
}

// Short label that fits inside the item's box.
string Inv_ShortName(float i)
{
	string b = "";
	switch (inv_base[i])
	{
	case 1: b = "Clvr"; break;
	case 2: b = "Swrd"; break;
	case 3: b = "Axe"; break;
	case 4: b = "Mace"; break;
	case 5: b = "Staf"; break;
	case 6: b = "Dggr"; break;
	case 7: b = "Helm"; break;
	case 8: b = "Mail"; break;
	case 9: b = "Glov"; break;
	case 10: b = "Boot"; break;
	case 11: b = "Ring"; break;
	case 12: b = "Amu"; break;
	}
	return b;
}

void Inv_Draw(float w, float h, float u)
{
	inv_hover = -1;
	if (!inv_open)
		return;

	float c = 15 * u;
	inv_cell = c;
	inv_panel_size = [INV_W * c + c, 17 * c, 0];
	inv_panel_pos = [w - inv_panel_size_x - 8 * u, 8 * u, 0];
	vector o = inv_panel_pos + [c / 2, 18 * c / 16, 0];

	drawfill(inv_panel_pos, inv_panel_size, '0.07 0.05 0.04', 0.92, 0);
	drawfill(inv_panel_pos, [inv_panel_size_x, 1 * u, 0], '0.6 0.45 0.2', 1, 0);
	drawstring(inv_panel_pos + [c / 2, 4 * u, 0], "INVENTORY  (I to close)", [6 * u, 6 * u, 0], '1 0.85 0.6', 1, 0);

	// Equipment slots
	float s;
	for (s = 1; s <= 8; s++)
	{
		vector sp = o + Slot_Pos(s) * c;
		vector ss = Slot_Size(s) * c;
		drawfill(sp, ss, '0.18 0.14 0.1', 1, 0);
		drawfill(sp, [ss_x, u, 0], '0.3 0.25 0.18', 1, 0);
		drawstring(sp + [u, ss_y - 6 * u, 0], Slot_Name(s), [4.5 * u, 4.5 * u, 0], '0.5 0.45 0.4', 1, 0);
	}

	// Grid
	vector go = o + [0, 7.5 * c, 0];
	float gx, gy;
	for (gx = 0; gx < INV_W; gx++)
		for (gy = 0; gy < INV_H; gy++)
			drawfill(go + [gx * c + u * 0.5, gy * c + u * 0.5, 0], [c - u, c - u, 0], '0.14 0.11 0.08', 1, 0);

	// Items
	float i;
	for (i = 0; i < inv_count; i++)
	{
		Inv_ItemRect(i);
		vector col = Rarity_Color(inv_rarity[i]);
		float over = Inv_CursorIn(inv_rect_pos, inv_rect_size);
		if (over)
			inv_hover = i;
		drawfill(inv_rect_pos + [u, u, 0], inv_rect_size - [2 * u, 2 * u, 0], col * (over ? 0.55 : 0.32), 1, 0);
		drawfill(inv_rect_pos + [u, u, 0], [inv_rect_size_x - 2 * u, u, 0], col, 1, 0);
		string sn = Inv_ShortName(i);
		float sl = strlen(sn), k;
		if (inv_rect_size_y > inv_rect_size_x && 5 * u * sl > inv_rect_size_x - 3 * u)
		{
			// Narrow, tall items (one-handed weapons): letters stacked downwards
			for (k = 0; k < sl; k++)
				drawstring(inv_rect_pos + [(inv_rect_size_x - 5 * u) / 2, (3 + k * 6) * u, 0], substring(sn, k, 1), [5 * u, 5 * u, 0], col, 1, 0);
		}
		else
		{
			float sfs = min(5 * u, (inv_rect_size_x - 3 * u) / sl);
			drawstring(inv_rect_pos + [2 * u, 3 * u, 0], sn, [sfs, sfs, 0], col, 1, 0);
		}
	}

	// Stats, gold, potions
	vector tp = go + [0, INV_H * c + 3 * u, 0];
	drawstring(tp, strcat("Gold ", ftos(getstatf(STAT_QDC_GOLD)), "    Potions ", ftos(getstatf(STAT_QDC_POTIONS)), " (1 or Q)"), [5.5 * u, 5.5 * u, 0], '1 0.85 0.4', 1, 0);
	float n = tokenizebyseparator(inv_stats, "\n");
	for (i = 0; i < n; i++)
		drawstring(tp + [0, (8 + i * 7) * u, 0], argv(i), [5.5 * u, 5.5 * u, 0], i ? '0.85 0.8 0.75' : Class_Color(getstatf(STAT_QDC_CLASS)), 1, 0);

	// Tooltip
	if (inv_hover >= 0)
	{
		i = inv_hover;
		float lines = tokenizebyseparator(inv_desc[i], "\n");
		float fs = 6 * u;
		float tw = stringwidth(inv_name[i], FALSE, [fs + u, fs + u, 0]);
		float k;
		for (k = 0; k < lines; k++)
			tw = max(tw, stringwidth(argv(k), FALSE, [fs, fs, 0]));
		vector tsz = [tw + 8 * u, (lines + 1) * (fs + 2 * u) + 14 * u, 0];
		vector tpos = cursor_pos - [tsz_x + 6 * u, 0, 0];
		if (tpos_x < 0) tpos_x = cursor_pos_x + 10 * u;
		if (tpos_y + tsz_y > h) tpos_y = h - tsz_y;
		drawfill(tpos, tsz, '0 0 0', 0.95, 0);
		drawfill(tpos, [tsz_x, u, 0], Rarity_Color(inv_rarity[i]), 1, 0);
		drawstring(tpos + [4 * u, 4 * u, 0], inv_name[i], [fs + u, fs + u, 0], Rarity_Color(inv_rarity[i]), 1, 0);
		for (k = 0; k < lines; k++)
		{
			string line = argv(k);
			vector lc = '0.85 0.85 0.85';
			if (substring(line, 0, 1) == "+") lc = '0.5 0.7 1';
			if (substring(line, 0, 1) == "-" || substring(line, 0, 5) == "Curse") lc = '1 0.35 0.3';
			drawstring(tpos + [4 * u, 4 * u + (k + 1) * (fs + 2 * u) + 2 * u, 0], line, [fs, fs, 0], lc, 1, 0);
		}
		drawstring(tpos + [4 * u, tsz_y - 8 * u, 0], inv_equip[i] ? "Click: unequip   Right click: drop" : "Click: equip   Right click: drop", [4.5 * u, 4.5 * u, 0], '0.6 0.55 0.5', 1, 0);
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
