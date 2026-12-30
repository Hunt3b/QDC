// world.qc
// Map setup: precaching, stats, and the entities the test map uses.

void main() {}

void Precache_All()
{
	float i;
	string s;
	// Monsters
	for (i = 1; i <= MON_COUNT; i++)
		precache_model(Mon_Model(i));
	string mdls = "h_guard h_dog h_zombie h_ogre h_wizard h_demon h_shal h_shams h_hellkn boss laser spike w_spike k_spike v_spike zom_gib grenade missile g_rock g_rock2 g_nail w_s_key w_g_key flame flame2 qdc_tree1 qdc_tree2 qdc_tree3 qdc_farmer qdc_maid qdc_monk qdc_guard qdc_elder qdc_eye qdc_maw qdc_tentacle bolt bolt2 bolt3 qdc_bolt qdc_slug";
	float n = tokenize(mdls);
	for (i = 0; i < n; i++)
	{
		s = strcat("progs/", argv(i), ".mdl");
		precache_model(s);
	}
	Wcc_Precache();
	Gore_Precache();
	precache_model("progs/qdc_carcass.mdl");
	precache_sound("qdc/heartbeat.ogg");
	precache_sound("qdc/nemesis.ogg");
	precache_sound("qdc/legend.ogg");
	precache_sound("qdc/bell.ogg");
	precache_sound("qdc/bleat.ogg");
	precache_sound("qdc/lamb.ogg");
	precache_sound("qdc/jess.ogg");
	precache_sound("qdc/whistle.ogg");
	precache_model("progs/qdc_austringer.mdl");
	precache_model("progs/qdc_prince.mdl");
	precache_model("progs/qdc_shade.mdl");
	string own = "chest coins tread boulder hiss rubble bow1 bow2 bow3 bowheavy crossbow yeti yetihurt yetidie whelp roar roarhurt breath wing icecrack icebreak gust oil dwarf1 dwarf2 dwarf3 king1 king2 king3 creak";
	n = tokenize(own);
	for (i = 0; i < n; i++)
		precache_sound(strcat("qdc/", argv(i), ".ogg"));
	// Chests, traps and scenery (tools/make_props.py)
	mdls = "sconce chest1 chest2 chest3 chest4 spit1 spit2 spit3 spit4 plate holes slit boulder press vent coil snap blood1 blood2 cross xcross hung skin impaled pile ribs tendrils sac wallface downcross crawler bleed1 bleed2 bleed3 drip gibbet skulls tomb stocks pod console fallen drums obelisk charred valve servers worklamp banner statue candles altar heart crystal idol sigil bunk mess slab reactor rack pew shelf font watcher monolith pilgrim lonedoor hands orrery bed bones drill fungus stalag deadfall wicker perch dish mewsbow beam lurelight harpoon roast block hooks cauldron feast totem kneeler icicle icespire icebody runestone campfire antlers beacon nest icehung throne maiden wheel racked armour firebowl oilpot eggs tapestry shard yeti whelp bloodmane rimed macer bulwark censer wyrmling mace thinice icehole page keg dwarfking wether wetherlie prior brother swingrope creel cairn vein vein0 mineprop orecart pitprop anvil goldpile saltspire fishrack delve1 delve2 hulk meridian meridian0 wagon";
	n = tokenize(mdls);
	for (i = 0; i < n; i++)
		precache_model(strcat("progs/qdc_", argv(i), ".mdl"));
	string snds = "soldier/sight1 soldier/pain1 soldier/death1 soldier/sattck1 enforcer/sight1 enforcer/pain1 enforcer/death1 enforcer/enfire enforcer/enfstop dog/dsight dog/dpain1 dog/ddeath dog/dattack1 zombie/z_idle zombie/z_pain zombie/z_fall zombie/z_shot1 ogre/ogwake ogre/ogpain1 ogre/ogdth ogre/ogsawatk1 wizard/wsight wizard/wpain wizard/wdeath wizard/wattack wizard/hit";
	n = tokenize(snds);
	for (i = 0; i < n; i++)
		precache_sound(strcat(argv(i), ".wav"));
	snds = "demon/sight2 demon/dpain1 demon/ddeath demon/djump demon/dhit2 misc/talk misc/secret blob/sight1 blob/hit1 blob/death1 shalrath/sight shalrath/pain shalrath/death shalrath/attack shalrath/attack2 shambler/ssight shambler/shurt2 shambler/sdeath shambler/melee1 shambler/smack shambler/sattck1 shambler/sboom hknight/sight1 hknight/pain1 hknight/death1 hknight/slash1 hknight/attack1";
	n = tokenize(snds);
	for (i = 0; i < n; i++)
		precache_sound(strcat(argv(i), ".wav"));
	snds = "boss1/throw boss1/sight1 boss1/out1 boss1/pain boss1/death weapons/bounce weapons/grenade weapons/sgun1 weapons/rocket1i weapons/r_exp3 weapons/lstart weapons/ric1 misc/secret misc/power misc/medkey doors/stndr1 doors/medtry doors/meduse buttons/switch21 player/lburn1 player/slimbrn2 player/land player/land2 player/plyrjmp8 hknight/hit ambience/thunder1 plats/medplat1 plats/medplat2";
	n = tokenize(snds);
	for (i = 0; i < n; i++)
		precache_sound(strcat(argv(i), ".wav"));
}

