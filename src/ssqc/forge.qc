// forge.qc
// What to do with runes you have too many of.
//
// The rune forge stands with every trader who can take runes out of things (VENDOR_FORGES).
// It burns runes of one kind, and the kind decides what comes of it: Fire gives fire, Blood
// gives life steal, and so on (Forge_List). They count by what they are made of: a chipped
// one is 1, and each better quality is two of the one before, so 2, 4 and 8. Those in the
// pack go first, the lowest before the others, and then those in the chest in Hallowmere.
// What was burned too much comes back as smaller ones.
//
//   change   one of the bonuses goes, and another comes in its place. Dearer every time
//   add      one more bonus. Once for each thing
//   raise    everything on it grows to what the best thing you own was made for
//
// The runewords (shared/runewords.qc) take plain and blue things with exactly as many
// sockets as they have runes. The better the worst of the runes, the stronger the word. The
// runes stay in there for good. Nobody has to have read about one to make it, but the pages
// that tell of them are the only place where they are written down.

#define FORGE_FIRST 4          // changing a bonus costs this much,
#define FORGE_MORE 2           // and so much more each time
#define FORGE_MOST 16
#define FORGE_NEW 12           // one more bonus
#define FORGE_LEVEL 3          // for each level a thing is raised by
#define FORGE_FAR 40           // but no more than this
#define FORGE_RARE 2           // legendaries and pieces of a set cost so many times that to raise

float Rune_Weight(float q) { return pow(2, bound(1, q, 4) - 1); }

float Forge_Have(entity p, float type)
{
	entity e;
	float n = 0;
	for (e = findfloat(world, it_base, ITEM_RUBY - 1 + type); e; e = findfloat(e, it_base, ITEM_RUBY - 1 + type))
		if (e.owner == p && (e.classname == "invitem" || e.classname == "stashitem"))
			n += Rune_Weight(e.it_dmg);
	return n;
}

// The next one to go into the fire
entity Forge_Next(entity p, float type)
{
	entity e, best = world;
	float v, bv = 99;
	for (e = findfloat(world, it_base, ITEM_RUBY - 1 + type); e; e = findfloat(e, it_base, ITEM_RUBY - 1 + type))
	{
		if (e.owner != p || (e.classname != "invitem" && e.classname != "stashitem"))
			continue;
		v = Rune_Weight(e.it_dmg) + ((e.classname == "stashitem") ? 20 : 0);
		if (v < bv)
		{
			bv = v;
			best = e;
		}
	}
	return best;
}

void Forge_Burn(entity p, float type, float n)
{
	entity e;
	float q;
	while (n > 0 && (e = Forge_Next(p, type)))
	{
		n -= Rune_Weight(e.it_dmg);
		remove(e);
	}
	for (q = 3; q >= 1 && n < 0; q--)
		while (-n >= Rune_Weight(q))
		{
			n += Rune_Weight(q);
			e = Gem_Create(ITEM_RUBY - 1 + type, q);
			if (!Inv_Give(p, e, FALSE))
				Loot_Drop(e, p.origin);
		}
}

// ---------------------------------------------------------------------------
// How far on in the world a thing was made
// ---------------------------------------------------------------------------
float Threat_From(float x) { return max(0, (x <= 1.24) ? (x - 1) / 0.08 : 3 + (x - 1.24) / 0.095); }      // Threat_Loot turned about
float Forge_Shown(float x) { return rint(Threat_From(x)) + 1; }        // as a level, for people

// A legendary or a piece of a set as it would fall at x
entity Forge_Fresh(float l, float x)
{
	float held = item_power;
	item_power = x;
	entity m = (l > 100) ? Set_Create(l) : Leg_Create(l);
	item_power = held;
	return m;
}
float Forge_Num(entity it, float a) { return a ? Affix_Get(it, a) : it.it_dmg; }

