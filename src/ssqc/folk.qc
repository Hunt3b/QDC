// folk.qc
// The people of Skarhold, on the mountain, and of Emberley, under the castle:
// who they are and what they say of their own accord. How they stand, walk and
// talk is town.qc; what they answer when they are asked is src/csqc/lore.qc.

#define FOLK_JARL 12
#define FOLK_CARVER 13
#define FOLK_SKALD 14
#define FOLK_HUNTER 15
#define FOLK_SURVIVOR 16
#define FOLK_ALDITH 17
#define FOLK_SHEPHERD 18
#define FOLK_PRIEST 19
#define FOLK_SMITH 20
#define FOLK_SQUIRE 21
#define FOLK_PRIOR 25         // the Priory of Saint Hush: clints.qc
#define FOLK_CUDDY 26
#define FOLK_TOBIT 27
#define FOLK_LULL 28
#define FOLK_WREN 29
#define FOLK_BROTHER 30       // any of the others
#define FOLK_TIDE 35            // (Lastwater: pans.qc)
#define FOLK_ARCHER 22          // (in no town: alatreon.qc)
#define FOLK_PRINCE 23          // (nor is he: prince.qc)

string North_Name(float k)
{
	switch (k)
	{
	case FOLK_JARL: return "Hild Nine-Finger";
	case FOLK_CARVER: return "Blind Orm";
	case FOLK_SKALD: return "Yrsa, the Skald";
	case FOLK_HUNTER: return "Ketil One-Arm";
	case FOLK_SURVIVOR: return "Private Dahl";
	case FOLK_MAID: return "Shieldmaiden";
	case FOLK_GUARD: return "Gate-Warden";
	}
	return "Hearth-Man";
}

string Ash_Name(float k)
{
	switch (k)
	{
	case FOLK_ALDITH: return "Reeve Aldith";
	case FOLK_SHEPHERD: return "Wystan, a Shepherd";
	case FOLK_PRIEST: return "Father Odo";
	case FOLK_SMITH: return "Joan, the Smith";
	case FOLK_SQUIRE: return "Piers, a Squire";
	case FOLK_MAID: return "Goodwife";
	case FOLK_MONK: return "Lay Brother";
	case FOLK_GUARD: return "Bucket-Man";
	}
	return "Farmhand";
}

