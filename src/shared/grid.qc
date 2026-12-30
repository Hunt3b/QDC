// grid.qc
// The tiles of a random level, for both the server (which places things on
// them) and the client (minimap, clicking on the floor).
//
// A level is a grid of cells, each 16 x 16 tiles. The kit file
// (qdc/data/maps/<map>.txt, written by tools/rooms.py) says what every room
// looks like; the layout (sent as an entity, written by
// ssqc/generate.qc) says which room is in which cell and how they connect.

#define CELL 16                 // tiles along a cell's side
#define CELL_UNITS 1024
#define CELLS_MAX 48
#define GRID_MAX 24576          // tiles in a level
#define KIT_MAX 72              // rooms in a kit
#define KIT_TILES 18432         // KIT_MAX * 16 * 16
#define KIT_ROWS 1152           // KIT_MAX * 16

// How two neighbouring cells connect
#define LINK_NONE 0
#define LINK_WAY 1              // an open doorway
#define LINK_OPEN 2             // no wall at all
#define LINK_DOOR 3
#define LINK_CRACK 4            // a cracked wall; blast it

float kit_n;
string kit_name[KIT_MAX];
float kit_mask[KIT_MAX];        // corridors and odd rooms: the sides they reach (1 east, 2 north, 4 west, 8 south)
float kit_px[KIT_MAX], kit_py[KIT_MAX];        // the special spot, -1 = none
float kit_deep[KIT_MAX];        // how far down it is to the bottom of its pits, 0 = they are shallow
float kit_tall[KIT_MAX];        // has more than one floor
float kit_in[KIT_ROWS];         // walls that stand inside the room (tools/rooms.py): a bit for each tile of a row
#ifdef CSQC
float *kit_tile;                // the client keeps the big ones out of csprogs.dat: see Map_Memory
#else
float kit_tile[KIT_TILES];
#endif

float cw, ch;                   // cells
float cell_room[CELLS_MAX];     // which room, -1 = nothing here
float cell_e[CELLS_MAX], cell_n[CELLS_MAX];    // link to the cell east / north
float cell_secret[CELLS_MAX];
float cell_place[CELLS_MAX];    // what sort of place: a letter from tools/plans.py, 'c' = just a passage

float gd_w, gd_h, gd_ox, gd_oy; // tiles, and where the first one is
#ifdef CSQC
float *gd_t;
#else
float gd_t[GRID_MAX];           // a character per tile, as in rooms.py, plus D door, X cracked wall
#endif

// Reads a kit's rooms. Lines this doesn't know go to Kit_Line.
void Kit_Line(string s, float room);
float Grid_Height(float c);
float Kit_Load(string map)
{
	float f = fopen(strcat("maps/", map, ".txt"), FILE_READ);
	if (f < 0)
		return FALSE;
	kit_n = 0;
	string s;
	float x, y;
	while ((s = fgets(f)))
	{
		string c = substring(s, 0, 2);
		if (c == "R ")
		{
			tokenize(s);
			kit_name[kit_n] = strzone(argv(1));
			kit_mask[kit_n] = (substring(argv(1), 0, 1) == "-") ? stof(argv(2)) : 0;
			kit_px[kit_n] = -1;
			kit_tall[kit_n] = FALSE;
			kit_deep[kit_n] = 0;
			for (y = 0; y < CELL; y++)
			{
				kit_in[kit_n * CELL + y] = 0;
				s = fgets(f);
				for (x = 0; x < CELL; x++)
				{
					kit_tile[kit_n * 256 + y * CELL + x] = str2chr(s, x);
					if (fabs(Grid_Height(str2chr(s, x))) > 60)
						kit_tall[kit_n] = TRUE;
				}
			}
			kit_n++;
		}
		else if (c == "P ")
		{
			tokenize(s);
			kit_px[kit_n - 1] = stof(argv(1));
			kit_py[kit_n - 1] = stof(argv(2));
		}
		else if (c == "D ")
			kit_deep[kit_n - 1] = stof(substring(s, 2, -1));
		else if (c == "I ")
		{
			tokenize(s);
			for (y = 0; y < CELL; y++)
				kit_in[(kit_n - 1) * CELL + y] = stof(argv(y + 1));
		}
		else
			Kit_Line(s, kit_n - 1);
	}
	fclose(f);
	return TRUE;
}

float Grid_At(float x, float y)
{
	if (x < 0 || y < 0 || x >= gd_w || y >= gd_h)
		return '#';
	return gd_t[y * gd_w + x];
}

float Grid_Solid(float c) { return (c == '#' || c == 'O' || c == 'X'); }

float Grid_Height(float c)
{
	if (c == 'm') return 32;
	if (c >= '1' && c <= '5') return (c - '0') * 16;
	if (c == 'w') return -16;
	if (c >= 'a' && c <= 'd') return ('a' - 1 - c) * 16;
	if (c == 'u') return 80;       // a high bridge; n and v are bridges at floor level
	if (c == 'l') return -64;      // lifts wait at the bottom
	return 0;
}