// Legendaries and sets from before round 55 don't say it, and neither does a weapon somebody
// avenged. Their numbers do: whichever grows most with it.
float Forge_Made(entity it)
{
	float k = 1, a, d, most = 0;
	entity m, n;
	if (it.it_ipow)
		return it.it_ipow;
	if (it.it_kind == SLOT_WEAPON || it.it_kind == SLOT_FOUND)
		return max(1, Iron_From(it.it_dmg / max(1, Base_Damage(it.it_base) * ((it.it_kind == SLOT_WEAPON && it.it_leg) ? 1.25 : 1))));
	if (it.it_leg)
	{
		m = Forge_Fresh(it.it_leg, 1);
		n = Forge_Fresh(it.it_leg, 5);
		for (a = 0; a <= AFX_LISTED; a++)
		{
			d = Forge_Num(n, a) - Forge_Num(m, a);
			if (d > most)
			{
				most = d;
				k = 1 + 4 * (Forge_Num(it, a) - Forge_Num(m, a)) / d;
			}
		}
		remove(m);
		remove(n);
	}
	return bound(1, k, 20);
}

// As good as the best this hero has, or as what lies about here
float Forge_Best(entity p)
{
	float x = item_power;
	entity e;
	for (e = findentity(world, owner, p); e; e = findentity(e, owner, p))
		if (e.classname == "invitem" || e.classname == "stashitem")
			x = max(x, e.it_ipow);
	return x;
}

string forge_told;
float Forge_Grow(float was, float now, string what, string unit)
{
	now = max(was, now);
	if (now != was && what != "")
		forge_told = strcat(forge_told, (forge_told == "") ? "" : ", ", strcat(what, sprintf(" %g to %g", was, now), unit));
	return now;
}

// Everything on it as if it had been found at x. Only says what would become of it if dry.
void Forge_Raise(entity it, float x, float dry)
{
	float was = Forge_Made(it), k = x / was, pc = (1 + (x - 1) * 0.4) / (1 + (was - 1) * 0.4), i, a, v, d, h;
	float gun = (it.it_kind == SLOT_WEAPON || it.it_kind == SLOT_FOUND);
	entity m = world, n = world;
	string s;
	vector sp;
	forge_told = "";
	if (it.it_leg)
	{
		// These grow by as much as one that falls there has more than one from where it is from
		m = Forge_Fresh(it.it_leg, was);
		n = Forge_Fresh(it.it_leg, x);
	}
	d = it.it_dmg;
	if (gun)
		d = Forge_Grow(d, rint(d * Iron(x) / Iron(was)), "Damage", "");
	else if (it.it_leg)
		d = Forge_Grow(d, d + n.it_dmg - m.it_dmg, "Armour", "");
	if (!dry)
		it.it_dmg = d;
	for (i = 0; i < AFX_LISTED; i++)
	{
		a = Affix_Nth(i);
		v = Affix_Get(it, a);
		sp = Affix_Span(a);
		if (!v || !sp_y)
			continue;
		s = strcat((forge_told == "") ? strtoupper(substring(Affix_Called(a), 0, 1)) : substring(Affix_Called(a), 0, 1), substring(Affix_Called(a), 1, -1));
		if (it.it_leg)
			h = v + Affix_Get(n, a) - Affix_Get(m, a);
		else
			h = (a == AFX_LEECH) ? rint(v * pc * 2) / 2 : rint(v * (sp_z ? k : pc));       // (life steal comes in halves)
		v = Forge_Grow(v, h, s, sp_z ? "" : "%");
		if (!dry)
			Affix_Set(it, a, v);
	}
	if (m)
	{
		remove(m);
		remove(n);
	}
	if (it.it_word && forge_told == "")
		forge_told = "What the runeword gives";
	if (!dry)
		it.it_ipow = x;
}

// ---------------------------------------------------------------------------
// What a kind of rune makes of a thing: pairs of a bonus and how likely it is
// ---------------------------------------------------------------------------
string Forge_List(float type, float weapon)
{
	if (weapon)
		switch (type)
		{
		case 1: return "11 3 8 1";
		case 2: return "12 3 15 1";
		case 3: return "13 3 6 1 16 1";
		case 4: return "2 3 7 2 9 1";
		case 5: return "5 3 17 1 4 1";
		case 6: return "1 3 7 1 10 1";
		}
	switch (type)
	{
	case 1: return "18 2 11 2 4 2";
	case 2: return "19 2 12 2 3 2";
	case 3: return "20 2 13 2 6 2 16 1";
	case 4: return "21 2 7 2 2 2 15 1";
	case 5: return "5 3 17 2 4 2 15 1";
	}
	return "1 3 3 2 16 2";
}

