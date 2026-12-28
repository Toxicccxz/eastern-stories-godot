extends RefCounted

## 打斗动作, more than two and beasts (DECISIONS「打斗动作」): two pairs strike at once and one figure's blows
## wait for each other; one struck at by two answers the second after the first; what others do is short; one from
## afar runs up; a line about others altogether is told while the first waits. And every shape of beast: what
## it strikes with and what it is struck on are where they meet, it comes back as it stood, its own size, and a
## long body's hinder part stays on the ground.
const Outcome := CombatAttackResult.Outcome
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Quadruped := preload("res://presentation/voxel/actors/voxel_quadruped.gd")
const Tiger := preload("res://presentation/voxel/actors/voxel_tiger.gd")
const Snake := preload("res://presentation/voxel/actors/voxel_snake.gd")
const Crawler := preload("res://presentation/voxel/actors/voxel_crawler.gd")
const Flyer := preload("res://presentation/voxel/actors/voxel_flyer.gd")
const ME: StringName = &"me"
const YOU: StringName = &"you"
const THIRD: StringName = &"third"
const FOURTH: StringName = &"fourth"
const TAGS: Array[StringName] = [&"quick", &"heavy", &"feint", &"guard", &"plain"]
const STEP: float = 1.0/60.0
## Every shape a beast of the game has, about as big as they come.
const SHAPES: Array[String] = ["dog", "big dog", "rat", "tiger", "snake", "small snake", "crawler", "leech", "flyer", "butterfly", "dragon"]
## What a beast's own move is called, and what strikes ("": one of no such move).
const STRIKES_WITH: Dictionary[StringName, StringName] = {&"": &"jaws", &"bite": &"jaws", &"claw": &"paw", &"hoof": &"hoof", &"poke": &"jaws"}

var assertions: int = 0
var failures: Array[String] = []
var _root: Node3D
var _view: WorldVoxelView
var _show: BattleSceneShow


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_data()
	_told_aside()
	_made_up()
	_setup(tree)
	await tree.process_frame
	_brief()
	_from_afar()
	for shape: String in SHAPES:
		_beast_fights(shape)
	_off_hand()
	await _two_pairs(tree)
	await _struck_by_two(tree)
	await _beast_in_a_fight(tree)
	_root.queue_free()
	_view.free()
	TestFeel.restore()
	return {"assertions": assertions, "failures": failures}


## The beasts' cuts and poses: each named is there, each there is used. A brief exchange changes only times
## the others have.
func _data() -> void:
	var data: Dictionary = VoxelFightPose.data()
	var beasts: Dictionary = data["beasts"]
	var used: Dictionary = {"rest": true, "hop": true, "struck": true, "thrown": true}
	var cuts: Dictionary = {"plain": true}
	for word: Array in beasts["contains"]:
		cuts[String(word[1])] = true
	check(cuts.keys().all(func(cut: String) -> bool: return beasts["cuts"].has(cut)) and beasts["cuts"].size() == cuts.size(), "every cut of a beast is there and used: %s" % [cuts.keys()])
	for cut: String in beasts["cuts"]:
		var own: Dictionary = beasts["cuts"][cut]
		check(String(own.get("with", "")) in ["jaws", "paw", "hoof"], "%s: strikes with something it has" % cut)
		for key: String in ["wind", "leap", "meet", "through", "press"]:
			if own.has(key):
				used[String(own[key])] = true
	for key: String in ["pose", "sunk", "after"]:
		used[String(beasts["parry"][key])] = true
	for name: String in used:
		check(beasts["poses"].has(name), "the beasts' pose %s is there" % name)
	for name: String in beasts["poses"]:
		check(used.has(name), "the beasts' pose %s is used" % name)
	for key: String in data["tempo"]["brief"]:
		check(TAGS.any(func(tag: StringName) -> bool: return data["tempo"][String(tag)].has(key)), "brief: %s is a part of a blow" % key)


