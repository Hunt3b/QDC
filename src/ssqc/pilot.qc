// pilot.qc
// Testing only: a hero who plays by himself, to see how hard a fight is. Not in the game
// that people get (nothing here without -DTOWER_TEST).
//   qdc_ready 9        level 9, with what a hero has found by then
//   qdc_pilot 1        off he goes. He sees a blow coming 0.35 seconds late, and misses one in six
#ifdef TOWER_TEST
.float pl_cast, pl_on, pl_leg, pl_mode, pl_seen, pl_blind, pl_side, pl_say, pl_hurt, pl_was, pl_fell, pl_stuck, pl_kits, pl_turn;
.entity pl_foe;
.vector pl_go, pl_last;

void Pilot_Ready(entity p, float lv)
{
	float i, k, t, slot, best, forc, spent = 0, r;
	entity it, old, old2;
	float olp = item_power;
	p.xp_level = lv;
	Team_Level();
	if (lv > 12)
	{
		// as the loot thread measures it: 200 pieces of what drops at that level
		item_power = Threat_Loot(Threat_Level(lv) - 1.4);
		for (i = 0; i < 450; i++)
		{
			r = random();
			it = Item_Create(Item_RandomBase(), (r < 0.12) ? RARITY_LEGENDARY : ((r < 0.5) ? RARITY_ACCURSED : RARITY_ENCHANTED));
			if (it.it_kind != SLOT_FOUND && it.it_kind != SLOT_GEM && Inv_Gain(p, it) > 0)
			{
				slot = Inv_SlotFor(p, it);
				old = Inv_Equipped(p, slot);
				if (old) remove(old);
				old2 = (slot == SLOT_WEAPON && !Item_OneHanded(it.it_base)) ? Inv_Equipped(p, SLOT_OFF) : world;
				if (old2) remove(old2);
				it.classname = "invitem";
				it.owner = p;
				it.it_equip = slot;
				Player_RecalcStats(p);
			}
			else
				remove(it);
		}
	}
	else
	for (i = 0; i < 7; i++)
	{
		t = stof(substring("0011223", i, 1));
		item_power = Threat_Loot(t);
		for (k = 0; k < REPORT_FINDS; k++)
		{
			r = random();
			it = Item_Create(Item_RandomBase(), (r < 0.03 + t * 0.012) ? RARITY_ACCURSED : ((r < 0.5) ? RARITY_ENCHANTED : RARITY_COMMON));
			forc = Item_ForClass(it.it_base);
			if (it.it_kind == SLOT_FOUND || it.it_kind == SLOT_GEM || (forc && forc != p.qdc_class))
			{
				remove(it);
				continue;
			}
			best = Balance_Worth(p);
			slot = Inv_SlotFor(p, it);
			old = Inv_Equipped(p, slot);
			old2 = (slot == SLOT_WEAPON && !Item_OneHanded(it.it_base)) ? Inv_Equipped(p, SLOT_OFF) : world;
			if (old) old.it_equip = 0;
			if (old2) old2.it_equip = 0;
			it.classname = "invitem";
			it.owner = p;
			it.it_equip = slot;
			if (Balance_Worth(p) > best * 1.02)
			{
				if (old) remove(old);
				if (old2) remove(old2);
			}
			else
			{
				remove(it);
				if (old) old.it_equip = slot;
				if (old2) old2.it_equip = SLOT_OFF;
			}
		}
	}
	for (i = 0; i < 900 && Skill_Points(p) >= 1; i++)
	{
		k = floor(random() * SKILLS);
		if (p.sk[k] < SKILL_MAX && p.xp_level >= Skill_Level(k))
		{
			p.sk[k] += 1;
			spent++;
		}
	}
	item_power = olp;
	Inv_Changed(p);
	Player_RecalcStats(p);
	p.health = p.max_health;
	p.qdc_potions = 5;
	dprint(sprintf("PILOT ready %s: class %g level %g, life %g, armour %g, damage a second %g, threat %g\n", p.netname, p.qdc_class, p.xp_level, p.max_health, p.st_armor, Player_Dps(p), Threat()));
}

void Pilot_Start(entity p, float on)
{
	p.pl_on = on;
	p.pl_was = p.health;
	p.pl_hurt = p.pl_leg = 0;
}

