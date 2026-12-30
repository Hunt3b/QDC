// player.qc
// The hero: a 3-attack combo for every class. Attacks 1 and 2 are quick, the
// third is a slow heavy one. What an attack does depends on the class:
//   melee   (Warden, Hexblade)  an arc that hits everything in front of you
//   bolts   (Stalker)           iron quarrels; the heavy one pierces
//   storm   (Voidcaller)        lightning that jumps between enemies
// Right click fires the found weapon (grenades, nails or rockets), or, without one or
// with nothing to load it with, the old shotgun.

#define COMBO_WINDOW 1.5  // seconds between swings before the combo resets

.float pain_anim_end;
.float swing_want;           // a click that came in the middle of a swing waits for the next one
.float swing_held;
.float regen_accum;
.float debug_time;
.float last_wall;            // when we last looked which side of the town wall they are on
void Team_LoseLife();
.float down_until;           // rules.qc
void Player_SwingHit();

var float autocvar_qdc_regen = 1;     // health per second after 6 seconds without being hit
var float autocvar_qdc_debug = 0;     // 1 = print what the server sees of your clicks

// ---------------------------------------------------------------------------
// Swinging
// ---------------------------------------------------------------------------

// First person: which way they look, up and down too.
vector Player_Look()
{
	makevectors(self.v_angle);
	return v_forward;
}

// Direction the player wants to swing: at the locked enemy, else the cursor.
vector Player_AimDir()
{
	entity t = self.cursor_trace_ent;
	if (t && t.clickable && t.health > 0)
		return FlatDir(self.origin, t.origin);
	if (self.first_person)
		return FlatDir(self.origin, self.qdc_hover ? edict_num(self.qdc_hover).origin : self.origin + Player_Look() * 100);
	if (self.cursor_trace_endpos != '0 0 0')
		return FlatDir(self.origin, self.cursor_trace_endpos);
	makevectors(self.v_angle);
	return FlatDir('0 0 0', v_forward);
}

void Shroud_End(entity p);          // skills.qc
.float patience;               // The Patient Hands: what waiting made of this attack
void Player_StartSwing()
{
	self.ambush = 0;
	Shroud_End(self);
	if (Tavern_In(self.origin))
	{
		Tavern_Punch();
		return;
	}
	self.tv_punch = FALSE;
	if (time - self.last_swing > COMBO_WINDOW)
		self.combo = 0;

	float heavy = (self.combo == 2);
	self.combo = heavy ? 0 : self.combo + 1;
	self.qdc_combo = self.combo;
	self.patience = Leg_Patience(self, max(self.last_swing, self.attack_finished));
	self.last_swing = time;

	self.swing_heavy = heavy;
	self.swing_dir = Drink_Aim(self, Player_AimDir());
	self.angles_y = vectoyaw(self.swing_dir);
	self.swing_start = time;

	// Class and weapon speed set the normal swing time; heavy is ~1.4x slower.
	float dur = self.st_swingtime;
	if (time < self.frenzy_until)
		dur = dur / (1 + self.frenzy * 0.07);
	if (time < self.haste_until)
		dur = dur / (1 + self.haste_atk / 100);
	if (time < self.fx_cold_until)
		dur = dur * 1.25;
	dur = dur / Drink_Haste(self);
	self.leg_echo = FALSE;
	if (heavy)
		dur = dur * (autocvar_qdc_heavy_time / autocvar_qdc_swing_time);
	if (Has_Part(self, PT_SAW) && level_num && time > self.beast_until)
	{
		// The saw runs on your own breath.
		if (self.stamina <= 0.05)
			dur = dur * 1.35;
		self.stamina = max(0, self.stamina - 0.4);
		self.stam_rest = max(self.stam_rest, time + 0.5);
	}
	self.attack_finished = time + dur;
	// Damage lands a little over a third of the way in.
	self.swing_hit_time = time + dur * 0.37;

	Hero_Swing(self, heavy ? 3 : self.combo, dur);
	float style = Class_Style(self.qdc_class);
	if (style == STYLE_MELEE)
		sound(self, CHAN_WEAPON, (self.qdc_class == CLASS_HEXBLADE) ? "hknight/slash1.wav" : "weapons/ax1.wav", 1, ATTN_NORM);
	else if (style == STYLE_STORM && heavy)
		sound(self, CHAN_WEAPON, "weapons/lstart.wav", 1, ATTN_NORM);
}

