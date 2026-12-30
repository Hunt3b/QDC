// skills.qc
// What the abilities do. The trees themselves (names, numbers, cooldowns)
// are in shared/skills.qc.
//
// The client sends "cmd qdc_cast 0" to 3 when a key is pressed; where the
// ability goes is wherever the cursor was in the last input packet.

.float spin_until, spin_next;         // Whirlwind
.float blade_until, blade_next, blade_angle;   // Hell Blades
.float dash_from_time, dash_until;    // Blood Dash, Shadow Roll
.vector dash_from, dash_to;
.float dash_hit;                      // which dash last cut this monster
.float dash_mark;
float dash_count;
.float hv_swing, hv_hand, hv_time;
.float oath_next;

// ---------------------------------------------------------------------------
// What the players' screens need to know to draw a hero: class, what is in
// each hand, swings, spinning and circling blades (csqc/heroes.qc).
// ---------------------------------------------------------------------------
// A weapon's look: rarity, plus 4 for fire, 8 for cold, 12 for poison.
float Hero_Look(entity it)
{
	if (!it)
		return 0;
	float el = 0;
	if (it.af_fire) el = 1;
	if (it.af_cold > it.af_fire) el = 2;
	if (it.af_pois > max(it.af_fire, it.af_cold)) el = 3;
	return it.it_rarity + el * 4;
}

.vector hv_at;
.float hv_hp;            // health out of 100, for the others in the team
.float hv_buffs;         // BUFF_*

float Hero_Buffs(entity p)
{
	float b = 0;
	if (time < p.cry_until) b += BUFF_CRY;
	if (time < p.oath_until) b += BUFF_OATH;
	if (time < p.haste_until) b += (p.haste_kind == HASTE_BLOOD) ? BUFF_BLOOD : ((p.haste_kind == HASTE_PACK) ? BUFF_PACK : BUFF_CIRCLE);
	if (time < p.shroud_until) b += BUFF_SHROUD;
	return b;
}

float Hero_Send(entity to, float flags)
{
	entity p = self.owner;
	WriteByte(MSG_ENTITY, CSENT_HERO);
	WriteShort(MSG_ENTITY, num_for_edict(p));
	WriteByte(MSG_ENTITY, p.qdc_class);
	entity a = Inv_Equipped(p, SLOT_WEAPON), b = p.st_offbase ? Inv_Equipped(p, SLOT_OFF) : world;
	WriteByte(MSG_ENTITY, a ? a.it_base : 0);
	WriteByte(MSG_ENTITY, Hero_Look(a));
	WriteByte(MSG_ENTITY, b ? b.it_base : 0);
	WriteByte(MSG_ENTITY, Hero_Look(b));
	WriteByte(MSG_ENTITY, p.qdc_found);
	WriteByte(MSG_ENTITY, self.hv_swing);         // goes up with every swing
	WriteByte(MSG_ENTITY, self.hv_hand);          // 1 and 2 quick, 3 heavy, 4 a launcher, 5 a power
	WriteByte(MSG_ENTITY, bound(1, self.hv_time * 50, 255));
	WriteByte(MSG_ENTITY, bound(0, (p.spin_until - time) * 25, 255));
	WriteByte(MSG_ENTITY, bound(0, (p.blade_until - time) * 20, 255));
	WriteByte(MSG_ENTITY, 4 + ((p.qdc_class == CLASS_HEXBLADE) ? p.sk[7] : 0));
	WriteShort(MSG_ENTITY, p.gr_pack);
	WriteByte(MSG_ENTITY, self.hv_hp);
	WriteByte(MSG_ENTITY, p.xp_level);
	WriteByte(MSG_ENTITY, self.hv_buffs);
	WriteShort(MSG_ENTITY, self.hv_at_x);          // for the map, when they are too far off to be sent themselves
	WriteShort(MSG_ENTITY, self.hv_at_y);
	return TRUE;
}

void Hero_ViewThink()
{
	self.nextthink = time + 0.1;
	if (self.owner.classname != "player")
	{
		remove(self);
		return;
	}
	setorigin(self, self.owner.origin);
	entity a = Inv_Equipped(self.owner, SLOT_WEAPON), b = Inv_Equipped(self.owner, SLOT_OFF);
	float key = self.owner.qdc_class + (a ? a.it_base * 8 + Hero_Look(a) * 401 : 0) + (b ? b.it_base * 9001 + Hero_Look(b) * 1511 : 0) + self.owner.qdc_found * 50021;
	float hp = (self.owner.health <= 0) ? 0 : bound(1, ceil(self.owner.health / max(1, self.owner.max_health) * 100), 100);
	float bf = Hero_Buffs(self.owner);
	if (hp != self.hv_hp || bf != self.hv_buffs || vlen(self.origin - self.hv_at) > 40 || key != self.count)
	{
		self.hv_hp = hp;
		self.hv_buffs = bf;
		self.hv_at = self.origin;
		self.count = key;
		self.SendFlags = 1;
	}
}

