// vendor.qc
// Three traders set up in the village once somebody in the team has beaten
// the campaign. Walk up to one to trade. Their stock is better than what
// monsters drop, and changes every time you come back.
//
//   Grim, the smith      weapons and armour, and cuts new sockets
//   Ysolde, the jeweller gems, rings and amulets
//   Old Wen, the alchemist  potions, ammunition, odd weapons, mystery parcels
//
// Marrowby has three of its own, and they are always there:
//   Hob Tarrow, the tanner  armour, and a weapon or two
//   Mother Sexton           relics: rings, amulets, a gem, and one piece of a set
//   Pike, the eel-wife      medkits, ammunition, parcels
//
// Skarhold has two, and what the first one sells is sold nowhere else (runes.qc):
//   Asta Ash-Hand           weapons with a rune in them, and she cuts sockets
//   Bersi                   talismans, pelts, medkits, nails
// And so has Emberley:
//   Marget                  armour that has been through a fire, rings, a piece of a set
//   Tobb                    launchers and what goes in them, medkits, parcels
// Lastwater, where the sea was:
//   Goody Cask              rings, a belt, medkits, ammunition, parcels
//   Eli Sparrow             what comes out of wrecks: weapons and armour, sockets
// On the road, when something has stopped his wagon (events.qc):
//   Tam Wick                a bit of everything, for less
// And there is one more, who doesn't show himself to everybody (Thimble_*, below).

#define SHOP_MAX 10
.float vd_under;             // has had something put under the counter
void Vendor_Under(entity v);
entity Shop_Find(entity v, float n);
float Marks_Have(float b);        // quests.qc
void Marks_Set(float b);
float Quest_Favour(float place);
void Prize_Clear(entity v);

string Vendor_Name(float k)
{
	if (k == 1) return "Grim, the Smith";
	if (k == 2) return "Ysolde, the Rune Trader";
	if (k == 4) return "Hob Tarrow, the Tanner";
	if (k == 5) return "Mother Sexton, Relics";
	if (k == 6) return "Pike, the Eel-wife";
	if (k == 7) return "Asta Ash-Hand, the Rune-Smith";
	if (k == 9) return "Bersi, Hides and Harpoons";
	if (k == 10) return "Marget, Burnt Goods";
	if (k == 11) return "Tobb, What's Left";
	if (k == 12) return "Goody Cask, Dry Goods";
	if (k == 13) return "Eli Sparrow, Salvage";
	if (k == VENDOR_CHEESE) return "Brother Odo, Cheeses";
	if (k == VENDOR_FOUND) return "Brother Fold, Things Dropped";
	if (k == VENDOR_ALLEY) return "Mr. Thimble";
	if (k == VENDOR_CARTER) return "Tam Wick, Carrier";
	if (k == VENDOR_STASH) return "Your Chest";
	return "Old Wen, the Alchemist";
}

string Vendor_Greeting(float k)
{
	if (k == 1) return "Good steel. Mostly not haunted.";
	if (k == 2) return "They were eyes, once. Now they are pretty.";
	if (k == 4) return "It's leather. Don't ask off what.";
	if (k == 5) return "Buried once. We thought better of it.";
	if (k == 6) return "It'll keep you alive, mostly.";
	if (k == 7) return "Orm cuts the word. I give it something to be angry in.";
	if (k == 9) return "Warm, that one. It's still a bit cross, but it's warm.";
	if (k == 10) return "It's only singed. Rub it and it comes off. Mostly.";
	if (k == 11) return "Everything here survived a dragon. That's a guarantee, that is.";
	if (k == 12) return "It's all dry. That's not a boast, love, that's the trouble.";
	if (k == 13) return "Whoever had it has finished with it. I did check. Mostly I checked.";
	if (k == VENDOR_CHEESE) return "The blue one is meant to be. The other blue one isn't.";
	if (k == VENDOR_FOUND) return "It came down the gorge. We listened a while, and nobody came down after it.";
	if (k == VENDOR_ALLEY) return "There you are. Let me look at you. Oh, that's lovely work. Family price.";
	if (k == VENDOR_CARTER) return "You've saved the lot, so it's cheap. It's only a bit chewed.";
	if (k == VENDOR_STASH) return "Only you can see or take what you leave in here.";
	return "Drink it. Don't smell it first.";
}

