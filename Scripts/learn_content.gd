class_name LearnContent
extends RefCounted

# ===========================================================================
#  LEARN CONTENT
#  Every word on the Learn pages. Each page is a function that returns a list
#  of pieces from learn_kit.gd, top to bottom.
#
#  TO ADD A PAGE: write a function below and add one line to sections().
#
#  FACTS: the charts are drawn from real simulated populations, not made-up
#  curves. Real-world numbers come from the sources linked on "Drift in the
#  real world". Check both before changing a number.
# ===========================================================================

const K := preload("res://Scripts/learn_kit.gd")
const WIKI := "https://en.wikipedia.org/wiki/"

static func sections() -> Array:
	return [
		{
			"title": "What is genetic drift?",
			"blurb": "Why colors rise and vanish by pure luck, and why that isn't the same as natural selection.",
			"art": "theory.webp",
			"entries": [
				_e("", "The basic idea", _basic, "CoinFlip"),
				_e("", "Why it happens", _why, "UnluckyDeath"),
				_e("", "Taking over, dying out", _fixation, "LongShot"),
				_e("", "Why small groups swing", _size, "SmallVsLarge"),
				_e("", "Drift or selection?", _not_selection, "DriftVsSelection"),
				_e("", "Growing apart", _diverge, "ParallelWorlds"),
				_e("", "Mixing back together", _gene_flow, "GeneFlow"),
				_e("", "Crashes and founders", _crashes, "Bottleneck"),
				_e("", "Drift in real life", _real_life),
				_e("", "True or myth?", _myths),
				_e("", "Words to know", _word_cards),
			],
		},
		{
			"title": "How the lab works",
			"blurb": "Meet the blobs, see how they live, and learn to read the graphs and controls.",
			"art": "lab.webp",
			"entries": [
				_e("", "Meet the blobs", _blobs),
				_e("", "The life of a blob", _life),
				_e("", "Reading the tracker", _tracker),
				_e("", "Speed and controls", _speed),
				_e("", "The three modes", _modes),
			],
		},
		{
			"title": "Lesson guides",
			"blurb": "What happens in every lesson and event, what it teaches, and what to watch for.",
			"art": "scenarios.webp",
			"entries": [
				_e("Lessons", "1  Pure Luck", _pure_luck, "CoinFlip"),
				_e("Lessons", "2  The Long Shot", _long_shot, "LongShot"),
				_e("Lessons", "3  Small vs Large", _small_large, "SmallVsLarge"),
				_e("Lessons", "4  Parallel Worlds", _parallel, "ParallelWorlds"),
				_e("Lessons", "5  Gene Flow", _gate, "GeneFlow"),
				_e("Lessons", "6  Drift vs Selection", _luck_or_edge, "DriftVsSelection"),
				_e("Lessons", "7  Only a Few Parents", _few_parents, "FewParents"),
				_e("Lessons", "8  Family Tree", _family_tree, "FamilyTree"),
				_e("Lessons", "9  Hidden Genes", _hidden_genes, "HiddenGenes"),
				_e("Lessons", "10  Drift Detective", _detective, "DriftDetective"),
				_e("Drift Events", "Bottleneck", _bottleneck, "Bottleneck"),
				_e("Drift Events", "Founder Effect", _founder, "FounderEffect"),
				_e("Drift Events", "Natural Disaster", _disaster, "NaturalDisaster"),
				_e("Drift Events", "One Blob Down", _one_down, "UnluckyDeath"),
				_e("Drift Events", "Habitat Split", _split, "HabitatSplit"),
				_e("Drift Events", "The New Color", _new_color, "NewColor"),
				_e("Sandbox", "Sandbox", _sandbox, "Sandbox"),
			],
		},
	]

# lab: the scene that shows it, for the button at the end of the page
static func _e(group: String, title: String, page: Callable, lab: String = "") -> Dictionary:
	return {"group": group, "title": title, "page": page, "lab": "" if lab == "" else "res://Scenes/%s.tscn" % lab}

# ===========================================================================
#  WHAT IS GENETIC DRIFT?
# ===========================================================================
static func _basic() -> Array:
	return [
		K.opener("The basic idea", "How can a color take over if it isn't better?", "blob-b2"),
		K.text("Every blob has a [b]gene[/b] for color, and the gene comes in different versions: {r} red, {g} green or {b} blue. Scientists call each version an %s. A blob keeps its color for life. What changes is [b]the mix[/b], as blobs die and new ones are born." % K.link("allele", WIKI + "Allele")),
		K.beside("bag", "Picture a bag of marbles. Grab a few without looking, then fill a new bag with copies of whatever you grabbed.\n\nNobody picked a favorite, but the new bag won't quite match the old one. Do it again and again, and the mix wanders."),
		K.text("When the mix changes like that, by [b]pure chance[/b] and not because one version is better, it's called [b]genetic drift[/b]."),
		K.beside("tree", "And a mix that changes from one generation to the next has a famous name: [b]evolution[/b]. Natural selection is one way it happens. Drift is another one, and it goes on in every group of living things.", false, 130),
		K.chart_six(),
		K.note("Six populations of 20 blobs. Each one starts half {b} and half {r}, and nothing steers them. Point at a line to follow it, or click to watch again. In the lab, a [b]generation[/b] takes about half a minute, because a blob lives about 32 seconds."),
		K.text("A version that reaches 100% is [b]fixed[/b], which means everyone has it. A version that falls to 0% is [b]lost[/b]."),
		K.heading("Three things to remember"),
		K.trio([
			["coin", "It's random", "Drift has no direction and no goal."],
			["dish-b", "Small groups jump", "Fewer blobs means bigger swings."],
			["crown", "It isn't selection", "Only selection cares which version works better."],
		]),
		K.note("To keep things simple, our blobs carry one copy of each gene. You carry two, and Lesson 9 shows what that changes."),
		K.text("In this lab, color never helps or hurts a blob. (Lesson 6 breaks that rule on purpose, and one of the mysteries in Lesson 10 might too.) So when you see the colors change, you're watching drift."),
		K.big("Every new generation is a [b]random sample[/b] of the last one. That's genetic drift."),
		LearnQuiz.one("A dish goes from half red to mostly red, and nobody helped. What happened?",
			["The blobs slowly turned red", "By luck, more red ones had babies", "Red ones were stronger"], 1,
			"Blobs never change color. The [b]mix[/b] changed, because of who happened to have babies and who happened to die."),
	]

