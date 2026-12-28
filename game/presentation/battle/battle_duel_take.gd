class_name BattleDuelTake
extends RefCounted

## 打斗动作 (DECISIONS「打斗动作」): one exchange told on one clock — where both fighters are and how
## they stand at each moment of it, and what happens when (the blade's light, the meeting, the
## breaking apart). The two meet at one point in the world: a place on what a blow is parried with (a
## blade, a haft, a bare hand), or the breast it lands on; the striker steps in just as far as brings its
## own blade, fist, foot or lash there, and what is thrown flies there. Which cut a blow is, how it is
## parried, the poses of both and how long each lasts are data/common/fight_poses.json's (arms, cuts,
## parries, tempo). A beast's side of it is BattleBeastPart's (`beasts`): it leaps so that its jaws or its paw
## are on that same point. In a fight of more than two (`crowd`) each turns to the other first, and one far off
## runs up; those between others are told short (BRIEF): no stop, no leaning on it. A 绝招's blows come one on the
## heels of the other (CHAIN), each struck from where the last one ended; the blow that finishes one lying there
## (FINISH; BattleLyingPart) is driven down beside them. What one does alone in a fight (drawing back for a 重,
## opening a 绝招, 运功, 施法, a roar) is a Part of its own. Presentation only: BattleSceneShow makes one per told
## blow and moves the figures by it.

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
## One left leaning (a reel, a hop) stands straight again within this (before any blow lands).
const STRAIGHTENED: float = 0.12
## A parried blow is sent back this far (clear of the blade that parried it); a 重, thrown off, more.
const TURNED_ASIDE: float = 0.32
const THROWN_OFF: float = 0.42
## How far along the parrying blade the other meets it; the two are never nearer than NEAREST, middle
## to middle (unless what they fight with has its own `near`).
const ON_BLADE: float = 0.55
const NEAREST: float = 0.95
const NEAREST_CAUGHT: float = 0.66
## (Room for a horse's neck between them.)
const NEAREST_HORSE: float = 1.45
## How far a lash strikes from the hand; the step behind a throw, and how fast it flies (units a second).
const LASH: float = 1.45
const SHORT_REACH: float = 0.35
## The blow that fells the other: held at its end this much longer.
const LOOKS_ON: float = 0.3
const THROW_STEP: float = 0.3
const FLIGHT: float = 15.0
## In a crowd: turned to the other within this; one farther off than NEAR_BY comes up to it first, in a bound
## (RUN_UP units a second, so much of the way high), and strikes from no farther than LUNGE. One struck at again
## needs READY to be there for it.
const TURNED: float = 0.1
const NEAR_BY: float = 2.4
const RUN_UP: float = 13.0
const BOUND: float = 0.09
const LUNGE: float = 1.3
const READY: float = 0.14
## How a blow is told: in full, short between two others, one of a 绝招's, or on one who lies there.
const FULL: StringName = &""
const BRIEF: StringName = &"brief"
const CHAIN: StringName = &"chain"
const FINISH: StringName = &"finish"
## A 绝招's blow draws back no farther than this share of the way in.
const STAYS_IN: float = 0.6
## Where one stands to finish another who lies there: short of the breast, and beside it.
const OVER: float = 0.5
const BESIDE: float = 0.42
## How far below what its arm reaches a figure can strike by bending down (VoxelFightPose.lowered()).
const BENDS: float = 0.45