string North_Line(float k, float n)
{
	float dead = deeds & DEED_FATHER;
	if (k == FOLK_JARL)
	{
		if (dead)
			switch (n % 4)
			{
			case 0: return "The mountain was quiet last night. I sat up for it. I had not known how much of the wind was him.";
			case 1: return "You will be sung about. Yrsa has a tune already. You may not care for your part.";
			case 2: return "Someone made him what he was. A thing like that does not put a strap on its own leg.";
			default: return "Eat. Drink. Nobody who killed the Hoar-Father pays for ale in this hall. The axes are still full price.";
			}
		switch (n % 6)
		{
		case 0: return "You came up through the fields. You are not wearing nearly enough.";
		case 1: return "I am Hild. This is Skarhold: nine roofs, one hall, and a fire that has not gone out in my lifetime.";
		case 2: return "The path goes north from the back gate. The cave is where the path stops. So does everybody.";
		case 3: return "When the wind drops all at once, get beside a fire. That is not calm. That is it breathing in.";
		case 4: return "Fourteen went up in green, with lamps. We sold them axes. We would have sold them sense, but they had not brought any money for it.";
		}
		return "Buy something with a rune in it. Iron only cuts. A rune means it.";
	}
	if (k == FOLK_CARVER)
		switch (n % 6)
		{
		case 0: return "You have a heavy tread, and something that hums at your belt. Come round where I can hear you.";
		case 1: return "I cut them by feel. The stone tells you when it is wrong. It goes cold.";
		case 2: return "Two of the same rune on one body is only shouting. Wear two that have something to say to each other.";
		case 3: return "There is one rune I was taught and do not cut. It is a hand, open, held out flat. Things come to it.";
		case 4: return "I was not always blind. I looked up at the wrong bird.";
		default: return "Do not lean on that stone, please. It is in the middle of a word.";
		}
	if (k == FOLK_SKALD)
	{
		if (dead && n % 2)
			return "Then came the strangers, and none asked their name. No. Then came the strangers, and good was their aim. No. I'll get it.";
		switch (n % 6)
		{
		case 0: return "Stand in the light a moment. I want to get the nose right, for the song.";
		case 1: return "There's a verse about you already. It ends badly, but I can change that if you do.";
		case 2: return "The old songs call him the Hoar-Father. The oldest ones call him a pup.";
		case 3: return "Four coats he has, and he shakes himself before he changes. White, spark, red, black. That's the chorus.";
		case 4: return "Nobody rhymes with Skarhold. It is a great sorrow to my trade.";
		}
		return "I knew the captain of those green men, one evening. He could sing, you know. Badly, and all night.";
	}
	if (k == FOLK_HUNTER)
		switch (n % 6)
		{
		case 0: return "Lost it above the third camp. I don't mean I dropped it.";
		case 1: return "The small ones come at your legs. The big one behind them is the one that's thinking.";
		case 2: return "See a dark patch in the snow with a shine on it, that's thin ice. Cross it quick or not at all.";
		case 3: return "Icicles over a doorway: look at the floor first. If there are pieces on it, more are coming.";
		case 4: return "It could have killed me. It pulled the arm off and then it looked at me, to see if I'd liked that.";
		default: return "If it goes red, don't let it take hold of you. I can show you what it does, but I've only the one left.";
		}
	if (k == FOLK_SURVIVOR)
	{
		if (dead)
			switch (n % 3)
			{
			case 0: return "It's dead? You're sure it wasn't... pretending? It used to pretend. It thought that was a game.";
			case 1: return "I keep hearing the knock. Two, and one, and two. Lindqvist's knock. Tell me nobody's at the door.";
			default: return "I read all fourteen names out this morning. I didn't stop before mine. That's better, isn't it?";
			}
		switch (n % 6)
		{
		case 0: return "Are you Survey? Are you the relief? ...No. No, it's fine. It's fine. It's just been a while.";
		case 1: return "They give me fish. I don't know what I did for them. I think it's just that I'm cold.";
		case 2: return "We had a door that shut. It learned the door.";
		case 3: return "If you find Ames's list, could you bring it? I want to see if I'm crossed off.";
		case 4: return "It didn't chase me. I walked out. It sat down and watched me go and it made this little noise.";
		}
		return "Block A's just past the ice hall. I wouldn't sleep in it.";
	}
	if (dead && n % 4 == 0)
		return (k == FOLK_GUARD) ? "Nothing came to the gate last night. We kept opening it to look." : "My grandmother's grandmother was afraid of him. I'm going to go up there and spit in his chair.";
	switch (k * 10 + n % 7)
	{
	case 10: return "It isn't cold. This is spring.";
	case 11: return "My father went up the mountain to kill the beast. So did his. I have a cough.";
	case 12: return "We take in the strange ones. You came from the farms? Then you've seen the sky down there. We've the same one.";
	case 13: return "Ale's by the fire. If it's frozen, it isn't ready.";
	case 14: return "The green men left their boxes all up the path. They still blink. Orm says they are counting.";
	case 15: return "You'll hear bells on the wind some nights. Little ones. Don't whistle back.";
	case 16: return "Nine roofs. There were twelve. We burned three to keep the nine warm.";

	case 20: return "I can throw this axe through a door. I have done. It's draughty now.";
	case 21: return "Hild lost the finger to frost. She says a bear. It was frost.";
	case 22: return "The whelps come down when it's hungry. When it isn't, nothing comes down at all, and that's worse.";
	case 23: return "That's a pretty sword. Is it a present for somebody?";
	case 24: return "My sister wears his pelt. Not his. One of the small ones. She says it purrs.";
	case 25: return "If the snow starts going sideways, stand by a fire until it stops being angry.";
	case 26: return "South of you is all mud and saints. I went once. They were very sorry about everything.";

	case 40: return "Stones on the wall-posts, all the way round. It doesn't like them. It walks along outside and drags its hand on the fence.";
	case 41: return "In or out. You're letting the mountain in.";
	case 42: return "Back gate's the way up. I'd wish you luck, but I've done that before, and I'd sooner not waste it.";
	case 43: return "I counted the green men out. Fourteen. I counted one in.";
	case 44: return "Whatever follows you home, bring it as far as the posts. The posts will do the rest.";
	case 45: return "Quiet watch. It put a goat on the step this morning. Not a mark on it. Dead, but not a mark.";
	case 46: return "You can leave the axe at the door. No? No. Nobody ever does.";
	}
	return "Shut the door behind you.";
}

