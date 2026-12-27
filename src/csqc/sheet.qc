// sheet.qc
// The character screen (C): the hero as they stand now, with everything they wear
// and everything that has been sewn onto them, to be turned about with the mouse;
// and beside them all the numbers in one place. The server works the numbers out
// (Sheet_Send in ssqc/skills.qc) and sends them as lines:
//     #heading     name|value     *a power, in words

var float sheet_yaw = 320, sheet_tilt = 4, sheet_far = 1;       // how the hero is turned, and how near
float sheet_gx, sheet_gy;           // the mouse has hold of them
float sheet_pose, sheet_since;                  // 0 at rest, 1 running, 2 fighting
float sheet_measure, sheet_room, sheet_over;    // when to measure again; the column under the cursor
float sheet_fs[2], sheet_more[2], sheet_down[2]; // letters, what does not fit, how far it is moved
float sheet_hover;                              // the button under the cursor, 1 to 4
vector sheet_pos, sheet_size, sheet_box, sheet_boxsize;
entity doll;                                    // stands in for the heroview while it is drawn
#define DOLL_W 640
#define DOLL_H 896

void Sheet_Init()
{
	shaderforname("qdc_dollpic", "{\nnomipmaps\n{\nmap $rt:qdc_doll\nrgbgen vertex\n}\n}");
	shaderforname("qdc_dollfloor", "{\ncull disable\n{\nmap gfx/qdc/panel.tga\nrgbgen vertex\n}\n}");
	shaderforname("qdc_dollglow", "{\ncull disable\n{\nmap $whiteimage\nrgbgen vertex\nalphagen vertex\nblendfunc blend\n}\n}");
}

void Sheet_Close()
{
	if (sheet_open)
		localcmd("cmd qdc_sheet 0\n");
	sheet_open = sheet_grab = FALSE;
}

void Sheet_Toggle()
{
	if (sheet_open)
	{
		Sheet_Close();
		return;
	}
	sheet_open = TRUE;
	sheet_since = time;
	sheet_grab = FALSE;
	has_dest = FALSE;
	inv_open = set_open = sk_open = FALSE;
	Talk_Close();
	localcmd("cmd qdc_sheet 1\n");
}

float Sheet_Click(float button)
{
	if (!sheet_open)
		return FALSE;
	if (!Inv_CursorIn(sheet_pos, sheet_size))
	{
		Sheet_Close();
		return TRUE;
	}
	if (button != 1)
		return TRUE;
	if (sheet_hover == 4)
		Sheet_Close();
	else if (sheet_hover)
	{
		sheet_pose = sheet_hover - 1;
		sheet_since = time;
	}
	else if (Inv_CursorIn(sheet_box, sheet_boxsize))
	{
		sheet_grab = TRUE;
		sheet_gx = cursor_pos_x;
		sheet_gy = cursor_pos_y;
	}
	return TRUE;
}

// TRUE if the key was for us
float Sheet_Key(float k, float act)
{
	if (!sheet_open)
		return FALSE;
	if (k == K_MWHEELUP || k == K_MWHEELDOWN)
	{
		if (sheet_over)
			sheet_down[sheet_over - 1] += (k == K_MWHEELUP) ? -40 : 40;
		else
			sheet_far = bound(0.35, sheet_far * ((k == K_MWHEELUP) ? 0.88 : 1.14), 1.25);
		return TRUE;
	}
	if (k == K_ESCAPE || act == ACT_SHEET)
	{
		Sheet_Close();
		return TRUE;
	}
	if (act == ACT_INV || act == ACT_SKILLS || act == ACT_SETTINGS)
		Sheet_Close();             // and on to the other screen
	return FALSE;
}

