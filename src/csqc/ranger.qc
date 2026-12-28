// ranger.qc
// The heroes are the original Quake ranger with things done to him. His shape
// and skin belong to id Software, so they aren't in this project: the first
// time the game starts it takes them from the player's own copy of Quake,
// stands him the way our animations need (rangerfit.qc), dirties his skin
// (heroes/<class>.tint), and writes the finished models into the data folder.
// heroes/*.rig, from tools/ranger.py, hold everything else: the gear, the
// bones and all the movement, with a gap for him.
// Somebody without the original (LibreQuake, say) sees our own bodies instead.

#define RG_MADE "8"         // change this when the files need making again

int *rg_file;               // progs/player.mdl
int *Rg_Read(string name, __out int size)
{
	int *b;
	filestream f = fopen(name, FILE_READ);
	size = 0;
	if (f < 0)
		return (int*)0;
	size = fsize(f);
	b = (int*)memalloc(size + 8);
	fread(f, (void*)b, size);
	fclose(f);
	return b;
}

int Rg_Byte(int *b, int i)
{
	return (b[i >> 2] >> ((i & 3) * 8)) & 255;
}

float Rg_Rig(string name)
{
	int size, i, k, n, bits, v, q, back;
	int *b = Rg_Read(strcat("heroes/qdc_", name, ".rig"), size);
	if (!size)
		return FALSE;
	int total = b[0];
	int *m = b + 1;                              // the model
	float *mf = (float*)m;
	int *g = b + 1 + total / 4;                  // the notes behind it
	int at = g[0] / 4, uv = g[1] / 4, nor = g[2] / 4, tr = g[3] / 4, first = g[4], np = g[5], nt = g[6];
	int *pt = g + 7;
	int *his = g + 7 + np;
	int *slot = (int*)memalloc(RG_POINTS * 8);   // where each of his points went, front and back
	float *sf = (float*)(rg_file + 2);
	vector sc = [sf[0], sf[1], sf[2]], org = [sf[3], sf[4], sf[5]];
	float *sum = (float*)memalloc(RG_POINTS * 12);

	for (i = 0; i < np; i++)
	{
		bits = pt[i];
		v = bits & 0xfff;
		back = (bits >> 12) & 1;
		int sa = (bits >> 16) & 15, sb = (bits >> 20) & 15;
		float w = (float)((bits >> 24) & 15) * 0.25;
		slot[v * 2 + back] = i;
		q = rg_file[RG_FRAME + v];
		vector p = org + [(float)(q & 255) * sc_x, (float)((q >> 8) & 255) * sc_y, (float)((q >> 16) & 255) * sc_z];
		vector o = [rg_turn[sa * 4] * p, rg_turn[sa * 4 + 1] * p, rg_turn[sa * 4 + 2] * p] + rg_turn[sa * 4 + 3];
		if (w < 1)
			o = o * w + ([rg_turn[sb * 4] * p, rg_turn[sb * 4 + 1] * p, rg_turn[sb * 4 + 2] * p] + rg_turn[sb * 4 + 3]) * (1 - w);
		mf[at + i * 3] = o_x;
		mf[at + i * 3 + 1] = o_y;
		mf[at + i * 3 + 2] = o_z;
		mf[uv + i * 2] = ((float)rg_file[RG_ST + v * 3 + 1] + 0.5) / RG_W + back * 0.5;
		mf[uv + i * 2 + 1] = ((float)rg_file[RG_ST + v * 3 + 2] + 0.5) / RG_H;
	}
	for (i = 0; i < nt; i++)
	{
		int t = RG_TRI + his[i] * 4, s[3];
		vector c[3];
		for (k = 0; k < 3; k++)
		{
			v = rg_file[t + 1 + k];
			back = (!rg_file[t] && rg_file[RG_ST + v * 3]) ? 1 : 0;
			s[k] = slot[v * 2 + back];
			m[tr + i * 3 + k] = first + s[k];
			n = at + s[k] * 3;
			c[k] = [mf[n], mf[n + 1], mf[n + 2]];
		}
		vector fn = crossproduct(c[2] - c[0], c[1] - c[0]);
		for (k = 0; k < 3; k++)
		{
			v = rg_file[t + 1 + k];
			sum[v * 3] += fn_x;
			sum[v * 3 + 1] += fn_y;
			sum[v * 3 + 2] += fn_z;
		}
	}
	for (i = 0; i < np; i++)
	{
		v = pt[i] & 0xfff;
		vector no = normalize([sum[v * 3], sum[v * 3 + 1], sum[v * 3 + 2]]);
		mf[nor + i * 3] = no_x;
		mf[nor + i * 3 + 1] = no_y;
		mf[nor + i * 3 + 2] = no_z;
	}
	filestream f = fopen(strcat("qdc_", name, ".iqm"), FILE_WRITE);
	if (f >= 0)
	{
		fwrite(f, (void*)m, total);
		fclose(f);
	}
	memfree(sum);
	memfree(slot);
	memfree(b);
	return (f >= 0);
}

