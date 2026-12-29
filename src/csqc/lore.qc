// lore.qc
// What the townsfolk can be asked, and what they answer (the window is talk.qc).
// To change a line, change it here: only these have anything to say, and
// Folk_Asks in src/ssqc/town.qc says who they are. An answer should stay under about
// 330 letters or it runs out of the window.
// who: FOLK_* (src/ssqc/town.qc), and 10 more for the people of Marrowby,
// the two on the high ground, 14 for Alatreon, who lives nowhere, those of Skarhold and Emberley (src/ssqc/folk.qc) and Lastwater (pans.qc), and the Priory (clints.qc).

string Lore_Name(float who)
{
	switch (who)
	{
	case 34: return "Pell, Who Fishes";
	case 5: return "Elder Maren";
	case 3: return "Brother of the Lamp";
	case 4: return "Watchman";
	case 19: return "Reeve Orla Marrow";
	case 18: return "Widow Annis";
	case 17: return "Old Charcoal Joss";
	case 13: return "The Tallyman";
	case 14: return "Alatreon";
	case 20: return "Sergeant Ondry Kesh";
	case 21: return "Perrin";
	case 22: return "Hild Nine-Finger";
	case 23: return "Blind Orm";
	case 24: return "Yrsa, the Skald";
	case 25: return "Ketil One-Arm";
	case 26: return "Private Dahl";
	case 27: return "Reeve Aldith";
	case 28: return "Wystan, a Shepherd";
	case 29: return "Father Odo";
	case 30: return "Joan, the Smith";
	case 31: return "Piers, a Squire";
	case 42: return "Harbourmistress Marl";
	case 43: return "Tam Oakum, Caulker";
	case 44: return "Nonna Brack";
	case 45: return "The Tide-Waiter";
	// The Goose & Gallows (src/ssqc/tavern.qc)
	case 50: return "Little Osric";
	case 51: return "Fenn Halfchord";
	case 52: return "Bet Sorrel";
	case 53: return "Mrs. Quill";
	case 54: return "Brother Pascoe, Lapsed";
	// The Priory of Saint Hush (src/ssqc/clints.qc)
	case 35: return "Prior Ambrose";
	case 36: return "Brother Cuddy";
	case 37: return "Brother Tobit";
	case 38: return "Brother Lull";
	case 39: return "Wren, on Trial";
	}
	return "";
}

// The picture beside them (tools/make_portraits.py)
string Lore_Face(float who)
{
	switch (who)
	{
	case 34: return "m24";
	case 5: return "h5";
	case 3: return "h3";
	case 4: return "h4";
	case 19: return "m5";
	case 18: return "m8";
	case 17: return "m7";
	case 13: return "m3";
	case 14: return "x22";
	case 20: return "f10";
	case 21: return "f11";
	case 22: return "n12";
	case 23: return "n13";
	case 24: return "n14";
	case 25: return "n15";
	case 26: return "n16";
	case 27: return "a17";
	case 28: return "a18";
	case 29: return "a19";
	case 30: return "a20";
	case 31: return "a21";
	case 42: return "p32";
	case 43: return "p33";
	case 44: return "p34";
	case 45: return "p35";
	case 50: return "t50";
	case 51: return "t51";
	case 52: return "t52";
	case 53: return "t53";
	case 54: return "t54";
	case 35: return "c25";
	case 36: return "c26";
	case 37: return "c27";
	case 38: return "c28";
	case 39: return "c29";
	}
	return "h1";
}

string Lore_Greeting(float who)
{
	switch (who)
	{
	case 34: return "Sit down. Not there, that's the bucket. If you want to talk, talk downwards. They like to be included.";        // Pell
	case 14: return "Ask away! I promise to answer honestly, or at least well.";        // Alatreon
	case 5: return "Ask, then. I am old, and most of what I know is no use to anybody, but you are welcome to it.";        // Elder Maren
	case 3: return "Peace on you. Speak quietly. It is not asleep so much as not looking.";        // Brother of the Lamp
	case 4: return "Gate's quiet. Ask away. Keeps me from counting the noises.";        // Watchman
	case 19: return "You've questions. People with questions don't usually stay. Go on, then.";        // Reeve Orla Marrow
	case 18: return "Come in off the water, love. Stand here, where it's dry. What is it you want to know?";        // Widow Annis
	case 17: return "Mind your sleeve, I'm still warm. What d'you want to hear? There's only the one story, but it's got sides.";        // Old Charcoal Joss
	case 13: return "Four hundred and six. And you. Kindly stand still while you ask, it makes you easier to write.";        // The Tallyman
	case 20: return "Keep your hands where I can count your fingers. Five. Good. Sorry. Ask what you like, I've had nobody to brief for a very long time.";        // Kesh
	case 21: return "You're allowed to ask things if you whisper. I like questions. He only ever asks if I'm warm enough.";        // Perrin
	case 22: return "You want something explained. Good. It is a long winter and I have already heard everybody else's questions.";        // Hild Nine-Finger
	case 23: return "Ask. But put down whatever you are holding, it is interrupting.";        // Blind Orm
	case 24: return "Oh, good, an audience. Sit on the one that isn't wet.";        // Yrsa, the Skald
	case 25: return "I'll tell you what I know. It won't take long and you'll wish I hadn't.";        // Ketil One-Arm
	case 26: return "You can ask me things. I'd like it. I've been answering the same ones all winter and there wasn't anybody asking them.";        // Private Dahl
	case 27: return "Be quick, or be useful. If you're both you can stay to supper. It's turnips.";        // Reeve Aldith
	case 28: return "Ask, if you like. I've nothing to be getting on with.";        // Wystan, a Shepherd
	case 29: return "Sit, sit. There were pews. Forgive me, I am a little out of practice with people who can answer.";        // Father Odo
	case 30: return "Talk while I work. I'll hear you between.";        // Joan, the Smith
	case 31: return "I don't know if I'm allowed. I don't know who I'd ask, though. So, yes.";        // Piers, a Squire
	case 42: return "State your business, your tonnage, and whether you've brought any water. I have to ask. It's on the form.";        // Harbourmistress Marl
	case 43: return "Talk to this side, I've oakum in the other. What d'you want to know?";        // Tam Oakum
	case 44: return "Sit down, you're letting the light out. Ask me anything, dear, only not about the boys.";        // Nonna Brack
	case 45: return "You can wait with me. I don't mind. Ask quietly, or we'll miss it.";        // The Tide-Waiter
	case 50: return "Go on. I'm not going anywhere. That's the job.";        // Little Osric
	case 51: return "A question! From the audience! I've not had one of those since the thing with the bucket.";        // Fenn Halfchord
	case 52: return "Is it a drink question? No? Oh, that's nice. I'll put my elbow down for this.";        // Bet Sorrel
	case 53: return "Questions are free, dear. It's the answers that keep a roof over us.";        // Mrs. Quill
	case 54: return "Confession, or dice? I still do both. I'm better at one of them.";        // Brother Pascoe, Lapsed
	case 35: return "Ask, by all means. If I stop in the middle, I am not being rude. I am listening to hear whether anything else has.";        // Prior Ambrose
	case 36: return "If it's about the bridges, yes, it'll hold. If it's about anything else, make it short, I've planks to talk to.";        // Brother Cuddy
	case 37: return "Oh, thank heaven. Sit down. Do you know how long it's been since anybody asked me anything? You can have cheese with it.";        // Brother Tobit
	case 38: return "Come in, sit, show me where it hurts. No? Then ask. That's usually where it hurts.";        // Brother Lull
	case 39: return "I'm allowed to answer if I'm asked! I looked it up. Please ask me lots.";        // Wren, on Trial
	}
	return "";
}

