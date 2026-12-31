// main.qc
// Entry points the FTE engine calls in the client game code.

// The mouse pointer is a little axe. It comes in several sizes (made by
// tools/make_art.py), so it looks the same size on any screen and stays sharp.
var float autocvar_qdc_cursor = 1;
float cursor_size;       // the one in use, in pixels
float cursor_placed;     // our own pointer begins in the middle
float cursor_shown;      // 0 none, 1 the system's own pointer, 2 one we draw ourselves

// With the system's pointer the engine lets the mouse wander off to the next monitor,
// even in full screen. So the mouse is held inside the window, as in first person, and
// we draw the pointer. It is let go when you switch to another program.
var float autocvar_qdc_mouselock = 1;

void Cursor_Update()
{
	vector scr = getproperty(VF_SCREENPSIZE);
	float want = scr_y * 0.06 * autocvar_qdc_cursor, best = 0, i;
	float n = tokenize("24 32 40 48 64 80 96 128");
	for (i = 0; i < n; i++)
		if (!best || fabs(stof(argv(i)) - want) < fabs(best - want))
			best = stof(argv(i));
	if (cam_look)
	{
		// The mouse turns the view: no pointer.
		if (cursor_shown)
			setcursormode(FALSE);
		cursor_shown = 0;
		return;
	}
	float way = autocvar_qdc_mouselock ? 2 : 1;
	if (!cursor_placed && screen_size_x)
	{
		cursor_placed = TRUE;
		if (cursor_pos == '0 0 0')
			cursor_pos = [screen_size_x / 2, screen_size_y / 2, 0];
	}
	if (best == cursor_size && cursor_shown == way)
		return;
	cursor_size = best;
	cursor_shown = way;
	string pic = sprintf("gfx/qdc/cursor%d.tga", best);
	float tip = best / 16;      // the tip of the spike, from the picture's corner
	// This engine reads the scale from the third part of the hotspot.
	if (way == 1)
		setcursormode(TRUE, pic, [tip, tip, 1], 1);
	else
	{
		setcursormode(FALSE);
		if (!cvar("in_windowed_mouse"))
			cvar_set("in_windowed_mouse", "1");
	}
	// The same pointer for the engine's own menu and console.
	cvar_set("cl_cursor", pic);
	cvar_set("cl_cursor_scale", "1");
	cvar_set("cl_cursor_bias_x", ftos(tip));
	cvar_set("cl_cursor_bias_y", ftos(tip));
}

// Our own pointer, over everything else. The menu and the console have the system's.
void Cursor_Draw(float w, float h, float notmenu)
{
	if (cursor_shown != 2)
		return;
	if (!notmenu)
	{
		cursor_pos = getmousepos();
		return;
	}
	vector scr = getproperty(VF_SCREENPSIZE);
	float px = h / scr_y, tip = floor(cursor_size / 16);       // one real pixel
	drawpic([(rint(cursor_pos_x / px) - tip) * px, (rint(cursor_pos_y / px) - tip) * px, 0], sprintf("gfx/qdc/cursor%d.tga", cursor_size), [cursor_size * px, cursor_size * px, 0], '1 1 1', 1, 0);
}

void CSQC_Init(float apilevel, string enginename, float engineversion)
{
	// Release the mouse so it moves a cursor instead of turning the view.
	setcursormode(TRUE);
	title_on = (mapname == "qdc_title");
	if (title_on)
		Title_Init();
	Text_Init();
	Signs_Init();
	Map_Memory();
	Camera_Init();
	Shadow_Init();
	Effects_Init();
	Water_Init();
	Clock_Init();
	Faces_Load();
	Sheet_Init();
	precache_model("progs/lavaball.mdl");
	precache_model("progs/backpack.mdl");
	precache_model("progs/armor.mdl");
	precache_model("progs/player.mdl");
	string mdls = "ogre wizard zombie missile spike";
	float n = tokenize(mdls), i;
	for (i = 0; i < n; i++)
		precache_model(strcat("progs/", argv(i), ".mdl"));
	mdls = "qdc_cleaver qdc_sword qdc_mace qdc_axe qdc_hellblade qdc_staff qdc_stormrod qdc_caster qdc_repeater qdc_runeaxe qdc_runesword qdc_runestaff qdc_whalebow qdc_glauncher qdc_nailgun qdc_rlauncher qdc_hero qdc_warden qdc_warden_l qdc_hexblade qdc_hexblade_l qdc_voidcaller qdc_voidcaller_l qdc_stalker qdc_stalker_l qdc_wanderer qdc_wanderer_l qdc_warden_a qdc_hexblade_a qdc_voidcaller_a qdc_stalker_a qdc_wanderer_a";
	n = tokenize(mdls);
	for (i = 0; i < n; i++)
		precache_model(strcat("progs/", argv(i), ".mdl"));
	Graft_Precache();
	Ranger_Init();
	for (i = 1; i <= 13; i++)
		precache_pic(Gfx(strcat("ab", ftos(i))));
	for (i = 0; i < 10; i++)
	{
		precache_pic(Gfx(strcat("num", ftos(i))));
		precache_pic(Gfx(strcat("numr", ftos(i))));
	}
	for (i = 0; i < 20; i++)
		precache_pic(Gfx(strcat("face", ftos(1 + floor(i / 5)), "_", ftos(i % 5))));
	string pics = "eyes hurt1 hurt2 hurt3 hurt4 ps_dmg ps_arm ps_hp ps_crit ps_leech ps_spd potion gold key_s key_g heart rocket nails skull inv panel slot card1 card2 card3 card4 sbar bar mapframe parcel socket dark";
	n = tokenize(pics);
	for (i = 0; i < n; i++)
		precache_pic(Gfx(argv(i)));
	for (i = 1; i <= 25; i++)
		precache_pic(Gfx(strcat("item", ftos(i))));
	Set_Load();
	if (cvar_string("qdc_me") == "")
	{
		cvar_set("qdc_me", sprintf("%d%d", 100000 + floor(random() * 899999), 100000 + floor(random() * 899999)));
		Set_Save();
	}
	registercommand("qdc_togglehelp");
	registercommand("qdc_adopt");
	registercommand("qdc_opensettings");
	registercommand("qdc_pasted");
	registercvar("qdc_attitle", "0");
	cvar_set("qdc_attitle", title_on ? "1" : "0");
	print("QDC client code loaded\n");
}

