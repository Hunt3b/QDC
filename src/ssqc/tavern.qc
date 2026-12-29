// tavern.qc
// The Goose & Gallows, down an alley in the south-east corner of Hallowmere. The room
// itself is tools/tavern.py. This is who is in it, and what they are up to:
//
//   Little Osric    minds the door. No blades inside: fists only, for everybody
//   Bet Sorrel      drinks. Each does something for you and something to you
//   Brother Pascoe  dice, for gold or for the armour off your back
//   Mrs. Quill      owns the place, and what is said in it: she sells it on
//   Fenn Halfchord  sings
//   Alatreon        is barred for life
//   and five more, who came for the fighting. It breaks out by itself, if somebody
//   throws a punch, or if somebody is caught cheating.
//
// What they can be asked is in src/csqc/lore.qc, like everybody else's. What they sell
// are extra lines in the same window (Tavern_Deals here, talk_deals in csqc/talk.qc).

#define FOLK_BOUNCER 50
#define FOLK_BARD 51
#define FOLK_BARMAID 52
#define FOLK_MADAM 53
#define FOLK_DICER 54
#define FOLK_REGULAR 55       // to 59
#define REGULARS 5

#define DEALS 6               // lines in the window, at most
.float tv_deal[DEALS];        // what each of them does
.float tv_page, tv_stake, tv_owed;
.float tv_in, tv_told, tv_punch, tv_secret;
.vector tv_home;
.float tv_yaw, tv_wind, tv_think, tv_turn;

float tv_brawl;               // since when they have been at it, 0 = they aren't
float tv_next, tv_look, tv_gag, tv_gag_step, tv_empty;
entity tv_osric, tv_bet, tv_pascoe, tv_quill, tv_fenn, tv_barred;

float Tavern_In(vector o)
{
	return place_num == PLACE_TOWN && o_x > TAVERN_X1 && o_x < TAVERN_X2 && o_y > TAVERN_Y1 && o_y < TAVERN_Y2 && o_z < 110;
}

float Tavern_Kind(float k) { return k >= FOLK_BOUNCER && k < FOLK_REGULAR + REGULARS; }

string Tavern_Name(float k)
{
	switch (k)
	{
	case FOLK_BOUNCER: return "Little Osric";
	case FOLK_BARD: return "Fenn Halfchord";
	case FOLK_BARMAID: return "Bet Sorrel";
	case FOLK_MADAM: return "Mrs. Quill";
	case FOLK_DICER: return "Brother Pascoe, Lapsed";
	case 55: return "Wat the Drover";
	case 56: return "Off-Duty Watchman";
	case 57: return "Hob, Who Fell Off a Roof";
	case 58: return "Somebody's Uncle";
	}
	return "Long Marget's Husband";
}

// ---------------------------------------------------------------------------
// What they say
// ---------------------------------------------------------------------------
string Tavern_Line(float k, float n)
{
	switch (k)
	{
	case FOLK_BOUNCER:
		switch (n % 7)
		{
		case 0: return "Hands. Turn them over. Right. In you go. Whatever's on your back stays on your back, or it stays with me.";
		case 1: return "Fists only. It's not a rule, it's a tradition. The rule's that I break your arm.";
		case 2: return "Quiet tonight. I don't like it. I'm paid by the head.";
		case 3: return "You haven't seen a man in a green hood? Likes himself? He's barred. For life. I've a picture of him in here somewhere.";
		case 4: return "They call me Little because of my brother.";
		case 5: return "If you're put out, you're put out this side. Mind the puddle. It isn't one.";
		}
		return "I heard nothing. I'm not in there. What goes on when I'm not in there is what I'm out here for.";
	case FOLK_BARD:
		switch (n % 6)
		{
		case 0: return "This one's a love song. She's a goose. It's complicated.";
		case 1: return "It's got four strings. It had six. I play round the holes.";
		case 2: return "I used to sing in the church, and then they listened to the words.";
		case 3: return "When it kicks off, I go faster. Nobody's ever hit a man in the middle of a chorus.";
		case 4: return "Any requests? No? Everybody has a request, and it's always the same one, and I'm not leaving.";
		}
		return "I had a drummer. He's under the floor. No, he's all right. It's quieter there.";
	case FOLK_BARMAID:
		switch (n % 7)
		{
		case 0: return "What'll it be? Don't say 'what's good'. Nothing's good.";
		case 1: return "I've been on since Tuesday. I don't know which Tuesday.";
		case 2: return "Mind the third stool. It's not broken. It's just had enough.";
		case 3: return "It leaks, over there. We moved the table. Then it leaked over there. It follows the table.";
		case 4: return "If there's going to be a fight, could you do it over there? I've just wiped this bit. I've just moved this bit about.";
		case 5: return "I had a night off once. I stood in my kitchen and asked the cat what it was having.";
		}
		return "You've kind eyes. Whose are they?";
	case FOLK_MADAM:
		switch (n % 6)
		{
		case 0: return "Sit down. No, there. I like to see hands. Now, what have you come in here not to ask me?";
		case 1: return "Everything that's said in this room is mine. I bought the room.";
		case 2: return "I don't gossip. Gossip's free.";
		case 3: return "I know who you owe, and what you did about the last one. I thought it was very neat.";
		case 4: return "A gentleman in a grey coat drank in that corner, one winter. He tipped. I've kept the coin. It's never got warm.";
		}
		return "Everybody's in the book. You've a page to yourself. It's not a bad page. There's a drawing.";
	case FOLK_DICER:
		switch (n % 6)
		{
		case 0: return "Peace be on you, friend. Fancy a throw?";
		case 1: return "I was fourteen years a Brother of the Lamp. Then I found out about sevens.";
		case 2: return "They're honest bones. I knew the man.";
		case 3: return "Heaven sees every throw, you know. It never says anything. I've come to respect that.";
		case 4: return "If it's not gold you've got, I'm not proud. That's a nice bit of armour. Is it warm?";
		}
		return "The house wins ties. It says so on the wall. It said so on the wall. We've had some trouble with the wall.";
	}
	switch (((k - FOLK_REGULAR) * 5 + n) % 19)
	{
	case 0: return "I only came in for the one. That was the harvest before last.";
	case 1: return "You looking at me? Nobody ever is.";
	case 2: return "I hit a watchman in here once. Lovely fella. We go fishing.";
	case 3: return "Don't touch the goose. There isn't a goose. That's how you know somebody touched it.";
	case 4: return "Osric's soft as butter. He cried when he broke my leg.";
	case 5: return "The world's ending, and she's still putting water in it.";
	case 6: return "They hanged a man from that beam. He'd only come in to measure it.";
	case 7: return "See the fella in the hood? No, me neither. Nobody has. Shh.";
	case 8: return "Never play Pascoe for your boots. Ask me why I'm standing on a mat.";
	case 9: return "There's no window on the sky side. That's why I come. You don't want to watch the stars, these days.";
	case 10: return "Say what you like about the end of days, it's good for trade.";
	case 11: return "I had the red one. I can hear my hair.";
	case 12: return "I'm not drunk. The floor is. I'm keeping it company.";
	case 13: return "That's my stool. I know I'm not on it. It knows whose it is.";
	case 14: return "You smell like downstairs. No offence. It's just, you do.";
	case 15: return "Best night we ever had in here, eleven went out through that wall. There wasn't a door in it before.";
	case 16: return "Somebody throws a punch, you throw one back. It's only manners.";
	case 17: return "Bet's never been seen to sit down. There's money on it.";
	}
	return "Cheers. Whoever you were.";
}