## One fighter's part: its keys, each [when, the pose, where its model is, how it comes there (&"in",
## &"out", &"draw", &"even", &"io"), how surely its blade is on the meeting point].
class Part:
	var id: StringName
	## Its figure: a person (null for a beast's: BattleBeastPart).
	var figure: Node3D
	var person: Person
	var keys: Array[Array] = []
	var at: float = 0.0
	## Something else has the figure now; or has it still (`waits`: an earlier blow at it, until the show joins it).
	var gone: bool = false
	var waits: bool = false
	## When it came in, by the exchange's clock.
	var since: float = 0.0
	## Its show is its own (an art, a flourish): as it ends its figure goes back on guard.
	var ends: bool = false
	## When a blow at nothing would have landed (in_the_air()).
	var lands: float = 0.0
	## The stretch it trembles in (the blades locked).
	var tremble := Vector2.ZERO
	## How a reel (or a fall it got up from) left it: bent forward and sideways, and its height;
	## upright again by `upright`.
	var bent := Vector2.ZERO
	var tall: float = 1.0
	var upright: float = 0.0
	## Which way it was turned and which way it turns for this, within how long (0: it is not turned by it).
	var turns := Vector2.ZERO
	var turned_by: float = 0.0
	## What of a person strikes or is parried with, how far that is, and how high its hands go for it
	## (VoxelPerson's of the same names).
	var aim_with: StringName = &"blade"
	var aim_far: float = -1.0
	var hands_up: float = 0.0
	var _kept: Array = []

	## `p_figure` as it stands now, straight within `seconds`.
	func take_up(p_figure: Node3D, seconds: float) -> void:
		figure = p_figure
		person = p_figure as Person
		since = at
		bent = Vector2(person.rotation.x, person.rotation.z)
		tall = person.scale.y
		upright = 0.0 if bent.is_zero_approx() and is_equal_approx(tall, 1.0) else maxf(seconds, 0.001)

	func turn_to(way: Vector3, seconds: float) -> void:
		turns = Vector2(figure.rotation.y, atan2(way.x, way.z))
		turned_by = maxf(seconds, 0.001)

	## (`hop`: over that high on its way there.)
	func add(when: float, pose: RefCounted, where: Vector3, how: StringName = &"io", aim: float = 0.0, hop: float = 0.0) -> void:
		keys.append([when, pose, where, how, aim, hop])

	## The same as the last key until `when`.
	func hold(when: float) -> void:
		var last_key: Array = keys.back()
		if when > float(last_key[0]):
			keys.append([when, last_key[1], last_key[2], &"io", last_key[4], 0.0])

	func length() -> float:
		return keys.back()[0]

	## A blow of its own at nothing (a drill's, a street show's), `seconds` long from the last key on: back, held,
	## through the air to `to`, held (`shares` of that time), and on guard again at `then`. When it is let go, and
	## when it ends.
	func strikes(own: Dictionary, seconds: float, shares: Array, to: Vector3, then: Vector3) -> Vector2:
		var ends: float = length() + seconds
		var t: float = length() + float(shares[0])*seconds
		add(t, backed(pose(String(own.get("wind", "guard"))), -1.0), last(), &"draw")
		t += float(shares[1])*seconds
		hold(t)
		var sets_off: float = t
		t += float(shares[2])*seconds
		add(t, backed(pose(String(own.get("meet", "guard"))), 1.0), to, &"in")
		var struck: float = t
		t += float(shares[3])*seconds
		add(lerpf(struck, t, 0.5), backed(pose(String(own.get("through", "guard"))), 0.85), to, &"out")
		hold(t)
		add(maxf(ends, t + 0.01), guard(), then)
		return Vector2(sets_off, struck)

	## An answer held with nothing to meet (a drill's: parry, dodge, hit, or gather: the hand on the hilt), `seconds`
	## long: up within `rise` of that, and on guard again over the last `fall`, at `to`.
	func answers(how: String, seconds: float, rise: float, fall: float, to: Vector3) -> void:
		var from: float = length()
		add(from + rise*seconds, BattleDuelTake.answer_of(person, how), to, &"out")
		hold(from + (1.0 - fall)*seconds)
		add(from + seconds, guard(), to)

	## Where the last key has it.
	func last() -> Vector3:
		return keys.back()[2]

	func over() -> bool:
		return gone or not here() or (not waits and at >= length())

	## Its figure is still there to be moved.
	func here() -> bool:
		return is_instance_valid(figure)

	## The figure as it is `when`.
	func show(when: float, meeting: Vector3) -> void:
		if gone or waits or not is_instance_valid(figure):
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
		if turned_by > 0.0:
			figure.rotation.y = lerp_angle(turns.x, turns.y, smoothstep(0.0, turned_by, when - since))
		var where: Vector3 = (from[2] as Vector3).lerp(to[2], share)
		where.y += float(to[5])*4.0*share*(1.0 - share)
		_be(from, to, share, where, when, meeting)

	## `share` of the way from one key to the next, at `where`.
	func _be(from: Array, to: Array, share: float, where: Vector3, when: float, meeting: Vector3) -> void:
		person.seize_pose(VoxelFightPose.mix(from[1], to[1], share))
		person.position = where
		person.aim_with = aim_with
		person.aim_far = aim_far
		person.hands_up = hands_up
		if upright > 0.0:
			var left: float = 1.0 - smoothstep(0.0, upright, when - since)
			person.rotation.x = bent.x*left
			person.rotation.z = bent.y*left
			person.scale.y = lerpf(1.0, tall, left)
		if when > tremble.x and when < tremble.y:
			person.position += person.basis.x*(0.011 if int(when*36.0) % 2 == 0 else -0.011)
		person.aim = meeting
		person.aim_share = lerpf(from[4], to[4], share)
		person.show_pose()

	## The show leaves it: it moves by itself again.
	func let_go() -> void:
		gone = true
		if is_instance_valid(person):
			person.poised = false
			person.aim = Vector3.INF

	## Where it stands now.
	func feet() -> Vector3:
		return figure.position

	## Its guard; how it stands now; the cut a blow of it is; how long each part of that takes.
	func guard() -> RefCounted:
		return BattleDuelTake.guard_of(person)

	func now() -> RefCounted:
		return BattleDuelTake._now(person)

	func cut(template: StringName, words: String) -> Dictionary:
		return BattleDuelTake.cut_of(person, template, words)

	func tempo(template: StringName, manner: StringName) -> Dictionary:
		return BattleDuelTake.tempo_of(template, manner)

	func pose(name: String) -> RefCounted:
		return VoxelBeastPose.named(StringName(name)) if person == null else VoxelFightPose.named(StringName(name))

	## `p_pose` of its blow with what its other hand holds going along: drawn back (-1) to struck (1).
	func backed(p_pose: RefCounted, swing: float) -> RefCounted:
		return (p_pose as VoxelFightPose).supported(swing) if person != null and person.off_guard() != &"" else p_pose

	## To see where a pose puts it (try_on()), and back to how it stands now.
	func keep() -> void:
		_kept = [person.position, person.fight_pose, person.aim, person.aim_share, person.aim_with, person.aim_far, person.hands_up]
		person.rotation.x = 0.0
		person.rotation.z = 0.0
		person.scale.y = 1.0
		if turned_by > 0.0:
			person.rotation.y = turns.y

	func try_on(p_pose: RefCounted, where: Vector3) -> void:
		person.position = where
		person.seize_pose(p_pose as VoxelFightPose)
		person.aim = Vector3.INF
		person.aim_share = 1.0
		person.aim_with = aim_with
		person.aim_far = aim_far
		person.hands_up = hands_up
		person.show_pose()

	func restore() -> void:
		person.rotation.x = bent.x
		person.rotation.z = bent.y
		person.scale.y = tall
		if turned_by > 0.0:
			person.rotation.y = turns.x
		person.position = _kept[0]
		person.seize_pose(_kept[1])
		person.aim = _kept[2]
		person.aim_share = _kept[3]
		person.aim_with = _kept[4]
		person.aim_far = _kept[5]
		person.hands_up = _kept[6]
		person.show_pose()

	## Where a blow of `by` lands on it, in the world, as it stands now.
	func struck_at(by: Dictionary) -> Vector3:
		var place: Array = by.get("at", [0.0, 1.0, 0.17])
		return person.breast(Vector3(place[0], place[1], place[2]))

	func grown() -> float:
		return person.grown()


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
## How far the striker goes in; how far down it bends for one lower than its arm reaches (0..1).
var step: float = 0.0
var _low: float = 0.0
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
## Which of the show's blows it is; how it is told (FULL, BRIEF, CHAIN, FINISH), and whether it fells the other.
var told: int = 0
var manner: StringName = FULL
var fells: bool = false
var brief: bool:
	get: return manner == BRIEF