// round the ground floor, and back to the lift
.float pl_room, pl_late;
string pilot_round = "1024 -600 1024 -150 700 -160 400 -160 400 160 130 100 400 160 700 160 1024 150 1024 480 1024 0 1330 -160 1560 -160 1705 -110 1705 200 1560 160 1330 160 1024 480";
vector Pilot_Room(entity p)
{
	float n = tokenize(pilot_round) / 2, i = p.pl_room % n;
	if (tower_lift.trap_state == LIFT_READY)
		return (p.origin_y < 545 && fabs(p.origin_x - 1024) > 90) ? '1024 470 0' : [1024, 784, 0];
	return [stof(argv(i * 2)), stof(argv(i * 2 + 1)), 0];
}

vector Pilot_At(float s, float u, float v)
{
	float o = 640 + v;
	s = s % 4;
	if (s == 0) return [400 + u, 1024 - o, 0];
	if (s == 1) return [400 + o, 1024 + u, 0];
	if (s == 2) return [400 - u, 1024 + o, 0];
	return [400 - o, 1024 - u, 0];
}

entity Pilot_Foe(entity p, float far)
{
	entity e, best = world;
	float bd = far, d;
	for (e = findradius(p.origin, far); e; e = e.chain)
		if ((e.flags & FL_MONSTER) && e.health > 0 && e.takedamage && e != crake && e.clickable)
		{
			d = vlen(e.origin - p.origin);
			if (d < bd && fabs(e.origin_z - p.origin_z) < 130 && CanSee(p.origin + '0 0 20', e))
			{
				bd = d;
				best = e;
			}
		}
	return best;
}

void Pilot_Say(entity p, string s)
{
	dprint(sprintf("PILOT %.1f %s: %s (life %g of %g, ", time, p.netname, s, p.health, p.max_health), sprintf("kits %g, left %g, at %v)\n", p.qdc_potions, enemies_alive, p.origin));
}