float forge_a[8], forge_w[8], forge_n;
// Fills those with what could come of it. Nothing it has already, but for the one that goes.
void Forge_Could(entity it, float type, float gone)
{
	float i, n = tokenize(Forge_List(type, it.it_kind == SLOT_WEAPON)), a, c = Item_ForClass(it.it_base);
	forge_n = 0;
	for (i = 0; i < n; i += 2)
	{
		a = stof(argv(i));
		if ((Affix_Get(it, a) && a != gone) || !Affix_Fits(it.it_kind, a) || (a == AFX_CHAIN && c != CLASS_VOIDCALLER) || (a == AFX_SPLIT && c != CLASS_STALKER))
			continue;
		forge_a[forge_n] = a;
		forge_w[forge_n] = stof(argv(i + 1));
		forge_n++;
	}
}

float Forge_Roll()
{
	float i, r = 0;
	for (i = 0; i < forge_n; i++)
		r += forge_w[i];
	r = random() * r;
	for (i = 0; i < forge_n - 1 && r >= forge_w[i]; i++)
		r -= forge_w[i];
	return forge_a[i];
}

// How strongly it rolls: as whatever is on it did
float Forge_Mult(entity it)
{
	if (it.it_rmul)
		return it.it_rmul;
	return (it.it_leg || it.it_rarity >= RARITY_ACCURSED) ? 1.5 : 1;
}

void Forge_Put(entity it, float a)
{
	float held = item_power;
	item_power = Forge_Made(it);
	it.it_ipow = item_power;
	Item_AddAffix(it, a, Forge_Mult(it));
	item_power = held;
}

// The name says what is on it. If it spoke of the one that went, it speaks of the new one.
void Forge_Rename(entity it, float gone, float new)
{
	string n = it.netname, base = Item_BaseName(it.it_base), a, b, w;
	float at = strstrofs(n, base, 0);
	if (it.it_leg || it.it_word || at < 0)
		return;
	a = substring(n, 0, at);
	b = substring(n, at + strlen(base), -1);
	w = Affix_Prefix(gone);
	if (w != "") a = strreplace(strcat(w, " "), "", a);
	w = Affix_Suffix(gone);
	if (w != "" && b == strcat(" ", w)) b = "";
	w = Affix_Prefix(new);
	if (w != "" && (a == "" || a == "Accursed "))
		a = strcat(a, w, " ");
	w = Affix_Suffix(new);
	if (w != "" && b == "")
		b = strcat(" ", w);
	it.netname = strcat(a, base, b);
}

// ---------------------------------------------------------------------------
// What each work costs, and whether it can be done. forge_why says why not.
// ---------------------------------------------------------------------------
string forge_why;
float Forge_Price(entity p, entity it, float type, float work, float a)
{
	float n, was;
	forge_why = "";
	if (work == FORGE_RAISE)
	{
		was = Forge_Made(it);
		n = rint(Threat_From(Forge_Best(p)) - Threat_From(was));
		if (n < 1)
		{
			forge_why = "It is as good as the best you have";
			return 0;
		}
		Forge_Raise(it, Forge_Best(p), TRUE);
		if (forge_told == "")
		{
			forge_why = "Nothing on it would grow";
			return 0;
		}
		return min(FORGE_FAR, n * FORGE_LEVEL) * (it.it_leg ? FORGE_RARE : 1);
	}
	if (it.it_kind == SLOT_FOUND)
	{
		forge_why = "Guns take no bonuses";
		return 0;
	}
	if (work == FORGE_ADD && it.it_forge >= 100)
	{
		forge_why = "It has had one added already";
		return 0;
	}
	if (work == FORGE_CHANGE && (it.it_leg || !Affix_Get(it, a)))
	{
		forge_why = "What is on it was never anything else";
		return 0;
	}
	Forge_Could(it, type, (work == FORGE_CHANGE) ? a : 0);
	if (!forge_n)
	{
		forge_why = strcat("It has all that ", Rune_Called(type), " can give");
		return 0;
	}
	return (work == FORGE_ADD) ? FORGE_NEW : min(FORGE_MOST, FORGE_FIRST + (it.it_forge % 100) * FORGE_MORE);
}