float CSQC_ConsoleCommand(string cmd)
{
	tokenize(cmd);
	if (argv(0) == "qdc_adopt")
	{
		Hero_Choose(argv(1));
		return TRUE;
	}
	if (argv(0) == "qdc_time")             // the host turns the clock
	{
		localcmd(strcat("cmd qdc_time ", argv(1), "\n"));
		return TRUE;
	}
	if (argv(0) == "qdc_opensettings")
	{
		set_open = TRUE;
		inv_open = sk_open = FALSE;
		return TRUE;
	}
	if (argv(0) == "qdc_pasted")           // src/menu has what was on the clipboard
	{
		if (title_on)
			Title_Pasted();
		return TRUE;
	}
	if (argv(0) == "qdc_togglehelp")
	{
		cvar_set("qdc_help", autocvar_qdc_help ? "0" : "1");
		Set_Save();
		return TRUE;
	}
	return FALSE;
}

// Quake's first level in our own id1 folder: how big the file is, -1 = we haven't got it.
// The gate in the fields (src/ssqc/classic.qc) only takes a team that all have the same.
float Slip_File()
{
	float h = search_begin("maps/e1m1.bsp", 0, TRUE), n = -1;
	if (h < 0)
		return n;
	if (search_getsize(h) > 0)
		n = search_getfilesize(h, 0);
	search_end(h);
	return n;
}

float said_hello;
void CSQC_UpdateView(float vwidth, float vheight, float notmenu)
{
	Cursor_Update();
	if (title_on)
	{
		Title_View(vwidth, vheight);
		Cursor_Draw(vwidth, vheight, notmenu);
		return;
	}
	// Friends you walk through shouldn't stop you on your own screen either
	if (cvar("cl_solid_players") == Rule_Pass())
		cvar_set("cl_solid_players", Rule_Pass() ? "0" : "1");
	// The engine takes the sky for water: with the camera backed out into it, at the edge of
	// anywhere high up (the tower, the Clints), the whole picture would sway as if under water
	if (cvar("r_waterwarp"))
		cvar_set("r_waterwarp", "0");
	if (zoom_saved && time > zoom_saved)
	{
		zoom_saved = 0;
		Set_Save();
	}
	if (!said_hello && player_localentnum)
	{
		said_hello = TRUE;
		localcmd("cmd qdc_hello\n");
		Hero_Hello();
		if (mapname == "qdc_village")
			localcmd(sprintf("cmd qdc_slip %d\n", Slip_File()));       // (%g rounds: the file is over a million bytes)
	}
	// Black background: anything the camera sees outside the level stays dark.
	drawfill('0 0 0', [vwidth, vheight, 0], '0 0 0', 1, 0);

	clearscene();
	Camera_Update(vwidth, vheight);
	Mad_Lean();
	Hunters_View();
	Shadow_Frame();
	addentities(MASK_ENGINE | MASK_QDC);
	// Engine hides your own player model in first person; show it from up here.
	// This only affects entities already added, so it must come after addentities.
	setproperty(VF_VIEWENTITY, 0);
	Seen_Update();
	Storeys_Update();                      // (through the hero's eyes too: it lets go of them there)
	if (cam_first)
		Ceiling_Draw();
	else
		Rock_Draw();
	Glow_Draw();
	Fire_Draw();
	Signs_Draw();
	Shadow_Done();
	Trees_Draw();
	Crake_Draw();
	Clock_Update();
	Fog_Draw();
	Air_Draw();
	Harm_Draw();
	Mad_Update();
	Effects_Frame();
	Water_Frame();
	renderscene();
	Hunters_Edge(vwidth, vheight);

	// Where is the mouse? (Input events also update this.)
	if (cam_look)
		cursor_pos = [vwidth / 2, vheight / 2, 0];
	else if (cursor_shown == 1 && getcursormode(TRUE))
		cursor_pos = getmousepos();

	// The cursor's world point uses this frame's camera.
	cursor_world = cam_first ? Camera_Ahead() : Camera_ScreenToWorld(cursor_pos);
	setsensitivityscaler(autocvar_qdc_fp_sens);

	makevectors(getproperty(VF_ANGLES));
	SetListener(player_org + '0 0 22', v_forward, v_right, v_up);

	Music_Update();
	if (Scene_T())
	{
		Text_Frame(vheight);
		Crake_Over(vwidth, vheight);
		return;
	}
	Hud_Draw(vwidth, vheight);
	Crake_Over(vwidth, vheight);
	Cursor_Draw(vwidth, vheight, notmenu);
}

float CSQC_InputEvent(float evtype, float scanx, float chary, float devid)
{
	return Input_Event(evtype, scanx, chary, devid);
}

void CSQC_Input_Frame()
{
	if (!screen_size_x)
		return;
	if (!title_on)
		Input_Frame();
}

void CSQC_Shutdown()
{
	Water_Leave();
}