## While the first waiting line waits for its two: the first one about nobody told of before it.
func _told_aside() -> void:
	var free: Callable = func(_line: BattleNarrationLine) -> bool: return false
	var held: Callable = func(_line: BattleNarrationLine) -> bool: return true
	var first: BattleNarrationLine = _blow(ME, YOU)
	var theirs: BattleNarrationLine = _blow(THIRD, FOURTH)
	check(_aside([first, theirs], free) == theirs, "two others' blow: told meanwhile")
	check(_aside([first, theirs], held) == null, "not while those two are at another")
	check(_aside([first, _blow(THIRD, YOU), theirs], free) == null, "nor before what one of them does first")
	check(_aside([first, _blow(THIRD, &"fifth"), theirs], free).target_id == &"fifth", "in the order they came")
	check(_aside([_blow(THIRD, YOU), _blow(ME, FOURTH)], free) == null, "the player's own blow never comes before its turn")
	check(_aside([first, BattleNarrationLine.new("x"), theirs], free) == null, "nothing past a line about nobody")
	check(_aside([first, _blow(THIRD, FOURTH).with_special_blow()], free) == null and _aside([first, BattleNarrationLine.new("x").with_special(THIRD, "「封」")], free) == null, "no special")
	# Words go with the blow they lead up to; a spell has its aim as a blow its target.
	var says: BattleNarrationLine = BattleNarrationLine.new("x").with_beat(1, THIRD)
	check(_aside([first, says, theirs], free) == says and _aside([first, says, _blow(THIRD, YOU)], free) == null and _aside([first, says, _blow(THIRD, ME)], free) == null, "the words before a blow: only when the blow may be told")
	check(_aside([first, says, theirs], func(line: BattleNarrationLine) -> bool: return line == theirs) == null, "nor while its blow would wait")
	var after: BattleNarrationLine = BattleNarrationLine.new("x").with_beat(1, THIRD)
	check(_aside([first, after], free) == after and _aside([first, after], held) == null, "what is said after a blow: unless that waits too")
	check(_aside([first, BattleNarrationLine.new("x").with_art(THIRD, &"cast/netherbolt", FOURTH), _blow(&"fifth", FOURTH)], free) == null, "not before the spell at the same one")
	check(BattlePresentationController.line_aside([first, theirs] as Array[BattleNarrationLine], ME, first, free) == null, "nor past the line a choice stands on")


## What a wait at the head cost is made up for in a crowd, never between two alone or before a 重.
func _made_up() -> void:
	var due := func(heavy: bool, crowded: bool) -> float: return BattlePresentationController.made_up(-0.9, 0.05, heavy, crowded)
	check(is_equal_approx(due.call(false, true), -BattlePresentationController.MADE_UP), "a crowd: the lines after a wait catch up (%.2f)" % due.call(false, true))
	check(is_equal_approx(due.call(false, false), -0.05), "two alone: they keep their beat (%.2f)" % due.call(false, false))
	check(is_zero_approx(due.call(true, true)) and is_zero_approx(due.call(true, false)), "a 重 has its whole windup")
	check(is_equal_approx(BattlePresentationController.made_up(0.2, 0.05, false, true), 0.2), "nothing is made up before it was waited")
	# A round of nine: the last two's blow is told however many of the others' wait before it.
	var many: Array[BattleNarrationLine] = []
	for index: int in 24:
		many.append(_blow(ME, YOU))
	many.append(_blow(THIRD, FOURTH))
	check(_aside(many, func(_line: BattleNarrationLine) -> bool: return false) == many.back(), "another two's blow is found at the end of a full round")


func _aside(lines: Array[BattleNarrationLine], held: Callable) -> BattleNarrationLine:
	return BattlePresentationController.line_aside(lines, ME, null, held)