void Shop_Add(entity it, float price)
{
	it.classname = "shopitem";
	it.owner = self;
	it.it_price = price;
	it.count = self.count;       // its place on the shelf
	it.solid = SOLID_NOT;
	self.count += 1;
}

// Potions, ammunition and services: never sold out.
void Shop_AddKind(float kind, string n, string d, float price)
{
	entity it = spawn();
	it.it_base = kind;
	it.netname = n;
	it.it_desc = d;
	Shop_Add(it, price);
}

void Shop_AddPrise()
{
	Shop_AddKind(SHOP_PRISE, "Prise Out Runes", "Takes the runes out of the weapon you\nare holding, unharmed. If it has none,\nout of your helmet, then your armour.", 90);
}

// Gems come out as good as they went in. FALSE if there was nothing to do.
float Shop_Prise(entity p)
{
	float i, g;
	entity w = world;
	for (i = 0; i < 4 && (!w || !Item_GemCount(w) || w.it_word); i++)
		w = Inv_Equipped(p, (i == 0) ? SLOT_WEAPON : ((i == 1) ? SLOT_OFF : ((i == 2) ? SLOT_HEAD : SLOT_CHEST)));
	if (w && w.it_word)
	{
		centerprint(p, "Those runes have become a word\nand won't come out again");
		return FALSE;
	}
	if (!w || !Item_GemCount(w))
	{
		centerprint(p, "Nothing you wear has runes in it");
		return FALSE;
	}
	for (i = 0; i < 3; i++)
	{
		g = w.it_g1;
		if (!g)
			break;
		entity it = Gem_Create(18 + floor(g / 10), g % 10);
		if (!Inv_Give(p, it, FALSE))
		{
			remove(it);
			centerprint(p, "Your pack is full");
			break;
		}
		w.it_g1 = w.it_g2;
		w.it_g2 = w.it_g3;
		w.it_g3 = 0;
	}
	Item_Describe(w);
	return i > 0;
}

