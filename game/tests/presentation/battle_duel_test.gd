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
## Everything a figure fights with (VoxelPerson.fights_with()); those its look carries, by the look's prop.
const KINDS: Array[String] = ["sword", "blade", "dagger", "axe", "hammer", "staff", "fork", "whip", "throwing", "hand", "own staff", "spear", "glaive", "own hammer", "own axe", "cleaver", "whisk", "fan", "sledge"]
const OWN: Dictionary[String, String] = {"own staff": "staff", "spear": "spear", "glaive": "glaive", "own hammer": "hammer", "own axe": "axe", "cleaver": "cleaver", "whisk": "whisk", "fan": "fan", "sledge": "hammer"}

var assertions: int = 0
var failures: Array[String] = []
var _root: Node3D
var _view: WorldVoxelView
var _show: BattleSceneShow
var _made: Dictionary[String, Person] = {}


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_data()
	_setup(tree)
	await tree.process_frame
	_joints()
	_exchanges()
	_everything()
	_bare_hands()
	_between_blows()
	_builds()
	_put_down()
	_bent()
	await _when(tree)
	await _wound(tree)
	await _broken_off(tree)
	await _landing(tree)
	_teardown()
	TestFeel.restore()
	return {"assertions": assertions, "failures": failures}


## Everything one fights with has a guard, a cut for each kind of move and a way to stop every kind of
## blow; every cut and parry its poses, every kind of move its times; no name is misspelt (one nothing has
## would show the guard), and none is left over.
func _data() -> void:
	var data: Dictionary = VoxelFightPose.data()
	var poses: Dictionary = data.get("poses", {})
	check(poses.size() >= 150 and poses.has("rest") and poses.has("guard"), "the poses are read (%d)" % poses.size())
	var used: Dictionary = {}
	var cuts: Dictionary = {}
	var parries: Dictionary = {}
	for name: String in ["rest", "parry_sunk", "struck", "thrown_open", "stagger", "recoil", "open", "throw_off", "after_parry"]:
		used[name] = true
	for kind: String in KINDS:
		check(BattleDuelTake.knows("staff" if kind == "own staff" else kind), "%s: known" % kind)
	for kind: String in data["arms"]:
		if kind.begins_with("_"):
			continue
		check(KINDS.has(kind), "%s: something a figure can fight with" % kind)
		var own: Dictionary = BattleDuelTake.arms(kind)
		used[String(own.get("guard", "?"))] = true
		for key: String in ["recoil", "open", "passed", "passed_close"]:
			if own.has(key):
				used[String(own[key])] = true
		for tag: StringName in TAGS:
			cuts[String(own["moves"].get(String(tag), "?"))] = true
		for word: Array in own.get("contains", []):
			cuts[String(word[1])] = true
		for way: String in ["high", "mid"]:
			check(own["parries"].has(way), "%s: parries a %s one" % [kind, way])
		for way: String in own["parries"]:
			parries[String(own["parries"][way])] = true
	for cut: String in cuts:
		check(data["cuts"].has(cut), "the cut %s is there" % cut)
	for cut: String in data["cuts"]:
		if cut.begins_with("_"):
			continue
		check(cuts.has(cut), "the cut %s is used" % cut)
		for key: String in ["wind", "meet", "through", "dodge"]:
			used[String(data["cuts"][cut].get(key, "?"))] = true
		for key: String in ["met", "caught", "press", "press_caught"]:
			if data["cuts"][cut].has(key):
				used[String(data["cuts"][cut][key])] = true
		if String(data["cuts"][cut].get("with", "blade")) == "blade":
			check(data["cuts"][cut].has("caught"), "%s: how it looks held by the wrist" % cut)
			for key: String in ["reach", "parried"]:
				var at: float = data["cuts"][cut].get(key, -1.0)
				check(at > 0.0 and at <= 1.0, "%s: %s on the blade (%.2f)" % [cut, key, at])
	for parry: String in parries:
		check(data["parries"].has(parry), "the parry %s is there" % parry)
	for parry: String in data["parries"]:
		if parry.begins_with("_"):
			continue
		check(parries.has(parry), "the parry %s is used" % parry)
		for key: String in ["pose", "sunk", "throw", "after"]:
			used[String(data["parries"][parry].get(key, "?"))] = true
	for name: String in used:
		check(poses.has(name), "the pose %s is there" % name)
	for name: String in poses:
		check(name.begins_with("_") or used.has(name), "the pose %s is used" % name)
	for tag: StringName in TAGS:
		var tempo: Dictionary = data["tempo"][String(tag)]
		for key: String in ["draw", "strike", "stop_hit", "stop_parry", "after_hit", "after_parry", "after_miss", "back"]:
			check(float(tempo.get(key, 0.0)) > 0.0, "%s: %s takes a while" % [tag, key])
	check(not BattleDuelTake.knows("") and not BattleDuelTake.knows("lute"), "nothing else is known")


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
	var take: BattleDuelTake = BattleDuelTake.of(me, you, Vector3.ZERO, Vector3.ZERO, thrown, direction, 2.6, tag, "", outcome, false, 1.0, 0.0)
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


