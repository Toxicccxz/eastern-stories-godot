extends RefCounted

## 打斗动作, what is told beside the ordinary exchange (DECISIONS「打斗动作」): a 绝招's blows one after another,
## each landing; what one does alone (运功, 施法, a flinch, 放过) and back on guard; a blow with nobody left to be
## struck; one lying there finished with every weapon; a rider on the saddle all through; how one lies.
const Outcome := CombatAttackResult.Outcome
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Quadruped := preload("res://presentation/voxel/actors/voxel_quadruped.gd")
const Remains := preload("res://presentation/voxel/actors/voxel_remains.gd")
const ME: StringName = &"me"
const YOU: StringName = &"you"
const STEP: float = 1.0/60.0
const BOTH: Array = [[ME, YOU, false, "sword"], [YOU, ME, false, "blade"]]
## What is drawn, by a skill's name; "" is bare hands.
const WEAPONS: Array[String] = ["", "sword", "blade", "dagger", "axe", "hammer", "staff", "fork", "whip", "throwing"]
## What a look carries by itself.
const OWN: Array[String] = ["staff", "spear", "glaive", "hammer", "axe", "cleaver", "whisk", "fan"]

var assertions: int = 0
var failures: Array[String] = []
var _root: Node3D
var _view: WorldVoxelView
var _show: BattleSceneShow


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_setup(tree)
	await tree.process_frame
	_chain()
	_alone()
	_in_the_air()
	_lying()
	_finishes()
	_rides()
	_falls_off_the_horse()
	await _told(tree)
	_root.queue_free()
	_view.free()
	TestFeel.restore()
	return {"assertions": assertions, "failures": failures}


## The short way of telling a 绝招's blow: over sooner than an ordinary one, and landing where it should.
func _chain() -> void:
	var me: Person = _on_guard(ME, "sword")
	for weapon: String in WEAPONS:
		me = _on_guard(ME, weapon)
		var you: Person = _on_guard(YOU, "blade")
		for tag: StringName in [&"quick", &"heavy", &"feint"]:
			var took: Dictionary[StringName, float] = {}
			for manner: StringName in [BattleDuelTake.FULL, BattleDuelTake.CHAIN]:
				_on_guard(ME, weapon)
				_on_guard(YOU, "blade")
				var take: BattleDuelTake = _take(me, you, tag, Outcome.HIT, manner)
				took[manner] = take.free_at
				if manner == BattleDuelTake.CHAIN:
					take.advance(take.meets)
					var gap: float = 0.0 if take.with == &"thrown" else me.limb(take.with, take.share_on, take.in_units)[1].distance_to(take.meeting)
					check(gap < 0.1, "%s, %s, in a 绝招: it lands (%.3f off)" % [_name(weapon), tag, gap])
					check(you.fight_pose != you.guard_pose(), "%s, %s, in a 绝招: the one struck shows it" % [_name(weapon), tag])
			check(took[BattleDuelTake.CHAIN] < took[BattleDuelTake.FULL] and took[BattleDuelTake.CHAIN] < 0.6, "%s, %s: a 绝招's blows come fast one after another (%.2f, else %.2f)" % [_name(weapon), tag, took[BattleDuelTake.CHAIN], took[BattleDuelTake.FULL]])


## What one does alone: its moments as fight_poses.json has them, no jump of a hand, and on guard at its end.
func _alone() -> void:
	for named: String in VoxelFightPose.block("acts"):
		if named.begins_with("_"):
			continue
		for weapon: String in ["", "sword", "staff"]:
			var me: Person = _on_guard(ME, weapon)
			var part: BattleDuelTake.Part = BattleDuelTake.act(ME, me, Vector3.ZERO, named, 1.2)
			check(part != null and part.length() > 1.19 and part.length() < 1.21, "%s: as long as it is given" % named)
			var jump: float = 0.0
			var off: float = 0.0
			var stood: Vector3 = me.hand(0)
			var before: Vector3 = stood
			while not part.over():
				part.at += STEP
				part.show(part.at, Vector3.INF)
				jump = maxf(jump, me.hand(0).distance_to(before))
				before = me.hand(0)
				off = maxf(off, before.distance_to(stood))
			part.let_go()
			check(jump < 0.3 and off > 0.1, "%s, %s: seen, and no jump (%.2f in a frame, %.2f off its guard)" % [named, _name(weapon), jump, off])
			check(me.fight_pose == (VoxelFightPose.named(&"rest") if named == "bow" else me.guard_pose()), "%s, %s: over, it stands as it stood" % [named, _name(weapon)])
	check(BattleDuelTake.act(ME, _on_guard(ME, "sword"), Vector3.ZERO, "sing", 1.0) == null, "no such act: none")


