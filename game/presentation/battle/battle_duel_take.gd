class_name BattleDuelTake
extends RefCounted

## 打斗动作 (DECISIONS「打斗动作」): one exchange told on one clock — where both fighters are and how
## they stand at each moment of it, and what happens when (the blade's light, the meeting, the
## breaking apart). The two meet at one point in the world: a place on what a blow is parried with (a
## blade, a haft, a bare hand), or the breast it lands on; the striker steps in just as far as brings its
## own blade, fist, foot or lash there, and what is thrown flies there. Which cut a blow is, how it is
## parried, the poses of both and how long each lasts are data/common/fight_poses.json's (arms, cuts,
## parries, tempo). Presentation only: BattleSceneShow makes one per told blow and moves the figures by it.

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
## to middle (unless what they fight with has its own `near`).
const ON_BLADE: float = 0.55
const NEAREST: float = 0.95
const NEAREST_CAUGHT: float = 0.66
## How far a lash strikes from the hand; the step behind a throw, and how fast it flies (units a second).
const LASH: float = 1.45
const SHORT_REACH: float = 0.35
const THROW_STEP: float = 0.3
const FLIGHT: float = 15.0


## One fighter's part: its keys, each [when, the pose, where its model is, how it comes there (&"in",
## &"out", &"draw", &"even", &"io"), how surely its blade is on the meeting point].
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

	## Where the last key has it.
	func last() -> Vector3:
		return keys.back()[2]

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
			&"even":
				pass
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
## How it is parried ({}: it is not), with what (VoxelPerson.limb()), and whether that takes the striker by
## the wrist or the haft instead of meeting its edge; whether steel or wood met steel or wood.
var parry: Dictionary = {}
var parried_with: StringName = &"blade"
var caught: bool = false
## It is parried with the other hand than the pose is written for.
var mirrored: bool = false
var rings: bool = false
## What of the striker is brought there: the limb, how far along it (in units from the hand, or a share).
var with: StringName = &"blade"
var share_on: float = 0.8
var in_units: bool = false
## How far to the side it stands.
var _shift: float = 0.0
## When what is thrown leaves the hand (below 0: nothing is).
var released: float = -1.0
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


static var _arms: Dictionary[String, Dictionary] = {}


static func _block(key: String) -> Dictionary:
	var block: Variant = VoxelFightPose.data().get(key, {})
	return block if block is Dictionary else {}


## Whether these motions know what one fights with (VoxelPerson.fights_with()).
static func knows(kind: String) -> bool:
	return _block("arms").get(kind) is Dictionary


## How one fights with `kind`; one that fights `as` another has that one's, and its own over it.
static func arms(kind: String) -> Dictionary:
	if not _arms.has(kind):
		var own: Variant = _block("arms").get(kind)
		var all: Dictionary = own if own is Dictionary else {}
		if all.has("as"):
			all = all.merged(arms(String(all["as"])))
		_arms[kind] = all
	return _arms[kind]


## The guard `person` stands on.
static func guard_of(person: Person) -> VoxelFightPose:
	return _pose(String(arms(person.fights_with()).get("guard", "guard")))


## How far apart the two stand on guard, who are `apart` in the formation: one with little reach fights from
## nearer, the other gives half of it (and two small ones nearer still).
static func stand_off(one: Person, other: Person, apart: float) -> float:
	var wish: float = 0.0
	for person: Person in [one, other]:
		wish += minf(apart, float(arms(person.fights_with()).get("stand", apart)))*0.5
	return minf(apart, wish*minf(1.0, (one.grown() + other.grown())*0.5))


## The cut a blow of `person` is: by what the move's own text says (`contains`), where its arms go by that;
## else by its `template` (BattleSceneShow.template_of()).
static func cut_of(person: Person, template: StringName, words: String = "") -> Dictionary:
	var own: Dictionary = arms(person.fights_with())
	var moves: Dictionary = own.get("moves", {})
	var named: String = String(moves.get(String(template), moves.get("plain", "")))
	if not words.is_empty():
		for word: Array in own.get("contains", []):
			if words.contains(String(word[0])):
				named = String(word[1])
				break
	var cut_named: Dictionary = _block("cuts").get(named, {})
	# (Not with a book, a pot or a lamp in the hand it would take.)
	if cut_named.has("one_hand") and not person.off_hand_free():
		return _block("cuts").get(String(cut_named["one_hand"]), {})
	return cut_named