## Whatever one fights with against a sabre and against bare hands, and struck at by a sword, a fist, a
## staff and a whip: what strikes and what parries are both where they meet, nothing goes into the ground, and
## both come back.
func _everything() -> void:
	for kind: String in KINDS:
		for foe: String in ["blade", "hand"]:
			for tag: StringName in TAGS:
				_meets(kind, foe, tag, "", Outcome.HIT)
				_meets(kind, foe, tag, "", Outcome.PARRY)
			_meets(kind, foe, &"quick", "", Outcome.DODGE)
		for striker: String in ["sword", "hand", "staff", "whip"]:
			for tag: StringName in [&"quick", &"heavy"]:
				_meets(striker, kind, tag, "", Outcome.PARRY)


## A bare-handed blow goes by what its text says; a hand that stops a weapon takes it by the wrist or the
## haft, never on the edge.
func _bare_hands() -> void:
	var said: Dictionary[String, StringName] = {
		"$N挥拳攻击$n的$l": &"off", "$N提起拳头往$n的$l捶去": &"hand", "$N往$n的$l一抓": &"hand", "$N双掌平推": &"both", "$N一掌拍向$n": &"hand", "$N往$n的$l狠狠地踢了一脚": &"foot",
	}
	var ways: Dictionary = {}
	for words: String in said:
		var tag: StringName = &"quick" if words.contains("挥拳") else &"heavy"
		var take: BattleDuelTake = _meets("hand", "hand", tag, words, Outcome.PARRY)
		check(take.with == said[words] and not take.rings, "%s: struck with the %s, and no steel rings" % [words, said[words]])
		_meets("hand", "sword", tag, words, Outcome.HIT)
		ways[take.cut["wind"]] = true
	check(ways.size() == 6, "six ways of striking (%d)" % ways.size())
	for kind: String in KINDS:
		for tag: StringName in [&"quick", &"heavy"]:
			var take: BattleDuelTake = _meets(kind, "hand", tag, "", Outcome.PARRY)
			if StringName(String(take.cut.get("with", "blade"))) != &"blade":
				continue
			check(take.caught and take.parried_with != &"blade" and not take.rings, "%s, %s: a bare hand takes it by the wrist or the haft" % [kind, tag])
			if take.in_units and take.share_on > 0.0:
				var edge: Array = take.me.person.strike_edge()
				var near: float = take.me.person.lead_hand().distance_to((edge[0] as Node3D).global_transform*(edge[1] as Vector3))
				check(take.share_on <= near + 0.3, "%s: on the haft (%.2f from the hand)" % [kind, take.share_on])