void worldspawn()
{
	if (self.qdc_zone == PLACE_TITLE)
	{
		Title_World();
		return;
	}
	place_num = (mapname == "e1m1") ? PLACE_SLIP : self.qdc_zone;      // set in our own maps
	registercvar("qdc_delve", "");
	registercvar("qdc_delved", "0");
	level_num = Place_Random(place_num) ? place_num : 0;
	level_deep = Place_Cave(place_num) ? 3 : level_num;
	Delve_Read();
	registercvar("qdc_from", "0");
	registercvar("qdc_wood", "");
	registercvar("qdc_trip", "0");
	registercvar("qdc_deeds", "0");
	registercvar("qdc_dry", "0");
	registercvar("qdc_quests", "");
	registercvar("qdc_marks", "0");
	registercvar("qdc_office", "0");
	registercvar("qt_work", "0");
	registercvar("qdc_calls", "0");
	registercvar("qt_call", "0");
	registercvar("qt_event", "0");
	came_from = cvar("qdc_from") - 1;
	cvar_set("qdc_from", "0");
	deeds = cvar("qdc_deeds");
	registercvar("qdc_drinks", "");
	registercvar("qdc_party", "1");
	registercvar("qdc_beaten", "0");           // (not qdc_run: that is a setting, sprinting always)
	registercvar("qdc_saved", "0");
	registercvar("qdc_tier", "0");
	registercvar("qdc_pass", "1");
	if (cvar_string("qdc_pass") == "")         // the settings screen has asked for it already
		cvar_set("qdc_pass", "1");
	Run_Set((place_num || came_from >= 0) ? cvar("qdc_beaten") : 0);      // (below 0: a fresh start in the town)
	Tier_Read();
	party_size = max(1, cvar("qdc_party"));
	if (place_num == PLACE_TOWN && came_from < 0)
	{
		// A fresh start in the town
		cvar_set("qdc_saved", "0");
		cvar_set("qdc_wood", "");
		cvar_set("qdc_tier", "0");
		cvar_set("qdc_dry", "0");
		cvar_set("qdc_drinks", "");
		cvar_set("qdc_quests", "");
		cvar_set("qdc_marks", "0");
		Deeds_Set(0);
	}
	if (place_num == PLACE_MARROW)
		Deeds_Set(deeds | DEED_MARROW);
	// Who comes back to the burnt country finds the castle shut up again, and has to go in from
	// below (Keep_Open in ash.qc). It stays open for those who come out of the cellars or the
	// hall, or up out of a hole.
	if (place_num == PLACE_ASH && came_from != PLACE_UNDER && came_from != PLACE_HALLS && came_from < DELVE_CAME)
		Deeds_Set(deeds - (deeds & (DEED_UNDER | DEED_HALLS)));
	team_lives = autocvar_qdc_lives + party_size - 1;
	named_left = 1 + (random() < 0.5);
	Nem_Level();
	Precache_All();
	Calls_Precache();
	Sconces_Soon();

	// Models and sounds come from your own copy of Quake (id1/pak0.pak).
	precache_model("progs/player.mdl");
	precache_model("progs/qdc_hero.mdl");
	precache_model("progs/qdc_shadebird.mdl");
	precache_model("progs/h_player.mdl");
	precache_model("progs/knight.mdl");
	precache_model("progs/h_knight.mdl");
	precache_model("progs/gib1.mdl");
	precache_model("progs/gib2.mdl");
	precache_model("progs/gib3.mdl");

	if (place_num == PLACE_TOWN)
	{
		Stash_Spawn();
		Slip_Gate();
	}
	Home_Soon();
	Thimble_Soon();
	Tavern_Soon();
	precache_sound("weapons/ax1.wav");
	precache_sound("player/axhit1.wav");
	precache_sound("player/axhit2.wav");
	precache_sound("player/udeath.wav");
	precache_sound("player/pain1.wav");
	precache_sound("player/pain2.wav");
	precache_sound("player/pain3.wav");
	precache_sound("player/death1.wav");
	precache_sound("player/death2.wav");
	precache_sound("knight/sword1.wav");
	precache_sound("knight/sword2.wav");
	precache_sound("knight/khurt.wav");
	precache_sound("knight/kdeath.wav");
	precache_sound("knight/ksight.wav");
	precache_sound("knight/idle.wav");
	precache_sound("zombie/z_miss.wav");
	precache_sound("zombie/z_hit.wav");
	// The engine plays this when a knocked-back enemy lands.
	precache_sound("demon/dland2.wav");
	precache_sound("weapons/lock4.wav");
	precache_sound("weapons/guncock.wav");
	precache_sound("weapons/tink1.wav");
	precache_sound("weapons/spike2.wav");
	precache_sound("items/itembk2.wav");
	precache_sound("items/health1.wav");
	precache_sound("items/protect.wav");
	precache_sound("misc/h2ohit1.wav");
	precache_sound("misc/r_tele1.wav");
	precache_sound("misc/r_tele2.wav");
	precache_sound("player/pain4.wav");
	precache_sound("doors/drclos4.wav");
	precache_model("progs/backpack.mdl");
	precache_model("progs/armor.mdl");
	precache_model("progs/lavaball.mdl");
	precache_model("progs/spike.mdl");
	precache_model("progs/qdc_ring.mdl");

	// Per-player values the client code reads (see qdc_shared.qh).
	clientstat(STAT_QDC_HOVER, EV_FLOAT, qdc_hover);
	clientstat(STAT_QDC_LOCKDEAD, EV_FLOAT, qdc_lockdead);
	clientstat(STAT_QDC_HITCOUNT, EV_FLOAT, qdc_hitcount);
	clientstat(STAT_QDC_HITPOW, EV_FLOAT, qdc_hitpow);
	clientstat(STAT_QDC_COMBO, EV_FLOAT, qdc_combo);
	clientstat(STAT_QDC_KILLS, EV_FLOAT, qdc_kills);
	clientstat(STAT_QDC_ALIVE, EV_FLOAT, qdc_alive);
	clientstat(STAT_QDC_CLASS, EV_FLOAT, qdc_classstat);
	clientstat(STAT_QDC_MOVESPEED, EV_FLOAT, qdc_movespeed);
	clientstat(STAT_QDC_GOLD, EV_FLOAT, qdc_gold);
	clientstat(STAT_QDC_POTIONS, EV_FLOAT, qdc_potions);
	clientstat(STAT_QDC_MAXHP, EV_FLOAT, qdc_maxhp);
	clientstat(STAT_QDC_INVILLAGE, EV_FLOAT, qdc_invillage);

	clientstat(STAT_QDC_ROCKETS, EV_FLOAT, qdc_rockets);
	clientstat(STAT_QDC_NAILS, EV_FLOAT, qdc_nails);
	clientstat(STAT_QDC_FOUND, EV_FLOAT, qdc_found);
	clientstat(STAT_QDC_RANGE, EV_FLOAT, qdc_range);
	clientstat(STAT_QDC_KEYS, EV_FLOAT, qdc_keystat);
	clientstat(STAT_QDC_LIVES, EV_FLOAT, qdc_lifestat);
	clientstat(STAT_QDC_SECRETS, EV_FLOAT, qdc_secretstat);
	clientstat(STAT_QDC_SECRETMAX, EV_FLOAT, qdc_secretmaxstat);
	clientstat(STAT_QDC_BOSSHP, EV_FLOAT, qdc_bossstat);
	clientstat(STAT_QDC_HOVEROPEN, EV_FLOAT, qdc_hoveropen);
	clientstat(STAT_QDC_LOCKRAD, EV_FLOAT, qdc_lockrad);
	clientstat(STAT_QDC_LEVEL, EV_FLOAT, qdc_levelstat);
	clientstat(STAT_QDC_TALK, EV_FLOAT, qdc_talk);
	clientstat(STAT_QDC_DRINK, EV_FLOAT, qdc_drinkstat);
	clientstat(STAT_QDC_DRUNK, EV_FLOAT, qdc_drunkstat);
	clientstat(STAT_QDC_TAVERN, EV_FLOAT, qdc_tavernstat);
	clientstat(STAT_QDC_BARD, EV_FLOAT, qdc_bardstat);
	clientstat(STAT_QDC_BARDSINCE, EV_FLOAT, qdc_bardsince);
	clientstat(STAT_QDC_DREAD, EV_FLOAT, qdc_dreadstat);
	clientstat(STAT_QDC_RANGED, EV_FLOAT, qdc_rangedstat);

	clientstat(STAT_QDC_TGTHP, EV_FLOAT, qdc_tgthp);
	clientstat(STAT_QDC_TGTRANK, EV_FLOAT, qdc_tgtrank);
	clientstat(STAT_QDC_RUN, EV_FLOAT, qdc_runstat);

	clientstat(STAT_QDC_XP, EV_FLOAT, qdc_xpstat);
	clientstat(STAT_QDC_LVL, EV_FLOAT, qdc_lvlstat);
	clientstat(STAT_QDC_POINTS, EV_FLOAT, qdc_ptstat);
	clientstat(STAT_QDC_SK1, EV_FLOAT, qdc_sk1stat);
	clientstat(STAT_QDC_SK2, EV_FLOAT, qdc_sk2stat);
	clientstat(STAT_QDC_CD1, EV_FLOAT, qdc_cd1);
	clientstat(STAT_QDC_CD2, EV_FLOAT, qdc_cd2);
	clientstat(STAT_QDC_CD3, EV_FLOAT, qdc_cd3);
	clientstat(STAT_QDC_CD4, EV_FLOAT, qdc_cd4);
	clientstat(STAT_QDC_CRY, EV_FLOAT, cry_until);
	clientstat(STAT_QDC_OATH, EV_FLOAT, oath_until);
	clientstat(STAT_QDC_HASTE, EV_FLOAT, haste_until);
	clientstat(STAT_QDC_HASTEKIND, EV_FLOAT, haste_kind);
	clientstat(STAT_QDC_SHROUD, EV_FLOAT, shroud_until);
	clientstat(STAT_QDC_GRAFTS, EV_FLOAT, qdc_graftstat);
	clientstat(STAT_QDC_GRADES, EV_FLOAT, qdc_gradestat);
	clientstat(STAT_QDC_STAMINA, EV_FLOAT, qdc_stamstat);
	clientstat(STAT_QDC_CARVE, EV_FLOAT, qdc_carvestat);
	clientstat(STAT_QDC_BEAST, EV_FLOAT, qdc_beaststat);
	clientstat(STAT_QDC_BEASTCD, EV_FLOAT, qdc_beastcdstat);
	clientstat(STAT_QDC_SEEN1, EV_FLOAT, qdc_seen1);
	clientstat(STAT_QDC_SEEN2, EV_FLOAT, qdc_seen2);
	clientstat(STAT_QDC_SEEN3, EV_FLOAT, qdc_seen3);
	clientstat(STAT_QDC_AREAS, EV_FLOAT, qdc_areas);
	Tower_Stats();
	Areas_Init();
	clientstat(STAT_QDC_RULES, EV_FLOAT, qdc_rulestat);
	clientstat(STAT_QDC_WORDS, EV_FLOAT, qdc_words);

	// Lightstyle 0 is normal light. Others flicker for torches.
	lightstyle(0, "m");
	Clock_Init();
	Clock_Shine(TRUE);           // (by the time of day)
	lightstyle(1, "mmnmmommommnonmmonqnmmo");
	lightstyle(12, "jjkkllmmnnooppqqrrrqqppoonnmmllkkj");      // something breathing
	lightstyle(10, "mmmmjmmmmmjjmjmjmmmmmmmmmmmmmjmjjjmmmmmmmmm");   // a dying lamp: it dips, never goes out
	lightstyle(2, "abcdefghijklmnopqrstuvwxyzyxwvutsrqponmlkjihgfedcba");
	if (place_num == PLACE_SLIP)
		Slip_World();
}