void Hero_View(entity p)
{
	p.pvsflags = PVSF_IGNOREPVS;     // friends are outlined behind walls (src/csqc/signs.qc)
	if (p.hero_view)
		return;
	entity e = spawn();
	e.classname = "heroview";
	e.owner = p;
	e.pvsflags = PVSF_IGNOREPVS;
	e.SendEntity = Hero_Send;
	e.SendFlags = 1;
	e.think = Hero_ViewThink;
	e.nextthink = time + 0.1;
	p.hero_view = e;
}

void Hero_Swing(entity p, float hand, float dur)
{
	entity e = p.hero_view;
	if (!e)
		return;
	e.hv_swing = (e.hv_swing + 1) % 256;
	e.hv_hand = hand;
	e.hv_time = dur;
	e.SendFlags = 1;
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

// Hurt everything within r of a point. Returns how many monsters were hit.
float Skill_Blast(entity p, vector o, float r, float dmg, float knock, float stun)
{
	float n = 0;
	entity e = findradius(o, r + 60), nx;
	vector carried = [hit_fire, hit_cold, hit_pois];
	while (e)
	{
		nx = e.chain;
		if (e.takedamage && e.health > 0 && e != p && e.classname != "player" && FlatDist(BoxNearest(e, o), o) <= r && fabs(e.origin_z - o_z) < 120)
		{
			vector c = (e.absmin + e.absmax) * 0.5;
			traceline(o + '0 0 14', c, MOVE_NOMONSTERS, e);
			if (trace_fraction == 1 || trace_ent == e)
			{
				Hit_Elements(carried_x, carried_y, carried_z, TRUE);
				if (e.classname == "enemy")
				{
					n++;
					if (stun && e != boss)
						e.stun_until = time + stun * (e.qdc_elite ? 0.5 : 1);
				}
				T_Damage(e, p, dmg * (0.9 + random() * 0.2), FlatDir(o, e.origin), knock, 0.04, dmg > p.st_dmg);
			}
		}
		e = nx;
	}
	Hit_Clear();
	if (n)
	{
		p.qdc_hitcount += 1;
		p.qdc_hitpow = min(1, 0.4 + n * 0.08);
	}
	return n;
}

void Ring_Think()
{
	float k = (time - self.ltime) / 0.4;
	if (k >= 1)
	{
		remove(self);
		return;
	}
	if (self.count)            // one that closes in
	{
		self.scale = max(0.3, self.mi_radius * (1 - k * k) / 16);
		self.alpha = 0.25 + 0.6 * k;
		self.nextthink = time + 0.03;
		return;
	}
	self.scale = max(0.3, self.mi_radius * (1 - (1 - k) * (1 - k)) / 16);
	self.alpha = max(0.02, 1 - k * k);
	self.nextthink = time + 0.03;
}

vector Pal_Tint(float col)
{
	if (col == 73) return '1.1 0.08 0.06';
	if (col == 44 || col == 225) return '0.4 0.75 1.3';
	if (col == 251) return '1.3 0.55 0.15';
	return '1.1 0.95 0.75';
}

void Skill_Ring(vector o, float r, float col, float n)
{
	float i;
	entity e = spawn();
	setmodel(e, "progs/qdc_ring.mdl");
	e.movetype = MOVETYPE_NOCLIP;
	e.solid = SOLID_NOT;
	e.colormod = Pal_Tint(col);
	e.effects = EF_FULLBRIGHT | EF_DIMLIGHT;
	e.scale = 0.3;
	e.mi_radius = r;
	e.ltime = time;
	setorigin(e, o - '0 0 12');
	e.think = Ring_Think;
	e.nextthink = time + 0.03;
	for (i = 0; i < n; i++)
	{
		vector d = [cos(i * 6.283 / n), sin(i * 6.283 / n), 0];
		particle(o + d * r * 0.3 - '0 0 14', d * r * 0.09, col, 8);
		particle(o + d * r * 0.8 - '0 0 14', d * r * 0.03 + '0 0 2', col, 8);
	}
}

// Where the hero is pointing, no further away than far.
vector Skill_Aim(entity p, float far)
{
	entity t = p.qdc_hover ? edict_num(p.qdc_hover) : world;
	vector at = t ? t.origin : p.cursor_trace_endpos;
	if (at == '0 0 0')
		at = p.origin + p.swing_dir * far;
	vector d = FlatDir(p.origin, at);
	float dist = min(far, FlatDist(p.origin, at));
	return p.origin + d * dist;
}

// Is this a place a hero can stand?
float Skill_CanStand(entity p, vector o)
{
	tracebox(o, VEC_HULL_MIN, VEC_HULL_MAX, o, FALSE, p);
	if (trace_startsolid || trace_allsolid)
		return FALSE;
	traceline(o, o - '0 0 70', MOVE_NOMONSTERS, p);
	return (trace_fraction < 1 && Contents_At(o - '0 0 30') != CONTENT_LAVA && Contents_At(trace_endpos + '0 0 3') == CONTENT_EMPTY);
}

// The furthest good place to land between a hero and a point. Never through
// a wall or a closed door.
vector Skill_Landing(entity p, vector to)
{
	vector from = p.origin + '0 0 2', d;
	to_z = from_z;
	tracebox(from, '-14 -14 -8', '14 14 30', to, MOVE_NOMONSTERS, p);
	d = trace_endpos - from;
	float k;
	for (k = 1; k > 0.05; k -= 0.06)
		if (Skill_CanStand(p, from + d * k))
			return from + d * k;
	return p.origin;
}

// ---------------------------------------------------------------------------
// Things abilities leave behind
// ---------------------------------------------------------------------------

// Storm Call and Rain of Bolts: something falling on one place for a while.
void SkyStorm_Think()
{
	entity p = self.owner;
	if (time > self.attack_finished || p.classname != "player")
	{
		remove(self);
		return;
	}
	float storm = (self.count == 1);
	self.nextthink = time + (storm ? 0.32 : 0.2);
	float r = self.mi_radius, a = random() * 6.283, d = sqrt(random()) * r;
	vector o = self.origin + [cos(a) * d, sin(a) * d, 0];
	entity t = world, e = findradius(self.origin, r + 30);
	float n = 0;
	while (e)
	{
		if (e.classname == "enemy" && e.health > 0 && e.takedamage)
		{
			n++;
			if (random() * n < 1)
				t = e;
		}
		e = e.chain;
	}
	if (storm)
	{
		if (t && random() < 0.8)
			o = t.origin;
		te_lightning1(self, o + '0 0 230', o - '0 0 10');
		particle(o, '0 0 3', 225, 30);
		sound(self, CHAN_AUTO, "shambler/sboom.wav", 0.7, ATTN_NORM);
		Hit_Elements(p.st_fire * self.mi_share, p.st_cold * self.mi_share, p.st_pois * self.mi_share, FALSE);
		Skill_Blast(p, o, 62, self.mi_damage, self.mi_home ? 0 : 60, 0);     // (it doesn't throw out what it drags in)
		if (random() < 0.3 && !self.mi_home)
			Skill_Ring(self.origin, r, 225, 10);
		return;
	}
	float i;
	for (i = 0; i < 3; i++)
	{
		a = random() * 6.283;
		d = sqrt(random()) * r;
		entity b = spawn();
		setmodel(b, "progs/qdc_bolt.mdl");
		b.solid = SOLID_NOT;
		b.movetype = MOVETYPE_NOCLIP;
		b.effects = 0;
		b.drawflags = 6;
		b.abslight = 0.7;
		b.scale = 0.85;
		b.angles = '-80 90 0';
		b.velocity = '0 60 -900';
		setorigin(b, self.origin + [cos(a) * d, sin(a) * d - 14, 220]);
		b.think = SUB_Remove;
		b.nextthink = time + 0.25;
	}
	Hit_Elements(p.st_fire * self.mi_share, p.st_cold * self.mi_share, p.st_pois * self.mi_share + self.mi_pois, FALSE);
	Skill_Blast(p, self.origin, r, self.mi_damage * 0.55, 20, 0);
	if (random() < 0.5)
		sound(self, CHAN_AUTO, "weapons/tink1.wav", 0.6, ATTN_NORM);
}

// Eye of the Storm. Ten times a second it drags in whatever is near the
// storm, and shows what it has hold of.
#define EYE_REACH 240          // and 20 more for each point
#define EYE_STEP 17            // and 2 more: this is how far, ten times a second
.float pw_step;
void StormEye_Think()
{
	entity e, held = world;
	if (time > self.attack_finished || self.owner.classname != "player")
	{
		remove(self);
		return;
	}
	self.nextthink = time + 0.1;
	float r = self.mi_radius, n = 0, i;
	vector o = self.origin;
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
	{
		if (e.health <= 0 || FlatDist(e.origin, o) > r || fabs(e.origin_z - o_z) > 110)
			continue;
		traceline(o + '0 0 20', e.origin + '0 0 10', MOVE_NOMONSTERS, e);
		if (trace_fraction < 1 || !Mon_Drag(e, o, self.pw_step))
			continue;
		if (!e.enemy)
			Mon_Alert(e, self.owner, FALSE);
		if (FlatDist(e.origin, o) < 70)
			continue;
		n++;
		if (random() * n < 1)
			held = e;
	}
	for (i = 0; i < 12; i++)
	{
		float a = random() * 6.283, d = 60 + random() * (r - 60);
		vector dir = [cos(a), sin(a), 0];
		particle(o + dir * d + [0, 0, crandom() * 16], dir * -11 + [-dir_y, dir_x, 0] * 6, 225, 7);
	}
	self.count += 1;
	if (held && self.count % 3 == 0)
		te_lightning2(self, o + '0 0 26', (held.absmin + held.absmax) * 0.5);
	if (self.count % 8 == 1)
	{
		entity ring = spawn();
		setmodel(ring, "progs/qdc_ring.mdl");
		ring.movetype = MOVETYPE_NOCLIP;
		ring.solid = SOLID_NOT;
		ring.colormod = Pal_Tint(225);
		ring.effects = EF_FULLBRIGHT;
		ring.count = 1;
		ring.mi_radius = r;
		ring.scale = r / 16;
		ring.alpha = 0.25;
		ring.ltime = time;
		setorigin(ring, o - '0 0 12');
		ring.think = Ring_Think;
		ring.nextthink = time + 0.03;
	}
}

void StormEye_Make(entity storm, float rank)
{
	entity e = spawn();
	e.owner = storm.owner;
	e.attack_finished = storm.attack_finished;
	e.mi_radius = EYE_REACH + 20 * rank;
	e.pw_step = EYE_STEP + 2 * rank;
	setorigin(e, storm.origin);
	e.think = StormEye_Think;
	e.nextthink = time + 0.1;
	sound(e, CHAN_AUTO, "misc/power.wav", 1, ATTN_NORM);
	storm.mi_home = TRUE;
}

entity Skill_Sky(entity p, vector o, float kind, float r, float dmg, float secs)
{
	entity e = spawn();
	e.classname = "skystorm";
	e.owner = p;
	e.count = kind;
	e.mi_radius = r;
	e.mi_damage = dmg;
	// Many small strikes: each carries its share of fire and frost, no more.
	e.mi_share = min(1, dmg / max(1, p.st_dmg)) * ((kind == 2) ? 0.55 : 1);
	e.attack_finished = time + secs;
	e.think = SkyStorm_Think;
	e.nextthink = time + 0.15;
	setorigin(e, o);
	return e;
}

// Attacking and moving faster for a while. A hero has one reason for it at a
// time; a better one takes the place of a worse.
void Haste_Give(entity p, float kind, float atk, float move, float secs)
{
	if (time < p.haste_until && p.haste_kind != kind && p.haste_atk > atk)
		return;
	if (secs > 1 && (time >= p.haste_until || p.haste_kind != kind))
		Sign(p, SIGN_BUFF, 0);
	p.haste_kind = kind;
	p.haste_atk = atk;
	p.haste_move = move;
	p.haste_until = time + secs;
}

// Iron Oath
void Oath_Cast(entity p)
{
	entity e;
	sound(p, CHAN_VOICE, "knight/ksight.wav", 1, ATTN_NORM);
	sound(p, CHAN_AUTO, "doors/drclos4.wav", 1, ATTN_NORM);
	Skill_Ring(p.origin, 330, 15, 30);
	for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
		if (e.health > 0 && vlen(e.origin - p.origin) < 500)
		{
			e.oath_until = time + 9;
			Sign(e, SIGN_BUFF, 0);
			e.oath = Sk(p, 9);
			e.oath_heal = Sk(p, 10);
			e.oath_back = p.st_dmg * Sk(p, 11) / 100;
			particle(e.origin, '0 0 5', 15, 50);
		}
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e.health > 0 && e != boss && !e.lure_hid && vlen(e.origin - p.origin) < 420)
		{
			Mon_Alert(e, p, FALSE);
			e.enemy = e.goalentity = p;
		}
}