vector Grid_Pos(float x, float y)
{
	return [gd_ox + (x + 0.5) * QDC_TILE, gd_oy + (y + 0.5) * QDC_TILE, Grid_Height(Grid_At(floor(x), floor(y)))];
}

// The tile under a point in the world
float Grid_AtPoint(vector o)
{
	return Grid_At(floor((o_x - gd_ox) / QDC_TILE), floor((o_y - gd_oy) / QDC_TILE));
}

// How far down the pits are here
float Grid_Deep(vector o)
{
	float x = floor((o_x - gd_ox) / CELL_UNITS), y = floor((o_y - gd_oy) / CELL_UNITS);
	if (x < 0 || y < 0 || x >= cw || y >= ch || cell_room[y * cw + x] < 0)
		return 0;
	return kit_deep[cell_room[y * cw + x]];
}

// Is this tile a wall that stands inside its room, and not part of what's around it?
float Grid_Stands(float x, float y)
{
	if (x < 0 || y < 0 || x >= gd_w || y >= gd_h || kit_n <= 0)
		return FALSE;
	float r = cell_room[floor(y / CELL) * cw + floor(x / CELL)];
	if (r < 0)
		return FALSE;
	return floor(kit_in[r * CELL + y % CELL] / pow(2, x % CELL)) % 2;
}

// One tile of a side: i counts along it, 0-15.
float Link_Tile(float link, float i)
{
	if (i < 3 || i > 12 || link == LINK_NONE)
		return '#';
	if (link == LINK_OPEN)
		return '.';
	if (i < 7 || i > 8)
		return '#';
	return (link == LINK_DOOR) ? 'D' : ((link == LINK_CRACK) ? 'X' : '.');
}

// Corridors and odd rooms have their own walls. Only the two tiles of each way
// out can change.
void Grid_Mouth(float x, float y, float dx, float dy, float link)
{
	float i, t = (link == LINK_NONE) ? '#' : ((link == LINK_DOOR) ? 'D' : ((link == LINK_CRACK) ? 'X' : '.'));
	for (i = 7; i < 9; i++)
		gd_t[(y + dy * i) * gd_w + x + dx * i] = t;
	if (link != LINK_NONE)
		return;
	// Closed: fill the way up to it as well, or it's a niche that looks like a passage.
	float n, ix = dy ? (x % CELL ? -1 : 1) : 0, iy = dx ? (y % CELL ? -1 : 1) : 0;
	for (n = 1; n < 7; n++)
	{
		float a = x + ix * n, b = y + iy * n;
		if (Grid_Solid(gd_t[(b + dy * 7) * gd_w + a + dx * 7]) || Grid_Solid(gd_t[(b + dy * 8) * gd_w + a + dx * 8])
			|| gd_t[(b + dy * 6) * gd_w + a + dx * 6] != '#' || gd_t[(b + dy * 9) * gd_w + a + dx * 9] != '#')
			return;
		gd_t[(b + dy * 7) * gd_w + a + dx * 7] = gd_t[(b + dy * 8) * gd_w + a + dx * 8] = '#';
	}
}

// How many tiles deep a closed way out of this cell is filled. d: 0 east, 1 north, 2 west, 3 south.
float Grid_Plug(float c, float d)
{
	float bx = (c % cw) * CELL, by = floor(c / cw) * CELL, n;
	for (n = 0; n < 7; n++)
	{
		float a = (d == 0) ? 15 - n : ((d == 2) ? n : 7), b = (d == 1) ? 15 - n : ((d == 3) ? n : 7);
		if (gd_t[(by + b) * gd_w + bx + a] != '#')
			return n;
	}
	return n;
}

