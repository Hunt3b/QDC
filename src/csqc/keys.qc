// keys.qc
// Which key does what. Everything can be given another key, or a second one, in the
// settings (O, "Keys"). The choices are kept with the other settings.
//
// The server writes $medkit$, $skills$ and so on in what it says; Key_Words puts the
// player's own key there.

enum { ACT_NONE, ACT_UP, ACT_DOWN, ACT_LEFT, ACT_RIGHT, ACT_JUMP, ACT_SPRINT, ACT_STAND, ACT_FIRE,
	ACT_MEDKIT, ACT_AB1, ACT_AB2, ACT_AB3, ACT_AB4,
	ACT_CARVE, ACT_SEW, ACT_ASK, ACT_NAMES, ACT_GIVEKIT, ACT_GIVEAMMO,
	ACT_INV, ACT_SHEET, ACT_SKILLS, ACT_SETTINGS, ACT_BIGMAP, ACT_MINIMAP,
	ACT_ZOOMIN, ACT_ZOOMOUT, ACT_FIRST, ACT_HELP, ACT_TURN, ACT_WORLD, ACT_GO, ACT_STAY, ACT_COUNT };

float key_one[ACT_COUNT], key_two[ACT_COUNT];

string Act_Name(float a)
{
	switch (a)
	{
	case ACT_UP: return "Walk up";
	case ACT_DOWN: return "Walk down";
	case ACT_LEFT: return "Walk left";
	case ACT_RIGHT: return "Walk right";
	case ACT_JUMP: return "Jump";
	case ACT_SPRINT: return "Sprint (hold)";
	case ACT_STAND: return "Stand and attack (hold)";
	case ACT_FIRE: return "Fire your gun";
	case ACT_MEDKIT: return "Use a medkit";
	case ACT_AB1: return "First ability";
	case ACT_AB2: return "Second ability";
	case ACT_AB3: return "Third ability";
	case ACT_AB4: return "Fourth ability";
	case ACT_CARVE: return "Cut a part off (hold)";
	case ACT_SEW: return "Sew it in a weapon (hold)";
	case ACT_ASK: return "Talk to somebody";
	case ACT_NAMES: return "Show item names (hold)";
	case ACT_GIVEKIT: return "Drop a medkit";
	case ACT_GIVEAMMO: return "Drop ammunition";
	case ACT_INV: return "Inventory";
	case ACT_SHEET: return "Character";
	case ACT_SKILLS: return "Skills";
	case ACT_SETTINGS: return "Settings";
	case ACT_BIGMAP: return "Big map";
	case ACT_MINIMAP: return "Small map on or off";
	case ACT_ZOOMIN: return "Look closer";
	case ACT_ZOOMOUT: return "Look from further off";
	case ACT_FIRST: return "First person on or off";
	case ACT_HELP: return "Help text on or off";
	case ACT_TURN: return "Turn the camera (Quake's level)";
	case ACT_WORLD: return "Map of the country";
	case ACT_GO: return "Leave the map, or ready";
	case ACT_STAY: return "Not yet";
	}
	return "";
}

// What it is called in the settings file, and between $ signs
string Act_Word(float a)
{
	switch (a)
	{
	case ACT_UP: return "up";
	case ACT_DOWN: return "down";
	case ACT_LEFT: return "left";
	case ACT_RIGHT: return "right";
	case ACT_JUMP: return "jump";
	case ACT_SPRINT: return "sprint";
	case ACT_STAND: return "stand";
	case ACT_FIRE: return "fire";
	case ACT_MEDKIT: return "medkit";
	case ACT_AB1: return "ability1";
	case ACT_AB2: return "ability2";
	case ACT_AB3: return "ability3";
	case ACT_AB4: return "ability4";
	case ACT_CARVE: return "carve";
	case ACT_SEW: return "sew";
	case ACT_ASK: return "ask";
	case ACT_NAMES: return "names";
	case ACT_GIVEKIT: return "givekit";
	case ACT_GIVEAMMO: return "giveammo";
	case ACT_INV: return "inventory";
	case ACT_SHEET: return "character";
	case ACT_SKILLS: return "skills";
	case ACT_SETTINGS: return "settings";
	case ACT_BIGMAP: return "bigmap";
	case ACT_MINIMAP: return "minimap";
	case ACT_ZOOMIN: return "zoomin";
	case ACT_ZOOMOUT: return "zoomout";
	case ACT_FIRST: return "firstperson";
	case ACT_HELP: return "help";
	case ACT_TURN: return "turn";
	case ACT_WORLD: return "world";
	case ACT_GO: return "go";
	case ACT_STAY: return "notyet";
	}
	return "";
}

// Walking and jumping stay with the engine, so that they feel as they always did.
string Act_Engine(float a)
{
	switch (a)
	{
	case ACT_UP: return "+forward";
	case ACT_DOWN: return "+back";
	case ACT_LEFT: return "+moveleft";
	case ACT_RIGHT: return "+moveright";
	case ACT_JUMP: return "+jump";
	}
	return "";
}