// The hero, with everything on, standing at the middle of nowhere.
void Doll_Add(entity e, float c)
{
	float set = Hero_Set(c, e.hv_main, e.hv_off), t = time - sheet_since, rest, la = LEG_STAND, lb = LEG_STAND, lf = 0, k, n;
	vector uo = '0 0 0';
	if (!doll)
	{
		doll = spawn();
		doll.classname = "doll";
	}
	rest = set + floor(time * 6) % HA_STANDN;
	Pose(rest, set + (floor(time * 6) + 1) % HA_STANDN, time * 6 - floor(time * 6));
	if (sheet_pose == 1)
	{
		k = t * 1.7;
		k -= floor(k);
		n = floor(k * HA_RUNN);
		Pose(set + HA_STANDN + n, set + HA_STANDN + (n + 1) % HA_RUNN, k * HA_RUNN - n);
		n = floor(k * HA_LEGRUNN);
		la = LEG_RUN + n;
		lb = LEG_RUN + (n + 1) % HA_LEGRUNN;
		lf = k * HA_LEGRUNN - n;
		uo_z = fabs(sin(k * M_PI * 2)) * 1.6 - 0.8;
	}
	else if (sheet_pose == 2)
	{
		// Their three blows, one after the other, over and over
		k = t / 0.62;
		n = floor(k / 1.8) % 3;
		doll.hv_hand = n + 1;
		doll.hv_rested = TRUE;
		doll.hv_k = k - floor(k / 1.8) * 1.8;
		Hero_SwingFrames(doll, set);
		if (doll.hv_k < 1.7)
			Hero_SwingPose(doll, doll.hv_k, rest);
		lb = LEG_STEP + ((n == 2) ? 2 : n);
		lf = Smooth(0.12, 0.34, doll.hv_k) * (1 - Smooth(0.7, 1.4, doll.hv_k)) * ((set == HA_GUN) ? 0.55 : 1);
		uo_z = -ha_drop[lb - LEG_STEP + ((c == 3) ? 4 : 0) + (ranger_ok ? 8 : 0)] * lf;
	}
	hv_show = TRUE;
	Hero_Half(Hero_Model(c, "_l"), la, lb, lf, [0, 0, (sheet_pose == 2) ? uo_z : 0], sheet_yaw, 1, '1 1 1', 1);
	Hero_Half(Hero_Model(c, ""), Hero_Local(c, hp_a), Hero_Local(c, hp_b), hp_lf, uo, sheet_yaw, 1, '1 1 1', 1);
	if (e.hv_grafts)
	{
		Hero_Hand(1, hp_a, hp_b, hp_lf, sheet_yaw, 1);
		Graft_Hero(hv_body, e.hv_grafts, ranger_ok, 1, 1, FALSE, uo + hw_org);
	}
	Hero_Weapon(e.hv_main, e.hv_mainlook, 0, hp_a, hp_b, hp_lf, uo, sheet_yaw, 1, 1);
	if (e.hv_off)
		Hero_Weapon(e.hv_off, e.hv_offlook, 1, hp_a, hp_b, hp_lf, uo, sheet_yaw, 1, 1);
	hv_show = FALSE;
}

// What they stand on: an iron plate, lit from above, that ends in the dark, and a
// dull red glow behind it.
void Doll_Stand()
{
	float i, a, r = 74;
	vector o = '0 0 -24', p, q, fwd, side;
	fwd = [cos(sheet_yaw * M_PI / 180), sin(sheet_yaw * M_PI / 180), 0];
	side = [-fwd_y, fwd_x, 0];
	for (i = 0; i < 24; i++)
	{
		a = i * M_PI / 12;
		p = fwd * cos(a) + side * sin(a);
		q = fwd * cos(a + M_PI / 12) + side * sin(a + M_PI / 12);
		R_BeginPolygon("qdc_dollfloor", 0);
		R_PolygonVertex(o, '0.5 0.5 0', '0.95 0.85 0.75', 1);
		R_PolygonVertex(o + p * r, [0.5 + cos(a) * 0.42, 0.5 + sin(a) * 0.42, 0], '0.06 0.045 0.045', 1);
		R_PolygonVertex(o + q * r, [0.5 + cos(a + M_PI / 12) * 0.42, 0.5 + sin(a + M_PI / 12) * 0.42, 0], '0.06 0.045 0.045', 1);
		R_EndPolygon();
		// the glow, far behind them, always facing us
		p = [-150, cos(a) * 95, 14 + sin(a) * 120];
		q = [-150, cos(a + M_PI / 12) * 95, 14 + sin(a + M_PI / 12) * 120];
		R_BeginPolygon("qdc_dollglow", 0);
		R_PolygonVertex([-150, 0, 14], '0 0 0', '0.3 0.09 0.06', 1);
		R_PolygonVertex(p, '0 0 0', '0.03 0.02 0.02', 0);
		R_PolygonVertex(q, '0 0 0', '0.03 0.02 0.02', 0);
		R_EndPolygon();
	}
}