static func _why() -> Array:
	return [
		K.opener("Why it happens", "What is pushing the colors around?", "question"),
		K.text("Nothing is! Drift isn't a force. It comes from one simple fact: [b]a small sample almost never matches the group it came from.[/b]"),
		K.beside("coin", "Say ten blobs are half {b} and half {r}, and they have ten babies. You'd expect five of each.\n\nBut you'd get [b]exactly[/b] five and five only about one time in four. A 6 to 4 split, one way or the other, is more likely than a perfect tie.", false),
		K.lineup([
			["Parents", "bbbbbrrrrr", "50% blue"],
			["Their babies", "bbbbbbrrrr", "60% blue"],
			["Their babies", "bbbbbbbbrr", "80% blue"],
		]),
		K.note("Once the parents are 60% blue, the next batch starts from 60%. Drift never looks back."),
		K.text("Biologists call this [b]sampling error[/b]. Nobody messed up, though. It's just how chance works. In the lab, it sneaks in three ways:"),
		K.trio([
			["blob-r1 blob-g1", "Who meets whom", "Blobs wander around at random."],
			["coin", "Which color a baby gets", "A fair coin flip between its two parents."],
			["hourglass", "Who's grown up in time", "Only adults have babies, and birth timing is random."],
		]),
		K.big("None of those steps ever [b]checks the color[/b]. That's what makes it drift."),
		LearnQuiz.one("Half the parents are blue. They have ten babies. What's the best bet?",
			["Exactly 5 blue", "Close to 5, but not exactly", "All 10 blue"], 1,
			"Exactly five happens only about [b]1 time in 4[/b]. A small sample is almost always a bit off."),
	]

static func _fixation() -> Array:
	return [
		K.opener("Taking over, dying out", "Where does all that wandering end?", "trophy"),
		K.text("If drift goes on long enough, a color hits one of two walls. At 100% it is [b]fixed[/b]: every blob has it. At 0% it is [b]lost[/b]: nobody has it."),
		K.chart_lost(),
		K.note("One population of 16 blobs. Blue was one blob away from taking over. Then its luck turned."),
		K.beside("gate-shut", "[b]Both walls are one-way doors.[/b] Once the last {b} is gone, no parent is left to pass blue on.\n\nOnly two things can bring a lost color back: a brand new [b]mutation[/b], or a newcomer from another group. The lessons have no mutation, so there it takes a newcomer."),
		K.heading("So who wins?"),
		K.text("If it's all luck, every blob has the same chance that its family will be the one to take over. So give each of these 12 blobs one slice of a prize wheel:"),
		K.wheel(),
		K.big("A color's chance of taking over is [b]its share right now[/b]."),
		K.text("Being rare is a disadvantage, but it isn't hopeless. Try it in Lesson 2, The Long Shot."),
		LearnQuiz.one("3 of the 12 blobs in a dish are green. What's the chance that green takes over?",
			["None, it's too rare", "1 in 3", "1 in 4"], 2,
			"3 out of 12 is [b]1 in 4[/b]. A color's chance is its share right now."),
	]

static func _size() -> Array:
	return [
		K.opener("Why small groups swing", "Does it matter how many blobs there are?", "dish-mix", 150),
		K.beside("coin", "A lot! Flip a coin 8 times and getting 6 heads isn't strange. Flip it 200 times and getting 150 heads basically never happens.\n\n[b]Big samples stay close to the truth. Small ones jump around.[/b]"),
		K.chart_sizes(),
		K.note("The share of blue in four small and four large populations, over the same 40 generations."),
		K.trio([
			["trophy", "Small groups finish fast", "Something takes over in far fewer generations. Double the group and it takes about twice as long."],
			["puddle-r puddle-g", "Small groups lose variety", "Each takeover wipes out every other version."],
		], 100),
		K.beside("cheetah", "That's why scientists worry about tiny animal populations, [b]even when every animal looks healthy[/b]. Each generation, a little more variety slips away by chance.", false),
		K.heading("Alive isn't the same as breeding"),
		K.beside("magnifier", "What really matters is roughly how many are [b]having babies[/b]. Scientists call that the %s.\n\nA herd of 1,000 where only 20 breed drifts about as fast as a herd of 20." % K.link("effective population size", WIKI + "Effective_population_size")),
		LearnQuiz.one("Which herd drifts the fastest?",
			["200 animals, all of them breed", "1,000 animals, 10 of them breed", "1,000 animals, 500 of them breed"], 1,
			"Drift counts [b]parents[/b]. That big herd acts like a group of 10."),
	]

static func _not_selection() -> Array:
	return [
		K.opener("Drift or selection?", "Both can make a color win. What's different?", "crown", 120),
		K.text("With [b]natural selection[/b], a version wins because it helps. With [b]drift[/b], a version wins because it got lucky."),
		K.chart_luck_or_edge(),
		K.note("Red's share in ten populations of 20 blobs, all starting half red. Red lines ended all red, blue lines lost red, and the pale line was still undecided."),
		K.chat([
			["blob-r2", "I took over! I must be the best color."],
			["blob-b2", "Or you got lucky. Let's run it ten more times and see who wins."],
		]),
		K.text("That's the real test: [b]run it again.[/b] One run of drift can look exactly like selection. But if the same color keeps winning, something is helping it."),
		K.trio([
			["coin", "Drift", "No direction. The next run could end any way at all."],
			["blob-r1", "Selection", "One direction. The helpful version climbs, run after run."],
		], 100),
		K.text("In nature, both happen at the same time. In a small population, luck can drown out a small advantage. In a big one, even a tiny advantage usually pays off."),
		K.big("One run can't tell you which it was. [b]Lots of runs[/b] can."),
		LearnQuiz.one("One dish ends up all blue. What do you know for sure?",
			["Blue was better", "Blue was lucky", "Not enough to say why"], 2,
			"One run can't tell luck from an advantage. [b]Run it again[/b] and see if blue keeps winning."),
	]

