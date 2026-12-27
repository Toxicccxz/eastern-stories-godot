class_name BattleDuelTake
extends RefCounted

## 打斗动作 (DECISIONS「打斗动作」): one exchange told on one clock — where both fighters are and how
## they stand at each moment of it, and what happens when (the blade's light, the meeting, the
## breaking apart). The two meet at one point in the world: a place on the blade a blow is parried
## with, or the breast it lands on; the striker steps in just as far as brings its own blade there.
## Which cut a blow is, the poses it goes through and how long each lasts are
## data/common/fight_poses.json's (moves, cuts, tempo). Presentation only: BattleSceneShow makes one
## per told blow and moves the figures by it.

const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Outcome := CombatAttackResult.Outcome
## The show's step (seconds) the tempo is written for: at another pace it follows.
const STEP_SECONDS: float = 0.12
## Drawn back this far before a blow (voxel units), a 重 farther; carried on past where it landed
## or missed.
const DRAWN: float = 0.06
const DRAWN_HEAVY: float = 0.12
const PAST_HIT: float = 0.12
const PAST_HIT_HEAVY: float = 0.18
const PAST_MISS: float = 0.16
## How fast one still away from where it stands goes back there (units a second) when the next blow
## finds it on its way: the blow is struck, or met, from where it has got to.
const RETURN_SPEED: float = 7.0
## One an older motion left leaning stands straight again within this (before any blow lands).
const STRAIGHTENED: float = 0.12
## A parried blow is sent back this far (clear of the blade that parried it); a 重, thrown off, more.
const TURNED_ASIDE: float = 0.32
const THROWN_OFF: float = 0.42
## How far along the parrying blade the other meets it; the two are never nearer than NEAREST, middle
## to middle.
const ON_BLADE: float = 0.55
const NEAREST: float = 0.95


## One fighter's part: its keys, each [when, the pose, where its model is, how it comes there (&"in",
## &"out", &"draw", &"io"), how surely its blade is on the meeting point].
class Part:
	var id: StringName
	var person: Person
	var keys: Array[Array] = []
	var at: float = 0.0
	## Something else has the figure now.
	var gone: bool = false
	## The stretch it trembles in (the blades locked).
	var tremble := Vector2.ZERO
	## How an older motion (a special's, a reel) left it: bent forward and sideways, and its height;
	## upright again by `upright`.
	var bent := Vector2.ZERO
	var tall: float = 1.0
	var upright: float = 0.0

	## `p_person` as it stands now, straight within `seconds`.
	func take_up(p_person: Person, seconds: float) -> void:
		person = p_person
		bent = Vector2(person.rotation.x, person.rotation.z)
		tall = person.scale.y
		upright = 0.0 if bent.is_zero_approx() and is_equal_approx(tall, 1.0) else maxf(seconds, 0.001)

	func add(when: float, pose: VoxelFightPose, where: Vector3, how: StringName = &"io", aim: float = 0.0) -> void:
		keys.append([when, pose, where, how, aim])

	## The same as the last key until `when`.
	func hold(when: float) -> void:
		var last: Array = keys.back()
		if when > float(last[0]):
			keys.append([when, last[1], last[2], &"io", last[4]])

	func length() -> float:
		return keys.back()[0]

	func over() -> bool:
		return gone or at >= length()

	## The figure as it is `when`.
	func show(when: float, meeting: Vector3) -> void:
		if gone or not is_instance_valid(person):
			return
		var index: int = keys.size() - 1
		while index > 0 and float(keys[index - 1][0]) > when:
			index -= 1
		var to: Array = keys[index]
		var from: Array = keys[maxi(index - 1, 0)]
		var span: float = float(to[0]) - float(from[0])
		var share: float = clampf((when - float(from[0]))/span, 0.0, 1.0) if span > 0.0 else 1.0
		match to[3]:
			&"in":
				share = pow(share, 2.2)
			&"out":
				share = 1.0 - pow(1.0 - share, 3.0)
			&"draw":
				share = 1.0 - pow(1.0 - share, 2.0)
			_:
				share = smoothstep(0.0, 1.0, share)
		person.seize_pose(VoxelFightPose.mix(from[1], to[1], share))
		person.position = (from[2] as Vector3).lerp(to[2], share)
		if upright > 0.0:
			var left: float = 1.0 - smoothstep(0.0, upright, when)
			person.rotation.x = bent.x*left
			person.rotation.z = bent.y*left
			person.scale.y = lerpf(1.0, tall, left)
		if when > tremble.x and when < tremble.y:
			person.position += person.basis.x*(0.011 if int(when*36.0) % 2 == 0 else -0.011)
		person.aim = meeting
		person.aim_share = lerpf(from[4], to[4], share)
		person.show_pose()


