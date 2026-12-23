// shop.qc
// Trading with the village vendors. The panel opens on the left when you walk
// up to one, with your pack on the right. Left click a line to buy it; right
// click something in your pack to sell it. Also the tooltip boxes, shared
// with the inventory.

#define SHOP_MAX 10
float shop_open;                 // which vendor (1-3), 0 = none
string shop_name, shop_greeting;
float shop_base[SHOP_MAX], shop_rarity[SHOP_MAX], shop_price[SHOP_MAX], shop_used[SHOP_MAX];
string shop_item[SHOP_MAX], shop_desc[SHOP_MAX], shop_cmp[SHOP_MAX];
vector tip_at;                  // corner of the last tooltip drawn
float shop_hover, shop_rows;
vector shop_pos, shop_size;

float Inv_CursorIn(vector p, vector s);
void Inv_Text(vector p, string s, float sz, vector rgb);
void Item_Art(float b, vector pos, vector size, float cell, float alpha);
string Gfx(string n);

vector Gem_Color(float g)
{
	if (g == 19) return '1 0.25 0.2';
	if (g == 20) return '0.35 0.6 1';
	if (g == 21) return '0.3 0.95 0.35';
	if (g == 22) return '1 0.85 0.25';
	if (g == 23) return '0.8 0.4 1';
	return '0.95 0.97 1';
}

// The box that explains an item. pos is where its corner should go; it is
// moved to stay on the screen.
void Tip_Draw(vector pos, float side, string name, string desc, float rarity, string foot, float w, float h, float u)
{
	float lines = tokenizebyseparator(desc, "\n");
	float fs = 6.5 * u, k, foots = foot != "";
	float tw = stringwidth(name, FALSE, [fs + u, fs + u, 0]);
	for (k = 0; k < lines; k++)
		tw = max(tw, stringwidth(argv(k), FALSE, [fs, fs, 0]));
	tw = max(tw, stringwidth(foot, FALSE, [5 * u, 5 * u, 0]));
	vector tsz = [max(tw + 12 * u, 130 * u), (lines + 1) * (fs + 2 * u) + (foots ? 20 : 10) * u, 0];
	vector tpos = pos;
	if (side < 0)
		tpos_x -= tsz_x;
	tpos_x = bound(2 * u, tpos_x, w - tsz_x - 2 * u);
	tpos_y = bound(2 * u, tpos_y, h - tsz_y - 2 * u);
	tip_at = tpos;
	vector rc = Rarity_Color(rarity);
	drawfill(tpos - [u, u, 0], tsz + [2 * u, 2 * u, 0], rc * 0.6, 1, 0);
	drawfill(tpos, tsz, '0.05 0.04 0.05', 1, 0);
	drawfill(tpos, [tsz_x, fs + 6 * u, 0], rc, 0.18, 0);
	drawstring(tpos + [5 * u, 3 * u, 0], name, [fs + u, fs + u, 0], rc, 1, 0);
	for (k = 0; k < lines; k++)
	{
		string line = argv(k);
		vector lc = '0.85 0.85 0.85';
		string c = substring(line, 0, 1);
		if (c == "+") lc = '0.5 0.7 1';
		if (c == "-" || substring(line, 0, 5) == "Curse") lc = '1 0.35 0.3';
		if (c == "o") lc = (substring(line, 0, 7) == "o Empty") ? '0.55 0.5 0.45' : '0.5 0.95 0.75';
		if (c == "=")
		{
			// The line between the item and what it would change
			drawfill(tpos + [5 * u, 4 * u + (k + 1.35) * (fs + 2 * u) + 3 * u, 0], [tsz_x - 10 * u, u, 0], '0.5 0.42 0.3', 1, 0);
			continue;
		}
		if (c == "^")
		{
			line = substring(line, 1, -1);
			lc = '0.45 0.95 0.4';
		}
		if (c == "*")
		{
			line = substring(line, 1, -1);
			lc = '1 0.7 0.25';
		}
		drawstring(tpos + [5 * u, 4 * u + (k + 1) * (fs + 2 * u) + 3 * u, 0], line, [fs, fs, 0], lc, 1, 0);
	}
	if (foots)
		drawstring(tpos + [5 * u, tsz_y - 8 * u, 0], foot, [5 * u, 5 * u, 0], '0.7 0.62 0.5', 1, 0);
}

string Shop_Pic(float b)
{
	if (b == SHOP_POTION) return "potion";
	if (b == SHOP_ROCKETS) return "rocket";
	if (b == SHOP_NAILS) return "nails";
	if (b == SHOP_MYSTERY) return "parcel";
	return "socket";
}

