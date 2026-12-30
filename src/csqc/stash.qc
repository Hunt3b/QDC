// stash.qc
// Your chest in Hallowmere (ssqc/stash.qc). It opens on the left when you walk up to it,
// with your pack on the right. Click a thing in it to take it, or drag it to another place
// in there or into the pack. Right click something in your pack to leave it there, or drag
// it to the place you want it in.

#define STASH_MAX 100
float stash_ent[STASH_MAX], stash_base[STASH_MAX], stash_rarity[STASH_MAX];
float stash_gx[STASH_MAX], stash_gy[STASH_MAX], stash_w[STASH_MAX], stash_h[STASH_MAX];
float stash_worth[STASH_MAX], stash_pct[STASH_MAX];
string stash_name[STASH_MAX], stash_desc[STASH_MAX], stash_cmp[STASH_MAX];
float stash_hover;
float stash_press;              // entity number of what the button went down on

float Stash_Index(float ent)
{
	float i;
	for (i = 0; i < stash_count; i++)
		if (stash_ent[i] == ent)
			return i;
	return -1;
}

// Something new in there, or one we have whose worth to us changed
void Stash_Read()
{
	float ent = readshort(), i = Stash_Index(ent);
	if (i < 0)
	{
		i = min(stash_count, STASH_MAX - 1);
		stash_count = i + 1;
	}
	stash_ent[i] = ent;
	stash_base[i] = readbyte();
	stash_rarity[i] = readbyte();
	stash_gx[i] = readbyte();
	stash_gy[i] = readbyte();
	stash_w[i] = readbyte();
	stash_h[i] = readbyte();
	stash_name[i] = readstring();
	stash_desc[i] = readstring();
	stash_cmp[i] = readstring();
	Cmp_Read(stash_cmp[i]);
	stash_worth[i] = cmp_worth;
	stash_pct[i] = cmp_pct;
}

void Stash_Remove(float ent)
{
	float i = Stash_Index(ent), l = stash_count - 1;
	if (i < 0)
		return;
	stash_ent[i] = stash_ent[l];
	stash_base[i] = stash_base[l];
	stash_rarity[i] = stash_rarity[l];
	stash_gx[i] = stash_gx[l];
	stash_gy[i] = stash_gy[l];
	stash_w[i] = stash_w[l];
	stash_h[i] = stash_h[l];
	stash_name[i] = stash_name[l];
	stash_desc[i] = stash_desc[l];
	stash_cmp[i] = stash_cmp[l];
	stash_worth[i] = stash_worth[l];
	stash_pct[i] = stash_pct[l];
	stash_count = l;
}

// Which square is a dragged thing over? Sets drop_x and drop_y. Returns on how
// many other things it would lie there. `but` is the thing itself, if it is in here already.
float Stash_Aim(float iw, float ih, float but)
{
	vector p = (cursor_pos - stash_grid) * (1 / inv_cell) - inv_grab;
	drop_x = bound(0, floor(p_x + 0.5), STASH_W - iw);
	drop_y = bound(0, floor(p_y + 0.5), STASH_H - ih);
	float n = 0;
	for (float i = 0; i < stash_count; i++)
		if (i != but && drop_x < stash_gx[i] + stash_w[i] && stash_gx[i] < drop_x + iw && drop_y < stash_gy[i] + stash_h[i] && stash_gy[i] < drop_y + ih)
			n++;
	return n;
}

