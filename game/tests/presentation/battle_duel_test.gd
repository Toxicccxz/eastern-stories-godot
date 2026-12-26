extends RefCounted

## 打斗动作 (DECISIONS「打斗动作」): the data every cut is made of; the joints (straight, a figure is
## what it was; the older motions as poses); one exchange of two on one clock, for each weapon, move
## and outcome — the blades meet, nobody jumps, both come back; and when a fight is told this way.
const Outcome := CombatAttackResult.Outcome
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const ME: StringName = &"me"
const YOU: StringName = &"you"
const THIRD: StringName = &"third"
const TAGS: Array[StringName] = [&"quick", &"heavy", &"feint", &"guard", &"plain"]
const STEP: float = 1.0/60.0

var assertions: int = 0
var failures: Array[String] = []
var _root: Node3D
var _view: WorldVoxelView
var _show: BattleSceneShow


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_data()
	_setup(tree)
	await tree.process_frame
	_joints()
	_exchanges()
	_between_blows()
	await _when(tree)
	await _landing(tree)
	_teardown()
	TestFeel.restore()
	return {"assertions": assertions, "failures": failures}


## Every weapon of the guards has a cut for each kind of move, every cut its poses, every kind its
## times; no pose is misspelt (a name nothing has would show the guard).
func _data() -> void:
	var data: Dictionary = VoxelFightPose.data()
	var poses: Dictionary = data.get("poses", {})
	check(poses.size() >= 30 and poses.has("rest") and poses.has("guard"), "the poses are read (%d)" % poses.size())
	var used: Dictionary = {}
	for name: String in ["rest", "press", "parry_sunk", "struck", "thrown_open", "stagger", "recoil", "open", "throw_off", "after_parry"]:
		used[name] = true
	for weapon: String in data["guards"]:
		if weapon.begins_with("_"):
			continue
		check(Person.ARMS.has(weapon) and BattleDuelTake.knows(weapon), "%s: a weapon a hand can hold, with its cuts" % weapon)
		used[String(data["guards"][weapon])] = true
		for tag: StringName in TAGS:
			check(data["cuts"].has(data["moves"][weapon].get(String(tag), "")), "%s, %s: a cut" % [weapon, tag])
	for cut: String in data["cuts"]:
		if cut.begins_with("_"):
			continue
		for key: String in ["wind", "meet", "met", "through", "parry", "dodge"]:
			used[String(data["cuts"][cut].get(key, "?"))] = true
		for key: String in ["reach", "parried"]:
			var at: float = data["cuts"][cut].get(key, -1.0)
			check(at > 0.0 and at <= 1.0, "%s: %s on the blade (%.2f)" % [cut, key, at])
	for name: String in used:
		check(poses.has(name), "the pose %s is there" % name)
	for name: String in poses:
		check(name.begins_with("_") or used.has(name), "the pose %s is used" % name)
	for tag: StringName in TAGS:
		var tempo: Dictionary = data["tempo"][String(tag)]
		for key: String in ["draw", "strike", "stop_hit", "stop_parry", "after_hit", "after_parry", "after_miss", "back"]:
			check(float(tempo.get(key, 0.0)) > 0.0, "%s: %s takes a while" % [tag, key])
	check(not BattleDuelTake.knows("") and not BattleDuelTake.knows("whip"), "bare hands and a whip: not yet")


