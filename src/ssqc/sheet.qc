// sheet.qc
// The character screen: every number there is, in lines (csqc/sheet.qc)

string Sheet_Line(string name, float v, string unit)
{
	return v ? strcat(name, "|", ftos(rint(v)), strcat(unit, "\n")) : "";
}

void Sheet_Send(entity p)
{
	if (!p.sheet_open || !p.qdc_class || clienttype(p) != CLIENTTYPE_REAL)
		return;
	p.sheet_next = time + 1;
	entity e;
	float i, n;
	string s = "#FIGHTING\n";
	s = strcat(s, "Damage|", ftos(rint(p.st_dmg * 0.8)), strcat("-", ftos(rint(p.st_dmg * 1.2)), "\n"));
	if (p.st_offdmg)
		s = strcat(s, "Off hand|", ftos(rint(p.st_offdmg * 0.8)), strcat("-", ftos(rint(p.st_offdmg * 1.2)), "\n"));
	s = strcat(s, Sheet_Line("Damage a second", Player_Dps(p), ""));
	s = strcat(s, sprintf("One attack|%.2f s\n", p.st_swingtime));
	s = strcat(s, Sheet_Line("Reach", p.st_reach, ""), Sheet_Line("Critical chance", p.st_crit * 100, "%"));
	s = strcat(s, Sheet_Line("Fire damage", p.st_fire, ""), Sheet_Line("Cold damage", p.st_cold, ""), Sheet_Line("Poison damage", p.st_pois, ""));
	s = strcat(s, Sheet_Line("3rd hit explodes", p.st_explode, ""));
	s = strcat(s, Sheet_Line("Extra jumps", p.st_chain, ""), Sheet_Line("Extra bolts", p.st_split, ""));

	s = strcat(s, "#STAYING ALIVE\n", strcat("Health|", ftos(max(0, rint(p.health))), " of ", ftos(p.max_health)), "\n");
	s = strcat(s, "Armour|", ftos(rint(p.st_armor)), strcat("  (", ftos(rint(100 * p.st_armor / (Armour_Half() + p.st_armor))), "%)\n"));
	s = strcat(s, p.st_leech ? sprintf("Life steal|%.1f%%\nAt most a second|%.0f\n", p.st_leech, p.max_health * LEECH_SECOND) : "", Sheet_Line("Health a kill", p.st_feast, ""));
	s = strcat(s, Sheet_Line("Strikes back", p.st_thorn, ""));
	s = strcat(s, sprintf("Sprints for|%.1f s\n", p.stam_max), Sheet_Line("Speed", p.st_move, ""));
	n = Graft_Count(p);
	if (n && !(p.st_leg & LP_SKIN))
		s = strcat(s, Sheet_Line("Grafts cost", n * GRAFT_COST, "%"));
	s = strcat(s, "Medkits|", ftos(p.qdc_potions), strcat(" of ", ftos(Pot_Max(p)), "\n"));

	s = strcat(s, "#RESISTANCES\n", sprintf("Fire|%g%%\n", p.st_rfire), sprintf("Cold|%g%%\n", p.st_rcold), sprintf("Poison|%g%%\n", p.st_rpois), sprintf("Lightning|%g%%\n", p.st_rstorm));

	s = strcat(s, "#SO FAR\n", sprintf("Portal run|%g\n", run_num + 1), sprintf("Killed|%g\n", p.qdc_kills), sprintf("Gold|%g\n", p.qdc_gold), Wcc_Sheet());

	for (e = find(world, classname, "invitem"); e; e = find(e, classname, "invitem"))
	{
		if (e.owner != p || !e.it_equip)
			continue;
		if (e.it_leg && Leg_Bits(e.it_leg))
			s = strcat(s, "*", Leg_Power(e.it_leg), "\n");
		if (e.it_rune)
			s = strcat(s, "*", Rune_Text(e.it_rune), "\n");
		if (e.it_word)
			s = strcat(s, "*", Word_Power(floor(e.it_word / 10)), "\n");
		if (e.af_pow)
			s = strcat(s, "*", Power_Text(e.af_pow, e.it_kind == SLOT_FOUND), "\n");
	}
	for (i = 1; i <= SETS_ALL; i++)
	{
		n = Set_Count(p, i);
		if (n >= 2)
			s = strcat(s, "*", Set_Name(i), sprintf(", %g of 4\n", n));
		if (n >= 4)
			s = strcat(s, "*", Set_Text(i, 4), "\n");
	}
	Evt_Begin(EVT_SHEET);
	WriteString(MSG_MULTICAST, s);
	Evt_End(p);
}