## One exchange of a figure with `mine` and one with `theirs`, to the end.
func _meets(mine: String, theirs: String, tag: StringName, words: String, outcome: int) -> BattleDuelTake:
	var me: Person = _armed(mine, ME)
	var you: Person = _armed(theirs, YOU)
	var what: String = "%s against %s, %s%s, %s" % [mine, theirs, tag, words, ["dodged", "parried", "landed"][outcome]]
	# (Each as much nearer as the show has them stand.)
	var nearer := Vector3(0, 0, (2.6 - BattleDuelTake.stand_off(me, you, 2.6))*0.5)
	me.position = nearer
	you.position = -nearer
	var take: BattleDuelTake = BattleDuelTake.of(me, you, nearer, -nearer, -nearer, Vector3(0, 0, 1), 2.6 - nearer.z*2.0, tag, words, outcome, false, 1.0, 0.0)
	check(take.free_at < 1.3, "%s: the next may be told within about a second (%.2f)" % [what, take.free_at])
	var gap: float = -1.0
	var low: float = 1.0
	# (Something thrown is sent there as it leaves the hand.)
	var sent: Vector3 = take.meeting
	for frame: int in 240:
		take.advance(STEP)
		if gap < 0.0 and take.me.at >= take.meets:
			gap = maxf(_off(take), sent.distance_to(take.meeting) if take.with == &"thrown" and outcome == Outcome.PARRY else 0.0)
		for person: Person in [me, you]:
			var edge: Array = person.strike_edge()
			if not edge.is_empty():
				low = minf(low, ((edge[0] as Node3D).global_transform*(edge[2] as Vector3)).y)
		if take.over():
			break
	if outcome != Outcome.DODGE:
		check(gap < 0.08, "%s: they meet (%.3f off)" % [what, gap])
	check(low > -0.09, "%s: nothing in the ground (%.2f)" % [what, low])
	check(take.over() and me.position.distance_to(nearer) < 0.001 and you.position.distance_to(-nearer) < 0.001 and me.fight_pose == BattleDuelTake.guard_of(me), "%s: both back where they stand, on guard" % what)
	return take


## How far what strikes and what parries in `take` are from where they meet (a lash winds round the point).
func _off(take: BattleDuelTake) -> float:
	var off: float = 0.0
	if take.with == &"lash":
		off = INF
		for link: Node3D in take.me.person._lash._links:
			off = minf(off, maxf(0.0, link.global_position.distance_to(take.meeting) - 0.08))
	elif take.with != &"thrown":
		off = take.me.person.limb(take.with, take.share_on, take.in_units)[1].distance_to(take.meeting)
	if take.outcome == Outcome.PARRY:
		off = maxf(off, take._parried_at().distance_to(take.meeting))
	return off


## A figure that fights with `kind`, on guard, in `id`'s place (made once).
func _armed(kind: String, id: StringName) -> Person:
	var key: String = "%s %s" % [id, kind]
	if not _made.has(key):
		var look: Dictionary = {"coat": "5c3a2e"}
		if OWN.has(kind):
			look["prop"] = OWN[kind]
		var actor := Node3D.new()
		actor.position = Vector3(0, 0, 2.6 if id == YOU else 0.0)
		_root.add_child(actor)
		var person := Person.new()
		person.configure(look)
		if kind == "sledge":
			# (The smith at the forge: his hammer is the long one.)
			var iron := Person.HotIron.new()
			actor.add_child(iron)
			iron.add_child(iron._light)
			person.irons = [iron]
		person.rotation.y = PI if id == YOU else 0.0
		actor.add_child(person)
		_made[key] = person
	var person: Person = _made[key]
	_stand(person, "" if OWN.has(kind) or kind == "hand" else kind)
	person._drawn_out = 1.0
	check(person.fights_with() == ("staff" if kind == "own staff" else kind), "%s: that is what it fights with (%s)" % [kind, person.fights_with()])
	return person