## How `person` stops the blow `p_cut` of `striker`.
static func parry_of(person: Person, striker: Person, p_cut: Dictionary) -> Dictionary:
	var cover := person.off_guard()
	if cover != &"":
		# The knees and torso still answer the incoming cut's height. The
		# second edge or shield catches it instead of a bare hand or wrist.
		var height := "low" if p_cut.get("with") == "foot" else String(p_cut.get("height", "mid"))
		var parry_key := "blade_" + height if height in ["high", "low"] else "blade_mid"
		var guard: Dictionary = _block("parries")[parry_key].duplicate()
		guard["with"] = cover
		return guard
	var ways: Dictionary = arms(person.fights_with()).get("parries", {})
	var by: String = String(p_cut.get("with", "blade"))
	if by == "blade" and bool(arms(striker.fights_with()).get("short", false)):
		by = "short"
	elif by == "blade" and String(p_cut.get("height", "")) == "high" and float(arms(striker.fights_with()).get("grabbed", 0.0)) > 0.0:
		by = "haft"
	return _block("parries").get(String(ways.get(by, ways.get(String(p_cut.get("height", "mid")), ""))), {})


## Whether what `person` fights with is steel or wood: two such ring when they meet.
static func is_hard(person: Person) -> bool:
	return bool(arms(person.fights_with()).get("hard", false))


static func tempo_of(template: StringName) -> Dictionary:
	var tempo: Dictionary = _block("tempo")
	return tempo.get(String(template), tempo.get("plain", {}))


static func _pose(name: String) -> VoxelFightPose:
	return VoxelFightPose.named(StringName(name))


static func _now(person: Person) -> VoxelFightPose:
	return person.shown_pose if person.shown_pose != null else guard_of(person)


## `person` winding up a 重 (`words`: the move's own text) on its own, `seconds` long: held until its blow
## is told.
static func wound(id: StringName, person: Person, home: Vector3, direction: Vector3, seconds: float, words: String = "") -> Part:
	var part := Part.new()
	part.id = id
	part.take_up(person, minf(STRAIGHTENED, seconds))
	part.add(0.0, _now(person), person.position)
	var wind := _pose(String(cut_of(person, BattleSceneShow.TEMPLATE_HEAVY, words).get("wind", "guard")))
	if person.off_guard() != &"":
		wind = wind.supported(-1.0)
	part.add(seconds*0.75, wind, person.position.move_toward(home - direction*DRAWN_HEAVY, RETURN_SPEED*seconds*0.75), &"out")
	part.hold(seconds)
	return part