// Drawn into a picture first, like the face on the bar. Must come after everything
// that uses project(), because it moves the camera.
void Doll_Draw()
{
	float c = getstatf(STAT_QDC_CLASS);
	entity e;
	for (e = find(world, classname, "heroview"); e; e = find(e, classname, "heroview"))
		if (e.hv_ent == player_localentnum)
			break;
	if (!e || !c)
		return;
	if (sheet_grab)
	{
		sheet_yaw = anglemod(sheet_yaw + (cursor_pos_x - sheet_gx) * 260 / sheet_boxsize_x);
		sheet_tilt = bound(-30, sheet_tilt + (cursor_pos_y - sheet_gy) * 90 / sheet_boxsize_y, 50);
		sheet_gx = cursor_pos_x;
		sheet_gy = cursor_pos_y;
	}
	float d = 132 * sheet_far, a = sheet_tilt * M_PI / 180;
	vector full = [DOLL_W, DOLL_H, 0];
	// Close up you look at their face, from further off at all of them
	vector at = [0, 0, 3 + 16 * bound(0, (1 - sheet_far) / 0.65, 1)];
	clearscene();
	setproperty(VF_RT_DESTCOLOUR, "qdc_doll", 1f, full);
	setproperty(VF_RT_DEPTH, "qdc_doll_d", 5f, full);
	setproperty(VF_DRAWWORLD, 0);
	setproperty(VF_MIN, '0 0 0');
	setproperty(VF_SIZE, full);
	setproperty(VF_MINDIST, 4);
	setproperty(VF_FOV, [25.4, 35, 0]);
	setproperty(VF_ORIGIN, at + [cos(a) * d, 0, sin(a) * d]);
	setproperty(VF_ANGLES, [sheet_tilt, 180, 0]);
	Doll_Stand();
	Doll_Add(e, c);
	renderscene();
	setproperty(VF_RT_DEPTH, "");
	setproperty(VF_RT_DESTCOLOUR, "");
	drawpic(sheet_box, "qdc_dollpic", sheet_boxsize, '1 1 1', 1, 0);
}

// ---------------------------------------------------------------------------
// The words
// ---------------------------------------------------------------------------
string Slot_Label(float s)
{
	switch (s)
	{
	case 1: return "Weapon";
	case 11: return "Off hand";
	case 9: return "Found";
	case 2: return "Head";
	case 3: return "Chest";
	case 4: return "Hands";
	case 12: return "Belt";
	case 5: return "Feet";
	case 8: return "Relic";
	}
	return "Ring";
}

float Sheet_Head(vector p, string s, float wide, float fs)
{
	Inv_Text(p, s, fs * 1.12, '1 0.7 0.36');
	drawfill(p + [0, fs * 1.45, 0], [wide, max(1, fs * 0.1), 0], '0.42 0.3 0.18', 0.9, 0);
	return fs * 1.95;
}

// What the server sent. Returns how much room it took.
float Sheet_Numbers(vector p, float wide, float fs)
{
	float n = tokenizebyseparator(sheet_text, "\n"), i, y = 0, lw, vw;
	string name;
	for (i = 0; i < n; i++)
	{
		tokenizebyseparator(sheet_text, "\n");
		string s = argv(i), c = substring(s, 0, 1), v;
		if (s == "")
			continue;
		if (c == "#")
			y += (y ? fs * 0.7 : 0) + Sheet_Head(p + [0, y + (y ? fs * 0.7 : 0), 0], substring(s, 1, -1), wide, fs);
		else if (c != "*" && tokenizebyseparator(s, "|") > 1)
		{
			v = argv(1);
			name = argv(0);
			lw = Text_Width(name, FALSE, [fs, fs, 0]) + fs;
			vw = Text_Width(v, FALSE, [fs, fs, 0]);
			Inv_Text(p + [0, y, 0], name, Text_Fit(name, fs, wide), '0.72 0.64 0.52');
			if (lw + vw > wide)
				y += fs * 1.2;                    // no room beside each other
			if (vw > wide - fs)
				y += Hud_Wrap(p + [fs, y, 0], v, fs, wide - fs, '0.95 0.88 0.74') + fs * 0.03;
			else
			{
				Inv_Text(p + [wide - vw, y, 0], v, fs, '0.95 0.88 0.74');
				y += fs * 1.28;
			}
		}
	}
	return y;
}