static func _diverge() -> Array:
	return [
		K.opener("Growing apart", "What happens if two groups never meet?", "bricks"),
		K.text("Start two groups with exactly the same mix, then put a wall between them. They won't stay the same. Each one wanders its own way, and in time they can end up with different colors."),
		K.nine_worlds(),
		K.text("Nobody adapted to anything. It's like two people flipping coins in separate rooms: they won't get the same list of heads and tails."),
		K.beside("lizard", "This is one reason animals on islands, in caves or on mountaintops can differ from their relatives next door, even when the habitats are alike. [b]Some of it is adaptation. Some of it is just drift.[/b]", false),
		K.text("The wall itself isn't the drift. Drift goes on inside each group all the time. The wall only stops the two from mixing back together."),
		K.big("One world's ending tells you nothing about what \"should\" happen. Look at [b]all nine[/b]."),
		LearnQuiz.one("Two islands have the same weather and the same food. Their lizards still end up different. How?",
			["They needed to be different", "Each island had its own luck", "That can't happen"], 1,
			"Needing something doesn't change your genes. Each group drifted [b]its own way[/b]."),
	]

static func _gene_flow() -> Array:
	return [
		K.opener("Mixing back together", "Can anything stop two groups growing apart?", "gate-open", 140),
		K.text("Yes: visitors. When animals move from one group to another and have babies there, their alleles move too. That's called [b]gene flow[/b]."),
		K.chart_gate(),
		K.note("How different two groups of 15 blobs are, averaged over 600 pairs of groups. A few blobs swap sides each generation while the gate is open. Two groups of 15 never match exactly, even when they mix, so the line doesn't go down to 0%."),
		K.trio([
			["gate-shut", "Gate shut", "Each group drifts its own way, so they become more and more different."],
			["gate-open", "Gate open", "Visitors mix the colors, so the two groups become alike again."],
		], 112),
		K.beside("blob-g1", "Gene flow can even [b]undo a loss[/b]. If green died out on one side, a single {g} visitor who has babies can bring it back."),
		K.text("It takes surprisingly little. As a rule of thumb, even [b]one visitor per generation[/b] can stop two groups from drifting completely apart, though real groups often need more. That's why barriers like oceans, rivers and mountains matter so much."),
		K.big("Drift pulls groups apart. [b]Gene flow[/b] pulls them back together."),
		LearnQuiz.one("Two groups of frogs are drifting apart. What slows that down?",
			["A few frogs crossing each year", "A new road between them", "Fewer frogs on both sides"], 0,
			"Visitors who have babies bring their genes along. A road or smaller groups would make them drift apart [b]faster[/b]."),
	]

static func _crashes() -> Array:
	return [
		K.opener("Crashes and founders", "What happens when a group suddenly gets tiny?", "boat", 150),
		K.text("Drift is strongest in small groups. So anything that suddenly makes a group small gives drift a huge boost. It happens in two famous ways."),
		K.heading("The bottleneck: most of them die"),
		K.story_bottleneck(),
		K.heading("The founder effect: a few of them leave"),
		K.story_founder(),
		K.trio([
			["meteor", "Bottleneck", "The original group itself crashes."],
			["boat", "Founder effect", "Nobody has to die. The original group carries on, and a small new one starts."],
		], 112),
		K.heading("Getting big again doesn't fix it"),
		K.chart_crash(),
		K.note("The population climbs all the way back to 24. But every new blob comes from the same four survivors, and none of them was green."),
		K.big("The [b]numbers[/b] come back. The lost [b]variety[/b] doesn't."),
		K.beside("hourglass", "But drift doesn't wait for a disaster. It happens [b]every generation, in every group[/b], big or small. A crash just turns it up for a while.", true, 110),
		LearnQuiz.one("10,000 fish live in a quiet lake. Nothing bad ever happens. Is there drift?",
			["No, drift needs a disaster", "Yes, but it's slow", "Only if some fish leave"], 1,
			"Every generation is a random sample of the last, so there's [b]always[/b] some drift. In a big group it's just slow."),
	]

static func _real_life() -> Array:
	return [
		K.opener("Drift in real life", "Does this happen to real animals and people?", "magnifier"),
		K.text("It does. Here are four true stories."),
		K.heading("The seals that almost vanished"),
		K.beside("seal", "Hunters killed so many [b]northern elephant seals[/b] that only about 20 were left in 1892. Today there are more than 200,000!\n\nBut they all come from those few survivors, so they have very little genetic variety. That's a [b]bottleneck[/b].", true, 190),
		K.heading("The cheetahs that are almost twins"),
		K.beside("cheetah", "Your body normally rejects skin from a stranger. In the 1980s, scientists swapped small patches of skin between unrelated [b]cheetahs[/b], and the cheetahs accepted them.\n\nTheir genes are that alike, most likely because of a [b]bottleneck[/b] in the past.", false, 180),
		K.heading("One couple, many great-grandchildren"),
		K.beside("hat", "The [b]Amish of Pennsylvania[/b] come from a group of about 200 founders. One couple who arrived in 1744 carried a rare gene change that can make people very short, with extra fingers.\n\nToday it is far more common in their community than almost anywhere else. That's the [b]founder effect[/b].", true, 170),
		K.heading("The castaway lizards"),
		K.beside("lizard", "After a hurricane wiped the lizards off some tiny islands in the Bahamas, scientists put [b]just two lizards[/b] on each of seven islands.\n\nFour years later, the islands that started with longer-legged lizards still had the longest legs. Selection was at work too, but the [b]luck of who got there first[/b] still showed.", false, 190),
		K.big("Keep populations [b]big and connected[/b], and drift has a much harder time."),
		K.heading("Where the facts come from"),
		K.links([
			["Elephant seals", "https://link.springer.com/article/10.1038/s41559-024-02337-4"],
			["Cheetahs", "https://cheetah.org/resource-library/genetic-basis-for-species-vulnerability-in-the-cheetah/"],
			["The Amish", "https://www.pbs.org/wgbh/evolution/library/06/3/l_063_03.html"],
			["Castaway lizards", "https://www.ucdavis.edu/news/caribbean-lizards-settle-founder-effect-controversy"],
		]),
		K.heading("Keep reading"),
		K.links([
			["Genetic drift", WIKI + "Genetic_drift"],
			["Fixation", WIKI + "Fixation_(population_genetics)"],
			["Gene flow", WIKI + "Gene_flow"],
			["Bottlenecks", WIKI + "Population_bottleneck"],
			["Founder effect", WIKI + "Founder_effect"],
			["The Moran model", WIKI + "Moran_process"],
		]),
		LearnQuiz.one("There are more than 200,000 northern elephant seals now. Why is their variety still so low?",
			["They all come from about 20 survivors", "Seals don't need variety", "People still hunt them"], 0,
			"Every seal alive goes back to that tiny group. The numbers came back, but [b]lost versions didn't[/b]."),
	]

