// tower.qc
// The Winding Tower: a test. A ledge that climbs round a solid tower, with rooms and windows
// in the wall, and the camera turns with whoever goes round it (src/csqc/turn.qc). The map is
// made by tools/tower.py, which says how to make it taller. There is no road to it yet: it is
// reached with "map qdc_tower".
//
// Like the slipgate level it counts as open country (level_num 0): there are no lives to lose,
// whoever falls gets up again at the last fire, and the saved game says Hallowmere.

#define TOWER_DROP 420           // further than this below where they stood: over the edge

// Fallen off, though the bottom is still a long way down. (campaign.qc puts them back)
// Only while they are dropping fast: somebody who was taken to a lower lap has not fallen.
float Tower_Fell(entity p)
{
	return place_num == PLACE_TOWER && p.safe_org != '0 0 0' && p.velocity_z < -500 && p.origin_z < p.safe_org_z - TOWER_DROP;
}

// Map entity: a torch on the wall. Its light is in the map
void qdc_sconce()
{
	makevectors([0, self.angles_y, 0]);
	Sconce_Put(self.origin, v_forward, TRUE);
	remove(self);
}

float tower_next;
void Tower_Frame()
{
	entity e, nx, oself = self;
	if (time < tower_next)
		return;
	tower_next = time + 0.25;
	// Whoever is thrown over the edge stays down there
	for (e = find(world, classname, "enemy"); e; e = nx)
	{
		nx = find(e, classname, "enemy");
		if (e.health > 0 && e.origin_z < -200 && !(e.flags & FL_FLY))
		{
			self = e;
			T_Damage(e, (e.enemy.classname == "player") ? e.enemy : world, e.health + 500, '0 0 -1', 0, 1, FALSE);
			self = oself;
		}
	}
}

// Map entity: the way out, on the roof
void Tower_ExitThink()
{
	float a = time * 4, i;
	self.nextthink = time + 0.1;
	for (i = 0; i < 3; i++)
		particle(self.origin + [cos(a + i * 2.09) * 44, sin(a + i * 2.09) * 44, -18 + random() * 60], '0 0 1', 145, 4);
	entity p = Player_Near(self.origin, 50);
	if (level_ending || !p || !p.qdc_class)
		return;
	Team_Print(sprintf("%s\n\nMonsters left behind: %g\n\nBack to Hallowmere", Level_Name(PLACE_TOWER), enemies_alive));
	te_teleport(p.origin);
	sound(p, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NONE);
	Level_Goto(PLACE_TOWN, FALSE, 3);
}
void qdc_towerexit()
{
	self.classname = "exit";
	self.solid = SOLID_NOT;
	self.think = Tower_ExitThink;
	self.nextthink = time + 1;
}