## Between two others: over sooner, no feint, no leaning on each other, still for a frame; met all the same.
func _brief() -> void:
	var me: Person = _model(ME)
	var you: Person = _model(YOU)
	for tag: StringName in TAGS:
		for outcome: int in [Outcome.HIT, Outcome.PARRY, Outcome.DODGE]:
			var what: String = "brief, %s, %s" % [tag, ["dodged", "parried", "landed"][outcome]]
			_guard(me, "sword")
			_guard(you, "blade")
			var full: BattleDuelTake = _take(me, you, 2.6, tag, "", outcome)
			full.advance(5.0)
			_guard(me, "sword")
			_guard(you, "blade")
			var take: BattleDuelTake = _take(me, you, 2.6, tag, "", outcome, true, BattleDuelTake.BRIEF)
			check(take.free_at < full.free_at and take.free_at < 0.45 and take.freeze <= 0.021 and not take.pressed, "%s: over sooner (%.2f, %.2f), no stop to speak of" % [what, take.free_at, full.free_at])
			_see_out(take, what, 0.03)


## One from the other side of the ring comes up to it in a bound, not in a frame.
func _from_afar() -> void:
	var me: Person = _model(ME)
	var you: Person = _model(YOU)
	for apart: float in [3.5, 5.0, 7.0]:
		you.get_parent_node_3d().position = Vector3(0, 0, apart)
		_guard(me, "sword")
		_guard(you, "blade")
		var take: BattleDuelTake = _take(me, you, apart, &"quick", "", Outcome.PARRY, true, BattleDuelTake.BRIEF)
		check(take.run_up > 0.05 and take.run_up < 0.45, "%.1f away: it runs up (%.2f s)" % [apart, take.run_up])
		check(is_equal_approx(BattleDuelTake.lands_in(me, &"quick", "", BattleDuelTake.BRIEF, false, BattleDuelTake.run_for(Vector3.ZERO, Vector3(0, 0, 1), apart), 1.0), take.meets), "%.1f away: how long that takes is known before" % apart)
		_see_out(take, "%.1f away" % apart, 0.03, 0.55)
		# Wound up already: it comes up all the same.
		_guard(me, "sword")
		_guard(you, "blade")
		take = _take(me, you, apart, &"heavy", "", Outcome.PARRY, true, BattleDuelTake.FULL, true)
		check(take.sets_off > 0.05 and is_equal_approx(take.sets_off, take.run_up) and take.step > apart - 2.2, "%.1f away, wound up: it runs up (%.2f s)" % [apart, take.sets_off])
		take.me.show(take.sets_off, Vector3.INF)
		check(take.me.figure.position.distance_to(take.there) < 1.6, "%.1f away, wound up: near by the time it strikes (%.2f)" % [apart, take.me.figure.position.distance_to(take.there)])
		take.me.show(0.0, Vector3.INF)
		_see_out(take, "%.1f away, wound up" % apart, 0.03, 0.55)
		# What is thrown goes there itself.
		_guard(me, "throwing")
		_guard(you, "blade")
		take = _take(me, you, apart, &"quick", "", Outcome.HIT, true, BattleDuelTake.BRIEF)
		check(take.run_up == 0.0 and take.released > 0.0 and take.meets > take.released, "%.1f away, thrown: from where it stands" % apart)
		take.advance(5.0)
	you.get_parent_node_3d().position = Vector3(0, 0, 2.6)