// Damage of one attack, with the random spread, heavy bonus and crits.
float last_crit;
float Player_RollDamage(float heavy, float heavymult)
{
	// With two weapons, the second attack is the other hand's and the heavy
	// one is both.
	float base = self.st_dmg;
	if (self.st_offdmg)
		base = heavy ? base + self.st_offdmg * 0.4 : ((self.combo == 2) ? self.st_offdmg : base);
	float dmg = heavy ? base * heavymult * (0.85 + random() * 0.3) : base * (0.8 + random() * 0.4);
	if (self.ambush)
		dmg = dmg * self.ambush;
	if (self.patience > 1)
		dmg = dmg * self.patience;
	dmg = dmg * Drink_Hits(self);
	last_crit = (random() < self.st_crit);
	return last_crit ? dmg * 1.75 : dmg;
}

// Where shots should go: the locked or hovered target, else flat ahead.
vector Player_ShotDir(vector org)
{
	entity t = self.cursor_trace_ent;
	if (!t || !t.clickable || t.health <= 0)
		t = self.qdc_hover ? edict_num(self.qdc_hover) : world;
	if (t && t.takedamage && t.clickable && t.health > 0)
		return normalize((t.absmin + t.absmax) * 0.5 - org);
	if (self.first_person)
		return normalize(self.cursor_trace_endpos - org);
	return self.swing_dir;
}

void Player_FireBolts()
{
	float heavy = self.swing_heavy;
	vector org = self.origin + '0 0 14' + self.swing_dir * 14 + [self.swing_dir_y, -self.swing_dir_x, 0] * 5;
	vector dir = Drink_Aim(self, Player_ShotDir(org));
	float n = 1 + self.st_split;
	float i;
	float yaw = vectoyaw(dir);
	sound(self, CHAN_WEAPON, heavy ? "qdc/bowheavy.ogg" : strcat("qdc/bow", ftos(1 + floor(random() * 2.99)), ".ogg"), heavy ? 1 : 0.85, ATTN_NORM);
	for (i = 0; i < n; i++)
	{
		float ang = (yaw + (i - (n - 1) / 2) * 9) * (M_PI / 180);
		vector d = [cos(ang), sin(ang), dir_z];
		// The one down the middle is the real one. The others are half as strong.
		float whole = (i == floor((n - 1) / 2)) ? 1 : 0.5;
		float dmg = Player_RollDamage(heavy, 2.2) * whole;
		entity m = Missile_Fire(self, org, normalize(d) * 680, "progs/qdc_bolt.mdl", dmg);
		Missile_Iron(m);            // the model is by tools/make_bolt.py
		m.effects = heavy ? EF_DIMLIGHT : 0;
		m.scale = heavy ? 1.15 : 0.78;
		m.mi_knock = heavy ? 300 : 90;
		m.mi_heavy = heavy || last_crit;
		m.mi_pierce = (heavy ? 3 : 0) + ((self.st_leg & LP_PIERCE) ? 3 : 0);
		m.mi_fire = self.st_fire * whole;
		m.mi_cold = self.st_cold * whole;
		m.mi_pois = self.st_pois * whole;
		m.mi_leech = self.st_leech;
		m.nextthink = time + (self.st_reach + 160) / 680;
		if (heavy && self.st_explode && whole == 1)
		{
			m.mi_splash = self.st_explode;
			m.mi_radius = 130;
		}
	}
}

void Player_AttackHit()
{
	if (self.tv_punch)
	{
		Tavern_PunchLands();
		return;
	}
	float style = Class_Style(self.qdc_class);
	if (style == STYLE_MELEE)
		Player_SwingHit();
	else if (style == STYLE_BOLT)
		Player_FireBolts();
	else
	{
		float dmg = Player_RollDamage(self.swing_heavy, 2.2);
		Storm_Cast(self, self.swing_dir, dmg, (self.swing_heavy ? 3 : 1) + self.st_chain, self.swing_heavy);
	}
	Hit_Clear();
	if (self.leg_echo)
		return;
	if (self.swing_heavy)
		Leg_Heavy(self, self.swing_dir);
	// Weeping Edge, Eye of the Deep: now and then the attack happens twice.
	if ((self.st_leg & LP_ECHO) && random() < 0.25)
	{
		self.leg_echo = TRUE;
		self.swing_hit_time = time + 0.13;
	}
}