## What both sides of it go by: the way from the one to the other and across it, where each stands and where a
## hit leaves the other, where they are when they meet, how long everything takes.
var direction := Vector3.FORWARD
var side := Vector3.RIGHT
var home := Vector3.ZERO
var theirs := Vector3.ZERO
var thrown := Vector3.ZERO
var there := Vector3.ZERO
var over_it := Vector3.ZERO
var met_at := Vector3.ZERO
var aside := Vector3.ZERO
var under := Vector3.ZERO
var pressed: bool = false
## When the one struck at comes in.
var joins: float = 0.0
var _parried: RefCounted
var tempo: Dictionary = {}
var scale: float = 1.0
var speed: float = RETURN_SPEED
var run_up: float = 0.0


static func _block(key: String) -> Dictionary:
	return VoxelFightPose.block(key)


## Whether these motions know what one fights with (VoxelPerson.fights_with()).
static func knows(kind: String) -> bool:
	return _block("arms").get(kind) is Dictionary


## How one fights with `kind`.
static func arms(kind: String) -> Dictionary:
	return VoxelFightPose.arms(kind)


## The guard `person` stands on.
static func guard_of(person: Person) -> VoxelFightPose:
	return person.guard_pose()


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
## (null: a beast; its cut says what it is stopped as: `as`.)
static func parry_of(person: Person, striker: Person, p_cut: Dictionary) -> Dictionary:
	var cover := person.off_guard()
	if cover != &"":
		# The knees and torso still answer the incoming cut's height. The
		# second edge or shield catches it instead of a bare hand or wrist.
		var height := "low" if String(p_cut.get("as", p_cut.get("with", ""))) == "foot" else String(p_cut.get("height", "mid"))
		var parry_key := "blade_" + height if height in ["high", "low"] else "blade_mid"
		var guard: Dictionary = _block("parries")[parry_key].duplicate()
		guard["with"] = cover
		return guard
	var ways: Dictionary = arms(person.fights_with()).get("parries", {})
	var by: String = String(p_cut.get("as", p_cut.get("with", "blade")))
	if striker == null:
		pass
	elif by == "blade" and bool(arms(striker.fights_with()).get("short", false)):
		by = "short"
	elif by == "blade" and String(p_cut.get("height", "")) == "high" and float(arms(striker.fights_with()).get("grabbed", 0.0)) > 0.0:
		by = "haft"
	return _block("parries").get(String(ways.get(by, ways.get(String(p_cut.get("height", "mid")), ""))), {})


## Whether what `person` fights with is steel or wood: two such ring when they meet.
static func is_hard(person: Person) -> bool:
	return bool(arms(person.fights_with()).get("hard", false))


## How long each part of a blow takes, told in `p_manner`.
static func tempo_of(template: StringName, p_manner: StringName = FULL) -> Dictionary:
	var block: Dictionary = _block("tempo")
	var own: Dictionary = block.get(String(template), block.get("plain", {}))
	return own if p_manner == FULL else (block.get(String(p_manner), {}) as Dictionary).merged(own)


static func _pose(name: String) -> VoxelFightPose:
	return VoxelFightPose.named(StringName(name))


static func _now(person: Person) -> VoxelFightPose:
	return person.shown_pose if person.shown_pose != null else guard_of(person)


## `figure` winding up a 重 (`words`: the move's own text) on its own, `seconds` long: held until its blow
## is told.
static func wound(id: StringName, figure: Node3D, p_home: Vector3, way: Vector3, seconds: float, words: String = "") -> Part:
	var part: Part = _part_for(figure, minf(STRAIGHTENED, seconds))
	part.id = id
	if part.person == null:
		part.turn_to(way, seconds*0.5)
	var feet: Vector3 = part.feet()
	part.add(0.0, part.now(), feet)
	part.add(seconds*0.75, part.backed(part.pose(String(part.cut(BattleSceneShow.TEMPLATE_HEAVY, words).get("wind", "guard"))), -1.0), feet.move_toward(p_home - way*DRAWN_HEAVY, RETURN_SPEED*seconds*0.75), &"out")
	part.hold(seconds)
	return part


## `figure` opening a 绝招, `seconds` long: into the stance its weapon opens one from, and so until its first
## blow is told.
static func gathered(id: StringName, figure: Node3D, p_home: Vector3, way: Vector3, seconds: float) -> Part:
	var part: Part = _part_for(figure, minf(STRAIGHTENED, seconds))
	part.id = id
	if part.person == null:
		part.turn_to(way, seconds*0.5)
	var stance: RefCounted = part.pose("crouch") if part.person == null else part.backed(part.person.stance_of("gather"), -1.0)
	var feet: Vector3 = part.feet()
	part.add(0.0, part.now(), feet)
	part.add(minf(seconds*0.6, 0.3), stance, feet.move_toward(p_home - way*DRAWN_HEAVY, RETURN_SPEED*seconds*0.6), &"out")
	part.hold(seconds)
	return part