# The mix-ups that biology students really have, from a study of their answers
# (Andrews and others, 2012: https://doi.org/10.1187/cbe.11-12-0107), plus a few
# lines that are true, so "myth" isn't always the answer.
static func _myths() -> Array:
	return [
		K.opener("True or myth?", "Can you spot the mix-ups?", "detective", 150),
		K.text("Lots of college students get these wrong. Read each line, decide, then click. They come in a new order every time you open this page."),
		LearnQuiz.myths([
			["Animals drift because they need to adapt to a new place.", false, "Nothing about drift comes from a need. Needing something doesn't change anybody's genes. Drift is [b]chance[/b]."],
			["Drift only happens after a disaster.", false, "It happens [b]every generation[/b]. A disaster just makes it stronger for a while."],
			["Big populations drift too.", true, "They do, only [b]slowly[/b]. No group is so big that luck stops completely."],
			["Drift is when animals move somewhere else.", false, "The word sounds like it! But moving genes between groups is [b]gene flow[/b]. Drift happens without anybody going anywhere."],
			["Drift is a kind of evolution.", true, "Evolution means that a population's mix changes over the generations. Drift does that, and so does [b]natural selection[/b]."],
			["Drift makes new versions of a gene.", false, "New versions come from [b]mutation[/b]. Drift only changes how common the versions are that already exist."],
			["Drift can make a harmful version more common.", true, "Drift [b]can't see[/b] what helps and what hurts. In a small group, a bad version can get lucky."],
			["If a version took over, it must have been better.", false, "It may just have been lucky. You'd have to see it win [b]again and again[/b] to know."],
			["Two groups must be apart for drift to happen.", false, "Drift goes on inside [b]one single group[/b]. Being apart only means the two groups can't mix back together."],
			["Drift usually lowers the variety inside a group.", true, "Versions get lost by luck, and drift never brings one back. [b]Small groups[/b] lose them fastest."],
		]),
		K.big("Drift is [b]chance[/b]. It isn't a need, a disaster, a journey or an improvement."),
		K.note("Based on a study of real student answers."),
		K.links([["Andrews and others, 2012", "https://doi.org/10.1187/cbe.11-12-0107"]]),
	]

static func _word_cards() -> Array:
	return [
		K.opener("Words to know", "Can you say it before you look?", "magnifier"),
		K.text("Pick a card. Say what the word means, out loud or in your head, and [b]then[/b] click to check. Trying to remember is what makes it stick."),
		LearnQuiz.cards([
			["bead-b", "Gene", "A piece of DNA that affects a trait, such as color."],
			["blob-r1", "Allele", "One version of a gene. Red, green and blue are alleles."],
			["dish-mix", "Population", "A group that lives together and has babies together."],
			["swirl", "Genetic drift", "A change in the mix of alleles by pure chance."],
			["crown", "Natural selection", "A version spreads because it helps its owner live or have babies."],
			["tree", "Evolution", "A population's mix of alleles changing over generations."],
			["trophy", "Fixed", "Everybody has it. The allele is at 100%."],
			["puddle-g", "Lost", "Nobody has it anymore. The allele is at 0%."],
			["bag", "Sampling error", "A small random sample almost never matches the group it came from."],
			["gate-open", "Gene flow", "Alleles move into a group when visitors have babies there."],
			["blob-y1", "Mutation", "A copying mistake in DNA. It can make a new allele."],
			["snow", "Bottleneck", "A population crashes, and only a few are left to breed."],
			["boat", "Founder effect", "A few leave and start a new group with only what they brought."],
			["blob-b1", "Effective population size", "How big a group acts when it drifts. It depends on who breeds."],
			["peek-rb", "Recessive", "It only shows if you carry two copies. One copy stays hidden."],
		]),
		K.big("All of them out of your head? Then you know [b]the whole story[/b].", "trophy"),
	]

# ===========================================================================
#  HOW THE LAB WORKS
# ===========================================================================
static func _blobs() -> Array:
	return [
		K.opener("Meet the blobs", "Who lives in this lab?", "blob-g3"),
		K.text("Each blob is one living thing in the population. It has three traits: a [b]color[/b], a [b]shape[/b], and [b]one or three eyes[/b]. Each trait has its own gene."),
		K.all_kinds(),
		K.note("3 colors × 3 shapes × 2 kinds of eyes = 18 kinds of blob. Click one!"),
		K.big("None of it matters. No color, shape or eye count [b]lives longer or has more babies[/b].", "coin"),
		K.text("That's on purpose. If looks don't matter, then every change you see comes from chance. (Lesson 6 is the big exception, and Lesson 10 may hide one too.)"),
		K.beside("magnifier", "The lessons and Drift Events only keep track of [b]color[/b], because one thing is easier to follow than three. The Sandbox tracks all three, and each one drifts on its own.", false),
		K.beside("blob-g2", "Seen a blob with [b]two[/b] eyes? Those are the guides. They talk to you in Learn and in the lab, but they never live in a dish."),
		LearnQuiz.one("A blob has three eyes. What does that help with?",
			["Seeing further", "Nothing", "Finding a partner"], 1,
			"Nothing at all. If looks don't matter, every change you see has to be [b]chance[/b]."),
	]

static func _life() -> Array:
	return [
		K.opener("The life of a blob", "What does a blob do all day?", "blob-r1"),
		K.trio([
			["blob-b1@54", "1. It's born small", "Then it grows for a few seconds."],
			["blob-b1@96", "2. It grows up", "It puffs up for a moment. Now it can have babies."],
			["blob-b1@84 blob-r1@84", "3. It meets another", "Two adults that bump can have one baby."],
			["puddle-b", "4. It gets old", "Then it dies. No color gets extra time."],
		], 96),
		K.heading("What color will the baby be?"),
		K.coin_flip(),
		K.note("One coin flip for color, another for shape, another for eyes."),
		K.text("So who gets born, who dies and who bumps into whom all come down to chance. [b]Add up all that chance, and you get drift.[/b]"),
		K.heading("What's missing, and why"),
		K.trio([
			["bricks", "No food", "Being better at finding food would be natural selection."],
			["meteor", "No predators", "Being better at hiding would be selection too."],
			["dropper", "No mutation", "New colors would keep popping up. (One event, The New Color, tries it out.)"],
		]),
		LearnQuiz.one("A {r} and a {b} have a baby. What color will it be?",
			["Purple", "Red or blue, a coin flip", "Whichever color is more common"], 1,
			"The baby copies [b]one[/b] of its two parents, and the coin doesn't care which color is ahead."),
	]