## A beast of that shape against one with a sword, each way round.
func _beast_fights(shape: String) -> void:
	var actor := Node3D.new()
	actor.position = Vector3(0, 0, 2.6)
	_root.add_child(actor)
	var beast: VoxelBeast = _beast(shape, actor)
	beast.rotation.y = PI
	var size: Vector3 = beast.scale
	var me: Person = _model(ME)
	check(BattleDuelTake.fights(beast), "%s: fights by exchanges" % shape)
	for tag: StringName in TAGS:
		for outcome: int in [Outcome.HIT, Outcome.PARRY, Outcome.DODGE]:
			_guard(me, "sword")
			_see_out(_take(me, beast, 2.6, tag, "", outcome), "a sword against a %s, %s, %s" % [shape, tag, ["dodged", "parried", "landed"][outcome]], 0.13)
	for verb: StringName in STRIKES_WITH:
		var words: String = "" if verb.is_empty() else BeastCombatActionDefinitions.action(verb).legacy_action_text
		for outcome: int in [Outcome.HIT, Outcome.PARRY, Outcome.DODGE]:
			for tag: StringName in [&"quick", &"heavy"]:
				_guard(me, "sword")
				var take: BattleDuelTake = BattleDuelTake.of(beast, me, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0, 0, -1), 2.6, tag, words, outcome, false, 1.0, 0.0)
				check(take.with == STRIKES_WITH[verb], "a %s, %s: with its %s (%s)" % [shape, verb, STRIKES_WITH[verb], take.with])
				_see_out(take, "a %s, %s, %s, %s" % [shape, tag, verb, ["dodged", "parried", "landed"][outcome]], 0.13)
	# Taken hold of and let go: no jerk of the head.
	beast.leave_fight(0.0)
	if beast.has_method("_process"):
		beast.call("_process", 0.0)
	var crown: Vector3 = beast.part_at(&"crown")
	beast.show_fight(VoxelBeastPose.named(&"rest"))
	check(beast.part_at(&"crown").distance_to(crown) < 0.001, "a %s: at rest in a fight as out of it (%.3f)" % [shape, beast.part_at(&"crown").distance_to(crown)])
	# Wound up from the middle of being thrown back: from where it is.
	beast.show_fight(VoxelBeastPose.named(&"thrown"))
	beast.rotation.x = VoxelBeastPose.named(&"thrown").pitch if beast.stands_on() > 0.0 else 0.0
	beast.position.y = absf(sin(beast.rotation.x))*beast.stands_on()
	var stood: Vector3 = beast.position
	var winds: BattleDuelTake.Part = BattleDuelTake.wound(&"b", beast, Vector3.ZERO, Vector3(0, 0, -1), 0.3, BeastCombatActionDefinitions.action(&"claw").legacy_action_text)
	winds.show(0.0, Vector3.INF)
	check(beast.position.distance_to(stood) < 0.001, "a %s: wound up from where it is (%.3f)" % [shape, beast.position.distance_to(stood)])
	beast.leave_fight(0.0)
	beast.transform = Transform3D(Basis.from_euler(Vector3(0, PI, 0)).scaled(size), Vector3.ZERO)
	check(beast.fight == null and beast.scale.is_equal_approx(size) and beast.position.is_zero_approx() and is_zero_approx(beast.rotation.x), "a %s: as it was (%s, %s)" % [shape, beast.scale, beast.position])
	for segment: Node3D in beast.get("_segments") if beast.get("_segments") != null else []:
		check(shape == "leech" or is_zero_approx(segment.rotation.x), "a %s: lying flat again" % shape)
	actor.free()