## A blow told while both are still on their way back is struck, and met, from where they are.
func _between_blows() -> void:
	var me: Person = _model(ME)
	var you: Person = _model(YOU)
	_stand(me, "sword")
	_stand(you, "blade")
	var direction := Vector3(0, 0, 1)
	var first: BattleDuelTake = BattleDuelTake.of(me, you, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, direction, 2.6, &"quick", "", Outcome.HIT, false, 1.0, 0.0)
	while first.me.at < first.free_at:
		first.advance(STEP)
	check(me.position.z > 0.5, "one that has struck is still over there (%.2f)" % me.position.z)
	var was: Vector3 = me.global_position
	var next: BattleDuelTake = BattleDuelTake.of(you, me, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, -direction, 2.6, &"quick", "", Outcome.PARRY, false, 1.0, 0.0)
	var jump: float = 0.0
	var gap: float = INF
	while not next.over():
		next.advance(STEP)
		jump = maxf(jump, me.global_position.distance_to(was))
		was = me.global_position
		if gap == INF and next.me.at >= next.meets:
			gap = maxf(_to_blade(me, next.meeting), _to_blade(you, next.meeting))
	check(gap < 0.02 and jump < 0.3, "struck at on its way back: the blades meet (%.3f), it is not fetched home in a frame (%.2f)" % [gap, jump])


## The blade is where they meet for one who holds it in the left hand (the right is full), for a child
## and for a tall one, striking and struck at.
func _builds() -> void:
	for look: Dictionary in [{"coat": "4a4a50", "prop": "book"}, {"coat": "4a4a50", "height": "child", "build": "slim"}, {"coat": "4a4a50", "height": "tall", "build": "heavy"}]:
		var actor := Node3D.new()
		_root.add_child(actor)
		var other := Person.new()
		other.configure(look)
		other.rotation.y = PI
		actor.position = Vector3(0, 0, 2.6)
		actor.add_child(other)
		_stand(other, "sword")
		var me: Person = _model(ME)
		if look.has("prop"):
			check(other._lead == 1, "a book in the right hand: the sword in the left")
		for striking: bool in [true, false]:
			for outcome: int in [Outcome.HIT, Outcome.PARRY]:
				_stand(me, "blade")
				_stand(other, "sword")
				var first: Person = other if striking else me
				var second: Person = me if striking else other
				var direction := Vector3(0, 0, -1) if striking else Vector3(0, 0, 1)
				var take: BattleDuelTake = BattleDuelTake.of(first, second, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, direction, 2.6, &"heavy", "", outcome, false, 1.0, 0.0)
				while take.me.at < take.meets:
					take.advance(STEP)
				var gap: float = _to_blade(first, take.meeting)
				if outcome == Outcome.PARRY:
					gap = maxf(gap, _to_blade(second, take.meeting))
				check(gap < 0.02, "%s, %s, %s: the blade is where they meet (%.3f off)" % [look, "striking" if striking else "struck at", "parried" if outcome == Outcome.PARRY else "landed", gap])
		actor.free()