// Blood Price
void Price_Pay(entity p)
{
	p.health = max(1, p.health - p.max_health * 0.1);
	Haste_Give(p, HASTE_BLOOD, Sk(p, 9), 15, 10);
	sound(p, CHAN_VOICE, "player/pain4.wav", 1, ATTN_NORM);
	sound(p, CHAN_AUTO, "demon/sight2.wav", 0.7, ATTN_NORM);
	Skill_Ring(p.origin, 90, 73, 12);
	Blood_Spray(p.origin, p.swing_dir * -1, 24);
}

// Grave Shroud
void Shroud_Cast(entity p)
{
	entity e;
	float i;
	p.shroud_until = time + Sk(p, 9);
	sound(p, CHAN_AUTO, "misc/r_tele2.wav", 0.6, ATTN_NORM);
	sound(p, CHAN_AUTO, "wizard/wsight.wav", 0.5, ATTN_NORM);
	for (i = 0; i < 24; i++)
		particle(p.origin + [crandom() * 22, crandom() * 22, crandom() * 24], [crandom(), crandom(), 0.6], 4, 8);
	for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
		if (e.enemy == p && e != boss)
			e.m_next = max(e.m_next, time + 0.6);
}

// It is over: time ran out, or the hero struck.
void Shroud_End(entity p)
{
	entity e;
	if (!p.shroud_until)
		return;
	if (time < p.shroud_until)
		p.ambush = 1 + Sk(p, 10) / 100;
	p.shroud_until = 0;
	particle(p.origin, '0 0 2', 4, 40);
	if (p.sk[11] && p.health > 0)
		for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
			if (e.health > 0 && vlen(e.origin - p.origin) < 500)
				Haste_Give(e, HASTE_PACK, Sk(p, 11), Sk(p, 11), 6);
}