void Stash_Draw(float w, float h, float u)
{
	float c = floor(20 * u), i, x;
	inv_cell = c;
	shop_size = [(STASH_W + 1) * c, (STASH_H + 2.6) * c, 0];
	shop_pos = [8 * u, max(4 * u, (h - 44 * u - 17 * c) * 0.4), 0];       // level with the pack
	stash_grid = shop_pos + [c / 2, 2.1 * c, 0];
	stash_hover = -1;
	drawfill(shop_pos + [4 * u, 5 * u, 0], shop_size, '0 0 0', 0.45, 0);
	drawfill(shop_pos, shop_size, '0.055 0.038 0.032', 0.98, 0);
	Frame_Draw(shop_pos, shop_size, u, 1);
	string t = "YOUR CHEST";
	Text_Title(shop_pos + [(shop_size_x - Title_Width(t, 9 * u)) / 2, c * 0.4, 0], t, 9 * u, '0.87 0.76 0.57', 1);
	x = Text_Fit(shop_greeting, 6.4 * u, shop_size_x - c);
	Inv_Text(shop_pos + [(shop_size_x - Text_Width(shop_greeting, FALSE, [x, x, 0])) / 2, c * 1.3, 0], shop_greeting, x, '0.75 0.68 0.6');

	vector gs = [STASH_W * c, STASH_H * c, 0];
	drawfill(stash_grid, gs, '0 0 0', 0.55, 0);
	for (i = 0; i <= STASH_W; i++)
		drawfill(stash_grid + [i * c, 0, 0], [max(1, 0.4 * u), gs_y, 0], '0.45 0.36 0.26', 0.35, 0);
	for (i = 0; i <= STASH_H; i++)
		drawfill(stash_grid + [0, i * c, 0], [gs_x, max(1, 0.4 * u), 0], '0.45 0.36 0.26', 0.35, 0);

	for (i = 0; i < stash_count; i++)
	{
		vector p = stash_grid + [stash_gx[i] * c, stash_gy[i] * c, 0], s = [stash_w[i] * c, stash_h[i] * c, 0], col = Rarity_Color(stash_rarity[i]);
		float over = Inv_CursorIn(p, s) && !inv_drag && !stash_drag;
		if (over)
			stash_hover = i;
		vector ip = p + [u, u, 0], is = s - [2 * u, 2 * u, 0];
		drawfill(ip, is, col, (stash_rarity[i] ? 0.2 : 0.07) + (over ? 0.16 : 0), 0);
		if (stash_rarity[i] || over)
		{
			drawfill(ip, [is_x, u, 0], col, 0.7, 0);
			drawfill(ip + [0, is_y - u, 0], [is_x, u, 0], col, 0.7, 0);
			drawfill(ip, [u, is_y, 0], col, 0.7, 0);
			drawfill(ip + [is_x - u, 0, 0], [u, is_y, 0], col, 0.7, 0);
		}
		Item_Art(stash_base[i], p, s, c, (stash_drag && stash_ent[i] == stash_press) ? 0.3 : (stash_worth[i] == WORTH_CLASS) ? 0.45 : 1);
		if (stash_worth[i])
		{
			float bs = c * ((stash_worth[i] == WORTH_BETTER) ? 0.56 : 0.44);
			drawpic(p + [s_x - bs - 1.5 * u, 1.5 * u, 0], Worth_Pic(stash_worth[i]), [bs, bs, 0], Worth_Color(stash_worth[i]), 1, 0);
		}
	}
}

// A thing from the chest under the mouse (inv_grab and inv_pressat are shared with the pack)
#define PACK_AT (inv_panel_pos + [inv_cell / 2, (INV_TOP + INV_GRID) * inv_cell, 0])
float Stash_OverPack() { return inv_open && Inv_CursorIn(inv_panel_pos, inv_panel_size); }

// Which square of the pack is it over? Sets drop_x and drop_y. FALSE if it isn't over a
// free one (then the server finds it a place).
float Stash_AimPack(float i)
{
	if (!Inv_CursorIn(PACK_AT, [INV_W * inv_cell, INV_H * inv_cell, 0]))
		return FALSE;
	vector p = (cursor_pos - PACK_AT) * (1 / inv_cell) - inv_grab;
	drop_x = bound(0, floor(p_x + 0.5), INV_W - stash_w[i]);
	drop_y = bound(0, floor(p_y + 0.5), INV_H - stash_h[i]);
	for (float k = 0; k < inv_count; k++)
		if (!inv_equip[k] && drop_x < inv_gx[k] + inv_w[k] && inv_gx[k] < drop_x + stash_w[i] && drop_y < inv_gy[k] + inv_h[k] && inv_gy[k] < drop_y + stash_h[i])
			return FALSE;
	return TRUE;
}