## The exchange of `striker` (it stands at `home`) and `struck` (at `theirs`; `thrown`: where a hit
## leaves it), `direction` the way from one to the other, `apart` how far; `words`: the move's own text;
## `is_wound`: drawn back already; `scale` the show's pace (1: as written); `stop` a weighty hit's own freeze.
static func of(striker: Person, struck: Person, home: Vector3, theirs: Vector3, thrown: Vector3, direction: Vector3, apart: float, template: StringName, words: String, p_outcome: int, is_wound: bool, scale: float, stop: float) -> BattleDuelTake:
	var take := BattleDuelTake.new()
	take.outcome = p_outcome
	take.cut = cut_of(striker, template, words)
	var tempo: Dictionary = tempo_of(template)
	var beat := func(key: String) -> float: return float(tempo.get(key, 0.0))*scale
	var is_heavy: bool = template == BattleSceneShow.TEMPLATE_HEAVY
	take.heavy = is_heavy
	var is_parry: bool = p_outcome == Outcome.PARRY
	var hit: bool = p_outcome == Outcome.HIT
	var parried: VoxelFightPose = take._choose(striker, struck, is_parry)
	var flies: bool = take.with == &"thrown"
	var wind: VoxelFightPose = _pose(String(take.cut.get("wind", "guard")))
	var meet: VoxelFightPose = _pose(String(take.cut.get("meet", "guard")))
	if is_parry:
		meet = _pose(String(take.cut.get("caught" if take.caught else "met", take.cut.get("meet", "guard"))))
	var through: VoxelFightPose = _pose(String(take.cut.get("through", "guard")))
	if striker.off_guard() != &"":
		wind = wind.supported(-1.0)
		meet = meet.supported(1.0)
		through = through.supported(0.85)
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
	# Out of the blow's line, away from the side that hand of the striker's is on.
	var steps: Array = take.parry.get("aside", take.cut.get("aside", [0.0, 0.0]) if is_parry else [0.0, 0.0])
	# (Out to the side of the hand that turns it: the other side when only the far hand is empty.)
	var far: bool = take.mirrored and striker.leads() == struck.leads()
	var aside: Vector3 = side*(-float(steps[0]) if (striker.leads() == 0) != far else float(steps[0])) + direction*float(steps[1])
	var step: float = take._solve(home, met_at + aside, direction, side, apart, meet, parried)
	var there: Vector3 = home + direction*step + side*take._shift
	var pressed: bool = is_parry and float(tempo.get("press", 0.0)) > 0.0 and take.cut.has("press")
	var sunk: VoxelFightPose = take._answering("sunk", "parry_sunk")
	var leans: VoxelFightPose = _pose(String(take.cut.get("press_caught" if take.caught else "press", take.cut.get("press", "press"))))
	if pressed and striker.off_guard() != &"":
		leans = leans.supported(0.65)
	var under: Vector3 = met_at + aside + direction*(-0.12 if take.with == &"lash" else 0.14)
	var over_it: Vector3 = there
	if pressed:
		over_it = home + direction*take._solve(home, under, direction, side, apart + (under - met_at - aside).dot(direction), leans, sunk, false) + side*take._shift
	var enter: float = float(arms(striker.fights_with()).get("enter", 0.0))
	# The striker: drawn back, in, and the moment they meet.
	var own: Dictionary = arms(striker.fights_with())
	var open: VoxelFightPose = _pose(String(own.get("open", "open")))
	mine.add(0.0, _now(striker), striker.position)
	var t: float = 0.0
	if not (is_heavy and is_wound):
		t = beat.call("draw")
		mine.add(t, wind, striker.position.move_toward(home + direction*(step*enter - (DRAWN_HEAVY if is_heavy else DRAWN)), speed*t), &"draw")
		if float(tempo.get("hang", 0.0)) > 0.0:
			t += beat.call("hang")
			mine.hold(t)
		if float(tempo.get("half", 0.0)) > 0.0:
			# 虚: half the blow, taken back, and then the blow.
			t += beat.call("half")
			mine.add(t, VoxelFightPose.mix(wind, meet, 0.6), mine.last().move_toward(home + direction*step*lerpf(0.4, 1.0, enter), speed*1.6*beat.call("half")), &"draw")
			t += beat.call("pull")
			mine.add(t, wind, mine.last().move_toward(home + direction*step*lerpf(0.25, 1.0, enter), speed*beat.call("pull")) + side*0.1)
	take.sets_off = t
	t += beat.call("strike")
	if flies:
		# Let go at the end of the arm's swing; they meet when it gets there.
		take.released = t
		mine.add(t, meet, there, &"in")
		mine.add(t + 0.07*scale, through, there + direction*0.05, &"out")
		t += maxf(0.02, (apart - step - 0.5)/FLIGHT)*scale
		mine.hold(t)
	else:
		mine.add(t, meet, there, &"in", 1.0 if is_parry or hit else 0.0)
	take.meets = t
	take.freeze = (stop if stop > 0.0 else beat.call("stop_hit")) if hit else beat.call("stop_parry") if is_parry else 0.0
	mine.hold(t + take.freeze)
	# The other: up in time to meet it, or on guard until it lands.
	other.add(0.0, _now(struck), struck.position)
	var guard: VoxelFightPose = guard_of(struck)
	# A point is out of the way of one who gets past it: a long one of anyone's, a blade of who has little reach.
	var past: String = String(arms(struck.fights_with()).get("passed", arms(struck.fights_with()).get("passed_close", "") if own.has("stand") else ""))
	var passed: VoxelFightPose = guard if past.is_empty() else _pose(past)
	if struck.position.distance_to(met_at) > 0.05:
		# (Still on its way back: on at the pace it goes, not home in a frame.)
		var by_then: float = maxf(0.001, t - 0.13*scale)
		other.add(by_then, VoxelFightPose.mix(_now(struck), guard, 0.6*minf(1.0, by_then/(0.06*scale))), struck.position.move_toward(met_at, speed*by_then), &"even")
	if is_parry:
		other.hold(t - 0.13*scale)
		other.add(maxf(0.002, t - 0.02*scale), parried, met_at + aside, &"draw", 1.0)
		other.hold(t)
		other.add(t + 0.02*scale, VoxelFightPose.mix(parried, sunk, 0.35) if pressed else parried, met_at + aside + direction*0.03, &"out", 1.0)
	elif hit:
		var on_guard: float = minf(0.1*scale, t*0.6) if other.keys.size() == 1 else t - 0.04*scale
		other.add(maxf(other.length() + 0.001, on_guard), passed, met_at)
		other.hold(t)
		other.add(t + 0.02*scale, VoxelFightPose.mix(passed, _pose("struck"), lerpf(0.6, 1.0, float(tempo.get("weight", 1.0)))), met_at + direction*0.04, &"out")
	else:
		other.hold(t - 0.09*scale)
		var slips: VoxelFightPose = _pose(String(take.cut.get("dodge", "guard")))
		other.add(t + 0.01*scale, slips if passed == guard else slips.holding_as(passed), met_at + side*0.2 + direction*0.16, &"out")
	other.hold(t + maxf(take.freeze, 0.021*scale))
	# What comes of it: they part, and go on to where it leaves them while the next blow is told.
	var m: float = t + take.freeze
	var o: float = other.length()
	var back: float = beat.call("back")
	if pressed:
		# 角力: leaning on it, sinking under it (a lash: hauling on it, dragged by it); then thrown off.
		var press: float = beat.call("press")
		mine.add(m + press*0.67, leans, over_it, &"io", 1.0)
		other.add(o + press*0.67, sunk, under, &"io", 1.0)
		m += press
		o += press
		mine.hold(m)
		other.hold(o)
		mine.tremble = Vector2(t, m)
		other.tremble = Vector2(t, o)
	take.parts_at = m
	if hit:
		take.free_at = m + beat.call("after_hit")
		if not flies:
			mine.add(m + 0.07*scale, through, there + direction*(PAST_HIT_HEAVY if is_heavy else PAST_HIT), &"out")
		mine.hold(take.free_at)
		var weight: float = float(tempo.get("weight", 1.0))
		other.add(o + 0.1*scale, VoxelFightPose.mix(guard, _pose("thrown_open"), weight), thrown, &"out")
		other.add(o + (0.14 + 0.16*weight)*scale, VoxelFightPose.mix(guard, _pose("stagger"), weight), thrown + direction*0.03)
		other.hold(take.free_at + 0.06*scale)
	elif pressed:
		take.free_at = m + beat.call("after_parry")
		there = there.lerp(over_it, 0.5)
		mine.add(m + 0.1*scale, _pose(String(own.get("recoil", "recoil"))), there - direction*THROWN_OFF*0.76, &"out")
		mine.add(m + 0.26*scale, open, there - direction*THROWN_OFF)
		other.add(o + 0.09*scale, take._answering("throw", "throw_off"), met_at + aside*0.5 + direction*0.02, &"out")
		other.add(o + 0.27*scale, take._answering("after", "after_parry"), met_at)
	elif is_parry:
		take.free_at = m + beat.call("after_parry")
		if not flies:
			mine.add(m + 0.09*scale, VoxelFightPose.mix(meet, open, 0.5), there - direction*TURNED_ASIDE, &"out")
		# (Out of the way until the other's weapon is.)
		other.hold(o + 0.03*scale)
		other.add(o + 0.12*scale, take._answering("after", "after_parry"), met_at + aside, &"out")
		mine.hold(take.free_at)
		other.hold(take.free_at)
	else:
		take.free_at = m + beat.call("after_miss")
		if not flies:
			mine.add(m + 0.08*scale, through, there + direction*PAST_MISS, &"out")
		mine.hold(take.free_at)
		other.hold(o + 0.12*scale)
		if passed != guard:
			# (Not levelled again while the other is still inside its point.)
			other.add(o + 0.24*scale, passed, met_at + side*0.2)
			other.hold(take.free_at + back*0.5)
	mine.add(mine.length() + maxf(back, mine.last().distance_to(home)/(speed*0.75)), guard_of(striker), home)
	other.add(other.length() + back, guard, thrown if hit else theirs)
	return take