float Sheet_Worn(vector p, float wide, float fs)
{
	float y, i, k, n, any, c = getstatf(STAT_QDC_CLASS), lab;
	lab = Text_Width("Off hand", FALSE, [fs, fs, 0]) + fs;
	y = Sheet_Head(p, "WORN", wide, fs);
	string order = "1 11 9 2 3 4 12 5 8 6 7";
	for (k = 0; k < 11; k++)
	{
		tokenize(order);
		n = stof(argv(k));
		for (i = 0; i < inv_count && inv_equip[i] != n; i++)
			;
		any = (i < inv_count);
		if (!any && (n == 11 || n == 9))
			continue;
		Inv_Text(p + [0, y, 0], Slot_Label(n), fs, '0.56 0.49 0.4');
		if (any)
			y += Hud_Wrap(p + [lab, y, 0], inv_name[i], fs, wide - lab, Rarity_Color(inv_rarity[i]));
		else
		{
			Inv_Text(p + [lab, y, 0], "nothing", fs, '0.4 0.36 0.32');
			y += fs * 1.25;
		}
	}
	// Powers, and sets that help
	any = FALSE;
	n = tokenizebyseparator(sheet_text, "\n");
	for (i = 0; i < n; i++)
	{
		tokenizebyseparator(sheet_text, "\n");
		string s = argv(i);
		if (substring(s, 0, 1) != "*")
			continue;
		if (!any)
		{
			y += fs * 0.7;
			y += Sheet_Head(p + [0, y, 0], "POWERS", wide, fs);
		}
		any = TRUE;
		y += Hud_Wrap(p + [0, y, 0], substring(s, 1, -1), fs, wide, '0.95 0.62 0.3') + fs * 0.15;
	}
	any = FALSE;
	for (i = 0; i < PLACES; i++)
	{
		k = My_Part(i);
		if (!k)
			continue;
		if (!any)
		{
			y += fs * 0.7;
			y += Sheet_Head(p + [0, y, 0], "SEWN ONTO YOU", wide, fs);
		}
		any = TRUE;
		Inv_Text(p + [0, y, 0], Place_Name(i), fs, '0.56 0.49 0.4');
		y += Hud_Wrap(p + [lab, y, 0], strcat(Part_Name(k), " ", Grade_Name(My_Grade(i))), fs, wide - lab, '0.95 0.4 0.3');
	}
	any = FALSE;
	string all = "";
	for (i = 0; i < SKILLS; i++)
	{
		n = Skill_Exists(c, i) ? Sk_Rank(i) : 0;
		if (n)
			all = strcat(all, (all != "") ? ", " : "", Skill_Name(c, i), " ", ftos(n));
	}
	if (all != "")
	{
		y += fs * 0.7;
		y += Sheet_Head(p + [0, y, 0], "SKILLS", wide, fs);
		y += Hud_Wrap(p + [0, y, 0], all, fs, wide, '0.75 0.8 0.9');
	}
	return y;
}