// Alatreon, in the one place in the world where he has no business to be
string Tavern_Archer(float n)
{
	switch (n % 11)
	{
	case 0: return "Shh! I'm not here. I've been not here since about four o'clock. It's going very well.";
	case 1: return "Barred? For life, yes. But whose? They never said whose.";
	case 2: return "Osric has a drawing of me. It's not a good likeness. I know, because I've been swapping it.";
	case 3: return "It was a small fire! It was a small fire, and the goose was already on the roof. I want that understood.";
	case 4: return "How did I get in? The chimney! It was lit. I keep telling people. They look at the door, everybody looks at the door.";
	case 5: return "If anybody asks, I'm a hatstand. Watch this. ...You see? You nearly put your hat on me.";
	case 6: return "Mrs. Quill knows I'm here. Mrs. Quill knows how many teeth I've got. She's put me in the book under furniture.";
	case 7: return "Don't play dice with a man of God. He has inside information.";
	case 8: return "I'm not allowed to hold a drink in here, or a lute, or a goose, or an opinion. I'm allowed a window. There aren't any on the inside. It's a sort of joke, I think.";
	case 9: return "When it starts, and it will, go for the big one's knees. Not Osric. Never Osric. He sends flowers after, and they're lovely, and you're in no state to enjoy them.";
	}
	return "Order me something, would you? Say it's for you. Say you've got a friend who's a hatstand.";
}

// ---------------------------------------------------------------------------
// Drinks. One at a time, for a few minutes, wherever you go with it.
// ---------------------------------------------------------------------------
#define DRINK_STOUT 1         // hits harder, and the aim wanders
#define DRINK_GIN 2           // hurts less, walks slower
#define DRINK_BIDDY 3         // quicker, and easier to hurt
#define DRINK_WATER 4         // faster on the feet, and hiccups
#define DRINK_BUCKET 5        // one of those, for twice as long. Which?
#define DRINK_TIME 240
#define DRINK_MANY 4

.float dr_kind, dr_until;
.float dr_n, dr_sober;        // how many lately, and until when that counts
.float dr_hic;
.float dr_known;              // what they had in the last place has been looked up

float Drink_On(entity p) { return (p.dr_kind && time < p.dr_until) ? p.dr_kind : 0; }
float Drink_Hits(entity p) { return (Drink_On(p) == DRINK_STOUT) ? 1.25 : 1; }
float Drink_Takes(entity p)
{
	float k = Drink_On(p);
	return (k == DRINK_GIN) ? 0.8 : ((k == DRINK_BIDDY) ? 1.15 : 1);
}
float Drink_Haste(entity p) { return (Drink_On(p) == DRINK_BIDDY) ? 1.2 : 1; }
float Drink_Move(entity p)
{
	float k = Drink_On(p);
	return (k == DRINK_GIN) ? 0.88 : ((k == DRINK_WATER) ? 1.15 : 1);
}

// It isn't you, it's the room
vector Drink_Aim(entity p, vector d)
{
	if (Drink_On(p) != DRINK_STOUT)
		return d;
	float a = sin(time * 1.7) * 0.13 + crandom() * 0.05, c = cos(a), s = sin(a);
	return [d_x * c - d_y * s, d_x * s + d_y * c, d_z];
}

string Drink_Name(float k)
{
	switch (k)
	{
	case DRINK_STOUT: return "Gravedigger's Stout";
	case DRINK_GIN: return "Widow's Comfort";
	case DRINK_BIDDY: return "Red Biddy";
	case DRINK_WATER: return "Goose Water";
	}
	return "Whatever's in the bucket";
}

string Drink_Does(float k)
{
	switch (k)
	{
	case DRINK_STOUT: return "You hit a quarter harder. Your aim wanders";
	case DRINK_GIN: return "Blows hurt a fifth less. So does hurrying: you walk slower";
	case DRINK_BIDDY: return "You attack a fifth faster. Everything that hits you hurts more";
	}
	return "You are quicker on your feet, and you have the hiccups";
}

float Drink_Price(float k) { return (k == DRINK_BUCKET) ? 30 : 45; }

void Drink_Down(entity p, float k, float secs)
{
	p.dr_kind = k;
	p.dr_until = time + secs;
	p.dr_hic = time + 4;
	Player_RecalcStats(p);
	sound(p, CHAN_ITEM, "misc/h2ohit1.wav", 0.8, ATTN_NORM);
	centerprint(p, strcat(Drink_Name(k), "\n\n", Drink_Does(k)));
}

void Drink_Frame(entity p)
{
	if (!p.dr_known && p.save_id != "")
	{
		// "hero kind seconds" for each of them, from Drinks_Keep
		p.dr_known = TRUE;
		float i, n = tokenize(cvar_string("qdc_drinks"));
		for (i = 0; i + 2 < n; i += 3)
			if (argv(i) == p.save_id)
			{
				p.dr_kind = stof(argv(i + 1));
				p.dr_until = time + stof(argv(i + 2));
			}
	}
	p.qdc_drinkstat = Drink_On(p);
	p.qdc_drunkstat = p.dr_until;
	if (!p.dr_kind)
		return;
	if (time > p.dr_until)
	{
		p.dr_kind = 0;
		return;
	}
	if (p.dr_kind == DRINK_WATER && time > p.dr_hic)
	{
		p.dr_hic = time + 6 + random() * 9;
		if ((p.flags & FL_ONGROUND) && p.health > 0)
		{
			p.velocity_z = 150;
			p.flags -= FL_ONGROUND;
			sound(p, CHAN_VOICE, "player/plyrjmp8.wav", 0.8, ATTN_NORM);
			particle(p.origin + '0 0 26', '0 0 2', 15, 6);
		}
	}
}

// They go on to the next place with whatever is in them
void Drinks_Keep()
{
	entity p;
	string s = "";
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (Drink_On(p) && p.save_id != "")
			s = strcat(s, p.save_id, sprintf(" %g %g ", p.dr_kind, floor(p.dr_until - time)));
	cvar_set("qdc_drinks", s);
}

// ---------------------------------------------------------------------------
// Their window
// ---------------------------------------------------------------------------
#define DEAL_STAKE 1          // and the next two: 20, 100, 500
#define DEAL_ARMOUR 4
#define DEAL_STRIP 5          // yes, the armour
#define DEAL_CHEAT 6
#define DEAL_BACK 7
#define DEAL_DRINK 10         // and which
#define DEAL_ROUND 16
#define DEAL_SECRET 20
#define DEAL_NEMESIS 21
#define DEAL_WORK 22
#define DEAL_VERSE 30
#define DEAL_FIGHT 31

#define PRICE_SECRET 75
#define PRICE_NEMESIS 50
#define PRICE_WORK 25
#define PRICE_VERSE 15
#define PRICE_ROUND 150

float Dice_Stake(float d) { return (d == DEAL_STAKE) ? 20 : ((d == DEAL_STAKE + 1) ? 100 : 500); }