void Grid_Build()
{
	float cx, cy, x, y, c, r, i;
	gd_w = cw * CELL;
	gd_h = ch * CELL;
	gd_ox = -cw * CELL_UNITS / 2;
	gd_oy = -ch * CELL_UNITS / 2;
	for (cy = 0; cy < ch; cy++)
		for (cx = 0; cx < cw; cx++)
		{
			c = cy * cw + cx;
			r = cell_room[c];
			for (y = 0; y < CELL; y++)
				for (x = 0; x < CELL; x++)
					gd_t[(cy * CELL + y) * gd_w + cx * CELL + x] = (r < 0) ? '#' : kit_tile[r * 256 + y * CELL + x];
		}
	// The removable parts of the sides
	for (cy = 0; cy < ch; cy++)
		for (cx = 0; cx < cw; cx++)
		{
			c = cy * cw + cx;
			r = cell_room[c];
			if (r < 0)
				continue;
			float bx = cx * CELL, by = cy * CELL;
			if (kit_mask[r])
			{
				if (kit_mask[r] & 1) Grid_Mouth(bx + 15, by, 0, 1, cell_e[c]);
				if (kit_mask[r] & 2) Grid_Mouth(bx, by + 15, 1, 0, cell_n[c]);
				if (kit_mask[r] & 4) Grid_Mouth(bx, by, 0, 1, cx ? cell_e[c - 1] : 0);
				if (kit_mask[r] & 8) Grid_Mouth(bx, by, 1, 0, cy ? cell_n[c - cw] : 0);
				continue;
			}
			for (i = 3; i < 13; i++)
			{
				if (substring(kit_name[r], 0, 1) == "+" || kit_name[r] == "boss" || kit_name[r] == "boss2")
				{
					// The boss's hall has walls of its own; only its way in is a link.
					continue;
				}
				gd_t[(by + i) * gd_w + bx + 15] = Link_Tile(cell_e[c], i);
				gd_t[(by + i) * gd_w + bx] = Link_Tile(cx ? cell_e[c - 1] : 0, i);
				gd_t[(by + 15) * gd_w + bx + i] = Link_Tile(cell_n[c], i);
				gd_t[by * gd_w + bx + i] = Link_Tile(cy ? cell_n[c - cw] : 0, i);
			}
		}
}

// The layout as text: "w h rooms east north secret places", then map marks.
string Layout_Write()
{
	string a = "", e = "", n = "", s = "", p = "";
	float i;
	for (i = 0; i < cw * ch; i++)
	{
		a = strcat(a, (cell_room[i] < 0) ? "." : chr2str(48 + cell_room[i]));
		e = strcat(e, ftos(cell_e[i]));
		n = strcat(n, ftos(cell_n[i]));
		s = strcat(s, ftos(cell_secret[i]));
		p = strcat(p, chr2str(cell_place[i] ? cell_place[i] : 'c'));
	}
	return strcat(ftos(cw), " ", ftos(ch), " ", strcat(a, " ", e, " ", n, " ", strcat(s, " ", p)));
}

float Layout_Read(string l)
{
	if (tokenizebyseparator(l, " ") < 7)
		return FALSE;
	cw = stof(argv(0));
	ch = stof(argv(1));
	string a = argv(2), e = argv(3), n = argv(4), s = argv(5), p = argv(6);
	float i;
	for (i = 0; i < cw * ch; i++)
	{
		cell_room[i] = (substring(a, i, 1) == ".") ? -1 : str2chr(a, i) - 48;
		cell_e[i] = str2chr(e, i) - 48;
		cell_n[i] = str2chr(n, i) - 48;
		cell_secret[i] = str2chr(s, i) - 48;
		cell_place[i] = str2chr(p, i);
	}
	Grid_Build();
	return TRUE;
}

// Where a line going down into the level lands: on the floor, or on a wall it
// meets from the front. Starting inside a wall it first has to come out.
vector Grid_Ray(vector p, vector dir)
{
	float inside = TRUE, i, c, last = 0;
	for (i = 0; i < 400; i++)
	{
		c = Grid_AtPoint(p);
		if (Grid_Solid(c))
		{
			if (!inside && p_z < 190)      // the walls are 192 high
				return p - dir * 6;
		}
		else
		{
			if (p_z <= Grid_Height(c) && !inside && c != last && Grid_Height(c) - p_z > 14)
				return p - dir * 6;        // the side of a raised floor
			inside = FALSE;
			last = c;
			if (p_z <= Grid_Height(c))
				return p + dir * ((Grid_Height(c) - p_z) / dir_z);
		}
		if (p_z < -100)
			return p - dir * (p_z / dir_z);
		p = p + dir * 8;
	}
	return p;
}


// --- places (tools/plans.py) ---------------------------------------------------
// What the plan file says about each letter: name, rooms, packs, what stands there.
#define PLACES_MAX 64
string place_name[PLACES_MAX], place_rooms[PLACES_MAX], place_packs[PLACES_MAX], place_stuff[PLACES_MAX];
#define Place_Slot(c) ((c) - 64)
float Places_Load(string map)
{
	string s;
	float i;
	float f = fopen(strcat("maps/", map, "_plan.txt"), FILE_READ);
	if (f < 0)
		return FALSE;
	for (i = 0; i < PLACES_MAX; i++)
		place_name[i] = place_rooms[i] = place_packs[i] = place_stuff[i] = "";
	while ((s = fgets(f)))
		if (substring(s, 0, 6) == "place|")
		{
			tokenizebyseparator(s, "|");
			i = Place_Slot(str2chr(argv(1), 0));
			place_name[i] = strzone(argv(2));
			place_rooms[i] = strzone(strcat(argv(3), " "));
			place_packs[i] = strzone(argv(4));
			place_stuff[i] = strzone(argv(5));
		}
	fclose(f);
	return TRUE;
}
