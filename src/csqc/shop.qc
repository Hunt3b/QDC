// shop.qc
// Trading with the village vendors. The panel opens on the left when you walk
// up to one, with your pack on the right. Left click a line to buy it; right
// click something in your pack to sell it. The boxes that explain things are
// in tips.qc.

#define SHOP_MAX 10
string shop_name, shop_greeting;
float shop_base[SHOP_MAX], shop_rarity[SHOP_MAX], shop_price[SHOP_MAX], shop_used[SHOP_MAX];
string shop_item[SHOP_MAX], shop_desc[SHOP_MAX], shop_cmp[SHOP_MAX];
                  // corner of the last tooltip drawn
float shop_hover, shop_rows;
vector shop_pos, shop_size;

string Lore_Face(float who);
float shop_who;              // whose prize it is
float Inv_CursorIn(vector p, vector s);
void Stash_Draw(float w, float h, float u);     // stash.qc
void Stash_Click(float button);
void Inv_Text(vector p, string s, float sz, vector rgb);
float Hud_Wrap(vector pos, string s, float sz, float maxw, vector rgb);
void Face_Draw(vector p, string who, float size, float u, float a);
void Item_Art(float b, vector pos, vector size, float cell, float alpha);

vector Gem_Color(float g)
{
	if (g == 19) return '1 0.25 0.2';
	if (g == 20) return '0.35 0.6 1';
	if (g == 21) return '0.3 0.95 0.35';
	if (g == 22) return '1 0.85 0.25';
	if (g == 23) return '0.8 0.4 1';
	return '0.95 0.97 1';
}

string Shop_Pic(float b)
{
	if (b == SHOP_POTION) return "potion";
	if (b == SHOP_ROCKETS) return "rocket";
	if (b == SHOP_NAILS) return "nails";
	if (b == SHOP_MYSTERY || b == SHOP_JAR) return "parcel";
	if (b == SHOP_PURSE) return "gold";
	if (b == SHOP_CUT) return "potion";
	if (b == SHOP_FAVOUR) return "key_g";
	return "socket";
}

// An item's name on one line, or on two if it's long.
void Shop_Name(vector p, string t, float width, float height, float fs, vector col)
{
	if (Text_Width(t, FALSE, [fs, fs, 0]) <= width)
	{
		Inv_Text(p + [0, (height - fs) / 2, 0], t, fs, col);
		return;
	}
	float i, n = tokenizebyseparator(t, " ");
	string a = "", b = "";
	for (i = 0; i < n; i++)
	{
		if (b == "" && Text_Width(strcat(a, argv(i)), FALSE, [fs, fs, 0]) <= width)
			a = strcat(a, argv(i), " ");
		else
			b = strcat(b, argv(i), " ");
	}
	Inv_Text(p + [0, height / 2 - fs * 1.2, 0], a, fs, col);
	Inv_Text(p + [0, height / 2 + fs * 0.2, 0], b, fs, col);
}

void Forge_Draw(float w, float h, float u);     // forge.qc
float Forge_On();
float Forge_Click(float button);
void Words_Draw(float w, float h, float u);
float Words_Click();
float words_open, forge_over;
#define FORGE_ROOM 19             // for the way to the forge, under the shelves
void Forge_Way(vector p, float wide, string t, float u);