// Circle of Mending: heroes standing in it heal.
#define MEND_RADIUS 150
.vector raise_at;              // get up here instead of at the start
void Mending_Think()
{
	entity p = self.owner, q;
	if (time > self.attack_finished || p.classname != "player")
	{
		remove(self);
		return;
	}
	self.nextthink = time + 0.25;
	self.count += 1;
	self.angles_y += 6;
	self.alpha = 0.55 + 0.2 * sin(time * 5);
	float i;
	for (i = 0; i < 5; i++)
	{
		float a = random() * 6.283, d = sqrt(random()) * MEND_RADIUS;
		pointparticles(particleeffectnum("qdc.heal"), self.origin + [cos(a) * d, sin(a) * d, -14], '0 0 34', 2);
	}
	for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
	{
		if (FlatDist(q.origin, self.origin) > MEND_RADIUS || fabs(q.origin_z - self.origin_z) > 90)
			continue;
		if (q.health <= 0)
		{
			// Last Light. The life the team lost comes back.
			if (self.mi_heavy && q.deadflag && q.raise_at == '0 0 0' && !level_ending && time > q.death_time + 0.8)
			{
				q.raise_at = self.origin;
				q.respawn_time = time;
				team_lives += 1;
				Team_Print(strcat(q.netname, " gets up again"));
				sound(q, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NORM);
			}
			continue;
		}
		if (q.health < q.max_health)
		{
			Hero_Heal(q, q.max_health * self.mi_damage / 400);
			pointparticles(particleeffectnum("qdc.heal"), q.origin, '0 0 40', 5);
		}
		if (time >= q.haste_until || q.haste_kind == HASTE_CIRCLE)
			Haste_Give(q, HASTE_CIRCLE, 12, 0, 0.4);
		q.fx_burn_until = min(q.fx_burn_until, time);
		q.fx_pois_until = min(q.fx_pois_until, time);
		if (self.mi_heavy)
		{
			q.ward = self.mi_heavy;
			q.ward_until = time + 0.4;
		}
	}
}