## `figure` in what it does alone (fight_poses.json `acts`: 运功, 施法, a roar, a bow, a flinch, 收势), `seconds`
## long in all, and back on guard. null: it is no person, or knows no such act.
static func act(id: StringName, figure: Node3D, p_home: Vector3, named: String, seconds: float) -> Part:
	var moments: Array = VoxelFightPose.act(named)
	if moments.is_empty() or not figure is Person:
		return null
	var part: Part = _part_for(figure, minf(STRAIGHTENED, seconds*0.2))
	part.id = id
	part.ends = true
	var feet: Vector3 = part.feet()
	part.add(0.0, part.now(), feet)
	for moment: Array in moments:
		var when: float = float(moment[0])*seconds
		if moment.size() < 2:
			part.hold(when)
		else:
			part.add(when, part.person.stance_of(String(moment[1])), feet.move_toward(p_home, RETURN_SPEED*when), StringName(String(moment[2])) if moment.size() > 2 else &"io")
	return part


## A blow of `figure` with nobody left there to be struck: drawn back, through the air, and on guard again.
static func in_the_air(id: StringName, figure: Node3D, p_home: Vector3, way: Vector3, template: StringName, words: String, p_scale: float) -> Part:
	var part: Part = _part_for(figure, STRAIGHTENED*p_scale)
	part.id = id
	part.ends = true
	var times: Dictionary = part.tempo(template, BRIEF)
	var lasts: Array[float] = [float(times.get("draw", 0.0)), 0.0, float(times.get("strike", 0.0)), 0.2]
	var long: float = lasts[0] + lasts[2] + lasts[3] + float(times.get("back", 0.3))
	if part.person == null:
		part.turn_to(way, (lasts[0] + lasts[2])*0.5*p_scale)
	part.add(0.0, part.now(), part.feet())
	part.lands = part.strikes(part.cut(template, words), long*p_scale, lasts.map(func(one: float) -> float: return one/long), p_home + way*0.5, p_home).y
	return part


## How `person` stands in an answer to nothing.
static func answer_of(person: Person, how: String) -> VoxelFightPose:
	if how != "parry":
		return person.stance_of("thrown_open" if how == "hit" else how)
	var own: Dictionary = parry_of(person, null, {"height": "mid"})
	var pose: VoxelFightPose = _pose(String(own.get("pose", "parry_mid")))
	return pose.supported(0.0, 1.0) if StringName(String(own.get("with", ""))) in [&"shield", &"second"] else pose


## Whether `figure` can fight by exchanges: a person with what these motions know, or a beast.
static func fights(figure: Node3D) -> bool:
	if figure is VoxelBeast:
		return true
	var person: Person = figure as Person
	return person != null and knows(person.fights_with())


static func _part_for(figure: Node3D, seconds: float) -> Part:
	var part: Part = BattleBeastPart.new() if figure is VoxelBeast else Part.new()
	part.take_up(figure, seconds)
	return part


## The exchange of `striker` (it stands at `p_home`) and `struck` (at `p_theirs`; `p_thrown`: where a hit
## leaves it), `way` from one to the other, `apart` how far; `words`: the move's own text;
## `is_wound`: drawn back already; `p_scale` the show's pace (1: as written); `stop` a weighty hit's own freeze.
## `p_manner`: how it is told; `busy`: how long an earlier blow has the one struck at still (join() takes it over
## then); `is_last`: it fells the other, who does not stand on guard after it.
static func of(striker: Node3D, struck: Node3D, p_home: Vector3, p_theirs: Vector3, p_thrown: Vector3, way: Vector3, apart: float, template: StringName, words: String, p_outcome: int, is_wound: bool, p_scale: float, stop: float, crowd: bool = false, p_manner: StringName = FULL, busy: float = 0.0, is_last: bool = false) -> BattleDuelTake:
	var take := BattleDuelTake.new()
	take.outcome = p_outcome
	take.manner = p_manner
	take.fells = is_last
	take.scale = p_scale
	take.speed = RETURN_SPEED/maxf(p_scale, 0.01)
	take.direction = way
	take.side = Vector3(-way.z, 0.0, way.x)
	take.home = p_home
	take.theirs = p_theirs
	take.thrown = p_thrown
	take.me = _part_for(striker, STRAIGHTENED*p_scale)
	take.you = BattleLyingPart.new() if p_manner == FINISH else _part_for(struck, STRAIGHTENED*p_scale)
	if p_manner == FINISH:
		take.you.take_up(struck, 0.0)
		take.heavy = true
		take.cut = finish_of(striker as Person, words) if striker is Person else take.me.cut(template, words)
		take.tempo = take.me.tempo(template, FINISH)
		take._lay_over(stop)
		return take
	if crowd or take.me.person == null or take.you.person == null:
		take.me.turn_to(way, TURNED*p_scale)
		take.you.turn_to(-way, TURNED*p_scale)
	take.heavy = template == BattleSceneShow.TEMPLATE_HEAVY
	take.cut = take.me.cut(template, words)
	take.tempo = take.me.tempo(template, p_manner)
	take.joins = busy
	take.you.waits = busy > 0.0
	if crowd and String(take.cut.get("with", "")) != "thrown":
		take.run_up = run_for(striker.position - p_home, way, apart)*p_scale
	take._lay_out(apart, take.heavy and is_wound and p_manner != CHAIN, stop)
	return take


## How long one `off` its place comes up to the other, `apart` away `way`, before it strikes (seconds as written).
static func run_for(off: Vector3, way: Vector3, apart: float) -> float:
	return maxf(0.0, apart - off.dot(way) - NEAR_BY)/RUN_UP


## How long a blow of `figure` takes to land, at the least (`words`: the move's own text; `run`: run_for()).
static func lands_in(figure: Node3D, template: StringName, words: String, p_manner: StringName, drawn: bool, run: float, p_scale: float) -> float:
	var part: Part = BattleBeastPart.new() if figure is VoxelBeast else Part.new()
	var own: Dictionary = part.tempo(template, p_manner)
	var long: float = float(own.get("strike", 0.0))
	# (What is thrown goes that way itself.)
	if not figure is Person or String(cut_of(figure as Person, template, words).get("with", "")) != "thrown":
		long += run
	if not (drawn and template == BattleSceneShow.TEMPLATE_HEAVY and p_manner != CHAIN):
		for key: String in ["draw", "hang", "half", "pull"]:
			long += float(own.get(key, 0.0))
	return long*p_scale