// ---------------------------------------------------------------------------
// Found weapons (right click)
// ---------------------------------------------------------------------------
// Make a shot steer: at t, or at whatever is nearest.
void Player_Seek(entity m, entity t, float turn, float secs)
{
	m.enemy = t ? t : Leg_Nearest(self.origin + self.swing_dir * 200, 420);
	m.mi_home = turn;
	m.attack_finished = time + secs;
	m.think = Missile_Home;
	m.nextthink = time + 0.12;
}

// Launchers with a twist (powers.qc)
void Player_Twist(entity m, entity w)
{
	if (w.af_pow != PW_TRIPLE && w.af_pow != PW_HOMING)
		m.mi_mod = w.af_pow;
	if (w.af_pow == PW_BOUNCE)
		m.pw_a = 2;
}

// Is there something in it to fire?
float Found_Loaded(entity p, entity w)
{
	return w && ((w.it_base == ITEM_NAILGUN) ? p.qdc_nails : p.qdc_rockets) >= 1;
}

// The old shotgun. Everybody has one, it never runs dry and it takes up no room. It
// grows with the hero's own blows but stays far behind them: good for waking things up
// from a distance, finishing them off, and when the proper gun is empty.
#define SHOTGUN_PELLETS 6
#define SHOTGUN_SHARE 0.075        // of the hero's damage, for each pellet
#define SHOTGUN_FAR 400
void Player_Shotgun(vector org, vector d)
{
	float i;
	self.found_time = time + 0.95;
	sound(self, CHAN_WEAPON, "weapons/guncock.wav", 0.9, ATTN_NORM);
	self.effects = self.effects | EF_MUZZLEFLASH;
	for (i = 0; i < SHOTGUN_PELLETS; i++)
	{
		vector nd = normalize(d + [-d_y, d_x, 0] * ((i - (SHOTGUN_PELLETS - 1) / 2) * 0.05 + crandom() * 0.03) + [0, 0, crandom() * 0.02]);
		entity m = Missile_Fire(self, org, nd * (950 + random() * 100), "progs/qdc_slug.mdl", self.st_dmg * SHOTGUN_SHARE * (0.85 + random() * 0.3));
		Missile_Iron(m);
		m.effects = 0;
		m.scale = 0.5;
		m.mi_knock = 25;
		m.nextthink = time + SHOTGUN_FAR / 1000;
	}
}