float Forge_At(entity p) { return p.shop && VENDOR_FORGES(p.shop.qdc_kind) && p.health > 0; }
float Forge_Takes(entity p, entity it) { return it && it.classname == "invitem" && it.owner == p && it.it_kind != SLOT_GEM; }

void Forge_Write(float work, float a, float price, string s)
{
	WriteByte(MSG_MULTICAST, work);
	WriteByte(MSG_MULTICAST, a);
	WriteShort(MSG_MULTICAST, price);
	WriteString(MSG_MULTICAST, s);
}

float forge_new;               // the bonus that has just come of it, for Forge_Ask
// Tells their screen what could be done to this with that kind of rune
void Forge_Ask(entity p, entity it, float type, string said)
{
	float i, a, price;
	string s = "", held;
	if (clienttype(p) != CLIENTTYPE_REAL || !Forge_At(p))
		return;
	type = bound(1, floor(type), 6);
	if (!Forge_Takes(p, it))
		it = world;
	if (it && it.it_kind != SLOT_FOUND)
	{
		Forge_Could(it, type, 0);
		for (i = 0; i < forge_n; i++)
			s = strcat(s, i ? ((i == forge_n - 1) ? " or " : ", ") : "", Affix_Called(forge_a[i]));
	}
	Evt_Begin(EVT_FORGE);
	WriteShort(MSG_MULTICAST, it ? num_for_edict(it) : 0);
	WriteByte(MSG_MULTICAST, type);
	for (i = 1; i <= 6; i++)
		WriteShort(MSG_MULTICAST, Forge_Have(p, i));
	WriteString(MSG_MULTICAST, said);
	WriteString(MSG_MULTICAST, s);
	if (it)
	{
		WriteByte(MSG_MULTICAST, forge_new);
		WriteShort(MSG_MULTICAST, Forge_Shown(Forge_Made(it)));
		for (i = 0; i < AFX_LISTED; i++)
		{
			a = Affix_Nth(i);
			held = Affix_Line(it, a);
			if (held == "" || it.it_leg || it.it_kind == SLOT_FOUND)
				continue;
			price = Forge_Price(p, it, type, FORGE_CHANGE, a);
			held = substring(held, (substring(held, 0, 2) == "+W" || substring(held, 0, 2) == "+E" || substring(held, 0, 2) == "+L" || substring(held, 0, 2) == "+F" || substring(held, 0, 2) == "+Y") ? 1 : 0, -1);
			Forge_Write(FORGE_CHANGE, a, price, strcat(substring(held, 0, strlen(held) - 1), price ? "" : strcat("|", forge_why)));
		}
		price = Forge_Price(p, it, type, FORGE_ADD, 0);
		Forge_Write(FORGE_ADD, 0, price, price ? "One more bonus" : strcat("One more bonus|", forge_why));
		price = Forge_Price(p, it, type, FORGE_RAISE, 0);
		Forge_Write(FORGE_RAISE, 0, price, price ? strcat(sprintf("Raise it to level %g|", Forge_Shown(Forge_Best(p))), forge_told) : strcat("Raise its level|", forge_why));
	}
	WriteByte(MSG_MULTICAST, 0);
	Evt_End(p);
}