## Nobody there: drawn back, through, home, on guard.
func _in_the_air() -> void:
	for weapon: String in WEAPONS:
		var me: Person = _on_guard(ME, weapon)
		var part: BattleDuelTake.Part = BattleDuelTake.in_the_air(ME, me, Vector3.ZERO, Vector3(0, 0, 1), &"heavy", "", 1.0)
		var stood: Vector3 = me.hand(0)
		part.at = part.lands
		part.show(part.at, Vector3.INF)
		check(part.lands > 0.05 and part.lands < part.length() and me.hand(0).distance_to(stood) > 0.15, "%s at nobody: struck all the same (%.2f)" % [_name(weapon), me.hand(0).distance_to(stood)])
		part.at = part.length()
		part.show(part.at, Vector3.INF)
		check(part.over() and me.position.is_zero_approx() and me.fight_pose == me.guard_pose(), "%s at nobody: on guard again" % _name(weapon))


	# A beast that kicks turns about once for it, and is not left spinning.
	var actor := Node3D.new()
	_root.add_child(actor)
	var dog := Quadruped.new()
	dog.build({"animal": true, "tail": true})
	actor.add_child(dog)
	var kick: BattleDuelTake.Part = BattleDuelTake.in_the_air(YOU, dog, Vector3.ZERO, Vector3(0, 0, 1), &"heavy", "后腿一蹬", 1.0)
	var turned: float = 0.0
	var before: float = dog.rotation.y
	while not kick.over():
		kick.at += STEP
		kick.show(kick.at, Vector3.INF)
		turned += absf(angle_difference(before, dog.rotation.y))
		before = dog.rotation.y
	check(turned > PI*1.5 and turned < PI*2.5, "a kick at nobody: about and back again (%.2f)" % turned)
	actor.free()


## How one lies: on the ground all of it, the same way each time, and not everyone alike.
func _lying() -> void:
	var ways: Dictionary = {}
	for coat: String in ["397c87", "5c3a2e", "4a4a50", "7a2f2a", "c9b48a", "24303c"]:
		var actor := Node3D.new()
		_root.add_child(actor)
		var one := Person.new()
		one.configure({"coat": coat})
		actor.add_child(one)
		one.limp = 1.0
		one._process(0.0)
		one.show_pose()
		ways[one.lies_as()] = true
		var highest: float = maxf(maxf(one.hand(0).y, one.hand(1).y), maxf(one.breast().y, maxf(one.elbows[0].global_position.y, one.knees[0].global_position.y)))
		var lowest: float = minf(minf(one.hand(0).y, one.hand(1).y), one.breast().y)
		check(highest < 0.62 and lowest > -0.12, "%s lies on the ground (%.2f to %.2f)" % [coat, lowest, highest])
		check(one.lies_as() == one.lies_as(), "and the same way each time")
		actor.free()
	check(ways.size() > 1, "not everyone alike (%d ways)" % ways.size())


## 了结: every weapon comes down on the one who lies there, whichever way they lie, and the other stands again.
func _finishes() -> void:
	for turned: float in [0.0, PI*0.5, PI]:
		for one: int in WEAPONS.size() + OWN.size():
			var weapon: String = WEAPONS[one] if one < WEAPONS.size() else "own " + OWN[one - WEAPONS.size()]
			var me: Person = _on_guard(ME, weapon) if one < WEAPONS.size() else _carries(OWN[one - WEAPONS.size()])
			var you: Person = _on_guard(YOU, "blade")
			you.rotation.y = turned
			you.limp = 1.0
			you._process(0.0)
			you.show_pose()
			var lies: Vector3 = you.breast()
			var take: BattleDuelTake = _take(me, you, &"heavy", Outcome.HIT, BattleDuelTake.FINISH)
			var what: String = "%s, on one lying at %.1f" % [_name(weapon), turned]
			check(take.you is BattleLyingPart and take.meeting.distance_to(lies) < 0.05, "%s: where the breast is" % what)
			var before: Vector3 = me.position
			var jump: float = 0.0
			while take.me.at + STEP < take.meets:
				take.advance(STEP)
				jump = maxf(jump, me.position.distance_to(before))
				before = me.position
			take.advance(take.meets - take.me.at)
			var limb: Array[Vector3] = me.limb(take.with, 1.0)
			var crosses: Vector3 = Geometry3D.get_closest_point_to_segment(take.meeting, limb[0], limb[1])
			var gap: float = 0.0 if take.with == &"thrown" else crosses.distance_to(take.meeting)
			check(gap < 0.28, "%s: it comes down there (%.2f off, hand %s, point %s, breast %s)" % [what, gap, limb[0], limb[1], take.meeting])
			check(jump < 0.45, "%s: it walks up, no leap in a frame (%.2f)" % [what, jump])
			check(you.breast().distance_to(lies) < 0.001, "%s: the one lying there does not stir" % what)
			var frames: int = 0
			while not take.over() and frames < 400:
				frames += 1
				take.advance(STEP)
			check(take.over() and me.position.distance_to(take.home) < 0.01, "%s: and home (%d frames)" % [what, frames])
			if me != _model(ME):
				me.get_parent().free()
			you.limp = 0.0
	_model(YOU).rotation.y = PI


