# QDC: Quake Dungeon Crawler (prototype, round 61)

An overhead, Diablo-style co-op dungeon crawler built on the FTEQW Quake engine.

**New in round 61:**

- **This update is about 9 MB** from round 60. Everybody needs it before you play together.
- **The ground floor of Crake Tower is a good deal larger**: six more rooms, and more of them in there.
- **Storm drakes on the climb.** They circle out in the storm, a few on each side of the tower, and come down at you. They leave when you reach the roof.

**From round 60:**

- That update was about 11 MB from round 59.
- **You see the whole ground floor of Crake Tower.** There were tall walls between its rooms, with black behind them.
- **The picture no longer sways as if under water** at the edges of high places. It happened in the tower, and probably in the Clints too.
- **The orchestral boss music goes round** without seeming to stop.
- **The lightning beam of the monster on the tower** gives up a little sooner once it has hit somebody.

**From round 59:**

- That update was about 11 MB from round 58.
- **The ground floor of the tower has more to it**: a cold store, a workshop and a row of cells, and a second way round to each side.
- **The way up the outside is busier.** More of them on every side, more that jump out, and more of what the doctor has been up to, some of it hung out over the edge.
- **New music for the bosses.** The one on the tower and the ones in the dungeons have an orchestra, a choir and very big drums now instead of guitars.

**From round 58:**

- That update was about 5 MB from round 57.
- **The lift in the tower is a real fight now.** More of them come out of the doors, more again for every hero in the team, somebody leads each lot, and the next lot doesn't wait until you have finished the last.
- **What waits on the roof hits harder** and rests less, and now and then it doesn't stop at one blow.
- **The dragon's castle shuts its doors behind you.** Each time you come back to the Scorched March, from another place, from the dragon or from a saved game, the great door is barred again: go in below, up through the cellars, and through the hall. Coming out of the cellars or the hall for a breath leaves it open.

**From round 57:**

- That update was about 5 MB from round 56.
- **The camera is calm outdoors too.** At the bridges and the waterfalls it comes round a quarter as far as it did, always the same way, and steps back. It does so once, slowly, and then it keeps still. On the climb up the tower it still goes round the corners with you, but it takes its time, and a few steps back round a corner don't turn it back. The rope swings are as they were.
- **The help text makes room for the big map** while that is at the left side, and comes back afterwards.

**From round 56:**

- That update was about 10 MB from round 55.
- **Move the big map aside.** With the big map (**M**) up, the **left** and **right arrow** keys put it at that side of the screen, clear of your hero, or back in the middle. The game remembers it, and it is in the settings too (**O**, Map).
- **The party stays together.** Leaving a dungeon could put some of you at the way out and the rest at the far end of the map. It happened when somebody had taken a step before the others had loaded, and nearly always with three or four of you coming up out of a hole. Now everybody arrives at the same spot, next to whoever is already there.

**From round 55:**

- That update was about 10 MB from round 54.
- **The camera no longer swings round on the roof of the tower.** The fight up there has the usual view from above, and it draws back instead: the nearer you are to the edge, the more of the roof you see.
- **Eye of the Storm pulls now** (Voidcaller, under Storm Call). It was broken, and moved nothing that stood on the ground. The storm drags in everything from well outside it, elites and big ones too, with a blue ring that closes and lightning on whatever it holds. Bosses stay where they are.
- **Everything else that opens a vortex pulls harder**, and the Drowned Arm drags big monsters too.
- **What Follows** (the legendary helm): every second kill gets up again, not every fourth, as a blue ghost of what it was. It fights for you for 20 seconds, and each hero can have three at once. Monsters turn on them.
- **Spare runes have a use.** Traders who take runes out now keep a rune forge: burn runes to change a bonus, add one more, or raise a thing's level. The kind of rune decides what you get.
- **Twelve runewords.** The right runes in the right order turn a plain or blue thing into something special. Torn pages teach them to the whole team, and the runes stay in for good.
- **Fewer chipped runes drop.**

**From round 54:**