## A pose of its own parry, on the hand it parried with.
func _answering(key: String, otherwise: String) -> VoxelFightPose:
	var pose: VoxelFightPose = _pose(String(parry.get(key, otherwise)))
	if parried_with in [&"shield", &"second"]:
		return pose.supported(0.0, 1.0 if key == "sunk" else 0.55 if key == "throw" else 0.2)
	return pose.swapped() if mirrored else pose


## What the two meet with; how the other stands to parry (null: it does not).
func _choose(striker: Person, struck: Person, is_parry: bool) -> VoxelFightPose:
	with = StringName(String(cut.get("with", "blade")))
	share_on = float(cut.get("parried" if is_parry else "reach", 0.8))
	in_units = false
	rings = is_parry and with in [&"blade", &"thrown"] and is_hard(striker) and is_hard(struck)
	var parried: VoxelFightPose = null
	if is_parry:
		parry = parry_of(struck, striker, cut)
		parried_with = StringName(String(parry.get("with", "blade")))
		parried = _pose(String(parry.get("pose", "parry_mid")))
		if parried_with in [&"shield", &"second"]:
			parried = parried.supported(0.0, 1.0)
		rings = rings and parried_with in [&"blade", &"second"]
		if parry.has("aside") and (striker.leads() != struck.leads() or not struck.off_hand_free()):
			# Turned aside with the hand on that side, whichever hand it leads with itself (or the one with
			# nothing in it).
			mirrored = true
			parried = parried.swapped()
			parried_with = &"hand" if parried_with == &"off" else &"off" if parried_with == &"hand" else parried_with
		caught = with == &"blade" and bool(parry.get("wrist", false))
		if caught:
			share_on = float(arms(striker.fights_with()).get("grabbed", 0.0))
			in_units = true
			if share_on <= 0.0:
				with = &"hand"
		elif with == &"blade":
			share_on = maxf(share_on, float(parry.get("tip", 0.0)))
	struck.aim_with = &"blade"
	struck.hands_up = 0.0
	striker.hands_up = 0.0
	striker.aim_with = with
	striker.aim_round = Vector3.ZERO
	return parried


