// lore.qc
// What the townsfolk can be asked, and what they answer (the window is talk.qc).
// To change a line, change it here: only these nine have anything to say, and
// Folk_Asks in src/ssqc/town.qc says who they are. An answer should stay under about
// 330 letters or it runs out of the window.
// who: FOLK_* (src/ssqc/town.qc), and 10 more for the people of Marrowby
// and the two on the high ground.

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
	case 20: return "Sergeant Ondry Kesh";
	case 21: return "Perrin";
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
	case 20: return "f10";
	case 21: return "f11";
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
	case 20: return "Keep your hands where I can count your fingers. Five. Good. Sorry. Ask what you like, I've had nobody to brief for a very long time.";        // Kesh
	case 21: return "You're allowed to ask things if you whisper. I like questions. He only ever asks if I'm warm enough.";        // Perrin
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
	case 57: return "Who chained the gate behind the old graves?";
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
	case 46: return "Do you hear bells on the hill?";
	// Reeve Orla Marrow
	case 190: return "What is Marrowby?";
	case 191: return "What do you mean, you are counted?";
	case 192: return "Tell me about the shepherd.";
	case 193: return "What is the Bellwether?";
	case 194: return "Where did the caves come from?";
	case 195: return "How do I beat the thing at the Fold?";
	case 196: return "What sat by the fire, being polite?";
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
	case 176: return "What did the man in the fire look like?";
	// The Tallyman
	case 130: return "What is in the book?";
	case 131: return "Why twelve, and the bell?";
	case 132: return "Did the marines come through here?";
	case 133: return "What do you think it is?";
	case 134: return "Am I in your book?";
	case 135: return "What happens at the last page?";
	case 136: return "Where did the other three go?";
	// Sergeant Kesh
	case 200: return "Who are you?";
	case 201: return "What were forty-one marines doing here?";
	case 202: return "Who is the man in the grey coat?";
	case 203: return "Then what is the thing under Hallowmere?";
	case 204: return "What are the hooded ones?";
	case 205: return "What is Listening Post 4?";
	case 206: return "How do I get through the top gate?";
	case 207: return "What happened to the other two?";
	// Perrin
	case 210: return "What do you do here?";
	case 211: return "How long have you been eleven?";
	case 212: return "Why does he put hoods on them?";
	case 213: return "Who is Gyre?";
	case 214: return "What are the three stones on the moor?";
	case 215: return "What does he want?";
	case 216: return "Who taught him?";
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
	case 57: return 5;
	case 46: return 1;
	case 196: return 1;
	case 176: return 1;
	case 136: return 2;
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
	case 202: return 1;
	case 203: return 2;
	case 204: return 0;
	case 206: return 2;
	case 207: return 0;
	case 211: return 0;
	case 213: return 2;
	case 215: return 0;
	case 216: return 5;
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
	case 57: return "Not us. There is good heather up there, and we used to graze it. One morning there was a chain on it, new, with a card. 'With my compliments, until you have company.' I burned the card. I have never known what I was more afraid of, the manners or the hand. It was beautiful handwriting.";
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
	case 46: return "Little ones. Not church bells. My uncle flew a kestrel, and it had a bell on its leg like that, so he could find it in the long grass. So that's what I tell myself. Somebody's lost a bird. I don't think about what size.";
	// Reeve Orla Marrow
	case 190: return "Forty roofs, one mere, and a wall to keep us in. We were shepherds once. Then there was one night, two hundred years gone, and in the morning we were fishermen. Nobody wrote down why. We only wrote down who.";
	case 191: return "Every evening the Tallyman walks the lanes and numbers us. If the count is right we sleep. If there is one too many, then something has come in and is sitting by somebody's fire, being polite. That has happened twice.";
	case 192: return "Wat Marrow. My name; I'm not proud of it. When the first stars fell he led his flock into the wood to hide them, with his bell on. They were not sheep. They were the children. Something in there promised him it would keep them. It did.";
	case 193: return "What he became, or what wears him. It rings, and twelve come behind it. One a year we sent to the stones, so it would have no need to come and choose. Do not tell me what you think of that. I have thought it already, and in better words.";
	case 194: return "The Barrow was a king's, before there were kings. The chapel stood on dry land. The pits were honest work. The wood grew over all three in one winter, as if somebody had drawn a blanket up. It hides what it likes best.";
	case 195: return "It charges in a line and cannot turn. Get a trunk behind you and step aside at the last breath. When the flock stands up, kill the flock. And when the bell stops, do not stand there being pleased. Move.";
	case 196: return "Hob Tanner's hearth, the second time. Hob said it had lovely manners. Grey coat, wet hat, asked after the children by name. It thanked him for the fire and said it was only looking in on a friend's dog. In the morning Hob had no children. He had never had any. We only know from the book.";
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
	case 176: return "That's what gets me. Nothing. Grey coat, buttoned. Bit thin on top. He'd one glove, a big one, up to the elbow, and he had it held out like so, as if he'd just let go of something. He said, don't get up.";
	// The Tallyman
	case 130: return "Everyone. The living on the left, the others on the right, and a line between them that I rule fresh each morning. It used to be a straight line. I have a very steady hand. It is not my hand that has changed.";
	case 131: return "Twelve went in behind him on the first night. When one wears out, another is wanted. Eleven will not do: we tried eleven, in my grandfather's time. It rang outside every house until morning, and in the morning there were three fewer, and it was twelve.";
	case 132: return "Forty-one, in green. I counted them in at the gate. They asked the way to the light at the heart of the wood and I told them, for they were polite. I counted none of them out. But the total for the wood went up by only thirty-eight. I think about the three.";
	case 133: return "I think it is a clerk. Forgive me. I think that somewhere there is a very large book, and it is going through us a line at a time, and it is not cruel and it is not kind. It wants the sum to come out. That is why I keep mine so carefully. In case they should ever be compared.";
	case 134: return "Not by name. I put down 'one, passing through', in pencil. It is the nicest thing I have ever written about anybody. Try to see that I needn't ink it.";
	case 135: return "I looked. One should not, but I looked. It is not blank. It is in my own writing, and it is a list of people who are not born yet, and beside the first of them somebody has already made a small, neat mark.";
	case 136: return "Up. I had it from a shepherd. North of your town, not through it, with a machine that listened. One waved at somebody I could not see from here. I wrote 'three, upland', and I have not ruled the line under it, because I do not know which side of the page they are on.";
	// Sergeant Kesh
	case 200: return "Ondry Kesh, sergeant, Third Survey. Forty-one of us came through. I had the slate, so I had the names. I'm the one who's left to cross them off, and I can't very well do my own, so here I am.";
	case 201: return "Not lost. Not studying your Dreamer, either. Eleven of our stations went dark in nine years, and somebody went back through the door footage. Every time, a week before, there's the same man on it. Holding his hat. We came here because he did.";
	case 202: return "Vail. Edric Vail. He signs things, that's how we know. He was born about nine miles from here and by rights he died of a cough two hundred years ago. He's not a god, he's not one of them. He's a man who learned to whistle. That's what I can't forgive.";
	case 203: return "What does a man with a glove and a whistle keep? It's a bird. The biggest anybody ever flew. He didn't make it and it doesn't serve him, he just knows how to call it down off the dark and what to let it look at. You've been killing yourself fighting his hawk.";
	case 204: return "What he starts them on. They were people, or parts of people. The hood keeps them quiet. They hunt by ear: run and they'll have you from sixty yards. Stop dead and hold your breath, and they walk right past. I've had one lean on me.";
	case 205: return "Three rooms and a dish. It was to hear him coming. Then it started hearing him talk. He'd found our channel, you see. He used to say good night to us, each by name. Yates began saying it back. Go in if you must. Don't answer it.";
	case 206: return "He's left a card on it. Been through both his houses, he says, and it'll open. He means it, he's never told a lie that I could find. The post's down the west side, the mews is east. He wants you to see it all first. He's proud of it.";
	case 207: return "Corporal Yates waved at him. Just being civil. I found the arm, it was still up. The other was Private Aldous Finn, and he put the hood on himself, because it was quiet in there. If you meet one that stops when you say Finn, be quick. For me.";
	// Perrin
	case 210: return "I sweep. I do the water and the straw, and I sit with the new ones till they stop. You mustn't cry when they cry, it makes them bate. That's flapping, only it's worse. He says I've the best hands he ever saw on a boy.";
	case 211: return "Since the wet harvest. Mam sent me up with eggs. He said, would you hold this a moment? And it was her, she was only small then, and I held her, and he said, there, you'll never drop anything again. What year is it? No. Don't tell me.";
	case 212: return "So they're not frightened. If they could see where they are they'd never stop. The king in the barrow asked for one, did you know? He asked ever so nicely. He said, shut my eyes for me. That one's not a trick. I think that one was kind.";
	case 213: return "Gyre's his own. She's not like the others, he had her from the egg, and nobody knows what laid it. She comes down so fast you hear it after. But if she misses she sits in the grass and sulks, and you could walk right up. You shouldn't.";
	case 214: return "They were here first. They're birds somebody else had, before. They've bells on. If you ring all three, she comes, the one that got away from him. He goes quite white if you even say it. I did two once. I ran and ran.";
	case 215: return "To see a good flight. That's all it is. He lets them go at something big, and he stands and watches with his hat off, and sometimes he cries. He's not cross with anybody. He never even noticed there were people on it till one of them shouted.";
	case 216: return "He had a letter once. It came down the chimney. He read it standing up, and he said, yes sir, out loud, to nobody, and then he put his best coat on. I'd never seen him do his buttons up wrong before.";
	}
	return "";
}