- That update was about 5 MB from round 53.
- **Smaller updates.** The source code no longer comes with the game: it is on [GitHub](https://github.com/Hunt3b/QDC), on the main page. The update clears the folders `src` and `maps`, most of `tools`, and `Build code.bat` out of your game folder. Files you have edited there are kept, and so are your heroes and saves.
- **The camera is much calmer in the dungeons.** Over the deep places it comes round a quarter as far as it did, always the same way, once as you walk in, and then it keeps still. In the other big rooms and in a boss's hall it only steps back. The keys go the way you see again.

**From round 53:**

- That update was about 207 MB from round 52.
- **Drops that make you stronger come more often**, with as many things on the ground as before. Each hero has a turn of their own now, and whoever has waited longest is next, so nobody in a team goes a whole evening without. In a team of four it is about two or three times as often as it was.
- **Nailguns can be found.** So can the other guns: monsters never dropped any of them, and now about one piece in sixteen is a gun, more often a kind nobody in the team has. A gun you find has something in it to fire.
- **Guns are compared by what they do in a second.** A nailgun used to look like a very bad grenade launcher.
- **Bosses last longer again**, most of all against a team whose abilities build on each other. They have more life for each hero after the first, and however hard you hit them all at once, no part of the fight is over before it has begun. The strongest team should need two and a half minutes or so. Every time a boss has lost another quarter of its life, everybody gets some health and a medkit, and in a dungeon the team gets a life back, or two for three heroes or more. A hero alone will hardly notice the difference. `qdc_boss_least` (below) turns it up or down.
- **The dragon has more to do** when strong heroes come. In its lair and when it comes over the country: what worked last time may not be enough.
- **A map of the whole country.** Press **J**, or keep turning the wheel when the big map is as far out as it goes. It shows which place lies next to which, and the roads between them. It starts as plain ink, with what the signposts talk about. Every place you go to gets its color, and what nobody has told you about isn't on it until you have been there. A red banner shows where you are. It puts itself away when something hurts you. Country you walked in before this update is colored already. Dungeons you did before come onto it at your next visit.
- **Tidy your chest.** Drag things to where you want them in the chest in Hallowmere, or straight between it and a place in your pack. Drop one thing on another and they change places. A click still takes it out.
- **The Hoarfell** has two ravines across it now, five ways over them, and a waterfall that has never frozen.
- **The Weathering** has two gorges, a stone bridge, a rope bridge and four of logs.
- **The Tithewood**: the drowned lake lies under a cliff, with water coming down on both sides of the chapel door, and there are footbridges over the beck.
- **The Scorched March**: the moat is deep, and it isn't water.
- **Somebody has moved in on the crag in the Clints.** There is a light at the top of it now, a sign beside the door, and a storm that never leaves. It is a long way up. Take a friend, and something sharp: what you can cut off up there, you can keep. Nobody else in the country has parts like those, and he won't be easy to part from them.
- **The camera followed you round the roof up there.** (It doesn't any more: see above.)
- **Two grafts, the gun on the back and the one that throws pods, work out of doors.** Until now they only did in the random levels.
- **The dungeons go down.** All fifteen have rooms round a chasm now, with bridges over it and something pouring down the walls, and flooded halls that fill from the back.
- **If it glows or bubbles, it hurts.** Lava, slime, brine, blood and the rest of them bubble and have a bright line of light all along the bank, below ground and in the open. Water that is safe to stand in is calm, and you see the bottom. The maps go by it too: what hurts has the color of its glow, and safe water is blue. The two pools in some of the Cellarage's caves looked like brine and never were, so they are water now.
- **The camera swings round** where there is something to see, and in the big rooms below ground it draws back and turns, for each player on their own. The settings (**O**, View, "Camera moves by itself") switch it off.
- **Paste to join.** Copy the room name or address your friend sent, choose **Join a friend** and press **Ctrl+V** (or click **Paste**). You can copy the whole message: the game picks the address out of it. **Ctrl+C** copies what is in the box.
- **Back to the main menu while you wait for the host.** Click it, or press **Escape**. The host sees at once that you have gone, and doesn't wait for you.
- Your saves and quests are as they were: everybody and every door is where you left them.
- **At the ropes in the Grike the camera comes round**, so that you swing across the screen and see where you will land. A key or button you are holding goes on the way it went. The same setting as above switches it off.
- **Smaller, shorter messages.** What the game tells you along the bottom of the screen (a level gained, a boss waking, a door that wants a key) is about a quarter smaller and goes away about twice as fast, and so do the lines at the left. **Message size** and **Message time** in the settings (**O**, Text and bars) make them larger or smaller and longer or shorter, with one shown there to try it on. The shortest still leaves time to read a long one.
- **The big map (M) shows more**: about half as much again from top to bottom. Hold **Alt** and turn the wheel while it is up to see still more, up to a whole country at once, or to come closer. The game remembers what you chose.
- **You will know when a legendary falls.** A pillar of golden light shoots up out of the floor with a sound of its own, and a beam stays over the thing until somebody picks it up. Everybody in the game sees and hears it. It works for the ones out of chests too, which used to fall without a word.
- **Nobody is dragged off the map any more.** Stand at a road, a hole, a portal, a slipgate or any other way out and a small box asks first: **Y**, or a click, and you go. In a team your friends are asked too, and it waits while they finish looting or sewing. They press **Y** when they are ready, or **U** for not yet. **U** also calls it off, and so does walking away. Somebody who hasn't touched anything for half a minute, or who has lost their connection, gets ten seconds' warning and then doesn't hold you up. Both keys can be changed in the settings (**O**, Keys).

**From round 52:**

- **Grey Wethers break into stone.** They were coming apart into rocket launchers.
- **A moon over the lake.** It hangs in the sky of the open country, and the mere at Marrowby and other open water mirror it. The clouds drift about a fifth as fast as they did, in the sky and in the water.
- **Never lose sight of each other.** A hero behind a wall or anything else now gets a green outline, in every level: yours and your friends'. In first person you see your friends' outlines through walls too.
- **The Prince of Mirkwood is louder**, as he always felt he should be, and you still hear the wind and the water round him.
- **Days and nights.** Monsters in the open country are stronger by night, and worth more experience. A day and a night take 24 minutes of play. The hour stands on the small map, the light, the haze and the sky go with it, and everybody in the game has the same time. A saved game remembers it. `qdc_day_minutes` makes the days longer or shorter (0 stops the clock), `qdc_night` sets how much stronger the monsters get (1 as intended, 0 not at all), and the host can type `qdc_time 22` in the console to turn it.
- **Friends no longer get stuck on LOADING** when the host sets off while they are still joining. The game waits a moment for them.
- That update was about 13 MB from round 51.

**From round 51:**

- **A large chest at the end of every dungeon.** There is one by the way out, or where the boss at the bottom has died. It holds a piece of gear for every hero in the team, picked for them and stronger than what else drops there, with runes, gold and a real chance of something rarer. The best corners of the country have a smaller share of the same.
- **Every boss leaves one too**, on top of what it dropped before.
- **Bosses last longer.** How much health they have now also goes by how hard your team hits, so strong heroes no longer end a fight in seconds. Good gear still makes it shorter. They hit a tenth harder as well. `qdc_boss_time` (below) turns it up or down.
- **The slipgate in the fields outside Hallowmere is cold.** But somebody left one light on beside it. Bring your own copy of Quake.
- **In that level the camera turns by itself**, to whichever side sees you best. **B** turns it by hand, and the settings (**O**, View) switch it off. (Since the older maps were done up, it also swings round at the bridges and falls out in the country.)
- **Somebody has been singing in the open country.** You hear him before you see him. He would like it known that he is very brave.
- **The drove road north doesn't go straight to the snow any more.** There is grass first, and there are stones, and some of it isn't there at all, so mind the edges.
- The brothers take in guests. They don't say much. Ask them why.
- Cheese goes up and down that valley by basket. Cheese isn't particular who it travels with.
- Somebody has been taking the top stones off the cairns.
- They say you should never look behind a waterfall. They say it rather quickly.
- **Better water**, in every zone and below ground. You see through it to the bottom, it carries the moonlight and spreads rings where somebody wades, and in the open it mirrors what stands beside it. The beck in the Tithewood runs. **Water** in the settings (**O**, Graphics) goes from Full to Simple, which leaves out the mirrors, and a game that runs slowly does so by itself.
- **You can't walk into the mere at Marrowby any more.** The jetty, and the way to Joss's door, are as they were.
- **Rename your heroes.** Choose one on the title screen, then **Rename hero**.
- **Old heroes that went missing come back.** Since round 42, somebody who had played alone and also in a friend's game could join that friend and never get the hero they had there. Join once more and it is added to your title screen, beside the ones you have. Leave to the title screen to choose it.
- **The host is told** when heroes from before round 42 are still waiting and the game can't tell whose they are.
- That update was about 145 MB from round 50, most of it the new country and its textures.

**From round 50:**

- **Most doors are shut now**, in every town. Click one to open it. Some are locked, and you can tell which ones have somebody in.
- **There is supper on**, in the houses that can afford it.
- They say the fishing is good at Marrowby. They say it quietly.

**From round 49:**

- **Not everybody leaves their door open.** Two doors in Hallowmere are shut. Click one to open it, and again to shut it behind you. The owners may have opinions.

**From round 48:**

- **The towns run faster.** They had slowed down when the houses opened, because the game drew every pot and roof near you, seen or not, and drew them again for the shadow of every lamp. Now it leaves out what you can't see. Shadows can go back to Full (**O**, Graphics) if you had turned them down.

**From round 47:**

- **You can read what people left behind.** The pages lying about, and what is written on boards and in books, come up in larger, light letters on a dark panel. They used to be dark on brown, and hard to make out.
- **You don't have to stand still for it.** It stays up long enough to read while you walk on or fight, and waits while another window is open. **X** puts it away.
- **The other messages above the bar** are larger and lighter too, and stay a little longer.
- This update is about 7 MB from round 46.

**From round 46:**

- **People have started leaving their doors open.** Not everybody will be pleased to see you.
- **There are pots.** Nobody has ever asked why they get broken.
- **Old Charcoal Joss has gone home.** Ask by the water.
- **This update is about 25 MB** from round 45.

Things people have been saying:

- *"Long Marget says it must be a very big lamp."*
- *"It's dangerous to go alone. It's worse for the crockery if you don't."*

**From round 45:**

- **The traders in Hallowmere stay when you press Continue.** Since round 42 their stalls could stand empty afterwards, as if nobody had ever beaten the campaign. If that happened to your game, they come back the next time you continue it.
- **The country has begun to notice you.** If every bird goes up at once, keep moving. If somebody rings the bell, stay in town.
- **One of the houses in Hallowmere has been mended.** It is a good roof. It keeps nearly everything in.
- That update was about 13 MB from round 44.

**From round 44:**

- **The four stone heroes are gone from the square in Hallowmere.** Nobody needs them any more: you pick a hero on the title screen, and somebody who joins without one clicks a card or presses 1 to 4.
- **Heroes and saves carry on as they were.**
- That update was about 14 MB from round 43, and about 51 MB from round 42.

Things people have been saying:

- *"There's a lamp down past the stalls, in the corner where the walls meet. My husband goes to see to it. It takes him till two in the morning."*
- *"I've been a watchman nine years and I've never once been down that alley on duty."*
- *"I'd wear my second-best coat, if I were you. I would now, anyway."*

**From round 43:**

- **The four levels under the town grow with you now**, and so do Hallowmere's and Marrowby's own fields. New heroes find them as they always were. Heroes who come back later find a real fight there, and loot that is worth picking up.
- **Shops sell what fits your team's level** from the first time you see them.
- **Parcels can always be handed over**, also when the same person has other work for you, and you can give one back to whoever gave it to you. When you have several jobs from one person, the finished one is paid first.
- **Gems for a job count only in the place the job is about.**
- **Hallowmere no longer offers jobs for its traders** while their stalls are still closed.
- **You can see what runs along the floor.** The rings the great ones send out when they come down are drawn as clear lines now. Red ones hurt. Yellow ones also knock you off your feet. Jump over both (**Space**).
- **All the warnings on the floor are drawn**, also when there are very many at once. The oldest ones used to go missing.
- **The heaviest blows no longer kill strong heroes outright.** They grew twice with the danger of a place.
- **That update was about 44 MB** (about 134 MB from rounds 37 to 40), because the maps were packed into smaller files. Later updates are smaller for it.

Things people have been saying:

- *"There were always four stones in that hall. I counted them again last week and one was lying down. It wasn't me that did it."*
- *"Count the sheep? I do count them. It's when they're all facing the same way that I go in and shut the door."*
- *"He used to go up and light it, every night. Somebody lit it on Tuesday."*

**From round 42:**

- **Your heroes live on your own computer now.** Pick one on the title screen, make a new one, give them a name, or delete them. There is room for twelve, in any mix of classes. The hero you picked goes with you into any friend's game, and what they find there comes home with you.
- **The story stays with the host.** How far the campaign is, its jobs and its Nightmare step are saved on the computer that hosts.
- **Your old heroes move by themselves.** The host's own are on the title screen the first time the game starts. Each friend's come over the first time they join the old host's game, so host once for everybody. Whoever hasn't come yet can wait as long as they like. The old save is copied first, to `qdc\data\qdc_save_before42.txt`.
- **What you had put aside for another class is a hero of its own now**, with the same level.
- **A hero keeps their class.** To play another one, make another hero.
- **The porch is still there.** Your heroes stand in front of it.

**From round 41:**

- **Ask people if they have any work.** Somebody with something on their mind has a mark over their head. A team can have three jobs at once. They are listed on the left, marked on the map and saved with the campaign. When a job is paid, everybody in the team picks one of three things, and it isn't always a thing.
- **The country outside Hallowmere is wider**, and what lies about in it changes with every trip. Look into holes. Some of them have a floor, and some of them have another floor.
- **Losing all lives below ground** starts the same floor again, not the whole way down.
- **Big things hit the ground harder.** Some of the great ones can knock you off your feet when they come down. A ring runs out from it along the floor: jump over it (**Space**).
- **Saves from every earlier round go on working.**

Things people have been saying:

- *"They knock, down there. In the mountain. My grandfather said you should never knock back. He also said they were small."*
- *"The sea went out one summer and didn't come back. It left the salt. Something didn't go with it."*
- *"I don't mind what anybody sews on. It's only that I shut the door now, when I see one with the full set. Everybody does. Well. There's one gentleman who doesn't."*
- *"If there are two bowls, mister, that's a question."*

**From round 40:**

- **The portals back to Hallowmere no longer start the campaign over.** In rounds 38 and 39, going home by one forgot the story so far and the Nightmare step. Heroes kept their level and gear. If it happened to you, the campaign from before is still in `qdc\data\qdc_save_old.txt` on the host's computer: close the game and copy that file over `qdc_save.txt`, before you start another new game or go home by one of those portals again.

**From round 39:**

- **Your saved heroes come along.** They keep their level, skills and things. What they wear is brought down to the new limits below, so expect to hit less hard and heal less. The game first copies the old save to `qdc\data\qdc_save_before39.txt` and never touches that copy again.
- **It is a good deal harder.** Monsters and bosses last longer and hit harder from the first level on, and more so with every hero in the team. For an easier game, turn `qdc_enemy_health` and `qdc_enemy_damage` down (below).
- **The country grows with you.** Everything out of doors, and the caves there, rises with the team's level. Each place has the least it will ever be. The four levels under the town stay as they are.
- **About a third of the loot, and more of it for you.** Fewer pieces drop, and they fit the classes that are playing more often. Purple is now really better than blue from the same place. Less gold, too.
- **Legendaries are rare.** A long time without one makes the next more likely.
- **Sets turn up less often**, and in more places than before.
- **Fewer medkits, more rockets.** Rockets and grenades now come at a rate that fits the launchers you find, and what the team carries counts.
- **Life steal is weaker**, on gear and in skills, and all of it together gives back no more than 4% of your health in a second.
- **Damage, speed and critical chance from many items** add up to a little less than before.
- **Nightmare is for the fight, not for levels.** Each step gives 3% more experience, up to ten steps.
- **The character screen (C)** shows what your armour stops in the place where you are, and life steal to a tenth.
- Old Charcoal Joss swears that some of what is lying about down there wasn't there last week. A saint who can't stand to be touched. A purse that isn't quite empty. A watch nobody has dared to wind.

**From round 38:**

- **See who has joined.** **Host co-op** on the title screen lists everybody who is connected, by room name or by address, and who is still loading. Your friends see the same list while they wait.
- **Joining at the title screen is quick.** Friends no longer fetch a file from the host that they already have, which could leave them on the red loading screen.
- **The chest in the town no longer ends the game.** Opening it with something in it could throw everybody out. A full pack or chest is also sent to friends far away in parts.
- **No more changing class by accident.** The game asks first. Each class keeps its own weapons and skills: change back and they are in your hands again. Armour and rings stay on.
- **People talk when you click them**, like opening a chest, and not when you only walk past. The window is smaller. **X** talks to whoever is beside you.
- **A portal back to Hallowmere** in every other town.
- **Back to the title screen.** When a room can't be found, or the host has gone, you are back on the title screen, which says why and keeps the name you typed.
- **Esc** opens a small menu: settings, leave to the title screen, quit.
- **Borderless** full screen: settings (**O**), Graphics, Screen.
- **The big map (M) remembers the newer country** too.
- **The wards of the town leave players alone**, whatever you have sewn on.

**From round 37:**

- **The Hoarfell and the other new country are slightly harder**, a clear step above the older late places. They suit heroes of about level 13 to 15 at the foot of the mountain, and get more dangerous from there.
- **What you find there gets better to match**, a little with every place, on the ground and in the shops.


**From round 36:**

- **A title screen.** The Q and the letters, rusted nearly through, over a porch in the Tithewood at night: Old Charcoal Joss in his rocking chair, a ranger beside him sharpening an axe, and things in the sky. Start, continue, join, settings and quit are in the lower right corner. The ranger, like your heroes, comes from your own copy of Quake.
- **The Hoarfell and Skarhold.** North, across the fields, there is a mountain, and a small outpost of people who never went home. They sell and make things that are found nowhere else: weapons, talismans and pelts with a rune in them, and each of the seven runes does something no other item does. Above them is a climb in the snow, camps that were left in a hurry, and two levels of cave that are different every time. Keep near a fire when the wind drops.
- **Another country.** It isn't on a signpost. There is a town, and a castle with several levels, and people who will tell you what has been burning their fields.
- **Epic sets.** Three of them, harder to find and slower to put together than the others. They change how you fight, and some of them cost you something.
- **Three letters.** People talk about them. Something keeps writing them where a passage stops or a path gives out, and it isn't always there when you look again. What the team finds of them is shared by everybody and saved with the campaign (character screen, **C**).
- **Ten more people to talk to**, seven new pieces of music, and saves from earlier rounds go on working.

**From round 35:** a chest in the town for your gear, items that can always be picked up, red outlines only behind things, and a mouse that stays in the game.

**From round 34:** smaller words, faces and medkits, a thin red outline instead of a red body, and no more red woods.

**From round 33:** walking and shooting through friends, Nightmare, a minute to get somebody back up, a shotgun for everybody, a clear font, arrows for better and worse, an inventory you can drag things about in, your own keys, monsters seen through walls, and fairer fights.

**From round 32:** packs, chests and events that are dealt out afresh in the country, a pack that tidies itself up, and solid ground.

**From round 31:** everything on the floor can be picked up, resistances (on the character screen, **C**), and trees, rocks and proper craters in the country round Hallowmere.

**From round 30:** belts, a character screen on **C** with your hero to turn round, more places and people to find, and saved games on **B** in the town.

**From round 29:** dry surfaces that look dry, torches on the walls, announcements you can read, faces beside what people say, and people in both towns who answer questions (**X**).

**From round 28:** walls and floors drawn four times finer, with "Sharper textures" in the settings (**O**) to go back to the old ones at any time.

**From round 27:** the constant flicker is gone, and walls and trees no longer open up through a grid of dots.

**From round 26:** steadier reflections, walls that are solid from end to end, and chests that open when you click them and no other way.

**From round 25:** bolts that sound like arrows, and **Smooth edges** in the settings (**O**), which draws the picture larger and shrinks it.

**From round 24:** solid walls inside rooms, reflections in wet floors and blood, shade in corners, colours for every place, and chests that groan. **Extra effects** in the settings turns the new graphics down, and a game that runs slowly does so by itself.

**From round 23:** solid pillars, no more gaps that are too narrow, traps that keep quiet until they have you, and mines that can be shot.

**From round 22:** slower growing elements and effects, armour that protects instead of hurting, runes that can be joined and taken out again, a fourth ability for every class on **T**, and smaller bolts.

**From round 21:** items that compare themselves, the Tithewood as a real forest, a congregation in the caves, crossbow bolts and hot iron instead of lasers, and the horrors and townsfolk sculpted again.

**From round 20:** the full-screen map on **M** that remembers where you've been, item names that never overlap, settings and saves that survive a new version, signs for which key you need, shorter ways back, a gentler start, and something else that is out there.

**From round 19:** the Tithewood at the end of the south road, its three caves, item sets, Marrowby on the far side, rumours, and new music for all of it. See [Item sets](#item-sets).

**From round 18:** walking while you fight, height counts up close, friends' health and a shared map, saved games (**B** in the town), parts sewn into weapons, better loot on later runs, and shadows. If the game runs slowly it turns shadows, relief and glow down by itself and says so.

**From round 17:**

- **Grafting.** Named monsters show a part that isn't theirs, and so does the boss when it dies. Kill one, stand by the opened body and hold **G** to cut the part out and sew it on. There are twelve: three arms, three pairs of eyes, three hearts and three things for your back. Each gives you something, takes something, and costs 8% of your health.
- **It changes how you're treated.** With one or two parts the townsfolk stare. With three the vendors charge 40% more. With four, **G** lets the beast out for 12 seconds.
- **A nemesis.** A monster that kills you gets a name, tears off one of your grafts (or takes your weapon if you wear none), uses it, and leaves. It comes back on a later level or a later run, stronger, changed by how you last fought it, and talking about it. Kill it and what it took is yours again, better than it was. In co-op it can wear parts from several of you.
- **It remembers.** The nemesis is kept in `qdc\data\qdc_nemesis.txt` on the computer that hosts, so it is still out there after the game has been closed. Only killing it ends it (or deleting that file).
- **Stamina.** Running empties the bar above your life, quickly with monsters after you and slowly without. Run it dry and you walk until a third is back. Running is free inside the town.

**From round 16:** rooms stay hidden until you reach them, Outpost 9 is dug into a cave, rooms are less square, finer bodies and scenery, an iron axe for a pointer, and new music for the last boss.

**From round 15:** levels planned by hand, The Hollow Star, blood and pieces to match the monster, loot names on Alt, automatic ammo and medkits, team healing for the Voidcaller, and a live portrait. If the visions in level 4 are too much, switch off "Madness effects" in the settings (O).

**From round 14:** heroes made from the original Quake ranger (he comes out of your own copy of Quake the first time the game starts, and is kept in `qdc\data`), solid walls, bridges, traps that are part of the building, and a jaw full of blood for a life bar.

**From round 13:** grimier heroes who are growing things, and a country outside the town twice the size.

**From round 12:** rooms with an upstairs and a downstairs, lifts, more scenery with its own lights, monsters that grow with the team, and a smaller status bar (size in the settings, O).

**From round 11:** every wall drawn from both sides, a Quake-style status bar and inventory, distant voices in the Flesh Temple.

**From rounds 9 and 10:** sprint, first person (V), co-op by room name, an axe for a pointer.

**From round 8:**

- **Chests.** Supplies and treasure are locked up instead of lying on the floor. Click a chest to open it. A few have been rigged.
- **Six new traps**: fireballs from faces in the walls, crushing walls set off by floor plates, grates that breathe fire, lightning fences, mouths in the floor and tentacles.
- **Scenery**, most of it horrible, and most of that in the Flesh Temple: flayed men on crosses, skins on frames, bodies on chains, faces in the walls. Each level has its own.
- **The Flesh Temple is worse.** People begging in the music, crosses turned upside down, and rooms where the walls and the ceiling bleed.
- **New music in the four levels and for the boss.** Outpost 9 is electronic and nearly three minutes long, the Sunken Dungeon is ambience with hardly a beat, the screaming is all in the Flesh Temple, the fourth level pounds, and the boss brings a riff.
- **Skill points come more slowly again.**

**From round 7:** a model for every weapon, swings of their own for one, two and two-handed weapons, and music that changes at the town gates and for bosses.

**From round 6:**

- **Hallowmere**, a walled medieval town in open country, with the portal in its square. Its people wander about and will tell you what happened.
- **The country outside the gates**: fields, marsh, graveyard, forest and the place where the marines came through, with five new kinds of monster and stars that fall out of the sky and hatch.
- **Hero levels, a skill tree and three abilities** for each class, on E, R and F. K opens the skills.
- **The Hexblade fights with two weapons.**
- **A different boss every time**: seven kinds of horror stitched together at random, or the Furnace God.
- **Corridors, caves and odd-shaped rooms** between the halls.
- **Slower power curve.** Weapons grow less, monsters grow more, and every run is harder with better loot.
- **Item comparison**: hover over anything in the inventory or a shop to see what you would gain and lose.

**The basics:** a town, four random levels (Outpost 9, The Sunken Dungeon, The Flesh Temple, The Hollow Star and its boss), four classes, keys, switches, traps, secret rooms, a grimy inventory and a see-through minimap.

## Set it up on Windows (about 10 minutes)

You need: this folder, the FTE engine, and the `id1` folder from your own copy of Quake.

1. **Put this folder somewhere simple**, for example `C:\QDC`.
   (On GitHub: green **Code** button, **Download ZIP**, then unzip it to `C:\QDC`.)
2. **Get the FTE engine.** Go to <https://fteqw.org>, download the **Windows 64-bit** zip,
   and copy the `.exe` from it (named something like `fteqw64.exe`) into `C:\QDC`,
   next to `Play QDC.bat`.
3. **Copy your Quake data.** Find your Quake install and copy its `id1` folder
   (the one with `PAK0.PAK` and `PAK1.PAK` in it) into `C:\QDC`.
   - Steam: right-click Quake, **Manage**, **Browse local files**. The `id1` folder is there.
   - GOG: usually `C:\GOG Games\Quake\id1`.
   - No Quake? The free [LibreQuake](https://github.com/lavenderdotpet/LibreQuake) data works too: use its `id1` folder instead.
4. **Double-click `Play QDC.bat`.**

Your folder should look like this:

```
C:\QDC\
    fteqw64.exe          <- from step 2
    id1\                 <- from step 3 (never shared, never committed)
    qdc\                 <- the game code, maps and art (already built)
    Play QDC.bat
    Host co-op.bat
    Join co-op.bat
    default.fmf
    tools\               <- what the .bat files above start with
```

## Controls

These are the keys to begin with. Change any of them in the settings (**O**, Keys).

| Input | What it does |
|---|---|
| Left click on the floor | Walk there (hold to keep walking toward the cursor) |
| Left click on a monster, crate or barrel | Get in range and attack (hold to keep attacking) |
| Right click | Fire your found weapon at the cursor, or the old shotgun when you have none or it is empty |
| Mouse wheel | Look from closer or from further off |
| Shift (hold) | Sprint, while you have the breath for it |
| G (hold) | Cut a part off a named monster's body and wear it. With four parts, press it anywhere else to let the beast out |
| W A S D + left click | Walk one way and attack toward the cursor |
| H (hold) | Cut the part off and sew it into the weapon in your hand instead |
| C | Your character: drag to turn them, wheel to come closer |
| Ctrl + left click | Attack where you stand, toward the cursor |
| V | First person on or off |
| Left click on a loot label | Walk over and pick it up. Gold, ammo and medkits are picked up just by walking over them |
| Alt (hold) | Show the names of everything on the floor |
| Left click on somebody in a town | Walk over and talk to them |
| X | Talk to whoever is beside you, or say goodbye. Or put away what you are reading |
| Space | Jump. Hold the mouse button across the gap and press Space at the edge |
| I or Tab | Open or close the inventory |
| E, R, F, T (or 2, 3, 4, 5) | Your four abilities, once learned |
| K | Skills: spend a point each time you level up |
| 1 or Q | Use a medkit |
| M | Show or hide the big map, over everything |
| Alt + mouse wheel | Show more or less of the big map, while it is up |
| Left and right arrow | Move the big map to that side of the screen, or back to the middle, while it is up |
| J | The map of the whole country. **Alt** and the wheel go from the big map to it and back |
| Y | Leave the map, at a way out. Or: ready, when a friend asks |
| U | Not yet. Or: call it off |
| N | Show or hide the small map in the corner |
| O | Settings, in groups: camera, map, text and bars, graphics, play and sound, team and difficulty, keys |
| W A S D | Walk directly (optional) |
| F1 | Hide or show the help text |
| Esc | Menu: settings, leave to the title screen, quit |
| ~ | Open the console |

In the inventory: left click an item to equip it (or take it off), right click
to drop it (or sell it, at a vendor). Or drag it: to another place in the pack, onto
your hero, or out of the window to drop it. Click the number of your medkits, rockets
or nails to drop some for a friend (there can be keys for that too). Hover over an item to see its stats, what
would change if you put it on, and what you are wearing now.

**Moving the minimap:** press O, pick Map, then drag the minimap anywhere with the mouse.
The sliders change its size, how solid it is and how much it shows. Settings are
remembered in `qdc\data\qdc_settings.txt`, with a copy in `%APPDATA%\QDC` so that
a new version of the game finds them.

**First person** (V) puts you behind the hero's eyes. The mouse looks around,
W A S D walks, left click attacks (hold it to keep swinging) and picks up what
you are looking at when it is close, and right click fires the found weapon.
Everything else is the same. Friends can each use the view they like. The view
goes back overhead while you are dead.

**Sprint** is 1.7 times walking speed, with the mouse or with W A S D. Switch
on "Always sprint" in the settings and Shift slows you to a walk instead. It
costs stamina: the thin bar above your life. A medkit gives you all of it back.

## Grafts

| Part | Gives | Takes |
|---|---|---|
| Shambler Arm | Heavy attacks throw lightning | That hand can't hold a weapon |
| Butcher's Saw | Heavy attacks send a saw blade out and back | That hand can't hold a weapon, swings cost stamina |
| Soldier's Gun Arm | Fires at whatever is near by itself | That hand can't hold a weapon, the noise wakes things up |
| Stitched Eyes | You see monsters through walls, and hurt the unaware more | Bright light blinds you |
| Hunter's Eyes | More critical hits | No minimap |
| Hatched Eyes | Some blows miss you | The dark closes in |
| Second Heart | You get up once a level after dying | Monsters hear it beating |
| Furnace Heart | Everything near you burns | Wounds no longer close by themselves |
| Hound's Heart | More stamina, and kills refill it | You take 12% more damage |
| Scrag Wings | You glide, and traps hurt less | A quarter less armour, thrown twice as far |
| Vore Legs | Throws pods that hunt monsters | You walk 10% slower |
| Spines | Whatever strikes you up close is hurt | Medkits heal half as much |
| Drowned Arm | Heavy attacks drag what is in front of you closer | That hand can't hold a weapon, a quarter less gold |
| Widow's Eyes | More damage to anything burning, poisoned or frozen | Attacks are 10% slower |
| Enforcer's Cell | A field swallows one blow whole every few seconds | Each blow it swallows takes your stamina |
| Carapace | Armour, and nothing pushes you about | Half the stamina |

**Into your weapon.** Hold **H** at the body and the part goes into the weapon in your
hand. What it does there is something else, and the card at the body says what: lightning
or saw blades on heavy attacks, fire, life steal, speed, health for every kill. It costs 4%
of your health while you hold the weapon, and the part can't be taken out again. The vendors
don't mind it, because it isn't in you.

Things *of the Surgeon* make every part you wear a grade or two better.

What you wear is shown beside the inventory. Right click a part there to tear it
out. A better or different part in the same place drops the old one.

## Classes

Pick one when you make a hero on the title screen. If you join a friend without having a hero, pick one
in the town: click its card, or press 1 to 4. That makes your first hero.
Then step into the portal in the middle of the square.

| Class | Weapons | How it plays | Health | Extra |
|---|---|---|---|---|
| Warden | Great axe, cleaver, mace | Slow swings that hit a wide arc | 200 | 3 armour, slightly slower walk |
| Hexblade | Two longswords, or a Hellblade | Quick swings, one from each hand | 150 | Heals 3% of damage dealt, 2 armour |
| Voidcaller | Rune Staff, Storm Rod | Lightning that jumps between enemies | 110 | Mid range |
| Stalker | Bolt Caster, Repeater | Iron crossbow bolts | 120 | Long range, +10% crit, faster walk |

**Two weapons.** The Hexblade can hold a one-handed weapon in each hand
(Longsword, Cleaver, Mace). The off hand hits for 70% and quickens both. A
two-handed weapon takes both hands and has stronger bonuses.

Every third attack in a row is a heavy one: the third pip lights up and says
HEAVY READY.

## Levels, skills and abilities

Killing things earns experience. Each level gives a little health and damage and
one skill point; expect about six in your first run through
the four dungeons. Press **K** to spend it. Skills open at certain levels, and each can be raised five times.

| Class | E | R | F | T |
|---|---|---|---|---|
| Warden | Whirlwind | Ground Slam | War Cry | Iron Oath |
| Hexblade | Blood Dash | Hell Blades | Blood Nova | Blood Price |
| Voidcaller | Frost Nova | Blink | Storm Call | Circle of Mending |
| Stalker | Volley | Shadow Roll | Rain of Bolts | Grave Shroud |

The ones on T help instead of hurting, and the skills under them add to that:

- **Iron Oath**: you and your friends take less damage for 9 seconds, and the monsters turn on you. Later it heals, and strikes back.
- **Blood Price**: pay a tenth of your health to attack and move faster for 10 seconds. Later it adds life steal, and kills make it last.
- **Circle of Mending**: pale light on the floor that heals everyone in it and quickens their attacks. Later your hits heal the worst hurt hero, and the fallen get up inside the circle.
- **Grave Shroud**: fade from sight for a few seconds, and monsters lose you. Attacking ends it. Later that attack hits much harder, and friends nearby get faster when it ends.

The other skills in each tree make you stronger all the time or change what
an ability does.

## Hallowmere and the country around it

Click on somebody to talk to them, or press **X** beside them. Elder Maren, by the portal, tells the story
from the start. Click a question or press its number, or ask what else is on their mind. **Esc**, **X** or walking away ends it.
A hero keeps the class they started with. For another class, make another hero on the title screen.

You are safe inside the walls: the wards on the gates strike down anything that
follows you in. Outside, every direction is different: farms to the south, marsh
to the west, graves to the north, forest to the east, and the marines' dead
portal to the south-east. Beyond them an old track circles the whole country, and
the worst places are along it. There is treasure in each. When a ring appears
on the ground, a star is about to land in it. You don't have to go out there at all.

## The Tithewood and Marrowby

At the end of the south road a sign says so. Stand between the last two lamps for a moment and the whole
team goes on. The same goes for every cave mouth and every road off the edge of a map.

- The paths are cut through thicket. The straight way south crosses the crossroads, a ring of old stones and **the Fold**.
  Side paths lead to the caves and to most of the chests, and one of them goes round the Fold for anybody who would sooner not meet what lives there.
- A cave ends in a gate that brings you back to the wood. The door you came in by does too.
- What you killed and opened in the wood stays that way while you are down a cave. It comes back when you leave for a town.
- **The Bellwether** calls with its bell. When rings appear on the ground, be somewhere else. When it lowers its head, side-step. It comes back once you have
  finished another run of the four levels.
- You can take the wood before, between or after the four levels. The caves are about as hard as levels 2 to 4.
- **Marrowby**'s shops are always open:
  - **Hob Tarrow, the Tanner**: armour, gloves and boots.
  - **Mother Sexton**: rings, amulets, runes, and one piece of a set, for a great deal of gold.
  - **Pike, the Eel-wife**: medkits, ammunition and parcels nobody has claimed.
- A portal in the middle of the town goes straight back to Hallowmere. The other towns have one as well.
- The carter stands in Hallowmere's square, near the hay cart.

## Loot

- **Common** (white), **Enchanted** (blue, one or two bonuses) and **Accursed**
  (purple, three or four strong bonuses and one curse).
- Weapons can roll special bonuses: *of Detonation* makes every third attack
  explode, *of Storms* makes lightning jump further, *Forked* fires more bolts, half as strong.
- Some weapons do something terrible with **every heavy attack**: a ring of fire,
  meteors, spikes, a saw blade, a vortex, walking lightning or a cluster bomb.
- **Launchers can have a twist**, shown in their name:

  | Name | What it does |
  |---|---|
  | of Three | Fires three at once |
  | of Many Children | Bursts into six more |
  | of Seeking | Hunts down enemies |
  | of the Maw | Drags enemies in, then explodes |
  | of Pestilence | Leaves pools of poison |
  | of Winter | Freezes whatever it doesn't kill |
  | of Echoes | Bounces on and explodes three times |

- **Legendary** (orange): one of a kind, with a power that changes how you play.
  For example, *Gravemaker* makes whatever it kills explode, and *Last Breath*
  cheats death once every two minutes. They are rare. On your first way down the only one
  is at the very end. After that a boss is the best place to look. The longer you go without one,
  the better the odds get.
- **Fire** burns over time, **frost** slows and then freezes solid, and
  **poison** eats away slowly and weakens. Monsters can do the same to you.
- **Resistances** take a share off damage of one kind, up to 75%. *Of the Salamander*
  is fire (which is also every explosion and lava), *of the Hearth* cold (you are slowed for less
  time, too), *of the Leech Doctor* poison (gas and slime as well) and *of the Lightning Rod*
  lightning (Shamblers, electric fences). *Of the Four Winds*, on relics and rings, is a little of
  all four.
- More bonuses: *of the Surgeon* (stronger grafts), *of Long Breath* (stamina), *Barbed*
  (hurts whatever strikes you) and *of Feasting* (health for every kill).
- **Runes** go into sockets on weapons, helmets and armour. Click the rune, then
  the item. Click it and then another just like it to join them into a better one.
  The rune traders can take them out again. Runes come in four qualities, and
  the best can only be made:

  | Rune | In a weapon | In armour |
  |---|---|---|
  | Fire | Fire damage | Health, fire resistance |
  | Frost | Cold damage | Armour, cold resistance |
  | Venom | Poison damage | Move speed, poison resistance |
  | Storm | Attack speed | Critical chance, lightning resistance |
  | Blood | Life steal | Damage |
  | Iron | Damage | Attack speed |

- **The rune forge** burns spare runes to better your gear. Every trader who can take runes out has one:
  look for the line under the shelves. Put a thing on it, choose a kind of rune, and then change one of its bonuses,
  give it one more (once for each thing), or raise its level to that of the best you own. The kind of rune
  decides what comes of it: Fire gives fire bonuses, Blood life steal, and so on, and the forge says which.
  A chipped rune counts 1, a plain one 2, a flawless one 4 and a perfect one 8, and you get change back.
  Runes in your pack go first, then those in your chest in Hallowmere. Changing the same thing again costs
  more each time, up to a limit. Legendaries and pieces of a set keep the bonuses they have, but can be raised and given one more.
- **Runewords.** Certain runes, in a certain order, in a plain or blue thing with exactly as many
  sockets, turn it into something with a name and a power of its own. There are twelve: eight for weapons and four for helmets
  and armour. Torn pages tell you which. Bosses, big chests and strong monsters leave them, and
  a page teaches everybody in the team. **Runewords**, at the top of your pack, lists what you
  have read. Better runes make a stronger word. These runes never come out again.

- **Belts** make room for more medkits, two to four of them, as well as their other bonuses.
- Found weapons go in their own slot. Rockets feed the grenade and rocket
  launchers, nails feed the nailgun.
- Dying costs a quarter of your gold and one of the team's three lives. Out of
  lives, the level starts again with what you brought into it.

### Item sets

Set items have green names. They are rare. Hover over one to see all four pieces, which of them you wear, and what
two, three and four of them do.

| Set | Where | With all four |
|---|---|---|
| The Barrow King's Rest | The Bell Barrow | Three barrow-lights circle you and burn what they touch |
| The Drowned Vestments | The Drowned Chapel | A black tide goes out from you every five seconds |
| The Charcoal Burner's Best | The Charcoal Pits | You smoulder: whatever comes close catches fire |
| The Shepherd's Keeping | The Tithewood and the Bellwether | Every twelfth kill tolls the bell, and all who hear it stand still |

Each of the three caves keeps one piece of its set in a **reliquary**, in a locked vault. Bosses and named monsters
may carry more, and now and then a piece of any set turns up somewhere else altogether. You are never given a piece
somebody in the team already has.

## Named monsters

A few of them turn up in every level, somewhere different each time, and one
or two more are made up on the spot. The bar at the top of the screen shows a monster's name and powers when
you point at it:

| Power | What it does |
|---|---|
| Burning / Plagued | Leaves fire or poison where it walks |
| Freezing | The air around it slows you |
| Swift | Moves and attacks faster |
| Splits | Breaks into smaller ones when it dies |
| Summoner | Keeps calling more followers |
| Flickering | Teleports next to you |
| Vampiric | Heals from hurting you |
| Retaliates | Fires a ring of bolts when hit |
| Soulbound | Hard to hurt until its followers are dead |

## Strange attacks and riders

Any ordinary monster can turn up with an attack that isn't its own. It glows in
the attack's colour and its name says what to expect, like *Cluster Enforcer*.
Deeper levels and later runs have more of them. Most show where they will land
before they do.

Some monsters ride bigger ones. Kill the mount and the rider drops off and fights
on foot.

## Vendors and further runs

Beat the boss and the gate takes you back to the town, where the stalls are
now open. Walk up to one to trade:

- **Grim, the Smith**: weapons and armour, and he can cut another socket into the weapon you're holding.
- **Ysolde, the Rune Trader**: runes, iron bands and relics. She can also take runes out of what you wear, and she keeps a rune forge.
- **Old Wen, the Alchemist**: medkits, ammunition, launchers with an element, and mystery parcels.

Right click your own things to sell them while a shop is open. Then walk into the
gate again. Each new run is harder than the last, and what drops is better.

## Saved games

Everything is saved by itself: when a level begins, every 15 seconds, soon after you pick something up and when you leave.

**Heroes** are saved on the computer of whoever plays them: level, skills, gold, what they wear and carry, and their chest.

- The title screen shows them. Choose with the arrow keys or the mouse. **New hero** makes one: pick a class and
  type a name. **Rename hero** gives the chosen one another name. **Delete hero** asks first.
- Each is a file, `qdc\data\qdc_hero1.txt` and so on. The last two versions from before you started playing are beside it, as
  `qdc_hero1_backup.txt` and `qdc_hero1_backup2.txt`. If a file is damaged, the game goes back to the backup by itself.
- A deleted hero is kept as `qdc_hero_deleted1.txt`.
- To take heroes to a new computer, copy the `qdc_hero` files into the same folder there.
- If your connection drops in a friend's game, what you found last is kept there and comes to you when you join again.

**The campaign** is saved on the host's computer, in `qdc\data\qdc_save.txt`: the level, the run, the jobs and the Nightmare
step. The level itself is dealt again when you come back.

- **Continue** on the title screen goes on with it, with whichever hero you choose.
- **New campaign** starts over. Your heroes keep everything. The old campaign moves to
  `qdc\data\qdc_save_old.txt` once the new one is first saved.

**Heroes from before round 42** wait on the computer that hosted them, and move when their player joins from
the computer they always played on. If a friend has a new computer, the game can't tell who they are. Then the host opens the
console and types `cmd qdc_waiting`, which lists the ones still there, and `cmd qdc_handover 2 Dave`, which gives the second to Dave.
It comes as a hero of its own and changes nothing about the ones Dave has. The same goes for a friend whose game was copied from the host's folder.

## Exploring

- **Every visit is different.** Each level has three floor plans, and the rooms, the loot
  and the monsters are dealt again each time it starts, including when the team runs out of lives. There is always a way through, and
  what opens a door is always on your side of it.
- **Keys** are shared by the team. Silver opens the silver lock, gold the gold one.
- **Switches**: walk up to them. A message says what opened.
- **Sealed doors** open when every guardian in the room is dead. Wait at the door
  and any that are missing will come to you.
- **Checkpoints** (small braziers) light when you pass. You come back there.
- **Cracked walls** only give way to explosions: grenades, rockets, barrels or
  a weapon *of Detonation*. The top left corner counts the secrets.
- **Lifts** go when you have stood on them for a moment. Step off and on again to go back.
  Keys, switches and exits never need a lift; some chests do.
- **Acid and lava** cost health and put you back on solid ground.
- **Chests** hold the supplies. Click one to open it; nothing else will. Gold, ammo and medkits go to
  every hero nearby; gear and runes land in front of it. If you hear it tick, run.
- **Traps** hurt monsters too, so lead them in.
  - Look for a few holes in the floor, a flagstone a shade too high, dust coming down, or
    bones with nobody near. Nearly every trap makes a sound half a second before it hurts:
    keep moving, or jump. A jump clears *spikes* and *blades*.
  - *Plates* set something off: crushing walls, fireballs or bolts across the room, gas, or a
    boulder from the end of the hall. Step out of its way; it doesn't turn.
  - *Faces* in the walls spit when you cross in front of them.
- **The boss** is a different horror each time, with its own name, body and
  attacks. Walk into the storm pylons to stun it, and step out of the
  glowing rings.

## Difficulty and feel (no coding needed)

Press `~` and type a setting name and value, for example `qdc_enemy_damage 0.7`.
To keep it, put the line in a new file `qdc\autoexec.cfg` starting with `set`,
for example `set qdc_enemy_damage 0.7`.

| Setting | Default | What it changes |
|---|---|---|
| `qdc_enemy_damage` | 1 | How hard everything hits you (0.7 = easier, 1.5 = brutal) |
| `qdc_enemy_health` | 1 | Monster health (set it before entering a level) |
| `qdc_enemy_speed` | 1 | Monster walking speed |
| `qdc_max_shooters` | 2 | How many monsters may shoot at one player at the same moment |
| `qdc_rooms` | 1 | 1 = the hand-drawn floor plans. Any other number shuffles the rooms at random instead (0.6 = smaller, 1.3 = larger) |
| `qdc_density` | 1 | How many weak monsters there are (0.5 = half, 0 = no monsters at all) |
| `qdc_seed` | 0 | 0 = a new level every time. Any other number always gives the same levels |
| `qdc_lives` | 3 | Lives per level |
| `qdc_tier` | 0 | 0 = Normal, 1 = Nightmare 1 and so on (settings screen, host only) |
| `qdc_pass` | 1 | 0 = heroes block each other and each other's shots (settings screen, host only) |
| `qdc_xray` / `qdc_signs` | 1 / 1 | A red outline round monsters that something hides; rings and numbers for healing and strength (settings screen) |
| `qdc_text` | 1 | Size of the letters, 0.85 to 1.2 (settings screen) |
| `qdc_boss_health` | 11000 | The least health the last boss has, on the first run |
| `qdc_boss_time` | 80 | How long bosses hold out against a strong team, in seconds of everybody's full damage. In a real fight it is a good deal longer. 0 = the same health for every team |
| `qdc_boss_least` | 200 | How fast a boss can be hurt in full: at the rate that would finish it in this many seconds (three fifths of that for a hero alone). Blows past that count for a tenth, so even the strongest team needs about two and a half minutes. 0 = off |
| `qdc_boss` | 0 | 0 = a random boss. 1 to 8 always gives the same kind (8 is the Furnace God) |
| `qdc_movespeed` | 115 | Your walking speed before class and items |
| `qdc_swing_time` / `qdc_heavy_time` | 0.55 / 0.8 | Seconds per normal / heavy attack |
| `qdc_regen` | 1 | Health regained per second out of combat |
| `qdc_cam_pitch` / `qdc_cam_dist` | 50 / 800 | Camera angle and distance (also on the settings screen) |
| `qdc_fp` | 0 | 1 = first person (also V, and on the settings screen) |
| `qdc_fp_fov` / `qdc_fp_sens` | 95 / 1 | First person: field of view, and mouse speed (on the settings screen as Look speed) |
| `qdc_stamina` | 1 | 0 = run as much as you like (set by whoever hosts) |
| `qdc_run` | 0 | 1 = always sprint, and Shift walks |
| `qdc_dark` | 1 | How dark the edges of the screen are (0 = off; also on the settings screen) |
| `qdc_glow` | 8 | How many lamps, candles and crystals near you give off light. Try 3 if the game runs slowly |
| `qdc_shadows` | 2 | 0 = none, 1 = only from above, 2 = from lamps and your own light too (settings screen) |
| `qdc_shadow_lamps` | 5 | How many lights throw shadows at the same time, up to 6 |
| `qdc_relief` / `qdc_bloom` / `qdc_air` | 1 / 0.3 / 1 | Relief in stone, glow, dust and embers (settings screen) |
| `qdc_sharp` | 1 | Sharper textures: 1 = the finer walls and floors, 0 = the ones from before round 28 (settings screen) |
| `qdc_fx` | 2 | Extra effects: 0 = none, 1 = all but the reflections, 2 = all (settings screen) |
| `qdc_edges` | 0 | Smooth edges: 0 = none, 1 = draw the picture one and a half times as large and shrink it, 2 = twice as large (settings screen) |
| `qdc_fog` | 1 | Fog, 0 to 1 (settings screen) |
| `qdc_auto` | 1 | 0 = never turn effects, shadows, relief and glow down when the game runs slowly |
| `qdc_team` | 1 | 0 = no health bars for the other heroes |
| `qdc_loot` | 1 | How much gear and how many runes there are to find (3 = about what it was before round 39) |
| `qdc_rare` | 1 | How often legendaries and pieces of sets turn up |
| `qdc_luck` | 1 | How often a drop is picked to be better than what one of you is wearing (0 = plain chance) |
| `qdc_save` | 1 | 0 = never save the game (set by whoever hosts) |
| `qdc_insane` | 1 | 0 = no visions on level 4 (also on the settings screen) |
| `qdc_mouselock` | 1 | 0 = the mouse can leave the window (also on the settings screen) |
| `qdc_cursor` | 1 | Size of the axe pointer (also on the settings screen) |
| `qdc_hud` | 0.78 | Size of the status bar (also on the settings screen) |
| `qdc_party_health` / `qdc_party_boss` | 0.6 / 0.7 | Extra health for monsters / the boss, for each hero after the first |
| `qdc_party_damage` | 0.15 | How much harder everything hits, for each hero after the first |
| `qdc_party_pack` | 0.22 | Chance that a small monster brings a friend, for each hero after the first |
| `qdc_party_loot` | 0.4 | More loot, for each hero after the first |
| `qdc_prince` | 0.25 | How often a certain prince is about in the open country, 0 to 1 (the host's) |
| `qdc_music` | 0.7 | Music volume, 0 to 1 (also on the settings screen) |
| `qdc_hitstop` / `qdc_hitstop_heavy` | 0.06 / 0.14 | Freeze on hit, in seconds |
| `qdc_gib_overkill` / `qdc_gib_count` | 30 / 12 | How easily bodies burst, and into how many pieces |

**For testing**, type `sv_cheats 1` in the console and start the map again. Then `impulse 21` to `impulse 24` jump to
levels 1 to 4 (`impulse 20` is the town), `impulse 12` drops a random item,
`impulse 13`, `14` and
`15` give a grenade launcher, nailgun or rocket launcher with ammo (if that slot is empty), `impulse 101` to `impulse 120`
spawn one of each monster, `impulse 121` to `impulse 132` named ones and `133` a random one.
`impulse 16` drops a legendary and two runes and gives you 5000 gold.
`impulse 25` takes you to the town with the vendors open.
`impulse 26` gives you a level, `impulse 28` (on level 4) goes straight to the boss.
`impulse 17` kills everything near you, `impulse 141` to `160` bring a monster with each
strange attack, `impulse 171` to `220` put on each legendary, and `impulse 231` to `242`
bring a rider on each kind of mount.
`map qdc_woods`, `map qdc_marrow` and `map qdc_c1` to `qdc_c3` go straight to the new places, and with `sv_cheats 1`
`cmd qdc_set 1` to `4` puts on a whole set. `cmd qdc_runes 2 3` gives three of each rune of the second quality,
`cmd qdc_page 4` teaches the fourth runeword (`0` drops a page), and `cmd qdc_blank 4 2 3` gives something fit for the
fourth runeword and its runes, of the second quality, with three of them set in it.

## Co-op

1. The host double-clicks `Host co-op.bat`. It shows a room name, like `qdc123454321`, and copies it. Then the host picks a hero on the title screen and starts.
2. Friends double-click `Join co-op.bat` and type the room name. Nobody has to open any ports:
   FTE's public meeting server introduces the two PCs, and then they talk to each other directly.
   (That server sees your internet addresses. Anyone with the room name can join.)
   - If the room name doesn't work, type the host's address instead, like `203.0.113.5:27500`.
     Same house: the host's local address (run `ipconfig` and look for IPv4 Address).
     Over the internet: the host forwards **UDP** port 27500 (not TCP) on their router to their PC,
     allows the FTE `.exe` through Windows Firewall, and shares their public IP.
   - If neither works, everyone installs the free [Tailscale](https://tailscale.com) and friends type
     the host's Tailscale address.
3. Every player needs their own `C:\QDC` set up the same way, including their own `id1`.
   Everyone needs the same round of the game: new models and pictures don't travel over the network.

**When a hero falls for the last time** and somebody else is still standing, the level goes on for
a minute. Stand in the green ring by the body for three seconds and they are back with half their
health. If nobody comes, or everybody is down, the level begins again.

**The game grows with the team.** For each hero after the first:

- monsters have 60% more health and bosses 70% more, and everything hits 15% harder;
- packs have more of the small ones, and the team starts with one more life;
- chests, named monsters and ordinary ones drop more. Gold goes to everyone nearby.

Health and damage follow who is playing right now, so they change if somebody joins or leaves
in the middle of a level. The size of the packs and the lives are settled when a level starts.

## Changing the code

The source code is on the main page of [GitHub](https://github.com/Hunt3b/QDC), not in the game folder.
There, choose **Code**, then **Download ZIP**, unpack it, and put your `fteqw64.exe` and `id1` into that folder to play what you build.

The game is written in QuakeC, Quake's own scripting language.

- `src\ssqc\` runs on the host:
  - `defs.qc`: the main tuning numbers. Start here.
  - `classes.qc`, `player.qc`: the classes and their attacks.
  - `items.qc`: items, bonuses, drops and the inventory.
  - `legends.qc`: the legendaries. `named.qc`: the named monsters. `vendor.qc`: the shops. `stash.qc`: the chest in the town.
  - `shuffle.qc`: where monsters, chests and events are on each trip through the country.
  - `sets.qc`: the item sets. `ways.qc`: roads, cave mouths and signs. `bellwether.qc`: the thing in the wood.
  - `effects.qc`: burning, freezing and poison.
  - `monsters.qc`: every monster's numbers and behaviour.
  - `boss.qc`, `horrors.qc`: the Furnace God, and the bosses that are put together at random.
  - `rules.qc`: the host's rules, being down and getting up, and the signs for healing and danger.
  - `party.qc`: how the game grows with the number of players.
  - `growth.qc`: how fast monsters, loot and heroes grow. `skills.qc`: the abilities.
  - `town.qc`: the townsfolk and everything they say, the wards, the falling stars. `marrow.qc`: the rumours, and everyone in Marrowby.
  - `prince.qc`: the Prince of Mirkwood and what he says. His songs are listed in `songs.qc` in `src\shared` and played by `bard.qc` in `src\csqc`.
  - `classic.qc`: the slipgate in the fields, and what is needed behind it. It reads id Software's own file from the player's `id1`: nothing of theirs belongs in this repository.
  - `missiles.qc`: bolts, grenades, rockets, lightning, explosions.
  - `props.qc`: crates, barrels, cracked walls, doors, lifts, switches, keys. `decor.qc`: chests and scenery. `hoard.qc`: the large chests.
  - `traps.qc`: every trap, with its damage at the top.
  - `generate.qc`: puts each random level together: the route, locks, packs, traps, chests, scenery.
  - `powers.qc`: the strange attacks, launcher twists and riders.
  - `save.qc`: the saved campaign. `heroes.qc`: heroes on their way from and to each player's computer. `wardrobe.qc`: what was put aside for other classes, in older saves. `grafts.qc`: what the parts do. `nemesis.qc`: the one that remembers.
  - `campaign.qc`: moving between levels, lives, checkpoints, exits.
  - `sconces.qc`: finds walls for the torches.
  - `combat.qc`, `gore.qc`: what they say.
- `src\csqc\` runs on each player's PC: `title.qc` and `select.qc` (the title screen and your heroes), `herosync.qc` (sending and saving them), `camera.qc`, `input.qc`, `hud.qc`,
  `inventory.qc`, `shop.qc`, `music.qc`, `minimap.qc`, `settings.qc`, `glow.qc` (light from
  lamps and candles), `shadows.qc`, `effects.qc` (reflections, shade, colours), `air.qc` (dust), `fog.qc`, `trees.qc`, `team.qc` (the other heroes' health, messages), `ents.qc` (loot on the floor),
  `fire.qc` (the torches), `notices.qc` (the red announcements), `speech.qc` (what people say, and their faces),
  `text.qc` (the letters), `keys.qc` (which key does what), `signs.qc` (rings, healing, monsters behind walls), `worth.qc` (better or worse),
  `talk.qc` (the window for asking questions). `lore.qc` holds every question and answer: change the words there.
- `src\menu\` is what you see while no game is on: joining, loading, and the menu on Esc.
- `src\shared\herofile.qc` reads and writes the hero files. `src\shared\threat.qc` says how much stronger monsters get from place to place, run to run and with Nightmare. `src\shared\grid.qc` is the level plan that both sides read. `src\shared\skills.qc` holds the
  skill trees and their numbers.
- `qdc\glsl\defaultwall.glsl` draws the walls and slices away what would hide you. `qdc\glsl\qdc_scene.glsl` goes over the finished picture.

To rebuild after an edit, in a folder that has the source code:

1. Download the Windows 64-bit FTEQCC zip from <https://www.fteqcc.org> and put
   `fteqcc64.exe` from it into that folder.
2. Double-click `Build code.bat`. It prints `Build OK` or the file and line of the error.
3. Start the game again.

## Maps and art

- `tools\rooms.py` holds the rooms that levels are made from: 37 of them, some for each
  theme, drawn as 16 by 16 grids of letters, plus the boss halls. To add a
  room, draw another grid. `tools\passages.py` holds the corridors, caves and odd rooms.
  `tools\plans.py` holds the floor plans and what each place in them contains: they are drawn
  with letters too, and running it checks them. `tools\town.py` describes the town, `tools\wood.py` the Tithewood and Marrowby.
  `tools/build_map.sh` compiles them (needs Python and
  [ericw-tools](https://github.com/ericwa/ericw-tools)). The `.map` files open in
  [TrenchBroom](https://trenchbroom.github.io) too.
- `tools\pack_map.py NAME` packs a map, and its light, into the one small `.bsp` that the game ships. Run it after `tools/build_map.sh`.
- `qdc\scripts\qdc_water.shader` says how each sort of water looks, and which sort to use where: standing, running, below ground, or falling.
- `tools\make_art.py` draws all the pixel art (needs Python with Pillow and numpy).
- `tools\make_font.py` turns the font in `tools\fonts` into pictures and `src\csqc\fontdata.qc`.
- `tools\make_worldmap.py` draws the map of the country (`qdc\gfx\qdc\world`, `src\csqc\worldmapdata.qc`). A new place needs a line in SMALL or ZONES there.
- `tools\keep_csprogs.py` has to run after every build of `src\csqc`, or friends who join wait for a file they already have.
- `tools\make_portraits.py` sculpts and paints the faces of the townsfolk and vendors.
- `tools\sharpen_textures.py` makes the finer walls and floors in `qdc\sharp` out of the maps' own textures (also needs scipy). Run it again after changing a texture.
- `tools\make_models.py` builds the weapons and the bare trees out of tubes and balls, and has what the others share.
- `tools\make_horrors.py` builds what came out of the sky and the parts of bosses, `tools\make_folk.py` the people
  of the towns, `tools\make_cult.py` the congregation in the caves, `tools\make_bolt.py` what crossbows and guns throw.
- `tools\ranger.py` is the gear the original ranger wears and how dirty he is; `tools\make_heroes.py` runs it.
  `tools\fit_ranger.py path\to\player.mdl` works out how he moves and only needs running again for a different model.
- `tools\make_heroes.py` builds the heroes and all their movement, and writes
  `src\csqc\heroanims.qc`, which tells the game where their hands are.
- `tools\make_props.py` builds the chests, traps and scenery, and
  `tools\bodies.py` the bones and bodies in it.
- `tools\make_flock.py` builds what lives in the Tithewood, and its trees.
- `tools\shapes.py` gives the rooms their outlines.
- `tools\make_voices.py` made the voices in the Flesh Temple (kept in `tools\voices`). They come from a speech
  synthesiser, [Kokoro](https://github.com/thewh1teagle/kokoro-onnx), and are nobody's real voice.
- `tools\make_prince.py` makes the Prince of Mirkwood sing: his words are at the top. The singer and his lute are
  [ACE-Step 1.5](https://github.com/ace-step/ACE-Step-1.5)'s, a music model, and he is nobody's real voice either.
- `tools\make_music.py` composes and renders all the music from nothing (needs
  Python with numpy, and ffmpeg), and `tools\make_sounds.py` the whispers. To use your own, replace the files in `qdc\music`.
  `python tools\make_music.py --air` renders the water and wind out of the music of the open country (`qdc\sound\qdc\air_*.ogg`),
  which stay when the music makes room for the Prince of Mirkwood.
- Textures come from LibreQuake (BSD licence, see
  `maps\LICENSE-LibreQuake-textures.txt`). The repository contains no files from
  id Software's Quake data; the other monsters and all sounds come from your own copy.

Liquids go by their names. What begins with `*lava` or `*slime` hurts, and gets its bubbles from `qdc/glsl/qdc_harm.glsl` (one block for each name in `qdc/scripts/qdc_water.shader`) and the light along its bank from `src/csqc/harm.qc`. Everything else is water, which is safe and must look it.

## Notes and known limits

- Walls are solid. While one of them hides your hero, a window opens in it around them. The
  foot of the wall stays, to show where it is.
- A saved game remembers the level you were on, but not how far through it you were.
- `impulse 21` to `24` jump to a level without your gear.

## Licence and credits

QDC is an unofficial fan mod. Quake is a trademark of id Software. QDC is not made, checked or
supported by id Software, and contains none of its game files.

QDC's own code, art and music are MIT licensed, see `LICENSE`. These parts are not, and `NOTICE.txt` lists them too:

- `qdc\glsl\rtlight.glsl`, the shader for moving lights, is adapted from the FTEQW engine and is under the
  GNU General Public License, version 2 (`qdc\glsl\COPYING-GPL2.txt`).
- The wall and floor textures are based on LibreQuake, under a BSD licence (`maps\LICENSE-LibreQuake-textures.txt`).
- The letters are Barlow Semi Condensed, under the SIL Open Font License (`tools\fonts\OFL.txt`). Those on the map of the country are IM Fell English by Igino Marini, under the same license (`tools\fonts\OFL-IMFell.txt`).
- `src\shared\fteextensions.qc` is generated by the FTE engine.

The voices were made with the speech synthesiser Kokoro. The Prince of Mirkwood's songs, to words of our own, were made with the
open source music model ACE-Step 1.5, by ACE Studio and StepFun.
The destructible scenery was inspired by
[Quake VR](https://github.com/vittorioromeo/quakevr). That mod is GPL licensed, so
none of its code is used here; ours is written from scratch.
