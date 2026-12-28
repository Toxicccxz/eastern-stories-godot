class_name BattleBeastPart
extends BattleDuelTake.Part

## 打斗动作 (DECISIONS「打斗动作」): a beast's side of an exchange (BattleDuelTake). It crouches and leaps so
## that its jaws (or its paw, a hind foot, its beak) are on the point the two meet in as they meet; struck, it
## is thrown back; it catches a blow it stops in its jaws. What it does by the move's own text, and the poses,
## are data/common/fight_poses.json's `beasts`, for every shape alike (VoxelBeast). Presentation only.

## It comes down this far short of (or past) where it struck, and goes over this high for each unit it leaps.
const FALLS_BACK: float = 0.3
const GOES_PAST: float = 0.45
const ARC: float = 0.16
## It passes on the side the other did not go to.
const PASSES: float = 0.2

var beast: VoxelBeast
## What of it is brought to the point.
var with: StringName = &"jaws"


static func _beasts() -> Dictionary:
	return VoxelFightPose.data().get("beasts", {})


## How a beast stops a blow.
static func parry() -> Dictionary:
	return _beasts().get("parry", {})


func take_up(p_figure: Node3D, seconds: float) -> void:
	figure = p_figure
	beast = p_figure as VoxelBeast
	since = at
	var pose_now: VoxelBeastPose = now()
	bent = Vector2(beast.rotation.x - _pitched(pose_now), 0.0)
	tall = beast.scale.y/(beast.size()*(1.0 - pose_now.sunk))
	upright = 0.0 if bent.is_zero_approx() and is_equal_approx(tall, 1.0) else maxf(seconds, 0.001)
	beast.rotation.y -= pose_now.turn


func guard() -> RefCounted:
	return VoxelBeastPose.named(&"rest")


func now() -> RefCounted:
	return beast.fight if beast.fight != null else VoxelBeastPose.named(&"rest")


## What it does, by the move's own text (`contains`), else its plain blow. One that cannot get its jaws up to a
## breast is stopped low.
func cut(_template: StringName, words: String) -> Dictionary:
	var cuts: Dictionary = _beasts().get("cuts", {})
	var named: String = "plain"
	for word: Array in _beasts().get("contains", []):
		if words.contains(String(word[0])):
			named = String(word[1])
			break
	var own: Dictionary = cuts.get(named, {})
	if beast.part_at(StringName(String(own.get("with", "jaws")))).y - beast.global_position.y + beast.leaps() < 0.8:
		own = own.merged({"as": "foot"}, true)
	return own


## (A leap takes longer than a blade does to come round.)
func tempo(template: StringName, manner: StringName) -> Dictionary:
	var own: Dictionary = super(template, manner)
	return own.merged({"strike": float(own.get("strike", 0.0))*float(_beasts().get("leap", 1.0))}, true)


func struck_at(by: Dictionary) -> Vector3:
	return beast.part_at(&"crown" if String(by.get("height", "mid")) == "high" else &"breast")


func grown() -> float:
	return 1.0


func keep() -> void:
	_kept = [beast.transform, beast.fight]


func try_on(p_pose: RefCounted, where: Vector3) -> void:
	beast.rotation = Vector3(0.0, turns.y, beast.rotation.z)
	_stand(p_pose as VoxelBeastPose, where)


func restore() -> void:
	beast.transform = _kept[0]
	beast.show_fight(_kept[1])


func let_go() -> void:
	gone = true
	if is_instance_valid(beast):
		beast.leave_fight(0.2)


## How far its nose is down in `p_pose` (one that lies along the ground, or flies, stays level).
func _pitched(p_pose: VoxelBeastPose) -> float:
	return p_pose.pitch if beast.stands_on() > 0.0 else 0.0


## In `p_pose` at `where`: turned about the feet that stay on the ground.
func _stand(p_pose: VoxelBeastPose, where: Vector3) -> void:
	var pitched: float = _pitched(p_pose)
	beast.show_fight(p_pose)
	beast.rotation.x = pitched
	beast.scale.y = beast.size()*(1.0 - p_pose.sunk)
	beast.position = where + Vector3(0, absf(sin(pitched))*beast.stands_on(), 0)