static func _tracker() -> Array:
	return [
		K.opener("Reading the tracker", "Who's winning right now?", "trophy"),
		K.text("The bars in the panel show how much of the population each color has, live. The lines below them show how that changed over time."),
		K.chart_tracker(),
		K.note("Red is ahead here with 42%. The three shares always add up to 100%."),
		K.trio([
			["swirl", "The bars never sit still", "That everyday wobble is drift."],
			["crown", "A bar hits 100%", "That color is fixed, and the others stay at 0%."],
			["puddle-g", "A bar hits 0%", "That color is lost."],
		]),
		K.beside("meteor", "After an event, the panel puts [b]before[/b] and [b]after[/b] next to each other, so you see what that one moment changed. That way you can tell a sudden hit from the slow everyday wobble.", false),
		LearnQuiz.one("Green's bar just hit 0%. Nobody new comes in. When will green be back?",
			["Never", "After a few more generations", "When the other bars get smaller"], 0,
			"No green parents means no green babies. [b]Lost is lost[/b], unless a visitor or a mutation brings it back."),
	]

static func _speed() -> Array:
	return [
		K.opener("Speed and controls", "Can I make it go faster?", "rocket"),
		K.trio([
			["snail", "Slow it down", "Good for watching one blob closely."],
			["rocket", "Speed it up", "Up to twice as fast in the lessons, 3 times in the Sandbox."],
		], 118),
		K.text("The speed slider only changes [b]how fast time passes[/b]. It never helps any color. In the Sandbox, the [b]−[/b] and [b]+[/b] keys work too."),
		K.beside("rocket", "Some lessons need a winner. If time runs out before a color has taken over, the dish [b]fast-forwards[/b] by itself until one has. Same rules, just quicker.", true, 110),
		K.beside("hourglass", "Need a moment? The pause button or the [b]space bar[/b] stops everything, in every lab. Click any blob to find out more about it.", false),
		K.big("Before you press anything, [b]write down the numbers[/b]. Then compare.", "magnifier"),
		K.text("Drift Events save the before and after for you. In the Sandbox, the Events tab keeps the last one for you."),
	]

static func _modes() -> Array:
	return [
		K.opener("The three modes", "Where should I start?", "gate-open", 140),
		K.beside("bulb", "[b]Lessons.[/b] Start here! Ten short lessons, in order. You guess first, then find out if you were right."),
		K.beside("meteor", "[b]Drift Events.[/b] Six experiments. You check the numbers, set off the event yourself, then see what changed.", false),
		K.beside("dropper", "[b]Sandbox.[/b] Your own lab. Add blobs, drop meteors, build fences and change the rules. There are six goals if you want a challenge."),
		K.big("Lessons first, then Drift Events, then [b]go wild in the Sandbox[/b].", "trophy"),
	]

# ===========================================================================
#  LESSON GUIDES
# ===========================================================================
static func _pure_luck() -> Array:
	return [
		K.opener("Pure Luck", "Does a color have to be better to take over?", "coin"),
		K.heading("What's in the lab"),
		K.trio([["blob-r1", "4 red", ""], ["blob-g1", "4 green", ""], ["blob-b1", "4 blue", ""]], 84),
		K.text("One dish, 12 blobs, room for 16. No color gets any help."),
		K.heading("What you'll see"),
		K.text("The blobs grow up, bump into each other and have babies. The graph wobbles. One color drops out, then another, until one has everything. Next time, the winner may be different. If nobody has won after three minutes, the dish fast-forwards to the end."),
		K.chart_lesson_one(),
		K.note("One example with 12 blobs. Blue took over here, but green or red could have."),
		K.big("A color doesn't need to be better to take over. [b]Chance is enough.[/b]"),
		K.beside("magnifier", "[b]Watch for[/b] the first color to drop out. It isn't always the one that fell behind early. And notice how, when only one or two blobs of a color are left, one death can end it.", true, 118),
		K.chat([
			["blob-b2", "Blue won, so blue must be better!"],
			["blob-g2", "Same rules for all of us. Run it five times and count who wins."],
		]),
	]

static func _long_shot() -> Array:
	return [
		K.opener("The Long Shot", "Can a rare color beat a common one on luck alone?", "blob-r2"),
		K.heading("What's in the lab"),
		K.trio([["blob-b1", "8 blue", ""], ["blob-r1", "2 red", ""], ["blob-g1", "2 green", ""]], 84),
		K.text("The rules are the same as in Lesson 1. A scoreboard keeps count of who wins each run."),
		K.heading("What you'll see"),
		K.text("Blue usually wins, and it looks like it was always going to. But every so often a rare color takes over instead. Nothing was different about that run. It was just that color's lucky day."),
		K.wheel(),
		K.big("Your chance of taking over is [b]your share at the start[/b]."),
		K.beside("magnifier", "[b]Watch for[/b] how the scoreboard changes. After 10 runs it can be way off. After 30 it should be closer to 67, 17 and 17. A few runs are a small sample, so they jump around too! No time for 30 runs? The results page has a button that does 20 quick ones for you.", true, 118),
		K.chat([
			["blob-g2", "Green won! It must have a secret power."],
			["blob-b2", "A 1 in 6 chance happens about one time in six. This was it!"],
		]),
	]

static func _small_large() -> Array:
	return [
		K.opener("Small vs Large", "Why does group size change how fast drift works?", "dish-mix", 150),
		K.heading("What's in the lab"),
		K.trio([
			["blob-r1", "Small dish: 9 blobs", "3 of each color"],
			["blob-r1 blob-g1 blob-b1", "Large dish: 27 blobs", "9 of each color"],
		], 84),
		K.text("Both dishes are equally crowded. The only difference is how many blobs live there."),
		K.heading("What you'll see"),
		K.text("The small dish lurches around. Colors drop out, and one usually takes over before time is up. The large dish barely moves and may not finish at all."),
		K.chart_sizes(),
		K.note("The same idea with even bigger differences: 8 blobs against 200."),
		K.big("Small groups take [b]small samples[/b], and small samples are wild."),
		K.beside("magnifier", "[b]Watch for[/b] which dish settles first. Then ask yourself which dish's winner would have been easier to guess.", true, 118),
		K.chat([
			["blob-r2", "The big group is better at keeping the strongest color!"],
			["blob-b2", "There is no strongest color. It's just better at keeping what it started with."],
		]),
	]