.float found_said;
void Player_FireFound()
{
	entity w = Inv_Equipped(self, SLOT_FOUND);
	if (time < self.found_time || !self.qdc_class || Tavern_Forbids(self))
		return;
	float nails = (w.it_base == ITEM_NAILGUN), shotgun = !Found_Loaded(self, w);
	if (w && shotgun && time > self.found_said)
	{
		self.found_said = time + 25;
		centerprint(self, strcat(nails ? "Out of nails" : "Out of rockets", "\nThe old shotgun will have to do"));
	}
	Shroud_End(self);
	self.ambush = 0;
	vector at = self.cursor_trace_endpos;
	entity t = self.qdc_hover ? edict_num(self.qdc_hover) : world;
	if (t)
		at = (t.absmin + t.absmax) * 0.5;
	self.swing_dir = FlatDir(self.origin, at);
	self.angles_y = vectoyaw(self.swing_dir);
	self.found_face = time + 0.3;
	Hero_Swing(self, 4, (nails && !shotgun) ? 0.15 : 0.45);
	vector org = self.origin + '0 0 12' + self.swing_dir * 16;
	entity m;
	if (shotgun)
	{
		Player_Shotgun(org, (t || self.first_person) ? normalize(at - org) : self.swing_dir);
		return;
	}
	if (nails)
	{
		self.qdc_nails -= 1;
		self.found_time = time + NAILGUN_GAP;
		sound(self, CHAN_WEAPON, "weapons/rocket1i.wav", 0.8, ATTN_NORM);
		vector d = (t || self.first_person) ? normalize(at - org) : self.swing_dir;
		float three = (w.af_pow == PW_TRIPLE), k;
		for (k = three ? -1 : 0; k <= three; k++)
		{
			vector nd = normalize(d + [-d_y, d_x, 0] * k * 0.16 + randomvec() * 0.04);
			m = Missile_Fire(self, org, nd * 760, "progs/spike.mdl", three ? w.it_dmg * 0.6 : w.it_dmg);
			m.scale = 1.5;
			m.mi_fire = w.af_fire;
			m.mi_cold = w.af_cold;
			m.mi_pois = w.af_pois;
			if (w.af_pow == PW_HOMING)
			{
				m.velocity = nd * 560;
				Player_Seek(m, t, 0.45, 1.6);
			}
		}
		return;
	}
	self.qdc_rockets -= 1;
	float i, n = (w.af_pow == PW_TRIPLE || (w.it_leg && (self.st_leg & LP_TRIPLE))) ? 3 : 1;
	if (w.it_base == ITEM_GRENADES)
	{
		self.found_time = time + GRENADES_GAP;
		sound(self, CHAN_WEAPON, "weapons/grenade.wav", 1, ATTN_NORM);
		// Throw it no further than it can sensibly fly.
		float far = FlatDist(org, at);
		if (far > 460)
			at = org + self.swing_dir * 460 - '0 0 30';
		for (i = 0; i < n; i++)
		{
			vector to = i ? at + [crandom() * 130, crandom() * 130, 0] : at;
			float gdmg = (n > 1) ? w.it_dmg * 0.6 : w.it_dmg;
			if (w.af_pow == PW_HOMING)
			{
				m = Missile_Fire(self, org, FlatDir(org, to) * 400 + '0 0 40', "progs/grenade.mdl", gdmg);
				m.mi_splash = gdmg;
				m.mi_radius = 160;
				Player_Seek(m, t, 0.4, 2.2);
			}
			else
				m = Grenade_Lob(self, org, to, gdmg, 160, 1.5);
			Player_Twist(m, w);
			m.mi_fire = w.af_fire;
			m.mi_cold = w.af_cold + ((w.af_pow == PW_FROST) ? 14 : 0);
			m.mi_pois = w.af_pois;
		}
	}
	else
	{
		self.found_time = time + ROCKETS_GAP;
		sound(self, CHAN_WEAPON, "weapons/sgun1.wav", 1, ATTN_NORM);
		vector rd = (t || self.first_person) ? normalize(at - org) : self.swing_dir;
		for (i = 0; i < n; i++)
		{
			float ry = (vectoyaw(rd) + (i - (n - 1) / 2) * 13) * M_PI / 180;
			float rdmg = (n > 1) ? w.it_dmg * 0.6 : w.it_dmg;
			m = Missile_Fire(self, org, normalize([cos(ry), sin(ry), rd_z]) * 560, "progs/missile.mdl", rdmg);
			m.mi_splash = rdmg;
			m.mi_radius = 150;
			m.mi_heavy = TRUE;
			m.mi_knock = 300;
			if (w.af_pow == PW_HOMING)
			{
				m.velocity = m.velocity * 0.8;
				Player_Seek(m, t, 0.4, 2.4);
			}
			Player_Twist(m, w);
			m.mi_fire = w.af_fire;
			m.mi_cold = w.af_cold + ((w.af_pow == PW_FROST) ? 14 : 0);
			m.mi_pois = w.af_pois;
		}
	}
}