float Rg_Skin(string name, int *pal)
{
	int size, i, n = RG_W * RG_H, c;
	int *t = Rg_Read(strcat("heroes/", name, ".tint"), size);
	if (size != n * 4)
		return FALSE;
	int *out = (int*)memalloc(n * 4 + 20);
	out[0] = 0x00020000;                         // a .tga header is 18 bytes; two of a comment make it 20
	out[0] = 2 | (2 << 16);
	out[1] = 0;
	out[2] = 0;
	out[3] = RG_W | (RG_H << 16);
	out[4] = 32 | (0x28 << 8);
	for (i = 0; i < n; i++)
	{
		c = Rg_Byte(rg_file, 88 + i) * 3;
		float r = Rg_Byte(pal, c), g = Rg_Byte(pal, c + 1), b = Rg_Byte(pal, c + 2);
		int k = t[i];
		float grey = (float)((k >> 24) & 255) / 255, l = (r * 0.35 + g * 0.5 + b * 0.15) * grey;
		grey = 1 - grey;
		r = min(255, (r * grey + l) * (float)(k & 255) / 128);
		g = min(255, (g * grey + l) * (float)((k >> 8) & 255) / 128);
		b = min(255, (b * grey + l) * (float)((k >> 16) & 255) / 128);
		out[5 + i] = (int)b | ((int)g << 8) | ((int)r << 16) | (255 << 24);
	}
	filestream f = fopen(strcat("qdc_", name, ".tga"), FILE_WRITE);
	if (f >= 0)
	{
		fwrite(f, (void*)out, n * 4 + 20);
		fclose(f);
	}
	memfree(out);
	memfree(t);
	return (f >= 0);
}

// Is what we made last time still there and up to date?
float Rg_Made(string id)
{
	filestream f = fopen("qdc_ranger.txt", FILE_READ);
	if (f < 0)
		return FALSE;
	string was = fgets(f);
	fclose(f);
	return (was == id);
}

void Ranger_Init()
{
	int size, psize, i, sum = 0;
	float j;
	ranger_ok = FALSE;
	rg_file = Rg_Read("progs/player.mdl", size);
	if (!size)
		return;
	if (size < 100000 || rg_file[13] != RG_W || rg_file[14] != RG_H || rg_file[15] != RG_POINTS || rg_file[16] != RG_TRIS || rg_file[17] != RG_FRAMES)
	{
		memfree(rg_file);                        // some other player model
		return;
	}
	for (i = 0; i < RG_POINTS; i++)
		sum = sum * 31 + rg_file[RG_FRAME + i];
	string id = sprintf("%s %i", RG_MADE, sum);
	ranger_ok = Rg_Made(id);
	if (!ranger_ok)
	{
		int *pal = Rg_Read("gfx/palette.lmp", psize);
		ranger_ok = (psize >= 768);
		for (j = 1; j <= 5 && ranger_ok; j++)
		{
			string nm = Hero_Class(j);
			ranger_ok = Rg_Skin(nm, pal) && Rg_Rig(nm) && Rg_Rig(strcat(nm, "_l")) && Rg_Rig(strcat(nm, "_a"));
		}
		// and once more for the title screen, sitting down (title.qc)
		ranger_ok = ranger_ok && Rg_Skin("porch", pal) && Rg_Rig("porch") && Rg_Rig("porch_l");
		if (psize)
			memfree(pal);
		filestream f = ranger_ok ? fopen("qdc_ranger.txt", FILE_WRITE) : -1;
		if (f >= 0)
		{
			fputs(f, id);
			fclose(f);
		}
	}
	memfree(rg_file);
	if (ranger_ok)
		for (j = 1; j <= 5; j++)
		{
			precache_model(Hero_Model(j, ""));
			precache_model(Hero_Model(j, "_l"));
			precache_model(Hero_Model(j, "_a"));
		}
}