## The player's shield or second blade: it stops a beast's jaws and claws too, and a blow that had to wait for
## an earlier one; a 重 wound up on its own draws it back as well.
func _off_hand() -> void:
	var spot := Node3D.new()
	_root.add_child(spot)
	var player := Person.new()
	player.configure(PersonLooks.player(String(CharacterState.GENDER_MALE)))
	spot.add_child(player)
	var sword: Dictionary[StringName, StringName] = {PlayerOutfit.PRIMARY: &"es2:obj/longsword"}
	for cover: StringName in [&"shield", &"second"]:
		var items: Dictionary[StringName, StringName] = sword.duplicate()
		items[&"shield" if cover == &"shield" else PlayerOutfit.SECONDARY] = &"es2:d/snow/obj/shield" if cover == &"shield" else &"es2:d/oldpine/obj/short_sword"
		player.dress_player(items)
		check(player.off_guard() == cover, "the player's other hand: its %s (%s)" % [cover, player.off_guard()])
		for shape: String in ["dog", "tiger", "snake", "rat"]:
			var actor := Node3D.new()
			actor.position = Vector3(0, 0, 2.6)
			_root.add_child(actor)
			var beast: VoxelBeast = _beast(shape, actor)
			beast.rotation.y = PI
			for verb: StringName in [&"bite", &"claw"]:
				for tag: StringName in [&"quick", &"heavy"]:
					_guard(player, "sword")
					var bites: BattleDuelTake = BattleDuelTake.of(beast, player, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0, 0, -1), 2.6, tag, BeastCombatActionDefinitions.action(verb).legacy_action_text, Outcome.PARRY, false, 1.0, 0.0)
					check(bites.parried_with == cover, "a %s, %s, %s: stopped with the %s (%s)" % [shape, tag, verb, cover, bites.parried_with])
					_see_out(bites, "a %s, %s, %s, on the %s" % [shape, tag, verb, cover], 0.13)
			_guard(player, "sword")
			_see_out(_take(player, beast, 2.6, &"quick", "", Outcome.HIT), "a sword and the %s against a %s" % [cover, shape], 0.13)
			actor.free()
		var foe: Person = _model(YOU)
		for brief: bool in [false, true]:
			_guard(player, "sword")
			_guard(foe, "sword")
			var second: BattleDuelTake = BattleDuelTake.of(foe, player, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0, 0, -1), 2.6, &"quick", "", Outcome.PARRY, false, 1.0, 0.0, true, BattleDuelTake.BRIEF if brief else BattleDuelTake.FULL, 0.1)
			second.advance(0.1)
			second.join()
			check(second.parried_with == cover, "one that waited: stopped with the %s (%s)" % [cover, second.parried_with])
			_see_out(second, "one that waited, on the %s" % cover, 0.13)
		var winds: BattleDuelTake.Part = BattleDuelTake.wound(&"p", player, Vector3.ZERO, Vector3(0, 0, 1), 0.3)
		check(is_equal_approx((winds.keys.back()[1] as VoxelFightPose).support.x, -1.0), "a 重 wound up draws the %s back too" % cover)
	_all_home()
	spot.free()


## To the end of `take`: they meet within `near` of the point, nobody outside the blow moves more than `most` in
## a frame, both come back.
func _see_out(take: BattleDuelTake, what: String, near: float, most: float = 0.45) -> void:
	var gap: float = -1.0
	var jump: float = 0.0
	var tail: float = 0.0
	var body: float = 0.0
	var was: Array[Vector3] = [take.me.figure.position, take.you.figure.position]
	var home: Vector3 = take.home
	while take.me.at < 4.0 and not take.over():
		if gap < 0.0 and take.me.at + STEP >= take.meets:
			# (The very moment, between two frames.)
			take.advance(take.meets - take.me.at)
			gap = _off(take)
			body = _from_breast(take)
			tail = _tail(take.me.figure)
		take.advance(STEP)
		for side: int in 2:
			var part: BattleDuelTake.Part = [take.me, take.you][side]
			if take.me.at < take.sets_off or take.me.at > take.meets + 0.1:
				jump = maxf(jump, part.figure.position.distance_to(was[side]))
			was[side] = part.figure.position
	if take.outcome != Outcome.DODGE:
		check(gap >= 0.0 and gap < near, "%s: they meet (%.3f off)" % [what, gap])
	if take.outcome == Outcome.HIT:
		check(body < 0.5*maxf(1.0, take.you.figure.scale.x), "%s: on the one it lands on (%.2f from its breast)" % [what, body])
	check(jump < most, "%s: nobody is moved in a frame (%.2f)" % [what, jump])
	check(tail < 0.2, "%s: its hinder part on the ground (%.2f up)" % [what, tail])
	check(take.over() and take.me.figure.position.distance_to(home) < 0.001 and take.you.figure.position.distance_to(take.thrown if take.outcome == Outcome.HIT else take.theirs) < 0.001, "%s: both back where they stand (%s, %s)" % [what, take.me.figure.position, take.you.figure.position])