## A rider fights from the saddle: the seat does not leave it, whatever the blow.
func _rides() -> void:
	var actor := Node3D.new()
	_root.add_child(actor)
	var rider := Person.new()
	rider.configure({"coat": "5c3a2e"})
	actor.add_child(rider)
	rider.mount(Node3D.new(), 1.45)
	if not check(rider.saddle > 0.5, "on horseback (%.2f up)" % rider.saddle):
		actor.free()
		return
	var you: Person = _on_guard(YOU, "blade")
	var feet: float = INF
	for tag: StringName in [&"quick", &"heavy", &"feint", &"guard"]:
		rider.position = Vector3.ZERO
		rider.take_guard("sword")
		rider.seize_pose(rider.guard_pose())
		rider.show_pose()
		var seat: float = rider.torso.global_position.y
		var take: BattleDuelTake = _take(rider, _on_guard(YOU, "blade"), tag, Outcome.HIT, BattleDuelTake.FULL)
		var low: float = INF
		while not take.over():
			take.advance(STEP)
			low = minf(low, rider.torso.global_position.y)
			feet = minf(feet, rider.ankles[0].global_position.y)
		check(low > seat - 0.35, "%s from the saddle: it stays up there (%.2f of %.2f)" % [tag, low, seat])
	check(feet > 0.25, "its feet never on the ground (%.2f)" % feet)
	check(you.position.length() < 2.0, "the one on foot stays near")
	actor.free()


## One killed on horseback: what is left of them lies just where and as big as they fell.
func _falls_off_the_horse() -> void:
	var look: Dictionary = {"coat": "5c3a2e", "mount": {"coat": "6b4630"}}
	var actor := Node3D.new()
	_root.add_child(actor)
	var rider := Person.new()
	rider.configure(look)
	actor.add_child(rider)
	rider.mount(Node3D.new(), 1.45)
	rider.rotation.y = 0.7
	rider.limp = 1.0
	rider._process(0.0)
	for stage: CorpseState.Stage in [CorpseState.Stage.FRESH, CorpseState.Stage.ROTTEN, CorpseState.Stage.SKELETON]:
		var left := Node3D.new()
		_root.add_child(left)
		var body: Node3D = Remains.build(left, look, stage, 0.7, 5)
		var lies: Vector3 = (body as Person).frame.global_position if body is Person else body.global_position
		var off: float = Vector2(lies.x - rider.frame.global_position.x, lies.z - rider.frame.global_position.z).length()
		check(off < 0.02 and (not body is Person or (body as Person).frame.scale.is_equal_approx(rider.frame.scale)), "off the horse, stage %d: it lies where it fell (%.2f off)" % [stage, off])
		left.free()
	actor.free()