// The questions, numbered from 0. "" = that was all of them.
string Lore_Ask(float who, float i)
{
	switch (who * 10 + i)
	{
	case 340: return "What are you fishing for?";
	case 341: return "Is it safe, fishing here?";
	case 342: return "Who is Old Tom?";
	case 343: return "Any advice?";
	// Elder Maren
	case 50: return "What was this place, before?";
	case 51: return "What happened the night of the harvest?";
	case 52: return "Who were the men in green?";
	case 53: return "What is under the square?";
	case 54: return "What is the thing itself?";
	case 55: return "Can it be killed?";
	case 56: return "Why do you stay?";
	case 57: return "Who chained the gate behind the old graves?";
	case 58: return "What are the three letters?";
	// Brother of the Lamp
	case 30: return "What is your order?";
	case 31: return "What are the wards on the walls?";
	case 32: return "What are the falling stars?";
	case 33: return "Is there a word on the portal?";
	case 34: return "What becomes of those who wear its parts?";
	case 35: return "Do you still pray?";
	case 36: return "Who writes W C C on the walls?";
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
	case 186: return "What does W C C mean?";
	// Old Charcoal Joss
	case 170: return "What happened at the pits?";
	case 171: return "What did you find in the fire?";
	case 172: return "Why did you shut the door?";
	case 173: return "What became of the cowl and the mittens?";
	case 174: return "What are those trees?";
	case 175: return "Do you sleep?";
	case 176: return "What did the man in the fire look like?";
	case 177: return "Have you heard of three runes?";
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
	// Hild Nine-Finger
	case 220: return "What is Skarhold?";
	case 221: return "What is the Hoar-Father?";
	case 222: return "What happened to the men in green?";
	case 223: return "How do I get up there?";
	case 224: return "What is so special about your iron?";
	case 225: return "Did he always kill?";
	// Blind Orm
	case 230: return "What is a rune?";
	case 231: return "Which of them do you cut?";
	case 232: return "What is the rune you will not cut?";
	case 233: return "Who made the mark?";
	case 234: return "How did you lose your eyes?";
	case 235: return "Do you know the three old runes?";
	// Yrsa, the Skald
	case 240: return "How do the songs say he is killed?";
	case 241: return "Then how does he fight?";
	case 242: return "Why do the old songs call him a pup?";
	case 243: return "Who put him there?";
	case 244: return "Is there a song about us?";
	case 245: return "Is there a song about three runes?";
	// Ketil One-Arm
	case 250: return "How do I fight the small ones?";
	case 251: return "What should I watch for underfoot?";
	case 252: return "What happened to your arm?";
	case 253: return "He was sorry?";
	case 254: return "What is in the bottom cave?";
	// Private Dahl
	case 140: return "Who are you?";
	case 141: return "What are you doing out here?";
	case 142: return "Do you ever put the bow down?";
	case 143: return "Whose side are you on?";
	case 144: return "Have you ever been arrested?";
	case 145: return "Would you travel with us?";
	case 260: return "Who are you?";
	case 261: return "What were you sent to do?";
	case 262: return "Who was whistling?";
	case 263: return "What happened at the base?";
	case 264: return "How did you get out?";
	case 265: return "Did the captain know?";
	// Reeve Aldith
	case 270: return "What happened here?";
	case 271: return "Why does it burn the fields?";
	case 272: return "What about your lord?";
	case 273: return "How do I get into the castle?";
	case 274: return "How do I fight it?";
	case 275: return "Did your lord call it here?";
	// Wystan, a Shepherd
	case 280: return "What did you see?";
	case 281: return "You walked up to it?";
	case 282: return "What does it wear on its neck?";
	case 283: return "How do I stay alive out there?";
	// Father Odo
	case 290: return "Why were you in a cell?";
	case 291: return "A message from whom?";
	case 292: return "What was on the tag?";
	case 293: return "What walks the halls?";
	case 294: return "Can they be saved?";
	case 295: return "Is God in any of this?";
	case 296: return "Will the three runes save the realm?";
	// Joan, the Smith
	case 300: return "You made their armour?";
	case 301: return "Where are they weak?";
	case 302: return "What can you tell me about the dragon?";
	case 303: return "Who could make a collar like that?";
	// Piers, a Squire
	case 310: return "What is inside the castle?";
	case 311: return "Are there any secrets in it?";
	case 312: return "Who is Sir Aldous?";
	case 313: return "Who is the second chair for?";
	// Harbourmistress Marl
	case 420: return "What is this place?";
	case 421: return "Where did the sea go?";
	case 422: return "What are the ones who walk about?";
	case 423: return "You have thirty-nine wrecks on your list?";
	case 424: return "How would I sink a ship that is walking?";
	// Tam Oakum
	case 430: return "What does a caulker do with no sea?";
	case 431: return "What is wrong with the wrecks?";
	case 432: return "How do I get something out of a hull?";
	case 433: return "What is under the salt?";
	// Nonna Brack
	case 440: return "Who are the people at the big fish?";
	case 441: return "What does brine do to you?";
	case 442: return "What is down the stair?";
	case 443: return "Is there anybody in this town I shouldn't deal with?";
	// The Tide-Waiter
	case 450: return "What are you waiting for?";
	case 451: return "What do you hear, down there?";
	case 452: return "Did the men in green come here?";
	case 453: return "There used to be another moon?";
	// Little Osric
	case 500: return "Why no blades?";
	case 501: return "What happens if I lose?";
	case 502: return "Who is barred?";
	case 503: return "What did he do?";
	case 504: return "Is he in there now?";
	// Fenn Halfchord
	case 510: return "What are you playing?";
	case 511: return "Do you ever stop?";
	case 512: return "Do you know any songs about the thing below?";
	// Bet Sorrel
	case 520: return "What is in the drinks?";
	case 521: return "And the bucket?";
	case 522: return "Who drinks here?";
	case 523: return "Are you all right?";
	// Mrs. Quill
	case 530: return "Who are you?";
	case 531: return "What do you sell?";
	case 532: return "Why the goose, and why the gallows?";
	case 533: return "Do you hear anything from below?";
	case 534: return "Who is the gentleman in the corner?";
	// Brother Pascoe, Lapsed
	case 540: return "What are the odds?";
	case 541: return "What if I put my armour on it?";
	case 542: return "Do you cheat?";
	case 543: return "Why did you leave the Lamp?";
	// Prior Ambrose
	case 350: return "Who was Saint Hush?";
	case 351: return "Why does nobody speak?";
	case 352: return "What does it say?";
	case 353: return "Is it the thing below?";
	case 354: return "What are the five cairns?";
	// Brother Cuddy
	case 360: return "Did you build the bridges?";
	case 361: return "What happened to the old bridge?";
	case 362: return "How deep is it?";
	case 363: return "What do I do if I fall?";
	// Brother Tobit
	case 370: return "What is in the cave?";
	case 371: return "How do the ropes work?";
	case 372: return "Is there treasure?";
	case 373: return "Why the waterfall?";
	// Brother Lull
	case 380: return "What are the grey stones?";
	case 381: return "How do I tell which will get up?";
	case 382: return "Who is Brother Anselm?";
	case 383: return "Do you mind what I've had sewn on?";
	// Wren, on Trial
	case 390: return "Why did you come here?";
	case 391: return "What is the best thing here?";
	case 392: return "What do you shout?";
	case 393: return "Have you seen it?";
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
	case 58: return 5;
	case 46: return 1;
	case 196: return 1;
	case 176: return 1;
	case 177: return 1;
	case 136: return 2;
	case 33: return 2;
	case 35: return 3;
	case 36: return 3;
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
	case 186: return 0;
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
	case 222: return 0;
	case 223: return 1;
	case 224: return 2;
	case 225: return 1;
	case 231: return 0;
	case 232: return 0;
	case 233: return 2;
	case 234: return 1;
	case 235: return 1;
	case 241: return 0;
	case 242: return 0;
	case 243: return 2;
	case 252: return 0;
	case 253: return 2;
	case 254: return 1;
	case 261: return 0;
	case 262: return 1;
	case 264: return 3;
	case 144: return 3;
	case 145: return 0;
	case 265: return 2;
	case 271: return 0;
	case 273: return 2;
	case 274: return 1;
	case 275: return 3;
	case 281: return 0;
	case 282: return 1;
	case 291: return 0;
	case 292: return 1;
	case 294: return 3;
	case 295: return 2;
	case 296: return 2;
	case 301: return 0;
	case 303: return 2;
	case 311: return 0;
	case 313: return 0;
	case 423: return 1;
	case 424: return 3;
	case 432: return 1;
	case 453: return 1;
	case 501: return 0;
	case 503: return 2;
	case 504: return 3;
	case 512: return 1;
	case 521: return 0;
	case 541: return 0;
	case 352: return 1;
	case 353: return 2;
	case 363: return 2;
	case 371: return 0;
	case 372: return 0;
	case 373: return 0;
	case 381: return 0;
	case 392: return 1;
	}
	return -1;
}