void Player_SwingHit()
{
	float heavy = self.swing_heavy;
	float reach = heavy ? self.st_reach + 16 : self.st_reach;
	// Half-angle of the arc, as a cosine: 0.42 is about 65 degrees each side
	// (a 130 degree arc); 0.09 is about 85 degrees each side.
	float arc = heavy ? 0.09 : 0.42;
	float hits = 0;
	float anycrit = FALSE;

	Hit_Elements(self.st_fire, self.st_cold, self.st_pois, heavy);
	entity e = findradius(self.origin, reach + 180);
	entity nxt;
	while (e)
	{
		nxt = e.chain;
		if (e != self && e.takedamage && e.classname != "player" && !e.mi_shoot)      // (nobody hits a mine with an axe)
		{
			// Measure to the nearest edge, so big things are easy to hit.
			vector np = BoxNearest(e, self.origin);
			vector d = FlatDir(self.origin, (FlatDist(np, self.origin) > 24) ? np : e.origin);
			float dist = FlatDist(self.origin, np);
			if (dist <= reach && d * self.swing_dir >= arc && Melee_Level(self, e))
			{
				float dmg = Player_RollDamage(heavy, autocvar_qdc_heavy_mult);
				if (last_crit)
					anycrit = TRUE;
				float prop = e.qdc_solidprop;
				T_Damage(e, self, dmg, d,
					heavy ? autocvar_qdc_heavy_knockback : autocvar_qdc_swing_knockback,
					heavy ? autocvar_qdc_hitstop_heavy : autocvar_qdc_hitstop,
					heavy || anycrit);
				hits++;
				// Life steal (the Hexblade's blood magic, and items).
				if (!prop)
					Leech(self, dmg);
			}
		}
		e = nxt;
	}

	Hit_Clear();
	if (heavy && self.st_explode)
		Explode(self.origin + self.swing_dir * 60, self, self.st_explode, 130, world);

	if (hits)
	{
		sound(self, CHAN_AUTO, heavy ? "player/axhit2.wav" : "player/axhit1.wav", 1, ATTN_NORM);
		if (anycrit || heavy)
			sound(self, CHAN_BODY, "zombie/z_hit.wav", 1, ATTN_NORM);
		// Tell this player's client to shake the camera.
		self.qdc_hitcount = self.qdc_hitcount + 1;
		self.qdc_hitpow = heavy ? 1 : (anycrit ? 0.7 : 0.35);
		self.qdc_hitpow = min(1, self.qdc_hitpow + (hits - 1) * 0.1);
	}
}

// ---------------------------------------------------------------------------
// Taking damage
// ---------------------------------------------------------------------------

void Player_Pain(entity attacker, float damage)
{
	self.last_hurt = time;
	if (time < self.pain_finished)
		return;
	self.pain_finished = time + 0.5;
	float r = random();
	if (r < 0.33)
		sound(self, CHAN_VOICE, "player/pain1.wav", 1, ATTN_NORM);
	else if (r < 0.66)
		sound(self, CHAN_VOICE, "player/pain2.wav", 1, ATTN_NORM);
	else
		sound(self, CHAN_VOICE, "player/pain3.wav", 1, ATTN_NORM);
	// Shake our own camera a little when we get hit.
	self.qdc_hitcount = self.qdc_hitcount + 1;
	self.qdc_hitpow = 0.3;
	if (time >= self.attack_finished)
		self.pain_anim_end = time + 0.3;
}

void Player_Die(entity attacker, float overkill, float heavy)
{
	self.deadflag = DEAD_DYING;
	self.dr_kind = 0;               // that sobers anybody up
	self.takedamage = DAMAGE_NO;
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_TOSS;
	self.death_time = time;
	self.respawn_time = time + autocvar_qdc_respawn_delay;
	self.swing_hit_time = 0;
	self.qdc_hover = 0;
	self.pick_target = world;
	self.beast_until = self.carving = 0;
	self.stamina = self.stam_max;
	self.winded = FALSE;
	Fx_Clear(self);

	if (overkill >= autocvar_qdc_gib_overkill)
	{
		// Burst, but keep the player entity: only the look changes.
		vector dir = FlatDir(attacker.origin, self.origin);
		float i;
		sound(self, CHAN_VOICE, "player/udeath.wav", 1, ATTN_NORM);
		Blood_Spray(self.origin, dir, 40);
		Gore_Set(self, "soldier", BLOOD_RED);
		for (i = 0; i < autocvar_qdc_gib_count; i++)
			Gib_Piece(self, i, self.origin, dir, 400);
		setmodel(self, "progs/h_player.mdl");
		setsize(self, VEC_HULL_MIN, VEC_HULL_MAX);
		self.frame = 0;
		self.deadflag = DEAD_DEAD;
	}
	else
	{
		sound(self, CHAN_VOICE, (random() < 0.5) ? "player/death1.wav" : "player/death2.wav", 1, ATTN_NORM);
	}
	// Death costs a quarter of your gold and one of the team's lives.
	self.qdc_gold -= floor(self.qdc_gold * 0.25);
	if (!level_ending)
		Nem_Killed(self, attacker);
	Team_LoseLife();
}

// ---------------------------------------------------------------------------
// Per-frame player logic
// ---------------------------------------------------------------------------

