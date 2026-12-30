// growth.qc
// How the game keeps its balance: how much tougher monsters get, how much
// better loot gets, and how heroes gain levels and spend skill points.
//
// Everything follows one number, Threat: 0 on the first level, one more for
// each level after it, and four more for every time the campaign was beaten.
// So the second run starts where the first one ended, and goes on from there.
// On top of that comes Nightmare, which the host can choose at any time and which
// counts everywhere in the world. (The numbers are in shared/threat.qc.)

.float xp, xp_level;           // experience towards the next level, and the level
.float sk[SKILLS];             // points in each skill
.float qdc_xpstat, qdc_lvlstat, qdc_ptstat, qdc_sk1stat, qdc_sk2stat;
.float qdc_cd1, qdc_cd2, qdc_cd3, qdc_cd4;    // when each ability is ready again

float item_power;              // multiplies item numbers

var float autocvar_qdc_xp = 1; // multiplies the experience monsters give

.entity shade;                // sets.qc

float tier_num;                // Nightmare: 0 is Normal (rules.qc)
float Threat()
{
	if (delve_on)                 // a little worse than the country round it, and worse again further down
		return Threat_Of(delve_from, run_num, tier_num) + 0.3 + delve_floor * 0.3 + (delve_mod == DELVE_OLD);
	return Threat_Of(place_num, run_num, tier_num);
}

// How special the things you find may be, from 0 (the first level of the first
// run) to 1 (late in the third). The way down is lined with plain good gear the
// first time. What bends the rules comes the second time around, or now and
// then from the country outside, which is harder and off the road.
float Off_Road() { return Place_Wild(place_num) || Place_Hole(place_num); }
float Riches() { return bound(0, (Threat() + Off_Road() * 0.6) / 8, 1); }
float Rare_May() { return run_num > 0 || Off_Road(); }      // legendaries at all
float Threat_Loot(float t) { return 1 + 0.08 * t + 0.015 * max(0, t - 3); }      // a little faster once the campaign is beaten
// The same before round 39, turned about: what a thing's old strength says of where it came from
float Threat_Loot_Was(float k) { return max(0, (k <= 1.3) ? (k - 1) / 0.1 : 3 + (k - 1.3) / 0.145); }

// Percent bonuses from many items add up to less and less: x is what is
// written on the items, cap is what you could never quite reach.
float Soft(float x, float cap)
{
	return (x <= 0) ? x : cap * x / (x + cap);
}

float Skill_Points(entity p)
{
	float i, n = p.xp_level;
	for (i = 0; i < SKILLS; i++)
		n -= p.sk[i];
	return max(0, n);
}

// What the skill in this place is worth to this hero right now
float Sk(entity p, float i) { return Skill_Num(p.qdc_class, i, p.sk[i]); }

void Growth_Stats(entity p)
{
	p.qdc_lvlstat = p.xp_level;
	p.qdc_xpstat = (p.xp_level >= LEVEL_MAX) ? 1 : p.xp / Level_Need(p.xp_level);
	p.qdc_ptstat = Skill_Points(p);
	p.qdc_sk1stat = p.sk[0] + p.sk[1] * 8 + p.sk[2] * 64 + p.sk[3] * 512 + p.sk[4] * 4096;
	p.qdc_sk2stat = p.sk[5] + p.sk[6] * 8 + p.sk[7] * 64 + p.sk[8] * 512 + p.sk[9] * 4096 + p.sk[10] * 32768 + p.sk[11] * 262144;
}

void Inv_Changed(entity p);
void Sign(entity p, float kind, float n);        // rules.qc
void Hero_Heal(entity p, float n);
void Mark(float kind, vector o, float r, float secs);
void Xp_Give(entity p, float n)
{
	if (!p.qdc_class || p.xp_level >= LEVEL_MAX)
		return;
	p.xp += n * autocvar_qdc_xp;
	float up = FALSE;
	while (p.xp_level < LEVEL_MAX && p.xp >= Level_Need(p.xp_level))
	{
		p.xp -= Level_Need(p.xp_level);
		p.xp_level += 1;
		up = TRUE;
	}
	if (up)
	{
		Inv_Changed(p);
		if (p.health > 0)
			p.health = p.max_health;
		sound(p, CHAN_AUTO, "misc/secret.wav", 1, ATTN_NORM);
		sound(p, CHAN_AUTO, "items/protect.wav", 1, ATTN_NORM);
		Glory(p.origin, 70);
		particle(p.origin, '0 0 3', 15, 80);
		centerprint(p, strcat("LEVEL ", ftos(p.xp_level), "\n\nA skill point to spend: press $skills$"));
	}
	Growth_Stats(p);
}

// Everyone alive learns from every kill, wherever they are.
void Quest_Kill(entity m);       // quests.qc
float Night_More(entity e);      // clock.qc
void Xp_Kill(entity m)
{
	if (m.xp_done)
		return;
	m.xp_done = TRUE;
	Quest_Kill(m);
	float v = m.xp_base * (m.qdc_lesser ? 0.45 : 1) * ((m.qdc_elite >= 2) ? 6 : (m.qdc_elite ? 2.5 : 1));
	if (m.qdc_mutant) v = v * 1.3;
	v = v * Threat_Xp(Threat(), tier_num) * Night_More(m);
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		Xp_Give(p, v);
}

void Skill_Buy(entity p, float i)
{
	if (!p.qdc_class || !Skill_Exists(p.qdc_class, i) || Skill_Points(p) < 1 || p.sk[i] >= SKILL_MAX)
		return;
	if (p.xp_level < Skill_Level(i) || (Skill_Above(i) >= 0 && !p.sk[Skill_Above(i)]))
		return;
	p.sk[i] += 1;
	sound(p, CHAN_ITEM, "misc/medkey.wav", 1, ATTN_NORM);
	Glory(p.origin, 24);
	Growth_Stats(p);
	Inv_Changed(p);
}

// Take every point back (free in the town).
void Skill_Reset(entity p)
{
	float i;
	for (i = 0; i < SKILLS; i++)
		p.sk[i] = 0;
	Growth_Stats(p);
}

// Level, experience and skills as the first line of the saved pack.
string Hero_Save(entity p)
{
	string s = strcat("S|", ftos(p.xp_level), "|", ftos(floor(p.xp)));
	float i;
	for (i = 0; i < SKILLS; i++)
		s = strcat(s, "|", ftos(p.sk[i]));
	return strcat(s, "\n", p.qdc_words ? strcat("R|", ftos(p.qdc_words), "\n") : "");      // and the runewords they know
}

float Hero_Load(entity p, string s)
{
	if (substring(s, 0, 2) == "R|")
	{
		p.qdc_words = stof(substring(s, 2, -1));
		return TRUE;
	}
	if (substring(s, 0, 2) != "S|")
		return FALSE;
	float n = tokenizebyseparator(s, "|");
	p.xp_level = max(1, stof(argv(1)));
	p.xp = stof(argv(2));
	float i;
	for (i = 0; i < SKILLS; i++)
		p.sk[i] = (3 + i < n) ? stof(argv(3 + i)) : 0;      // older saves have nine
	return TRUE;
}