func _be(from: Array, to: Array, share: float, where: Vector3, when: float, meeting: Vector3) -> void:
	var p_pose: VoxelBeastPose = VoxelBeastPose.mix(from[1], to[1], share)
	beast.rotation.y += p_pose.turn
	_stand(p_pose, where)
	if upright > 0.0:
		var left: float = 1.0 - smoothstep(0.0, upright, when - since)
		beast.rotation.x += bent.x*left
		beast.scale.y *= lerpf(1.0, tall, left)
	if when > tremble.x and when < tremble.y:
		beast.position += beast.basis.x.normalized()*(0.014 if int(when*36.0) % 2 == 0 else -0.014)
	var aim: float = lerpf(from[4], to[4], share)
	if aim > 0.0 and meeting.is_finite():
		beast.position += (meeting - beast.part_at(with))*aim
		# (What stays on the ground stays there.)
		beast.show_fight(p_pose)


func _leap(when: float, p_pose: RefCounted, where: Vector3, how: StringName, aim: float = 0.0) -> void:
	add(when, p_pose, where, how, aim, Vector2(where.x - last().x, where.z - last().z).length()*ARC)


## Where it is with its jaws on the point the two meet in (`take`.meeting: on a body, as high as it gets).
func leaps_to(take: BattleDuelTake, from: Vector3, meet: RefCounted, on_body: bool) -> Vector3:
	with = take.with
	beast.rotation = Vector3(0.0, turns.y + (meet as VoxelBeastPose).turn, beast.rotation.z)
	_stand(meet as VoxelBeastPose, from)
	var tip: Vector3 = beast.part_at(with)
	var rise: float = clampf(take.meeting.y - tip.y, -beast.drops(), beast.leaps())
	if on_body:
		take.meeting.y = tip.y + rise
	var way: Vector3 = take.meeting - tip
	take.step = way.dot(take.direction)
	return from + Vector3(way.x, rise, way.z)


## As the striker: gathered, up, and on the point; when that is.
func comes(take: BattleDuelTake, drawn: bool, meet: RefCounted) -> float:
	var wind: RefCounted = pose(String(take.cut.get("wind", "rest")))
	add(0.0, now(), feet())
	var t: float = take.run_up
	var enter: float = maxf(0.0, 1.0 - 1.9/maxf(take.step, 0.01))
	var starts: Vector3 = take.home + take.direction*(take.step*enter - 0.1)
	if drawn and take.run_up > 0.0:
		_leap(t, wind, starts, &"io")
	elif not drawn:
		t += take.beat("draw")
		if take.run_up > 0.0:
			_leap(t, wind, starts, &"io")
		else:
			add(t, wind, last().move_toward(starts, take.speed*t), &"draw")
		t += take.beat("hang")
		hold(t)
		if float(take.tempo.get("half", 0.0)) > 0.0:
			# 虚: a start at the other, and back.
			t += take.beat("half")
			_leap(t, VoxelBeastPose.mix(wind, meet, 0.5), last() + take.direction*0.4, &"draw")
			t += take.beat("pull")
			_leap(t, wind, last() - take.direction*0.3 + take.side*0.15, &"io")
	take.sets_off = t
	var strike: float = take.beat("strike")
	var lands: Vector3 = take.there
	if take.outcome == BattleDuelTake.Outcome.DODGE:
		lands -= take.side*PASSES
	# Open-mouthed on its way; shut on it as they meet.
	_leap(t + strike*0.6, pose(String(take.cut.get("leap", take.cut.get("meet", "rest")))), last().lerp(lands, 0.55), &"even")
	add(t + strike, meet, lands, &"even", 0.0 if take.outcome == BattleDuelTake.Outcome.DODGE else 1.0)
	return t + strike


