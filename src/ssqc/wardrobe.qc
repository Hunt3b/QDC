// wardrobe.qc
// (Since round 42 a hero has one class for life, and what had been put aside went to
// a hero of its own: Old_Hero in shared/herofile.qc. This is still here for testing,
// where a class can be changed.)
//
// Every class keeps what is its own. When a hero changes class, the weapons the
// new one has no use for are put aside with the old class, and so is what that
// class had learned. Changing back takes it all up again. Armour, rings and the
// rest stay on: anybody can wear those.
//
// What is put aside is an entity of the class "asideitem", so nothing that looks
// through a pack or a chest finds it. In the saved game and in parm_string
// (campaign.qc) it is a line that begins with "W|" and the class. "K|" is the
// skills of a class.

#define CLASSES 4
.float it_aside;                 // which class it is waiting for
.string aside_skills[CLASSES + 1];

float Aside_Load(entity p, string s)
{
	string w = substring(s, 0, 2);
	float c = stof(substring(s, 2, 1));
	if ((w != "W|" && w != "K|") || substring(s, 3, 1) != "|")
		return FALSE;
	if (c < CLASS_WARDEN || c > CLASS_STALKER)
		return TRUE;
	if (w == "K|")
	{
		p.aside_skills[c] = s;
		return TRUE;
	}
	entity e = Item_Load(p, substring(s, 4, -1));
	if (e)
	{
		e.classname = "asideitem";
		e.it_aside = c;
	}
	return TRUE;
}

string Aside_Save(entity p)
{
	string s = "";
	entity e;
	float c;
	for (e = find(world, classname, "asideitem"); e; e = find(e, classname, "asideitem"))
		if (e.owner == p)
			s = strcat(s, "W|", ftos(e.it_aside), "|", Item_Save(e), "\n");
	for (c = CLASS_WARDEN; c <= CLASS_STALKER; c++)
		if (c != p.qdc_class && p.aside_skills[c] != "")
			s = strcat(s, p.aside_skills[c], "\n");
	return s;
}

void Aside_Clear(entity p)
{
	entity e, nx;
	float c;
	for (e = find(world, classname, "asideitem"); e; e = nx)
	{
		nx = find(e, classname, "asideitem");
		if (e.owner == p)
			remove(e);
	}
	for (c = CLASS_WARDEN; c <= CLASS_STALKER; c++)
		p.aside_skills[c] = "";
}

// From one class to another. (was: 0 for somebody who had none yet)
void Class_Aside(entity p, float was, float now)
{
	entity e, nx, o;
	float i, forc, slot;
	string s;
	for (e = find(world, classname, "invitem"); e; e = nx)
	{
		nx = find(e, classname, "invitem");
		forc = Item_ForClass(e.it_base);
		if (e.owner != p || !e.it_equip || !was || (e.it_equip != SLOT_WEAPON && e.it_equip != SLOT_OFF && (!forc || forc == now)))
			continue;
		e.classname = "asideitem";
		e.it_aside = was;
	}
	for (e = find(world, classname, "asideitem"); e; e = nx)
	{
		nx = find(e, classname, "asideitem");
		if (e.owner != p || e.it_aside != now)
			continue;
		slot = e.it_equip;
		o = Inv_Equipped(p, slot);
		if (o)
		{
			o.it_equip = 0;
			if (!Inv_Place(p, o))
			{
				o.it_equip = slot;       // no room for what is there now: it waits a while longer
				continue;
			}
		}
		e.classname = "invitem";
		e.it_aside = 0;
	}

	if (was)
	{
		s = strcat("K|", ftos(was));
		for (i = 0; i < SKILLS; i++)
			s = strcat(s, "|", ftos(p.sk[i]));
		p.aside_skills[was] = s;
	}
	Skill_Reset(p);
	float n = tokenizebyseparator(p.aside_skills[now], "|");
	if (n > 2)
		for (i = 0; i < SKILLS && i + 2 < n; i++)
			p.sk[i] = bound(0, stof(argv(i + 2)), SKILL_MAX);
	if (Skill_Points(p) < 0)
		Skill_Reset(p);
	Growth_Stats(p);
}

// Everybody has one class for life
void Class_Ask(entity p)
{
	centerprint(p, strcat("You are a ", Class_Name(p.qdc_class), "\n\nTo play another class, make a new\nhero on the title screen"));
}