// Nothing else under the cursor: the door of a house? on: where on the ground the cursor is,
// or in first person what the hero looks at. 3 = it hangs on the east side, 4 = on the west.
float HouseDoor_Far(entity d, vector o);       // homes.qc
void Player_HoverDoor(vector on, float far)
{
	entity e;
	float d;
	for (e = find(world, classname, "housedoor"); e; e = find(e, classname, "housedoor"))
	{
		if (vlen(e.origin - self.origin) > 1200)
			continue;
		vector o = on;
		// The cursor may be high on the door, which is over the ground some way behind it.
		if (!self.first_person && self.origin_y < e.origin_y)
			o_y -= bound(0, on_y - e.origin_y, 50);
		d = HouseDoor_Far(e, o);
		if (d < (e.hd_open ? min(far, 12) : far))
		{
			far = d;
			self.qdc_hover = num_for_edict(e);
			self.qdc_hoveropen = (e.count > 0) ? 3 : 4;
		}
	}
}

// First person: the enemy nearest the middle of the view. Things right in front
// of you need less aiming, so a swing goes where you meant it to.
void Player_HoverFirst()
{
	vector eye = self.origin + self.view_ofs, look = Player_Look();
	entity best = world, e;
	float bests = 1;
	for (e = findradius(eye, 1500); e; e = e.chain)
	{
		if (!e.clickable || e.health <= 0 || (e.mi_shoot && !self.qdc_rangedstat))
			continue;
		float along = (e.origin - eye) * look;
		vector on = BoxNearest(e, eye + look * max(0, along));
		along = (on - eye) * look;
		if (along < -10)
			continue;
		float off = vlen(on - eye - look * along);
		float s = off / ((along < 110) ? 44 : 12 + along * 0.03) + along / 4000 + (e.qdc_solidprop ? 0.3 : 0);
		if (s >= bests || off > 60)
			continue;
		if (!CanSee(eye, e))
			continue;
		best = e;
		bests = s;
	}
	self.qdc_hover = best ? num_for_edict(best) : 0;
	self.qdc_hoveropen = (best && best.classname == "chest");
	self.qdc_lockrad = 0;
	if (!best)
		for (e = findradius(eye, 170); e; e = e.chain)
			if (e.classname == "townsfolk" && normalize(e.origin + '0 0 10' - eye) * look > 0.95)
			{
				self.qdc_hover = num_for_edict(e);
				self.qdc_hoveropen = 2;
				return;
			}
	if (!best)
		for (e = find(world, classname, "housedoor"); e; e = find(e, classname, "housedoor"))
		{
			// where the look crosses the line it hangs on
			float cross = (look_y != 0) ? (e.origin_y - eye_y) / look_y : -1;
			if (cross > 0 && cross < 140)
				Player_HoverDoor(eye + look * cross, 8);
		}
	if (best)
		self.cursor_trace_endpos = best.origin;
}

// Which living enemy is under (or near) the cursor? Snaps to the closest one
// within reach of the cursor so clicks in a crowd land where you meant.
void Player_UpdateHover()
{
	if (self.first_person)
	{
		Player_HoverFirst();
		return;
	}
	vector p = self.cursor_trace_endpos;
	entity best = world;
	float bestd = 52, d;
	entity e = findradius(p, 220);
	while (e)
	{
		if (e.clickable && e.health > 0 && !(e.mi_shoot && !self.qdc_rangedstat) && fabs(e.absmin_z - p_z) < 110)
		{
			d = FlatDist(BoxNearest(e, p), p);
			if (e.classname == "chest") d += 12;       // (the cursor is often on its lid, not at its foot)
			else d += (e.classname == "handle") ? 10 : e.qdc_solidprop ? 40 : 0;   // prefer monsters over crates (handle: a loose panel, classic.qc)
			if (d < bestd)
			{
				best = e;
				bestd = d;
			}
		}
		e = e.chain;
	}
	self.qdc_hover = best ? num_for_edict(best) : 0;
	self.qdc_hoveropen = (best && best.classname == "chest");
	if (!best)
	{
		// Nothing to fight or to open: somebody to talk to? The cursor may be on their
		// head, which from up here is over the ground some way behind them.
		bestd = 28;
		for (e = findradius(p, 110); e; e = e.chain)
			if (e.classname == "townsfolk")
			{
				d = FlatDist(e.origin + [0, bound(0, p_y - e.origin_y, 44), 0], p);
				if (d < bestd)
				{
					bestd = d;
					self.qdc_hover = num_for_edict(e);
					self.qdc_hoveropen = 2;
				}
			}
		if (!self.qdc_hover)
			Player_HoverDoor(p, 24);
	}
	if (autocvar_qdc_debug && time > self.debug_time) { self.debug_time = time + 0.5; dprint("cursor ", vtos(p), " org ", vtos(self.origin)); dprint(" hover ", ftos(self.qdc_hover), " lock ", ftos(num_for_edict(self.cursor_trace_ent)), "\n"); }

	// Tell the client when its locked target has died, so it stops chasing.
	entity t = self.cursor_trace_ent;
	entity big = t ? t : best;
	self.qdc_lockrad = big ? max(0, big.maxs_x - 4) : 0;
	if (t && (!t.clickable || t.health <= 0))
		self.qdc_lockdead = num_for_edict(t);
}