var me: Part
var you: Part
var outcome: int = Outcome.HIT
var heavy: bool = false
var cut: Dictionary = {}
## When the striker's blade sets off, when it meets the other, how long both stand still in it, when
## they come apart, and from when on the next blow may be told.
var sets_off: float = 0.0
var meets: float = 0.0
var freeze: float = 0.0
var parts_at: float = 0.0
var free_at: float = 0.0
## Where the point is that they meet in: on the parrying blade while the two are locked (it follows
## that blade), and where a blow landed after.
var meeting := Vector3.INF
var trail: BattleSwingTrail
## What is still to happen, in order: [when, what to call].
var events: Array[Array] = []


static func _block(key: String) -> Dictionary:
	var block: Variant = VoxelFightPose.data().get(key, {})
	return block if block is Dictionary else {}


## Whether these motions know the weapon `skill` (VoxelPerson.armed): a guard, and cuts for it.
static func knows(skill: String) -> bool:
	return not skill.is_empty() and _block("guards").has(skill) and _block("moves").has(skill)


## The guard `person` stands on.
static func guard_of(person: Person) -> VoxelFightPose:
	return VoxelFightPose.named(StringName(String(_block("guards").get(person.armed, "guard"))))


## The cut a blow of `person` is by the move's `template` (BattleSceneShow.template_of()).
static func cut_of(person: Person, template: StringName) -> Dictionary:
	var moves: Dictionary = _block("moves").get(person.armed, {})
	return _block("cuts").get(String(moves.get(String(template), moves.get("plain", ""))), {})


static func tempo_of(template: StringName) -> Dictionary:
	var tempo: Dictionary = _block("tempo")
	return tempo.get(String(template), tempo.get("plain", {}))


static func _pose(name: String) -> VoxelFightPose:
	return VoxelFightPose.named(StringName(name))


static func _now(person: Person) -> VoxelFightPose:
	return person.shown_pose if person.shown_pose != null else guard_of(person)


## `person` winding up a 重 on its own, `seconds` long: held until its blow is told.
static func wound(id: StringName, person: Person, home: Vector3, direction: Vector3, seconds: float) -> Part:
	var part := Part.new()
	part.id = id
	part.take_up(person, minf(STRAIGHTENED, seconds))
	part.add(0.0, _now(person), person.position)
	part.add(seconds*0.75, _pose(String(cut_of(person, BattleSceneShow.TEMPLATE_HEAVY).get("wind", "guard"))), person.position.move_toward(home - direction*DRAWN_HEAVY, RETURN_SPEED*seconds*0.75), &"out")
	part.hold(seconds)
	return part