## How long a blow of `person` told in full takes, from its drawing back until the next may be told.
static func takes(person: Person, template: StringName, words: String, p_outcome: int) -> float:
	var own: Dictionary = tempo_of(template)
	var ends: String = {Outcome.HIT: "hit", Outcome.PARRY: "parry"}.get(p_outcome, "miss")
	var long: float = lands_in(person, template, words, FULL, false, 0.0, 1.0) + float(own.get("stop_" + ends, 0.0)) + float(own.get("after_" + ends, 0.0))
	return long + (float(own.get("press", 0.0)) if p_outcome == Outcome.PARRY and cut_of(person, template, words).has("press") else 0.0)


## The one struck at is free of what came before: from here on it is in this one.
func join() -> void:
	var figure: Node3D = you.figure
	you.waits = false
	you.take_up(figure, STRAIGHTENED*scale)
	if you.turned_by > 0.0:
		you.turn_to(-direction, TURNED*scale)
	_struck_side()


## The cut `person` finishes one lying there with: its weapon's own (`finish`), else its 重.
static func finish_of(person: Person, words: String = "") -> Dictionary:
	var own: Dictionary = arms(person.fights_with())
	return _block("cuts").get(String(own["finish"]), {}) if own.has("finish") else cut_of(person, BattleSceneShow.TEMPLATE_HEAVY, words)


## The blow that finishes one who lies there: up beside them, the weapon driven down where the breast is, held,
## drawn out, and back.
func _lay_over(stop: float) -> void:
	with = StringName(String(cut.get("with", "blade")))
	share_on = float(cut.get("reach", 0.8))
	me.aim_with = with
	meeting = you.struck_at(cut)
	var ground := Vector3(meeting.x, home.y, meeting.z) - (me.figure.global_position - me.figure.position)
	ground.y = home.y
	var way: Vector3 = ground - home
	way.y = 0.0
	direction = way.normalized() if way.length() > 0.01 else direction
	side = Vector3(-direction.z, 0.0, direction.x)
	# (On the far side of them, so that they are seen.)
	var beside: Vector3 = side if side.z < 0.0 else -side
	there = ground - direction*float(cut.get("over", OVER)) + beside*BESIDE
	if with == &"thrown":
		there = home + direction*minf(THROW_STEP, way.length()*0.5)
	elif with == &"lash":
		there = ground - direction*minf(LASH, way.length())
	step = (there - home).dot(direction)
	me.turn_to(ground - there, TURNED*2.0*scale)
	_low = 1.0
	if me.person != null:
		me.person.poised = true
		me.person.aim_round = Vector3.ZERO
	var wind: RefCounted = me.pose(String(cut.get("wind", "guard")))
	var meet: RefCounted = me.pose(String(cut.get("meet", "guard")))
	if me.person != null:
		wind = me.backed(wind, -1.0)
		meet = _bent(me.backed(meet, 1.0) as VoxelFightPose)
	run_up = maxf(0.0, me.feet().distance_to(there) - 0.6)/RUN_UP*1.6*scale
	me.add(0.0, me.now(), me.feet())
	var t: float = run_up + beat("draw")
	me.add(t, wind, there - direction*0.12, &"io", 0.0, me.feet().distance_to(there)*BOUND)
	t += beat("hang")
	me.hold(t)
	sets_off = t
	t += beat("strike")
	if with == &"thrown":
		released = t
		me.add(t, meet, there, &"in")
		t += maxf(0.02, there.distance_to(ground)/FLIGHT)*scale
		me.hold(t)
	else:
		me.add(t, meet, there, &"in", 1.0)
	meets = t
	freeze = stop if stop > 0.0 else beat("stop_hit")
	me.hold(meets + freeze)
	parts_at = meets + freeze
	free_at = parts_at + beat("after_hit")
	me.hold(free_at)
	me.add(free_at + maxf(beat("back"), there.distance_to(home)/(speed*0.6)), me.guard(), home, &"io", 0.0, there.distance_to(home)*0.03)
	you.add(free_at, null, you.feet())


func beat(key: String) -> float:
	return float(tempo.get(key, 0.0))*scale


func _lay_out(apart: float, drawn: bool, stop: float) -> void:
	var is_parry: bool = outcome == Outcome.PARRY
	var parried: RefCounted = _choose(is_parry)
	var meet: RefCounted = me.pose(String(cut.get("meet", "guard")))
	if is_parry:
		meet = me.pose(String(cut.get("caught" if caught else "met", cut.get("meet", "guard"))))
	meet = me.backed(meet, 1.0)
	_parried = parried
	for part: Part in [me, you]:
		if part.person != null and not part.waits:
			part.person.poised = true
	var until: float = beat("strike") + run_up
	if not drawn:
		for key: String in ["draw", "hang", "half", "pull"]:
			until += beat(key)
	met_at = theirs if you.waits else you.figure.position.move_toward(theirs, speed*maxf(0.0, until - 0.04*scale))
	apart += (met_at - theirs).dot(direction)
	# Out of the blow's line, away from the side that hand of the striker's is on.
	var steps: Array = parry.get("aside", cut.get("aside", [0.0, 0.0]) if is_parry else [0.0, 0.0])
	# (Out to the side of the hand that turns it: the other side when only the far hand is empty.)
	var leads: int = me.person.leads() if me.person != null else 0
	var far: bool = mirrored and (you.person == null or leads == you.person.leads())
	aside = side*(-float(steps[0]) if (leads == 0) != far else float(steps[0])) + direction*float(steps[1])
	there = _solve(home, met_at + aside, apart, meet, parried)
	pressed = is_parry and float(tempo.get("press", 0.0)) > 0.0 and cut.has("press")
	var steps_in: float = step
	under = met_at + aside + direction*(-0.12 if with == &"lash" else 0.14)
	over_it = there
	var leans: RefCounted = me.backed(me.pose(String(cut.get("press_caught" if caught else "press", cut.get("press", "press")))), 0.65)
	if pressed:
		over_it = _solve(home, under, apart + (under - met_at - aside).dot(direction), leans, answering("sunk", "parry_sunk"), false)
	step = steps_in
	meets = (me as BattleBeastPart).comes(self, drawn, meet) if me.person == null else _comes(apart, drawn, meet)
	freeze = 0.0
	if outcome == Outcome.HIT:
		freeze = stop if stop > 0.0 else beat("stop_hit")
	elif is_parry:
		freeze = beat("stop_parry")
	me.hold(meets + freeze)
	# What comes of it: they part, and go on to where it leaves them while the next blow is told.
	parts_at = meets + freeze + (beat("press") if pressed else 0.0)
	free_at = parts_at + beat("after_hit" if outcome == Outcome.HIT else "after_parry" if is_parry else "after_miss")
	if me.person == null:
		(me as BattleBeastPart).goes(self, leans)
	else:
		_goes(leans, meet)
	if not you.waits:
		_struck_side()