void Key_Put(float a, float one, float two)
{
	float i;
	string cmd = Act_Engine(a);
	if (cmd != "")
	{
		for (i = 0; i < 2; i++)
		{
			float old = i ? key_two[a] : key_one[a];
			if (old && old != one && old != two)
				localcmd(strcat("unbind ", keynumtostring(old), "\n"));
		}
		if (one) localcmd(strcat("bind ", keynumtostring(one), " ", cmd, "\n"));
		if (two) localcmd(strcat("bind ", keynumtostring(two), " ", cmd, "\n"));
	}
	key_one[a] = one;
	key_two[a] = two;
}

void Keys_Default()
{
	Key_Put(ACT_UP, 'w', 0);
	Key_Put(ACT_DOWN, 's', 0);
	Key_Put(ACT_LEFT, 'a', 0);
	Key_Put(ACT_RIGHT, 'd', 0);
	Key_Put(ACT_JUMP, K_SPACE, 0);
	Key_Put(ACT_SPRINT, K_LSHIFT, K_RSHIFT);
	Key_Put(ACT_STAND, K_LCTRL, K_RCTRL);
	Key_Put(ACT_FIRE, K_MOUSE2, 0);
	Key_Put(ACT_MEDKIT, 'q', '1');
	Key_Put(ACT_AB1, 'e', '2');
	Key_Put(ACT_AB2, 'r', '3');
	Key_Put(ACT_AB3, 'f', '4');
	Key_Put(ACT_AB4, 't', '5');
	Key_Put(ACT_CARVE, 'g', 0);
	Key_Put(ACT_SEW, 'h', 0);
	Key_Put(ACT_ASK, 'x', 0);
	Key_Put(ACT_NAMES, K_LALT, K_RALT);
	Key_Put(ACT_GIVEKIT, 0, 0);
	Key_Put(ACT_GIVEAMMO, 0, 0);
	Key_Put(ACT_INV, 'i', K_TAB);
	Key_Put(ACT_SHEET, 'c', 0);
	Key_Put(ACT_SKILLS, 'k', 0);
	Key_Put(ACT_SETTINGS, 'o', 0);
	Key_Put(ACT_BIGMAP, 'm', 0);
	Key_Put(ACT_MINIMAP, 'n', 0);
	Key_Put(ACT_ZOOMIN, K_MWHEELUP, 0);
	Key_Put(ACT_ZOOMOUT, K_MWHEELDOWN, 0);
	Key_Put(ACT_FIRST, 'v', 0);
	Key_Put(ACT_HELP, K_F1, 0);
	Key_Put(ACT_TURN, 'b', 0);
	Key_Put(ACT_WORLD, 'j', 0);
	Key_Put(ACT_GO, 'y', 0);
	Key_Put(ACT_STAY, 'u', 0);
}

float Key_Act(float k)
{
	float a;
	if (k >= 'A' && k <= 'Z')
		k += 32;
	for (a = 1; a < ACT_COUNT; a++)
		if (k && (key_one[a] == k || key_two[a] == k))
			return a;
	return ACT_NONE;
}

// Give a key to something. Whatever had it before goes without.
void Key_Assign(float a, float second, float k)
{
	float o = Key_Act(k);
	if (k >= 'A' && k <= 'Z')
		k += 32;
	if (o)
		Key_Put(o, (key_one[o] == k) ? 0 : key_one[o], (key_two[o] == k) ? 0 : key_two[o]);
	Key_Put(a, second ? key_one[a] : k, second ? k : key_two[a]);
}

string Key_Name(float k)
{
	if (!k)
		return "";
	switch (k)
	{
	case K_MOUSE1: return "Left click";
	case K_MOUSE2: return "Right click";
	case K_MOUSE3: return "Middle click";
	case K_MWHEELUP: return "Wheel up";
	case K_MWHEELDOWN: return "Wheel down";
	case K_SPACE: return "Space";
	case K_TAB: return "Tab";
	case K_LSHIFT: return "Shift";
	case K_RSHIFT: return "Right Shift";
	case K_LCTRL: return "Ctrl";
	case K_RCTRL: return "Right Ctrl";
	case K_LALT: return "Alt";
	case K_RALT: return "Right Alt";
	}
	return strtoupper(keynumtostring(k));
}

// The key to name when we tell somebody how to do a thing
string Key_For(float a)
{
	if (key_one[a] || key_two[a])
		return Key_Name(key_one[a] ? key_one[a] : key_two[a]);
	return "(no key)";
}

// The same for the small wells on the bar
string Key_Short(float a)
{
	float k = key_one[a] ? key_one[a] : key_two[a];
	if (k == K_MOUSE1) return "LMB";
	if (k == K_MOUSE2) return "RMB";
	if (k == K_MOUSE3) return "MMB";
	return strtoupper(Key_Name(k));
}

string Key_Words(string s)
{
	float a;
	if (strstrofs(s, "$") < 0)
		return s;
	for (a = 1; a < ACT_COUNT; a++)
		s = strreplace(strcat("$", Act_Word(a), "$"), Key_For(a), s);
	return s;
}