## The exchange of `striker` (it stands at `home`) and `struck` (at `theirs`; `thrown`: where a hit
## leaves it), `direction` the way from one to the other, `apart` how far; `is_wound`: drawn back
## already; `scale` the show's pace (1: as written); `stop` a weighty hit's own freeze.
static func of(striker: Person, struck: Person, home: Vector3, theirs: Vector3, thrown: Vector3, direction: Vector3, apart: float, template: StringName, p_outcome: int, is_wound: bool, scale: float, stop: float) -> BattleDuelTake:
	var take := BattleDuelTake.new()
	take.outcome = p_outcome
	take.cut = cut_of(striker, template)
	var tempo: Dictionary = tempo_of(template)
	var beat := func(key: String) -> float: return float(tempo.get(key, 0.0))*scale
	var is_heavy: bool = template == BattleSceneShow.TEMPLATE_HEAVY
	take.heavy = is_heavy
	var parry: bool = p_outcome == Outcome.PARRY
	var hit: bool = p_outcome == Outcome.HIT
	var wind: VoxelFightPose = _pose(String(take.cut.get("wind", "guard")))
	var meet: VoxelFightPose = _pose(String(take.cut.get("met" if parry else "meet", "guard")))
	var through: VoxelFightPose = _pose(String(take.cut.get("through", "guard")))
	var parried: VoxelFightPose = _pose(String(take.cut.get("parry", "guard")))
	var side := Vector3(-direction.z, 0.0, direction.x)
	var mine := Part.new()
	mine.take_up(striker, STRAIGHTENED*scale)
	var other := Part.new()
	other.take_up(struck, STRAIGHTENED*scale)
	take.me = mine
	take.you = other
	striker.poised = true
	struck.poised = true
	var until: float = beat.call("strike")
	for key: String in ([] if is_heavy and is_wound else ["draw", "hang", "half", "pull"]):
		until += beat.call(key)
	var speed: float = RETURN_SPEED/maxf(scale, 0.01)
	var met_at: Vector3 = struck.position.move_toward(theirs, speed*maxf(0.0, until - 0.04*scale))
	apart += (met_at - theirs).dot(direction)
	var step: float = take._solve(home, met_at, direction, apart, meet, parried if parry else null)
	# The striker: drawn back, in, and the moment they meet.
	mine.add(0.0, _now(striker), striker.position)
	var t: float = 0.0
	if not (is_heavy and is_wound):
		t = beat.call("draw")
		mine.add(t, wind, striker.position.move_toward(home - direction*(DRAWN_HEAVY if is_heavy else DRAWN), speed*t), &"draw")
		if float(tempo.get("hang", 0.0)) > 0.0:
			t += beat.call("hang")
			mine.hold(t)
		if float(tempo.get("half", 0.0)) > 0.0:
			# 虚: half the blow, taken back, and then the blow.
			t += beat.call("half")
			mine.add(t, VoxelFightPose.mix(wind, meet, 0.6), home + direction*step*0.4, &"draw")
			t += beat.call("pull")
			mine.add(t, wind, home + direction*step*0.25 + side*0.1)
	take.sets_off = t
	t += beat.call("strike")
	take.meets = t
	mine.add(t, meet, home + direction*step, &"in", 1.0 if parry or hit else 0.0)
	take.freeze = (stop if stop > 0.0 else beat.call("stop_hit")) if hit else beat.call("stop_parry") if parry else 0.0
	mine.hold(t + take.freeze)
	# The other: up in time to meet it, or on guard until it lands.
	other.add(0.0, _now(struck), struck.position)
	var guard: VoxelFightPose = guard_of(struck)
	var pressed: bool = parry and float(tempo.get("press", 0.0)) > 0.0
	if struck.position.distance_to(met_at) > 0.05:
		other.add(maxf(0.001, t - 0.13*scale), VoxelFightPose.mix(_now(struck), guard, 0.6), struck.position.lerp(met_at, 0.75))
	if parry:
		other.hold(t - 0.13*scale)
		other.add(maxf(0.002, t - 0.02*scale), parried, met_at, &"draw")
		other.hold(t)
		other.add(t + 0.02*scale, VoxelFightPose.mix(parried, _pose("parry_sunk"), 0.35) if pressed else parried, met_at + direction*0.03, &"out")
	elif hit:
		other.add(maxf(other.length() + 0.001, minf(0.1*scale, t*0.6)), guard, met_at)
		other.hold(t)
		other.add(t + 0.02*scale, VoxelFightPose.mix(guard, _pose("struck"), lerpf(0.6, 1.0, float(tempo.get("weight", 1.0)))), met_at + direction*0.04, &"out")
	else:
		other.hold(t - 0.09*scale)
		other.add(t + 0.01*scale, _pose(String(take.cut.get("dodge", "guard"))), met_at + side*0.2 + direction*0.16, &"out")
	other.hold(t + maxf(take.freeze, 0.021*scale))
	# What comes of it: they part, and go on to where it leaves them while the next blow is told.
	var m: float = t + take.freeze
	var o: float = other.length()
	var back: float = beat.call("back")
	if pressed:
		# 角力: leaning on it, sinking under it; then thrown off.
		var press: float = beat.call("press")
		mine.add(m + press*0.67, _pose("press"), home + direction*(step + 0.12), &"io", 1.0)
		other.add(o + press*0.67, _pose("parry_sunk"), met_at + direction*0.14)
		m += press
		o += press
		mine.hold(m)
		other.hold(o)
		mine.tremble = Vector2(t, m)
		other.tremble = Vector2(t, o)
	take.parts_at = m
	if hit:
		take.free_at = m + beat.call("after_hit")
		mine.add(m + 0.07*scale, through, home + direction*(step + (PAST_HIT_HEAVY if is_heavy else PAST_HIT)), &"out")
		mine.hold(take.free_at)
		var weight: float = float(tempo.get("weight", 1.0))
		other.add(o + 0.1*scale, VoxelFightPose.mix(guard, _pose("thrown_open"), weight), thrown, &"out")
		other.add(o + (0.14 + 0.16*weight)*scale, VoxelFightPose.mix(guard, _pose("stagger"), weight), thrown + direction*0.03)
		other.hold(take.free_at + 0.06*scale)
	elif pressed:
		take.free_at = m + beat.call("after_parry")
		mine.add(m + 0.1*scale, _pose("recoil"), home + direction*(step - THROWN_OFF*0.76), &"out")
		mine.add(m + 0.26*scale, _pose("open"), home + direction*(step - THROWN_OFF))
		other.add(o + 0.09*scale, _pose("throw_off"), met_at + direction*0.02, &"out")
		other.add(o + 0.27*scale, _pose("after_parry"), met_at)
	elif parry:
		take.free_at = m + beat.call("after_parry")
		mine.add(m + 0.09*scale, VoxelFightPose.mix(meet, _pose("open"), 0.5), home + direction*(step - TURNED_ASIDE), &"out")
		other.add(o + 0.07*scale, _pose("after_parry"), met_at, &"out")
		mine.hold(take.free_at)
		other.hold(take.free_at)
	else:
		take.free_at = m + beat.call("after_miss")
		mine.add(m + 0.08*scale, through, home + direction*(step + PAST_MISS), &"out")
		mine.hold(take.free_at)
		other.hold(o + 0.12*scale)
	mine.add(mine.length() + back, guard_of(striker), home)
	other.add(other.length() + back, guard, thrown if hit else theirs)
	return take