## Where the other parries it, as it stands now, in the world.
func _parried_at() -> Vector3:
	if parried_with != &"blade":
		return you.person.limb(parried_with)[1]
	if parry.has("from"):
		return you.person.limb(&"blade", float(parry["from"]), true)[1]
	return you.person.blade_point(float(parry.get("on", ON_BLADE)))


## How far the striker steps in: both stood as they will be when they meet, and its limb brought to
## where its end reaches the point (as high as it can reach).
## `first`: as they meet; else later in the same blow (how high and how far aside is settled).
func _solve(home: Vector3, theirs: Vector3, direction: Vector3, side: Vector3, apart: float, meet: VoxelFightPose, parried: VoxelFightPose, first: bool = true) -> float:
	var kept: Array[Array] = []
	for part: Part in [me, you]:
		kept.append([part.person.position, part.person.fight_pose, part.person.aim, part.person.aim_share])
		part.person.rotation.x = 0.0
		part.person.rotation.z = 0.0
		part.person.scale.y = 1.0
	you.person.position = theirs
	you.person.seize_pose(parried if parried != null else guard_of(you.person))
	you.person.aim = Vector3.INF
	you.person.aim_share = 1.0
	you.person.show_pose()
	var place: Array = cut.get("at", [0.0, 1.0, 0.17])
	meeting = _parried_at() if parried != null else you.person.breast(Vector3(place[0], place[1], place[2]))
	me.person.position = home
	me.person.seize_pose(meet)
	me.person.aim = Vector3.INF
	me.person.show_pose()
	var limb: Array[Vector3] = me.person.limb(with, share_on, in_units)
	var hand: Vector3 = limb[0]
	var reach: float = LASH if with == &"lash" else hand.distance_to(limb[1])
	if first and with != &"thrown":
		# Met where the one reaches up (or down) to: on a breast, or the parrying hands go there.
		var lift: float = clampf(meeting.y, hand.y - reach*0.8, hand.y + reach*0.8) - meeting.y
		if parried == null:
			meeting.y += lift
		elif not is_zero_approx(lift):
			you.person.hands_up = lift
			you.person.show_pose()
			meeting = _parried_at()
	if first:
		me.person.aim_far = reach if with == &"blade" else -1.0
	# (A long edge comes to it by turning in the hand; an arm, or something no longer than one, by a step aside.)
	if (first and parried != null and (caught or cut.has("aside"))) or (not caught and (with in [&"hand", &"off", &"both", &"foot"] or (with == &"blade" and reach < SHORT_REACH))):
		_shift = clampf((meeting - limb[1]).dot(side), -0.3, 0.3)
	var way: Vector3 = meeting - hand - side*_shift
	var along: float = way.dot(direction)
	var across: float = way.length_squared() - along*along
	var step: float = THROW_STEP if with == &"thrown" else along - sqrt(maxf(reach*reach - across, 0.0))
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
	var near: float = float(cut.get("near", arms(me.person.fights_with()).get("near", NEAREST)))
	if caught:
		near = minf(near, NEAREST_CAUGHT)
	# (A small one comes in closer.)
	near *= minf(1.0, (me.person.grown()*2.0 + you.person.grown())/3.0)
	return clampf(step, -0.2, maxf(0.0, apart - near))


## `delta` on: the one struck at first (the meeting is on its blade), then the striker, its blade's
## light laid along the way it came; then what was due.
func advance(delta: float) -> void:
	var before: float = me.at
	me.at += delta
	you.at += delta
	you.show(you.at, Vector3.INF)
	if outcome == Outcome.PARRY and not you.gone and is_instance_valid(you.person):
		if me.at < parts_at:
			meeting = _parried_at()
			if with == &"lash" and is_instance_valid(me.person):
				me.person.aim_round = you.person.held_along(parried_with)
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