void Mending_Cast(entity p)
{
	entity e = spawn();
	e.classname = "mending";
	e.owner = p;
	setmodel(e, "progs/qdc_ring.mdl");
	e.solid = SOLID_NOT;
	e.movetype = MOVETYPE_NOCLIP;
	e.pvsflags = PVSF_IGNOREPVS;
	e.colormod = '0.25 1.2 0.7';
	e.effects = EF_FULLBRIGHT | EF_DIMLIGHT;
	e.scale = MEND_RADIUS / 16;
	e.alpha = 0.7;
	e.mi_damage = Sk(p, 9);
	e.mi_heavy = Sk(p, 11);
	e.attack_finished = time + 7;
	vector at = Skill_Aim(p, 460);
	traceline(at + '0 0 40', at - '0 0 120', MOVE_NOMONSTERS, p);
	if (trace_fraction < 1 && !trace_startsolid)
		at_z = trace_endpos_z + 24;
	setorigin(e, at - '0 0 10');
	Mark(MARK_GOOD, at - '0 0 22', MEND_RADIUS, 7);
	e.think = Mending_Think;
	e.nextthink = time + 0.05;
	sound(p, CHAN_AUTO, "items/protect.wav", 0.8, ATTN_NORM);
	pointparticles(particleeffectnum("qdc.heal"), at, '0 0 80', 60);
}

// ---------------------------------------------------------------------------
// Dashes
// ---------------------------------------------------------------------------
void Skill_Dash(entity p, vector to, float secs)
{
	dash_count += 1;
	p.dash_mark = dash_count;
	p.dash_from = p.origin;
	p.dash_to = Skill_Landing(p, to);
	p.dash_from_time = time;
	p.dash_until = time + secs;
	p.protect_until = max(p.protect_until, time + secs + 0.15);
	p.swing_dir = FlatDir(p.origin, to);
	p.attack_finished = time + secs;
	p.swing_hit_time = 0;
	p.swing_start = time;
}