## At ease every joint is straight: what hangs on it is where one limb had it. An older motion as a
## pose brings the hands and the feet where its angles do.
func _joints() -> void:
	var me: Person = _model(ME)
	for part: Node3D in me.elbows + me.knees + me.ankles:
		check(part.transform.is_equal_approx(Transform3D.IDENTITY), "at ease: %s straight" % part.name)
	var tried: Dictionary = {"guard": Person.GUARD, "limp": Person.LIMP}
	for motion: String in Person.STRIKES:
		tried[motion + " wound"] = Person.STRIKES[motion][0]
		tried[motion] = Person.STRIKES[motion][1]
	me.take_guard("sword")
	var before: Array[Array] = []
	for name: String in tried:
		var p: Array = tried[name]
		# The older way: a limb turned by its angles, the body about the hips' feet.
		me.arms[0].rotation = Vector3(p[0], 0.0, -float(p[1]))
		me.arms[1].rotation = Vector3(p[2], 0.0, p[3])
		me.torso.transform = Transform3D(Basis.from_euler(Vector3(p[4], -float(p[5]), 0.0)), Vector3(0, me.torso.position.y, 0))
		before.append([name, me.torso.basis*(me.arms[0].basis*Vector3.DOWN), me.torso.basis*(me.arms[1].basis*Vector3.DOWN)])
	for old: Array in before:
		me.seize_pose(Person.angled(tried[old[0]]))
		me.show_pose()
		var frame: Basis = me.frame.global_basis.inverse()
		var arm: Vector3 = frame*(me.hand(0) - me.arms[0].global_position)
		var off: Vector3 = frame*(me.hand(1) - me.arms[1].global_position)
		check(arm.normalized().dot(old[1]) > 0.97 and off.normalized().dot(old[2]) > 0.97, "%s as a pose: both hands where its angles put them (%.3f, %.3f)" % [old[0], arm.normalized().dot(old[1]), off.normalized().dot(old[2])])
	me.leave_pose(0.0)
	check(me.fight_pose == null, "left at once: no pose held")
	me.stand_down()
	me._process(0.0)
	for part: Node3D in me.elbows + me.knees + me.ankles:
		check(part.transform.is_equal_approx(Transform3D.IDENTITY), "out of it again: %s straight" % part.name)


## Every weapon against every weapon, each kind of move, each outcome.
func _exchanges() -> void:
	for mine: String in ["sword", "blade"]:
		for theirs: String in ["sword", "blade"]:
			for tag: StringName in TAGS:
				for outcome: int in [Outcome.HIT, Outcome.PARRY, Outcome.DODGE]:
					_exchange(mine, theirs, tag, outcome)


func _exchange(mine: String, theirs: String, tag: StringName, outcome: int) -> void:
	var me: Person = _model(ME)
	var you: Person = _model(YOU)
	_stand(me, mine)
	_stand(you, theirs)
	var what: String = "%s against %s, %s, %s" % [mine, theirs, tag, ["dodged", "parried", "landed"][outcome]]
	var direction := Vector3(0, 0, 1)
	var thrown: Vector3 = direction*0.3
	var take: BattleDuelTake = BattleDuelTake.of(me, you, Vector3.ZERO, Vector3.ZERO, thrown, direction, 2.6, tag, outcome, false, 1.0, 0.0)
	take.me.id = ME
	take.you.id = YOU
	check(take.sets_off > 0.0 and take.meets > take.sets_off and take.parts_at >= take.meets + take.freeze and take.free_at > take.parts_at, "%s: drawn back, met, apart, free, in that order" % what)
	check(take.free_at < 1.15, "%s: the next may be told within about a second (%.2f)" % [what, take.free_at])
	var heard: Array[float] = []
	take.events.append([take.meets, func() -> void: heard.append(take.me.at)])
	var gap: float = INF
	var nearest: float = INF
	var jump: float = 0.0
	var before: Vector3 = me.global_position
	for frame: int in 240:
		take.advance(STEP)
		nearest = minf(nearest, me.global_position.distance_to(you.global_position))
		if take.me.at < take.sets_off or take.me.at > take.meets + STEP:
			jump = maxf(jump, me.global_position.distance_to(before))
		before = me.global_position
		if gap == INF and not heard.is_empty():
			gap = _to_blade(me, take.meeting)
			if outcome == Outcome.PARRY:
				gap = maxf(gap, _to_blade(you, take.meeting))
			elif outcome == Outcome.DODGE:
				check(take.meeting.distance_to(you.breast(Vector3(0.0, 1.0, 0.17))) > 0.12, "%s: its breast is no longer where the blow goes" % what)
		if take.over():
			break
	check(heard.size() == 1 and heard[0] - take.meets < STEP + 0.0001, "%s: what the blow does is done the moment it lands" % what)
	if outcome != Outcome.DODGE:
		check(gap < 0.02, "%s: the blade is where they meet (%.3f off)" % [what, gap])
	check(nearest > 0.8, "%s: never into each other (%.2f apart)" % [what, nearest])
	check(jump < 0.25, "%s: outside the blow itself nobody jumps (%.2f in a frame)" % [what, jump])
	check(take.over() and me.position.length() < 0.001 and you.position.distance_to(thrown if outcome == Outcome.HIT else Vector3.ZERO) < 0.001, "%s: both back where they stand" % what)
	check(me.fight_pose == BattleDuelTake.guard_of(me) and you.fight_pose == BattleDuelTake.guard_of(you), "%s: both on guard again" % what)