## A barrow, a broom, a rod are put down for a fight, both hands free for it, and taken up again after;
## a book stays in the hand.
func _put_down() -> void:
	for prop: String in ["barrow", "broom", "rod", "haw_pole", "book"]:
		var other := Person.new()
		other.configure({"coat": "4a4a50", "prop": prop})
		_root.add_child(other)
		var stays: bool = prop == "book"
		var laid: Node3D = other._laid
		check(stays == (laid == null) and (stays or laid.visible), "%s: carried at ease" % prop)
		_stand(other, "staff")
		check(other.leads() == (1 if stays else 0) and other.off_hand_free() != stays and (stays or not laid.visible), "%s: %s in a fight" % [prop, "kept" if stays else "put down"])
		other.stand_down()
		check(stays or laid.visible, "%s: taken up again" % prop)
		other.free()
	# One who chops wood puts the axe down too, and fights with bare hands.
	var worker := Person.new()
	worker.configure({"coat": "4a4a50"})
	worker.activity("chop", "stand")
	_root.add_child(worker)
	_stand(worker, "")
	check(worker.fights_with() == "hand" and worker.leads() == 0 and worker._carried == null and worker._laid != null and not worker._laid.visible, "a gesture's axe: put down")
	worker.free()
	# With something in the other hand it strikes, and turns a weapon aside, with the free one.
	for look: Dictionary in [{"coat": "4a4a50", "prop": "book"}, {"coat": "4a4a50", "extras": ["lantern"]}]:
		var full := Person.new()
		full.configure(look)
		full.rotation.y = PI
		var actor := Node3D.new()
		actor.position = Vector3(0, 0, 2.6)
		_root.add_child(actor)
		actor.add_child(full)
		_stand(full, "")
		check(not full.off_hand_free(), "%s: a full hand" % look)
		for words: String in ["", "$N双掌平推"]:
			check(StringName(String(BattleDuelTake.cut_of(full, &"quick", words)["with"])) == &"hand", "%s: strikes with the free hand (%s)" % [look, words])
		for foe: String in ["sword", "staff"]:
			var me: Person = _armed(foe, ME)
			for tag: StringName in [&"quick", &"heavy"]:
				var nearer := Vector3(0, 0, (2.6 - BattleDuelTake.stand_off(me, full, 2.6))*0.5)
				me.position = nearer
				full.position = -nearer
				var take: BattleDuelTake = BattleDuelTake.of(me, full, nearer, -nearer, -nearer, Vector3(0, 0, 1), 2.6 - nearer.z*2.0, tag, "", Outcome.PARRY, false, 1.0, 0.0)
				while take.me.at < take.meets:
					take.advance(STEP)
				check(take.parried_with in [&"hand", &"both"] and _off(take) < 0.08, "%s against %s, %s: stopped with the free hand (%s, %.3f off)" % [look, foe, tag, take.parried_with, _off(take)])
		actor.free()


## One a special or a reel left leaning stands straight again in the exchange, eased, and the blade
## still meets.
func _bent() -> void:
	var me: Person = _model(ME)
	var you: Person = _model(YOU)
	_stand(me, "sword")
	_stand(you, "blade")
	me.scale.y = 0.93
	me.rotation.x = 0.09
	you.rotation.x = -0.17
	you.rotation.z = 0.1
	var take: BattleDuelTake = BattleDuelTake.of(me, you, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0, 0, 1), 2.6, &"quick", "", Outcome.PARRY, false, 1.0, 0.0)
	check(is_equal_approx(me.scale.y, 0.93) and is_equal_approx(you.rotation.x, -0.17), "worked out ahead: they stand as they did")
	take.advance(STEP)
	check(you.rotation.x < -0.1 and me.scale.y < 0.96, "they right themselves, not in one frame")
	while take.me.at < take.meets:
		take.advance(STEP)
	check(is_zero_approx(you.rotation.x) and is_zero_approx(you.rotation.z) and is_zero_approx(me.rotation.x) and is_equal_approx(me.scale.y, 1.0), "upright before it lands")
	check(maxf(_to_blade(me, take.meeting), _to_blade(you, take.meeting)) < 0.02, "and the blades meet")
	while not take.over():
		take.advance(STEP)
	check(is_equal_approx(absf(you.rotation.y), PI), "facing where it faced")