static func _parallel() -> Array:
	return [
		K.opener("Parallel Worlds", "Same start, same rules. Same ending?", "dish-mix", 150),
		K.heading("What's in the lab"),
		K.text("Nine tiny sealed dishes. Each one starts with 2 {r}, 2 {g} and 2 {b}. When one color takes over a dish, its rim lights up in that color."),
		K.heading("What you'll see"),
		K.text("Nine matching worlds start moving, and within seconds they look different. One might turn red early while another takes ages and goes blue."),
		K.nine_worlds(),
		K.note("One possible ending. Yours will be different."),
		K.big("Groups that are kept apart [b]grow apart[/b], even with the same start."),
		K.beside("magnifier", "[b]Watch for[/b] how many worlds end up the same color. If one color really were better, you'd see it win almost everywhere.", true, 118),
		K.chat([
			["blob-b2", "Five of the nine went blue! Blue is strong."],
			["blob-r2", "Five out of nine can easily happen by luck. Check the tally after a few more runs."],
		]),
	]

static func _gate() -> Array:
	return [
		K.opener("Gene Flow", "What happens when two separate groups start mixing?", "gate-open", 140),
		K.heading("What's in the lab"),
		K.trio([
			["dish-mix", "Two dishes", "15 blobs in each, 5 of every color"],
			["gate-shut", "A glass bridge", "Its gate is shut at first. Each time it opens, 7 blobs from each side visit the other"],
		], 112),
		K.heading("What you'll see"),
		K.text("The graph shows how [b]different[/b] the two dishes are. While the gate is shut, the line climbs. When it opens and visitors cross, the line usually falls toward the dashed line, where the dishes are as alike as one mixed group."),
		K.chart_gate(),
		K.note("The average of 600 pairs of groups. Your single run will be a lot bumpier than this."),
		K.big("Visitors [b]pull two groups back together[/b]."),
		K.beside("magnifier", "[b]Watch for[/b] the blobs with a yellow ring. They are the visitors, and chance picked them. If a color has died out on one side, see whether a visitor brings it back.", true, 118),
		K.chat([
			["blob-r2", "The gate opened, but nothing changed!"],
			["blob-g2", "Chance picks the visitors, so sometimes they bring the same mix that was already there. Wait for the next opening."],
		]),
	]

static func _luck_or_edge() -> Array:
	return [
		K.opener("Drift vs Selection", "How is a real advantage different from pure luck?", "crown", 120),
		K.heading("What's in the lab"),
		K.trio([
			["coin", "Left dish: pure drift", "18 blobs, 6 of each color. Nobody gets help."],
			["blob-r1", "Right dish: red gets help", "Also 6 of each, but red blobs live 55% longer. They wear a crown."],
		], 100),
		K.text("Here one color really [b]is[/b] better. That's the point: you get to see what a real advantage looks like."),
		K.heading("What you'll see"),
		K.text("The left dish wanders and lands somewhere. In the right dish, red keeps climbing. It may not win every single time, but it climbs run after run."),
		K.chart_luck_or_edge(),
		K.note("Red's share in ten example populations of 20 blobs, all starting half red."),
		K.big("Drift's winners are [b]all over the place[/b]. Selection's winners [b]pile up[/b]."),
		K.beside("magnifier", "[b]Watch for[/b] the tally after a few runs. Then think about this: if the right dish were much smaller, would red's advantage matter more or less?\n\n(Less. In a tiny group, luck drowns it out.)", true, 118),
		K.chat([
			["blob-g2", "Red lives longer, so red always wins."],
			["blob-r2", "I wish! It makes winning more likely, not certain. I can still be unlucky."],
		]),
	]

static func _few_parents() -> Array:
	return [
		K.opener("Only a Few Parents", "Two crowds of the same size. Can one of them drift faster?", "crown", 120),
		K.heading("What's in the lab"),
		K.trio([
			["blob-r1 blob-g1 blob-b1", "Left dish: everybody", "21 blobs, 7 of each color. Any two grown-ups can have babies."],
			["crown", "Right dish: crowns only", "Also 21 blobs, but only the few with a crown can."],
		], 84),
		K.text("Luck hands out the crowns, and it never looks at color. When a crowned blob dies, its crown lands on another grown-up. You choose how many there are, from 3 to 10."),
		K.heading("What you'll see"),
		K.text("Both dishes stay just as full. But the right one swings much harder, because every baby is a copy of one of a handful of parents. It usually loses a color first."),
		K.chart_parents(),
		K.note("Blue's share in ten example populations of 20 blobs. On the right, 3 random blobs are the parents of each new generation."),
		K.big("Drift counts [b]parents[/b], not blobs."),
		K.text("Biologists call this the [b]effective population size[/b]: how big a group [b]acts[/b] when it drifts. A herd of 100 with a single father acts like a group of about 4."),
		K.beside("magnifier", "[b]Watch for[/b] how many different parents each dish had. The results page counts them for you. Then try it with 10 crowns. The two dishes should look more alike.", true, 118),
		K.chat([
			["blob-g2", "There are 21 of us in both dishes, so we drift the same."],
			["blob-r2", "Twenty-one alive, but only three of us have babies. Guess whose colors you'll see next."],
		]),
	]

static func _family_tree() -> Array:
	return [
		K.opener("Family Tree", "Go back far enough. Who is everybody related to?", "tree", 150),
		K.heading("What's in the lab"),
		K.trio([
			["blob-r1 blob-g1 blob-b1 blob-y1", "8 founders", "Two of each color, and each has its own family number."],
			["coin", "One color parent", "A baby copies its color and number from one of its two parents."],
			["hourglass", "A rewind", "The lab remembers every blob, so it can play the run backwards."],
		], 84),
		K.heading("What you'll see"),
		K.text("Family numbers disappear one after another. Then time stops and it's your turn. You click two blobs with the same number and drag time [b]backwards[/b]. Dead blobs come back, and babies shrink back into the parent they copied. Keep going, and your two blobs turn out to come from the same one."),
		K.chart_families(),
		K.note("The average of 400 dishes with 8 founders. Your own run will drop in steps."),
		K.text("Then you rewind everybody at once. Blobs with family alive today stay bright and the rest turn gray. The dish stays full all the way back, but fewer and fewer blobs are bright."),
		K.big("Go back in time and the lines keep [b]joining[/b], until one founder is left."),
		K.text("This is drift seen from the other side. Going forward, families are lost by luck. Going backward, everybody's lines meet. Biologists call that the [b]coalescent[/b], and they use it to work out how big groups were long ago."),
		K.beside("magnifier", "[b]Watch for[/b] the last two families. Getting from eight down to two is quick, but the last two can hang on for as long as all the others together.", true, 118),
		K.chat([
			["blob-r2", "We all go back to founder 5. So founder 5 was the only blob alive!"],
			["blob-b2", "There were eight. The others had kids too. Their colors just stopped being copied somewhere along the way."],
		]),
	]