void Dash_Frame(entity p)
{
	float k = bound(0, (time - p.dash_from_time) / (p.dash_until - p.dash_from_time), 1);
	vector was = p.origin;
	setorigin(p, p.dash_from + (p.dash_to - p.dash_from) * k);
	p.velocity = '0 0 0';
	float red = (p.qdc_class == CLASS_HEXBLADE);
	particle(p.origin, '0 0 1', red ? 73 : 208, 24);
	if (red)
	{
		entity e = findradius(p.origin, 110), nx;
		while (e)
		{
			nx = e.chain;
			if (e.takedamage && e.health > 0 && e.classname != "player" && e.dash_hit != p.dash_mark && FlatDist(BoxNearest(e, p.origin), p.origin) < 52 && Melee_Level(p, e))
			{
				e.dash_hit = p.dash_mark;
				Hit_Elements(p.st_fire, p.st_cold, p.st_pois, TRUE);
				float dmg = p.st_dmg * Sk(p, 0) / 100;
				T_Damage(e, p, dmg, FlatDir(was, e.origin), 120, 0.05, TRUE);
				Hit_Clear();
				Leech(p, dmg);
				if (p.sk[6] && e.health > 0)
					Fx_Apply(e, p, 0, 0, p.st_dmg * Sk(p, 6) / 100 / 0.7, FALSE);
				p.qdc_hitcount += 1;
				p.qdc_hitpow = 0.6;
			}
			e = nx;
		}
	}
	if (time < p.dash_until)
		return;
	p.dash_until = 0;
	if (!Skill_CanStand(p, p.origin))
		setorigin(p, p.dash_from);
}

// ---------------------------------------------------------------------------
// Every frame, for heroes with something going on (from PlayerPreThink)
// ---------------------------------------------------------------------------
void Skill_Frame(entity p)
{
	float dmg;
	if (p.dash_until)
		Dash_Frame(p);
	if (time < p.spin_until)
	{
		float turn = time * 1100;
		p.swing_dir = [cos(turn * M_PI / 180), sin(turn * M_PI / 180), 0];
		p.attack_finished = max(p.attack_finished, time + 0.05);
		p.swing_start = time;
		p.swing_hit_time = 0;
		if (time > p.spin_next)
		{
			p.spin_next = time + 0.25;
			sound(p, CHAN_WEAPON, "weapons/ax1.wav", 1, ATTN_NORM);
			dmg = Sk(p, 0) / 100;
			Hit_Elements(p.st_fire * dmg, p.st_cold * dmg, p.st_pois * dmg, FALSE);
			dmg = (p.st_dmg + p.st_offdmg * 0.4) * dmg;
			float n = Skill_Blast(p, p.origin, p.st_reach + 24, dmg, 90, 0);
			if (n)
			{
				sound(p, CHAN_AUTO, "player/axhit1.wav", 0.8, ATTN_NORM);
				Leech(p, dmg * n);
				if (p.sk[6])
					Leech_Heal(p, p.max_health * Sk(p, 6) / 100 * n);
			}
		}
	}
	if (time < p.blade_until && time > p.blade_next)
	{
		p.blade_next = time + 0.2;
		dmg = p.st_dmg * Sk(p, 1) / 100;
		// Each sword sweeps about a third of its circle in that time.
		float i, blades = 4 + p.sk[7];
		Hit_Elements(p.st_fire * Sk(p, 1) / 100 + 3 * item_power, 0, 0, FALSE);
		entity e = findradius(p.origin, 170), nx;
		vector carried = [hit_fire, hit_cold, hit_pois];
		while (e)
		{
			nx = e.chain;
			if (e.takedamage && e.health > 0 && e.classname != "player" && FlatDist(BoxNearest(e, p.origin), p.origin) < 105 && Melee_Level(p, e) && random() < blades * 0.09)
			{
				Hit_Elements(carried_x, carried_y, carried_z, FALSE);
				T_Damage(e, p, dmg, FlatDir(p.origin, e.origin), 60, 0, FALSE);
				sound(e, CHAN_BODY, "knight/sword1.wav", 0.6, ATTN_NORM);
				Leech(p, dmg);
			}
			e = nx;
		}
		Hit_Clear();
		i = 0;
	}
	if (time < p.oath_until && time > p.oath_next)
	{
		p.oath_next = time + 0.5;
		if (p.oath_heal && p.health > 0)
			Hero_Heal(p, p.max_health * p.oath_heal / 200);
	}
	if (p.shroud_until && time > p.shroud_until)
		Shroud_End(p);
	if (p.cry_until && time > p.cry_until)
	{
		p.cry_until = 0;
		Inv_Changed(p);
	}
}

// ---------------------------------------------------------------------------
// Using one
// ---------------------------------------------------------------------------
void Skill_Do(entity p, float n);