## A fight is told this way by whoever these motions know (more than two, and beasts: battle_duel_crowd_test.gd):
## an ordinary blow is an exchange, a special's is not, and nothing of it is left when it is over.
func _when(tree: SceneTree) -> void:
	TestFeel.use()
	_show.begin(_view)
	var me: Person = _model(ME)
	var you: Person = _model(YOU)
	me.leave_pose(0.0)
	you.leave_pose(0.0)
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, ""]])
	check(_show.dueling() and you.fight_pose == VoxelFightPose.named(&"guard_hand"), "against bare hands: they have a guard too")
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, "blade"]])
	await tree.create_timer(0.4).timeout
	check(_show.dueling() and me.fight_pose == VoxelFightPose.named(&"guard") and you.fight_pose == VoxelFightPose.named(&"guard_blade"), "sword against sabre: each on its weapon's guard")
	_show.play_line(_blow(Outcome.PARRY, CombatMoveTags.QUICK))
	var next: BattleNarrationLine = _blow(Outcome.HIT, CombatMoveTags.QUICK)
	check(_take() != null and _show.holding_lines(next) and _show.blows_playing(), "a blow: an exchange, and the next one waits for it")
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
	await tree.create_timer(_take().parts_at + 0.05).timeout
	check(_show.aftermath_due(reels), "and is told as they come apart")
	# A third comes in, and goes again.
	await tree.create_timer(0.8).timeout
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, "blade"], [THIRD, ME, false, "sword"]])
	await tree.create_timer(0.7).timeout
	check(not _show.dueling() and [me, you, _model(THIRD)].all(func(person: Person) -> bool: return person.fight_pose == BattleDuelTake.guard_of(person)), "a third in it: no more two alone, each on its weapon's guard")
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, "blade"]])
	check(_show.dueling() and me.fight_pose != null, "gone again: two alone")
	# A felling blow, and the end of the fight in the middle of an exchange.
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.HEAVY), true)
	check(_take() != null and _show._falling.has(YOU), "a felling blow is an exchange too")
	_show.end()
	await tree.process_frame
	await tree.process_frame
	check(_take() == null and not _show.dueling() and me.position.is_zero_approx() and you.position.is_zero_approx() and not me.poised, "the fight's end lets both go where they are")
	await tree.create_timer(0.5).timeout
	check(me.fight_pose == null and me.elbows[0].transform.is_equal_approx(Transform3D.IDENTITY) and me.knees[0].transform.is_equal_approx(Transform3D.IDENTITY), "and at ease, every joint straight")
	# The feel off: no exchange, nobody moves.
	GameContent.catalog().pacing().feel = FeelDefinition.new()
	_show.begin(_view)
	_show.settle([[ME, YOU, false, "sword"], [YOU, ME, false, "blade"]])
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK))
	check(not _show.dueling() and _take() == null and me.position.is_zero_approx(), "the feel off: nothing moves")
	_show.end()


## A 重 wound up before it is told is held up until then, through the pause between beats, and struck
## from there.
func _wound(tree: SceneTree) -> void:
	TestFeel.use()
	_show.begin(_view)
	var both: Array = [[ME, YOU, false, "sword"], [YOU, ME, false, "blade"]]
	var me: Person = _model(ME)
	_show.settle(both)
	await tree.create_timer(0.4).timeout
	_show.windup(ME)
	check(_show._solos.has(ME), "wound up on its own")
	var waited: int = 0
	while _show._solos.has(ME) and waited < 120:
		waited += 1
		_show.settle(both)
		await tree.process_frame
	var up: VoxelFightPose = me.fight_pose
	for frame: int in 12:
		_show.settle(both)
		await tree.process_frame
	check(me.fight_pose == up and up != BattleDuelTake.guard_of(me), "held until its blow is told")
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.HEAVY))
	check(_take() != null and is_zero_approx(_take().sets_off), "told: it strikes at once, not drawn back again")
	var take: BattleDuelTake = _take()
	while take.me.at < take.meets and waited < 400:
		waited += 1
		await tree.process_frame
	check(_to_blade(me, take.meeting) < 0.05, "and lands (%.3f off)" % _to_blade(me, take.meeting))
	_show.end()