void Shop_Draw(float w, float h, float u)
{
	shop_hover = -1;
	forge_over = FALSE;
	if (!shop_open)
		shop_rows = 0;
	if (set_open)
		return;
	if (words_open && inv_open)
	{
		Words_Draw(w, h, u);
		return;
	}
	if (!shop_open)
		return;
	if (Forge_On())
	{
		Forge_Draw(w, h, u);
		return;
	}
	if (shop_open == VENDOR_STASH)
	{
		Stash_Draw(w, h, u);
		return;
	}
	float row = 29 * u, i, n = 0, more = VENDOR_FORGES(shop_open) ? FORGE_ROOM * u : 0;
	for (i = 0; i < SHOP_MAX; i++)
		if (shop_used[i])
			shop_rows = max(shop_rows, i + 1);
	n = shop_rows;             // sold things leave a gap, so nothing moves under the mouse
	// Their face, as big as there is room for
	float pic = bound(30 * u, h - 74 * u - n * row - more, 46 * u), side = pic + 8 * u, top = pic + 12 * u;
	shop_size = [250 * u, top + 14 * u + n * row + more, 0];
	shop_pos = [8 * u, max(6 * u, (h - 44 * u - shop_size_y) * 0.35), 0];
	drawfill(shop_pos + [4 * u, 5 * u, 0], shop_size, '0 0 0', 0.45, 0);
	drawpic(shop_pos, Gfx("panel"), shop_size, '1 1 1', 0.97, 0);
	Face_Draw(shop_pos + [11 * u, 9 * u, 0], (shop_open == VENDOR_PRIZE) ? Lore_Face(shop_who) : strcat("v", ftos(shop_open)), pic, u, 1);
	Hud_Wrap(shop_pos + [12 * u + side, 23 * u, 0], shop_greeting, 6.6 * u, shop_size_x - side - 24 * u, '0.75 0.68 0.6');
	string gs = ftos(getstatf(STAT_QDC_GOLD));
	float gw = Text_Width(gs, FALSE, [8 * u, 8 * u, 0]);
	Inv_Text(shop_pos + [shop_size_x - gw - 12 * u, 11 * u, 0], gs, 8 * u, '0.88 0.68 0.36');
	float ns = 9 * u;
	while (ns > 5 * u && Text_Width(shop_name, FALSE, [ns, ns, 0]) > shop_size_x - gw - 48 * u - side)
		ns -= 0.25 * u;
	Inv_Text(shop_pos + [12 * u + side, 10 * u, 0], shop_name, ns, '0.87 0.76 0.57');
	drawpic(shop_pos + [shop_size_x - gw - 28 * u, 7 * u, 0], Gfx("gold"), [14 * u, 14 * u, 0], '1 1 1', 1, 0);

	float y = top;
	for (i = 0; i < SHOP_MAX; i++)
	{
		if (!shop_used[i])
		{
			if (i < shop_rows)
				drawfill(shop_pos + [10 * u, y, 0], [shop_size_x - 20 * u, row - 2 * u, 0], '0 0 0', 0.45, 0);
			y += row;
			continue;
		}
		vector p = shop_pos + [10 * u, y, 0], s = [shop_size_x - 20 * u, row - 2 * u, 0];
		vector rc = Rarity_Color(shop_rarity[i]);
		float over = Inv_CursorIn(p, s);
		if (over)
			shop_hover = i;
		drawfill(p, s, '0 0 0', 0.45, 0);
		drawfill(p, s, rc, (over ? 0.25 : 0.06), 0);
		if (shop_base[i] >= 30 && shop_base[i] < 40)
			drawpic(p + [8 * u, 3 * u, 0], Gfx(Shop_Pic(shop_base[i])), [21 * u, 21 * u, 0], '1 1 1', 1, 0);
		else
			Item_Art(shop_base[i], p + [2 * u, 1.5 * u, 0], [34 * u, s_y - 3 * u, 0], 20 * u, 1);
		Shop_Name(p + [40 * u, 0, 0], shop_item[i], s_x - 88 * u, s_y, 6.5 * u, rc);
		string ps = shop_price[i] ? ftos(shop_price[i]) : "Take it";
		Inv_Text(p + [s_x - Text_Width(ps, FALSE, [7 * u, 7 * u, 0]) - 5 * u, 10 * u, 0], ps, 7 * u,
			(getstatf(STAT_QDC_GOLD) >= shop_price[i]) ? '0.88 0.68 0.36' : '1 0.35 0.3');
		y += row;
	}
	if (more)
		Forge_Way(shop_pos + [10 * u, top + n * row + 2 * u, 0], shop_size_x - 20 * u, "The rune forge: burn runes to better your gear", u);
}

float Shop_Click(float button)
{
	if (words_open && inv_open && !set_open)
		return Words_Click();
	if (!shop_open || !Inv_CursorIn(shop_pos, shop_size))
		return FALSE;
	if (Forge_Click(button))
		return TRUE;
	if (shop_open == VENDOR_STASH)
		Stash_Click(button);
	else if (button == 1 && shop_hover >= 0)
		localcmd(strcat("cmd qdc_buy ", ftos(shop_hover), "\n"));
	return TRUE;
}