void Skill_Cast(entity p, float n)
{
	float i = Skill_OnKey(n);
	if (n < 0 || !Skill_Exists(p.qdc_class, i) || n > 3 || p.deadflag || p.health <= 0 || !p.qdc_class || level_ending || time < p.daze_until)
		return;
	if (!p.sk[i])
	{
		centerprint(p, strcat(Skill_Name(p.qdc_class, i), "\n\nNot learned yet: press $skills$"));
		return;
	}
	if (Tavern_Forbids(p))
		return;
	float ready = (n == 0) ? p.qdc_cd1 : ((n == 1) ? p.qdc_cd2 : ((n == 2) ? p.qdc_cd3 : p.qdc_cd4));
	if (time < ready || p.dash_until || time < p.spin_until)
		return;
	ready = time + Skill_Cooldown(p.qdc_class, i, p.sk[i]);
	if (n == 0) p.qdc_cd1 = ready;
	else if (n == 1) p.qdc_cd2 = ready;
	else if (n == 2) p.qdc_cd3 = ready;
	else p.qdc_cd4 = ready;
	entity oself = self;
	self = p;
	p.ambush = 0;
	if (p.qdc_class != CLASS_STALKER || (n != 3 && n != 1))
		Shroud_End(p);           // rolling away doesn't give you away
	if (p.qdc_class * 10 + n != 10 && p.qdc_class * 10 + n != 20 && p.qdc_class * 10 + n != 41)
		Hero_Swing(p, 5, 0.5);
	Skill_Do(p, n);
	self = oself;
	if (p.hero_view)
		p.hero_view.SendFlags = 1;
}