## Something in the middle of one: a third comes in, a weapon is lost, a figure is taken off the map. Nobody
## is left standing in it, and what waits for the blow still comes.
func _broken_off(tree: SceneTree) -> void:
	var both: Array = [[ME, YOU, false, "sword"], [YOU, ME, false, "blade"]]
	var me: Person = _model(ME)
	var you: Person = _model(YOU)
	for what: String in ["a third comes in", "another does"]:
		_show.begin(_view)
		_show.settle(both)
		await tree.create_timer(0.4).timeout
		var heard: Array[bool] = [false]
		_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK))
		_show.at_landing(func() -> void: heard[0] = true)
		await tree.process_frame
		var now: Array = both + [[THIRD, ME if what == "a third comes in" else YOU, false, "sword" if what == "a third comes in" else ""]]
		_show.settle(now)
		await tree.create_timer(1.6).timeout
		_show.settle(now)
		_show.round_over()
		await tree.create_timer(0.6).timeout
		check(heard[0] and _take() == null and me.fight_pose == BattleDuelTake.guard_of(me) and you.fight_pose == BattleDuelTake.guard_of(you), "%s: the blow is still heard, both on guard after it" % what)
		check(me.position.length() < 0.01 and you.position.length() < 0.01 and not me.poised and not you.poised, "%s: both where they stand" % what)
		_show.end()
		await tree.create_timer(0.4).timeout
	# A weapon is lost: the blow is seen out, and then that one stands on bare hands' guard.
	_show.begin(_view)
	_show.settle(both)
	await tree.create_timer(0.4).timeout
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK))
	await tree.process_frame
	var bare: Array = [both[0], [YOU, ME, false, ""]]
	_show.settle(bare)
	await tree.create_timer(1.6).timeout
	_show.settle(bare)
	_show.round_over()
	await tree.create_timer(0.6).timeout
	check(_show.dueling() and _take() == null and you.fight_pose == VoxelFightPose.named(&"guard_hand"), "a weapon is lost: on with bare hands")
	check(you.position.distance_to(_show._stand(YOU)) < 0.01 and you.position.z < -0.1 and me.position.z > 0.1, "and nearer to each other than the formation has them (%.2f, %.2f)" % [me.position.z, you.position.z])
	# One of them down: the one left stands where it stood, and so does the other as it falls.
	var stood: Array[Vector3] = [_show._stand(ME), _show._stand(YOU)]
	_show._felled[YOU] = true
	_show.settle(bare)
	check(_show._stand(ME) == stood[0] and _show._stand(YOU) == stood[1], "one down: neither slides back")
	_show.settle([[ME, &"", false, "sword"]])
	check(_show._stand(ME) == stood[0], "nor when it is gone from the fight")
	_show.end()
	await tree.create_timer(0.4).timeout
	# The fight begins as they walk to their places: how near they stand goes by the places, and there is
	# none before those are known.
	var other: Node3D = _view.actors[YOU]
	other.position = Vector3(5, 0, 0)
	_view.unplace(YOU)
	_show.begin(_view)
	_show.settle(bare)
	check(_show._rest[ME] == Vector3.ZERO and _show._rest[YOU] == Vector3.ZERO, "no place yet: where they are")
	_view.place_actor(YOU, Vector3(0, 0, 2.6), PI)
	_show.settle(bare)
	check(_show._rest[ME].is_equal_approx(stood[0]) and _show._rest[YOU].is_equal_approx(stood[1]), "on their way: nearer along the line of the places (%.2v, %.2v)" % [_show._rest[ME], _show._rest[YOU]])
	_show.end()
	other.position = Vector3(0, 0, 2.6)
	await tree.create_timer(0.4).timeout
	# Two alone again, nearer to each other: eased, not in one frame.
	_show.begin(_view)
	_show.settle(both + [[THIRD, ME, false, "sword"]])
	await tree.create_timer(0.6).timeout
	var hand: Vector3 = me.lead_hand()
	_show.settle(both)
	await tree.process_frame
	await tree.process_frame
	check(_show.dueling() and me.lead_hand().distance_to(hand) < 0.12, "two alone again: no jump (%.3f)" % me.lead_hand().distance_to(hand))
	await tree.create_timer(0.5).timeout
	check(me.fight_pose == BattleDuelTake.guard_of(me), "and on guard")
	# Taken off the map before it lands.
	var gone: Array[bool] = [false]
	_show.play_line(_blow(Outcome.PARRY, CombatMoveTags.HEAVY))
	_show.at_landing(func() -> void: gone[0] = true)
	var actor: Node3D = _view.actors[YOU]
	_view.actors.erase(YOU)
	actor.free()
	await tree.create_timer(2.0).timeout
	check(gone[0] and _take() == null and not me.poised, "the other one gone: heard all the same, and this one lets go")
	_show.end()
	_person(YOU, Vector3(0, 0, 2.6), PI, {"coat": "5c3a2e", "build": "heavy"})
	# The end skipped: what waited is heard now, once.
	_show.begin(_view)
	_show.settle(both)
	var count: Array[int] = [0]
	_show.play_line(_blow(Outcome.HIT, CombatMoveTags.QUICK))
	_show.at_landing(func() -> void: count[0] += 1)
	check(_show.on_its_way() and _show.landing_on() == [YOU] and count[0] == 0, "on its way to the other")
	_show.land_now()
	check(count[0] == 1 and not _show.on_its_way() and _show.landing_on().is_empty(), "the end skipped: heard at once")
	await tree.create_timer(0.6).timeout
	check(count[0] == 1, "and not again as it lands")
	_show.end()