func _off(take: BattleDuelTake) -> float:
	var off: float
	if take.me.person == null:
		off = (take.me.figure as VoxelBeast).part_at(take.with).distance_to(take.meeting)
	else:
		off = take.me.person.limb(take.with, take.share_on, take.in_units)[1].distance_to(take.meeting)
	return maxf(off, take._parried_at().distance_to(take.meeting)) if take.outcome == Outcome.PARRY else off


## How far to the side and before the struck one's breast the point is.
func _from_breast(take: BattleDuelTake) -> float:
	var breast: Vector3 = take.you.person.breast(Vector3(0.0, 1.0, 0.17)) if take.you.person != null else (take.you.figure as VoxelBeast).part_at(&"breast")
	return Vector2(take.meeting.x - breast.x, take.meeting.z - breast.z).length()


## How high the end of a long body is over the ground (0: no long body).
func _tail(figure: Node3D) -> float:
	if not (figure is Snake or figure is Crawler) or figure.get("dragon") == true:
		return 0.0
	return (figure.get("_segments") as Array).back().global_position.y/figure.scale.y


## Two pairs: the second's blow is told, and lands, while the first's is on; one of the first's waits.
func _two_pairs(tree: SceneTree) -> void:
	TestFeel.use()
	_all_home()
	_show.begin(_view)
	_show.settle(_four())
	await tree.create_timer(0.5).timeout
	check(not _show._duel and [ME, YOU, THIRD, FOURTH].all(func(id: StringName) -> bool: return _model(id).fight_pose == BattleDuelTake.guard_of(_model(id))), "four in it: each on its weapon's guard")
	var landed: Array[StringName] = []
	var heard: Callable = func(line: BattleNarrationLine, _a: Vector2, _b: Vector2, _c: float) -> void: landed.append(line.actor_id)
	_show.contact.connect(heard)
	_show.play_line(_blow(ME, YOU, Outcome.PARRY, CombatMoveTags.HEAVY))
	await tree.process_frame
	check(_show.holding_lines(_blow(ME, YOU)) and _show.holding_lines(_blow(YOU, ME)), "one's next blow, and the other's answer, wait")
	check(not _show.holding_lines(_blow(THIRD, FOURTH, Outcome.PARRY), false), "two others' does not")
	_show.play_line(_blow(THIRD, FOURTH, Outcome.PARRY), false, false)
	check(_show._takes.size() == 2 and not _show._takes[0].brief and _show._takes[1].brief, "both at once: the player's in full, the others' short")
	check(_show.landing_on().size() == 2 and _show.landing_on().has(YOU) and _show.landing_on().has(FOURTH), "each on its way to its own")
	await tree.create_timer(0.35).timeout
	check(landed.has(THIRD), "the short one has landed")
	await tree.create_timer(1.6).timeout
	check(landed.size() == 2 and _show._takes.is_empty() and not _show.on_its_way(), "both landed, once each: %s" % [landed])
	check([ME, YOU, THIRD, FOURTH].all(func(id: StringName) -> bool: return _model(id).position.length() < 0.35 and not _model(id).poised), "and all four are back")
	_show.contact.disconnect(heard)
	_show.end()
	await tree.create_timer(0.5).timeout