## A blow told while both are still on their way back is struck, and met, from where they are.
func _between_blows() -> void:
	var me: Person = _model(ME)
	var you: Person = _model(YOU)
	_stand(me, "sword")
	_stand(you, "blade")
	var direction := Vector3(0, 0, 1)
	var first: BattleDuelTake = BattleDuelTake.of(me, you, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, direction, 2.6, &"quick", Outcome.HIT, false, 1.0, 0.0)
	while first.me.at < first.free_at:
		first.advance(STEP)
	check(me.position.z > 0.5, "one that has struck is still over there (%.2f)" % me.position.z)
	var was: Vector3 = me.global_position
	var next: BattleDuelTake = BattleDuelTake.of(you, me, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, -direction, 2.6, &"quick", Outcome.PARRY, false, 1.0, 0.0)
	var jump: float = 0.0
	var gap: float = INF
	while not next.over():
		next.advance(STEP)
		jump = maxf(jump, me.global_position.distance_to(was))
		was = me.global_position
		if gap == INF and next.me.at >= next.meets:
			gap = maxf(_to_blade(me, next.meeting), _to_blade(you, next.meeting))
	check(gap < 0.02 and jump < 0.3, "struck at on its way back: the blades meet (%.3f), it is not fetched home in a frame (%.2f)" % [gap, jump])


## A fight is told this way while two are left, both people with a weapon the motions know; then an
## ordinary blow is an exchange, a special's is not, and nothing of it is left when it is over.
func _when(tree: SceneTree) -> void:
	TestFeel.use()
	_show.begin(_view)
	var me: Person = _model(ME)
	var you: Person = _model(YOU)
	me.leave_pose(0.0)
	you.leave_pose(0.0)
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, ""]])
	check(not _show.dueling() and me.fight_pose == null, "against bare hands: the older motions")
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, "blade"]])
	check(_show.dueling() and me.fight_pose == VoxelFightPose.named(&"guard") and you.fight_pose == VoxelFightPose.named(&"guard_blade"), "sword against sabre: each on its weapon's guard")
	_show.play_line(_blow(Outcome.PARRY, CombatMoveTags.QUICK))
	var next: BattleNarrationLine = _blow(Outcome.HIT, CombatMoveTags.QUICK)
	check(_show._take != null and _show.holding_lines(next) and _show.blows_playing(), "a blow: an exchange, and the next one waits for it")
	var held: int = 0
	while _show.holding_lines(next) and held < 120:
		held += 1
		await tree.process_frame
	check(held > 10 and held < 60, "until what came of it has been seen (%d frames)" % held)
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK).with_special_blow())
	check(not _show._in_take(ME) and not _show._in_take(YOU) and _show.limbs_running(ME), "a special's blow: the older motion, over the guard")
	await tree.create_timer(1.0).timeout
	# 失衡 shows as the two come apart, not before.
	var reels: BattleNarrationLine = BattleNarrationLine.new("x").with_cue(BattleNarrationLine.CUE_STAGGER).with_beat(1, YOU)
	_show.play_line(_blow(Outcome.PARRY, CombatMoveTags.HEAVY))
	check(not _show.aftermath_due(reels) and _show.holding_lines(reels), "a 重 parried: 失衡 waits while the two lean on it")
	await tree.create_timer(_show._take.parts_at + 0.05).timeout
	check(_show.aftermath_due(reels), "and is told as they come apart")
	# A third comes in, and goes again.
	await tree.create_timer(0.8).timeout
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, "blade"], [THIRD, ME, false, "sword"]])
	check(not _show.dueling() and _model(THIRD).fight_pose == null, "a third in it: the older motions")
	await tree.create_timer(0.7).timeout
	check(me.fight_pose == null and you.fight_pose == null and me.fighting, "both back on the older guard")
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, "blade"]])
	check(_show.dueling() and me.fight_pose != null, "gone again: two alone")
	# A felling blow, and the end of the fight in the middle of an exchange.
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.HEAVY), true)
	check(_show._take != null and _show._falling.has(YOU), "a felling blow is an exchange too")
	_show.end()
	await tree.process_frame
	await tree.process_frame
	check(_show._take == null and not _show.dueling() and me.position.is_zero_approx() and you.position.is_zero_approx() and not me.poised, "the fight's end lets both go where they are")
	await tree.create_timer(0.5).timeout
	check(me.fight_pose == null and me.elbows[0].transform.is_equal_approx(Transform3D.IDENTITY) and me.knees[0].transform.is_equal_approx(Transform3D.IDENTITY), "and at ease, every joint straight")
	# The feel off: no exchange, nobody moves.
	GameContent.catalog().pacing().feel = FeelDefinition.new()
	_show.begin(_view)
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, "blade"]])
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK))
	check(not _show.dueling() and _show._take == null and me.position.is_zero_approx(), "the feel off: nothing moves")
	_show.end()