void Forge_Do(entity p, entity it, float type, float work, float a, float price)
{
	float n;
	string s;
	if (!Forge_At(p) || !Forge_Takes(p, it) || type != bound(1, floor(type), 6) || work < FORGE_CHANGE || work > FORGE_RAISE)
		return;
	n = Forge_Price(p, it, type, work, a);
	if (!n || n != price || Forge_Have(p, type) < n)
	{
		// Something has changed since they looked
		Forge_Ask(p, it, type, (n && Forge_Have(p, type) < n) ? "You haven't enough of those" : "");
		return;
	}
	if (work == FORGE_RAISE)
	{
		Forge_Raise(it, Forge_Best(p), FALSE);
		s = strcat("It is level ", ftos(Forge_Shown(it.it_ipow)), " now");
	}
	else
	{
		n = Forge_Roll();              // (Forge_Price has just said what there is to choose from)
		if (work == FORGE_CHANGE)
		{
			Affix_Set(it, a, 0);
			it.it_forge += (it.it_forge % 100 < 99);
		}
		else
			it.it_forge += 100;
		Forge_Put(it, n);
		Forge_Rename(it, (work == FORGE_CHANGE) ? a : 0, n);
		s = Affix_Line(it, n);
		s = strcat("It has ", strreplace("+Every", "every", strreplace("+Whatever", "whatever", strreplace("+Your", "your", substring(s, 0, strlen(s) - 1)))), " now");
	}
	Forge_Burn(p, type, price);
	Item_Describe(it);
	sound(p, CHAN_ITEM, "misc/medkey.wav", 1, ATTN_NORM);
	sound(p, CHAN_AUTO, "items/protect.wav", 0.6, ATTN_NORM);
	particle(p.origin + '0 0 10', '0 0 3', 234, 50);
	Glory(p.origin, 26);
	Inv_Changed(p);
	Save_Soon();
	// Starting the level over must not bring back the thing as it was without the runes that
	// came out of the chest
	Pack_Mark(p);
	forge_new = (work == FORGE_RAISE) ? 0 : n;
	Forge_Ask(p, it, type, s);
	forge_new = 0;
}

// ---------------------------------------------------------------------------
// Runewords
// ---------------------------------------------------------------------------
float Word_Fits(entity it, float n)
{
	if (it.it_leg || it.it_rarity > RARITY_ENCHANTED)
		return FALSE;
	if (Word_Where(n) == WORD_WEAPON)
		return it.it_kind == SLOT_WEAPON;
	return it.it_kind == SLOT_HEAD || it.it_kind == SLOT_CHEST;
}

// Which one stands in it, x 10 + the quality of its worst rune. 0 = none
float Word_Match(entity it)
{
	float n, q;
	string s;
	if (it.it_word || Item_GemCount(it) != it.it_sock)
		return 0;
	s = strcat(ftos(floor(it.it_g1 / 10)), it.it_g2 ? ftos(floor(it.it_g2 / 10)) : "", it.it_g3 ? ftos(floor(it.it_g3 / 10)) : "");
	q = it.it_g1 % 10;
	if (it.it_g2) q = min(q, it.it_g2 % 10);
	if (it.it_g3) q = min(q, it.it_g3 % 10);
	for (n = 1; n <= WORDS; n++)
		if (Word_Fits(it, n) && Word_Runes(n) == s)
			return n * 10 + bound(1, q, 4);
	return 0;
}

void Word_Make(entity p, entity it)
{
	float n;
	it.it_word = Word_Match(it);
	n = floor(it.it_word / 10);
	it.netname = Word_Name(n);
	Word_Learn(p, n);
	sound(p, CHAN_AUTO, "misc/secret.wav", 1, ATTN_NORM);
	particle(p.origin, '0 0 5', 111, 120);
	Glory(p.origin, 60);
	centerprint(p, strcat("The runes make a word\n\n", it.netname, "\n", Word_Power(n)));
}

// How much of one of its three bonuses there is
float Word_Amount(entity it, float g)
{
	float a = floor(g / 100), v = g % 100, x = Forge_Made(it), q = it.it_word % 10;
	vector sp = Affix_Span(a);
	v = v * ((q >= 4) ? 1.5 : ((q == 3) ? 1.25 : ((q == 2) ? 1 : 0.8))) * (sp_z ? x : 1 + (x - 1) * 0.4);
	return (a == AFX_LEECH) ? max(0.5, rint(v * 2) / 2) : max(1, rint(v));
}

string Word_Bonus(entity it)
{
	vector g = Word_Gives(floor(it.it_word / 10));
	float i, k;
	string s = "";
	for (i = 0; i < 3; i++)
	{
		k = (i == 0) ? g_x : ((i == 1) ? g_y : g_z);
		if (k)
			s = strcat(s, i ? ", " : "", strreplace("#", Signed(Word_Amount(it, k)), (floor(k / 100) >= AFX_FIRE && floor(k / 100) <= AFX_POIS) ? strcat("# ", Affix_Called(floor(k / 100))) : Affix_Words(floor(k / 100), 1)));
	}
	return s;
}

