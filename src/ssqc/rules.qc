// rules.qc
// Three things the whole team shares:
//   The rules the host picks in the settings: whether heroes are solid to each other,
//   and how hard the world is (Nightmare).
//   Being down: with no lives left, a fallen hero has a minute for somebody to come.
//   Signs: telling every screen that something good happened to a hero, or where on
//   the floor something bad is about to (csqc/signs.qc draws them).

// ---------------------------------------------------------------------------
// The host's rules. Both are cvars, so that they last from map to map.
//   qdc_pass   1 = heroes walk and shoot through each other
//   qdc_tier   0 = Normal, 1 = Nightmare 1 and so on
// ---------------------------------------------------------------------------
.float qdc_rulestat;
float rule_pass;
#define DIM_HERO 2         // only heroes are solid in this one

void Tier_Read()
{
	float t = bound(0, floor(cvar("qdc_tier")), TIER_MAX);
	if (t == tier_num)
		return;
	tier_num = t;
	item_power = Threat_Loot(Threat());
}

// Only shots and heroes may pass; monsters, traps and walls are as solid as ever.
void Pass_Set(entity e)
{
	e.dimension_solid = (rule_pass && e.classname == "player") ? DIM_HERO : 255;
	e.dimension_hit = rule_pass ? 255 - DIM_HERO : 255;
}

void Rule_Set(entity p, string what, float v)
{
	if (p != edict_num(1))
	{
		sprint(p, "Only the host can change that\n");
		return;
	}
	if (what == "pass")
	{
		cvar_set("qdc_pass", v ? "1" : "0");
		Team_Print(v ? "Heroes pass through each other" : "Heroes are solid to each other");
	}
	if (what == "tier")
	{
		v = bound(0, floor(v), TIER_MAX);
		if (v == tier_num)
			return;
		Team_Print(strcat(v ? strcat("Nightmare ", ftos(v)) : "Normal", (v > tier_num) ? "\n\nThe whole world grows stronger, and so can you" : "\n\nThe whole world grows weaker"));
		cvar_set("qdc_tier", ftos(v));
		Tier_Read();
	}
}

// ---------------------------------------------------------------------------
// Signs
// ---------------------------------------------------------------------------
void Sign(entity p, float kind, float n)
{
	if (p.classname != "player")
		return;
	WriteByte(MSG_MULTICAST, SVC_CGAMEPACKET);
	WriteByte(MSG_MULTICAST, EVT_SIGN);
	WriteByte(MSG_MULTICAST, kind);
	WriteShort(MSG_MULTICAST, num_for_edict(p));
	WriteShort(MSG_MULTICAST, min(30000, rint(n)));
	multicast('0 0 0', MULTICAST_ALL);
}

// Somebody gets health back: show it, if it is worth showing. Trickles (life steal,
// a healing circle) are added up first.
.float sign_sum, sign_next;
void Hero_Heal(entity p, float n)
{
	float was = p.health;
	if (p.health <= 0)
		return;
	p.health = min(p.max_health, p.health + n);
	p.sign_sum += max(0, p.health - was);
	if (p.sign_sum >= 1 && (time > p.sign_next || p.sign_sum >= p.max_health * 0.2))
	{
		Sign(p, SIGN_HEAL, p.sign_sum);
		p.sign_sum = 0;
		p.sign_next = time + 0.8;
	}
}

// A place on the floor: how wide, and for how long
void Mark(float kind, vector o, float r, float secs)
{
	WriteByte(MSG_MULTICAST, SVC_CGAMEPACKET);
	WriteByte(MSG_MULTICAST, EVT_MARK);
	WriteByte(MSG_MULTICAST, kind);
	WriteCoord(MSG_MULTICAST, o_x);
	WriteCoord(MSG_MULTICAST, o_y);
	WriteCoord(MSG_MULTICAST, o_z);
	WriteShort(MSG_MULTICAST, r);
	WriteByte(MSG_MULTICAST, bound(1, secs * 20, 255));
	multicast('0 0 0', MULTICAST_ALL_R);
}

// ---------------------------------------------------------------------------
// Down, but not out
// ---------------------------------------------------------------------------
void Level_Goto(float n, float restart, float delay);       // campaign.qc
#define DOWN_SECS 60
#define RAISE_SECS 3
#define RAISE_NEAR 96
// .down_until (player.qc) is set while they wait for somebody
.float raise_got;            // how long somebody has been at it
.vector down_at;             // where to stand

entity Hero_Standing(entity but)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p != but && p.health > 0 && !p.deadflag && p.qdc_class)
			return p;
	return world;
}

// The last life is gone. TRUE if the team still has a chance.
float Down_Begin(entity p)
{
	if (!Hero_Standing(p))
		return FALSE;
	p.down_until = time + DOWN_SECS;
	p.raise_got = 0;
	p.down_at = p.origin;
	if (!Skill_CanStand(p, p.origin))
		p.down_at = (p.safe_org != '0 0 0') ? p.safe_org : p.origin;
	Team_Print(strcat(nem_did, p.netname, " is down, and there are no lives left\n\nStand by the body for three seconds to get them up\nYou have a minute"));
	sound(p, CHAN_AUTO, "misc/r_tele2.wav", 1, ATTN_NONE);
	return TRUE;
}