// Every frame, before the hero thinks
void Pilot_Frame(entity p)
{
	entity t;
	vector go = '0 0 0', to;
	float d, reach, fly = p.qdc_rangedstat, danger = 0, mode;
	if (!p.pl_on)
		return;
	if (p.health <= 0 || p.deadflag)
	{
		if (!p.pl_fell)
		{
			p.pl_fell = 1;
			Pilot_Say(p, boss ? sprintf("DIED to the boss at %g%%", 100 * boss.health / boss.max_health) : "DIED");
		}
		return;
	}
	if (p.pl_fell)
	{
		Pilot_Say(p, "is up again");
		p.pl_leg = 0;
		p.pl_mode = -1;
	}
	// which ledge is this?
	if (p.origin_z > 850 && p.origin_x < 2000 && p.pl_leg < 5)
		p.pl_leg = max(p.pl_leg, bound(0, floor((p.origin_z - 924 + 8) / 192), 4));
	p.pl_fell = 0;
	if (p.health < p.pl_was - p.max_health * 0.15)
	{
		entity bs;
		for (bs = find(world, classname, "enemy"); bs && !bs.pace; bs = find(bs, classname, "enemy"));
		dprint(sprintf("BLOW %g%% of %g mode %g stage %g\n", rint((p.pl_was - p.health) / p.max_health * 100), p.max_health, bs ? bs.bw_mode : -1, bs.md_stage));
	}
	if (p.health < p.pl_was)
		p.pl_hurt += p.pl_was - p.health;
	p.pl_was = p.health;
	if (time > p.pl_say)
	{
		p.pl_say = time + 10;
		Pilot_Say(p, (made && made.bw_mode > MST_WAIT) ? sprintf("boss %g%%, stage %g, lost %g so far", 100 * made.health / made.max_health, made.md_stage, p.pl_hurt) : sprintf("leg %g, lost %g so far, after %s %g at %v", p.pl_leg, p.pl_hurt, p.pl_foe.netname, p.pl_foe.health, p.pl_foe.origin));
	}
	if (p.health < p.max_health * 0.4 && p.qdc_potions > 0)
		Player_DrinkPotion(p);

	t = Pilot_Foe(p, fly ? 420 : 330);
	reach = fly ? 260 : 58;
	if (made && made.bw_mode > MST_WAIT && made.health > 0 && made.takedamage)
	{
		if (!t || vlen(t.origin - p.origin) > 140)
			t = made;
		if (t == made)
			reach = fly ? 300 : 74;
		// a blow on its way? He takes a moment to see it, and now and then does not
		mode = made.bw_mode;
		if (mode != p.pl_mode)
		{
			p.pl_mode = mode;
			p.pl_seen = time + 0.35;
			p.pl_blind = random() < 0.16;
			p.pl_side = (random() < 0.5) ? -1 : 1;
		}
		if (time > p.pl_seen && !p.pl_blind)
			danger = mode;
	}
	p.button0 = p.fire2 = 0;
	p.pl_foe = t;
	if (t)
	{
		p.cursor_trace_ent = t;
		p.cursor_trace_endpos = t.origin;
		d = FlatDist(p.origin, t.origin);
		if (d < reach + 30 && (!fly || CanSee(p.origin + '0 0 20', t)))
			p.button0 = 1;
		else if (d > reach + 60)
			p.fire2 = 1;
		to = FlatDir(p.origin, t.origin);
		if (d > reach)
			go = to;
		else if (fly && d < 150)
			go = to * -1;
	}
	else
	{
		p.cursor_trace_ent = world;
		if (made && made.bw_mode > MST_WAIT)
			go = '0 0 0';
		else if (p.origin_z > 850 && p.origin_x < 2000)
		{
			if (p.origin_z > 1750 && p.pl_leg < 4)
				p.pl_leg = 5;
			// up the outside: along the ledges, round the corners
			to = (p.pl_leg >= 5) ? [400, 900, 0] : (p.pl_leg == 4) ? Pilot_At(4, -60, 190) : Pilot_At(p.pl_leg, 830, 190);
			if (FlatDist(p.origin, to) < 60 && p.pl_leg < 5)
			{
				Pilot_Say(p, sprintf("REACHED corner %g", p.pl_leg));
				p.pl_leg += 1;
			}
			go = FlatDir(p.origin, to);
		}
		else if (p.origin_x > 2100)
		{
			// on the lift, and off it at the top
			to = (tower_lift.trap_state == LIFT_THERE) ? [LIFT_X, 1010, 0] : [LIFT_X, LIFT_Y, 0];
			if (FlatDist(p.origin, to) > 24)
				go = FlatDir(p.origin, to);
		}
		else if (p.origin_z < -700)
		{
			to = Pilot_Room(p);
			if (time > p.pl_late)
			{
				if (p.pl_late && tower_lift.trap_state != LIFT_READY)
				{
					Pilot_Say(p, sprintf("gave up on spot %g", p.pl_room));
					p.pl_room += 1;
				}
				p.pl_late = time + 14;
			}
			if (FlatDist(p.origin, to) < 40)
			{
				p.pl_room += (tower_lift.trap_state != LIFT_READY);
				p.pl_late = time + 14;
			}
			else
				go = FlatDir(p.origin, to);
		}
	}
	if (danger == MST_BURST || danger == MST_SLAM || danger == MST_SWING || danger == MST_HOP)
		go = FlatDir(made.origin, p.origin);
	else if (danger == MST_BOLTS || danger == MST_BEAM || danger == MST_CHARGE || danger == MST_SAW)
	{
		to = FlatDir(made.origin, p.origin);
		go = [to_y, -to_x, 0] * p.pl_side;
	}
	// a bolt is coming down here: out of it, if he has seen it
	entity bo;
	for (bo = findradius(p.origin, 80); bo; bo = bo.chain)
		if (bo.think == Bolt_Land && bo.nextthink < time + 0.65 && !p.pl_blind)
			go = (FlatDist(p.origin, bo.origin) > 6) ? FlatDir(bo.origin, p.origin) : [p.pl_side, 0, 0];
	// and what he has learned, whenever it is ready
	if (t && time > p.pl_cast)
	{
		p.pl_cast = time + 0.8;
		d = floor(random() * 4);
		if (Skill_Exists(p.qdc_class, Skill_OnKey(d)) && p.sk[Skill_OnKey(d)])
			Skill_Cast(p, d);
	}
	// stuck on something: round it
	if (go != '0 0 0' && time > p.pl_stuck)
	{
		p.pl_stuck = time + 0.6;
		if (FlatDist(p.origin, p.pl_last) < 12)
			p.pl_turn = time + 0.7;
		p.pl_last = p.origin;
	}
	if (time < p.pl_turn)
		go = go * 0.4 + [go_y, -go_x, 0] * ((p.pl_side >= 0) ? 1 : -1);
	p.pl_go = go;
}

// His legs: instead of what the keys say
void Pilot_Walk(entity p)
{
	if (!p.pl_on || p.health <= 0)
		return;
	makevectors([0, input_angles_y, 0]);
	input_movevalues = [p.pl_go * v_forward, p.pl_go * v_right, 0] * 400;
	if ((p.pl_mode == MST_STAMP && time > p.pl_seen + 0.3 && !p.pl_blind && made && made.bw_mode == MST_STAMP) || time < p.pl_turn - 0.4)
		input_buttons = input_buttons | 2;
}
#endif