void Vendor_Stock()
{
	float i, old = item_power, r;
	entity it;
	// Shelves carry better goods than corpses do.
	item_power = item_power * 1.1;
	self.count = 0;
	if (self.qdc_kind == 1)
	{
		for (i = 0; i < 8; i++)
		{
			r = random();
			do
			{
				it = Item_Create(Item_RandomBase(), (r < 0.03 + 0.25 * Riches()) ? RARITY_ACCURSED : ((i % 4 == 0) ? RARITY_COMMON : RARITY_ENCHANTED));
				// First four shelves are weapons, the rest armour.
				if ((i < 4) == (it.it_kind == SLOT_WEAPON) && it.it_kind != SLOT_RING && it.it_kind != SLOT_AMULET)
					break;
				remove(it);
			} while (1);
			Shop_Add(it, Item_Value(it));
		}
		if (run_num && random() < 0.08)
		{
			it = Leg_Random();
			Shop_Add(it, Item_Value(it));
		}
		Shop_AddKind(SHOP_SOCKET, "Cut a Socket", "Adds one socket to the weapon\nyou are holding (3 at most)", 380);
	}
	else if (self.qdc_kind == 2)
	{
		for (i = 0; i < 6; i++)
		{
			it = Gem_Create(ITEM_RUBY + i, (random() < 0.5 * Riches()) ? 3 : ((random() < 0.4 + Riches()) ? 2 : 1));
			Shop_Add(it, Item_Value(it));
		}
		for (i = 0; i < 3; i++)
		{
			it = Item_Create((i & 1) ? ITEM_AMULET : ITEM_RING, (i < 3 - 2 * Riches()) ? RARITY_ENCHANTED : RARITY_ACCURSED);
			Shop_Add(it, Item_Value(it));
		}
		Shop_AddPrise();
	}
	else if (self.qdc_kind == 4)
	{
		for (i = 0; i < 8; i++)
		{
			it = Item_Create((i == 5) ? ITEM_BELT : (i < 5) ? ITEM_HELM + (i & 3) : Item_RandomBase(), (random() < 0.1 + 0.25 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED);
			Shop_Add(it, Item_Value(it));
		}
	}
	else if (self.qdc_kind == 5)
	{
		it = (random() < 0.3) ? Set_Find(1 + floor(random() * SETS)) : Item_Create(ITEM_RING, RARITY_ACCURSED);
		Shop_Add(it, Item_Value(it));
		for (i = 0; i < 5; i++)
		{
			it = Item_Create((i & 1) ? ITEM_AMULET : ITEM_RING, (i < 4.5 - Riches()) ? RARITY_ENCHANTED : RARITY_ACCURSED);
			Shop_Add(it, Item_Value(it));
		}
		for (i = 0; i < 2; i++)
		{
			it = Gem_Random(0.2);
			Shop_Add(it, Item_Value(it));
		}
		Shop_AddPrise();
	}
	else if (self.qdc_kind == 7)
	{
		for (i = 0; i < 5; i++)
		{
			// One for whoever is here, and after that whatever she has
			it = Rune_Create((i < 4) ? Rune_Weapon(i) : Rune_Base(), (random() < 0.15 + 0.3 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED);
			Shop_Add(it, Item_Value(it));
		}
		for (i = 0; i < 2; i++)
		{
			it = Gem_Random(0.25);
			Shop_Add(it, Item_Value(it));
		}
		Shop_AddKind(SHOP_SOCKET, "Cut a Socket", "Adds one socket to the weapon\nyou are holding (3 at most)", 380);
		Shop_AddPrise();
	}
	else if (self.qdc_kind == 9)
	{
		for (i = 0; i < 5; i++)
		{
			it = Rune_Create((i & 1) ? ITEM_PELT : ITEM_TALISMAN, (random() < 0.15 + 0.3 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED);
			Shop_Add(it, Item_Value(it));
		}
		it = Item_Create(ITEM_BELT, RARITY_ENCHANTED);
		Shop_Add(it, Item_Value(it));
		Shop_AddKind(SHOP_POTION, "Medkit", "Restores 60 health,\nor two fifths if that is more", 35);
		Shop_AddKind(SHOP_NAILS, "50 Nails", "For the nailgun", 40);
		Shop_AddKind(SHOP_ROCKETS, "5 Rockets", "For grenade and rocket launchers", 50);
	}
	else if (self.qdc_kind == 10)
	{
		it = (random() < 0.3) ? Set_Find(1 + floor(random() * SETS)) : Item_Create(ITEM_RING, RARITY_ACCURSED);
		Shop_Add(it, Item_Value(it));
		for (i = 0; i < 8; i++)
		{
			it = Item_Create((i < 4) ? ITEM_HELM + i : ((i < 6) ? ITEM_RING : ((i == 6) ? ITEM_BELT : Item_RandomBase())), (random() < 0.15 + 0.35 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED);
			Shop_Add(it, Item_Value(it));
		}
	}
	else if (self.qdc_kind == 11)
	{
		Shop_AddKind(SHOP_POTION, "Medkit", "Restores 60 health,\nor two fifths if that is more", 35);
		Shop_AddKind(SHOP_ROCKETS, "5 Rockets", "For grenade and rocket launchers", 50);
		Shop_AddKind(SHOP_NAILS, "50 Nails", "For the nailgun", 40);
		for (i = 0; i < 3; i++)
		{
			it = Item_Create(ITEM_GRENADES + i, (random() < 0.4) ? RARITY_ACCURSED : RARITY_ENCHANTED);
			Shop_Add(it, Item_Value(it));
		}
		it = Gem_Random(0.3);
		Shop_Add(it, Item_Value(it));
		Shop_AddPrise();
		Shop_AddKind(SHOP_MYSTERY, "Something In A Bucket", "He says it was moving when he found it.\nCould be anything. Even a legendary.", 320);
	}
	else if (self.qdc_kind == 12)
	{
		Shop_AddKind(SHOP_POTION, "Medkit", "Restores 60 health,\nor two fifths if that is more", 35);
		Shop_AddKind(SHOP_NAILS, "50 Nails", "For the nailgun", 40);
		Shop_AddKind(SHOP_ROCKETS, "5 Rockets", "For grenade and rocket launchers", 50);
		for (i = 0; i < 4; i++)
		{
			it = Item_Create((i == 3) ? ITEM_BELT : ((i & 1) ? ITEM_AMULET : ITEM_RING), (random() < 0.1 + 0.4 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED);
			Shop_Add(it, Item_Value(it));
		}
		it = Gem_Random(0.35);
		Shop_Add(it, Item_Value(it));
		Shop_AddKind(SHOP_MYSTERY, "Something In A Barrel", "It was full of herring, and now it isn't.\nCould be anything. Even a legendary.", 320);
	}
	else if (self.qdc_kind == 13)
	{
		for (i = 0; i < 7; i++)
		{
			it = Item_Create((i < 4) ? Item_RandomBase() : ITEM_HELM + (i & 3), (random() < 0.12 + 0.35 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED);
			Shop_Add(it, Item_Value(it));
		}
		Shop_AddKind(SHOP_SOCKET, "Cut a Socket", "Adds one socket to the weapon\nyou are holding (3 at most)", 380);
		Shop_AddPrise();
	}
	else if (self.qdc_kind == VENDOR_CHEESE)
	{
		Shop_AddKind(SHOP_POTION, "Medkit", "Restores 60 health,\nor two fifths if that is more", 35);
		Shop_AddKind(SHOP_ROCKETS, "5 Rockets", "For grenade and rocket launchers", 50);
		Shop_AddKind(SHOP_NAILS, "50 Nails", "For the nailgun", 40);
		for (i = 0; i < 4; i++)
		{
			it = Item_Create((i & 1) ? ITEM_AMULET : ITEM_RING, (random() < 0.12 + 0.35 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED);
			Shop_Add(it, Item_Value(it));
		}
		it = Rune_Create((random() < 0.5) ? ITEM_PELT : ITEM_TALISMAN, (random() < 0.15 + 0.3 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED);
		Shop_Add(it, Item_Value(it));
		Shop_AddKind(SHOP_MYSTERY, "Something In The Rind", "He heard it move in the spring, and wrote it down.\nCould be anything. Even a legendary.", 320);
	}
	else if (self.qdc_kind == VENDOR_FOUND)
	{
		for (i = 0; i < 7; i++)
		{
			it = Item_Create((i < 4) ? Item_RandomBase() : ITEM_HELM + (i & 3), (random() < 0.12 + 0.35 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED);
			Shop_Add(it, Item_Value(it));
		}
		it = Gem_Random(0.3);
		Shop_Add(it, Item_Value(it));
		Shop_AddKind(SHOP_SOCKET, "Cut a Socket", "Adds one socket to the weapon\nyou are holding (3 at most)", 380);
		Shop_AddPrise();
	}
	else if (self.qdc_kind == VENDOR_CARTER)
	{
		Shop_AddKind(SHOP_POTION, "Medkit", "Restores 60 health,\nor two fifths if that is more", 25);
		Shop_AddKind(SHOP_ROCKETS, "5 Rockets", "For grenade and rocket launchers", 35);
		for (i = 0; i < 4; i++)
		{
			it = Item_Lucky((random() < 0.3 + 0.3 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED);
			Shop_Add(it, Item_Value(it) * 0.7);
		}
		it = Gem_Random(0.3);
		Shop_Add(it, Item_Value(it) * 0.7);
	}
	else if (self.qdc_kind == VENDOR_ALLEY)
	{
		item_power = item_power * 1.08;
		for (i = 0; i < 4; i++)
		{
			it = Item_Lucky(RARITY_ACCURSED);
			Shop_Add(it, Item_Value(it));
		}
		if (Legend_Roll(0.18))
			it = Leg_May();
		else
			it = Item_Create((random() < 0.5) ? ITEM_RING : ITEM_AMULET, RARITY_ACCURSED);
		Shop_Add(it, Item_Value(it));
		Shop_AddKind(SHOP_JAR, "Something In A Jar", "Somebody's, once. Fresh, he says.\nHe sews it on while you wait,\nand what was there he keeps", 260);
		Shop_AddKind(SHOP_CUT, "The Small Knife", "Takes off the part of you that is worth\nthe least, and it doesn't hurt.\nDon't ask what he does with them", 120);
		Shop_AddKind(SHOP_MYSTERY, "Something In A Hat", "He won't look at it either.\nCould be anything. Even a legendary.", 280);
	}
	else if (self.qdc_kind == 6)
	{
		Shop_AddKind(SHOP_POTION, "Medkit", "Restores 60 health,\nor two fifths if that is more", 35);
		Shop_AddKind(SHOP_ROCKETS, "5 Rockets", "For grenade and rocket launchers", 50);
		Shop_AddKind(SHOP_NAILS, "50 Nails", "For the nailgun", 40);
		it = Item_Create(ITEM_GRENADES + floor(random() * 3), RARITY_ENCHANTED);
		Shop_Add(it, Item_Value(it));
		Shop_AddKind(SHOP_MYSTERY, "Something In A Net", "It came up this morning.\nCould be anything. Even a legendary.", 320);
	}
	else
	{
		Shop_AddKind(SHOP_POTION, "Medkit", "Restores 60 health,\nor two fifths if that is more", 35);
		Shop_AddKind(SHOP_ROCKETS, "5 Rockets", "For grenade and rocket launchers", 50);
		Shop_AddKind(SHOP_NAILS, "50 Nails", "For the nailgun", 40);
		for (i = 0; i < 3; i++)
		{
			it = Item_Create(ITEM_GRENADES + i, RARITY_ENCHANTED);
			Shop_Add(it, Item_Value(it));
		}
		Shop_AddKind(SHOP_MYSTERY, "Mystery Parcel", "It is warm, and it moves.\nCould be anything. Even a legendary.", 320);
	}
	item_power = old;
	Vendor_Under(self);
}

// Somebody has put in a word for the team (quests.qc): there is something under the counter
void Vendor_Under(entity v)
{
	float old = item_power, i;
	entity it, was, oself = self;
	if (v.qdc_kind == VENDOR_ALLEY || v.qdc_kind == VENDOR_CARTER || v.qdc_kind == VENDOR_STASH || v.vd_under || !v.trap_state || !Marks_Have(Quest_Favour(place_num)))
		return;
	v.vd_under = TRUE;
	self = v;
	item_power = item_power * 1.16;
	it = Legend_Roll(0.06) ? Leg_May() : Item_Lucky(RARITY_ACCURSED);
	i = self.count;
	if (i >= SHOP_MAX)
	{
		// No room on the shelf: something goes that is a thing, and not a service
		for (i = 0; i < SHOP_MAX && (was = Shop_Find(v, i)) && was.it_base >= 30 && was.it_base < 40; i++)
			;
		if (was)
			remove(was);
	}
	self.count = i;
	Shop_Add(it, Item_Value(it));
	self.count = SHOP_MAX;
	self = oself;
	item_power = old;
}

entity Shop_Find(entity v, float n)
{
	entity e;
	for (e = find(world, classname, "shopitem"); e; e = find(e, classname, "shopitem"))
		if (e.owner == v && e.count == n)
			return e;
	return world;
}

// Wear too much of somebody else and it costs you.
float Shop_Price(entity p, entity e)
{
	float k = e.owner.qdc_kind;
	if (k == VENDOR_ALLEY || k == VENDOR_CARTER)
		return ceil(e.it_price);
	return ceil(e.it_price * ((Graft_Count(p) >= CORRUPT_PRICE) ? 1.4 : 1) * (Marks_Have(Quest_Favour(place_num)) ? 0.85 : 1));
}

// Some of them would sooner not, once there is more of somebody else than of you
float Vendor_Shuts(entity v, entity p)
{
	float k = v.qdc_kind;
	return Graft_Count(p) >= CORRUPT_BEAST && (k == 2 || k == 5 || k == 10 || k == 12);
}

void Shop_Send(entity p, entity v)
{
	if (clienttype(p) != CLIENTTYPE_REAL)
		return;
	float i;
	Evt_Begin(EVT_SHOP_BEGIN);
	WriteByte(MSG_MULTICAST, v.qdc_kind);
	WriteByte(MSG_MULTICAST, v.qu_tag);            // whose face it is, when it is a prize
	WriteString(MSG_MULTICAST, (v.qdc_kind == VENDOR_PRIZE) ? v.netname : Vendor_Name(v.qdc_kind));
	if (v.qdc_kind == VENDOR_PRIZE)
		WriteString(MSG_MULTICAST, v.message);
	else
		WriteString(MSG_MULTICAST, (Graft_Count(p) >= CORRUPT_PRICE && v.qdc_kind != VENDOR_STASH && v.qdc_kind != VENDOR_ALLEY && v.qdc_kind != VENDOR_CARTER) ? "For something like you, it costs more." : Vendor_Greeting(v.qdc_kind));
	Evt_End(p);
	for (i = 0; i < SHOP_MAX; i++)
	{
		entity e = Shop_Find(v, i);
		if (!e)
			continue;
		Evt_Begin(EVT_SHOP_ITEM);
		WriteByte(MSG_MULTICAST, i);
		WriteByte(MSG_MULTICAST, e.it_base);
		WriteByte(MSG_MULTICAST, e.it_rarity);
		WriteShort(MSG_MULTICAST, Shop_Price(p, e));
		WriteString(MSG_MULTICAST, e.netname);
		WriteString(MSG_MULTICAST, e.it_desc);
		WriteString(MSG_MULTICAST, (e.it_base < 30 || e.it_base >= 40) ? Inv_Compare(p, e) : "");
		Evt_End(p);
	}
}

void Shop_Close(entity p)
{
	p.shop = world;
	Evt_Begin(EVT_SHOP_BEGIN);
	WriteByte(MSG_MULTICAST, 0);
	WriteByte(MSG_MULTICAST, 255);
	WriteString(MSG_MULTICAST, "");
	WriteString(MSG_MULTICAST, "");
	Evt_End(p);
}

// The part that is worth the least comes off, and it doesn't hurt
float Graft_Part(entity p)
{
	float i, s = -1;
	for (i = 0; i < PLACES; i++)
		if (p.gr_k[i] && (s < 0 || p.gr_g[i] < p.gr_g[s]))
			s = i;
	if (s < 0)
	{
		centerprint(p, "There's nobody on you but you");
		return FALSE;
	}
	centerprint(p, strcat("The ", Part_Name(p.gr_k[s]), " comes away like a wet glove"));
	p.gr_k[s] = p.gr_g[s] = 0;
	Graft_Pack(p);
	Inv_Changed(p);
	return TRUE;
}

void Shop_Buy(entity p, float n)
{
	entity v = p.shop;
	if (!v)
		return;
	entity e = Shop_Find(v, n);
	if (!e)
		return;
	float price = Shop_Price(p, e);
	if (p.qdc_gold < price)
	{
		centerprint(p, "Not enough gold");
		return;
	}
	float k = e.it_base;
	if (k == SHOP_POTION)
	{
		if (p.qdc_potions >= Pot_Max(p)) { centerprint(p, "You can't carry more medkits"); return; }
		p.qdc_potions += 1;
	}
	else if (k == SHOP_ROCKETS)
	{
		if (p.qdc_rockets >= 30) { centerprint(p, "You can't carry more rockets"); return; }
		p.qdc_rockets = min(30, p.qdc_rockets + 5);
	}
	else if (k == SHOP_NAILS)
	{
		if (p.qdc_nails >= 250) { centerprint(p, "You can't carry more nails"); return; }
		p.qdc_nails = min(250, p.qdc_nails + 50);
	}
	else if (k == SHOP_SOCKET)
	{
		entity w = Inv_Equipped(p, SLOT_WEAPON);
		if (w && w.it_word) { centerprint(p, "The word on it is finished\nThere is nothing to add"); return; }
		if (!w || w.it_sock >= 3) { centerprint(p, "Your weapon can't take another socket"); return; }
		w.it_sock += 1;
		Item_Describe(w);
	}
	else if (k == SHOP_PRISE)
	{
		if (!Shop_Prise(p))
			return;
	}
	else if (k == SHOP_PURSE)
		p.qdc_gold += 180 + floor(random() * 80) + floor(90 * Threat());
	else if (k == SHOP_FAVOUR)
	{
		Marks_Set(Quest_Favour(place_num));
		Team_Print(strcat("Somebody has had a word\n\nThe traders of ", Level_Name(place_num), "\nkeep something back for you now"));
		entity w2;
		for (w2 = find(world, classname, "vendor"); w2; w2 = find(w2, classname, "vendor"))
			Vendor_Under(w2);
		Save_Soon();
	}
	else if (k == SHOP_CUT)
	{
		if (!Graft_Part(p))
			return;
	}
	else if (k == SHOP_JAR)
	{
		float j = 1 + floor(random() * PT_COUNT);
		p.gr_k[Part_Place(j)] = 0;               // (he keeps what was there)
		Graft_Attach(p, j, Part_Grade() + 1, "Somebody");
	}
	else if (k == SHOP_MYSTERY)
	{
		float r = random();
		entity it = (r < 0.012 && Rare_May()) ? Leg_Random() : ((r < 0.25) ? Gem_Random(0.4) : Item_Create(Item_RandomBase(), (r < 0.3 + 0.3 * Riches()) ? RARITY_ACCURSED : RARITY_ENCHANTED));
		if (!Inv_Give(p, it, FALSE))
		{
			remove(it);
			centerprint(p, "Your pack is full");
			return;
		}
		centerprint(p, strcat("Inside was\n", it.netname));
	}
	else
	{
		if (!Inv_Give(p, e, FALSE))
		{
			e.classname = "shopitem";
			e.owner = v;
			centerprint(p, "Your pack is full");
			return;
		}
	}
	if (v.qdc_kind == VENDOR_PRIZE)
	{
		// One of the three, and that was that
		sound(p, CHAN_ITEM, "weapons/lock4.wav", 1, ATTN_NORM);
		Prize_Clear(v);
		Inv_Changed(p);
		return;
	}
	p.qdc_gold -= price;
	sound(p, CHAN_ITEM, "weapons/lock4.wav", 1, ATTN_NORM);
	Inv_Changed(p);
	// Everyone at this counter sees the shelf change.
	entity q;
	for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
		if (q.shop == v)
			Shop_Send(q, v);
}

void Shop_Sell(entity p, float n)
{
	entity it = edict_num(n);
	if (!p.shop || p.shop.qdc_kind == VENDOR_STASH || p.shop.qdc_kind == VENDOR_PRIZE || it.classname != "invitem" || it.owner != p)
		return;
	if (it.it_equip == SLOT_WEAPON)
	{
		centerprint(p, "You're holding that");
		return;
	}
	p.qdc_gold += floor(Item_Value(it) / 5);
	sound(p, CHAN_ITEM, "weapons/lock4.wav", 1, ATTN_NORM);
	remove(it);
	Inv_Changed(p);
}

float Vendor_Send(entity to, float sendflags)
{
	WriteByte(MSG_ENTITY, CSENT_VENDOR);
	WriteCoord(MSG_ENTITY, self.origin_x);
	WriteCoord(MSG_ENTITY, self.origin_y);
	WriteCoord(MSG_ENTITY, self.origin_z);
	WriteByte(MSG_ENTITY, self.qdc_kind);
	return TRUE;
}

.float vd_told;

// ---------------------------------------------------------------------------
// The man in the alley. Decent people walk past and see nobody. He only deals with those
// who have at least three parts of somebody else on them, and to them he shows himself.
// ---------------------------------------------------------------------------
.float th_seen;               // has been spoken to by him
float Thimble_Send(entity to, float sendflags)
{
	if (Graft_Count(to) < CORRUPT_PRICE)
		return FALSE;
	return Vendor_Send(to, sendflags);
}

void Vendor_Think();
void Thimble_Think()
{
	entity p;
	Vendor_Think();
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 1;
	self.SendFlags |= 1;          // somebody may have changed
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (!p.th_seen && Graft_Count(p) >= CORRUPT_PRICE && FlatDist(p.origin, self.origin) < 520 && clienttype(p) == CLIENTTYPE_REAL)
		{
			p.th_seen = TRUE;
			Evt_Begin(EVT_SAY);
			WriteCoord(MSG_MULTICAST, self.origin_x);
			WriteCoord(MSG_MULTICAST, self.origin_y);
			WriteCoord(MSG_MULTICAST, self.origin_z);
			WriteByte(MSG_MULTICAST, 60);
			WriteString(MSG_MULTICAST, "Somebody");
			WriteString(MSG_MULTICAST, "Psst. Not them. You. The one with too many of something. Over here, they can't see me.");
			WriteString(MSG_MULTICAST, "");
			Evt_End(p);
		}
}

float Home_Fits(vector o);     // ways.qc
void Thimble_Place()
{
	entity e, f, by;
	float i, n = 0, a, d, ok;
	vector o;
	for (e = find(world, classname, "townsfolk"); e; e = find(e, classname, "townsfolk"))
		n++;
	for (i = 0; i < 160 && n; i++)
	{
		// Not far from somebody, and not where anybody is
		ok = floor(random() * n);
		for (by = find(world, classname, "townsfolk"); by && ok > 0; by = find(by, classname, "townsfolk"))
			ok--;
		a = random() * 6.28;
		d = 170 + random() * 260;
		o = by.origin + [cos(a) * d, sin(a) * d, 0];
		traceline(by.origin + '0 0 20', o + '0 0 20', MOVE_NOMONSTERS, by);
		if (trace_fraction < 1 || !Home_Fits(o))
			continue;
		ok = TRUE;
		for (f = findradius(o, 200); f; f = f.chain)
			if (f.classname == "townsfolk" || f.classname == "vendor" || f.classname == "homename" || f.classname == "way")
				ok = (i > 120 && FlatDist(f.origin, o) > 110) ? ok : FALSE;
		if (!ok)
			continue;
		traceline(o + '0 0 40', o - '0 0 80', MOVE_NOMONSTERS, world);
		e = spawn();
		setorigin(e, trace_endpos + '0 0 24');
		e.classname = "vendor";
		e.qdc_kind = VENDOR_ALLEY;
		e.solid = SOLID_NOT;
		e.think = Thimble_Think;
		e.nextthink = time + 0.5;
		dprint(sprintf("somebody in the alley at %v\n", o));
		break;
	}
	remove(self);
}

// Not in every town, and not always in the same one
void Thimble_Soon()
{
	if ((place_num != PLACE_TOWN && place_num != PLACE_MARROW && place_num != PLACE_RIME && place_num != PLACE_ASH && place_num != PLACE_PANS && place_num != PLACE_CLINTS) || (random() < 0.4 && !cvar("qt_work")))
		return;
	entity e = spawn();
	e.think = Thimble_Place;
	e.nextthink = time + 2.2;
}

void Vendor_Think()
{
	self.nextthink = time + 0.15;
	entity p;
	if (!self.trap_state)
	{
		// The stalls stand empty until someone has beaten the campaign.
		if (!run_num && self.qdc_kind < 4)
			return;
		// What is on them goes by how far along the team is, so somebody has to be here first
		if (!team_level || (party_now < party_size && time < 10))
			return;
		self.trap_state = 1;
		setmodel(self, "progs/player.mdl");      // a size to cull with
		setsize(self, VEC_HULL_MIN, VEC_HULL_MAX);
		self.SendEntity = (self.qdc_kind == VENDOR_ALLEY) ? Thimble_Send : Vendor_Send;
		self.SendFlags = 1;
		self.pvsflags = PVSF_IGNOREPVS;
		Vendor_Stock();
	}
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		float d = FlatDist(p.origin, self.origin);
		if (p.shop == self && (d > 150 || p.health <= 0))
			Shop_Close(p);
		else if (!p.shop && d < 96 && p.health > 0 && p.qdc_class && Vendor_Shuts(self, p))
		{
			if (time > p.vd_told)
				centerprint(p, strcat(Vendor_Name(self.qdc_kind), "\n\nhas seen you coming and put the shutters up"));
			p.vd_told = time + 5;
		}
		else if (!p.shop && d < 96 && p.health > 0 && p.qdc_class && !(self.qdc_kind == VENDOR_ALLEY && Graft_Count(p) < CORRUPT_PRICE))
		{
			p.shop = self;
			Shop_Send(p, self);
		}
	}
}

// Map entity. Key: qdc_kind 1 smith, 2 jeweller, 3 alchemist.
void qdc_vendor()
{
	self.classname = "vendor";
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.think = Vendor_Think;
	self.nextthink = time + 1;
}