func _struck_side() -> void:
	if you.person == null:
		(you as BattleBeastPart).meets(self, _parried)
		(you as BattleBeastPart).goes_on(self)
	else:
		you.person.poised = true
		_is_met(_parried)
		_goes_on()


## The striker: drawn back, in, and the moment they meet; when that is.
func _comes(apart: float, drawn: bool, meet: VoxelFightPose) -> float:
	var striker: Person = me.person
	var wind: VoxelFightPose = _bent(me.backed(_pose(String(cut.get("wind", "guard"))), -1.0), 0.5)
	var is_hit: bool = outcome == Outcome.HIT
	var enter: float = float(arms(striker.fights_with()).get("enter", 0.0))
	if manner == CHAIN:
		enter = maxf(enter, STAYS_IN)
	if run_up > 0.0 and step > LUNGE:
		enter = maxf(enter, 1.0 - LUNGE/step)
	meet = _bent(meet)
	me.add(0.0, _now(striker), striker.position)
	var t: float = run_up
	var starts: Vector3 = home + direction*(step*enter - (DRAWN_HEAVY if heavy else DRAWN))
	if drawn and run_up > 0.0:
		me.add(t, wind, starts, &"io", 0.0, striker.position.distance_to(starts)*BOUND)
	elif not drawn:
		t += beat("draw")
		if run_up > 0.0:
			me.add(t, wind, starts, &"io", 0.0, striker.position.distance_to(starts)*BOUND)
		else:
			me.add(t, wind, striker.position.move_toward(starts, speed*t), &"draw")
		if float(tempo.get("hang", 0.0)) > 0.0:
			t += beat("hang")
			me.hold(t)
		if float(tempo.get("half", 0.0)) > 0.0:
			# 虚: half the blow, taken back, and then the blow.
			t += beat("half")
			me.add(t, VoxelFightPose.mix(wind, meet, 0.6), me.last().move_toward(home + direction*step*lerpf(0.4, 1.0, enter), speed*1.6*beat("half")), &"draw")
			t += beat("pull")
			me.add(t, wind, me.last().move_toward(home + direction*step*lerpf(0.25, 1.0, enter), speed*beat("pull")) + side*0.1)
	sets_off = t
	t += beat("strike")
	if with == &"thrown":
		# Let go at the end of the arm's swing; they meet when it gets there.
		released = t
		me.add(t, meet, there, &"in")
		me.add(t + 0.07*scale, _through(), there + direction*0.05, &"out")
		t += maxf(0.02, (apart - step - 0.5)/FLIGHT)*scale
		me.hold(t)
	else:
		me.add(t, meet, there, &"in", 1.0 if outcome == Outcome.PARRY or is_hit else 0.0)
	return t


## Out of whose way one with a long point holds it: null, or how.
func _passed() -> VoxelFightPose:
	var own: Dictionary = arms(you.person.fights_with())
	# A point is out of the way of one who gets past it: a long one of anyone's, a blade of who has little reach.
	var close: bool = me.person == null or arms(me.person.fights_with()).has("stand")
	var past: String = String(own.get("passed", own.get("passed_close", "") if close else ""))
	return guard_of(you.person) if past.is_empty() else _pose(past)


## The other: up in time to meet it, or on guard until it lands.
func _is_met(parried: VoxelFightPose) -> void:
	var struck: Person = you.person
	var t: float = meets
	var guard: VoxelFightPose = guard_of(struck)
	var passed: VoxelFightPose = _passed()
	var from: float = you.since
	you.add(from, _now(struck), struck.position)
	if struck.position.distance_to(met_at) > 0.05:
		# (Still on its way back: on at the pace it goes, not home in a frame.)
		var by_then: float = maxf(0.001, t - 0.13*scale - from)
		you.add(from + by_then, VoxelFightPose.mix(_now(struck), guard, 0.6*minf(1.0, by_then/(0.06*scale))), struck.position.move_toward(met_at, speed*by_then), &"even")
	if outcome == Outcome.PARRY:
		you.hold(t - 0.13*scale)
		you.add(maxf(from + 0.002, t - 0.02*scale), parried, met_at + aside, &"draw", 1.0)
		you.hold(t)
		you.add(t + 0.02*scale, VoxelFightPose.mix(parried, answering("sunk", "parry_sunk"), 0.35) if pressed else parried, met_at + aside + direction*0.03, &"out", 1.0)
	elif outcome == Outcome.HIT:
		var on_guard: float = from + minf(0.1*scale, (t - from)*0.6) if you.keys.size() == 1 else t - 0.04*scale
		if manner == CHAIN:
			# (Not half on guard again when the next of them lands.)
			passed = VoxelFightPose.mix(_now(struck), passed, 0.5)
		you.add(maxf(you.length() + 0.001, on_guard), passed, met_at)
		you.hold(t)
		you.add(t + 0.02*scale, VoxelFightPose.mix(passed, _pose("struck"), lerpf(0.6, 1.0, float(tempo.get("weight", 1.0)))), met_at + direction*0.04, &"out")
	else:
		you.hold(t - 0.09*scale)
		var slips: VoxelFightPose = _pose(String(cut.get("dodge", "guard")))
		you.add(t + 0.01*scale, slips if passed == guard else slips.holding_as(passed), met_at + side*_steps_aside() + direction*0.16, &"out")
	you.hold(t + maxf(freeze, 0.021*scale))