string Ash_Line(float k, float n)
{
	float dead = deeds & DEED_WYRM;
	if (k == FOLK_ALDITH)
	{
		if (dead)
			switch (n % 4)
			{
			case 0: return "It rained this morning. I'd forgotten it did that. I stood in it like a fool.";
			case 1: return "We'll plough the ash in. My mother always said a burnt field gives twice. I'd have settled for once.";
			case 2: return "I have buried a lord with nobody in him. What do you put on the stone?";
			default: return "Sit where you like. It's your roof as much as ours. It's one of the ones we've still got.";
			}
		switch (n % 6)
		{
		case 0: return "If you've come to buy wool you're a fortnight late. If you've come to help, you're a fortnight late.";
		case 1: return "It came from the north, very high. We thought it was geese. We waved.";
		case 2: return "It has burned the corn, the barley, the orchard and the bees. It has not eaten so much as a hen.";
		case 3: return "It nests on the broken tower. My lord is in the hall below it, and he has not sent down one word.";
		case 4: return "The front doors are barred from the inside. There's a stair by the east wall that goes down. We don't ask to where.";
		}
		return "You can see it go round the tower at dusk. Every evening, three times. As if it had been told to.";
	}
	if (k == FOLK_SHEPHERD)
		switch (n % 6)
		{
		case 0: return "Forty ewes. I'd names for them. You're not supposed to give them names.";
		case 1: return "It did the flock last. It did the dog first. I've thought about why.";
		case 2: return "When it breathes in, the grass leans. That's when you run. Sideways, mind.";
		case 3: return "It comes down heavy. There's a moment then, when it folds its wings, when you could walk right up. I walked right up.";
		case 4: return "I had a stick. What was I going to do with a stick?";
		default: return "Its eyes aren't cruel. I wish they were.";
		}
	if (k == FOLK_PRIEST)
		switch (n % 6)
		{
		case 0: return "They let me out of cell four when they ran out of gaolers. I have been preaching to the burnt end of the church.";
		case 1: return "It is not a judgement. I have looked it up. Judgements have a reason in them.";
		case 2: return "A dragon is a letter. Somebody wrote it a long way off, and it is not addressed to us.";
		case 3: return "I heard my lord at his prayers, before. He was asking for an appointment.";
		case 4: return "The suits in that castle still kneel at vespers. There is nobody in them. They kneel beautifully.";
		default: return "Mind the great pots over the gates. The kitchen was told to keep them hot, and nobody has told it to stop.";
		}
	if (k == FOLK_SMITH)
		switch (n % 6)
		{
		case 0: return "Mind. That's hot. Everything's hot. That's the one thing we're not short of.";
		case 1: return "I made half the armour in that castle. It was all made to come off.";
		case 2: return "The big shield, that's my work. You'll not get through the front of it. Go round, or hit it hard enough to make his arm drop.";
		case 3: return "The one with the mace goes down on the third swing, not the first. Let him have two.";
		case 4: return "I found one of its scales. I've been hitting it for a fortnight. I've ruined four hammers and it's gone up in my opinion.";
		default: return "It's got iron on its neck. Not chain. A collar. Whoever made that was better than me, and I don't say that.";
		}
	if (k == FOLK_SQUIRE)
	{
		if (dead)
			return (n % 2) ? "I put the banner back up. It's only a bedsheet. But I put it up." : "Did you see Sir Aldous? Was he... did it look like it hurt?";
		switch (n % 6)
		{
		case 0: return "I was at the tailor's. That's the only reason. I was at the tailor's having my sleeves let down.";
		case 1: return "He put it on them himself. Every strap. He was so gentle about it. I'd never seen him touch anyone.";
		case 2: return "There's a wall in the armoury that sounds wrong. I dropped a helmet on it once. I never told.";
		case 3: return "He called us up one at a time, by name. I was to be next after supper.";
		case 4: return "The throne room's got two places laid. It's been two for weeks. He changes the flowers.";
		}
		return "I ought to go back up there. I ought to. Would you? I mean, are you?";
	}
	if (dead && n % 4 == 0)
		return (k == FOLK_GUARD) ? "Best job I ever had, standing here with a full bucket and nothing to throw it at." : "I looked up this morning, and there was only sky in it.";
	switch (k * 10 + n % 7)
	{
	case 10: return "That was barley. That was barley too. That was my brother's cart.";
	case 11: return "Don't wear anything shiny in the top field.";
	case 12: return "It did the cows on the Tuesday. They just stood there and let it. Cows trust things that come from above.";
	case 13: return "You came through the trees? From Hallowmere? Is it better there? ...Oh.";
	case 14: return "There's things walk round the castle at night in good armour. They bow to you first.";
	case 15: return "I've planted turnips. They grow underneath. Let it burn those.";
	case 16: return "The little ones hatched in the lower fields. You'd think they'd be sweet, at that size.";

	case 20: return "I've washed that sheet nine times and it still comes in grey.";
	case 21: return "My lad draws it. He draws it with a man standing beside. There's never been a man.";
	case 22: return "Thatch is no good any more. We're on slates and prayers, and we're low on slates.";
	case 23: return "The kitchen girls never came down. You can smell the ovens, though. Every night. All that bread.";
	case 24: return "They say my lord's gone mad. I used to do his shirts. He was ever so particular. That's not mad, that's frightened.";
	case 25: return "Keep near a wall, and keep off the straw.";
	case 26: return "It looked at me. I was hanging out the washing, and it stopped in the air and looked, and then it went off round the tower. As if I'd do for later.";

	case 30: return "We ring the bell when it comes. Then we ring it when it's gone. I've started leaving out the second one.";
	case 31: return "The censers walk now. Mind the smoke. It makes you kneel, and it isn't kneeling you'll enjoy.";
	case 32: return "We've buried everybody we could find all of.";
	case 33: return "Father Odo says it's a letter. I'd like to see the envelope.";
	case 34: return "The saints fell off the church on the first night. All facing up.";
	case 35: return "I pray for rain. I used to pray for better things than rain.";
	case 36: return "There were flowers on the castle step this morning. White ones. Nothing white has grown here since harvest.";

	case 40: return "I'm on buckets. We're all on buckets.";
	case 41: return "The stones at the corners came from Hallowmere. Cost us a bull each. Best bulls we ever sold.";
	case 42: return "North's the castle. If you're going, go under. The front's for guests.";
	case 43: return "It circles, it lands, it burns, it goes up again. You could set a clock by it. We used to have a clock.";
	case 44: return "Anything chasing you, bring it to the corner stones. They're good for that.";
	case 45: return "I put one fire out. Then it came round again. Very patient, it was. Waited till I'd finished.";
	case 46: return "Halt. Who goes... no. Come in. Get under something.";
	}
	return "Get under something.";
}

