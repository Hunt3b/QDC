// inventory.qc
// The inventory screen (I or Tab), Diablo 2 style:
//   equipment slots on top, a 10 x 4 grid below, stats at the bottom.
// The pictures are made by tools/make_art.py (qdc/gfx/qdc/*.tga).
// Left click an item to equip or unequip it. Right click to drop it. Or drag it: to
// another place in the pack, to what you wear, onto a socket, or out of the window.
// The game does not pause while it's open.

string boss_name;
void Sense_Read();              // grafts.qc
void Sign_Read();               // signs.qc
void Mark_Read();
void Tower_Read();
void Down_Read();
void Note_Read();
void Panel_Read();
void Hunters_Read();
float set_open;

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
string inv_cmp[INV_MAX];        // what would change if you put it on
float inv_worth[INV_MAX], inv_pct[INV_MAX];     // the same in one picture
string inv_stats;
float inv_sock[INV_MAX], inv_g1[INV_MAX], inv_g2[INV_MAX], inv_g3[INV_MAX], inv_value[INV_MAX];
float inv_held;         // entity number of the gem in hand, waiting for a socket
float inv_heldbase;
string inv_heldname;
string tgt_name, tgt_title;    // monster under the cursor (hud.qc)

float inv_hover;        // index of the item under the cursor, -1 = none
vector inv_panel_pos;
vector inv_panel_size;
float inv_cell;

string sheet_text;          // sheet.qc

// The server tells which things are in the pack now. What we know of those stays; what is
// new or different follows by itself.
void Inv_Keep(float n)
{
	float i, j, k, had = inv_count;
	float now[256];
	for (i = 0; i < n; i++)
		now[i] = readshort();
	inv_count = 0;
	for (i = 0; i < had; i++)
	{
		for (j = 0; j < n && now[j] != inv_ent[i]; j++)
			;
		if (j >= n)
			continue;
		k = inv_count++;
		if (k == i)
			continue;
		inv_ent[k] = inv_ent[i];
		inv_base[k] = inv_base[i];
		inv_rarity[k] = inv_rarity[i];
		inv_gx[k] = inv_gx[i];
		inv_gy[k] = inv_gy[i];
		inv_w[k] = inv_w[i];
		inv_h[k] = inv_h[i];
		inv_equip[k] = inv_equip[i];
		inv_sock[k] = inv_sock[i];
		inv_g1[k] = inv_g1[i];
		inv_g2[k] = inv_g2[i];
		inv_g3[k] = inv_g3[i];
		inv_value[k] = inv_value[i];
		inv_name[k] = inv_name[i];
		inv_desc[k] = inv_desc[i];
		inv_cmp[k] = inv_cmp[i];
		inv_worth[k] = inv_worth[i];
		inv_pct[k] = inv_pct[i];
	}
}

void Stash_Read();              // stash.qc
void Quests_Read();             // quests.qc
void Talk_Read();               // talk.qc
void Hero_Piece();              // herosync.qc
void Hero_Asked();
void Stash_Remove(float ent);
float stash_count;