// An item's name on one line, or on two if it's long.
void Shop_Name(vector p, string t, float width, float height, float fs, vector col)
{
	if (stringwidth(t, FALSE, [fs, fs, 0]) <= width)
	{
		Inv_Text(p + [0, (height - fs) / 2, 0], t, fs, col);
		return;
	}
	float i, n = tokenizebyseparator(t, " ");
	string a = "", b = "";
	for (i = 0; i < n; i++)
	{
		if (b == "" && stringwidth(strcat(a, argv(i)), FALSE, [fs, fs, 0]) <= width)
			a = strcat(a, argv(i), " ");
		else
			b = strcat(b, argv(i), " ");
	}
	Inv_Text(p + [0, height / 2 - fs * 1.2, 0], a, fs, col);
	Inv_Text(p + [0, height / 2 + fs * 0.2, 0], b, fs, col);
}

void Shop_Draw(float w, float h, float u)
{
	shop_hover = -1;
	if (!shop_open)
		shop_rows = 0;
	if (!shop_open || set_open)
		return;
	float row = 29 * u, i, n = 0;
	for (i = 0; i < SHOP_MAX; i++)
		if (shop_used[i])
			shop_rows = max(shop_rows, i + 1);
	n = shop_rows;             // sold things leave a gap, so nothing moves under the mouse
	shop_size = [250 * u, 50 * u + n * row, 0];
	shop_pos = [8 * u, max(6 * u, (h - shop_size_y) * 0.35), 0];
	drawfill(shop_pos + [4 * u, 5 * u, 0], shop_size, '0 0 0', 0.45, 0);
	drawpic(shop_pos, Gfx("panel"), shop_size, '1 1 1', 0.97, 0);
	Inv_Text(shop_pos + [12 * u, 22 * u, 0], shop_greeting, 5.5 * u, '0.75 0.68 0.6');
	string gs = ftos(getstatf(STAT_QDC_GOLD));
	float gw = stringwidth(gs, FALSE, [8 * u, 8 * u, 0]);
	Inv_Text(shop_pos + [shop_size_x - gw - 12 * u, 11 * u, 0], gs, 8 * u, '1 0.85 0.4');
	float ns = 9 * u;
	while (ns > 5 * u && stringwidth(shop_name, FALSE, [ns, ns, 0]) > shop_size_x - gw - 48 * u)
		ns -= 0.25 * u;
	Inv_Text(shop_pos + [12 * u, 10 * u, 0], shop_name, ns, '1 0.88 0.6');
	drawpic(shop_pos + [shop_size_x - gw - 28 * u, 7 * u, 0], Gfx("gold"), [14 * u, 14 * u, 0], '1 1 1', 1, 0);

	float y = 36 * u;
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
		if (shop_base[i] >= 30)
			drawpic(p + [8 * u, 3 * u, 0], Gfx(Shop_Pic(shop_base[i])), [21 * u, 21 * u, 0], '1 1 1', 1, 0);
		else
			Item_Art(shop_base[i], p + [2 * u, 1.5 * u, 0], [34 * u, s_y - 3 * u, 0], 20 * u, 1);
		Shop_Name(p + [40 * u, 0, 0], shop_item[i], s_x - 88 * u, s_y, 6.5 * u, rc);
		string ps = ftos(shop_price[i]);
		Inv_Text(p + [s_x - stringwidth(ps, FALSE, [7 * u, 7 * u, 0]) - 5 * u, 10 * u, 0], ps, 7 * u,
			(getstatf(STAT_QDC_GOLD) >= shop_price[i]) ? '1 0.85 0.4' : '1 0.35 0.3');
		y += row;
	}
}

// The description of whatever the mouse is over, on top of everything else.
void Shop_Tip(float w, float h, float u)
{
	if (shop_open && !set_open && shop_hover >= 0)
		Tip_Draw([shop_pos_x + shop_size_x + 6 * u, cursor_pos_y, 0], 1, shop_item[shop_hover],
			(shop_cmp[shop_hover] != "") ? strcat(shop_desc[shop_hover], "\n=\n", shop_cmp[shop_hover]) : shop_desc[shop_hover], shop_rarity[shop_hover],
			strcat("Click to buy for ", ftos(shop_price[shop_hover]), " gold"), w, h, u);
}

float Shop_Click(float button)
{
	if (!shop_open || !Inv_CursorIn(shop_pos, shop_size))
		return FALSE;
	if (button == 1 && shop_hover >= 0)
		localcmd(strcat("cmd qdc_buy ", ftos(shop_hover), "\n"));
	return TRUE;
}