## How far aside one goes from a blow that misses it: a whole beast needs more room to pass than a blade.
func _steps_aside() -> float:
	return 0.2 if me.person != null else 0.4


## The striker past where they met.
func _through() -> VoxelFightPose:
	return _bent(me.backed(_pose(String(cut.get("through", "guard"))), 0.85))


## The striker once they have met.
func _goes(leans: VoxelFightPose, meet: VoxelFightPose) -> void:
	var own: Dictionary = arms(me.person.fights_with())
	var open: VoxelFightPose = _pose(String(own.get("open", "open")))
	var through: VoxelFightPose = _through()
	var flies: bool = with == &"thrown"
	var m: float = meets + freeze
	if pressed:
		# 角力: leaning on it, sinking under it (a lash: hauling on it, dragged by it); then thrown off.
		me.add(m + beat("press")*0.67, _bent(leans), over_it, &"io", 1.0)
		m = parts_at
		me.hold(m)
		me.tremble = Vector2(meets, m)
		var from: Vector3 = there.lerp(over_it, 0.5)
		me.add(m + 0.1*scale, _pose(String(own.get("recoil", "recoil"))), from - direction*THROWN_OFF*0.76, &"out")
		me.add(m + 0.26*scale, open, from - direction*THROWN_OFF)
	elif outcome == Outcome.HIT:
		if not flies:
			me.add(m + 0.07*scale, through, there + direction*(PAST_HIT_HEAVY if heavy else PAST_HIT), &"out")
		me.hold(free_at + (LOOKS_ON*scale if fells else 0.0))
	elif outcome == Outcome.PARRY:
		if not flies:
			me.add(m + 0.09*scale, VoxelFightPose.mix(meet, open, 0.5), there - direction*TURNED_ASIDE, &"out")
		me.hold(free_at)
	else:
		if not flies:
			me.add(m + 0.08*scale, through, there + direction*PAST_MISS, &"out")
		me.hold(free_at)
	me.add(me.length() + maxf(beat("back"), me.last().distance_to(home)/(speed*0.75)), guard_of(me.person), home)


## The other once they have met.
func _goes_on() -> void:
	var guard: VoxelFightPose = guard_of(you.person)
	var o: float = you.length()
	var back: float = beat("back")
	if pressed:
		var press: float = beat("press")
		you.add(o + press*0.67, answering("sunk", "parry_sunk"), under, &"io", 1.0)
		o += press
		you.hold(o)
		you.tremble = Vector2(meets, o)
		you.add(o + 0.09*scale, answering("throw", "throw_off"), met_at + aside*0.5 + direction*0.02, &"out")
		you.add(o + 0.27*scale, answering("after", "after_parry"), met_at)
	elif outcome == Outcome.HIT:
		var weight: float = float(tempo.get("weight", 1.0))
		you.add(o + 0.1*scale, VoxelFightPose.mix(guard, _pose("thrown_open"), weight), thrown, &"out")
		if fells:
			# (From here it goes down: VoxelPerson.limp.)
			you.add(o + 0.34*scale, _pose("buckle"), thrown + direction*0.06)
			you.hold(maxf(free_at, o + 1.0*scale))
			return
		you.add(o + (0.14 + 0.16*weight)*scale, VoxelFightPose.mix(guard, _pose("stagger"), weight), thrown + direction*0.03)
		you.hold(free_at + 0.06*scale)
	elif outcome == Outcome.PARRY:
		# (Out of the way until the other's weapon is.)
		you.hold(o + 0.03*scale)
		you.add(o + 0.12*scale, answering("after", "after_parry"), met_at + aside, &"out")
		you.hold(free_at)
	else:
		you.hold(o + 0.12*scale)
		var passed: VoxelFightPose = _passed()
		if passed != guard:
			# (Not levelled again while the other is still inside its point.)
			you.add(o + 0.24*scale, passed, met_at + side*_steps_aside())
			you.hold(free_at + back*0.5)
	you.add(you.length() + back, guard, thrown if outcome == Outcome.HIT else theirs)


## A pose of its own parry, on the hand it parried with.
func answering(key: String, otherwise: String) -> RefCounted:
	var pose: RefCounted = you.pose(String(parry.get(key, otherwise)))
	if parried_with in [&"shield", &"second"]:
		return (pose as VoxelFightPose).supported(0.0, 1.0 if key == "sunk" else 0.55 if key == "throw" else 0.2)
	return (pose as VoxelFightPose).swapped() if mirrored else pose


## `pose` bent down to one lower than its arm reaches.
func _bent(pose: VoxelFightPose, share: float = 1.0) -> VoxelFightPose:
	return pose.lowered(_low*share)


