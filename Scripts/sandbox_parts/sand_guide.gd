class_name SandGuide
extends RefCounted

# The words behind the Sandbox's Guide button.

static func pages(box) -> Array:
	return [["Start", "rocket", _start(box)], ["Tools", "dropper", _tools(box)], ["Events", "meteor", _events()], ["Why drift", "coin", _why()]]

static func _start(box) -> Array:
	return [
		_tour_button(box),
		LearnKit.rich("This is your own lab. No lesson, no score, no end. Change one thing, then watch what chance does with it.", 19),
		LearnKit.trio([
			["dish-mix", "1. Build a world", "Pick how many blobs and how they're mixed. The dish shows you live."],
			["dropper", "2. Change something", "Add blobs, build fences, drop a meteor, or change the rules."],
			["magnifier", "3. Watch the Data page", "See which versions grow, shrink or disappear."],
		], 96),
		LearnKit.heading("How blobs live"),
		LearnKit.rich("Babies grow up in 9 seconds. When two grown-ups bump, they have one baby. For each trait, the baby copies a [b]random parent[/b]. Everybody dies of old age in the end, and nobody is born while the dish is full.", 18),
		LearnKit.heading("Good to know"),
		LearnKit.rich("[b]Pause[/b] (or Space) stops time, but every tool still works, so you can set things up calmly.\n[b]New world[/b] lets you build again. Your old world waits until you decide.\n[b]Speed[/b] goes from very slow to very fast. The - and + keys do the same.\nThe [b]trophy button[/b] next to the dish has six things to try.", 18),
	]

static func _tour_button(box) -> Control:
	var line := LabUI.row(12)
	var b := Look.button("Show me around", Vector2(210, 46), 17, true)
	LabUI.boing(b)
	b.pressed.connect(func():
		box.get_tree().get_first_node_in_group("lab_overlay").close()
		SandTour.again(box))
	line.add_child(b)
	line.add_child(LabUI.wrapped("A 2 minute tour where you try everything once. It starts in a new world.", 16, Look.DIM, 700))
	return line

static func _tools(box) -> Array:
	var out: Array = [LearnKit.rich("Pick a tool on the Tools page, or press [b]1[/b] to [b]5[/b].", 19)]
	for i in range(box.TOOLS.size()):
		out.append(LearnKit.beside(SandPanel.TOOL_ART[i], "[b]%d. %s.[/b] %s" % [i + 1, box.TOOLS[i], SandPanel.TOOL_SAYS[i]], true, 78))
	out.append(LearnKit.heading("The World page"))
	out.append(LearnKit.rich("[b]Room for[/b] is how many blobs fit. Births stop there. Small numbers drift fast.\n[b]Lifespan[/b] sets how long new blobs live. Shorter means quicker generations.\n[b]Rest between babies[/b] is how long a parent waits.\n[b]Walking pace[/b] is how fast they roam, and so how well they mix.", 18))
	out.append(LearnKit.heading("The Data page"))
	out.append(LearnKit.rich("Click Color, Shape or Eyes to put it on the graph and in the strip at the top. Dashed lines on the graph are events. Under it is a diary of everything that happened.", 18))
	return out

static func _events() -> Array:
	return [
		LearnKit.rich("Events strike [b]at random[/b] or hit [b]a place[/b]. None of them can see a trait.", 19),
		LearnKit.beside("meteor", "[b]Meteor.[/b] Lands on a random spot and kills every blob standing there, whatever it looks like. In a small group, that can be the last one of its kind.", true, 84),
		LearnKit.beside("twister", "[b]Tornado.[/b] Crosses the dish and picks up every blob it touches. About half die. The others land somewhere random, even past a fence, so it can mix groups that were apart.", true, 84),
		LearnKit.beside("wave", "[b]Flood.[/b] Water comes in from one side and covers about half the dish. Whoever stands in it drowns.", true, 84),
		LearnKit.beside("puddle-b", "[b]One blob down.[/b] One random blob dies. Even that shifts the shares a little.", true, 84),
		LearnKit.beside("snow", "[b]Bottleneck.[/b] A cold snap kills a random 50% to 95% of everybody. The few survivors' mix becomes the whole future.", true, 84),
		LearnKit.beside("wheel", "[b]Chaos mode.[/b] Sets off a random event every so often. Half are single deaths, about a third are disasters, the rest are bottlenecks.", true, 84),
		LearnKit.rich("Under the buttons you can compare the mix from just before and just after the last event.", 18),
	]

static func _why() -> Array:
	return [
		LearnKit.big("Everything you see in here is [b]genetic drift[/b]: change by chance."),
		LearnKit.rich("No color, shape or number of eyes helps a blob live longer or have more babies. If a version takes over, it got lucky. It stood in the right place, met the right partners, or missed the meteor.", 19),
		LearnKit.beside("question", "[b]Why can't I pick one blob and remove it?[/b] Because choosing who dies by how they look is [b]selection[/b], a different force. Here every death is random or hits a place.", true, 100),
		LearnKit.beside("dropper", "[b]Spawning[/b] is the one tool where you choose traits. In nature that's [b]gene flow[/b]: newcomers arriving from another population.", true, 100),
		LearnKit.beside("gate-shut", "[b]Fences[/b] make cut-off populations. Each side drifts by itself, and in time they usually end up different. Take the fence down and gene flow mixes them again.", true, 100),
	]