string Folk_Model(float k)
{
	switch (k)
	{
	case FOLK_JARL: return "progs/qdc_jarl.mdl";
	case FOLK_CARVER: return "progs/qdc_elder.mdl";
	case FOLK_SKALD: return "progs/qdc_maid.mdl";
	case FOLK_HUNTER: return "progs/qdc_viking.mdl";
	case FOLK_SURVIVOR: return "progs/qdc_kesh.mdl";
	case FOLK_ALDITH: return "progs/qdc_maid.mdl";
	case FOLK_SHEPHERD: return "progs/qdc_farmer.mdl";
	case FOLK_PRIEST: return "progs/qdc_monk.mdl";
	case FOLK_SMITH: return "progs/qdc_joan.mdl";
	case FOLK_SQUIRE: return "progs/qdc_guard.mdl";
	case 32: return "progs/qdc_jarl.mdl";              // Lastwater: pans.qc
	case 33: return "progs/qdc_joan.mdl";
	case 34: return "progs/qdc_maid.mdl";
	case 35: return "progs/qdc_elder.mdl";
	case FOLK_PRIOR: return "progs/qdc_prior.mdl";
	case FOLK_CUDDY:
	case FOLK_TOBIT:
	case FOLK_LULL:
	case FOLK_WREN:
	case FOLK_BROTHER: return "progs/qdc_brother.mdl";
	}
	if (place_num == PLACE_RIME)
		return (k == FOLK_MAID) ? "progs/qdc_jarl.mdl" : "progs/qdc_viking.mdl";
	return "";
}

vector Folk_Cloth(float k)
{
	switch (k)
	{
	case FOLK_CARVER: return '0.8 0.85 1';
	case FOLK_SKALD: return '1.25 0.8 0.75';
	case FOLK_HUNTER: return '0.95 0.85 0.75';
	case FOLK_ALDITH: return '1.15 0.8 0.7';
	case FOLK_SHEPHERD: return '0.75 0.7 0.65';
	case FOLK_PRIEST: return '0.55 0.55 0.6';
	case FOLK_SQUIRE: return '0.95 1 1.15';
	case 32: return '0.7 0.85 1.15';
	case 33: return '1.1 0.9 0.7';
	case 34: return '0.8 0.75 0.85';
	case 35: return '0.95 0.8 0.8';
	case FOLK_CUDDY: return '0.72 0.66 0.58';
	case FOLK_TOBIT: return '0.95 0.78 0.62';
	case FOLK_LULL: return '0.72 0.85 0.72';
	case FOLK_WREN: return '1.12 1.12 1.05';
	}
	return '1 1 1';
}
