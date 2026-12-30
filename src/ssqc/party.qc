// party.qc
// How the game grows with the team. Every number that depends on how many are
// playing is here.
//
//   Going in        more of the small ones in every pack, more lives
//   At any moment   tougher monsters that hit a little harder. When somebody
//                   joins or leaves, the ones already standing change too.
//   Rewards         more equipment and medkits, so there is some for everyone

var float autocvar_qdc_party_health = 0.6;       // for each hero after the first
var float autocvar_qdc_party_boss = 0.7;
var float autocvar_qdc_party_damage = 0.15;
var float autocvar_qdc_party_pack = 0.22;         // chance of one more, for each small monster
var float autocvar_qdc_party_loot = 0.4;

float party_now;         // heroes in the level at the moment
.float party_was;        // how many this monster was last made ready for
.float threat_was;       // and for how dangerous a place

float Party_Extra() { return max(1, party_now, (time < 20) ? party_size : 1) - 1; }

float Party_Health(entity e, float extra)
{
	return 1 + extra * ((e == boss) ? autocvar_qdc_party_boss : autocvar_qdc_party_health);
}

float Party_Damage() { return 1 + Party_Extra() * autocvar_qdc_party_damage; }
float Party_Loot() { return 1 + Party_Extra() * autocvar_qdc_party_loot; }

// One more for each hero after the first, if they are lucky.
float Party_Bonus(float chance)
{
	float i, n = 0;
	for (i = Party_Extra(); i > 0; i--)
		n += (random() < chance);
	return n;
}

void Party_Ready(entity e)
{
	float x = Party_Extra();
	e.health = e.health * Party_Health(e, x);
	e.party_was = x + 1;
	e.threat_was = Threat();
}

// A boss, which is made ready last of all: its own numbers are the least it will have. A team
// that hits hard enough to be done with it in no time meets more of it, though never quite
// as much more as they are stronger: good gear still makes it shorter.
var float autocvar_qdc_boss_time = 80;      // seconds of every hero's full damage, 0 = leave it
#define BOSS_KEEP 0.75
#define BOSS_TOGETHER 0.5     // more of it for each hero after the first: what they can do helps one another

// War Cry, Dread, Blood Price, Shatter and the rest multiply each other, and a team that has
// them all at once hits several times as hard as it looks. That is fine, and it is still worth
// doing, but no stage of a boss should be over before it has begun. So blows count in full as
// long as the whole of it would take qdc_boss_least seconds or more, with something saved up
// for a good burst, and what goes past that counts for less. A hero alone hardly ever gets there.
var float autocvar_qdc_boss_least = 200;     // 0 = no such thing
#define BOSS_ALONE 0.6        // of those seconds, for a hero with nobody to help
#define BOSS_BURST 0.05       // of its health, saved up
#define BOSS_PAST 0.1         // what the rest counts for
.float pace, pace_room, pace_time;

// A long fight has to be one you can get through. Each time a boss has lost another quarter,
// everybody gets some health back and finds a medkit at their feet, and the team has a life back,
// or two if it is a big one. (Nobody counts lives in the open country.)
.float pace_mark;            // quarters gone
entity Loot_Spawn(float kind, vector org, float amount);
void Team_Print(string s);
void Hero_Heal(entity p, float n);
void Boss_Wane(entity e, float left)
{
	entity p;
	float gone = floor((1 - left / e.max_health) * 4);
	if (gone <= e.pace_mark || left <= 0)
		return;
	e.pace_mark = gone;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class && p.health > 0)
		{
			Hero_Heal(p, p.max_health * 0.4);
			Loot_Spawn(LOOT_POTION, p.origin + '0 30 8', 1);
		}
	gone = (Party_Extra() >= 2) ? 2 : 1;
	if (level_num)
		team_lives += gone;
	Team_Print(!level_num ? "It is weakening, and you take heart" : (gone > 1) ? "It is weakening, and you take heart\n\nTwo more lives" : "It is weakening, and you take heart\n\nOne more life");
	sound(e, CHAN_AUTO, "items/protect.wav", 1, ATTN_NONE);
}

float Boss_Pace(entity e, float damage)
{
	float room;
	if (damage <= 0 || e.max_health <= 0)
		return damage;
	e.pace_mark = max(e.pace_mark, floor((1 - e.health / e.max_health) * 4));       // (some come back half beaten)
	e.pace_room = min(BOSS_BURST, e.pace_room + (time - e.pace_time) / e.pace);
	e.pace_time = time;
	room = e.pace_room * e.max_health;
	if (damage > room)
		damage = room + (damage - room) * BOSS_PAST;
	e.pace_room -= min(damage, room) / e.max_health;
	Boss_Wane(e, e.health - damage);
	return damage;
}
float Player_Dps(entity p);
.float hz_small;
// share: less of it for one that spends the fight out of reach.
void Boss_ReadyFor(entity e, float share)
{
	entity p;
	float want = 0;
	Party_Ready(e);
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class)
			want += Player_Dps(p);
	want = want * autocvar_qdc_boss_time * (1 + Party_Extra() * BOSS_TOGETHER) * (e.hz_small ? 0.5 : 1) * share * autocvar_qdc_enemy_health;
	if (want > e.health)
		e.health += (want - e.health) * BOSS_KEEP;
	e.pace = autocvar_qdc_boss_least * (e.hz_small ? 0.5 : 1) * (Party_Extra() ? 1 : BOSS_ALONE);
	e.pace_room = BOSS_BURST;
	e.pace_time = time;
}
void Boss_Ready(entity e) { Boss_ReadyFor(e, 1); }

// Keeps a monster in step with the team, and with the difficulty. What it has already lost stays lost.
void Party_Adjust(entity e)
{
	float x = Party_Extra();
	if (!e.party_was || (e.party_was == x + 1 && e.threat_was == Threat()) || e.health <= 0)
		return;
	float k = Party_Health(e, x) / Party_Health(e, e.party_was - 1) * Threat_Health(Threat()) / Threat_Health(e.threat_was);
	e.threat_was = Threat();
	e.health = e.health * k;
	e.max_health = e.max_health * k;
	e.party_was = x + 1;
}

// How far along the team is, for the country outside (Threat_Of). It is settled when they
// arrive, and again when somebody comes or goes, not with every level they gain there.
void Team_Level()
{
	entity p;
	float n = 0, sum = 0;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.qdc_class)
		{
			n++;
			sum += max(1, p.xp_level);
		}
	sum = n ? rint(sum / n) : team_level;
	if (sum == team_level)
		return;
	team_level = sum;
	item_power = Threat_Loot(Threat());
}

void Team_Print(string s);
float party_told, party_classed;
void Party_Count()
{
	entity p;
	float n = 0;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		n++;
	if (n != party_classed || time < 20)
	{
		party_classed = n;
		Team_Level();
	}
	party_now = n;
	if (!level_num || time < 20)
	{
		party_told = Party_Extra() + 1;
		return;
	}
	if (n && n != party_told)
	{
		Team_Print((n > party_told) ? "Another hero is here\nEverything grows stronger" : "One hero fewer\nEverything grows weaker");
		party_told = n;
	}
}
