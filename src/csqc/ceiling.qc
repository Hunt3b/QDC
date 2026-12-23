// ceiling.qc
// The levels have no ceilings, so that you can look into them from above. In
// first person that would be a black hole overhead, so one is drawn here: a
// strip over every run of open tiles near the hero.

#define CEIL_Z 192
#define CEIL_FAR 26        // tiles

void Ceiling_Strip(string sh, float x1, float x2, float y, vector tint)
{
	vector a = [gd_ox + x1 * QDC_TILE, gd_oy + y * QDC_TILE, CEIL_Z];
	float w = (x2 - x1) * QDC_TILE;
	R_BeginPolygon(sh, 0);
	R_PolygonVertex(a, [x1, y, 0], tint, 1);
	R_PolygonVertex(a + [w, 0, 0], [x2, y, 0], tint, 1);
	R_PolygonVertex(a + [w, QDC_TILE, 0], [x2, y + 1, 0], tint, 1);
	R_PolygonVertex(a + [0, QDC_TILE, 0], [x1, y + 1, 0], tint, 1);
	R_EndPolygon();
}

void Ceiling_Draw()
{
	float lv = getstatf(STAT_QDC_LEVEL);
	if (!gd_w || lv < 1 || lv > 4)
		return;
	string sh = strcat("qdc_ceil", ftos(lv));
	vector tint = '0.5 0.55 0.65';
	if (lv == 2) tint = '0.5 0.45 0.35';
	if (lv == 3) tint = '0.75 0.4 0.38';
	if (lv == 4) tint = '0.65 0.4 0.28';
	float px = floor((player_org_x - gd_ox) / QDC_TILE), py = floor((player_org_y - gd_oy) / QDC_TILE);
	float x, y, from;
	for (y = max(0, py - CEIL_FAR); y < min(gd_h, py + CEIL_FAR); y++)
	{
		from = -1;
		float last = min(gd_w, px + CEIL_FAR);
		for (x = max(0, px - CEIL_FAR); x <= last; x++)
		{
			float open = (x < last && Grid_At(x, y) != '#');
			if (open && from < 0)
				from = x;
			if (!open && from >= 0)
			{
				Ceiling_Strip(sh, from, x, y, tint);
				from = -1;
			}
		}
	}
}