## What a blow is heard by comes as it lands: two alone, with a third in it, and at once when
## nothing moves; the end of the fight drops what still waits.
func _landing(tree: SceneTree) -> void:
	TestFeel.use()
	var heard: Array[String] = []
	_show.begin(_view)
	for weapons: Array in [["sword", "blade"], ["sword", ""], ["throwing", "sword"], ["sword", "a third"]]:
		_show.settle([[ME, YOU, false, weapons[0]], [YOU, ME, false, "" if weapons[1] == "a third" else weapons[1]]] + ([[THIRD, ME, false, "sword"]] if weapons[1] == "a third" else []))
		await tree.create_timer(0.5).timeout
		for tag: StringName in [CombatMoveTags.QUICK, CombatMoveTags.HEAVY]:
			var landed: Array[bool] = [false]
			var when: Callable = func(_line: BattleNarrationLine, _a: Variant = null, _b: Variant = null, _c: Variant = null) -> void: landed[0] = true
			_show.contact.connect(when)
			_show.impact.connect(when)
			heard.clear()
			_show.play_line(_blow(Outcome.HIT, tag))
			_show.at_landing(func() -> void: heard.append("blow"))
			check(heard.is_empty(), "%s against %s, %s: not heard as it sets off" % [weapons[0], weapons[1], tag])
			var waited: float = 0.0
			while heard.is_empty() and waited < 2.0:
				await tree.process_frame
				waited += maxf(tree.root.get_process_delta_time(), 0.001)
			check(heard.size() == 1 and (landed[0] or await _soon(tree, landed)), "%s against %s, %s: with the blow's own effects" % [weapons[0], weapons[1], tag])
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


## Whether `flag` is set within this frame or the next (two tweens due at one moment).
func _soon(tree: SceneTree, flag: Array[bool]) -> bool:
	await tree.process_frame
	return flag[0]


## The exchange told last (null: none is on).
func _take() -> BattleDuelTake:
	return null if _show._takes.is_empty() else _show._takes.back()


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
	for pair: Array in [[ME, Vector3.ZERO, 0.0, {"coat": "397c87", "prop": "sword_waist"}], [YOU, Vector3(0, 0, 2.6), PI, {"coat": "5c3a2e", "build": "heavy"}], [THIRD, Vector3(2.0, 0, 1.3), -PI*0.5, {"coat": "4a4a50"}]]:
		_person(pair[0], pair[1], pair[2], pair[3])
	# (What a blow shows over the scene is placed through the camera.)
	var camera := Camera3D.new()
	camera.position = Vector3(6, 1, 1.3)
	camera.rotation.y = PI*0.5
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.0
	_root.add_child(camera)
	_view.camera = camera
	_show = BattleSceneShow.new()
	_root.add_child(_show)


func _person(id: StringName, at: Vector3, turned: float, look: Dictionary) -> void:
	var actor := Node3D.new()
	actor.name = String(id)
	actor.position = at
	_root.add_child(actor)
	_view.actors[id] = actor
	_view.place_actor(id, at, turned)
	var person := Person.new()
	person.name = "Model"
	person.configure(look)
	person.rotation.y = turned
	actor.add_child(person)


func _teardown() -> void:
	_root.queue_free()
	_view.free()


func _model(id: StringName) -> Person:
	return _view.actors[id].get_child(0) as Person


func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)
