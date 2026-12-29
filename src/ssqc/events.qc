// events.qc
// Things that happen in the open country besides packs of monsters. shuffle.qc deals a
// few of them out for every trip (Shuffle_Event):
//
//   a carter whose wagon has been stopped. Get them off him and he will sell you things
//   a stone with two bowls: one wants gold and one wants blood
//   a chest that belonged to somebody, who notices
//   somebody tied up
//   bright stuff showing in the rock

float ev_tag, ev_gem;
void Quest_More(float i, float n);
float Quest_Guards(float tag, vector o);
void Quest_Pack(vector o, float mon, float tag, float middle, float named, float friends);
void Event_Ambush(vector o, entity p, float mon, float n);
void Event_Tag_Pack(vector o, float mon, float tag, float friends);
void Vendor_Think();

float event_tags;            // the guards of each of these have a number of their own, from here
#define EVENT_TAG 20

void Event_Prop(vector o, string m, float yaw, float sc)
{
	entity e = spawn();
	setmodel(e, strcat("progs/qdc_", m, ".mdl"));
	traceline(o + '0 0 20', o - '0 0 80', MOVE_NOMONSTERS, world);
	setorigin(e, trace_endpos);
	e.angles_y = yaw;
	e.scale = sc;
	e.pvsflags = PVSF_IGNOREPVS;
}

// ---------------------------------------------------------------------------
// Somebody tied up. qu_tag: whose job it is, or just their guards' number
// ---------------------------------------------------------------------------
void Captive_Gone()
{
	self.nextthink = time + 0.1;
	self.m_f += 1;
	self.frame = 8 + self.m_f % 8;
	if (time > self.pain_finished || !walkmove(self.angles_y, 9))
	{
		self.alpha = (self.alpha ? self.alpha : 1) - 0.1;
		if (self.alpha <= 0.1)
			remove(self);
	}
}

void Captive_Think()
{
	entity p = Player_Near(self.origin, 80);
	self.nextthink = time + 0.1;
	self.m_f += 1;
	self.frame = floor(self.m_f / 2) % 8;
	if (!p)
		return;
	if (Quest_Guards(self.qu_tag, self.origin))
	{
		if (time > self.fk_until)
		{
			self.fk_until = time + 6;
			Say_At(self, "Prisoner", (random() < 0.5) ? "Not yet. Them first. Then me." : "Behind you. Behind you! Oh, you'd seen it.", 3);
		}
		return;
	}
	self.angles_y = vectoyaw(p.origin - self.origin);
	Say_At(self, "Prisoner", Graft_Count(p) >= CORRUPT_BEAST ? "Oh, no. No, no. Oh. You're... letting me go? Thank you. Please don't come with me."
		: ((random() < 0.5) ? "They were arguing about which end to start. Thank you. Thank you. Which way is anywhere else?" : "I'd made my peace. Now I'll have to do it all again. Thank you!"), 5);
	sound(self, CHAN_AUTO, "misc/talk.wav", 0.8, ATTN_NORM);
	if (self.qu_tag < EVENT_TAG)
		Quest_More(self.qu_tag - 1, 1);
	else
	{
		loot_by = p;
		Loot_Spawn(LOOT_GOLD, self.origin + '30 0 0', 60 + floor(random() * 60));
		Loot_Drop(Gem_Random(0.2), self.origin + '-30 0 0');
		loot_by = world;
	}
	self.angles_y = vectoyaw(self.origin - p.origin);
	self.classname = "captive_gone";
	self.qu_tag = 0;
	self.pain_finished = time + 2.4;
	self.think = Captive_Gone;
	self.nextthink = time + 2;
}

void Captive_Make()
{
	float k = RndInt(3);
	self.classname = "captive";
	if (Wood_Gone(self))
	{
		remove(self);
		return;
	}
	setmodel(self, (k == 0) ? "progs/qdc_farmer.mdl" : ((k == 1) ? "progs/qdc_maid.mdl" : "progs/qdc_monk.mdl"));
	setsize(self, VEC_HULL_MIN, VEC_HULL_MAX);
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_STEP;
	self.flags |= FL_ONGROUND;
	self.pvsflags = PVSF_IGNOREPVS;
	self.drawflags = 6;
	self.abslight = 0.2;
	self.colormod = '0.8 0.7 0.65';
	self.qu_tag = ev_tag;
	droptofloor();
	Event_Prop(self.origin + '0 34 0', "stocks", 270, 1);
	self.think = Captive_Think;
	self.nextthink = time + 1;
}

// ---------------------------------------------------------------------------
void Event_Vein()
{
	self.ch_gems = ev_gem;
	self.angles_y = RndInt(4) * 90;
	qdc_vein();
}