void Down_Tell(entity p, float secs)
{
	WriteByte(MSG_MULTICAST, SVC_CGAMEPACKET);
	WriteByte(MSG_MULTICAST, EVT_DOWN);
	WriteShort(MSG_MULTICAST, num_for_edict(p));
	WriteByte(MSG_MULTICAST, bound(0, ceil(secs), 255));
	WriteByte(MSG_MULTICAST, bound(0, p.raise_got / RAISE_SECS * 200, 200));
	WriteCoord(MSG_MULTICAST, p.down_at_x);
	WriteCoord(MSG_MULTICAST, p.down_at_y);
	WriteCoord(MSG_MULTICAST, p.down_at_z);
	multicast('0 0 0', MULTICAST_ALL_R);
}

void Down_Lost(string why)
{
	Team_Print(strcat(why, "\n\nThe level begins again..."));
	Level_Goto(level_num, TRUE, 4);
}

void Down_Raise(entity p, entity by)
{
	entity oself = self;
	p.raise_at = p.down_at + '0 0 1';
	self = p;
	Player_Respawn();
	self = oself;
	p.health = max(1, ceil(p.max_health * 0.5));
	Team_Print(strcat(by.netname, " got ", p.netname, " back up"));
	sound(p, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NORM);
	sound(p, CHAN_AUTO, "items/protect.wav", 1, ATTN_NORM);
	Glory(p.origin, 50);
	Sign(p, SIGN_RAISE, 0);
}

float down_next;
void Down_Frame()
{
	entity p, q, by;
	float any = FALSE, tell = (time > down_next);
	if (tell)
		down_next = time + 0.25;
	if (level_ending)
		return;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		if (!p.down_until)
			continue;
		if (!p.deadflag)
		{
			p.down_until = 0;           // somebody has other ways (Last Light)
			Down_Tell(p, 0);
			continue;
		}
		any = TRUE;
		by = world;
		for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
			if (q.health > 0 && !q.deadflag && FlatDist(q.origin, p.down_at) < RAISE_NEAR && fabs(q.origin_z - p.down_at_z) < 80)
				by = q;
		if (by)
		{
			p.raise_got += frametime;
			p.down_until += frametime;         // the clock stands still meanwhile
		}
		else
			p.raise_got = max(0, p.raise_got - frametime);
		if (p.raise_got >= RAISE_SECS)
		{
			Down_Raise(p, by);
			p.down_until = 0;
			Down_Tell(p, 0);
			continue;
		}
		if (time > p.down_until)
		{
			Down_Lost(strcat("Nobody came for ", p.netname));
			return;
		}
		if (tell)
			Down_Tell(p, p.down_until - time);
	}
	if (any && !Hero_Standing(world))
		Down_Lost("Nobody is left standing");
}

// ---------------------------------------------------------------------------
// Who is after whom, so that a hero's screen can show the ones it hides
// ---------------------------------------------------------------------------
#define HUNT_MAX 24
#define HUNT_FAR 900
.float hunt_told;
void Hunters_Tell(entity p)
{
	entity e, found[HUNT_MAX];
	float n = 0, i;
	for (e = find(world, classname, "enemy"); e && n < HUNT_MAX; e = find(e, classname, "enemy"))
		if (e.enemy.classname == "player" && e.health > 0 && e.m_state != MS_STAND && !e.lure_hid && vlen(e.origin - p.origin) < HUNT_FAR)
			found[n++] = e;
	if (!n && !p.hunt_told)
		return;
	p.hunt_told = n;
	WriteByte(MSG_MULTICAST, SVC_CGAMEPACKET);
	WriteByte(MSG_MULTICAST, EVT_HUNTERS);
	WriteByte(MSG_MULTICAST, n);
	for (i = 0; i < n; i++)
		WriteShort(MSG_MULTICAST, num_for_edict(found[i]));
	msg_entity = p;
	multicast('0 0 0', MULTICAST_ONE);
}

// ---------------------------------------------------------------------------
float hunt_next;
void Rules_Frame()
{
	entity p;
	Tier_Read();
	rule_pass = (cvar("qdc_pass") != 0);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
	{
		Pass_Set(p);
		p.qdc_rulestat = rule_pass + tier_num * 2 + ((p == edict_num(1)) ? 256 : 0);
		entity w = Inv_Equipped(p, SLOT_FOUND);
		p.qdc_found = !p.qdc_class ? 0 : (Found_Loaded(p, w) ? w.it_base : FOUND_SHOTGUN);
	}
	Down_Frame();
	if (time > hunt_next)
	{
		hunt_next = time + 0.2;
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (clienttype(p) == CLIENTTYPE_REAL)
				Hunters_Tell(p);
	}
}