void Sheet_Draw(float w, float h, float u)
{
	float c = getstatf(STAT_QDC_CLASS), i, fs, room, need;
	sheet_hover = 0;
	if (!sheet_open)
		return;
	if (!c || inv_open || set_open || sk_open)
	{
		Sheet_Close();
		return;
	}
	float ku = min(u, w / 590);
	u = ku;
	sheet_size = [572 * u, min(318 * u, h - 64 * u), 0];
	sheet_pos = [(w - sheet_size_x) / 2, max(4 * u, (h - 50 * u - sheet_size_y) * 0.4), 0];
	drawfill(sheet_pos + [4 * u, 5 * u, 0], sheet_size, '0 0 0', 0.45, 0);
	drawfill(sheet_pos, sheet_size, '0.055 0.038 0.032', 0.97, 0);
	Frame_Draw(sheet_pos, sheet_size, u, 1);

	string who = strcat(getplayerkeyvalue(player_localnum, "name"), ", level ", strcat(ftos(getstatf(STAT_QDC_LVL)), " ", Class_Title(c)));
	Inv_Text(sheet_pos + [12 * u, 10 * u, 0], who, Text_Fit(who, 9.5 * u, sheet_size_x - 24 * u), Class_Color(c));
	vector bp = sheet_pos + [12 * u, 24 * u, 0];
	float bw = sheet_size_x - 24 * u;
	drawfill(bp, [bw, 4 * u, 0], '0.12 0.09 0.07', 1, 0);
	drawfill(bp, [bw * getstatf(STAT_QDC_XP), 4 * u, 0], '0.62 0.36 0.12', 1, 0);

	sheet_box = sheet_pos + [12 * u, 34 * u, 0];
	sheet_boxsize_y = sheet_size_y - 62 * u;
	sheet_boxsize_x = sheet_boxsize_y * DOLL_W / DOLL_H;
	Doll_Draw();
	Frame_Draw(sheet_box - [u, u, 0], sheet_boxsize + [2 * u, 2 * u, 0], u * 0.7, 1);
	string hint = "Drag to turn, wheel to come closer";
	Inv_Text(sheet_box + [(sheet_boxsize_x - Text_Width(hint, FALSE, [5.4 * u, 5.4 * u, 0])) / 2, sheet_boxsize_y - 10 * u, 0], hint, 5.4 * u, '0.6 0.53 0.44');

	// Buttons under the hero
	vector p = [sheet_box_x, sheet_pos_y + sheet_size_y - 21 * u, 0];
	for (i = 1; i <= 4; i++)
	{
		string t = (i == 1) ? "At rest" : ((i == 2) ? "Running" : ((i == 3) ? "Fighting" : strcat("Close (", Key_For(ACT_SHEET), ")")));
		float tw = Text_Width(t, FALSE, [6.6 * u, 6.6 * u, 0]);
		if (i == 4)
			p_x = sheet_pos_x + sheet_size_x - tw - 22 * u;
		float over = Inv_CursorIn(p, [tw + 10 * u, 13 * u, 0]), on = (sheet_pose == i - 1);
		if (over)
			sheet_hover = i;
		drawfill(p, [tw + 10 * u, 13 * u, 0], over ? '0.55 0.1 0.05' : (on ? '0.3 0.17 0.08' : '0.13 0.09 0.07'), 0.9, 0);
		Inv_Text(p + [5 * u, 3.2 * u, 0], t, 6.6 * u, (over || on) ? '1 0.9 0.7' : '0.72 0.62 0.48');
		p_x += tw + 14 * u;
	}

	// Two columns, written as large as they fit. Measured, now and then, by writing them
	// off the screen. What will not fit even in small letters moves with the wheel.
	vector a = [sheet_box_x + sheet_boxsize_x + 12 * u, sheet_box_y, 0];
	float colw = (sheet_pos_x + sheet_size_x - 12 * u - a_x - 14 * u) / 2, half;
	room = sheet_boxsize_y;
	if (time > sheet_measure || time < sheet_measure - 1 || sheet_room != room)
	{
		sheet_measure = time + 0.4;
		sheet_room = room;
		for (half = 0; half < 2; half++)
		{
			for (fs = 7 * u; ; fs -= 0.4 * u)
			{
				need = half ? Sheet_Worn('-9999 -9999 0', colw, fs) : Sheet_Numbers('-9999 -9999 0', colw, fs);
				if (need <= room || fs <= 5.4 * u)
					break;
			}
			sheet_fs[half] = fs;
			sheet_more[half] = max(0, need - room);
		}
	}
	sheet_over = 0;
	for (half = 0; half < 2; half++)
	{
		vector cp = a + [half * (colw + 14 * u), 0, 0];
		sheet_down[half] = bound(0, sheet_down[half], sheet_more[half]);
		if (sheet_more[half] && Inv_CursorIn(cp, [colw + 8 * u, room, 0]))
			sheet_over = half + 1;
		drawsetcliparea(cp_x, cp_y, colw + 2 * u, room);
		if (half)
			Sheet_Worn(cp - [0, sheet_down[half], 0], colw, sheet_fs[half]);
		else
			Sheet_Numbers(cp - [0, sheet_down[half], 0], colw, sheet_fs[half]);
		drawresetcliparea();
		if (sheet_more[half])
		{
			need = room * room / (room + sheet_more[half]);
			drawfill(cp + [colw + 4 * u, 0, 0], [2 * u, room, 0], '0.13 0.1 0.08', 1, 0);
			drawfill(cp + [colw + 4 * u, (room - need) * sheet_down[half] / sheet_more[half], 0], [2 * u, need, 0], '0.7 0.45 0.2', 1, 0);
		}
	}
}