## How far the striker steps in: both stood as they will be when they meet, and its hand brought to
## where its blade reaches the point.
func _solve(home: Vector3, theirs: Vector3, direction: Vector3, apart: float, meet: VoxelFightPose, parried: VoxelFightPose) -> float:
	var kept: Array[Array] = []
	for part: Part in [me, you]:
		kept.append([part.person.position, part.person.fight_pose, part.person.aim, part.person.aim_share])
		part.person.rotation.x = 0.0
		part.person.rotation.z = 0.0
		part.person.scale.y = 1.0
	you.person.position = theirs
	you.person.seize_pose(parried if parried != null else guard_of(you.person))
	you.person.aim = Vector3.INF
	you.person.show_pose()
	meeting = you.person.blade_point(ON_BLADE) if parried != null else you.person.breast(Vector3(0.0, 1.0, 0.17))
	me.person.position = home
	me.person.seize_pose(meet)
	me.person.aim = Vector3.INF
	me.person.show_pose()
	var hand: Vector3 = me.person.lead_hand()
	var edge: Vector3 = me.person.blade_point(float(cut.get("parried" if parried != null else "reach", 0.8))) - hand
	var way: Vector3 = meeting - hand
	var along: float = way.dot(direction)
	var across: float = way.length_squared() - along*along
	var step: float = along - sqrt(maxf(edge.length_squared() - across, 0.0))
	for index: int in 2:
		var person: Person = ([me, you][index] as Part).person
		var part: Part = [me, you][index]
		person.rotation.x = part.bent.x
		person.rotation.z = part.bent.y
		person.scale.y = part.tall
		person.position = kept[index][0]
		person.seize_pose(kept[index][1])
		person.aim = kept[index][2]
		person.aim_share = kept[index][3]
		person.show_pose()
	return clampf(step, -0.2, maxf(0.0, apart - NEAREST))


## `delta` on: the one struck at first (the meeting is on its blade), then the striker, its blade's
## light laid along the way it came; then what was due.
func advance(delta: float) -> void:
	var before: float = me.at
	me.at += delta
	you.at += delta
	you.show(you.at, Vector3.INF)
	if outcome == Outcome.PARRY and me.at < parts_at and not you.gone and is_instance_valid(you.person):
		meeting = you.person.blade_point(ON_BLADE)
	if trail != null and is_instance_valid(trail) and before < meets and not me.gone:
		for slice: int in 5:
			var when: float = lerpf(before, minf(me.at, meets), (slice + 1)/5.0)
			if when >= sets_off:
				me.show(when, meeting)
				trail.push(minf(me.at, meets) - when)
	me.show(me.at, meeting)
	while not events.is_empty() and float(events[0][0]) <= me.at:
		(events.pop_front()[1] as Callable).call()


func part_of(id: StringName) -> Part:
	return me if me.id == id else you if you.id == id else null


## Whether nothing of it is still to be seen or to happen.
func over() -> bool:
	return events.is_empty() and me.over() and you.over()