void Leave_Read();           // leave.qc
void Forge_Read();           // forge.qc
float Forge_On();
void Forge_Choose(float i);
float Words_Button(vector p, float u, float draw);
float words_open, forge_on, fg_ent;
// Server -> client messages
void CSQC_Parse_Event()
{
	float type = readbyte(), i, j;
	if (type == EVT_INV_BEGIN)
	{
		Inv_Keep(readbyte());
		inv_stats = readstring();
	}
	else if (type == EVT_INV_ITEM)
	{
		j = readshort();
		for (i = 0; i < inv_count && inv_ent[i] != j; i++)
			;
		i = min(i, INV_MAX - 1);
		inv_ent[i] = j;
		inv_base[i] = readbyte();
		inv_rarity[i] = readbyte();
		inv_gx[i] = readbyte();
		inv_gy[i] = readbyte();
		inv_w[i] = readbyte();
		inv_h[i] = readbyte();
		inv_equip[i] = readbyte();
		inv_sock[i] = readbyte();
		inv_g1[i] = readbyte();
		inv_g2[i] = readbyte();
		inv_g3[i] = readbyte();
		inv_value[i] = readshort();
		inv_name[i] = readstring();
		inv_desc[i] = readstring();
		inv_cmp[i] = readstring();
		Cmp_Read(inv_cmp[i]);
		inv_worth[i] = cmp_worth;
		inv_pct[i] = cmp_pct;
		inv_count = max(inv_count, i + 1);
	}
	else if (type == EVT_SHEET)
		sheet_text = strzone(readstring());
	else if (type == EVT_TALK)
		Talk_Read();
	else if (type == EVT_QUESTS)
		Quests_Read();
	else if (type == EVT_SAY)
		Say_Read();
	else if (type == EVT_SENSE)
		Sense_Read();
	else if (type == EVT_SIGN)
		Sign_Read();
	else if (type == EVT_MARK)
		Mark_Read();
	else if (type == EVT_TOWER)
		Tower_Read();
	else if (type == EVT_DOWN)
		Down_Read();
	else if (type == EVT_PANEL)
		Panel_Read();
	else if (type == EVT_FORGE)
		Forge_Read();
	else if (type == EVT_LEAVE)
		Leave_Read();
	else if (type == EVT_NOTE)
		Note_Read();
	else if (type == EVT_HUNTERS)
		Hunters_Read();
	else if (type == EVT_HERO)
		Hero_Piece();
	else if (type == EVT_HEROASK)
		Hero_Asked();
	else if (type == EVT_BOSS)
		boss_name = strtoupper(readstring());
	else if (type == EVT_TARGET)
	{
		tgt_name = readstring();
		tgt_title = readstring();
	}
	else if (type == EVT_SHOP_BEGIN)
	{
		i = readbyte();
		shop_who = readbyte();
		shop_name = readstring();
		shop_greeting = readstring();
		if (i && !shop_open)
			inv_open = TRUE;
		if (!i && shop_open)
			inv_open = FALSE;
		if (i != shop_open)
			forge_on = words_open = fg_ent = 0;
		shop_open = i;
		for (j = 0; j < SHOP_MAX; j++)
			shop_used[j] = 0;
		stash_count = 0;
	}
	else if (type == EVT_STASH_ITEM)
		Stash_Read();
	else if (type == EVT_STASH_GONE)
		Stash_Remove(readshort());
	else if (type == EVT_SHOP_ITEM)
	{
		i = readbyte();
		shop_used[i] = 1;
		shop_base[i] = readbyte();
		shop_rarity[i] = readbyte();
		shop_price[i] = readshort();
		shop_item[i] = readstring();
		shop_desc[i] = readstring();
		shop_cmp[i] = readstring();
	}
}