void Skill_Do(entity p, float n)
{
	float dmg = p.st_dmg * Sk(p, n) / 100, i, a, k;
	vector at, d;
	entity e, m;
	if (n == 3)
	{
		switch (p.qdc_class)
		{
		case CLASS_WARDEN: Oath_Cast(p); break;
		case CLASS_HEXBLADE: Price_Pay(p); break;
		case CLASS_VOIDCALLER: Mending_Cast(p); break;
		case CLASS_STALKER: Shroud_Cast(p); break;
		}
		return;
	}
	if (p.ambush)
		dmg = dmg * p.ambush;
	Hit_Elements(p.st_fire, p.st_cold, p.st_pois, TRUE);
	switch (p.qdc_class * 10 + n)
	{
	case 10:     // Whirlwind
		p.spin_until = time + 2.1;
		p.spin_next = 0;
		sound(p, CHAN_VOICE, "player/plyrjmp8.wav", 1, ATTN_NORM);
		break;

	case 11:     // Ground Slam
		at = p.origin;
		Skill_Ring(at, 210, 15, 26);
		te_explosion(at + p.swing_dir * 30 - '0 0 16');
		sound(p, CHAN_AUTO, "weapons/r_exp3.wav", 1, ATTN_NORM);
		dmg_explosive = TRUE;
		Skill_Blast(p, at, 210, dmg, 380, 1.4);
		dmg_explosive = FALSE;
		p.qdc_hitcount += 1;
		p.qdc_hitpow = 1;
		if (p.sk[7])
		{
			k = Sk(p, 7);
			for (i = 0; i < k; i++)
			{
				a = (i / k) * 6.283 + vectoyaw(p.swing_dir) * M_PI / 180;
				Power_Spikes(p, [cos(a), sin(a), 0], p.st_dmg * 0.8, 6);
			}
		}
		break;

	case 12:     // War Cry
		sound(p, CHAN_VOICE, "ogre/ogwake.wav", 1, ATTN_NORM);
		sound(p, CHAN_AUTO, "demon/sight2.wav", 0.8, ATTN_NORM);
		Skill_Ring(p.origin, 330, 251, 30);
		for (e = find(world, classname, "player"); e; e = find(e, classname, "player"))
			if (e.health > 0 && vlen(e.origin - p.origin) < 500)
			{
				e.cry_until = time + 8;
				e.cry_dmg = Sk(p, 2);
				Sign(e, SIGN_BUFF, 0);
				particle(e.origin, '0 0 5', 251, 60);
				Inv_Changed(e);
			}
		for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
			if (e.health > 0 && vlen(e.origin - p.origin) < 400)
			{
				e.fx_pois_until = max(e.fx_pois_until, time + 8);     // weaker blows
				if (p.sk[8])
				{
					e.cry_until = time + 8;
					e.cry_dmg = Sk(p, 8);
				}
			}
		break;

	case 20:     // Blood Dash
		sound(p, CHAN_WEAPON, "hknight/slash1.wav", 1, ATTN_NORM);
		Skill_Dash(p, Skill_Aim(p, 330) + FlatDir(p.origin, Skill_Aim(p, 330)) * 40, 0.24);
		break;

	case 21:     // Hell Blades
		p.blade_until = time + 8;
		sound(p, CHAN_AUTO, "hknight/attack1.wav", 1, ATTN_NORM);
		particle(p.origin, '0 0 4', 234, 100);
		break;

	case 22:     // Blood Nova
		Skill_Ring(p.origin, 240, 73, 30);
		particle(p.origin, '0 0 3', 73, 160);
		sound(p, CHAN_AUTO, "demon/dhit2.wav", 1, ATTN_NORM);
		if (p.sk[8])
		{
			hit_fire += Sk(p, 8) / 0.5;
			for (i = 0; i < 8; i++)
				Patch_Leave(p, p.origin + [cos(i * 0.785) * 120, sin(i * 0.785) * 120, 0], Sk(p, 8) / 0.5, 0, 4);
		}
		k = Skill_Blast(p, p.origin, 240, dmg, 200, 0);
		Hero_Heal(p, p.max_health * 0.015 * min(k, 10));
		break;

	case 30:     // Frost Nova
		wave_count += 1;
		hit_cold += 10 * item_power;
		Skill_Ring(p.origin, 220, 44, 34);
		sound(p, CHAN_AUTO, "hknight/hit.wav", 1, ATTN_NORM);
		k = Skill_Blast(p, p.origin, 220, dmg, 60, 0);
		for (e = find(world, classname, "enemy"); e; e = find(e, classname, "enemy"))
			if (e.health > 0 && e != boss && !e.qdc_elite && vlen(e.origin - p.origin) < 235 && time < e.fx_cold_until && random() < 0.75)
				e.fx_frozen_until = max(e.fx_frozen_until, time + 2.2);
		break;

	case 31:     // Blink
		at = Skill_Landing(p, Skill_Aim(p, 380));
		te_teleport(p.origin);
		if (p.sk[7])
		{
			m = Boom_Later(p.origin, p, p.st_dmg * Sk(p, 7) / 100, 150, 0.7, TRUE);
			setmodel(m, "progs/qdc_shade.mdl");
			setsize(m, '0 0 0', '0 0 0');
			m.angles_y = p.angles_y;
			m.colormod = '1.2 0.5 2.4';
			m.effects = EF_FULLBRIGHT;
			m.alpha = 0.7;
		}
		te_lightning1(p, p.origin, at);
		setorigin(p, at);
		te_teleport(at);
		p.velocity = '0 0 0';
		p.safe_org = at;
		sound(p, CHAN_AUTO, "misc/r_tele1.wav", 1, ATTN_NORM);
		break;

	case 32:     // Storm Call
		m = Skill_Sky(p, Skill_Aim(p, 460), 1, 170, dmg, 6 + p.sk[8]);
		if (p.sk[8])
			StormEye_Make(m, p.sk[8]);
		sound(p, CHAN_AUTO, "ambience/thunder1.wav", 1, ATTN_NORM);
		break;

	case 40:     // Volley
		at = Skill_Aim(p, 400);
		p.swing_dir = FlatDir(p.origin, at);
		p.found_face = time + 0.3;
		sound(p, CHAN_WEAPON, "qdc/bowheavy.ogg", 1, ATTN_NORM);
		for (i = -4; i <= 4; i++)
		{
			a = (vectoyaw(p.swing_dir) + i * 8) * M_PI / 180;
			d = [cos(a), sin(a), 0];
			m = Missile_Fire(p, p.origin + '0 0 10' + d * 14, d * 640, "progs/qdc_bolt.mdl", dmg);
			Missile_Iron(m);
			m.effects = (i % 4) ? 0 : EF_DIMLIGHT;
			m.scale = 0.92;
			m.mi_knock = 160;
			m.mi_heavy = TRUE;
			m.mi_pierce = 1 + p.sk[6];
			k = Sk(p, 0) / 100;
			m.mi_fire = p.st_fire * k;
			m.mi_cold = p.st_cold * k;
			m.mi_pois = p.st_pois * k;
			m.mi_leech = p.st_leech;
			m.nextthink = time + 0.8;
		}
		break;

	case 41:     // Shadow Roll
		at = p.cursor_trace_endpos;
		d = (at == '0 0 0') ? p.swing_dir : FlatDir(p.origin, at);
		sound(p, CHAN_BODY, "player/plyrjmp8.wav", 0.8, ATTN_NORM);
		k = p.sk[7] ? Sk(p, 7) : 0;
		for (i = 0; i < k; i++)
			Power_Mine(p, p.origin + [crandom() * 60, crandom() * 60, 0], p.st_dmg * 1.4);
		Skill_Dash(p, p.origin + d * 250, 0.3);
		break;

	case 42:     // Rain of Bolts
		m = Skill_Sky(p, Skill_Aim(p, 520), 2, 150, dmg, 4);
		m.mi_pois = p.sk[8] ? p.st_dmg * Sk(p, 8) / 100 / 0.7 : 0;
		break;
	}
	Hit_Clear();
}
