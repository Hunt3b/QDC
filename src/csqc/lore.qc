// lore.qc
// What the townsfolk can be asked, and what they answer (the window is talk.qc).
// To change a line, change it here: only these seven have anything to say, and
// Folk_Asks in src/ssqc/town.qc says who they are. An answer should stay under about
// 330 letters or it runs out of the window.
// who: FOLK_* (src/ssqc/town.qc), and 10 more for the people of Marrowby.

string Lore_Name(float who)
{
	switch (who)
	{
	case 5: return "Elder Maren";
	case 3: return "Brother of the Lamp";
	case 4: return "Watchman";
	case 19: return "Reeve Orla Marrow";
	case 18: return "Widow Annis";
	case 17: return "Old Charcoal Joss";
	case 13: return "The Tallyman";
	}
	return "";
}

// The picture beside them (tools/make_portraits.py)
string Lore_Face(float who)
{
	switch (who)
	{
	case 5: return "h5";
	case 3: return "h3";
	case 4: return "h4";
	case 19: return "m5";
	case 18: return "m8";
	case 17: return "m7";
	case 13: return "m3";
	}
	return "h1";
}

string Lore_Greeting(float who)
{
	switch (who)
	{
	case 5: return "Ask, then. I am old, and most of what I know is no use to anybody, but you are welcome to it.";        // Elder Maren
	case 3: return "Peace on you. Speak quietly. It is not asleep so much as not looking.";        // Brother of the Lamp
	case 4: return "Gate's quiet. Ask away. Keeps me from counting the noises.";        // Watchman
	case 19: return "You've questions. People with questions don't usually stay. Go on, then.";        // Reeve Orla Marrow
	case 18: return "Come in off the water, love. Stand here, where it's dry. What is it you want to know?";        // Widow Annis
	case 17: return "Mind your sleeve, I'm still warm. What d'you want to hear? There's only the one story, but it's got sides.";        // Old Charcoal Joss
	case 13: return "Four hundred and six. And you. Kindly stand still while you ask, it makes you easier to write.";        // The Tallyman
	}
	return "";
}

// The questions, numbered from 0. "" = that was all of them.
string Lore_Ask(float who, float i)
{
	switch (who * 10 + i)
	{
	// Elder Maren
	case 50: return "What was this place, before?";
	case 51: return "What happened the night of the harvest?";
	case 52: return "Who were the men in green?";
	case 53: return "What is under the square?";
	case 54: return "What is the thing itself?";
	case 55: return "Can it be killed?";
	case 56: return "Why do you stay?";
	// Brother of the Lamp
	case 30: return "What is your order?";
	case 31: return "What are the wards on the walls?";
	case 32: return "What are the falling stars?";
	case 33: return "Is there a word on the portal?";
	case 34: return "What becomes of those who wear its parts?";
	case 35: return "Do you still pray?";
	// Watchman
	case 40: return "What lies outside the walls?";
	case 41: return "What should I look out for?";
	case 42: return "What is south of the farms?";
	case 43: return "Who is the captain out there?";
	case 44: return "What about the marines' weapons?";
	case 45: return "Have you ever seen it?";
	// Reeve Orla Marrow
	case 190: return "What is Marrowby?";
	case 191: return "What do you mean, you are counted?";
	case 192: return "Tell me about the shepherd.";
	case 193: return "What is the Bellwether?";
	case 194: return "Where did the caves come from?";
	case 195: return "How do I beat the thing at the Fold?";
	// Widow Annis
	case 180: return "Who was your husband?";
	case 181: return "What is in the mere?";
	case 182: return "What happened to the chapel?";
	case 183: return "What did the prior carry?";
	case 184: return "Is it the same thing that sleeps under Hallowmere?";
	case 185: return "Are you not afraid of him?";
	// Old Charcoal Joss
	case 170: return "What happened at the pits?";
	case 171: return "What did you find in the fire?";
	case 172: return "Why did you shut the door?";
	case 173: return "What became of the cowl and the mittens?";
	case 174: return "What are those trees?";
	case 175: return "Do you sleep?";
	// The Tallyman
	case 130: return "What is in the book?";
	case 131: return "Why twelve, and the bell?";
	case 132: return "Did the marines come through here?";
	case 133: return "What do you think it is?";
	case 134: return "Am I in your book?";
	case 135: return "What happens at the last page?";
	}
	return "";
}