static func _hidden_genes() -> Array:
	return [
		K.opener("Hidden Genes", "A color disappears. Is it really gone?", "peek-rb", 140),
		K.heading("What's in the lab"),
		K.trio([
			["peek-rr", "Two red genes", "Looks red."],
			["peek-rb", "One of each", "Looks red too, but hides a blue gene."],
			["peek-bb", "Two blue genes", "Looks blue."],
		], 96),
		K.text("In this lesson a blob carries [b]two[/b] color genes, one from each parent. In all the others it copies just one, to keep things simple. You start by making babies by hand. Then you watch a dish of 12."),
		K.heading("What you'll see"),
		K.text("There aren't many blue blobs, so they often disappear. The X-ray button shows whether blue genes are still hiding inside red blobs. If they are, two red parents can have a blue baby, and blue is back."),
		K.chart_hidden(),
		K.note("One example dish. Nobody looks blue for over half a minute, but the blue genes never left."),
		K.big("What you see isn't everything a group [b]carries[/b]."),
		K.text("The gene that shows is called [b]dominant[/b] and the one that hides is [b]recessive[/b]. That doesn't make red better or stronger. Both genes get passed on by the same coin flip, and drift moves them both around."),
		K.beside("magnifier", "[b]Watch for[/b] the moment the last blue blob dies. Before you press X-ray, guess: is blue hiding, or gone for good?", true, 118),
		K.chat([
			["blob-r2", "No blue blobs left, so blue is extinct!"],
			["peek-rb", "Look again. I'm red on the outside, but I've got a blue gene. My kids might show it."],
		]),
	]

static func _detective() -> Array:
	return [
		K.opener("Drift Detective", "Something changed these dishes. Can you tell what it was?", "detective", 150),
		K.heading("What's in the lab"),
		K.trio([
			["coin", "Luck", "Pure drift. Nobody gets help."],
			["crown", "An advantage", "One color lives more than twice as long."],
			["boat", "Visitors", "New blobs keep coming in from outside."],
		], 96),
		K.text("Six dishes start exactly the same. The lids go on, a minute of blob life flies by, and the lids come off. The same cause was at work in all six. Your job is to say which one it was. There are three cases."),
		K.heading("What you'll see"),
		K.text("One dish on its own tells you almost nothing, because all three causes can turn a dish mostly blue. Put six side by side, and each cause makes its own picture:"),
		K.trio([
			["dish-r dish-b dish-g", "Every dish is different", "Luck. Each dish went its own way."],
			["dish-b dish-b dish-b", "Same color everywhere", "An advantage. It pushes the same way every time."],
			["dish-mix dish-mix dish-mix", "Dishes stay mixed", "Visitors. They bring lost colors back."],
		], 62),
		K.heading("Two questions that solve a case"),
		K.text("[b]1.[/b]  Does the same color lead in almost every dish? Then it's an advantage.\n[b]2.[/b]  If not, do most dishes still have all three colors? Yes means visitors, no means luck."),
		K.big("One dish is a story. [b]Many dishes are evidence.[/b]"),
		K.text("If three colors are equally lucky, the same one wins all six dishes only about 1 time in 240. So it could still be luck, but you'd be brave to bet on it."),
		K.beside("magnifier", "[b]Watch for[/b] sneaky cases. Now and then luck makes six dishes look alike. If you aren't sure, press [b]Try six fresh dishes[/b] and see if the pattern comes back.", true, 118),
		K.chat([
			["blob-b2", "Dish A is all blue. Blue must have an advantage. Case closed!"],
			["detective", "Not so fast. Let's look at the other five dishes first."],
		]),
	]

static func _bottleneck() -> Array:
	return [
		K.opener("Bottleneck", "If the population recovers, does its diversity recover too?", "dish-b", 150),
		K.heading("What you do"),
		K.text("Start with 24 blobs, 8 of each color. Choose how bad the crash is, then set it off. Most blobs die at random, and the survivors breed until the dish is full again."),
		K.story_bottleneck(),
		K.heading("What you'll see"),
		K.text("The dish empties, then slowly fills back up. The count recovers completely. But the new blobs can only be the colors that survived."),
		K.chart_crash(),
		K.big("A crash is drift at [b]full strength[/b]."),
		K.beside("magnifier", "[b]Watch for[/b] the mix before the crash and the mix after the dish is full again. That's the real cost. Then crash it a second time.", true, 118),
		K.chat([
			["blob-b2", "The ones who made it were the toughest!"],
			["blob-r2", "Nope, just the luckiest. The crash picked at random."],
		]),
	]

static func _founder() -> Array:
	return [
		K.opener("Founder Effect", "How can a new group lose diversity if nobody dies?", "boat", 160),
		K.heading("What you do"),
		K.text("There's a full mainland with 24 blobs and an empty island. Choose how many blobs make the trip, then send them. Chance picks who goes."),
		K.story_founder(),
		K.heading("What you'll see"),
		K.text("A handful land and start having babies. Soon the island is full, but its mix can look nothing like the mainland's. Sometimes a color is missing completely."),
		K.big("A new group only gets [b]what its founders brought[/b]."),
		K.beside("magnifier", "[b]Watch for[/b] the colors the island is missing, and whether its leading color matches the mainland's. Run it again and the island will probably come out different.", true, 118),
		K.chat([
			["blob-g2", "Isn't this the same as a bottleneck?"],
			["blob-b2", "Close! In a bottleneck the whole group crashes. Here the mainland is still fine. We just left."],
		]),
	]

static func _disaster() -> Array:
	return [
		K.opener("Natural Disaster", "Can something that ignores color still wipe out a color?", "meteor", 150),
		K.heading("What you do"),
		K.text("Aim a danger zone anywhere in the dish, then click to strike. Every blob inside it dies. The survivors breed back, and you can strike again."),
		K.story_disaster(),
		K.note("Six families start out side by side, and babies stay near their parents. So colors stand in clumps."),
		K.text("The disaster has no idea what red is. But it hit the spot where most of the {r} happened to live, so red took most of the damage."),
		K.big("It hit a [b]place[/b], not a color. The mix changed anyway."),
		K.beside("magnifier", "[b]Watch for[/b] the count inside the zone as you move it around. Try hitting a mixed area, then a clump, and compare.", true, 118),
		K.chat([
			["blob-r2", "It killed mostly reds. That's selection against red!"],
			["blob-g2", "Selection would mean they died because they were red. They died because of where they stood."],
		]),
	]