float tv_deals;
string tv_lines;
void Deal_Add(entity p, float d, string s)
{
	if (tv_deals >= DEALS)
		return;
	p.tv_deal[tv_deals] = d;
	tv_lines = strcat(tv_lines, tv_deals ? "|" : "", s);
	tv_deals += 1;
}

string Tavern_Deals(entity p, entity f)
{
	float i;
	entity a;
	tv_deals = 0;
	tv_lines = "";
	for (i = 0; i < DEALS; i++)
		p.tv_deal[i] = 0;
	if (!p.qdc_class)
		return "";
	switch (f.qdc_kind)
	{
	case FOLK_DICER:
		if (p.tv_page == DEAL_ARMOUR && (a = Inv_Equipped(p, SLOT_CHEST)))
		{
			Deal_Add(p, DEAL_STRIP, strcat("Yes. ", a.netname, ". On the table."));
			Deal_Add(p, DEAL_BACK, "No. It's cold out.");
			break;
		}
		if (p.tv_owed)
			Deal_Add(p, DEAL_CHEAT, "You palmed that one. I saw you.");
		Deal_Add(p, DEAL_STAKE, "Throw for 20 gold.");
		Deal_Add(p, DEAL_STAKE + 1, "Throw for 100 gold.");
		Deal_Add(p, DEAL_STAKE + 2, "Throw for 500 gold.");
		Deal_Add(p, DEAL_ARMOUR, "Throw for the armour off my back.");
		break;
	case FOLK_BARMAID:
		Deal_Add(p, DEAL_DRINK + DRINK_STOUT, "Gravedigger's Stout, 45 gold. (Hit harder, aim worse)");
		Deal_Add(p, DEAL_DRINK + DRINK_GIN, "Widow's Comfort, 45 gold. (Hurt less, walk slower)");
		Deal_Add(p, DEAL_DRINK + DRINK_BIDDY, "Red Biddy, 45 gold. (Attack faster, hurt more)");
		Deal_Add(p, DEAL_DRINK + DRINK_WATER, "Goose Water, 45 gold. (Run faster, hiccups)");
		Deal_Add(p, DEAL_DRINK + DRINK_BUCKET, "Whatever's in the bucket, 30 gold.");
		Deal_Add(p, DEAL_ROUND, "One for everybody, 150 gold.");
		break;
	case FOLK_MADAM:
		Deal_Add(p, DEAL_SECRET, "Tell me something I shouldn't know. 75 gold.");
		Deal_Add(p, DEAL_NEMESIS, "Is anything after me? 50 gold.");
		Deal_Add(p, DEAL_WORK, "What's going on out there today? 25 gold.");
		break;
	case FOLK_BARD:
		Deal_Add(p, DEAL_VERSE, "Sing one about me. 15 gold.");
		break;
	case FOLK_BOUNCER:
		if (!tv_brawl)
			Deal_Add(p, DEAL_FIGHT, "It's too quiet in there.");
		break;
	}
	return tv_lines;
}

void Tavern_Tell(entity p, entity f, string words)
{
	string rows = Tavern_Deals(p, f);
	if (clienttype(p) != CLIENTTYPE_REAL)
		return;
	Evt_Begin(EVT_TALK);
	WriteByte(MSG_MULTICAST, Folk_Who(f.qdc_kind));
	WriteByte(MSG_MULTICAST, 1);
	WriteString(MSG_MULTICAST, words);
	WriteString(MSG_MULTICAST, "");
	WriteString(MSG_MULTICAST, rows);
	Evt_End(p);
}

float Tavern_Pay(entity p, entity f, float n)
{
	if (p.qdc_gold >= n)
	{
		p.qdc_gold -= n;
		Save_Soon();
		return TRUE;
	}
	string s = "That's a lovely idea. Where's the money?";
	if (f.qdc_kind == FOLK_BARMAID) s = "That's not enough, love. I'd let you off, but then I'd have to let everybody off, and then we'd be a church.";
	if (f.qdc_kind == FOLK_MADAM) s = "You can't afford it. I knew that before you came in. I only wanted to see if you did.";
	if (f.qdc_kind == FOLK_BARD) s = "On that? I could do you a vowel.";
	Tavern_Tell(p, f, s);
	return FALSE;
}

// ---------------------------------------------------------------------------
// Dice
// ---------------------------------------------------------------------------
void Brawl_Soon(entity from, string shout, float delay);

float Die() { return 1 + floor(random() * 5.999); }

// Something for the class they play, or for anybody
void Tavern_Prize(entity p, float slot, float rarity)
{
	entity it = world;
	float c, tries;
	for (tries = 0; tries < 300; tries++)
	{
		it = Item_Create(Item_RandomBase(), rarity);
		c = Item_ForClass(it.it_base);
		if ((slot ? (it.it_kind == slot) : (it.it_kind != SLOT_FOUND && it.it_kind != SLOT_GEM)) && (!c || c == p.qdc_class))
			break;
		remove(it);
		it = world;
	}
	if (!it)
	{
		p.qdc_gold += 200;
		return;
	}
	if (Inv_Give(p, it, FALSE))
		Inv_Changed(p);
	else
	{
		loot_by = p;
		Loot_Drop(it, p.origin);
		loot_by = world;
	}
	centerprint(p, strcat("You win\n\n", it.netname));
}

void Dice_Throw(entity p, entity f, float d)
{
	float a = Die(), b = Die(), x = Die(), y = Die(), stake = Dice_Stake(d);
	string s;
	if (!Tavern_Pay(p, f, stake))
		return;
	p.tv_owed = 0;
	sound(f, CHAN_ITEM, "weapons/tink1.wav", 0.8, ATTN_NORM);
	s = sprintf("You throw %g and %g. He throws %g and %g. ", a, b, x, y);
	if (a + b > x + y)
	{
		p.qdc_gold += stake * 2;
		if (a + b == 12)
		{
			p.qdc_gold += stake;
			s = strcat(s, "\"Two sixes! Twice the money, on two sixes, and may it choke you, friend. Peacefully.\"");
			if (stake >= 100)
			{
				s = strcat(s, " He puts something from under the table on top of it.");
				Tavern_Prize(p, 0, (stake >= 500) ? RARITY_ACCURSED : RARITY_ENCHANTED);
			}
		}
		else
			s = strcat(s, sprintf("\"Yours.\" He pushes %g gold across with one finger, as if it had been ill.", stake));
		sound(p, CHAN_ITEM, "qdc/coins.ogg", 1, ATTN_NORM);
	}
	else
	{
		if (a + b == x + y)
			s = strcat(s, "\"A tie. The house has ties. The house has had a hard year.\"");
		else
			s = strcat(s, "\"Mine, I think. Never mind. It was only going to make you unhappy.\"");
		if (stake >= 100 && random() < 0.16)
		{
			p.tv_owed = stake;
			s = strcat(s, " There is a third die in his sleeve.");
		}
	}
	Save_Soon();
	Tavern_Tell(p, f, s);
}