## Struck at by two, one after the other: the second is under way before the first has landed; the one between
## them meets it from where the first left it.
func _struck_by_two(tree: SceneTree) -> void:
	for outcome: int in [Outcome.PARRY, Outcome.HIT, Outcome.DODGE]:
		var what: String = "struck at by two, the second %s" % ["dodged", "parried", "landed"][outcome]
		_all_home()
		_show.begin(_view)
		_show.settle(_four(YOU))
		await tree.create_timer(0.5).timeout
		_show.play_line(_blow(ME, YOU, Outcome.PARRY))
		var second: BattleNarrationLine = _blow(THIRD, YOU, outcome)
		var waited: int = 0
		while _show.holding_lines(second, true) and waited < 120:
			waited += 1
			await tree.process_frame
		var first: BattleDuelTake = _show._takes[0]
		check(first.me.at < first.parts_at and first.me.at > 0.0, "%s: told before the first is over (%.2f of %.2f)" % [what, first.me.at, first.parts_at])
		_show.play_line(second)
		var take: BattleDuelTake = _show._takes.back()
		check(take.you.waits and take.joins > 0.0 and take.meets > take.joins, "%s: it has the first to meet yet" % what)
		var was: Vector3 = _model(YOU).position
		var jump: float = 0.0
		var gap: float = -1.0
		var in_time: bool = false
		waited = 0
		while not _show._takes.is_empty() and waited < 240:
			waited += 1
			await tree.process_frame
			jump = maxf(jump, _model(YOU).position.distance_to(was))
			was = _model(YOU).position
			in_time = in_time or (not take.you.waits and take.me.at < take.meets)
			if gap < 0.0 and take.me.at >= take.meets:
				gap = _off(take)
		check(in_time, "%s: it is in the second before that lands" % what)
		if outcome == Outcome.PARRY:
			check(gap < 0.3, "%s: and stops it (%.2f off a frame after)" % [what, gap])
		check(jump < 0.45, "%s: it is not moved in a frame (%.2f)" % [what, jump])
		await tree.create_timer(0.6).timeout
		check(_model(YOU).fight_pose == BattleDuelTake.guard_of(_model(YOU)) and not _model(YOU).poised, "%s: on guard again" % what)
		_show.end()
		await tree.create_timer(0.5).timeout


## A big beast in a fight: its own size before, in it and after; its blow lands and it goes home.
func _beast_in_a_fight(tree: SceneTree) -> void:
	for shape: String in ["snake", "tiger", "big dog"]:
		_all_home()
		var actor := Node3D.new()
		actor.position = Vector3(0, 0, -2.6)
		_root.add_child(actor)
		var beast: VoxelBeast = _beast(shape, actor)
		var size: Vector3 = beast.scale
		_view.actors[&"beast"] = actor
		_view.place_actor(&"beast", actor.position, 0.0)
		_show.begin(_view)
		_show.settle([[ME, &"beast", false, "sword"], [&"beast", ME, false, ""]])
		await tree.create_timer(0.4).timeout
		var landed: Array[bool] = [false]
		_show.play_line(_blow(&"beast", ME, Outcome.HIT).with_way(BeastCombatActionDefinitions.action(&"bite").legacy_action_text))
		_show.at_landing(func() -> void: landed[0] = true)
		check(_show._takes.size() == 1 and _view.led.has(&"beast"), "a %s: its bite is an exchange" % shape)
		await tree.create_timer(1.6).timeout
		check(landed[0] and _show._takes.is_empty(), "a %s: it lands" % shape)
		_show.play_line(_blow(ME, &"beast", Outcome.HIT, CombatMoveTags.HEAVY))
		await tree.create_timer(2.0).timeout
		_show.end()
		await tree.create_timer(0.6).timeout
		check(beast.scale.is_equal_approx(size) and beast.position.length() < 0.01 and beast.fight == null and _view.led.is_empty(), "a %s: the fight over, its own size (%s of %s), where it was, let go" % [shape, beast.scale, size])
		# Cut short with its claw drawn back: let go too.
		_view.actors[&"beast"] = actor
		_show.begin(_view)
		_show.settle([[ME, &"beast", false, "sword"], [&"beast", ME, false, ""]])
		_show.windup(&"beast", BeastCombatActionDefinitions.action(&"claw").legacy_action_text)
		await tree.create_timer(1.2).timeout
		check(beast.fight != null and _show._solos.is_empty(), "a %s: its claw drawn back" % shape)
		_show.end()
		await tree.create_timer(0.5).timeout
		check(beast.fight == null and _view.led.is_empty(), "a %s: the fight cut short, it stands free" % shape)
		_view.actors.erase(&"beast")
		actor.free()