void Stash_DragDraw(float u)
{
	if (!stash_press)
		return;
	float i = Stash_Index(stash_press), c = inv_cell;
	if (shop_open != VENDOR_STASH || set_open || i < 0)
	{
		stash_press = stash_drag = 0;
		return;
	}
	if (!stash_drag && vlen(cursor_pos - inv_pressat) < 5 * u)
		return;
	stash_drag = TRUE;
	vector s = [stash_w[i] * c, stash_h[i] * c, 0], col = '0.5 1 0.55', p;
	string t = "";
	if (Stash_OverPack())
	{
		t = "Let go: take it";
		if (Stash_AimPack(i))
			drawfill(PACK_AT + [drop_x * c, drop_y * c, 0], s, '0.4 1 0.45', 0.28, 0);
	}
	else if (Inv_CursorIn(shop_pos, shop_size))
	{
		float n = Stash_Aim(stash_w[i], stash_h[i], i);
		if (n == 1)
			t = "Let go: change places";
		else if (n)
		{
			t = "No room there";
			col = '1 0.6 0.4';
		}
		drawfill(stash_grid + [drop_x * c, drop_y * c, 0], s, (n > 1) ? '1 0.3 0.2' : '0.4 1 0.45', 0.28, 0);
	}
	Item_Art(stash_base[i], cursor_pos - inv_grab * c, s, c, 0.92);
	if (t == "")
		return;
	float fs = 7 * u, tw = Text_Width(t, FALSE, [fs, fs, 0]);
	p = cursor_pos + [-tw / 2, 14 * u, 0];
	p_x = bound(6 * u, p_x, screen_size_x - tw - 6 * u);
	drawfill(p - [3 * u, 2 * u, 0], [tw + 6 * u, fs + 5 * u, 0], '0 0 0', 0.8, 0);
	Inv_Text(p, t, fs, col);
}

void Stash_Tip(float w, float h, float u)
{
	Stash_DragDraw(u);
	if (shop_open != VENDOR_STASH || set_open || stash_hover < 0 || stash_hover >= stash_count || inv_drag || stash_drag)
		return;
	float i = stash_hover;
	Tip_Pair(shop_pos_x + shop_size_x, inv_open ? inv_panel_pos_x : w, 1, cursor_pos_y, stash_name[i], stash_desc[i], stash_rarity[i], "Click: take it   Drag: move it", stash_cmp[i], w, h, u);
}

void Stash_Click(float button)
{
	float i = stash_hover;
	if (i < 0 || i >= stash_count)
		return;
	if (button != 1)
	{
		localcmd(strcat("cmd qdc_fetch ", ftos(stash_ent[i]), "\n"));
		return;
	}
	// Nothing happens yet: it may be the beginning of a drag (Stash_Release)
	stash_press = stash_ent[i];
	stash_drag = FALSE;
	inv_pressat = cursor_pos;
	inv_grab = (cursor_pos - stash_grid) * (1 / inv_cell) - [stash_gx[i], stash_gy[i], 0];
}

// The left button was let go. Anywhere but over the chest or the pack, it stays where it was.
void Stash_Release()
{
	float ent = stash_press, i = Stash_Index(ent), drag = stash_drag;
	stash_press = stash_drag = 0;
	if (!ent || i < 0 || shop_open != VENDOR_STASH)
		return;
	if (!drag || (Stash_OverPack() && !Stash_AimPack(i)))
		localcmd(strcat("cmd qdc_fetch ", ftos(ent), "\n"));
	else if (Stash_OverPack())
		localcmd(sprintf("cmd qdc_fetch %g %g %g\n", ent, drop_x, drop_y));
	else if (Inv_CursorIn(shop_pos, shop_size) && Stash_Aim(stash_w[i], stash_h[i], i) < 2 && (drop_x != stash_gx[i] || drop_y != stash_gy[i]))
		localcmd(sprintf("cmd qdc_restow %g %g %g\n", ent, drop_x, drop_y));
}