void Word_One(entity it, float g)
{
	float v;
	if (!g)
		return;
	v = Word_Amount(it, g);
	switch (floor(g / 100))
	{
	case AFX_DMG: sdmg += v; break;
	case AFX_SPD: sspd += v; break;
	case AFX_ARMOR: sarm += v; break;
	case AFX_HP: shp += v; break;
	case AFX_LEECH: sleech += v; break;
	case AFX_MOVE: smove += v; break;
	case AFX_CRIT: scrit += v; break;
	case AFX_FIRE: sfire += v; break;
	case AFX_COLD: scold += v; break;
	case AFX_POIS: spois += v; break;
	case AFX_FEAST: sfeast += v; break;
	case AFX_RFIRE: srfire += v; break;
	case AFX_RCOLD: srcold += v; break;
	case AFX_RSTORM: srstorm += v; break;
	}
}

// Called while Player_RecalcStats is adding up. (What Word_Power says is done here.)
void Word_Add(entity it)
{
	float n = floor(it.it_word / 10);
	vector g = Word_Gives(n);
	Word_One(it, g_x);
	Word_One(it, g_y);
	Word_One(it, g_z);
	switch (n)
	{
	case 1: word_leg = word_leg | LP_TRAIL; break;
	case 2: word_leg = word_leg | LP_NOVA; break;
	case 3: word_leg = word_leg | LP_FRENZY; break;
	case 4: word_leg = word_leg | LP_STORM; break;
	case 5: word_leg = word_leg | LP_CORPSE; break;
	case 6: word_leg = word_leg | LP_ECHO; break;
	case 7: word_leg = word_leg | LP_REAP; break;
	case 8: word_leg = word_leg | LP_GHOST; break;
	case 9: word_rune = word_rune | RUNE_BIT(RUNE_ALGIZ); break;
	case 10: word_leg = word_leg | LP_THORNS; break;
	case 11: word_leg = word_leg | LP_REVIVE; break;
	case 12: word_leg = word_leg | LP_SLAM; break;
	}
}

// ---------------------------------------------------------------------------
// The pages. Whoever picks one up reads it out: everybody in the team knows it then.
// ---------------------------------------------------------------------------
void Word_Learn(entity p, float n)
{
	if (n < 1 || n > WORDS || Word_Known(p.qdc_words, n))
		return;
	p.qdc_words += pow(2, n - 1);
	Save_Soon();
}

void Word_Read(entity page)
{
	entity p;
	float n = page.it_word;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class)
			Word_Learn(p, n);
	sound(page, CHAN_AUTO, "misc/secret.wav", 0.8, ATTN_NORM);
	Team_Print(strcat(strcat("A page with a runeword on it\n\n", Word_Name(n), ": ", Word_Spelled(n)), "\nin ", Word_Into(n), "\n\nRunewords, in your pack ($inventory$), has it"));
}

// One that somebody here hasn't read, the ones that most of them haven't first. If there is
// none left, a rune.
void Word_Drop(vector org)
{
	entity p, l;
	float n, k, best = 0, most = 0, same = 0;
	for (n = 1; n <= WORDS; n++)
	{
		for (l = findfloat(world, loot_kind, LOOT_PAGE); l && l.it_word != n; l = findfloat(l, loot_kind, LOOT_PAGE))
			;
		if (l)
			continue;            // it lies there already
		k = 0;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			k += (p.qdc_class && !Word_Known(p.qdc_words, n));
		if (!k || k < most)
			continue;
		same = (k == most) ? same + 1 : 1;
		most = k;
		if (random() * same < 1)
			best = n;
	}
	if (!best)
	{
		Loot_Drop(Gem_Random(0.4), org);
		return;
	}
	l = Loot_Spawn(LOOT_PAGE, org, 1);
	l.it_word = best;
	l.SendFlags = 1;
}
