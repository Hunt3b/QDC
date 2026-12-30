// leave.qc
// Leaving a map takes everybody along, so it is asked first. Whoever stands at a way out
// presses a key (src/csqc/leave.qc shows which). On their own they are off at once. In a
// team the others are asked, and it waits for them while they are busy: looting, sewing,
// whatever it is. Somebody who hasn't touched anything for LEAVE_AWAY seconds, or whose
// line has gone dead, holds nobody up: a short countdown runs, and any sign of them stops it.
//
// A way out calls Leave_At or Leave_Offer from its think for as long as somebody is there,
// and says what to do when it is time. That is called with self = the way out, and
// leave_by = the hero who asked. Nothing else should call Level_Goto for a hero who walks
// into something.

#define LEAVE_AWAY 30        // seconds without a sign of them
#define LEAVE_COUNT 10       // and the warning they get
#define LEAVE_FAR 320        // how far from there whoever asked may go

#define SAY_NOTHING 0        // what they have answered (csqc/leave.qc has these too)
#define SAY_READY 1
#define SAY_NOTYET 2

.entity lv_door;             // the way out this hero stands at
.float lv_seen, lv_frame;    // ... and when it last said so
.string lv_title, lv_more;   // ... where it goes, and what else there is to say about it
.void() lv_func;
.float lv_say;               // SAY_*
.float lv_active;            // the last sign of life
.vector lv_ang, lv_cur;
.string lv_told;             // what their screen says now

entity leave_door, leave_by;    // what the team is being asked, and by whom
vector leave_spot;
string leave_title;
var void() leave_func;
float leave_boss, leave_due, leave_next, leave_frames;

void Evt_Begin(float type);
void Evt_End(entity p);

// From SV_RunClientCommand
void Leave_Sign()
{
	if (input_movevalues != '0 0 0' || (input_buttons & 7) || input_angles != self.lv_ang || input_cursor_screen != self.lv_cur)
		self.lv_active = time;
	self.lv_ang = input_angles;
	self.lv_cur = input_cursor_screen;
}

// (by the clock, or by frames: after a hitch it may be a second later, and the press still counts)
float Leave_Offered(entity p) { return p.lv_door && (time < p.lv_seen + 0.35 || leave_frames <= p.lv_frame + 2) && p.health > 0; }

// This hero stands at self and could leave through it
void Leave_Offer(entity p, string title, string more, void() func)
{
	if (!p.qdc_class)
		return;
	if (p.lv_door != self || p.lv_title != title || p.lv_more != more)
	{
		if (p.lv_title) strunzone(p.lv_title);
		if (p.lv_more) strunzone(p.lv_more);
		p.lv_title = strzone(title);
		p.lv_more = strzone(more);
	}
	p.lv_door = self;
	p.lv_func = func;
	p.lv_seen = time;
	p.lv_frame = leave_frames;
}

// Everybody within r of self
void Leave_At(float r, string title, string more, void() func)
{
	entity p;
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		if (p.health > 0 && FlatDist(p.origin, self.origin) < r && fabs(p.origin_z - self.origin_z) < 110)
			Leave_Offer(p, title, more, func);
}

void Leave_Clear()
{
	leave_door = world;
	leave_due = 0;
}

void Leave_Off(string why)
{
	Leave_Clear();
	bprint(why, "\n");
}

float Leave_Away(entity p) { return time > p.lv_active + LEAVE_AWAY; }

// Is the team still waiting for this one?
float Leave_Holds(entity p) { return p != leave_by && p.qdc_class && p.lv_say != SAY_READY; }

void Leave_Go()
{
	entity oself = self;
	void() func = leave_func;
	self = leave_door;
	Leave_Clear();
	func();
	self = oself;
}

// The key, or the button on the screen: cmd qdc_leave 1 or 0
void Leave_Command(entity p, float yes)
{
	entity q;
	p.lv_active = time;
	leave_next = 0;
	if (level_ending || !p.qdc_class)
		return;
	if (leave_door)
	{
		if (p != leave_by)
			p.lv_say = yes ? SAY_READY : SAY_NOTYET;
		else if (!yes)
			Leave_Off(strcat(p.netname, " called it off"));
		return;
	}
	if (!yes || !Leave_Offered(p))
		return;
	leave_door = p.lv_door;
	leave_func = p.lv_func;
	leave_by = p;
	leave_spot = p.origin;
	leave_boss = (boss != world);
	leave_due = 0;
	if (leave_title)
		strunzone(leave_title);
	leave_title = strzone(p.lv_title);
	for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
		q.lv_say = SAY_NOTHING;
}