// Where each equipment slot sits, in cells from the panel's top-left. The
// panel picture has the slots painted in, so tools/make_art.py must agree.
// Slots: 1 weapon, 2 head, 3 chest, 4 hands, 5 feet, 6 ring, 7 ring, 8 amulet,
//        9 found weapon, 11 the other hand, 12 belt
vector Slot_Pos(float s)
{
	if (s == 1) return '0.15 0.1 0';
	if (s == 11) return '2.25 0.1 0';
	if (s == 2) return '3.4 0.1 0';
	if (s == 3) return '3.4 2.4 0';
	if (s == 4) return '0.25 4.5 0';
	if (s == 5) return '7.75 4.5 0';
	if (s == 6) return '7.65 0.6 0';
	if (s == 7) return '8.95 0.6 0';
	if (s == 9) return '5.8 2.2 0';
	if (s == 12) return '3.4 5.6 0';
	return '6.25 0.6 0';   // amulet
}
vector Slot_Size(float s)
{
	if (s == 1) return '2 4 0';
	if (s == 11) return '1 4 0';
	if (s == 2 || s == 4 || s == 5) return '2 2 0';
	if (s == 3) return '2 3 0';
	if (s == 9) return '4 2 0';
	if (s == 12) return '2 1 0';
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

// How big each item's picture is, in cells (matches Item_BaseSize on the server).
float Is_Gem(float b) { return b >= 19 && b <= 24; }
vector Item_ArtSize(float b)
{
	if (Is_Gem(b)) return '1 1 0';
	if (b == 25) return '2 1 0';
	switch (b)
	{
	case 3: case 8: case 40: case 45: return '2 3 0';
	case 5: case 13: case 41: case 42: return '1 4 0';
	case 6: case 7: case 9: case 10: case 15: case 43: return '2 2 0';
	case 11: case 12: case 44: return '1 1 0';
	case 16: case 17: return '3 2 0';
	case 18: return '4 2 0';
	case FOUND_SHOTGUN: return '3 2 0';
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
	Text_Draw(p, s, [sz, sz, 0], rgb, 1, 0);
}

// What you use up. Clicking one of them throws some of it down for a friend.
float inv_supply;           // the one under the cursor (loot_kind), 0 = none
void Inv_Count(vector p, string pic, float n, float ms, float fs, vector col, float kind)
{
	vector s = [inv_cell * 2.9, ms * 0.98, 0];
	if (kind && Inv_CursorIn(p, s))
	{
		inv_supply = kind;
		drawfill(p - [ms * 0.1, 0, 0], s, '0.8 0.45 0.18', 0.35, 0);
	}
	drawpic(p, Gfx(pic), [ms, ms, 0], '1 1 1', 1, 0);
	Inv_Text(p + [ms * 1.1, ms * 0.24, 0], ftos(n), (n > 9999) ? fs * 0.8 : fs, col);
}

// Dragging. A press only becomes a drag once the mouse has moved a little.
float inv_press;            // entity number of what the button went down on
vector inv_pressat, inv_grab;      // where, and where on the item that was, in cells
float inv_drag;
#define DROP_NOWHERE 0
#define DROP_PACK 1         // into the pack, at drop_x, drop_y
#define DROP_WEAR 2
#define DROP_SOCKET 3       // onto drop_item
#define DROP_FLOOR 4
#define DROP_SELL 5
#define DROP_STASH 6        // into the chest in the town
#define DROP_FORGE 7        // onto the rune forge (forge.qc)
float drop_x, drop_y, drop_item;

float Stash_Aim(float iw, float ih, float but);       // stash.qc
float stash_drag;
vector stash_grid;
void Stash_Tip(float w, float h, float u);

float Inv_Index(float ent)
{
	float i;
	for (i = 0; i < inv_count; i++)
		if (inv_ent[i] == ent)
			return i;
	return -1;
}

float Inv_Filled(float i) { return (inv_g1[i] != 0) + (inv_g2[i] != 0) + (inv_g3[i] != 0); }

// Where would item i go if it was let go now?
float Inv_DropAt(float i)
{
	float c = inv_cell, s;
	vector o = inv_panel_pos + [c / 2, INV_TOP * c, 0], go = o + [0, INV_GRID * c, 0], p;
	if (!Inv_CursorIn(inv_panel_pos, inv_panel_size))
	{
		if (shop_open && Inv_CursorIn(shop_pos, shop_size))
			return words_open ? DROP_NOWHERE : Forge_On() ? DROP_FORGE : (shop_open == VENDOR_STASH) ? DROP_STASH : DROP_SELL;
		return DROP_FLOOR;
	}
	drop_item = inv_hover;
	if (Is_Gem(inv_base[i]) && inv_hover >= 0 && inv_hover != i && (inv_sock[inv_hover] > Inv_Filled(inv_hover) || inv_name[inv_hover] == inv_name[i]))
		return DROP_SOCKET;
	if (Inv_CursorIn(go, [INV_W * c, INV_H * c, 0]))
	{
		p = (cursor_pos - go) * (1 / c) - inv_grab;
		drop_x = bound(0, floor(p_x + 0.5), INV_W - inv_w[i]);
		drop_y = bound(0, floor(p_y + 0.5), INV_H - inv_h[i]);
		return DROP_PACK;
	}
	if (!inv_equip[i] && !Is_Gem(inv_base[i]))
		for (s = 1; s <= 12; s++)
			if (s != 10 && Inv_CursorIn(o + Slot_Pos(s) * c, Slot_Size(s) * c))
				return DROP_WEAR;
	return DROP_NOWHERE;
}

string Inv_DropWord(float i, float to)
{
	switch (to)
	{
	case DROP_WEAR: return "Let go: wear it";
	case DROP_SOCKET: return strcat("Let go: put it in the ", inv_name[drop_item]);
	case DROP_FLOOR: return "Let go: drop it on the floor";
	case DROP_STASH: return "Let go: leave it in your chest";
	case DROP_FORGE: return Is_Gem(inv_base[i]) ? "Let go: burn this kind" : "Let go: put it on the forge";
	case DROP_SELL: return strcat("Let go: sell it for ", ftos(inv_value[i]));
	}
	return "";
}

void Inv_DragDraw(float u)
{
	float i = Inv_Index(inv_press), c = inv_cell;
	if (!inv_press)
		return;
	if (i < 0)
	{
		inv_press = inv_drag = 0;
		return;
	}
	if (!inv_drag && vlen(cursor_pos - inv_pressat) < 5 * u)
		return;
	inv_drag = TRUE;
	float to = Inv_DropAt(i);
	vector s = [inv_w[i] * c, inv_h[i] * c, 0];
	if (to == DROP_PACK)
	{
		vector gp = inv_panel_pos + [c / 2 + drop_x * c, (INV_TOP + INV_GRID + drop_y) * c, 0];
		drawfill(gp, s, '0.4 1 0.45', 0.28, 0);
	}
	else if (to == DROP_STASH && !Stash_Aim(inv_w[i], inv_h[i], -1))
		drawfill(stash_grid + [drop_x * c, drop_y * c, 0], s, '0.4 1 0.45', 0.28, 0);
	vector p = cursor_pos - inv_grab * c;
	Item_Art(inv_base[i], p, s, c, 0.92);
	string t = Inv_DropWord(i, to);
	if (t != "")
	{
		float fs = 7 * u, tw = Text_Width(t, FALSE, [fs, fs, 0]);
		p = cursor_pos + [-tw / 2, 14 * u, 0];
		p_x = min(p_x, screen_size_x - tw - 6 * u);
		drawfill(p - [3 * u, 2 * u, 0], [tw + 6 * u, fs + 5 * u, 0], '0 0 0', 0.8, 0);
		Inv_Text(p, t, fs, (to == DROP_FLOOR) ? '1 0.6 0.4' : '0.5 1 0.55');
	}
}

void Inv_Draw(float w, float h, float u)
{
	inv_hover = -1;
	inv_supply = 0;
	if (!inv_open)
	{
		inv_press = inv_drag = 0;
		return;
	}

	float c = floor(20 * u);
	inv_cell = c;
	inv_panel_size = [11 * c, 17 * c, 0];
	inv_panel_pos = [w - inv_panel_size_x - 8 * u, max(4 * u, (h - 44 * u - inv_panel_size_y) * 0.4), 0];
	vector o = inv_panel_pos + [c / 2, INV_TOP * c, 0];
	vector go = o + [0, INV_GRID * c, 0];
	float i, n;

	drawfill(inv_panel_pos + [4 * u, 5 * u, 0], inv_panel_size, '0 0 0', 0.45, 0);   // shadow
	drawpic(inv_panel_pos, Gfx("inv"), inv_panel_size, '1 1 1', 0.97, 0);
	string t = "INVENTORY";
	float ts = 9 * u;
	Text_Title(inv_panel_pos + [(inv_panel_size_x - Title_Width(t, ts)) / 2, c * 0.33, 0], t, ts, '0.87 0.76 0.57', 1);
	Words_Button(inv_panel_pos, u, TRUE);

	// What you're carrying, beside the belt
	float ms = c * 0.62, fs = 6.4 * u;
	Inv_Count(o + [5.55 * c, 4.42 * c, 0], "gold", getstatf(STAT_QDC_GOLD), ms, fs, '0.88 0.68 0.36', 0);
	Inv_Count(o + [5.55 * c, 5.02 * c, 0], "potion", getstatf(STAT_QDC_POTIONS), ms, fs, '1 0.5 0.45', 3);
	Inv_Count(o + [5.55 * c, 5.62 * c, 0], "rocket", getstatf(STAT_QDC_ROCKETS), ms, fs, '1 0.7 0.5', 4);
	Inv_Count(o + [5.55 * c, 6.22 * c, 0], "nails", getstatf(STAT_QDC_NAILS), ms, fs, '0.8 0.9 1', 5);

	// Nothing in the launcher's place: the old shotgun is always there
	for (i = 0; i < inv_count && inv_equip[i] != 9; i++)
		;
	if (i >= inv_count)
	{
		vector gun = o + Slot_Pos(9) * c, gs = Slot_Size(9) * c;
		Item_Art(FOUND_SHOTGUN, gun, gs, c, 0.55);
		drawpic(gun + [gs_x - c * 0.62, gs_y - c * 0.55, 0], Gfx("ic_inf"), [c * 0.55, c * 0.55, 0], '1 0.9 0.65', 0.9, 0);
	}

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
		if (Forge_On() && inv_ent[i] == fg_ent)
			drawfill(ip, is, '1 0.6 0.2', 0.3 + 0.1 * sin(time * 5), 0);
		if (inv_rarity[i] || over)
		{
			drawfill(ip, [is_x, u, 0], col, 0.7, 0);
			drawfill(ip + [0, is_y - u, 0], [is_x, u, 0], col, 0.7, 0);
			drawfill(ip, [u, is_y, 0], col, 0.7, 0);
			drawfill(ip + [is_x - u, 0, 0], [u, is_y, 0], col, 0.7, 0);
		}
		Item_Art(inv_base[i], inv_rect_pos, inv_rect_size, c, (inv_ent[i] == inv_held || (inv_drag && inv_ent[i] == inv_press)) ? 0.3 : ((inv_worth[i] == WORTH_CLASS) ? 0.45 : 1));
		// Better or worse than what you wear
		if (inv_worth[i])
		{
			float bs = c * ((inv_worth[i] == WORTH_BETTER) ? 0.56 : 0.44);
			vector bp = inv_rect_pos + [inv_rect_size_x - bs - 1.5 * u, 1.5 * u, 0], wc = Worth_Color(inv_worth[i]);
			drawpic(bp, Worth_Pic(inv_worth[i]), [bs, bs, 0], wc, 1, 0);
			if (inv_worth[i] == WORTH_BETTER)
			{
				string ws = Signed(inv_pct[i]);
				Inv_Text([inv_rect_pos_x + inv_rect_size_x - Text_Width(ws, FALSE, [5 * u, 5 * u, 0]) - 2 * u, bp_y + bs, 0], ws, 5 * u, wc);
			}
		}
		// Sockets, along the bottom of the item
		float k, sz = c * 0.36;
		vector sp = inv_rect_pos + [(inv_rect_size_x - inv_sock[i] * sz) / 2, inv_rect_size_y - sz - 1.5 * u, 0];
		for (k = 0; k < inv_sock[i]; k++)
		{
			float g = (k == 0) ? inv_g1[i] : ((k == 1) ? inv_g2[i] : inv_g3[i]);
			drawpic(sp, Gfx("socket"), [sz, sz, 0], '1 1 1', 0.95, 0);
			if (g)
				drawpic(sp + [sz * 0.12, sz * 0.12, 0], Gfx(strcat("item", ftos(18 + floor(g / 10)))), [sz * 0.76, sz * 0.76, 0], '1 1 1', 1, 0);
			sp_x += sz;
		}
		// With a gem in hand, show where it can go.
		if (inv_held && inv_sock[i] && !(inv_sock[i] == 1 ? inv_g1[i] : (inv_sock[i] == 2 ? inv_g2[i] : inv_g3[i])))
			drawfill(ip, is, Gem_Color(inv_heldbase), 0.14 + 0.1 * sin(time * 6), 0);
		else if (inv_held && inv_ent[i] != inv_held && inv_name[i] == inv_heldname)      // or what it can be joined with
			drawfill(ip, is, Gem_Color(inv_heldbase), 0.3 + 0.15 * sin(time * 6), 0);
	}

	// Stats
	vector tp = go + [c * 0.1, (INV_H + 0.4) * c, 0];
	n = tokenizebyseparator(inv_stats, "\n");
	for (i = 0; i < n; i++)
	{
		float ss = i ? 6.5 * u : 8 * u;
		while (ss > 4 * u && Text_Width(argv(i), FALSE, [ss, ss, 0]) > INV_W * c)
			ss -= 0.25 * u;
		Inv_Text(tp + [0, i * 9 * u, 0], argv(i), ss, i ? '0.82 0.75 0.62' : Class_Color(getstatf(STAT_QDC_CLASS)));
	}

	if (inv_held)
	{
		drawpic(cursor_pos - [c * 0.5, c * 0.5, 0], Gfx(strcat("item", ftos(inv_heldbase))), [c, c, 0], '1 1 1', 1, 0);
		string hs = "Now click an item with a socket, a rune just like it, or a free place";
		Inv_Text(inv_panel_pos + [(inv_panel_size_x - Text_Width(hs, FALSE, [6 * u, 6 * u, 0])) / 2, inv_panel_size_y - 21 * u, 0], hs, 6 * u, '0.92 0.8 0.58');
	}
	else if (inv_supply)
	{
		hs = (inv_supply == 3) ? "Click: drop a medkit for a friend" : ((inv_supply == 4) ? "Click: drop 5 rockets for a friend" : "Click: drop 25 nails for a friend");
		float hw = Text_Width(hs, FALSE, [6.5 * u, 6.5 * u, 0]);
		vector hp = [min(cursor_pos_x - hw / 2, w - hw - 8 * u), cursor_pos_y + 14 * u, 0];
		drawfill(hp - [3 * u, 2 * u, 0], [hw + 6 * u, 12 * u, 0], '0 0 0', 0.85, 0);
		Inv_Text(hp, hs, 6.5 * u, '0.5 1 0.55');
	}
	Inv_DragDraw(u);
}

void Tip_Pair(float x1, float x2, float side, float y, string name, string desc, float rarity, string foot, string cmp, float w, float h, float u);

// The description of whatever the mouse is over, on top of everything else.
void Shop_Tip(float w, float h, float u)
{
	if (shop_open && !set_open && shop_hover >= 0)
		Tip_Pair(shop_pos_x + shop_size_x, inv_open ? inv_panel_pos_x : w, 1, cursor_pos_y, shop_item[shop_hover], shop_desc[shop_hover], shop_rarity[shop_hover],
			strcat("Click: buy for ", ftos(shop_price[shop_hover]), " gold"), shop_cmp[shop_hover], w, h, u);
	Stash_Tip(w, h, u);
	if (inv_hover >= 0 && inv_open && !inv_held && !inv_drag && !stash_drag)
	{
		float i = inv_hover;
		string foot = inv_equip[i] ? "Click: take off" : "Click: equip";
		if (Is_Gem(inv_base[i]))
			foot = "Click: pick up";
		if (shop_open == VENDOR_STASH)
			foot = strcat(foot, "   Right click: leave it here");
		else if (Forge_On())
			foot = Is_Gem(inv_base[i]) ? "Click: burn this kind   Drag it onto one like it to join them" : "Click: put it on the forge";
		else if (shop_open)
			foot = strcat(foot, "   Right click: sell for ", ftos(inv_value[i]));
		else
			foot = strcat(foot, "   Right click: drop");
		Tip_Pair(0, inv_panel_pos_x, -1, cursor_pos_y, inv_name[i], inv_desc[i], inv_rarity[i], foot, inv_cmp[i], w, h, u);
	}
}

// Mouse clicks while the screen is open. Returns TRUE if the click was ours.
float Inv_Click(float button)
{
	if (!inv_open)
		inv_held = 0;
	if (!inv_open || !Inv_CursorIn(inv_panel_pos, inv_panel_size))
	{
		inv_held = 0;
		return FALSE;
	}
	if (inv_held)
	{
		if (button == 1 && inv_hover >= 0 && inv_ent[inv_hover] != inv_held)
			localcmd(strcat("cmd qdc_socket ", ftos(inv_held), " ", ftos(inv_ent[inv_hover]), "\n"));
		else if (button == 1 && inv_hover < 0 && Inv_Index(inv_held) >= 0)
		{
			inv_grab = '0.5 0.5 0';
			if (Inv_DropAt(Inv_Index(inv_held)) == DROP_PACK)
				localcmd(sprintf("cmd qdc_move %g %g %g\n", inv_held, drop_x, drop_y));
		}
		inv_held = 0;
		return TRUE;
	}
	if (button == 1 && inv_supply)
	{
		localcmd(strcat("cmd qdc_give ", ftos(inv_supply), "\n"));
		return TRUE;
	}
	if (Words_Button(inv_panel_pos, 0, FALSE))
	{
		words_open = !words_open;
		return TRUE;
	}
	if (inv_hover < 0)
		return TRUE;
	if (button == 1)
	{
		// Nothing happens yet: it may be the beginning of a drag (Inv_Release)
		Inv_ItemRect(inv_hover);
		inv_press = inv_ent[inv_hover];
		inv_pressat = cursor_pos;
		inv_drag = FALSE;
		inv_grab = (cursor_pos - inv_rect_pos) * (1 / inv_cell);
		if (inv_equip[inv_hover])       // drawn in the middle of its place
			inv_grab = [inv_w[inv_hover] / 2, inv_h[inv_hover] / 2, 0];
	}
	else if (shop_open == VENDOR_STASH)
		localcmd(strcat("cmd qdc_store ", ftos(inv_ent[inv_hover]), "\n"));
	else if (Forge_On())
		Forge_Choose(inv_hover);
	else if (shop_open)
		localcmd(strcat("cmd qdc_sell ", ftos(inv_ent[inv_hover]), "\n"));
	else
		localcmd(strcat("cmd qdc_drop ", ftos(inv_ent[inv_hover]), "\n"));
	return TRUE;
}

// The left button was let go
void Inv_Release()
{
	float i = Inv_Index(inv_press), drag = inv_drag, ent = inv_press;
	inv_press = inv_drag = 0;
	if (!ent || i < 0 || !inv_open)
		return;
	if (!drag)
	{
		// A plain click
		if (Forge_On())
			Forge_Choose(i);
		else if (Is_Gem(inv_base[i]))
		{
			inv_held = ent;
			inv_heldbase = inv_base[i];
			inv_heldname = strzone(inv_name[i]);
		}
		else
			localcmd(strcat("cmd qdc_use ", ftos(ent), "\n"));
		return;
	}
	switch (Inv_DropAt(i))
	{
	case DROP_PACK:
		if (inv_equip[i] || drop_x != inv_gx[i] || drop_y != inv_gy[i])
			localcmd(sprintf("cmd qdc_move %g %g %g\n", ent, drop_x, drop_y));
		return;
	case DROP_WEAR: localcmd(strcat("cmd qdc_use ", ftos(ent), "\n")); return;
	case DROP_SOCKET: localcmd(sprintf("cmd qdc_socket %g %g\n", ent, inv_ent[drop_item])); return;
	case DROP_FLOOR: localcmd(strcat("cmd qdc_drop ", ftos(ent), "\n")); return;
	case DROP_STASH:
		if (!Stash_Aim(inv_w[i], inv_h[i], -1))
			localcmd(sprintf("cmd qdc_store %g %g %g\n", ent, drop_x, drop_y));
		else
			localcmd(strcat("cmd qdc_store ", ftos(ent), "\n"));
		return;
	case DROP_FORGE: Forge_Choose(i); return;
	case DROP_SELL: localcmd(strcat("cmd qdc_sell ", ftos(ent), "\n")); return;
	}
}