## A beast as the map's view makes it.
func _beast(shape: String, actor: Node3D) -> VoxelBeast:
	var size: float = {"big dog": 1.35, "rat": 0.55, "snake": 2.3, "crawler": 1.4, "leech": 1.9, "flyer": 0.5, "butterfly": 1.6, "dragon": 2.94}.get(shape, 1.0)
	var beast: VoxelBeast
	match shape:
		"dog", "big dog", "rat":
			var dog := Quadruped.new()
			beast = dog
		"tiger":
			var tiger := Tiger.new()
			tiger.configure({"fur": ["c8642a", "e8a05a", "9a4a20", "2a1a14", "f0e6d8", "1a1210"], "eyes": "d8c24a", "scale": 1.3})
			beast = tiger
		"snake", "small snake", "dragon":
			var snake := Snake.new()
			snake.dragon = shape == "dragon"
			snake.rear = shape == "small snake"
			beast = snake
		"crawler", "leech":
			var crawler := Crawler.new()
			crawler.leech = shape == "leech"
			beast = crawler
		_:
			var flyer := Flyer.new()
			flyer.swallowtail = shape == "butterfly"
			flyer.hover = 0.81 if flyer.swallowtail else 1.6
			beast = flyer
	beast.scale = Vector3.ONE*size
	beast.set_meta("size", beast.scale.x)
	actor.add_child(beast)
	if beast is Quadruped:
		(beast as Quadruped).build({"animal": true, "tail": true})
	return beast


func _take(me: Node3D, you: Node3D, apart: float, tag: StringName, words: String, outcome: int, crowd: bool = false, manner: StringName = BattleDuelTake.FULL, drawn: bool = false) -> BattleDuelTake:
	return BattleDuelTake.of(me, you, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0, 0, 1), apart, tag, words, outcome, drawn, 1.0, 0.0, crowd, manner)


func _four(both_at: StringName = &"") -> Array:
	return [[ME, YOU, false, "sword"], [YOU, ME, false, "blade"], [THIRD, FOURTH if both_at.is_empty() else both_at, false, "sword"], [FOURTH, THIRD, false, "staff"]]


func _blow(from: StringName, to: StringName, outcome: int = Outcome.HIT, tag: StringName = CombatMoveTags.QUICK) -> BattleNarrationLine:
	return BattleNarrationLine.new("x").with_blow(from, to, "试招", outcome, 2 if outcome == Outcome.HIT else -1).with_ring(tag, 0).with_arms(&"sword", "刺伤")


func _guard(person: Person, weapon: String) -> void:
	person.position = Vector3.ZERO
	person.aim = Vector3.INF
	person.poised = false
	person.take_guard(weapon)
	person.seize_pose(BattleDuelTake.guard_of(person))
	person.show_pose()


func _all_home() -> void:
	for id: StringName in [ME, YOU, THIRD, FOURTH]:
		_model(id).position = Vector3.ZERO
		_model(id).seize_pose(null)


func _setup(tree: SceneTree) -> void:
	_root = Node3D.new()
	_root.name = "BattleDuelCrowdTest"
	tree.root.add_child(_root)
	_view = WorldVoxelView.new()
	for one: Array in [[ME, Vector3.ZERO, 0.0], [YOU, Vector3(0, 0, 2.6), PI], [THIRD, Vector3(2.2, 0, 0.4), 0.0], [FOURTH, Vector3(2.2, 0, 3.0), PI]]:
		var actor := Node3D.new()
		actor.name = String(one[0])
		actor.position = one[1]
		_root.add_child(actor)
		_view.actors[one[0]] = actor
		_view.place_actor(one[0], one[1], one[2])
		var person := Person.new()
		person.configure({"coat": "5c3a2e"})
		person.rotation.y = one[2]
		actor.add_child(person)
	var camera := Camera3D.new()
	camera.position = Vector3(8, 1, 1.3)
	camera.rotation.y = PI*0.5
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.0
	_root.add_child(camera)
	_view.camera = camera
	_show = BattleSceneShow.new()
	_root.add_child(_show)


func _model(id: StringName) -> Person:
	return _view.actors[id].get_child(0) as Person


func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)