void Dice_Armour(entity p, entity f)
{
	entity a = Inv_Equipped(p, SLOT_CHEST);
	float r = a.it_rarity;
	p.tv_page = 0;
	if (!a)
	{
		Tavern_Tell(p, f, "Friend, you're in your shirt already. Somebody's been before me.");
		return;
	}
	if (r == RARITY_LEGENDARY || r == RARITY_SET || r == RARITY_EPIC)
	{
		Tavern_Tell(p, f, "No. No, even I've got a bottom. Somebody would come looking for that, and I don't think they'd knock.");
		return;
	}
	if (r == RARITY_COMMON)
	{
		Tavern_Tell(p, f, "That? The dog sleeps on better than that. The dog left better than that behind.");
		return;
	}
	p.tv_page = DEAL_ARMOUR;
	Tavern_Tell(p, f, strcat("The ", a.netname, ", and whatever's set in it, against one of mine that's as good or better. If I win, it's mine for good, and you go home in your shirt. Is that a yes?"));
}

void Dice_Strip(entity p, entity f)
{
	entity it = Inv_Equipped(p, SLOT_CHEST);
	float a = Die(), b = Die(), x = Die(), y = Die();
	if (p.tv_page != DEAL_ARMOUR || !it || (it.it_rarity != RARITY_ENCHANTED && it.it_rarity != RARITY_ACCURSED))
	{
		p.tv_page = 0;
		Tavern_Tell(p, f, "What's this, then? That isn't what we said.");
		return;
	}
	p.tv_page = 0;
	string s = sprintf("You throw %g and %g. He throws %g and %g. ", a, b, x, y);
	sound(f, CHAN_ITEM, "weapons/tink1.wav", 0.8, ATTN_NORM);
	if (a + b > x + y)
	{
		Tavern_Prize(p, SLOT_CHEST, (it.it_rarity == RARITY_ACCURSED || random() < 0.35) ? RARITY_ACCURSED : RARITY_ENCHANTED);
		s = strcat(s, "He looks at it for a while. Then he undoes his own. \"It was the Prior's,\" he says. \"He won't want it. He's stopped wanting things.\"");
	}
	else
	{
		remove(it);
		Inv_Changed(p);
		sound(p, CHAN_ITEM, "weapons/lock4.wav", 1, ATTN_NORM);
		s = strcat(s, "\"Arms up,\" he says, quite kindly. It is a good deal draughtier in here than it was.");
		centerprint(p, "You have lost your armour\n\nEverybody has very politely not noticed");
	}
	Save_Soon();
	Tavern_Tell(p, f, s);
}

// ---------------------------------------------------------------------------
// What Mrs. Quill knows. All of it is true.
// ---------------------------------------------------------------------------
string Compass(vector o)
{
	vector d = o - (town_min + town_max) * 0.5;
	string s = "";
	if (fabs(d_y) > fabs(d_x) * 0.4) s = (d_y > 0) ? "north" : "south";
	if (fabs(d_x) > fabs(d_y) * 0.4) s = strcat(s, (d_x > 0) ? "east" : "west");
	return s;
}

#define SECRETS 15
string Quill_Secret(float n)
{
	switch (n % SECRETS)
	{
	case 0: return "Walls with a crack in them. Blades won't do it. They've all tried blades. Something that goes bang will.";
	case 1: return "There's a gentleman deals in our alleys who isn't there. He isn't there until you've three pieces of somebody else on you. Then he's delighted to see you.";
	case 2: return "Out in the country there's a stone, some days, with two bowls by it. One likes gold and the other doesn't. You may feed one. Nobody's ever been let feed both.";
	case 3: return "If you find a nice chest with skulls on one side of it and candles on the other, it isn't lost. It's being minded.";
	case 4: return "Whatever's hunting you learns from how you hurt it. Burn it, and next time fire only half works. If I'd something like that after me, I'd vary my conversation.";
	case 5: return "When one of the great ones comes down, watch the floor. The red ring only hurts. The yellow one puts you on your back, and then everything else hurts. Jump.";
	case 6: return "When the wind drops all at once on the Hoarfell, get to a fire. Don't finish what you were doing.";
	case 7: return "Those three letters. There are three beasts, and each has swallowed one. They're all very large, and none of them is near here. I'm not going to say them out loud together, and nor should you.";
	case 8: return "The holes that open in the ground come and go. There's one under the Hoarfell that doesn't. It has a door on it, and somebody very short who minds.";
	case 9: return "Do a town enough good turns and its traders put things by for you. Take the word instead of the thing, just once. It pays longer.";
	case 10: return "The longer your luck's been out with the really good pieces, the nearer it is to turning. That's true. It's the only fair thing I've ever heard of.";
	case 11: return "The dragon. It breathes in first, and the grass leans. Go sideways. When it's down and folding its wings, that's yours, that moment. It's not a long one.";
	case 12: return "A part that's sewn into you costs you blood. The same part sewn into your sword costs half that, and does something else. People never ask. They just want the arm.";
	case 13: return "One voice off the fells whistles, and a beast lies down. I've had that from two people who've never met. I didn't enjoy it either time.";
	}
	return "Cold makes them slow, a heavy blow on a cold one stops it dead, and then it breaks. And sick things hit softer. You'd be surprised who knows that. It isn't anybody who comes in here.";
}

string Quill_Nemesis()
{
	if (!nem_on)
		return "After you? No. Nothing out there has your name, just now. I'd have that framed. Die in front of something, and it'll want it.";
	string s = strcat("It calls itself ", nem_name, ". ");
	if (nem_n)
		s = strcat(s, "It's going about in ", Nem_Owned(0), ". ");
	switch (nem_scar)
	{
	case SCAR_FIRE: s = strcat(s, "Somebody burned it. It's got used to fire. I should use something else."); break;
	case SCAR_COLD: s = strcat(s, "It's been frozen before, and it's stopped minding. Try something warmer."); break;
	case SCAR_POIS: s = strcat(s, "It's been poisoned, and lived, and now it hardly notices."); break;
	case SCAR_SHOT: s = strcat(s, "It was shot at from a long way off, and it took that personally. It'll be next to you before you've seen it."); break;
	case SCAR_BLADE: s = strcat(s, "It's all scar where the blades went in. It hits back now, when it's cut."); break;
	default: s = strcat(s, "Nobody's ever laid a hand on it. It thinks that's how things are."); break;
	}
	return strcat(s, (nem_kills > 1) ? strcat(" ", ftos(nem_kills), " dead, that I've been told of. It keeps count too.") : " It's not in a hurry. They're never in a hurry.");
}