void Leave_Forget(entity p)
{
	p.lv_door = world;
	p.lv_told = "";
	p.lv_say = SAY_NOTHING;
	p.lv_active = time;
}

// From ClientDisconnect
void Leave_Gone(entity p)
{
	if (leave_door && leave_by == p)
		Leave_Clear();
	Leave_Forget(p);
}

void Leave_Tell(entity p)
{
	entity q;
	float mode = LEAVE_NONE, n = 0, secs = 0;
	string title = "", more = "", s;
	if (level_ending)
		;
	else if (leave_door)
	{
		mode = (p == leave_by) ? LEAVE_MINE : (p.lv_say == SAY_READY) ? LEAVE_READY : (p.lv_say == SAY_NOTYET) ? LEAVE_NOTYET : LEAVE_ASKED;
		title = leave_title;
		if (!p.qdc_class)
			mode = LEAVE_NONE;
	}
	else if (Leave_Offered(p))
	{
		mode = LEAVE_HERE;
		title = p.lv_title;
		more = p.lv_more;
	}
	// Whom it waits for: which hero, and 1 = said not yet, 2 = no sign of them
	string who = "";
	if (mode > LEAVE_HERE)
	{
		if (leave_due)
			secs = max(1, ceil(leave_due - time));
		for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
			if (Leave_Holds(q))
			{
				n++;
				who = strcat(who, sprintf("%g %g ", num_for_edict(q), Leave_Away(q) ? 2 : (q.lv_say == SAY_NOTYET)));
			}
	}
	else if (mode)
		for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
			if (q != p && q.qdc_class)
				n++;                  // only how many will be asked
	s = mode ? strcat(sprintf("%g %g %g ", mode, secs, n), who, title, "|", more) : "";
	if (s == p.lv_told)
		return;
	if (p.lv_told)
		strunzone(p.lv_told);
	p.lv_told = strzone(s);
	Evt_Begin(EVT_LEAVE);
	WriteByte(MSG_MULTICAST, mode);
	if (mode)
	{
		WriteString(MSG_MULTICAST, title);
		WriteString(MSG_MULTICAST, more);
		WriteByte(MSG_MULTICAST, num_for_edict(leave_door ? leave_by : p));
		WriteByte(MSG_MULTICAST, secs);
		WriteByte(MSG_MULTICAST, n);
		if (mode > LEAVE_HERE)
			for (q = find(world, classname, "player"); q; q = find(q, classname, "player"))
				if (Leave_Holds(q))
				{
					WriteByte(MSG_MULTICAST, num_for_edict(q));
					WriteByte(MSG_MULTICAST, Leave_Away(q) ? 2 : (q.lv_say == SAY_NOTYET));
				}
	}
	Evt_End(p);
}

// From StartFrame
void Leave_Frame()
{
	entity p;
	float holds = 0, busy = 0;
	leave_frames++;
	if (time < leave_next)
		return;
	leave_next = time + 0.1;
	if (level_ending)
		Leave_Clear();
	if (leave_door)
	{
		if (leave_by.classname != "player")
			Leave_Clear();
		else if (boss && !leave_boss)
			Leave_Off("It will not let you go");
		else if (vlen(leave_by.origin - leave_spot) > LEAVE_FAR)
			Leave_Off(strcat(leave_by.netname, " has left the way out"));
	}
	if (leave_door)
	{
		for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
			if (Leave_Holds(p))
			{
				holds++;
				if (!Leave_Away(p))
					busy++;
			}
		if (busy)
			leave_due = 0;
		else if (holds && !leave_due)
			leave_due = time + LEAVE_COUNT;
		if (!holds || (leave_due && time >= leave_due))
			Leave_Go();
	}
	for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
		Leave_Tell(p);
}