void Player_Respawn();
void ImpulseCommands();
void Player_CheckHazard();

#ifdef TOWER_TEST
void Pilot_Frame(entity p);
void Pilot_Walk(entity p);
#endif

void PlayerPreThink()
{
	if (place_num == PLACE_TITLE)
		return;
	if (self.impulse)
		ImpulseCommands();

#ifdef TOWER_TEST
	if (self.deadflag)
		Pilot_Frame(self);
#endif
	if (self.deadflag)
	{
		if (self.down_until && self.raise_at == '0 0 0')
			return;                 // waiting for a friend
		if (time >= self.respawn_time)
			Player_Respawn();
		return;
	}

#ifdef TOWER_TEST
	Pilot_Frame(self);
#endif
	Skill_Frame(self);
	Graft_Frame(self);
	Drink_Frame(self);
	Player_UpdateHover();
	Player_UpdateTarget();
	Player_CheckPick();
	if (self.inv_more && !isbackbuffered(self))
		Inv_Send(self);
	if (self.st_leg)
		Leg_Frame();
	Set_Frame();
	if (self.st_rune || self.st_set || self.owed)
		Rune_Frame();

	if (self.combo && time - self.last_swing > COMBO_WINDOW)
	{
		self.combo = 0;
		self.qdc_combo = 0;
	}

	// The client presses "attack" (button0) only when it wants a swing.
	// A click during a swing isn't lost: it becomes the next one.
	if (self.button0 && !self.swing_held)
		self.swing_want = time + 0.6;
	self.swing_held = self.button0;
	if (Dazed(self))
	{
		Daze_Frame(self);
		Player_CheckHazard();
		return;
	}
	if ((self.button0 || time < self.swing_want) && time >= self.attack_finished && time >= self.hitstop_until)
	{
		self.swing_want = 0;
		Player_StartSwing();
	}
	if (self.fire2 && time >= self.hitstop_until)
		Player_FireFound();

	Player_CheckHazard();
}

float In_Town(vector o);
void PlayerPostThink()
{
	if (place_num == PLACE_TITLE)
		return;
	// The music changes outside the walls (csqc/music.qc). 1 in town, 2 out.
	if (self.qdc_invillage && self.last_wall != floor(time * 2))
	{
		self.last_wall = floor(time * 2);
		self.qdc_invillage = In_Town(self.origin) ? 1 : 2;
	}
	Flash_Update(self);
	if (self.sheet_open && time > self.sheet_next)
		Sheet_Send(self);

	if (self.deadflag)
	{
		self.frame = HS_DEAD;
		if (self.deadflag == DEAD_DYING && time > self.death_time + 1)
			self.deadflag = DEAD_DEAD;
		return;
	}

	// Frozen by hit stop: hold the current pose.
	if (time < self.hitstop_until)
	{
		self.frame = HS_FROZEN;
		return;
	}

	if (self.swing_hit_time && time >= self.swing_hit_time)
	{
		self.swing_hit_time = 0;
		Player_AttackHit();
	}

	// Slow regeneration so a test session keeps going.
	if (time - self.last_hurt > 6 && self.health < self.max_health && !Has_Part(self, PT_FURNACE))
	{
		self.regen_accum = self.regen_accum + autocvar_qdc_regen * frametime;
		if (self.regen_accum >= 1)
		{
			self.health = min(self.max_health, self.health + floor(self.regen_accum));
			self.regen_accum = self.regen_accum - floor(self.regen_accum);
		}
	}

	if (time < self.attack_finished || time < self.found_face)
		self.angles_y = vectoyaw(self.swing_dir);
	if (self.dash_until)
		self.frame = HS_DASH;
	else if (self.rope_on || (!(self.flags & FL_ONGROUND) && fabs(self.velocity_z) > 60))
		self.frame = HS_AIR;
	else if (time < self.pain_anim_end)
		self.frame = HS_PAIN;
	else
		self.frame = HS_OK;
}