// ---------------------------------------------------------------------------
// Two bowls
// ---------------------------------------------------------------------------
#define BOWL_GOLD 1
#define BOWL_BLOOD 2
#define BOWL_WAIT 14
void Bowl_Think()
{
	entity p = Player_Near(self.origin, 48);
	float price = ceil(110 * (1 + Threat() * 0.12) / 10) * 10;
	self.nextthink = time + 0.1;
	if (random() < 0.5)
		particle(self.origin + '0 0 34', '0 0 1.5', (self.qdc_kind == BOWL_GOLD) ? 109 : 73, 2);
	if (!p)
	{
		self.count = 0;
		return;
	}
	if (time < self.pain_finished || !p.qdc_class)
		return;
	self.count += 1;
	if (self.count == 1)
		centerprint(p, (self.qdc_kind == BOWL_GOLD) ? strcat("This bowl is full of coins, and all of them are looking at you\n\nstay here to give it ", ftos(price), " gold") : "This bowl is dry. It would rather not be\n\nstay here to give it half your blood");
	if (self.count < BOWL_WAIT)
		return;
	self.count = 0;
	self.pain_finished = time + 3;
	if (self.qdc_kind == BOWL_GOLD)
	{
		if (p.qdc_gold < price)
		{
			centerprint(p, "It has counted what you have\nIt isn't enough");
			return;
		}
		p.qdc_gold -= price;
		loot_by = p;
		Loot_Item(self.origin + '0 -50 20', Legend_Roll(0.03) ? RARITY_LEGENDARY : ((random() < 0.4) ? RARITY_ACCURSED : RARITY_ENCHANTED));
		loot_by = world;
		sound(self, CHAN_AUTO, "weapons/lock4.wav", 1, ATTN_NORM);
		centerprint(p, "Something under the stone gives change");
	}
	else
	{
		p.health = max(1, floor(p.health * 0.5));
		p.qdc_hitcount += 1;
		p.qdc_hitpow = 1;
		Blood_Spray(p.origin, '0 0 1', 70);
		sound(p, CHAN_VOICE, "player/pain4.wav", 1, ATTN_NORM);
		loot_by = p;
		Loot_Drop(Gem_Random(0.45), self.origin + '-30 -50 20');
		Loot_Drop(Gem_Random(0.25), self.origin + '30 -50 20');
		loot_by = world;
		centerprint(p, "The bowl is full\n\nSomething has smelled it");
		Event_Ambush(self.origin, p, self.qdc_mon, 5);
	}
	// It is one or the other
	entity e, nx;
	for (e = find(world, classname, "bowl"); e; e = nx)
	{
		nx = find(e, classname, "bowl");
		if (vlen(e.origin - self.origin) < 260)
		{
			e.classname = "bowl_done";
			e.effects = 0;
			e.think = SUB_Null;
			e.nextthink = 0;
		}
	}
}

void Bowl_Put(vector o, float kind, float mon)
{
	entity e = spawn();
	e.classname = "bowl";
	if (Wood_Gone(e))
	{
		remove(e);
		return;
	}
	e.qdc_kind = kind;
	e.qdc_mon = mon;
	setmodel(e, "progs/qdc_font.mdl");
	traceline(o + '0 0 20', o - '0 0 80', MOVE_NOMONSTERS, world);
	setorigin(e, trace_endpos);
	e.pvsflags = PVSF_IGNOREPVS;
	e.drawflags = 6;
	e.abslight = 0.3;
	e.colormod = (kind == BOWL_GOLD) ? '1.5 1.2 0.6' : '1.5 0.6 0.6';
	e.effects = (kind == BOWL_GOLD) ? EF_DIMLIGHT : EF_DIMLIGHT | EF_RED;
	e.think = Bowl_Think;
	e.nextthink = time + 1;
}

// They come out of the ground all round
void Event_Ambush(vector o, entity p, float mon, float n)
{
	float i, a, k;
	vector at = o;
	entity e;
	for (i = 0; i < n; i++)
	{
		for (k = 0; k < 8; k++)
		{
			a = (i + random()) * 6.28 / n;
			at = o + [cos(a), sin(a), 0] * (170 + random() * 80) + '0 0 30';
			tracebox(at, '-24 -24 -20', '24 24 40', at, MOVE_NORMAL, world);
			if (!trace_startsolid && !trace_allsolid)
				break;
		}
		if (k == 8)
			continue;
		e = Mon_Create(mon, at, (i == 0) ? 1 : 0, TRUE);
		if (i)
			Mon_Lesser(e);
		Mon_Alert(e, p, FALSE);
		particle(at, '0 0 3', 73, 40);
	}
}