string Quill_Today()
{
	entity e, best = world;
	float n = 0;
	for (e = find(world, classname, "bowl"); e; e = find(e, classname, "bowl"))
		if (random() * ++n < 1) best = e;
	for (e = find(world, classname, "captive"); e; e = find(e, classname, "captive"))
		if (random() * ++n < 1) best = e;
	for (e = find(world, classname, "vendor"); e; e = find(e, classname, "vendor"))
		if (e.qu_tag >= EVENT_TAG && !In_Town(e.origin) && random() * ++n < 1) best = e;
	for (e = find(world, classname, "mouth"); e; e = find(e, classname, "mouth"))
		if (random() * ++n < 1) best = e;
	for (e = find(world, classname, "townsfolk"); e; e = find(e, classname, "townsfolk"))
		if (e.qo_kind && random() * ++n < 1) best = e;
	if (!best)
		return "Today? Nothing. Nobody wants anything, nobody's lost anything, and nobody's tied to anything. Have your money back, I can't sell that. It isn't natural.";
	string w = Compass(best.origin);
	switch (best.classname)
	{
	case "bowl": return strcat("There's a stone with two bowls come up, ", w, " of the walls. It wasn't there yesterday. Take gold, or take a bandage.");
	case "captive": return strcat("Somebody's tied up out there, ", w, " of town. Still alive, at dinnertime. The ones who tied them up are having an argument about it.");
	case "vendor": return strcat("Tam Wick's stopped on the road, ", w, " of here, and it isn't the wheel. Get whatever it is off him, and he'll sell to you at a loss. He's sentimental.");
	case "mouth": return strcat("A hole's opened ", w, " of the walls. It goes down further than it's any right to. They close again, so I shouldn't dawdle.");
	}
	return strcat(Folk_Name(best.qdc_kind), " wants something done, and is too proud to say so. ", In_Town(best.origin) ? "Go and ask." : "Go and ask, if you're out that way.");
}

// ---------------------------------------------------------------------------
// The song
// ---------------------------------------------------------------------------
string Fenn_Verse(entity p)
{
	string who = p.netname, a = "", b = "";
	if (p.hero_name != "")
		who = p.hero_name;
	float k = 0;
	if (deeds & DEED_WYRM) k = 1;
	else if (deeds & DEED_FATHER) k = 2;
	else if (deeds & DEED_BELL) k = 3;
	else if (p.qdc_runs) k = 4;
	switch (k)
	{
	case 1: a = "went up to a dragon and asked it to land,"; break;
	case 2: a = "climbed up a mountain with frost in the hand,"; break;
	case 3: a = "silenced a bell that no sheep could withstand,"; break;
	case 4: a = "went down to the bottom, and came up again tanned,"; break;
	default: a = "came to the town with a plan, more or less planned,"; break;
	}
	if (Graft_Count(p) >= 3) b = "and there's more of them now than their mother had planned!";
	else if (p.qdc_gold < 50) b = "and hasn't a penny, you'll all understand!";
	else if (nem_on) b = strcat("and is hunted by ", nem_name, " all over the land!");
	else b = "and bought me a drink, which was terribly grand!";
	return strcat("\"Oh, ", who, " ", a, " ", b, "\" He holds the last note until somebody throws a boot.");
}

// ---------------------------------------------------------------------------
// Somebody picked a line
// ---------------------------------------------------------------------------
void Tavern_Deal(entity p, entity f, float i)
{
	float d = (i >= 0 && i < DEALS) ? p.tv_deal[i] : 0, k;
	entity q;
	if (!d || !p.qdc_class)
		return;
	if (tv_brawl && f.qdc_kind != FOLK_BOUNCER)
	{
		Tavern_Tell(p, f, "Not NOW! Duck!");
		return;
	}
	if (d >= DEAL_STAKE && d < DEAL_STAKE + 3)
		Dice_Throw(p, f, d);
	else if (d == DEAL_ARMOUR)
		Dice_Armour(p, f);
	else if (d == DEAL_STRIP)
		Dice_Strip(p, f);
	else if (d == DEAL_BACK)
	{
		p.tv_page = 0;
		Tavern_Tell(p, f, "Very wise. I've never got anywhere by being wise, but I've read about it.");
	}
	else if (d == DEAL_CHEAT)
	{
		k = p.tv_owed;
		p.tv_owed = 0;
		p.qdc_gold += k;
		Save_Soon();
		sound(p, CHAN_ITEM, "qdc/coins.ogg", 1, ATTN_NORM);
		Tavern_Tell(p, f, "Keep your voice down! Here. Take it. Take it! You didn't have to say it so LOUD.");
		Brawl_Soon(world, "He said WHAT about Pascoe?", 1.6);
	}
	else if (d == DEAL_ROUND)
	{
		if (!Tavern_Pay(p, f, PRICE_ROUND))
			return;
		k = 1 + floor(random() * 3.999);
		for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
			if (q.health > 0 && q.qdc_class && Tavern_In(q.origin))
			{
				q.health = max(q.health, q.max_health);
				Drink_Down(q, k, DRINK_TIME);
			}
		tv_next = max(tv_next, time + 60);
		if ((q = findfloat(world, qdc_kind, FOLK_REGULAR + floor(random() * REGULARS))))
			Say_At(q, Tavern_Name(q.qdc_kind), strcat("To ", p.netname, "! Whoever that is!"), 3);
		Tavern_Tell(p, f, "For everybody? Oh, love. That's six mugs. I've only five. I'll be quick.");
	}
	else if (d > DEAL_DRINK && d <= DEAL_DRINK + DRINK_BUCKET)
	{
		if (time > p.dr_sober)
			p.dr_n = 0;
		if (p.dr_n >= DRINK_MANY)
		{
			Tavern_Tell(p, f, "No. You've had enough. I can tell, because there's two of me, and you're talking to the other one.");
			return;
		}
		k = d - DEAL_DRINK;
		if (!Tavern_Pay(p, f, Drink_Price(k)))
			return;
		p.dr_n += 1;
		p.dr_sober = time + 150;
		if (k == DRINK_BUCKET)
		{
			Drink_Down(p, 1 + floor(random() * 3.999), DRINK_TIME * 2);
			Tavern_Tell(p, f, "It's all sorts. It's what was left. If it moves, let it settle.");
		}
		else
		{
			Drink_Down(p, k, DRINK_TIME);
			Tavern_Tell(p, f, Quest_One("There you are. Don't thank me till you've stood up.|One of those. Mind, it's got a floor in it.|Get that down you. Keep it down, if you can.|Here, love. The mug's clean. The mug's fairly clean.", floor(random() * 4)));
		}
	}
	else if (d == DEAL_SECRET)
	{
		if (!Tavern_Pay(p, f, PRICE_SECRET))
			return;
		if (!p.tv_secret)
			p.tv_secret = 1 + floor(random() * SECRETS);
		Tavern_Tell(p, f, Quill_Secret(p.tv_secret));
		p.tv_secret += 1;
	}
	else if (d == DEAL_NEMESIS)
	{
		if (Tavern_Pay(p, f, nem_on ? PRICE_NEMESIS : 0))
			Tavern_Tell(p, f, strcat(Quill_Nemesis(), nem_on ? "" : " I won't charge you for that."));
	}
	else if (d == DEAL_WORK)
	{
		if (!Tavern_Pay(p, f, PRICE_WORK))
			return;
		string s = Quill_Today();
		if (substring(s, 0, 6) == "Today?")
			p.qdc_gold += PRICE_WORK;
		Tavern_Tell(p, f, s);
	}
	else if (d == DEAL_VERSE)
	{
		if (Tavern_Pay(p, f, PRICE_VERSE))
			Tavern_Tell(p, f, Fenn_Verse(p));
	}
	else if (d == DEAL_FIGHT)
	{
		Tavern_Tell(p, f, "Is it. Is it now. Well, I'd best go and look the other way, then.");
		Brawl_Soon(world, "Osric says one of you called me a WHAT?", 2);
	}
}