void StartFrame()
{
	if (place_num == PLACE_TITLE)
	{
		Title_Frame();
		return;
	}
	if (level_num && !gen_done)
		Gen_Level();
	if (!shuffled)
		Shuffle_Go();
	if (gd_w)
		Sight_Frame();
	else if (areas_n)
		Areas_Frame();
	Riders_Frame();
	Save_Frame();
	Heroes_Frame();
	Worth_Frame();
	Rules_Frame();
	Leave_Frame();
	Nem_Frame();
	Count_Monsters();
	Fx_Frame();
	if (Place_Wild(place_num))
		Dread_Frame();
	if (place_num == PLACE_FAR)
		Far_Frame();
	if (place_num == PLACE_FELL)
		Fell_Frame();
	if (place_num == PLACE_RIME)
		Rime_Frame();
	if (place_num == PLACE_CLINTS || place_num == PLACE_GRIKE)
		Clints_Frame();
	if (place_num == PLACE_TOWER)
		Tower_Frame();
	if (place_num == PLACE_CLINTS || place_num == PLACE_GRIKE || Place_Gorged(place_num))
		Gorge_Frame();
	Wcc_Frame();
	Archer_Frame();
	Prince_Frame();
	Quests_Frame();
	Clock_Frame();
	Calls_Frame();
	Gent_Frame();
	Tavern_Frame();
	// Share the team's progress with every player's HUD.
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		p.qdc_alive = enemies_alive;
		p.qdc_keystat = team_keys;
		p.qdc_lifestat = team_lives;
		p.qdc_secretstat = secrets_found;
		p.qdc_secretmaxstat = secrets_total;
		p.qdc_levelstat = place_num;
		p.qdc_dreadstat = dread;
		p.qdc_runstat = run_num;
		if (gd_w && time > p.light_time)
		{
			p.light_time = time + 0.2;
			Light_Update(p);
		}
	}
}

// Player start points
void info_player_start()
{
	if (place_num == PLACE_SLIP)
		Slip_Arrive();
}
void info_player_coop()
{
	if (place_num == PLACE_SLIP)
		Slip_Arrive();
}
void info_player_deathmatch() { self.classname = "info_player_coop"; }

// Lights are baked into the map when it is compiled; the entities aren't needed.
void light() { remove(self); }
void light_torch_small_walltorch() { remove(self); }
void light_flame_large_yellow() { remove(self); }