## What a blow is heard by comes as it lands: in an exchange, in an older motion, and at once when
## nothing moves; the end of the fight drops what still waits.
func _landing(tree: SceneTree) -> void:
	TestFeel.use()
	var heard: Array[String] = []
	_show.begin(_view)
	for weapons: Array in [["sword", "blade"], ["sword", ""]]:
		_show.settle([[ME, YOU, false, weapons[0]], [YOU, ME, false, weapons[1]]])
		await tree.create_timer(0.5).timeout
		for tag: StringName in [CombatMoveTags.QUICK, CombatMoveTags.HEAVY]:
			var landed: Array[bool] = [false]
			var when: Callable = func(_line: BattleNarrationLine, _a: Variant = null, _b: Variant = null, _c: Variant = null) -> void: landed[0] = true
			_show.contact.connect(when)
			_show.impact.connect(when)
			heard.clear()
			_show.play_line(_blow(Outcome.HIT, tag))
			_show.at_landing(func() -> void: heard.append("%s" % landed[0]))
			check(heard.is_empty(), "%s against %s, %s: not heard as it sets off" % [weapons[0], weapons[1], tag])
			var waited: float = 0.0
			while heard.is_empty() and waited < 2.0:
				await tree.process_frame
				waited += maxf(tree.root.get_process_delta_time(), 0.001)
			check(heard.size() == 1 and waited > 0.03 and waited < 0.9, "%s against %s, %s: heard after %.2f s, as it lands" % [weapons[0], weapons[1], tag, waited])
			_show.contact.disconnect(when)
			_show.impact.disconnect(when)
			await tree.create_timer(1.3).timeout
	heard.clear()
	_show.at_landing(func() -> void: heard.append("now"))
	check(heard == ["now"], "nothing on its way: at once")
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK))
	_show.at_landing(func() -> void: heard.append("late"))
	_show.end()
	await tree.create_timer(0.5).timeout
	check(heard == ["now"], "the fight over before it landed: not heard")


func _blow(outcome: int, tag: StringName) -> BattleNarrationLine:
	return BattleNarrationLine.new("x").with_blow(ME, YOU, "试招", outcome, 2 if outcome == Outcome.HIT else -1).with_ring(tag, 0).with_arms(&"sword", "刺伤")


## How far `at` is from the edge of `person`'s blade.
func _to_blade(person: Person, at: Vector3) -> float:
	var edge: Array = person.strike_edge()
	var held: Transform3D = (edge[0] as Node3D).global_transform
	return Geometry3D.get_closest_point_to_segment(at, held*(edge[1] as Vector3), held*(edge[2] as Vector3)).distance_to(at)


## On guard with `weapon`, at its place.
func _stand(person: Person, weapon: String) -> void:
	person.position = Vector3.ZERO
	person.aim = Vector3.INF
	person.poised = false
	person.take_guard(weapon)
	person.seize_pose(BattleDuelTake.guard_of(person))
	person.show_pose()


func _setup(tree: SceneTree) -> void:
	_root = Node3D.new()
	_root.name = "BattleDuelTest"
	tree.root.add_child(_root)
	_view = WorldVoxelView.new()
	for pair: Array in [[ME, Vector3.ZERO, 0.0, {"coat": "397c87", "prop": "sword_waist"}], [YOU, Vector3(0, 0, 2.6), PI, {"coat": "5c3a2e", "build": "stout"}], [THIRD, Vector3(2.0, 0, 1.3), -PI*0.5, {"coat": "4a4a50"}]]:
		var actor := Node3D.new()
		actor.name = String(pair[0])
		actor.position = pair[1]
		_root.add_child(actor)
		_view.actors[pair[0]] = actor
		var person := Person.new()
		person.name = "Model"
		person.configure(pair[3])
		person.rotation.y = pair[2]
		actor.add_child(person)
	_show = BattleSceneShow.new()
	_root.add_child(_show)


func _teardown() -> void:
	_root.queue_free()
	_view.free()


func _model(id: StringName) -> Person:
	return _view.actors[id].get_child(0) as Person


func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)