func goes(take: BattleDuelTake, leans: RefCounted) -> void:
	var scale: float = take.scale
	var m: float = take.meets + take.freeze
	var from := Vector3(take.there.x, 0.0, take.there.z)
	match take.outcome:
		BattleDuelTake.Outcome.HIT:
			_leap(m + 0.13*scale, pose(String(take.cut.get("through", "rest"))), from - take.direction*FALLS_BACK, &"out")
		BattleDuelTake.Outcome.PARRY:
			if take.pressed:
				add(m + take.beat("press")*0.67, leans, take.over_it, &"io", 1.0)
				m = take.parts_at
				hold(m)
				tremble = Vector2(take.meets, m)
			# (One that kicked is turned about: it stays so until it is on its way back.)
			var kicked: bool = with == &"hoof"
			_leap(m + 0.14*scale, pose(String(take.cut["through"]) if kicked else "thrown"), from - take.direction*(0.75 if take.pressed else 0.5), &"out")
			add(m + 0.26*scale, keys.back()[1] if kicked else pose("stagger"), last() - take.direction*0.05)
		_:
			_leap(m + 0.14*scale, pose(String(take.cut.get("through", "rest"))), from - take.side*PASSES + take.direction*GOES_PAST, &"out")
	hold(take.free_at)
	_leap(length() + maxf(take.beat("back"), last().distance_to(take.home)/(take.speed*0.75)), guard(), take.home, &"io")


## As the one struck at: its jaws there in time, or on its feet until it lands.
func meets(take: BattleDuelTake, parried: RefCounted) -> void:
	var scale: float = take.scale
	var t: float = take.meets
	add(since, now(), feet())
	if last().distance_to(take.met_at) > 0.05:
		var by_then: float = maxf(0.001, t - 0.13*scale - since)
		add(since + by_then, VoxelBeastPose.mix(now(), guard(), 0.6), last().move_toward(take.met_at, take.speed*by_then), &"even")
	match take.outcome:
		BattleDuelTake.Outcome.PARRY:
			hold(t - 0.13*scale)
			add(maxf(since + 0.002, t - 0.02*scale), parried, take.met_at + take.aside, &"draw")
			hold(t)
			add(t + 0.02*scale, parried, take.met_at + take.aside + take.direction*0.03, &"out")
		BattleDuelTake.Outcome.HIT:
			add(maxf(length() + 0.001, since + minf(0.1*scale, (t - since)*0.6) if keys.size() == 1 else t - 0.04*scale), guard(), take.met_at)
			hold(t)
			add(t + 0.02*scale, pose("struck"), take.met_at + take.direction*0.05, &"out")
		_:
			hold(t - 0.11*scale)
			_leap(t + 0.02*scale, pose("hop"), take.met_at + take.side*0.5 + take.direction*0.2, &"out")
	hold(t + maxf(take.freeze, 0.021*scale))


func goes_on(take: BattleDuelTake) -> void:
	var scale: float = take.scale
	var o: float = length()
	match take.outcome:
		BattleDuelTake.Outcome.HIT:
			_leap(o + 0.13*scale, pose("thrown"), take.thrown + take.direction*0.1, &"out")
			add(o + 0.27*scale, pose("stagger"), take.thrown + take.direction*0.12)
			hold(take.free_at + 0.06*scale)
			if take.fells:
				# (It rolls over from there: the view's.)
				hold(o + 1.0*scale)
				return
		BattleDuelTake.Outcome.PARRY:
			if take.pressed:
				var press: float = take.beat("press")
				add(o + press*0.67, take.answering("sunk", "stagger"), take.under, &"io")
				o += press
				hold(o)
				tremble = Vector2(take.meets, o)
			add(o + 0.12*scale, take.answering("after", "stagger"), take.met_at + take.direction*0.1, &"out")
			hold(take.free_at)
		_:
			hold(o + 0.12*scale)
	_leap(length() + take.beat("back"), guard(), take.thrown if take.outcome == BattleDuelTake.Outcome.HIT else take.theirs, &"io")


## Where it is now, however its nose is turned (_stand() puts it higher by that).
func feet() -> Vector3:
	return beast.position - Vector3(0, absf(sin(_pitched(now())))*beast.stands_on(), 0)
