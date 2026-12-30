// trees.qc
// Everything that only stands about in the Tithewood and around Marrowby:
// thousands of trees, ferns and stumps. The server never hears of them. They
// come from qdc/data/maps/<map>_trees.txt (written by tools/qmap.py), sorted
// into squares, and only the squares around the hero are drawn.

#define TREE_SQUARE 512
#define TREE_KINDS 64
#define TREE_FIELDS 6         // kind, size, turn, x, y, z

float tree_n;
float tree_w, tree_h, tree_ox, tree_oy;
string tree_map;
float *tree_at;               // TREE_FIELDS for each
float *tree_from;             // where each square's begin
entity tree_kind[TREE_KINDS];

.float tree_moves;            // so many pictures, five a second
void Trees_Load()
{
	float i, k, b, last = -1;
	string s;
	tree_map = strzone(mapname);
	tree_n = 0;
	float f = fopen(strcat("maps/", mapname, "_trees.txt"), FILE_READ);
	if (f < 0)
		return;
	tokenize(fgets(f));
	tree_w = stof(argv(0));
	tree_h = stof(argv(1));
	tree_ox = stof(argv(2));
	tree_oy = stof(argv(3));
	float n = stof(argv(4));
	tree_at = (float*)memalloc(n * TREE_FIELDS * sizeof(float));
	tree_from = (float*)memalloc((tree_w * tree_h + 1) * sizeof(float));
	k = min(TREE_KINDS, tokenize(fgets(f)));
	for (i = 0; i < k; i++)
	{
		entity e = spawn();
		setmodel(e, strcat("progs/qdc_", argv(i), ".mdl"));
		e.drawmask = 0;
		e.tree_moves = (argv(i) == "spit") ? 24 : ((argv(i) == "stew") ? 12 : 0);       // supper
		tree_kind[i] = e;
	}
	while ((s = fgets(f)) && tree_n < n)
	{
		if (tokenize(s) < 7)
			continue;
		b = stof(argv(0));
		while (last < b)
		{
			last++;
			tree_from[last] = tree_n;
		}
		for (i = 0; i < TREE_FIELDS; i++)
			tree_at[tree_n * TREE_FIELDS + i] = stof(argv(i + 1));
		tree_n++;
	}
	while (last < tree_w * tree_h)
	{
		last++;
		tree_from[last] = tree_n;
	}
	fclose(f);
}

void Trees_Draw()
{
	if (mapname != tree_map)
		Trees_Load();
	if (!tree_n)
		return;
	// From above the view runs a long way north, not far south
	float wide = cam_first ? 1500 : 1000, north = cam_first ? 1500 : 1250, south = cam_first ? 1500 : 620;
	if (view_far || view_pitch || view_yaw)
	{
		wide = 1500;                      // (it looks further, and round a corner: views.qc)
		north = 1900;
		south = 900;
	}
	float x1 = player_org_x - wide, x2 = player_org_x + wide, y1 = player_org_y - south, y2 = player_org_y + north;
	float a = max(0, floor((x1 - tree_ox) / TREE_SQUARE)), b = min(tree_w - 1, floor((x2 - tree_ox) / TREE_SQUARE));
	float c = max(0, floor((y1 - tree_oy) / TREE_SQUARE)), d = min(tree_h - 1, floor((y2 - tree_oy) / TREE_SQUARE));
	float i, x, y, end, j;
	vector o;
	makevectors(getproperty(VF_ANGLES));
	vector fwd = v_forward;
	for (y = c; y <= d; y++)
		for (x = a; x <= b; x++)
		{
			end = tree_from[y * tree_w + x + 1];
			for (i = tree_from[y * tree_w + x]; i < end; i++)
			{
				j = i * TREE_FIELDS;
				o_x = tree_at[j + 3];
				o_y = tree_at[j + 4];
				if (o_x < x1 || o_x > x2 || o_y < y1 || o_y > y2)
					continue;
				o_z = tree_at[j + 5];
				if ((o - cam_origin) * fwd < -120)
					continue;
				entity e = tree_kind[tree_at[j]];
				e.origin = o;
				e.scale = tree_at[j + 1];
				e.angles_y = tree_at[j + 2];
				// Only what stands close throws a shadow: the lamps don't reach further
				e.renderflags = (vlen(o - player_org) > 420) ? RF_NOSHADOW : 0;
				if (e.tree_moves)
				{
					float t = time * 5;
					e.frame2 = floor(t) % e.tree_moves;
					e.frame = (e.frame2 + 1) % e.tree_moves;
					e.lerpfrac = 1 - (t - floor(t));         // (how much of frame2)
				}
				addentity(e);
			}
		}
}