static func _one_down() -> Array:
	return [
		K.opener("One Blob Down", "How small can a drift step be and still change everything?", "puddle-g", 150),
		K.heading("What you do"),
		K.text("There are 12 blobs, and nobody gets old. Each time you press the button, one random blob dies and one random survivor has a baby. So there are always 12."),
		K.lineup([
			["Before", "rgbrxgbrgbrgb", "4 · 4 · 4"],
			["After", "rgbrnbbrgbrgb", "4 · 3 · 5"],
		], 48),
		K.note("Red, green, blue. One green blob died and a blue baby took its place."),
		K.heading("What you'll see"),
		K.text("One press hardly changes anything. But press it again and again and the small changes pile up, until a color hits zero and is gone."),
		K.big("Big changes can be made of [b]tiny random steps[/b]."),
		K.text("Scientists use this exact setup to study drift. It's called the %s." % K.link("Moran model", WIKI + "Moran_process")),
		K.beside("magnifier", "[b]Watch for[/b] which color loses its last blob first. It's usually one that was already rare, but never because it was the \"worst.\"", true, 118),
		K.chat([
			["blob-b2", "There are still 12 of us, so nothing happened."],
			["blob-r2", "The mix changed! And once a color hits zero, it can't come back."],
		]),
	]

static func _split() -> Array:
	return [
		K.opener("Habitat Split", "What happens to a group that gets cut in two?", "gate-shut", 150),
		K.heading("What you do"),
		K.text("Start with 27 blobs, 9 of each color, all mixed together. Choose where the wall goes, then raise it. You can take it down again whenever you like."),
		K.trio([
			["dish-mix", "One group", "Everybody can meet everybody."],
			["bricks", "The wall goes up", "Like a new river, a road or rising water."],
			["dish-r dish-b", "Two groups", "Each side drifts by itself."],
		], 96),
		K.heading("What you'll see"),
		K.text("At first nothing seems to happen, because nobody died. Then the two sides slowly stop looking alike. The smaller you make one side, the wilder it swings."),
		K.big("Nobody has to die for a split to matter. [b]Being apart is enough.[/b]"),
		K.text("This happens to real animals when a road or a farm cuts through a forest. That's why people build %s: bridges and tunnels that let animals meet again." % K.link("wildlife crossings", WIKI + "Wildlife_crossing")),
		K.beside("magnifier", "[b]Watch for[/b] how different the two sides get before you take the wall down, and how fast they mix afterwards. A color that died out on both sides won't come back.", true, 118),
		K.chat([
			["blob-g2", "My side went all green. Green must do better over here!"],
			["blob-r2", "Both sides have the same rules. Split us again and it could be red."],
		]),
	]

static func _new_color() -> Array:
	return [
		K.opener("The New Color", "One blob is born a color nobody has. What happens to it?", "blob-y1"),
		K.heading("What you do"),
		K.text("There are 12 blobs in the usual three colors. Press the button and the next baby is born golden. That's a [b]mutation[/b]: a small copying mistake in a gene. Gold isn't better or worse than any other color."),
		K.lineup([
			["Before", "rgbrgbrgbrgb", "4 · 4 · 4"],
			["After", "rgbrgbnyrgbrgb", "one gold"],
		], 44),
		K.heading("What you'll see"),
		K.text("Gold is often gone within a minute or two. It has to grow up and have a baby before it dies, and that takes luck. But about 1 time in 7, gold takes over the whole dish."),
		K.big("Most new mutations [b]vanish[/b]. A very few win, by luck alone."),
		K.text("In this small dish that chance is still pretty good. In a group of thousands it would be tiny. Even a [b]helpful[/b] mutation is usually lost while only one or two have it."),
		K.beside("magnifier", "[b]Watch for[/b] the moment gold has its second blob. Two is much safer than one. Then try it a few more times and look at your score.", true, 118),
		K.chat([
			["blob-y1", "I took over the dish! I must be special."],
			["blob-b2", "Six golden babies before you didn't make it. You were the lucky one."],
		]),
	]

static func _sandbox() -> Array:
	return [
		K.opener("Sandbox", "What can you make chance do?", "dropper", 140),
		K.text("This is your own lab. Start with 2 to 40 blobs and choose the mix for each trait. After that, it's up to you."),
		K.heading("Your tools"),
		K.trio([
			["magnifier", "Inspect", "Click a blob to see its traits, generation and children."],
			["dropper", "Spawn", "Add new blobs with the traits you choose."],
			["meteor", "Meteor", "Aim it and strike a spot."],
		], 88),
		K.trio([
			["bricks", "Fence", "Drag to build one. Click a fence to take it down."],
			["swirl", "Stir", "A gust that scatters blobs and breaks up clumps."],
		], 88),
		K.note("Keys 1 to 5 switch tools."),
		K.heading("Three disasters"),
		K.trio([
			["meteor", "Meteor", "Hits one spot. Whoever stands there is gone."],
			["twister", "Tornado", "Carries blobs off. Some die, and the rest land somewhere new, even over a fence."],
			["wave", "Flood", "Covers one side. Only the blobs on dry ground live."],
		], 104),
		K.note("They hit places, never colors. The tornado even works like gene flow, because it mixes groups that were apart."),
		K.heading("The four tabs"),
		K.trio([
			["dropper", "Tools", "What your mouse does in the dish."],
			["meteor", "Events", "One Blob Down, Bottleneck, the three disasters, and Chaos Mode, which sets them off on a timer."],
		], 88),
		K.trio([
			["hourglass", "World", "The rules for every blob: how many fit, how long they live, how fast they move."],
			["magnifier", "Data", "The graph over time, and a diary of everything that happened."],
		], 88),
		K.beside("trophy", "The [b]Goals[/b] button in the corner has six things to try, like a comeback after a crash. You can't lose.", false, 118),
		K.big("Nothing in the Sandbox picks on a trait. It's [b]still pure drift[/b].", "coin"),
		K.beside("bricks", "[b]Try this:[/b] build a fence from glass to glass, then wait. The two sides will often end up with different colors. Then take the fence down and watch them mix again."),
	]