// ---------------------------------------------------------------------------
// The fight. Nobody dies of it. Eight or nine good ones put a regular on the floor, and
// a hero who has had enough wakes up in the alley with lighter pockets.
// ---------------------------------------------------------------------------
#define BRAWL_HITS 8
#define BRAWL_LONG 100
#define PUNCH_REACH 78

void Brawler_Think();
void Folk_Think();

string Brawl_Shout(float n)
{
	return Quest_One("Mind the stool! MIND THE STOOL!|That's for Tuesday!|I don't even know what this is about!|Come here! No, not THAT close!|Not the face! I've only the one!|You hit like my mother! She was a smith!|Who bit me? WHO BIT ME?|I've been waiting all WEEK!", n);
}

void Brawl_Begin()
{
	entity e, after;
	if (tv_brawl)
		return;
	tv_brawl = time;
	tv_empty = time + 14;            // (time to get in from the alley)
	sound(tv_bet, CHAN_AUTO, "qdc/bell.ogg", 0.6, 0.4);
	for (e = find(world, classname, "townsfolk"); e; e = after)
	{
		after = find(e, classname, "townsfolk");       // (before the name changes)
		if (e.qdc_kind >= FOLK_REGULAR && Tavern_Kind(e.qdc_kind))
		{
			e.classname = "brawler";
			e.netname = Tavern_Name(e.qdc_kind);
			e.health = e.max_health = BRAWL_HITS + party_size;
			e.clickable = TRUE;
			e.tv_wind = 0;
			e.tv_think = time + random() * 0.6;
			e.attack_finished = time + 0.6 + random();
			e.enemy = world;
			e.think = Brawler_Think;
			e.nextthink = time + 0.1;
		}
	}
	for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
		if (Tavern_In(e.origin))
			centerprint(e, "Bar fight\n\nFists only. Last one standing");
}

void Brawl_SoonThink()
{
	Brawl_Begin();
	remove(self);
}

void Brawl_Soon(entity from, string shout, float delay)
{
	if (tv_brawl || find(world, classname, "brawlsoon"))
		return;
	if (!from)
		from = findfloat(world, qdc_kind, FOLK_REGULAR + floor(random() * REGULARS));
	if (from)
	{
		from.fk_until = time + delay;
		Say_At(from, Tavern_Name(from.qdc_kind), shout, delay + 0.8);
	}
	entity e = spawn();
	e.classname = "brawlsoon";
	e.think = Brawl_SoonThink;
	e.nextthink = time + delay;
}

// Back to where they were standing, as if nothing had happened
void Regular_Home()
{
	setorigin(self, self.tv_home);
	self.classname = "townsfolk";
	self.netname = "";
	self.clickable = FALSE;
	self.takedamage = DAMAGE_NO;
	self.angles = [0, self.tv_yaw, 0];
	self.velocity = '0 0 0';
	self.colormod = self.qdc_tint;
	self.movetype = MOVETYPE_STEP;
	self.enemy = world;
	self.fk_until = 0;
	self.think = Folk_Think;
	self.nextthink = time + 0.1;
}

void Regular_Down()
{
	self.nextthink = time + 0.1;
	self.frame = 0;
	if (tv_brawl)
		self.pain_finished = time + 4 + random() * 5;      // and a little longer, to be sure
	else if (time > self.pain_finished)
		Regular_Home();
}

void Regular_Walk()
{
	self.nextthink = time + 0.1;
	self.m_f += 1;
	self.frame = 8 + self.m_f % 8;
	self.ideal_yaw = vectoyaw(self.tv_home - self.origin);
	self.yaw_speed = 30;
	changeyaw();
	if (FlatDist(self.origin, self.tv_home) < 16 || !walkmove(self.angles_y, 7) || time > self.pain_finished)
		Regular_Home();
}

void Brawl_End(float won)
{
	entity e, p;
	tv_brawl = 0;
	tv_next = time + 150 + random() * 150;
	for (e = find(world, classname, "brawler"); e; e = find(e, classname, "brawler"))
	{
		e.clickable = FALSE;
		if (e.health > 0)
		{
			e.think = Regular_Walk;
			e.pain_finished = time + 6;
			e.nextthink = time + 0.5 + random();
		}
	}
	if (!won)
		return;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (!Tavern_In(p.origin) || p.health <= 0)
			continue;
		float g = 30 + 8 * p.xp_level + floor(random() * 30);
		p.qdc_gold += g;
		p.tv_owed = 0;
		sound(p, CHAN_ITEM, "qdc/coins.ogg", 1, ATTN_NORM);
		centerprint(p, strcat("Last one standing\n\n", ftos(g), " gold has fallen out of everybody"));
		if (random() < 0.2)
		{
			loot_by = p;
			Loot_Item(p.origin + '0 30 10', RARITY_ENCHANTED);
			loot_by = world;
		}
	}
	Save_Soon();
	Say_At(tv_bet, Tavern_Name(FOLK_BARMAID), Quest_One("Everybody done? Lovely. Who's having what?|That's the good stool. That WAS the good stool.|I'll get the mop. I'll get the other mop.|Nobody hurt? Everybody hurt. Good.", floor(random() * 4)), 3.4);
}

void Brawl_Sound(entity e, float heavy)
{
	sound(e, CHAN_BODY, heavy ? "shambler/smack.wav" : "demon/dland2.wav", heavy ? 1 : 0.8, ATTN_NORM);
}

// One of the regulars takes one
void Brawl_Hit(entity e, entity by, float heavy)
{
	vector d = FlatDir(by.origin, e.origin);
	float r = random();
	e.health -= heavy ? 2 : 1;
	e.colormod = e.qdc_tint * 3;
	e.flash_until = time + 0.09;
	e.stun_until = time + (heavy ? 0.9 : 0.35);
	e.tv_wind = 0;
	if (by.classname == "player")
		e.enemy = by;
	Brawl_Sound(e, heavy);
	Blood_Kind(BLOOD_RED, e.origin + '0 0 22', d, heavy ? 9 : 4);
	entity oself = self;
	self = e;
	float i;
	for (i = 0; i < (heavy ? 5 : 2); i++)
		walkmove(vectoyaw(d), 7);
	if (e.health > 0)
	{
		if (r < 0.4)
			sound(e, CHAN_VOICE, (r < 0.2) ? "player/pain2.wav" : "player/pain3.wav", 0.7, ATTN_NORM);
		if (r > 0.86)
			Say_At(e, e.netname, Brawl_Shout(floor(random() * 8)), 2);
	}
	else
	{
		// Flat on their back, and staying there
		e.clickable = FALSE;
		e.takedamage = DAMAGE_NO;
		e.flash_until = 0;
		e.colormod = e.qdc_tint * 0.8;
		e.frame = 0;
		e.angles = [-88, vectoyaw(d) + 180, 0];
		setorigin(e, e.origin - '0 0 17');
		e.movetype = MOVETYPE_NONE;
		e.think = Regular_Down;
		e.nextthink = time + 0.1;
		sound(e, CHAN_VOICE, "player/land2.wav", 1, ATTN_NORM);
		particle(e.origin, '0 0 1', 4, 20);
	}
	self = oself;
}

