// marrow.qc
// What people say about the Tithewood: rumours in Hallowmere, and in Marrowby,
// on the far side of it, what they'd rather not say.
// (The maps are drawn by tools/wood.py.)

// Hallowmere. n from 0, k is who (FOLK_*). after: the Bellwether is dead.
string Rumour(float k, float n, float after)
{
	if (after && n == 0)
	{
		if (k == FOLK_MONK) return "I rang our bell this morning and nothing rang back. You did that? Do you know what you did?";
		if (k == FOLK_GUARD) return "No bell from the south, three nights running. I can't sleep for the quiet.";
		return "They say the Bellwether's dead. The flock's still out there, though. A flock always finds another.";
	}
	switch (k * 10 + n)
	{
	case 10: return "South of the last farm there's the Tithewood. Follow the road past the walls and keep going, if you're tired of living.";
	case 11: return "Lost eleven sheep in the Tithewood. Twelve came back. The twelfth one stands up when it thinks I'm asleep.";
	case 12: return "There's an old king in a barrow under those trees, in a coat of nails. All his good things went in with him.";
	case 13: return "My father burned charcoal in the wood. He said the best gear he ever owned he left down in the pits, and he'd not go back for it.";
	case 14: return "A carter comes from Marrowby, other side of the wood. Came. He used to come.";
	case 15: return "Well's gone salt again. A well, forty miles from any sea. My grandfather used to say it did that when the lamps went out.";
	case 16: return "Grandfather was a lamplighter. Green glass, three of them, out in the fields. Nobody ever told me what for. There's no road there.";

	case 20: return "If you hear a bell in the Tithewood, don't count the strokes. It's counting you.";
	case 21: return "There's a chapel sunk in the wood, right down under the mere. The prior went down in his vestments and he's wearing them yet.";
	case 22: return "They used to send a child into the wood every autumn, in Marrowby. We don't trade with Marrowby.";
	case 23: return "Wear the whole of a dead man's clothes and you get the whole of what he had. That's what gran said. She only ever wore the hat.";
	case 24: return "It wears a mask, my cousin says. Then she says: no. No, it doesn't.";
	case 25: return "There's shells on the step of the old chapel, down south-west. Live ones. I put one back in the water and it wasn't there any more.";
	case 26: return "One lamp for the old dead, one for the heart in the lake, one for the ring of stones. That's a skipping rhyme. We all knew it.";

	case 30: return "Three holy places went under in that wood, and what was buried there was buried together. It wants to be together. Find all of it.";
	case 31: return "The shepherd led them in to keep them safe from the stars. Something in there kept them. He still wears the bell.";
	case 32: return "I have heard the Tithewood answer our bell for thirty years. It used to be late. Now it is early.";
	case 33: return "The marines sent three men into the wood to put out the light at its heart. We heard them for a week.";
	case 34: return "There is nothing in Scripture about a lamb with hands. I have looked.";
	case 35: return "The chapel in the south-west did not sink. I have seen the plans. It was built with the stair going down.";
	case 36: return "Three lamps were lit for travellers. I asked the old brother: travellers from where? He put his hand flat on the ground.";

	case 40: return "Road south? Goes past the farms and into the Tithewood. After that it's Marrowby's problem.";
	case 41: return "Fog comes out of that wood on a still night, against the wind. We shut the south gate for fog now.";
	case 42: return "Treasure? Oh, there's treasure in the wood. Everyone who ever went in was carrying something.";
	case 43: return "I saw it once, stood between two trees at the end of the south road. I thought it was two trees.";
	case 44: return "Side-step it. That's all I know. Man who told me that had only the one side left.";
	case 45: return "Found an anchor out past the south-west field. Took four of us to not move it.";
	case 46: return "Somebody ought to light those old green lamps, I say. Stand by one a bit and you'd swear it wants you to.";
	}
	return "The wood's no place to talk about.";
}

// Elder Maren finishes with where to go when the first door is too much
string Elder_Wood(float n)
{
	if (n == 0)
		return "And if the dark below is too much for you yet, there is the other dark: the Tithewood, at the end of the south road. Three caves in it, and a treasure buried in each.";
	return "What is in those caves belongs together. A man who wears all of one grave is more than a man. But listen for a bell. When you hear it, somebody has already been chosen.";
}

string Marrow_Name(float k)
{
	switch (k)
	{
	case FOLK_FARMER: return "Eel-catcher";
	case FOLK_MAID: return "Net-mender";
	case FOLK_MONK: return "The Tallyman";
	case FOLK_GUARD: return "Gate-ward";
	case FOLK_SEXTON: return "Grave-minder";
	case FOLK_BURNER: return "Old Charcoal Joss";
	case FOLK_WIDOW: return "Widow Annis";
	case FOLK_ANGLER: return "Pell, Who Fishes";
	}
	return "Reeve Orla Marrow";
}