// ---------------------------------------------------------------------------
// Whose chest it was
// ---------------------------------------------------------------------------
void Owner_Think()
{
	self.nextthink = time + 0.2;
	entity c = self.goalentity;
	if (c.clickable)
		return;
	entity p = Player_Near(self.origin, 400);
	if (p && c.classname == "chest")
	{
		sound(self, CHAN_AUTO, "zombie/z_idle.wav", 1, 0.5);
		centerprint(p, "It wasn't lost\n\nIt was being kept");
		Event_Ambush(self.origin, p, self.qdc_mon, 6);
	}
	remove(self);
}

// ---------------------------------------------------------------------------
// The carter
// ---------------------------------------------------------------------------
void Carter_Think()
{
	self.nextthink = time + 0.3;
	entity p = Player_Near(self.origin, 260);
	if (!p)
		return;
	if (Quest_Guards(self.qu_tag, self.origin))
	{
		if (time > self.fk_until)
		{
			self.fk_until = time + 7;
			Say_At(self, "From under the wagon", (random() < 0.5) ? "I'm open! I'm open for business! Only there's a queue!" : "Take anything you like off them! It's all mine!", 3);
		}
		return;
	}
	Say_At(self, "Tam Wick, Carrier", "Oh, well struck. I had my eyes shut, but well struck. Come here. You get the honest prices.", 5);
	self.qdc_kind = VENDOR_CARTER;
	self.netname = "";
	self.think = Vendor_Think;
	self.nextthink = time + 0.5;
}

// A pack that is minding something: how many are left is Quest_Guards
void Event_Tagged()
{
	Event_Monster();
	self.qu_tag = ev_tag;
}

void Event_Tag_Pack(vector o, float mon, float tag, float friends)
{
	float i, a;
	ev_mon = mon;
	ev_tag = tag;
	ev_elite = 1;
	ev_named = 0;
	ev_lesser = FALSE;
	Shuffle_Stand(Shuffle_Spawn(o, Event_Tagged), o, '0 0 0');
	ev_elite = 0;
	ev_lesser = TRUE;
	for (i = 0; i < friends; i++)
	{
		a = (i + Rnd()) * 6.28 / friends;
		Shuffle_Stand(Shuffle_Spawn(o, Event_Tagged), o, [cos(a), sin(a), 0] * 130);
	}
}

void Shuffle_Event2(float kind, vector o, float mon)
{
	entity e, v;
	float i;
	vector g;
	switch (kind)
	{
	case 3:
		Event_Prop(o + '0 60 0', "wagon", RndInt(360), 1);
		Event_Prop(o + '90 40 0', "bones", RndInt(360), 1);
		ev_tag = EVENT_TAG + event_tags++;
		e = spawn();
		e.classname = "vendor";
		setorigin(e, o - '0 10 0');
		e.qu_tag = ev_tag;
		e.solid = SOLID_NOT;
		e.think = Carter_Think;
		e.nextthink = time + 2;
		Event_Tag_Pack(o - '0 60 0', mon, ev_tag, 5);
		break;
	case 4:
		Event_Prop(o + '0 40 0', "monolith", 270, 0.8);
		Bowl_Put(o + '-70 0 0', BOWL_GOLD, mon);
		Bowl_Put(o + '70 0 0', BOWL_BLOOD, mon);
		break;
	case 5:
		ev_rare = RARITY_LEGENDARY;        // one of the large ones (hoard.qc)
		ev_gold = 120 + RndInt(80);
		v = Shuffle_Spawn(o - '0 0 26', Event_Chest);
		Event_Prop(o + '-60 30 0', "skulls", RndInt(360), 1);
		Event_Prop(o + '60 30 0', "candles", RndInt(360), 1);
		e = spawn();
		setorigin(e, o);
		e.goalentity = v;
		e.qdc_mon = mon;
		e.think = Owner_Think;
		e.nextthink = time + 2;
		break;
	case 6:
		ev_tag = EVENT_TAG + event_tags++;
		Shuffle_Spawn(o, Captive_Make);
		Event_Tag_Pack(o, mon, ev_tag, 4);
		break;
	case 7:
		ev_gem = 0.45;
		for (i = 0; i < 3; i++)
		{
			g = o + [cos(i * 2.09 + 0.5), sin(i * 2.09 + 0.5), 0] * 95;
			if (Shuffle_Room(g, o, 24))
				Shuffle_Spawn(g - '0 0 26', Event_Vein);
		}
		Event_Pack(o - '0 40 0', (place_num == PLACE_PANS) ? mon : MON_DELVER, 1, 0, 3);
		break;
	}
	ev_tag = 0;
}