// Running costs breath: a lot of it with something after you, less without,
// none in the town. Run until it is all gone and you walk until a third is back.
void Player_Stamina(float dt)
{
	float want = vlen([input_movevalues_x, input_movevalues_y, 0]), walk = max(1, self.qdc_movespeed);
	if (want > 0)
		self.walk_at = time;
	float running = (want > walk * 1.25);
	if (!autocvar_qdc_stamina || self.stam_max <= 0)
	{
		self.qdc_stamstat = 1;
		return;
	}
	if (time > self.stam_look)
	{
		entity e;
		self.stam_look = time + 0.5;
		self.stam_fight = (time < self.last_hurt + 4);
		for (e = findentity(world, enemy, self); e && !self.stam_fight; e = findentity(e, enemy, self))
			if (e.classname == "enemy" && e.health > 0 && vlen(e.origin - self.origin) < 800)
				self.stam_fight = TRUE;
	}
	if (running && self.winded)
	{
		input_movevalues = input_movevalues * (walk / want);
		running = FALSE;
	}
	if (running && vlen([self.velocity_x, self.velocity_y, 0]) > 50)
	{
		if (self.qdc_invillage != 1 && time > self.beast_until)
			self.stamina -= dt * (self.stam_fight ? 1 : 0.4);
		self.stam_rest = time + 0.6;
		if (self.stamina <= 0)
		{
			self.stamina = 0;
			self.winded = TRUE;
			self.stam_rest = time + 1.1;
			sound(self, CHAN_VOICE, "player/plyrjmp8.wav", 0.5, ATTN_NORM);
		}
	}
	else if (time > self.stam_rest)
		self.stamina = min(self.stam_max, self.stamina + dt * self.stam_max / ((vlen(self.velocity) < 40) ? 3.2 : 5));
	if (self.winded && self.stamina > self.stam_max * 0.34)
		self.winded = FALSE;
	float f = floor(self.stamina / self.stam_max * 100 + 0.5) / 100;
	self.qdc_stamstat = self.winded ? -f - 0.001 : f;
}

void Leave_Sign();           // leave.qc
// Defining this tells FTE to use QuakeWorld-style player movement, which the
// client can predict. That keeps movement smooth when playing online.
void SV_RunClientCommand()
{
	if (place_num == PLACE_TITLE)
		return;
	Leave_Sign();
	// Remember the attack button for PlayerPreThink.
	self.button0 = input_buttons & 1;
	self.fire2 = input_buttons & 4;
	self.first_person = (input_buttons & 8) != 0;
	if (time < self.daze_until)
	{
		input_movevalues = '0 0 0';
		input_buttons -= input_buttons & 2;
	}
	if (self.health > 0)
		Player_Stamina(input_timelength);
	if (Rope_Rides(self, input_buttons))
		return;
	float grounded = self.flags & FL_ONGROUND;
#ifdef TOWER_TEST
	Pilot_Walk(self);
#endif
	runstandardplayerphysics(self);

	// Jumping while you move always carries you the full distance, even from
	// a standing start: Quake's own run-up is too fiddly seen from above.
	if (grounded && (input_buttons & 2) && self.velocity_z > 100 && (input_movevalues_x || input_movevalues_y))
	{
		makevectors([0, input_angles_y, 0]);
		float jz = self.velocity_z;
		vector wish = v_forward * input_movevalues_x + v_right * input_movevalues_y;
		self.velocity = normalize(wish) * max(155, self.st_move, vlen(wish));
		self.velocity_z = jz;
	}
	if (self.gr_pack && self.velocity_z < -130 && !grounded && Has_Part(self, PT_WINGS))
		self.velocity_z = -130;
}