void Brawl_Out(entity p)
{
	float g = min(120, floor(p.qdc_gold * 0.06));
	p.qdc_gold -= g;
	p.health = max(1, ceil(p.max_health * 0.35));
	setorigin(p, TAVERN_ALLEY);
	p.safe_org = p.origin;
	p.velocity = '0 0 0';
	p.swing_hit_time = 0;
	p.qdc_talk = p.qdc_asking = 0;
	p.last_hurt = time;
	sound(p, CHAN_VOICE, "player/land2.wav", 1, ATTN_NORM);
	centerprint(p, strcat("You wake up in the alley", g ? strcat("\n\nSomebody has been through your pockets: ", ftos(g), " gold") : "\n\nSomebody has been through your pockets, and left a button"));
	if (tv_osric)
		Say_At(tv_osric, Tavern_Name(FOLK_BOUNCER), Quest_One("There you are. You were ever so good. You were asleep.|Mind the step. You missed it, on the way out.|Take your time. He's still in there. So's your tooth.", floor(random() * 3)), 3.6);
	Save_Soon();
}

void Brawl_Hurt(entity p, entity by)
{
	vector d = FlatDir(by.origin, p.origin);
	Brawl_Sound(p, FALSE);
	if ((p.flags & FL_GODMODE) || time < p.protect_until)
		return;
	float dmg = p.max_health * (0.06 + random() * 0.03);
	if (p.health - dmg < 2)
	{
		Brawl_Out(p);
		return;
	}
	p.health = ceil(p.health - dmg);
	p.last_hurt = time;
	p.velocity = p.velocity + d * 130 + '0 0 50';
	p.flags -= p.flags & FL_ONGROUND;
	p.qdc_hitcount += 1;
	p.qdc_hitpow = 0.35;
	Blood_Kind(BLOOD_RED, p.origin + '0 0 20', d, 4);
	if (time > p.pain_finished)
	{
		p.pain_finished = time + 0.5;
		sound(p, CHAN_VOICE, (random() < 0.5) ? "player/pain1.wav" : "player/pain4.wav", 1, ATTN_NORM);
	}
}

// Somebody to hit: more often a hero than not
entity Brawler_Picks()
{
	entity e, best = world;
	float d, near = 9999, hero = (random() < 0.62);
	for (e = findradius(self.origin, 700); e; e = e.chain)
	{
		if (e == self || e.health <= 0 || !Tavern_In(e.origin) || !((e.classname == "player" && e.qdc_class) || (e.classname == "brawler" && e.clickable)))
			continue;
		d = FlatDist(e.origin, self.origin) + (((e.classname == "player") == hero) ? 0 : 500);
		if (d < near)
		{
			best = e;
			near = d;
		}
	}
	return best;
}

void Brawler_Think()
{
	entity e;
	self.nextthink = time + 0.1;
	self.m_f += 1;
	Flash_Update(self);
	if (!self.flash_until)
		self.colormod = self.qdc_tint;
	if (time < self.stun_until)
	{
		self.frame = 16 + self.m_f % 8;
		return;
	}
	e = self.enemy;
	if (time > self.tv_think || !e || e.health <= 0 || (e.classname == "brawler" && !e.clickable) || !Tavern_In(e.origin))
	{
		self.tv_think = time + 2.5 + random() * 2;
		e = self.enemy = Brawler_Picks();
	}
	if (!e)
	{
		self.frame = floor(self.m_f / 2) % 8;
		return;
	}
	float far = FlatDist(e.origin, self.origin);
	self.yaw_speed = 40;
	if (time > self.tv_turn)
		self.ideal_yaw = vectoyaw(e.origin - self.origin);
	changeyaw();
	if (self.tv_wind)
	{
		// Drawn back: time to step away
		self.frame = 16 + min(7, floor((time - self.tv_wind) * 14));
		if (time < self.tv_wind + 0.5)
			return;
		self.tv_wind = 0;
		self.attack_finished = time + 0.7 + random() * 0.8;
		walkmove(self.angles_y, 10);
		sound(self, CHAN_WEAPON, "weapons/ax1.wav", 0.5, ATTN_NORM);
		makevectors([0, self.angles_y, 0]);
		if (FlatDist(e.origin, self.origin) > 58 || FlatDir(self.origin, e.origin) * v_forward < 0.5 || fabs(e.origin_z - self.origin_z) > 44)
			return;
		if (e.classname == "player")
			Brawl_Hurt(e, self);
		else
			Brawl_Hit(e, self, FALSE);
		return;
	}
	if (far < 50)
	{
		self.frame = 16 + self.m_f % 8;
		if (time > self.attack_finished)
			self.tv_wind = time;
		return;
	}
	self.frame = 8 + self.m_f * 2 % 8;
	// Not all in one heap
	entity o;
	for (o = findradius(self.origin, 30); o; o = o.chain)
		if (o != self && o != e && o.classname == "brawler" && o.clickable)
			walkmove(vectoyaw(self.origin - o.origin), 4);
	if (!walkmove(self.angles_y, 9) && time > self.tv_turn)
	{
		self.ideal_yaw = self.angles_y + ((random() < 0.5) ? 75 : -75);
		self.tv_turn = time + 0.5;
	}
}

// ---------------------------------------------------------------------------
// Heroes, indoors: no blades, no guns, no lightning
// ---------------------------------------------------------------------------
float Tavern_Forbids(entity p)
{
	if (!Tavern_In(p.origin))
		return FALSE;
	if (time > p.tv_told)
	{
		p.tv_told = time + 6;
		centerprint(p, "Not in here\n\nFists only");
	}
	return TRUE;
}

// In place of a swing (Player_StartSwing)
void Tavern_Punch()
{
	if (time - self.last_swing > COMBO_WINDOW)
		self.combo = 0;
	float heavy = (self.combo == 2), dur = heavy ? 0.62 : 0.38;
	self.combo = heavy ? 0 : self.combo + 1;
	self.qdc_combo = self.combo;
	self.last_swing = self.swing_start = time;
	self.swing_heavy = heavy;
	self.swing_dir = Drink_Aim(self, Player_AimDir());
	self.angles_y = vectoyaw(self.swing_dir);
	self.attack_finished = time + dur;
	self.swing_hit_time = time + dur * 0.4;
	self.tv_punch = TRUE;
	Hero_Swing(self, heavy ? 3 : self.combo, dur);
	sound(self, CHAN_WEAPON, "weapons/ax1.wav", 0.5, ATTN_NORM);
}

void Tavern_PunchLands()
{
	entity e, best = world;
	float d, near = PUNCH_REACH + (self.swing_heavy ? 12 : 0);
	self.tv_punch = FALSE;
	for (e = findradius(self.origin, near + 20); e; e = e.chain)
	{
		if (!((e.classname == "brawler" && e.clickable) || (e.classname == "townsfolk" && e.qdc_kind >= FOLK_REGULAR && Tavern_Kind(e.qdc_kind))))
			continue;
		d = FlatDist(e.origin, self.origin);
		if (d > near || (d > 24 && FlatDir(self.origin, e.origin) * self.swing_dir < 0.35))
			continue;
		best = e;
		near = d;
	}
	if (!best)
		return;
	if (best.classname == "townsfolk")
	{
		// So that is how it starts
		if (find(world, classname, "brawlsoon"))
			return;
		Brawl_Sound(best, FALSE);
		Brawl_Begin();
		Say_At(best, Tavern_Name(best.qdc_kind), "OI!", 1.6);
	}
	Brawl_Hit(best, self, self.swing_heavy);
	self.qdc_hitcount += 1;
	self.qdc_hitpow = self.swing_heavy ? 0.8 : 0.4;
}