// A question that only comes to mind once another has been answered: which. -1 = at once.
float Lore_After(float who, float i)
{
	switch (who * 10 + i)
	{
	case 52: return 1;
	case 53: return 1;
	case 54: return 3;
	case 55: return 4;
	case 33: return 2;
	case 35: return 3;
	case 42: return 0;
	case 43: return 0;
	case 44: return 3;
	case 45: return 1;
	case 191: return 0;
	case 192: return 0;
	case 193: return 2;
	case 195: return 3;
	case 182: return 1;
	case 183: return 2;
	case 184: return 1;
	case 185: return 0;
	case 171: return 0;
	case 172: return 1;
	case 173: return 0;
	case 175: return 2;
	case 131: return 0;
	case 133: return 1;
	case 134: return 0;
	case 135: return 3;
	}
	return -1;
}

string Lore_Answer(float who, float i)
{
	switch (who * 10 + i)
	{
	// Elder Maren
	case 50: return "Hallowmere? Barley, geese, and arguments about geese. Two hundred souls and one church. The mere it is named for dried up before my mother's time. She said it did not dry up. She said it was drunk.";
	case 51: return "We had the last cart in. Then every dog in the valley lay down at once, and the air over the south-east field came open like a wound. There was a light behind it with no colour. I have been trying to describe that light for a year.";
	case 52: return "Soldiers, from a place with no fields in it. They had a machine that made doors, and they were proud of it. They opened one door too many. What came through to them followed them to us. They were sorry. I believed them.";
	case 53: return "A door with four halls behind it, each deeper than there is ground to be deep in. The first is theirs, all iron and lamps. The second is ours, or was. The third is alive. The fourth is not a place. It is only what the thing sees when it shuts its eyes.";
	case 54: return "The marines called it a contact. The Brothers call it the Dreamer. I call it nothing, because it listens for that. It has no shape of its own, so it borrows. That is why it is never the same twice. It has not yet decided what frightens us best.";
	case 55: return "The body can. I have rung the bell for it myself. Then the stars fall again, and there it is, a little nearer to right. But each time it takes longer. I am old, and I know what tired looks like. Keep tiring it.";
	case 56: return "Somebody has to be here when people come back. You would be surprised how many went down there and found the last stair only because there was a lamp lit at the top of it.";
	// Brother of the Lamp
	case 30: return "The Brothers of the Lamp. We keep one flame burning where the dark comes thin, and we ring the hours so that the hours stay in order. There were thirty of us. The other churches thought we were quaint.";
	case 31: return "Names. Each stone has the name of somebody who died here in their own bed, of nothing in particular. It cannot abide that. An ordinary death is the one thing it has no use for, and it will not step over one.";
	case 32: return "Thoughts, I think. When it turns over in its sleep one works loose, and falls, and lands in somebody's barley. Then it hatches, because a thought down here has to have legs. Stand clear of the light on the ground.";
	case 33: return "Yes. I read it. It is not hard to read, that is the horror of it. It is your own name, in your own hand, and the ink is wet. Everybody who looks sees theirs. I have told the children it says 'Keep Out'.";
	case 34: return "You mean the grafts. Flesh remembers whom it belonged to. One piece is a tool. Two is a habit. At four the wards no longer read you as one of ours, and I am sorry, but they will burn. Cut them out while you can still feel the knife.";
	case 35: return "Every hour. I used to pray that somebody was listening. Now I pray that it is only the one I meant.";
	// Watchman
	case 40: return "South, the farms and the road. West, the marsh: keep to the boards. North, the graves, and they're not all lying down. East, the wood, and the strangers' camp down in the south-east corner. You can walk a circle in it if you can run half of it.";
	case 41: return "The oaks that weep. Scarecrows that weren't there yesterday. Crabs as big as carts, in the fallen stones: soft underneath. And if a circle lights up round your boots, don't look up to see what it is. Just go.";
	case 42: return "The Tithewood. Bad trees, bad fog, and a bell that isn't ours. Three old caves in it, each with a rich man's grave goods, and each with something sat on them. Marrowby's on the far side. Queer folk. They count you.";
	case 43: return "Marine. Biggest one they had. He came through last and never took the helmet off. Still walks his rounds by that door, still calls the roll, and the dead ones answer. I'd not go for him alone. He's a better soldier than either of us.";
	case 44: return "Tubes that throw nails. Tubes that throw thunder. We've a few in the armoury and the smith won't sleep in the same building. If you find one below, mind where you point it: walls that sound hollow don't care for thunder at all.";
	case 45: return "Seen what was left of the sky when it went by. Big as the church, just walking. Took no more notice of us than you would of a hen. I've thought about that every night since. I think I'd have sooner it looked.";
	// Reeve Orla Marrow
	case 190: return "Forty roofs, one mere, and a wall to keep us in. We were shepherds once. Then there was one night, two hundred years gone, and in the morning we were fishermen. Nobody wrote down why. We only wrote down who.";
	case 191: return "Every evening the Tallyman walks the lanes and numbers us. If the count is right we sleep. If there is one too many, then something has come in and is sitting by somebody's fire, being polite. That has happened twice.";
	case 192: return "Wat Marrow. My name; I'm not proud of it. When the first stars fell he led his flock into the wood to hide them, with his bell on. They were not sheep. They were the children. Something in there promised him it would keep them. It did.";
	case 193: return "What he became, or what wears him. It rings, and twelve come behind it. One a year we sent to the stones, so it would have no need to come and choose. Do not tell me what you think of that. I have thought it already, and in better words.";
	case 194: return "The Barrow was a king's, before there were kings. The chapel stood on dry land. The pits were honest work. The wood grew over all three in one winter, as if somebody had drawn a blanket up. It hides what it likes best.";
	case 195: return "It charges in a line and cannot turn. Get a trunk behind you and step aside at the last breath. When the flock stands up, kill the flock. And when the bell stops, do not stand there being pleased. Move.";
	// Widow Annis
	case 180: return "Tam. He'd a laugh you could hear across the mere. He went out for eels nine years ago and the boat came back so tidy. Next night he came back too. He's very good. He sits in his chair. He drips.";
	case 181: return "It isn't deep, that's what they'll tell you. Two fathoms. I let down a line once with every bit of rope in the village on it, and it went, and it went, and then somebody took hold of the other end. Ever so gently.";
	case 182: return "They built it where the singing was. The prior thought it was angels. One evensong they all walked down the aisle and kept walking, and the floor obliged them. You can still hear the responses if you put your ear to the water. Don't.";
	case 183: return "A little silver saint, hood, habit and shoes. He held the saint up and bade the water be still, and it was, and it is, and he's under it. Whoever wears all four of his things, the water won't hurry them. It'll wait. It's good at waiting.";
	case 184: return "Oh, love. You think there's two of them? It's a very big bed. That's its head they've got, over there. We've only ever had the one hand.";
	case 185: return "Of Tam? I was, the first year. Then I thought: of all the houses it could have sent him back to, it sent him home. Something down there knows what a home is. I can't decide if that's the best thing I know or the worst.";
	// Old Charcoal Joss
	case 170: return "Nine of us, three stacks, best charcoal in the county. That autumn there was new timber, black, straight as a rule, come up overnight. We never asked. You put it on the fire and it screamed. So we shut the clamps, to keep the noise in.";
	case 171: return "It didn't burn down. It burned in. There was a room at the bottom of the heat with somebody in it, sat waiting, like you'd wait for a kettle. He asked us in. Eight of us thought that was only good manners.";
	case 172: return "Because I was the ninth, and I was nearest to it. I heard them knocking till the Sunday. Then they stopped knocking and began to sing, and it was a good tune, and that's when I ran.";
	case 173: return "There's four pieces: cowl, mittens, boots, ring. We made them for the heat, and the heat got to like them. Old Harl put on all four to go in after a dropped pick. He's the one who's still down there. Says he's never been cold since. Shouts it.";
	case 174: return "The ones that move, or the ones that wait? They're what grows where people were. The hanged ones come down of a night. The big weepers don't, but they lean. Burn neither. I've tried. It only wakes up the rest and gives them something to be cross about.";
	case 175: return "I close the eye that closes. You want advice from a man who's been on fire? When something in the dark offers you a seat, it isn't because you look tired.";
	// The Tallyman
	case 130: return "Everyone. The living on the left, the others on the right, and a line between them that I rule fresh each morning. It used to be a straight line. I have a very steady hand. It is not my hand that has changed.";
	case 131: return "Twelve went in behind him on the first night. When one wears out, another is wanted. Eleven will not do: we tried eleven, in my grandfather's time. It rang outside every house until morning, and in the morning there were three fewer, and it was twelve.";
	case 132: return "Forty-one, in green. I counted them in at the gate. They asked the way to the light at the heart of the wood and I told them, for they were polite. I counted none of them out. But the total for the wood went up by only thirty-eight. I think about the three.";
	case 133: return "I think it is a clerk. Forgive me. I think that somewhere there is a very large book, and it is going through us a line at a time, and it is not cruel and it is not kind. It wants the sum to come out. That is why I keep mine so carefully. In case they should ever be compared.";
	case 134: return "Not by name. I put down 'one, passing through', in pencil. It is the nicest thing I have ever written about anybody. Try to see that I needn't ink it.";
	case 135: return "I looked. One should not, but I looked. It is not blank. It is in my own writing, and it is a list of people who are not born yet, and beside the first of them somebody has already made a small, neat mark.";
	}
	return "";
}