string Marrow_Line(float k, float n, float after)
{
	if (k == FOLK_ANGLER)
		return Angler_Line(n);
	if (k == FOLK_REEVE)
	{
		if (after)
			switch (n % 4)
			{
			case 0: return "It's dead, then. I heard it stop. Two hundred years, and I heard it stop.";
			case 1: return "We gave it one a year. My sister. My own boy's name is in the book for next autumn. Was. Was in the book.";
			case 2: return "I should thank you. Ask me again in a year, when we know what it was keeping away.";
			case 3: return "Take what you want from the stalls. Pay for it, mind. We've only just started having a future.";
			}
		switch (n % 6)
		{
		case 0: return "You walked here through the wood. Nobody walks here through the wood. Whose are you?";
		case 1: return "This is Marrowby. We fish, we mend, and we are counted. You'll be wanting a bed. You'll be wanting to leave.";
		case 2: return "The bell went missing from that frame the first year. The shepherd took it in with him, to call the flock home.";
		case 3: return "One a year, at the stones outside the gate. It leaves the rest of us alone. You may judge us when you've buried as many as I have.";
		case 4: return "It keeps to the Fold, on the straight road. There's a way round to the west of it, past the shepherd's hut, and another to the east.";
		}
		return "If you mean to kill it: it can't turn once it runs. Put a tree behind you.";
	}
	if (after && n % 5 == 0)
	{
		switch (k)
		{
		case FOLK_MONK: return "What do I write now? There is a column for it. There has always been a column for it.";
		case FOLK_WIDOW: return "The mere went flat last night. Like something let go of the other side.";
		case FOLK_GUARD: return "Gate's open all night now. Reeve's orders. I still can't make my hands do it.";
		}
		return "Is it true? Is it true I needn't count them at bedtime?";
	}
	switch (k * 10 + n % 7)
	{
	case 10: return "Eels are good this year. Best not to ask what they've been eating.";
	case 11: return "Don't row past the second stone. The first one's a warning. The second one's a mouth.";
	case 12: return "Hallowmere? They burn a lot of lamps in Hallowmere. We don't. It only shows it where you are.";
	case 13: return "I'd a brother with the charcoal men. When the pits caught, they shut the door. From the outside, that was.";
	case 14: return "Sometimes there's a green light, out in the mere, going down the way a man goes down stairs.";
	case 15: return "The strangers came here first, you know. Green armour. We counted them in.";
	case 16: return "The mother in the relics stall will sell you a dead man's glove. Ask her where the other one is.";

	case 20: return "I mend the nets. I don't mend what comes up in them.";
	case 21: return "We hang fish to dry. If it hasn't got fins it goes back.";
	case 22: return "My youngest had a lamb she loved. It asked to be let in last Tuesday.";
	case 23: return "There's four things to a drowned prior: hood, habit, shoes and saint. He's particular about them.";
	case 24: return "You smell of leaves. Wash before the children see you.";
	case 25: return "I sang while I worked, once. Something out there learned the tune.";
	case 26: return "Lovely boots. Is anybody using them after you?";

	case 30: return "Four hundred and six. Four hundred and six this morning. Now you've come in, and I must begin again.";
	case 31: return "Every name in the book, every autumn one struck out. It is a very tidy book.";
	case 32: return "It does not take. We give. I want you to understand the difference. I want somebody to.";
	case 33: return "The first page is in the shepherd's own hand. He wrote his flock down by name. They were not sheep.";
	case 34: return "Twelve, and the bell. Always at twelve. I have tried to find out why, and stopped.";
	case 35: return "Do not give me your name. If I have it I must write it.";
	case 36: return "The barrow is older than the wood. The king asked for his eyes to be shut. You will find somebody shut them with iron.";

	case 40: return "You came out of the wood on your feet. We'll have to think what the rule is for that.";
	case 41: return "Stakes face outward. Mostly.";
	case 42: return "The hanged ones came down off the oaks the winter before last. Brought the rope with them. No sense wasting rope.";
	case 43: return "Big one with the iron face throws trees. It's not angry. That's how it says hello.";
	case 44: return "We don't ring anything here. We don't whistle, neither.";
	case 45: return "The carter's road's quiet. Goes straight to Hallowmere. Once you've been here he'll bring you back, for some reason.";
	case 46: return "Leave the thing by the stones alone. It's not for you. Not this year.";

	case 60: return "Twelve graves. Nobody in them. You bury the shoes.";
	case 61: return "I dig one ahead. It saves waiting about in the rain.";
	case 62: return "The oak came up by itself, the week after we buried the piper. Don't stand where it can see you.";
	case 63: return "They come up out of the barrow with nails in their coats. We put the nails in to keep them down. Now they've got nails.";
	case 64: return "You'd be a six foot two. Going by eye.";
	case 65: return "Whoever's got the king's helm, and his coat, and his hands, and his ring: that's not a thief any more. That's the king.";
	case 66: return "Ground's soft tonight. Somebody's turning over.";

	case 70: return "We burned wood. Then the wood took to screaming, and we burned it quicker. That's all. That's the whole tale.";
	case 71: return "Down the pits it's still alight. It'll be alight when the sun isn't.";
	case 72: return "There were nine of us. We'd a cowl, and mittens, and boots, and a ring, and we took turns. Never all four at once. The one who did is still down there, burning, and he's never been happier.";
	case 73: return "Don't break the clamps open. It's not smoke that's in them. It's breath.";
	case 74: return "Go round by the west if you've any sense. Past the hut. You'll know the hut. Knock first.";
	case 75: return "Face in the tree told me my own name. Got it right and all.";
	case 76: return "I was the one that shut the door. Somebody had to say so to somebody.";

	case 80: return "My husband rows out every night. He comes back every morning. He's been dead nine years, and he's never once been late.";
	case 81: return "The chapel didn't sink. It went down. There's stairs.";
	case 82: return "The prior had a little silver saint. He held it up to the water to make it stop. It did stop. It's been stopped ever since.";
	case 83: return "If the water's cold, it's asleep. If the water's warm, come and stand by me.";
	case 84: return "He brings me fish. I daren't ask him what they are. I daren't not cook them.";
	case 85: return "Listen. No. It's gone. It always goes when there's two of you listening.";
	case 86: return "Don't look for the bottom, love. It looks back.";
	}
	return "Mind how you go.";
}
