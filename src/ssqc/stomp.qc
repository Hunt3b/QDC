// stomp.qc
// Being knocked silly. The big ones stamp: a ring runs out over the floor from
// where the foot came down, and whoever it catches with both feet on the ground
// stands there seeing stars. Jump it, or be further off than it goes.
//
// Nobody can be kept that way: after each one there is a while in which it
// doesn't happen again.

#define DAZE_REST 3

void Player_Daze(entity p, float secs)
{
	if (p.classname != "player" || p.health <= 0 || time < p.daze_safe || time < p.protect_until || p.qdc_invillage == 1)
		return;
	p.daze_until = time + secs;
	p.daze_safe = p.daze_until + DAZE_REST;
	p.qdc_movespeed = 0;
	p.attack_finished = max(p.attack_finished, time + secs);
	p.velocity = [p.velocity_x * 0.2, p.velocity_y * 0.2, min(0, p.velocity_z)];
	sound(p, CHAN_AUTO, "player/land2.wav", 1, ATTN_NORM);
	sound(p, CHAN_VOICE, "player/pain4.wav", 0.8, ATTN_NORM);
	particle(p.origin + '0 0 34', '0 0 1', 111, 24);
}

float Dazed(entity p) { return time < p.daze_until; }

// Stars going round
void Daze_Frame(entity p)
{
	float i;
	if (time >= p.daze_until)
		return;
	for (i = 0; i < 3; i++)
	{
		float a = time * 7 + i * 2.09;
		particle(p.origin + [cos(a) * 15, sin(a) * 15, 36], '0 0 0', 111, 2);
	}
}

// A ring that stuns. far: how far it runs
entity Stomp(entity by, vector o, float dmg, float far, float secs)
{
	Bell_Ring(by, o, dmg, far);
	bell_last.pw_stun = secs;
	Team_Shake(o, far + 500, 0.8);
	particle(o - '0 0 14', '0 0 6', 100, 220);
	sound(by, CHAN_WEAPON, "shambler/smack.wav", 1, 0.2);
	sound(by, CHAN_BODY, "weapons/r_exp3.wav", 0.8, 0.3);
	return bell_last;
}

// Where the foot itself comes down: everybody within r of o
void Stomp_Under(entity by, vector o, float dmg, float r, float secs, float knock)
{
	entity p, oself = self;
	self = by;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && p.takedamage && FlatDist(p.origin, o) < r && fabs(p.origin_z - o_z) < 90)
		{
			T_Damage(p, by, dmg * Threat_Damage(Threat()) / Threat_Damage(1), FlatDir(o, p.origin), knock, 0.06, FALSE);
			if (secs)
				Player_Daze(p, secs);
		}
	self = oself;
}

// Any of the assembled ones does this, now and then: it draws itself up, there is a
// ring on the floor as wide as it will reach at once, and then it comes down.
.float stomp_next, stomp_at;
float Stomp_Turn(entity b, float r, float far, float dmg, float every)
{
	if (!b.stomp_next)
		b.stomp_next = time + every * (0.4 + random() * 0.4);
	if (b.stomp_at)
	{
		if (time < b.stomp_at)
			return TRUE;
		b.stomp_at = 0;
		b.stomp_next = time + every * (0.8 + random() * 0.5);
		Stomp_Under(b, b.origin, dmg * 1.5, r, 1.2, 420);
		Stomp(b, b.origin, dmg, far, 1.3);
		return FALSE;
	}
	if (time < b.stomp_next || !Player_Near(b.origin, far * 0.8))
		return FALSE;
	b.stomp_at = time + 1.25;
	Mark(MARK_STORM, b.origin - '0 0 20', r, 1.25);
	sound(b, CHAN_VOICE, "qdc/roarhurt.ogg", 1, 0.2);
	return TRUE;
}