## What the two meet with; how the other stands to parry (null: it does not).
func _choose(is_parry: bool) -> RefCounted:
	with = StringName(String(cut.get("with", "blade")))
	share_on = float(cut.get("parried" if is_parry else "reach", 0.8))
	in_units = false
	var striker: Person = me.person
	var struck: Person = you.person
	var edged: bool = with in [&"blade", &"thrown"] and is_hard(striker) if striker != null else (me as BattleBeastPart).beast.is_hard()
	var parried: RefCounted = null
	if is_parry:
		parry = parry_of(struck, striker, cut) if struck != null else BattleBeastPart.parry()
		parried_with = StringName(String(parry.get("with", "blade")))
		parried = you.pose(String(parry.get("pose", "parry_mid")))
		if parried_with in [&"shield", &"second"]:
			parried = (parried as VoxelFightPose).supported(0.0, 1.0)
		rings = edged and (parried_with in [&"blade", &"second"] and is_hard(struck) if struck != null else (you as BattleBeastPart).beast.is_hard())
		if struck != null and parry.has("aside") and ((striker != null and striker.leads() != struck.leads()) or not struck.off_hand_free()):
			# Turned aside with the hand on that side, whichever hand it leads with itself (or the one with
			# nothing in it).
			mirrored = true
			parried = (parried as VoxelFightPose).swapped()
			parried_with = &"hand" if parried_with == &"off" else &"off" if parried_with == &"hand" else parried_with
		caught = striker != null and with == &"blade" and bool(parry.get("wrist", false))
		if caught:
			share_on = float(arms(striker.fights_with()).get("grabbed", 0.0))
			in_units = true
			if share_on <= 0.0:
				with = &"hand"
		elif with == &"blade":
			share_on = maxf(share_on, float(parry.get("tip", 0.0)))
	me.aim_with = with
	if striker != null:
		striker.aim_round = Vector3.ZERO
	return parried


## Where the other parries it, as it stands now, in the world.
func _parried_at() -> Vector3:
	if you.person == null:
		return (you as BattleBeastPart).beast.part_at(parried_with)
	if parried_with != &"blade":
		return you.person.limb(parried_with)[1]
	if parry.has("from"):
		return you.person.limb(&"blade", float(parry["from"]), true)[1]
	return you.person.blade_point(float(parry.get("on", ON_BLADE)))


## Where the striker is as they meet: both stood as they will be then, and its limb brought to
## where its end reaches the point (as high as it can reach).
## `first`: as they meet; else later in the same blow (how high and how far aside is settled).
func _solve(from: Vector3, other_at: Vector3, apart: float, meet: RefCounted, parried: RefCounted, first: bool = true) -> Vector3:
	me.keep()
	you.keep()
	you.try_on(parried if parried != null else you.guard(), other_at)
	meeting = _parried_at() if parried != null else you.struck_at(cut)
	if me.person == null:
		var lands: Vector3 = (me as BattleBeastPart).leaps_to(self, from, meet, parried == null)
		me.restore()
		you.restore()
		return lands
	var striker: Person = me.person
	var pose: VoxelFightPose = meet as VoxelFightPose
	me.try_on(_bent(pose), from)
	var limb: Array[Vector3] = striker.limb(with, share_on, in_units)
	var reach: float = LASH if with == &"lash" else limb[0].distance_to(limb[1])
	if first and (you.person == null or striker.saddle > 0.0) and with != &"thrown":
		_low = clampf((limb[0].y - reach*0.8 - meeting.y)/BENDS, 0.0, 1.0)
		if _low > 0.0:
			me.try_on(_bent(pose), from)
			limb = striker.limb(with, share_on, in_units)
	var hand: Vector3 = limb[0]
	if first and with != &"thrown":
		# Met where the one reaches up (or down) to: on a breast, or the parrying hands go there.
		var lift: float = clampf(meeting.y, hand.y - reach*0.8, hand.y + reach*0.8) - meeting.y
		if parried == null or you.person == null:
			meeting.y += lift
		elif not is_zero_approx(lift):
			you.hands_up = lift
			you.person.hands_up = lift
			you.person.show_pose()
			meeting = _parried_at()
	if first:
		me.aim_far = reach if with == &"blade" else -1.0
	# (A long edge comes to it by turning in the hand; an arm, or something no longer than one, by a step aside.)
	if (first and parried != null and (caught or cut.has("aside"))) or (not caught and (with in [&"hand", &"off", &"both", &"foot"] or (with == &"blade" and reach < SHORT_REACH))):
		_shift = clampf((meeting - limb[1]).dot(side), -0.3, 0.3)
	var way: Vector3 = meeting - hand - side*_shift
	var along: float = way.dot(direction)
	var across: float = way.length_squared() - along*along
	step = THROW_STEP if with == &"thrown" else along - sqrt(maxf(reach*reach - across, 0.0))
	me.restore()
	you.restore()
	var near: float = float(cut.get("near", arms(striker.fights_with()).get("near", NEAREST)))
	if caught:
		near = minf(near, NEAREST_CAUGHT)
	if striker.saddle > 0.0 or (you.person != null and you.person.saddle > 0.0):
		near = maxf(near, NEAREST_HORSE)
	# (A small one comes in closer.)
	near *= minf(1.0, (me.grown()*2.0 + you.grown())/3.0)
	# (Back from jaws that come this far out.)
	step = clampf(step, -0.2 if you.person != null else -1.0, maxf(0.0, apart - near))
	return from + direction*step + side*_shift


## `delta` on: the one struck at first (the meeting is on its blade), then the striker, its blade's
## light laid along the way it came; then what was due.
func advance(delta: float) -> void:
	var before: float = me.at
	me.at += delta
	you.at += delta
	you.show(you.at, Vector3.INF)
	if outcome == Outcome.PARRY and not you.gone and not you.waits and you.here():
		if me.at < parts_at:
			meeting = _parried_at()
			if with == &"lash" and me.here() and you.person != null:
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


## `what` is called at `when`.
func then(when: float, what: Callable) -> void:
	var index: int = events.size()
	while index > 0 and float(events[index - 1][0]) > when:
		index -= 1
	events.insert(index, [when, what])


func part_of(id: StringName) -> Part:
	return me if me.id == id else you if you.id == id else null


## Whether nothing of it is still to be seen or to happen.
func over() -> bool:
	return events.is_empty() and me.over() and you.over()