string Lore_Answer(float who, float i)
{
	switch (who * 10 + i)
	{
	case 340: return "Supper. I tell people it's for the peace and quiet, but there isn't any. There's a sort of humming. You stop hearing it after thirty years, and then you find it's you.";
	case 341: return "Oh, yes. It's only not safe if you catch something. Then it depends who's stronger, and who's cleverer, and in my experience it's the fish and the fish.";
	case 342: return "Pike. Long as a coffin, and the same expression. He's had my father's boat, my brother's rod, and two of my good fingers, and in forty years he has never once said sorry. If you get him in, I'll give you something he swallowed.";
	case 343: return "Don't click till the float goes right under. If it's only bobbing, that's them reading the menu. Then hold to pull, let go to give line, and stay with the fish. It works on people as well, mostly.";
	// Elder Maren
	case 50: return "Hallowmere? Barley, geese, and arguments about geese. Two hundred souls and one church. The mere it is named for dried up before my mother's time. She said it did not dry up. She said it was drunk.";
	case 51: return "We had the last cart in. Then every dog in the valley lay down at once, and the air over the south-east field came open like a wound. There was a light behind it with no colour. I have been trying to describe that light for a year.";
	case 52: return "Soldiers, from a place with no fields in it. They had a machine that made doors, and they were proud of it. They opened one door too many. What came through to them followed them to us. They were sorry. I believed them.";
	case 53: return "A door with four halls behind it, each deeper than there is ground to be deep in. The first is theirs, all iron and lamps. The second is ours, or was. The third is alive. The fourth is not a place. It is only what the thing sees when it shuts its eyes.";
	case 54: return "The marines called it a contact. The Brothers call it the Dreamer. I call it nothing, because it listens for that. It has no shape of its own, so it borrows. That is why it is never the same twice. It has not yet decided what frightens us best.";
	case 55: return "The body can. I have rung the bell for it myself. Then the stars fall again, and there it is, a little nearer to right. But each time it takes longer. I am old, and I know what tired looks like. Keep tiring it.";
	case 56: return "Somebody has to be here when people come back. You would be surprised how many went down there and found the last stair only because there was a lamp lit at the top of it.";
	case 57: return "Not us. There is good heather up there, and we used to graze it. One morning there was a chain on it, new, with a card. 'With my compliments, until you have company.' I burned the card. I have never known what I was more afraid of, the manners or the hand. It was beautiful handwriting.";
	case 58: return "W, and C, and C. They were on the church door the morning after the harvest, on the inside, and the church was locked. I had them planed off. The carpenter says he goes over that door every spring, and has never found anything on it. He says it without looking at me. People tell you they will save the realm. I should like to meet the first person who said so.";
	// Brother of the Lamp
	case 30: return "The Brothers of the Lamp. We keep one flame burning where the dark comes thin, and we ring the hours so that the hours stay in order. There were thirty of us. The other churches thought we were quaint.";
	case 31: return "Names. Each stone has the name of somebody who died here in their own bed, of nothing in particular. It cannot abide that. An ordinary death is the one thing it has no use for, and it will not step over one.";
	case 32: return "Thoughts, I think. When it turns over in its sleep one works loose, and falls, and lands in somebody's barley. Then it hatches, because a thought down here has to have legs. Stand clear of the light on the ground.";
	case 33: return "Yes. I read it. It is not hard to read, that is the horror of it. It is your own name, in your own hand, and the ink is wet. Everybody who looks sees theirs. I have told the children it says 'Keep Out'.";
	case 34: return "You mean the grafts. Flesh remembers whom it belonged to. One piece is a tool. Two is a habit. At four the wards no longer read you as one of ours. They will not harm you, I have seen to that, but I cannot answer for the people. Cut them out while you can still feel the knife.";
	case 35: return "Every hour. I used to pray that somebody was listening. Now I pray that it is only the one I meant.";
	case 36: return "I did, once. I had the chalk in my hand and the wall in front of me, and I was a good way through the second C. I do not know the letters of it. I know that my arm did. I put the chalk down, brother, and when I turned round to call the others it had gone from the wall, and from my sleeve.";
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
	case 186: return "My mother said it was Water, Cradle, Coffin. The schoolmaster said it was a mason's mark. Tam used to say it in his sleep, just the letters, quite politely, as if he was spelling it for somebody. All I know is they turn up where a path gives out, and if you fetch someone to look, they've gone. So I stopped fetching people.";
	// Old Charcoal Joss
	case 170: return "Nine of us, three stacks, best charcoal in the county. That autumn there was new timber, black, straight as a rule, come up overnight. We never asked. You put it on the fire and it screamed. So we shut the clamps, to keep the noise in.";
	case 171: return "It didn't burn down. It burned in. There was a room at the bottom of the heat with somebody in it, sat waiting, like you'd wait for a kettle. He asked us in. Eight of us thought that was only good manners.";
	case 172: return "Because I was the ninth, and I was nearest to it. I heard them knocking till the Sunday. Then they stopped knocking and began to sing, and it was a good tune, and that's when I ran.";
	case 173: return "There's four pieces: cowl, mittens, boots, ring. We made them for the heat, and the heat got to like them. Old Harl put on all four to go in after a dropped pick. He's the one who's still down there. Says he's never been cold since. Shouts it.";
	case 174: return "The ones that move, or the ones that wait? They're what grows where people were. The hanged ones come down of a night. The big weepers don't, but they lean. Burn neither. I've tried. It only wakes up the rest and gives them something to be cross about.";
	case 175: return "I close the eye that closes. You want advice from a man who's been on fire? When something in the dark offers you a seat, it isn't because you look tired.";
	case 176: return "That's what gets me. Nothing. Grey coat, buttoned. Bit thin on top. He'd one glove, a big one, up to the elbow, and he had it held out like so, as if he'd just let go of something. He said, don't get up.";
	case 177: return "Heard of 'em? I've burned 'em. Three times I've opened a clamp and found three letters laid out in the charcoal, neat as a grave, and three times I've raked it over. They say there's one in the belly of every great beast, black, with a letter on. Three of 'em, and they want putting back, on stands, and then there's a door. And you know my views on doors.";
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
	// Hild Nine-Finger
	case 220: return "The last fire before the top. My people came here in ships, when there was sea at the foot of the hill, and the sea went and we did not. We trade in hide, bone and iron with words in it. We keep one rule: whoever comes to the gate cold is let in. It has cost us, and we keep it.";
	case 221: return "He was here before the hall. White, tall as a mast, and never the same twice. My grandmother left a sheep out for him each midwinter and he left the sheep alone and took the rope. We never knew what he wanted with rope. Ask Ketil how he fights. Ask Orm what he is.";
	case 222: return "The Winter Party. Polite, well fed, and in love with a box that listened. They wanted a base in the cave. I told their captain that the cave was somebody's bed. He wrote it down. He was a man who thought a thing was dealt with once he had written it down.";
	case 223: return "The back gate, north, and keep climbing. Three camps, all of theirs, all empty. When the wind stops, stand by a fire. The mouth of the cave is at the top. There is a long hall of ice first, and then a rope, and nobody I sent has told me what is at the bottom of the rope.";
	case 224: return "Orm puts a word in it. One word, and it goes on saying it. Ice that grows, thunder that comes when it is called. You cannot buy that in the south, and he will not teach it, and if you prise the word out it dies. So look after it. It is better company than most.";
	case 225: return "No. That is what I lie awake with. He was a bad neighbour, no worse. Then two winters ago somebody whistled on the mountain, just once, very high. The dogs all sat down. And he came to the edge of the trees and stood there shaking, like a child who has heard his father's boots.";
	// Blind Orm
	case 230: return "A word that does not wait for somebody to say it. You carve 'ice', and it goes on being ice, all night, whether you are listening or not. That is why we use few of them, and short ones. Imagine a long word that would not stop.";
	case 231: return "For iron: ice, thunder, hail, and the first blow. For bone and hide: the shield, the blood, and the bull. Choose two that talk to one another. Ice and the bull, for someone who likes a crowd. The first blow and thunder, for someone who does not like to stay.";
	case 232: return "A hand, held out, open. My master showed me it once, in flour, on a table, and wiped it away. She said that it does not do anything. It is only answered. Every beast we have a name for has that mark somewhere on it, under the hair, very small, very old.";
	case 233: return "Nobody is said to have made it. It is said whose it is. We say 'the Hand' because we have to say something. There was a glove on it, in the oldest carving. And there is a boy in that carving, holding the glove's other end, looking up. Everyone asks about the Hand. I wonder about the boy.";
	case 234: return "I did not lose them. I gave them back. I looked up, one clear night, to see what was making the stars go out, one, and one, and one, in a line. It was a long way off, and it was a bird, and it had not seen me. I decided at once that I would rather not be able to be sure of that again.";
	case 235: return "They are not ours. I had one under these hands, sixty winters ago; a man brought it down off a thing he had killed. All of mine say something. Ice. Thunder. Ox. That one does not say. It asks. Three runes, two of them the same: put them where they belong and you have asked the whole of it, and then you must stand there and be answered. They say it would save the realm. They do not say from the answer.";
	// Yrsa, the Skald
	case 240: return "They don't. There are eleven songs about people going up to kill the Hoar-Father, and they all have the same last verse, and it's about the weather. But they do agree on how he fights, and I'll give you that for nothing.";
	case 241: return "In four coats. He stops, and shakes himself, and comes up different. White: frost and falling ice. Sparks: he calls the storm, so get off the open floor. Red: he takes hold of you and drinks. Black: he's everywhere at once, so keep moving. Then round again, and never in the order you'd like.";
	case 242: return "Because in the oldest one he's little. Somebody comes over the ice with a basket, and puts him down on the mountain, and says 'stay'. And he stays. That's the whole song. We use it to get children to sleep. I stopped singing it when I grew up and listened to it.";
	case 243: return "The song only says 'a gentleman'. It's an odd word for us. We haven't got gentlemen. I asked my teacher where it came from, and she said the song isn't ours, it was left here. Someone sang it at the door one night while my people were still building the door.";
	case 244: return "There will be. I need a few things first. What do you shout? Did anyone cry? What was the worst bit? And if you could bring me back something he's worn, I'll have you in the first verse with your real name spelled right, and that's more than Ketil ever got.";
	case 245: return "There's half a song. Three beasts, three stones, a letter in each. A door opens and there's something behind it older than the hill, and you fight it, and the realm is saved. That's the first half, and it goes very well with drums. The second half's only the letters, over and over, slower and slower. We generally stop before that. Somebody always wants to go on.";
	// Ketil One-Arm
	case 250: return "Whelps go for the legs, three and four together, so keep a wall behind you. The grown ones throw ice, then come in behind it. The ones with the red mane, don't let them eat: they get up better than they went down. And there's dead men in the ice up there who'll swing if you get near.";
	case 251: return "Dark ice with a shine: it'll take your weight once. Teeth of ice over a doorway: they come down when you walk under, so throw something first or run. And listen for the wind stopping. When it starts again it'll have you off your feet unless you're by a fire.";
	case 252: return "I got a spear in him. Good one, right through. He looked at it. Then he took hold of my arm, not hard, and pulled, and had a look at how it worked. And then he tried to put it back. I've never told Hild that part. He tried for quite a while. He was so sorry about it.";
	case 253: return "He made a noise like a dog that's broken a cup. I've hunted all my life. There's beasts that kill to eat, and there's beasts that are bad. He's neither. Somebody taught him a game when he was small, and went away, and he's been playing it on his own ever since, and it needs two.";
	case 254: return "A larder. That's what I'd call it. All hung up neat, every one of them, and none of it eaten. I've seen a jackdaw keep buttons that way. He's saving them. I think he's got it in his head that somebody's coming back, and will want to see how many he's got.";
	// Private Dahl
	case 140: return "Alatreon. Ranger, archer, friend to most animals and some people. The hood is for the rain. And the wanted posters. Mostly the rain.";
	case 141: return "Walking. I pick a direction in the morning, and if I meet something dreadful I shoot it, and if I meet someone hungry I give them somebody else's lunch. It isn't a plan, but it has never once let anybody down except the people with the lunch.";
	case 142: return "I did, in the spring. For an hour. A thing with nine legs came out of a hedge and I had to hit it with a cheese. So now I keep one on the string. Out, nock, draw, breathe, ease, back. It's very restful. You should see me at weddings.";
	case 143: return "Yours, by the look of what's chasing you. I don't do banners. Good is simple enough: you see somebody under a thing, and you get the thing off them. It's only when you write it down that it goes bad.";
	case 144: return "Four times! Twice for letting other people's prisoners out, once for letting myself out, and once for a goose. I maintain that the goose came with me of its own free will.";
	case 145: return "You're kind to ask, but I'd be gone by breakfast, and I'd have given away your boots. No, I'll turn up. Some field or other, when you've stopped expecting it. If an arrow goes past your ear and hits something behind you, that's me saying hello.";
	case 260: return "Imre Dahl, Private, Winter Party, attached to Fourth Survey. I carried the relay. There's fourteen of us. I say 'there's'. Hild says I can say 'there's' for as long as I like.";
	case 261: return "Third Survey went through a door after a man in a grey coat, and stopped answering. Then a signal came up on this mountain, on their channel, dead regular. We were sent to find it, put a base beside it and wait. Marsh worked out what it was at Camp Two. It's a whistle. It's somebody whistling, very slowly.";
	case 262: return "That's just it. It came from inside the cave, and there was nobody in the cave. There was a hole at the back no wider than my hand, and it came up out of that. And when the beast heard it he'd go and lie down with his nose against the hole, and be good. He'd be so good. For hours.";
	case 263: return "It didn't break in. It learned the door. It did the knock, and Cook opened up. After that it wasn't like being hunted, it was like being kept. It brought us presents. It tucked us in. Every time one of us stopped moving it would sit there, and wait, and then hang them up with the rest.";
	case 264: return "I got up and walked. It watched me go. I think I'd have been dead if I'd run. I got as far as the ice hall, and it made this noise, and I looked back, and it was holding out my hat. I left it holding my hat. I think about that hat more than I think about Okoro, and I hate that.";
	case 265: return "He had orders none of us saw. I looked over his shoulder once. It said: 'You are not looking for Vail. You are looking for whoever Vail writes to.' I said, sir, who's that? And he said, Dahl, if you ever find out, for God's sake don't write back.";
	// Reeve Aldith
	case 270: return "A fortnight ago this was the best corn in the county. Then it came over from the north, very high up, and went round my lord's tower three times, and came down on the top field like the end of the world. It does one field a day. It's very thorough. We've eleven left.";
	case 271: return "I thought hunger, but it doesn't eat. I thought spite, but it doesn't care about us. It burns a field, and it lands, and it looks up at the empty sky as if somebody ought to be there. Then it does another one. I've had dogs like that. I've had one or two husbands like that.";
	case 272: return "Sir Emeric Vambrace. Quiet man. Fair, mostly. Kept hawks. He had a letter at harvest that made him sit down on the stairs. After that he had the great hall scrubbed, and called up the household one at a time, and none of them came home. Then he barred the doors. The kitchen still smokes.";
	case 273: return "Not by the front. There's a stair by the east wall, down to the cellars. Cells, kitchens, worse. It comes up inside. After that it's the hall, and the way up from the hall is the tower, and you'll know who lives at the top of the tower. Take someone with you. Take several.";
	case 274: return "Wystan's been nearest and lived. It breathes a long line, so run across it, not away. When it goes up, watch the ground: it burns where you're going to be. And when it lands it's got to fold itself up, and it's slow about it. That's the only time I've seen it look like something you could hit.";
	case 275: return "I've asked myself. I don't believe he called it. I believe he was told that it was coming, and who was coming after it, and that he'd better have a nice clean house. He used to say there were older families than his. He said it the way you'd say there was damp in the walls.";
	// Wystan, a Shepherd
	case 280: return "All of it. I was on the hill. It came down the valley lower than the church, and it never roared nor anything, not till after. It did the hay, and the byre, and the flock. And it was careful. That's the thing. It went round the scarecrow. It thought the scarecrow might be somebody.";
	case 281: return "It was sat in the ashes, with its wings folded, sort of puffing. I'd my stick. I thought, well, they were my sheep. And I got as near as I am to you, and it put its head down flat on the ground, like that, and shut its eyes. And waited. I didn't know what it wanted. I went home.";
	case 282: return "A collar, grown in at the edges. It's got a tag, like you'd put on a hound, big as a barn door. I can't read. I drew it for the Father in the ash, what I could remember, and he went grey and scuffed it out with his foot. He said it was only somebody's initials.";
	case 283: return "Keep off the straw. When the grass leans toward it, it's breathing in, and you've about as long as it takes to say so. Go sideways. There's the little ones too, in the low fields: they spit, and they come at you in a bunch. Get them near a wall. They're not clever yet.";
	// Father Odo
	case 290: return "I told my lord that the dragon was not a dragon. It is, of course, it is very much one. But I said that it was chiefly a message, and that he knew it, and that he knew from whom. He was quite kind. He asked me to go down by myself, so that nobody would have to be rough.";
	case 291: return "I do not have a name. I have a kind of hole, in a great many books, all the same shape. A guest who hunts. He hunted here before there was a castle, and he stopped, and nobody dared to ask why. Lords have kept a glove ready ever since. I had taken it for a figure of speech.";
	case 292: return "Wystan told you. It is a hand, held out, and under it two words. I will give you the words, since they are only words. 'Return to.' And then nothing. The rest has been rubbed quite smooth, by somebody's thumb, I think, over a very long time. The way one does with a coin.";
	case 293: return "My lord put the household into armour, and shut the visors, and something said thank you. There is nobody inside. They will bow before they strike, and I beg you not to bow back. The great shields only guard the front. The censers must be broken first, or the smoke will hold you for the rest.";
	case 294: return "I have tried. I called them by their names through the grating, all one night. One of them stopped. The under-cook, Matty. She put her gauntlet up to the visor as though to lift it. Then someone rang for dinner. So strike hard, and say a name if you know one. It is the best we have.";
	case 295: return "I used to say that He was everywhere. I now say that He is in this village, on buckets. I find I believe it a good deal more.";
	case 296: return "So it says in a book in my lord's library, in the margin, in a very fine hand. 'W C C: the three that are asked for. By these the realm is kept.' I was comforted by that for years. Then I noticed that it was in the margin of every book. It was in the cookery.";
	// Joan, the Smith
	case 300: return "Greaves, gorgets, the lot. Six years of it. Every buckle on the outside, so you'd need a squire to get you in. I thought that was fashion. It's so they can't get out on their own. I've not slept well since I worked that out.";
	case 301: return "Bulwark's all front: get round him, or hit him so hard his arm drops, and then he's open a good three breaths. The mace-man winds up two and commits on the third, so be elsewhere for the third. Censer's nothing but a pot on a chain, only don't stand and breathe it.";
	case 302: return "From one scale? It's old, it's been hot a very long time, and somebody's looked after it. There's file marks. Someone's trimmed them, tidy, the way you'd do a horse's feet. You don't do that for a monster. You do that for something you're proud of and take out at weekends.";
	case 303: return "Nobody. It isn't forged. There's no seam and no weld. I went up there at dawn with a glass and I looked, and it's got the marks of a hand in it. Squeezed. Like you'd close clay round something's neck. Big hand, but not that big. About the size of mine. That's what I don't like.";
	// Piers, a Squire
	case 310: return "Down below there's the cells, and the kitchens, and a room we weren't to go in. Then the armoury, and the chapel, and the long gallery, and the hall with the two thrones. There used to be one throne. He had the other one made to measure, only he wouldn't say whose measure.";
	case 311: return "Everybody had one! Cook kept her brandy behind a wall that sounded hollow. There's walls like that all over, if they're cracked you can hit them, and if they're not there's usually a stone that goes in. And don't stand under the pots by the gates. If you see a lever, that's Cook's as well.";
	case 312: return "My knight. He's the only one who said no. He said, my lord, I will not wear it unless you tell me who it is for. So my lord told him, in his ear. And Sir Aldous went white, and held his arms out for the straps. If you meet him he'll be the one who doesn't bow. Tell him I polished the other sword.";
	case 313: return "He practised. I heard him through the door. He'd say, 'It has been a long time, sir,' and stop, and then say it again a bit differently. And once he said, 'I've kept the house just as you left it.' But it's his house. It's been his family's for four hundred years.";
	// Harbourmistress Marl
	case 420: return "Lastwater. It was called Firstwater, but we had the sign repainted. That's the harbour wall, that's the quay, and that is ninety miles of salt. There were two hundred boats. The ones that are upside down are houses now, and the ones that aren't, aren't.";
	case 421: return "Out. In an hour, on a Tuesday, in flat calm, with the bells going under the water as it left. I have the time written down. I sent to Hallowmere to ask what they had been doing that Tuesday, and they wrote back that it had been harvest, and something had opened.";
	case 422: return "Crews. They went down with it when it was there, and stood up when it wasn't. The salt got into them first. Fire does very little. They crack, though, if you're firm. And don't stand near one that's been cracked: what is in them has been waiting to be let out for a long time.";
	case 423: return "Forty went aground at the deep end. I walked out and counted. Thirty-nine. I counted again from the other side and there were thirty-nine, and it wasn't the same one missing. Go east until it's pink underfoot, and look at which of them has moved.";
	case 424: return "You'd take the ship off first. Whatever it is, it isn't made of oak. Break the hull and it will want another, and there are always a few spare lying about out there. If I were somebody who was good at breaking things, I should see to those before she got to them.";
	// Tam Oakum
	case 430: return "Same as ever, only slower. A boat that's been dry too long opens up. So does a house. So does a man. I go round and push a bit of rope into whatever's opened. I'm very busy.";
	case 431: return "Some of 'em are lived in. Not by people. The guns still go off, some nights, and there's nobody left to fire them who's any business having fingers. If one turns its side to you, get out from in front of it, and don't run in a straight line, she leads her shots.";
	case 432: return "Same way you get a whelk out. Make it not want to be in there. She'll take all the hammering you've got while it's on, and hardly feel it, so don't lose heart. When it goes, it goes all at once, and then you've a minute or two while she's bare and cross. Use it.";
	case 433: return "More salt. Then brine, black as your hat. Then I don't know. I dropped a line down a crack once with a lead on it. Two hundred fathom, and it stopped, and I went to pull it up, and somebody had tied a knot in it. Good knot, too.";
	// Nonna Brack
	case 440: return "Flensers, dear. Whale-men. They'd just made the first cut when the water went, and nobody came to tell them that was the end of the shift. They throw the hook, and they pull. If you're hooked, go towards him, not away. They never expect it.";
	case 441: return "It gets in and makes itself comfortable. A bit on the boots, you'll be slow. A bit in a cut, you'll be thirsty for a week. When the big one digs, she comes up in a great gout of it, and it lies about after in puddles. Don't stand and admire it.";
	case 442: return "The Cellarage. We kept the winter fish down there, and the wine, and my husband, for a while, till the ground thawed. Then the shelves started being tidied. We none of us tidied them. We shut the door, and it's been opened since, from the inside, very politely.";
	case 443: return "Well, there's a man. I've not seen him myself, and that's rather the point, dear. He's particular. He won't come out for anybody who's all their own work. They say if you've enough of other people sewn on you, you'll hear him cough. In any town. I'd sooner you didn't.";
	// The Tide-Waiter
	case 450: return "It. It always comes back. It's what it does. My father held this post for thirty years, and he had two a day, regular. I've had the one, going out. But you can't say it isn't coming. You can only say it isn't coming yet.";
	case 451: return "Walking. Something with too many feet to be in step with itself. And under that, further down, bells, and under that somebody counting, and they've got to a very big number. And then on some nights it all stops at once. That's worst. That's when it's listening to me.";
	case 452: return "Six of them, with a box on legs. They were ever so excited. They said the water hadn't gone away, it had only gone somewhere, and wasn't that wonderful. Then the box said something, and they stopped saying it was wonderful. They went east. They left me a sandwich.";
	case 453: return "A little one. Followed the big one about like a dog. You never see it in the paintings, people think the painter put it in by mistake and scraped it off. It went the same night. I expect it followed the water. I expect it's looking up at us now, from wherever that is, waiting for us to come in.";
	// Little Osric
	case 500: return "There's a fight in there most nights. It's a good fight. It's got regulars. If somebody brings an axe to it, that's not a fight any more, that's an evening I've got to explain. So, fists. If it's on, get stuck in, and if somebody draws his arm back, step out of the way of it.";
	case 501: return "You wake up about there, where the puddle is. You'll be a bit lighter. I don't know who does that. I've asked. They all looked at their boots, and they were all new boots.";
	case 502: return "Nobody's barred. Everybody deserves a second go. I let a man back in who'd bitten me. One fella's barred. Green hood. Bow. Teeth. If you ask me what he did I'll have to sit down.";
	case 503: return "There was a goose. There was a bet. There was, before that, a roof. I'm not going to say any more. I was fond of that goose. She used to do Thursdays on the door.";
	case 504: return "No. I check. I shout in and ask, every few minutes, and somebody always shouts back that he isn't. You can't say fairer than that.";
	// Fenn Halfchord
	case 510: return "It's called 'The Goose Went Over the Gallows', and it has forty-one verses, and it's about tax. You have to listen to the words. Please don't listen to the words.";
	case 511: return "I stopped once, in the spring. It went ever so quiet. And then, under the floor, something was still humming it. So I came back in on the chorus. We've not spoken of it. It keeps very good time.";
	case 512: return "One. I learned it off the fiddler here before me. It goes along nicely, and then there's three notes at the end that aren't in it, and you want to play them again. He did. I'd leave that one alone, if somebody hums it at you. Hum something else back.";
	// Bet Sorrel
	case 520: return "The Stout, you'll hit like a church falling over, and miss like one. The Comfort takes the hurt off, and the hurry. The Biddy's quick, and thins your skin. Goose Water, you'll run, and you'll hop. It's one or another, love, they don't share. It wears off in four minutes or so, or if you die.";
	case 521: return "It's the ends of all of those. You'll get one of them, and it'll stay twice as long, and I couldn't tell you which. I've stopped looking. It's cheaper. There's always somebody who asks for it twice.";
	case 522: return "Them as has nothing to get up for. Two of the Watch, when they're supposed to be on the wall. A man who's been dead since Lammas, but he pays, so I've not said anything. And a hatstand. We never bought a hatstand.";
	case 523: return "...Nobody's asked me that. Hang on. No, it's gone. I'm fine, love. My feet stopped in the autumn, and I just go along with them.";
	// Mrs. Quill
	case 530: return "I'm who people tell. There's one in every town. Generally they're not very nice about her, and generally they're not very nice about her quietly, and then I hear about that as well.";
	case 531: return "What I've heard. What's hidden, what's hunting you, and what's going on past the gate this very day. If it isn't true I don't sell it. There's plenty of places you can get the other sort for nothing.";
	case 532: return "This was the hangman's house. He kept geese. The last fellow he was sent for said he'd sooner have a drink, and the hangman thought about it, and got two mugs. It's been a public house since. The goose came with the lease.";
	case 533: return "I used to have a boy who listened at the well for me. Good ears. He came to me one evening and said it had asked him what I'd like to know. I paid him off, and sealed the well, and I've not stopped thinking about it. It's a very good question. That's what's wrong with it.";
	case 534: return "I see no gentleman. I see an item of furniture with a quiver on it. It's cheaper than having him outside, where he'd do it to somebody else's roof.";
	// Brother Pascoe, Lapsed
	case 540: return "Two dice each, high man takes it. A tie's mine, it has to be, I've a lamp to keep lit. Two sixes pays double on your stake. Two sixes on a proper stake, and I'll go under the table for something. It's not always been mine, what's under the table.";
	case 541: return "Then it's one throw, for keeps. If you win, you get something as good or better. If I win, I've a new coat, and you've a brisk walk home. I won't take the famous stuff. It has people attached.";
	case 542: return "I'm a man of God! ...Which is to say, I believe in helping things along. If you ever happen to see something you shouldn't in my sleeve, say so, and I'll give you your money back. Everybody else'll hear you say it, mind.";
	case 543: return "We rang the hours to keep them in order. I rang them for fourteen years. One night I dozed, and never rang three. And there wasn't one. It went two, and then it went four. I've been playing for what was in it ever since.";
	// Prior Ambrose
	case 350: return "Nobody knows. That's what he is the saint of. A man came up here to get away from noise, and sat down by the edge, and said nothing for forty years. When they found him he had a finger to his lips. We took it for a blessing. I think now that it was advice.";
	case 351: return "Because of the echo. All gorges have one. Ours used to give you back what you'd sung, a little late and a little sweet. Then it began to answer. Then it began to ask. We stopped giving it words, you see. It only had the ones we gave it.";
	case 352: return "Our names, mostly. Then the names of the brothers we had buried. It does the voices very well. On Tuesday it said good evening, Ambrose, in mine, before I had.";
	case 353: return "The Brother of the Lamp writes to me that something in Hallowmere listens. I wrote back that something here repeats. I think it is one creature. I think Hallowmere has the ear, God help them, and we have the mouth.";
	case 354: return "The Office of Stones. One for each hour of the day that isn't fit to be up in. We said the hours at them, when we said things, and they kept the road ours. Now the top stones are off and I am too old to go round. Put them back on. There was something laid by for whoever did, in the old ring.";
	// Brother Cuddy
	case 360: return "The stone one and the ropes. The log fell there. I took the credit, and I'll thank you to leave it where it is.";
	case 361: return "It went in the comet year, with nobody on it, on a night with no wind. We went and looked with lanterns. It hadn't broken. All the nails had been taken out. They were in a pile, on this side, sorted.";
	case 362: return "I let a line down once. Two hundred fathoms and a lead weight. It went slack, so I hauled up, and there was the weight, and somebody had polished it.";
	case 363: return "You'll be put back. Everybody is. You'll be bruised, and you'll be standing where you last stood, and you'll not remember the bit between. Don't try to remember the bit between.";
	// Brother Tobit
	case 370: return "The Grike! Our cheese cellar. Steady cold, bit of damp, nobody to disturb it. There's a hole in the floor you could lose a church in, so we hung ropes. Then one of the big stones in the end room got up. We haven't been back for the cheese.";
	case 371: return "Take a run and jump at it, and you've got it. It'll swing. Let it swing! Everybody lets go too soon. When it's going your way and it's nearly at the top, jump. Two ropes over the second one, so you go from the one to the other, like a bun going down a table.";
	case 372: return "There's the plate, and what pilgrims left, and what we took in for safe keeping from people who then didn't come back for it. All in the one big chest. And four wheels of the ten-year. If you only have two hands, I know what I'd leave.";
	case 373: return "To keep people out. Nobody looks behind water. You did, though, didn't you, or you will now. I should have put that better.";
	// Brother Lull
	case 380: return "Wethers. Sandstone, by the thousand, lying about in the grass like sheep. The old shepherds said they were a flock, once, and the shepherd told them to lie down and wait for him. Then the stars fell, and I suppose they thought that was him.";
	case 381: return "Moss. The ones that have never moved are mossy on the north side. The others have three tidy cushions of it, on top, as if somebody had stroked them. They're slow. When one draws itself up, don't be next to it. When it reaches behind itself, don't be where you were.";
	case 382: return "He was cellarer before Tobit. He fell from the last rope. He called up to us for three days, very cheerful, asking to be let down some supper. On the first day we buried him. I'd like you to think about the order I said that in.";
	case 383: return "I'm an infirmarian. I've sewn on worse, and with worse thread. Come here to me if the others stare. They stare because they aren't allowed to say anything.";
	// Wren, on Trial
	case 390: return "My mum said I talked too much. She said there was a place for people like me, and I thought she meant with other people like me.";
	case 391: return "The ropes. And the big fall, by the basin, if you stand right under it you can shout anything you like and nobody hears, not even the gorge. I go there on Sundays and shout all of it.";
	case 392: return "Names of birds, mostly. And hello. And once I shouted what I thought of Brother Tobit's singing, and the water STOPPED. Only for a second. Everybody looked at me.";
	case 393: return "What, the thing that answers? No. But I did a drawing of what I think it looks like and I left it on the edge with a stone on it. And in the morning somebody had corrected it.";
	}
	return "";
}