## Through the show: the lines of a fight ask for each of these.
func _told(tree: SceneTree) -> void:
	TestFeel.use()
	var me: Person = _on_guard(ME, "sword")
	var you: Person = _on_guard(YOU, "blade")
	_show.begin(_view)
	_show.settle(BOTH)
	await tree.create_timer(0.4).timeout
	# Three blows of a 绝招: each its own exchange, each heard.
	var heard: Array[int] = [0]
	for blow: int in 3:
		var line: BattleNarrationLine = _blow(Outcome.HIT, CombatMoveTags.QUICK).with_special_blow()
		await _until(tree, func() -> bool: return not _show.holding_lines(line))
		_show.play_line(line)
		check(_show._takes.back().manner == BattleDuelTake.CHAIN, "a 绝招's blow: the short way")
		_show.at_landing(func() -> void: heard[0] += 1)
	await _until(tree, func() -> bool: return _show._takes.is_empty())
	check(heard[0] == 3, "all three land (%d)" % heard[0])
	# The one who fell is finished: a blow at one lying there, who keeps their figure for it.
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK), true)
	await _until(tree, func() -> bool: return _show._takes.is_empty() and _show._felled.has(YOU))
	_show.play_line(_blow(Outcome.PARRY, CombatMoveTags.QUICK))
	check(_show._takes.is_empty() and _show._solos.has(ME), "nothing meets a blow at one lying there but one that lands")
	await _until(tree, func() -> bool: return _show._solos.is_empty())
	you.limp = 1.0
	await tree.process_frame
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.HEAVY), true)
	check(_show._takes.back().manner == BattleDuelTake.FINISH, "了结: the finishing blow")
	await _until(tree, func() -> bool: return _show._takes.is_empty())
	# 放过: the weapon let down, and up again.
	_show.spare(ME, YOU)
	check(_show._solos.has(ME), "放过: it lets its weapon down")
	var low: float = me.hand(0).y
	var stood: float = low
	while _show._solos.has(ME):
		await tree.process_frame
		low = minf(low, me.hand(0).y)
	check(low < stood - 0.1, "down (%.2f from %.2f)" % [low, stood])
	_show.end()
	you.limp = 0.0
	# The feel off: none of it.
	GameContent.catalog().pacing().feel = FeelDefinition.new()
	_show.begin(_view)
	_show.settle(BOTH)
	_show.spare(ME, YOU)
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK).with_special_blow())
	check(_show._solos.is_empty() and _show._takes.is_empty(), "the feel off: nobody does anything")
	_show.end()


# --- fixtures -------------------------------------------------------------------------------


func _take(me: Node3D, you: Node3D, tag: StringName, outcome: int, manner: StringName) -> BattleDuelTake:
	var there: Vector3 = you.get_parent_node_3d().position
	return BattleDuelTake.of(me, you, Vector3.ZERO, Vector3.ZERO, Vector3(0, 0, 0.3) if manner != BattleDuelTake.FINISH else Vector3.ZERO, Vector3(0, 0, 1), there.z, tag, "", outcome, false, 1.0, 0.0, false, manner)


func _blow(outcome: int, tag: StringName) -> BattleNarrationLine:
	return BattleNarrationLine.new("x").with_blow(ME, YOU, "试招", outcome, 2 if outcome == Outcome.HIT else -1).with_ring(tag, 0).with_arms(&"sword", "刺伤")


func _on_guard(id: StringName, weapon: String) -> Person:
	var person: Person = _model(id)
	person.position = Vector3.ZERO
	person.aim = Vector3.INF
	person.poised = false
	person.take_guard(weapon)
	person.seize_pose(person.guard_pose())
	person.show_pose()
	return person


## Someone in ME's place who fights with what their look carries.
func _carries(prop: String) -> Person:
	var actor := Node3D.new()
	_root.add_child(actor)
	var person := Person.new()
	person.configure({"coat": "397c87", "prop": prop})
	actor.add_child(person)
	person.take_guard("")
	person.seize_pose(person.guard_pose())
	person.show_pose()
	check(person.fights_with() != "hand", "%s: it fights with it (%s)" % [prop, person.fights_with()])
	return person


static func _name(weapon: String) -> String:
	return "bare hands" if weapon.is_empty() else weapon


func _until(tree: SceneTree, done: Callable) -> void:
	for frame: int in 600:
		if done.call():
			return
		await tree.process_frame
	check(false, "waited too long")


func _setup(tree: SceneTree) -> void:
	_root = Node3D.new()
	_root.name = "BattleDuelEndingsTest"
	tree.root.add_child(_root)
	_view = WorldVoxelView.new()
	for one: Array in [[ME, Vector3.ZERO, 0.0, "397c87"], [YOU, Vector3(0, 0, 2.6), PI, "5c3a2e"]]:
		var actor := Node3D.new()
		actor.name = String(one[0])
		actor.position = one[1]
		_root.add_child(actor)
		_view.actors[one[0]] = actor
		_view.place_actor(one[0], one[1], one[2])
		var person := Person.new()
		person.name = "Model"
		person.configure({"coat": one[3]})
		person.rotation.y = one[2]
		actor.add_child(person)
	_show = BattleSceneShow.new()
	_root.add_child(_show)


func _model(id: StringName) -> Person:
	return _view.actors[id].get_child(0) as Person


func check(condition: bool, message: String) -> bool:
	assertions += 1
	if not condition:
		failures.append(message)
	return condition