// ---------------------------------------------------------------------------
// The room
// ---------------------------------------------------------------------------
void Barred_Move()
{
	// He is always in there. He isn't always in the same place, once nobody looks
	vector o = tv_barred.origin;
	switch (floor(random() * 4))
	{
	case 0: o = '682 -756 28'; break;
	case 1: o = '1076 -624 28'; break;
	case 2: o = '1180 -760 28'; break;
	case 3: o = '690 -700 28'; break;
	}
	entity e;
	for (e = findradius(o, 60); e; e = e.chain)
		if (e.classname == "townsfolk" && e != tv_barred)
			return;
	setorigin(tv_barred, o);
	tv_barred.fk_home = o;
}

void Tavern_Frame()
{
	entity p;
	float n = 0, near = 0, up = 0;
	if (!tv_bet)
		return;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		float inside = (p.health > 0 && Tavern_In(p.origin));
		p.qdc_tavernstat = inside ? (tv_brawl ? 2 : 1) : 0;
		if (inside)
		{
			n++;
			p.qdc_range = 56;            // everybody's arms are the same length
			p.qdc_rangedstat = FALSE;
			if (!p.tv_in)
				p.combo = p.qdc_combo = 0;
		}
		else if (p.tv_in)
		{
			p.tv_punch = p.tv_page = 0;
			Player_RecalcStats(p);
		}
		p.tv_in = inside;
		if (FlatDist(p.origin, TAVERN_ALLEY) < 700)
			near++;
	}
	if (time < tv_look)
		return;
	tv_look = time + 0.4;
	if (tv_brawl)
	{
		for (p = find(world, classname, "brawler"); p; p = find(p, classname, "brawler"))
			up += p.clickable;
		if (n)
			tv_empty = time + 4;
		if (!up)
			Brawl_End(TRUE);
		else if (time > tv_empty || time > tv_brawl + BRAWL_LONG)
			Brawl_End(FALSE);
		return;
	}
	if (!n)
		tv_next = max(tv_next, time + 45 + random() * 60);
	else if (time > tv_next)
	{
		tv_next = time + 200;
		Brawl_Soon(world, Quest_One("You spilled that. That was my SPARE one!|Say that again about my hat!|That's MY stool! I've had it since I was a BOY!|Who said that? Which one of you said that?|I'm a peaceful man! I'll fight anybody who says I'm NOT!", floor(random() * 5)), 2.2);
	}
	if (!near)
	{
		if (time > tv_gag)
			Barred_Move();
		tv_gag = max(tv_gag, time + 9);
		tv_gag_step = 0;
		return;
	}
	if (time < tv_gag)
		return;
	// A conversation they have had before
	switch (tv_gag_step)
	{
	case 0: Say_At(tv_osric, Tavern_Name(FOLK_BOUNCER), "Is HE in there?", 2.2); break;
	case 1: Say_At(tv_barred, "Somebody Else", "No!", 1.6); break;
	case 2: Say_At(tv_osric, Tavern_Name(FOLK_BOUNCER), "Right.", 1.8); break;
	}
	tv_gag_step += 1;
	tv_gag = time + 2.1;
	if (tv_gag_step > 2)
	{
		tv_gag_step = 0;
		tv_gag = time + 70 + random() * 70;
	}
}

// The roof, and the upper half of the south wall. Everybody's own game takes it off while
// they are inside (csqc/ents.qc), so it is nothing but a picture.
float Roof_Send(entity to, float flags)
{
	WriteByte(MSG_ENTITY, CSENT_ROOF);
	WriteShort(MSG_ENTITY, self.modelindex);
	return TRUE;
}

void qdc_tavernroof()
{
	setmodel(self, self.model);
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.SendEntity = Roof_Send;
	self.SendFlags = 1;
	self.pvsflags = PVSF_IGNOREPVS;
}

entity Tavern_Put(float k, vector o, float yaw, string m, float size, vector cloth)
{
	entity e = spawn(), oself = self;
	setorigin(e, o + '0 0 28');
	e.qdc_kind = k;
	e.height = 0;                      // they stay where they are
	self = e;
	qdc_townsfolk();
	self = oself;
	setmodel(e, m);
	setsize(e, VEC_HULL_MIN, VEC_HULL_MAX);
	e.colormod = e.qdc_tint = cloth;
	e.angles_y = e.ideal_yaw = e.tv_yaw = yaw;
	e.abslight = 0.2;
	if (size != 1)
	{
		// (their feet have to stay on the floor)
		e.scale = size;
		e.movetype = MOVETYPE_NONE;
		setorigin(e, e.origin + [0, 0, 24 * (size - 1)]);
	}
	e.tv_home = e.fk_home = e.origin;
	return e;
}

void Tavern_Fill()
{
	tv_osric = Tavern_Put(FOLK_BOUNCER, '612 -790 0', 270, "progs/qdc_viking.mdl", 1.28, '0.75 0.7 0.7');
	tv_bet = Tavern_Put(FOLK_BARMAID, '930 -624 2', 270, "progs/qdc_maid.mdl", 1, '1.2 0.9 0.75');
	tv_fenn = Tavern_Put(FOLK_BARD, '1144 -646 12', 250, "progs/qdc_farmer.mdl", 1, '1.5 0.6 0.55');
	tv_quill = Tavern_Put(FOLK_MADAM, '1120 -954 3', 215, "progs/qdc_jarl.mdl", 1, '1.25 0.5 0.6');
	tv_pascoe = Tavern_Put(FOLK_DICER, '760 -892 2', 270, "progs/qdc_monk.mdl", 1, '0.95 0.85 0.65');
	Tavern_Put(55, '870 -738 2', 90, "progs/qdc_farmer.mdl", 1, '0.9 0.75 0.6');
	Tavern_Put(56, '996 -738 2', 100, "progs/qdc_guard.mdl", 1, '0.8 0.8 0.95');
	Tavern_Put(57, '834 -940 2', 170, "progs/qdc_farmer.mdl", 1, '0.7 0.9 0.65');
	Tavern_Put(58, '944 -952 2', 260, "progs/qdc_viking.mdl", 1, '1 0.9 0.8');
	Tavern_Put(59, '1070 -850 2', 20, "progs/qdc_farmer.mdl", 1, '0.75 0.8 1.1');
	tv_barred = Archer_Make('690 -700 28');
	Barred_Move();
	tv_next = time + 60;
	tv_gag = time + 14;
	remove(self);
}

// From worldspawn
void Tavern_Soon()
{
	if (place_num != PLACE_TOWN)
		return;
	precache_model("progs/qdc_viking.mdl");
	precache_model("progs/qdc_jarl.mdl");
	precache_model("progs/qdc_archer.mdl");
	entity e = spawn();
	e.think = Tavern_Fill;
	e.nextthink = time + 1.5;
}
