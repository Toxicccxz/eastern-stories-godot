class_name BattleSceneShow
extends Node

## 战斗拍数 C (DECISIONS「战斗拍数 C」): the fight shown in the scene — the fighters' voxel
## figures (WorldVoxelView.actors) lunge, crouch, lean, recoil, flash and leave dust and
## afterimages as the battle strip tells each line, the frame the cards play it
## (BattlePresentationController._show_line()). Four things and no more (纪要 §九):
## - the hit-stop: a freeze with a 2 px shake, only on a 重 that lands, a special's blow
##   and a felling blow;
## - the step: the attacker slides toward the target (快 short, 重 long), the one hit falls
##   back half a step to one by the ring's verdict (克 farther, 被克 barely), everyone eases
##   back to where they stand between rounds; 柳家拳's close is the two standing nearer;
## - the lean, about 10°: forward in a windup, back when hit;
## - the flash: one frame of white on the one hit (gold for 克, dim red for 被克), a puff of
##   dust where feet land.
## Templates by tag: 快 a short dash leaving a fading ghost; 重 a crouch (0.92 tall) held
## half a beat, then the lunge, the freeze and the shake; 虚 a dash stopped half way, the
## ghost left where it started, the body sliding aside; 守 a sink, and on a parry an arc of
## light with sparks before the chest. The camera moves twice: a little nearer as the fight
## begins, nearer again on its last blow (WorldVoxelView.set_zoom()).
## Presentation only: it moves each figure's model (the child of the view's actor node,
## whose own position the view sets from the 2D body every frame — or, in a fight, from its place
## round the fight's middle, WorldVoxelView.place_actor()), never the 2D body, a
## rule, a draw or a saved value. Every duration is pacing.json's feel, 0 = that piece is
## not shown; all scale with the 战斗速度 (BattlePace) and the 自动 pace the strip uses.
## 战斗拍数 E (DECISIONS「战斗拍数 E · 重招」): a 重 is two beats and looks it — a longer crouch
## with the 气 gathering into the figure (motes drawn in, a warm glow), then a freeze HEAVY_STOP
## times longer, the one hit thrown HEAVY_KNOCK times farther in a bigger burst of dust; a 快 is
## quicker and sharper. A 重 that lands throws the one hit off balance (失衡: they reel side to
## side in a dull red), one dodged or parried leaves its striker open (露空: a stumble forward
## in a cold flash).
## 战斗肢体 (DECISIONS「战斗肢体」): the figures fight with their limbs. Everyone in the fight
## stands on guard with its weapon in its hand (settle(): the weapon's skill from the projection;
## VoxelPerson.take_guard()); a blow swings the arm by the weapon's motion (battle_stage.json
## moves.weapons, the one the move's name over the head drops in by; a 重 with a sword, a sabre
## or a staff is the two-handed blow from overhead): wound up as the line is told, through as
## the step lands, held over the hit-stop, back on guard; the one struck at is thrown open by a
## hit, leans out of a miss, or brings its weapon across for a parry. A beast (the view marks its
## model `pounce`) leaps at its target instead of sliding. The figures stand down as the fight ends.
## The rules fell a fighter as its round is worked out and the blow that did it is told later:
## the figure stands until then (WorldVoxelView.hold_fall(); with the feel's fall_ms 0 nothing is
## held) and falls as that blow lands (`fatal`), or once the lines are all told (lines_told()).

## 战斗特效 (DECISIONS「战斗特效」): what a blow leaves in the scene (battle_stage.json `impact`).
## A swung weapon leaves its light (BattleSwingTrail, along VoxelPerson.strike_edge(), coloured
## by the wound; a bare hand leaves none); something thrown flies to the one struck at (on past
## a dodge, up off a parry); chips fly off the one hit, the colours of its coat (dark ones among
## them in a 死斗, `blood_chips`); the ground answers — a ripple goes out from the ring under a
## 重, a special's blow and a felling blow, the ring is lit at a special's opening and a felling
## blow (BattleArena.ripple(), flare()); a beast leaps all the way to the one it strikes at.

## 战斗绝招 (DECISIONS「战斗绝招」): each school has its colour (battle_stage.json `schools`, by
## the skill a fighter has enabled for what is in its hand; settle() takes it from the
## projection). The 气 a figure gathers before a 重 is its school's; as a special opens
## (special_gather(): the controller holds the lines meanwhile) the figure gathers in a light of
## that colour, the ring on the ground is lit and the camera pushes in a little; a special's blows leave their
## light in that colour, and each that lands leaves the school's figure round the one struck
## (BattleSchoolMotifs).

## 打斗动作 (DECISIONS「打斗动作」): people on foot, whatever they fight with (fight_poses.json `arms`; bare
## hands too), stand on that weapon's own guard with bent elbows and knees, and an ordinary blow between two of
## them, or a beast and anyone, is one exchange of both on one clock (BattleDuelTake), from which everything it
## leaves in the scene comes. Each pair has its own: in a crowd they go on side by side (holding_lines()), the
## player's whole, those between others short. Specials and arts still go by the older motions, over the new
## guard; so does one on a horse.
## The sounds of a blow are heard as it lands (at_landing()), in every fight.

const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
## Steps, in voxel units (a figure is about 1.8 tall).
const STEP_QUICK: float = 0.35
const STEP_HEAVY: float = 0.6
const STEP_FEINT: float = 0.5
const STEP_PLAIN: float = 0.42
const STEP_SPECIAL: float = 0.3
## The one hit falls back this far by the ring's verdict (1 克, 0 相持, -1 被克), never
## farther than KNOCKBACK_CAP from where it stands.
const KNOCKBACK: Dictionary[int, float] = {1: 0.5, 0: 0.3, -1: 0.15}
const KNOCKBACK_CAP: float = 1.0
## 战斗拍数 E: a 重's freeze and throw against an ordinary blow's; a 快's lunge as a part of the step.
const HEAVY_STOP: float = 1.8
const HEAVY_KNOCK: float = 1.7
const QUICK_LUNGE: float = 0.5
## 失衡's reel (radians, side to side) and 露空's stumble (forward, voxel units).
const REEL: float = 14.0 * PI / 180.0
const STUMBLE: float = 0.18
const DODGE_SIDE: float = 0.25
const PARRY_BACK: float = 0.1
const FEINT_SIDE: float = 0.2
## Standing close (柳家拳): this much nearer the target.
const CLOSE_STANCE: float = 0.3
## The crouch and the sink: never squashed past 10 %.
const CROUCH: float = 0.92
const SINK: float = 0.95
const LEAN: float = 10.0 * PI / 180.0
const SHAKE: float = 0.04
## The flashes: white for a hit, gold for 克, dim red for 被克, gold for a beat won.
const FLASH_HIT: Color = Color(1.0, 1.0, 1.0, 0.75)
const FLASH_COUNTER: Color = Color(1.0, 0.86, 0.45, 0.9)
const FLASH_COUNTERED: Color = Color(0.5, 0.18, 0.16, 0.55)
const FLASH_EARNED: Color = Color(1.0, 0.84, 0.4, 0.8)
const FLASH_SPECIAL: Color = Color(1.0, 0.9, 0.6, 0.6)
## 战斗拍数 E: the 气 gathering before a 重, 失衡's dull red, 露空's cold flash.
const FLASH_CHARGE: Color = Color(1.0, 0.7, 0.32, 0.3)
const CHARGE_MOTE: Color = Color("ffcf6a")
const FLASH_STAGGER: Color = Color(0.62, 0.16, 0.12, 0.6)
const FLASH_EXPOSED: Color = Color(0.62, 0.78, 0.95, 0.55)
const GHOST: Color = Color(0.78, 0.86, 0.95, 0.35)
const DUST: Color = Color("b8a080")
const SPARK: Color = Color("ffe9a0")
const ARC: Color = Color(0.95, 0.9, 0.7, 0.8)
## The camera: a little nearer as the fight begins, nearer on its last blow. 战斗演出 B: when
## the fight's opening stages the camera (BattleStageOpening), the begin leaves it to that, and
## the last blow pushes FINAL_PUSH nearer than wherever the opening left it (never farther out
## than ZOOM_FINAL).
const ZOOM_OPEN: float = 0.9
const ZOOM_FINAL: float = 0.8
const FINAL_PUSH: float = 0.05
## 战斗肢体: how far a blow's swing goes by its template (a feint and a guarded blow stop short)
## and how much farther than the plain one its pose reaches (a 重 more, a 快 less); where a feint
## draws back to; a beast's leap as a share of the model's `pounce` height.
const SWING_REACH: Dictionary[StringName, float] = {&"feint": 0.55, &"guard": 0.6}
const SWING_POWER: Dictionary[StringName, float] = {&"heavy": 1.15, &"quick": 0.9}
const FEINT_DRAW: float = -0.25
const HEAVY_POUNCE: float = 1.5
const POUNCE_PITCH: float = 0.28
## The templates, by tag (play_line() reports which played, for the suites).
const TEMPLATE_QUICK: StringName = &"quick"
const TEMPLATE_HEAVY: StringName = &"heavy"
const TEMPLATE_FEINT: StringName = &"feint"
const TEMPLATE_GUARD: StringName = &"guard"
const TEMPLATE_PLAIN: StringName = &"plain"

## 战斗观感 B: a blow landed with weight on `line`'s target (`power` by what landed: battle_stage.json
## impact.burst.powers; `fatal` a felling blow) — the panel draws its burst over the scene.
signal impact(line: BattleNarrationLine, power: float, fatal: bool)
## Ordinary hits, dodges and parries at the moving figure, including fighters off the side panels.
signal contact(line: BattleNarrationLine, at: Vector2, direction: Vector2, seconds: float)
var view: WorldVoxelView
## The strip's pace over the feel's seconds (1: 手动; the 快 share under 自动).
var pace: float = 1.0
## Where each figure stands, off the body's point (XZ): nearer its target when close.
var _rest: Dictionary[StringName, Vector3] = {}
## What each figure was knocked back by this round (cleared between rounds).
var _knock: Dictionary[StringName, Vector3] = {}
var _tweens: Dictionary[StringName, Tween] = {}
## 战斗拍数 E: 失衡's reel and 露空's stumble, apart from the blow's own show (rotation:z, a lean).
var _side_tweens: Dictionary[StringName, Tween] = {}
var _wound_up: Dictionary[StringName, bool] = {}
## 战斗肢体: who stands on guard and with what (the weapon's skill, "" bare-handed), and each
## figure's limbs in a blow or an answer (apart from its step: easing home does not stop them).
var _guards: Dictionary[StringName, String] = {}
## 战斗绝招: each fighter's school (the skill; &"" none), and whether the camera is pushed in for
## a special now.
var _schools: Dictionary[StringName, StringName] = {}
## Each new special opens a fresh chance for one close-up, on its first hit.
var _special_hits: Dictionary[StringName, bool] = {}
var _pushed: bool = false
## 战斗观感 B: whether the camera is punched in for a blow now (both are the view's nudge: a share
## on top of wherever the fight's frame holds it).
var _punch_power: float = 0.0
var _punch_tween: Tween
var _rush_tweens: Array[Tween] = []
## A special or a felling blow slows this show for a moment — the pace every tween of it runs at now,
## the tweens made (those still running), and the one tween that keeps real time to end it.
var _slow: float = 1.0
var _made: Array[Tween] = []
var _slow_tween: Tween
var _blow_fatal: bool = false
var _push_tween: Tween
## 战斗特效: a chip is in the air this many times the dust's time.
const CHIP_FLIGHT: float = 1.4
## 战斗特效: how many dark chips fly with the others off one hit (the controller sets it by the
## fight's look; 0 none), the fight's base (the controller hands it over; null: none laid), and
## the blow being shown now: the colour of its light, whom it is struck at and how it ended
## (_swing() binds them into the blow's own show as it is laid out).
var blood_chips: int = 0
var stage: BattleArena
var _blow_colour: Color = Color.WHITE
var _blow_target: StringName = &""
var _blow_outcome: int = -1
## Whose fall the show has let go already this fight (its felling blow was told), and the falls
## still waiting on their blow to land.
var _felled: Dictionary[StringName, bool] = {}
var _fall_tweens: Array[Tween] = []
## Whose felling blow is told and has yet to land: they stand until it does.
var _falling: Dictionary[StringName, bool] = {}
var _limb_tweens: Dictionary[StringName, Tween] = {}
## Figures to ease home once the show they are in ends (the round ended on their blow).
var _go_home: Dictionary[StringName, bool] = {}
var _effects: Array[Node3D] = []
## 战斗运功: the waits before one an art reaches flinches (its own tweens: the reel and the lurch
## keep theirs).
var _art_tweens: Array[Tween] = []
## The next blow can interrupt the same fighter's step before contact in a crowded round.
## Keep the short waits separate so each result can still be seen.
var _contact_tweens: Array[Tween] = []
var _effect_tweens: Dictionary[Node3D, Tween] = {}
var _earned_shown: bool = false
var _final_zoomed: bool = false
var _dust_rng := RandomNumberGenerator.new()
## What played, as [actor_id, template, outcome] (tests, kits), newest last.
var played: Array[Array] = []
## How many times the camera moved this fight (tests: twice at most).
var zoom_moves: int = 0


## 打斗动作: whether the fight is two people's alone now, both such as the exchanges know.
var _duel: bool = false
## How much nearer to the other each stands than its place in the formation (_nearer()).
var _near: Dictionary[StringName, Vector3] = {}
## The exchanges on now, oldest first; those winding up a 重 alone.
var _takes: Array[BattleDuelTake] = []
var _solos: Dictionary[StringName, BattleDuelTake.Part] = {}
## The exchange whose meeting is being told now.
var _meeting: BattleDuelTake
## In a crowd one struck may strike back this long after the two came apart.
const ANSWERS_AFTER: float = 0.05
## What waits for a blow to land: [which blow (_told), what to call].
var _on_landing: Array[Array] = []
## The blows told that have yet to land: which, and whom each is for. How many were told.
var _due: Dictionary[int, StringName] = {}
var _told: int = 0


func _ready() -> void:
	_dust_rng.seed = 7
	set_process(false)


## (Off the map in the middle of an exchange: what it still had to do holds on to it.)
func _exit_tree() -> void:
	_due.clear()
	_on_landing.clear()
	_drop_all()


func _process(delta: float) -> void:
	delta *= _slow
	for id: StringName in _solos.keys():
		var solo: BattleDuelTake.Part = _solos[id]
		solo.at += delta
		solo.show(solo.at, Vector3.INF)
		if solo.over():
			# (Held as it is until its blow is told.)
			_solos.erase(id)
	for take: BattleDuelTake in _takes.duplicate():
		if take.you.waits and take.me.at + delta >= take.joins and take.you.here():
			_stop(take.you.id)
			_still(take.you.id)
			take.join()
			view.led[take.you.id] = true
		take.advance(delta)
		for part: BattleDuelTake.Part in [take.me, take.you]:
			if not part.gone and part.over():
				_part_done(part)
		if take.over():
			_takes.erase(take)
	if _takes.is_empty() and _solos.is_empty():
		set_process(false)


## `part` has come to its end: its figure stands on guard again, and eases home if it was asked to.
func _part_done(part: BattleDuelTake.Part) -> void:
	part.let_go()
	_on_guard(part.figure)
	_unlead(part.id)
	_done(part.id)


## `figure` to the guard this fight is fought from: its weapon's own, or (one the exchanges do not know) the older
## one. (It may be gone from the map by then; a beast stands as it always does.)
func _on_guard(figure: Variant) -> void:
	if not is_instance_valid(figure) or not figure is Person:
		return
	var person: Person = figure
	var seconds: float = _seconds(_feel().scene_return_seconds)
	if _exchanges(person):
		person.hold_pose(BattleDuelTake.guard_of(person), seconds)
	else:
		person.leave_pose(seconds)


## Whether `figure` fights by exchanges (with the feel off nobody does).
func _exchanges(figure: Node3D) -> bool:
	return BattleDuelTake.fights(figure) and _seconds(_feel().scene_step_seconds) > 0.0


## `id`'s part in an exchange (or its windup) stops where it is: something else moves it from here.
func _let_go(id: StringName) -> void:
	var parts: Array[BattleDuelTake.Part] = []
	if _solos.has(id):
		parts.append(_solos[id])
		_solos.erase(id)
	for take: BattleDuelTake in _takes:
		var part: BattleDuelTake.Part = take.part_of(id)
		if part != null and not part.gone and not part.waits:
			parts.append(part)
	for part: BattleDuelTake.Part in parts:
		part.let_go()
		_on_guard(part.figure)
	for take: BattleDuelTake in _takes.duplicate():
		# (Its own blow stopped before it landed: the other stands ready for nothing.)
		if take.me.gone and (take.you.gone or take.you.waits or take.me.at < take.meets):
			_drop(take)
	var beast: VoxelBeast = _model(id) as VoxelBeast
	if beast != null:
		beast.leave_fight(0.2)
	_unlead(id)


## The view turns `id`'s figure again.
func _unlead(id: StringName) -> void:
	if view != null and is_instance_valid(view):
		view.led.erase(id)


## Whether `id`'s figure is in an exchange, or winding up for one, now.
func _in_take(id: StringName) -> bool:
	if _solos.has(id):
		return true
	for take: BattleDuelTake in _takes:
		var part: BattleDuelTake.Part = take.part_of(id)
		if part != null and not part.over() and not part.waits:
			return true
	return false


## Whether more than two are in the fight (blows of different ones are told at once).
func crowded() -> bool:
	return not _duel


## Whether an exchange is on now.
func exchanging() -> bool:
	return not _takes.is_empty()


## Whether the next line has to wait for an exchange on now. Two alone: a blow until both have shown what came of
## the last, what a 重 left behind until the two come apart. In a crowd only for those it is about: its striker's
## own last blow is over, and by the time it lands the one struck at has met what came before. `mine`: as
## play_line() has it.
func holding_lines(next: BattleNarrationLine, mine: bool = true) -> bool:
	if _takes.is_empty():
		return false
	var lead: float = 0.0 if _duel or not next.has_blow else maxf(0.0, _lands_in(next, mine) - BattleDuelTake.READY*_scale())
	for take: BattleDuelTake in _takes:
		if take.me.at < _held_until(take, next, lead):
			return true
	return false


## How long the blow of `next` will take to land (0: it is no exchange).
func _lands_in(next: BattleNarrationLine, mine: bool) -> float:
	var me: Node3D = _model(next.actor_id)
	var you: Node3D = _model(next.target_id)
	if next.in_special or me == null or you == null or not _exchanges(me) or not _exchanges(you):
		return 0.0
	var way: Vector3 = _between(next.actor_id, me, next.target_id, you)
	return BattleDuelTake.lands_in(me, template_of(next.tag), next.way, not mine, _wound_up.has(next.actor_id), BattleDuelTake.run_for(me.position - _stand(next.actor_id), way.normalized(), way.length()), _scale())


## The show's pace against the one the exchanges are written for.
func _scale() -> float:
	return _seconds(_feel().scene_step_seconds)/BattleDuelTake.STEP_SECONDS


## From where `id` stands to where `other` does (each may be on its way back from a blow), along the ground.
func _between(id: StringName, me: Node3D, other: StringName, you: Node3D) -> Vector3:
	var way: Vector3 = (you.global_position - you.position + _stand(other)) - (me.global_position - me.position + _stand(id))
	return Vector3(way.x, 0.0, way.z)


func _held_until(take: BattleDuelTake, next: BattleNarrationLine, lead: float) -> float:
	if _duel:
		return take.free_at if next.has_blow else take.parts_at
	if next.cue == BattleNarrationLine.CUE_STAGGER or next.cue == BattleNarrationLine.CUE_EXPOSED:
		return take.parts_at if take.heavy and take.part_of(next.actor_id) != null else 0.0
	if not next.has_blow and not next.is_special and next.art.is_empty():
		return 0.0
	if take.me.id == next.actor_id:
		return take.free_at
	if take.you.id == next.actor_id:
		return take.parts_at + ANSWERS_AFTER
	# (A spell has its aim, not a blow's target.)
	return take.parts_at - lead if take.part_of(next.target_id if next.has_blow else next.art_target) != null else 0.0


## Whether what `line` tells of (失衡, 露空) is seen now: its blow's exchange is still on, and the two have
## come apart.
func aftermath_due(line: BattleNarrationLine) -> bool:
	for take: BattleDuelTake in _takes:
		if not take.heavy or take.me.at < take.parts_at:
			continue
		if line.cue == BattleNarrationLine.CUE_EXPOSED and line.actor_id == take.me.id:
			return true
		if line.cue == BattleNarrationLine.CUE_STAGGER and line.actor_id == take.you.id:
			return true
	return false


## `then` as the blow told last lands (at once when it has, or when nothing moves).
func at_landing(then: Callable) -> void:
	if _due.has(_told):
		_on_landing.append([_told, then])
	else:
		then.call()


## Whether a blow told has yet to land.
func on_its_way() -> bool:
	return not _due.is_empty()


## Whom the blows on their way are for.
func landing_on() -> Array[StringName]:
	return _due.values()


## The end is skipped: what still waits for its blow happens now.
func land_now() -> void:
	for told: int in _due.keys():
		_landed(told)


## The blow `told` lands: what waited for it.
func _landed(told: int) -> void:
	_due.erase(told)
	var due: Array[Array] = _on_landing.filter(func(waiting: Array) -> bool: return waiting[0] == told)
	_on_landing = _on_landing.filter(func(waiting: Array) -> bool: return waiting[0] != told)
	for waiting: Array in due:
		(waiting[1] as Callable).call()


## The exchange `id` is struck at in: the one whose meeting is being told, or the last one on.
func _struck_in(id: StringName) -> BattleDuelTake:
	if _meeting != null and _meeting.you.id == id:
		return _meeting
	for index: int in range(_takes.size() - 1, -1, -1):
		if _takes[index].you.id == id and not _takes[index].you.over():
			return _takes[index]
	return null


## Where the blow told last lands on `id`, for what is drawn over it (its chest when no exchange is on).
func blow_point(id: StringName) -> Vector3:
	var take: BattleDuelTake = _struck_in(id)
	return take.meeting if take != null and take.meeting.is_finite() else contact_point(id)


## Whether `id` is the one struck at in an exchange on now.
func crossed(id: StringName) -> bool:
	return _struck_in(id) != null


## `line`'s blow as one take of both; how long until it lands. The effects are the show's own, each
## called at its moment of the one clock.
## (`brief`: one between others in a crowd: no gathering, no afterimage, no stop.)
func _play_take(line: BattleNarrationLine, me: Node3D, you: Node3D, direction: Vector3, apart: float, template: StringName, stop: float, fatal: bool, brief: bool) -> float:
	var scale: float = _scale()
	var hit: bool = line.outcome == CombatAttackResult.Outcome.HIT
	var heavy: bool = template == TEMPLATE_HEAVY
	var home: Vector3 = _stand(line.actor_id)
	var theirs: Vector3 = _stand(line.target_id)
	# From stand to stand: the one struck at may still be on its way back from its own blow.
	var between: Vector3 = _between(line.actor_id, me, line.target_id, you)
	if between.length() > 0.01:
		apart = between.length()
		direction = between / apart
	if hit:
		var knocked: Vector3 = _knock.get(line.target_id, Vector3.ZERO) + direction * KNOCKBACK.get(line.ring, KNOCKBACK[0]) * (HEAVY_KNOCK if heavy else 1.0)
		_knock[line.target_id] = knocked.limit_length(KNOCKBACK_CAP)
	var wound: bool = _wound_up.get(line.actor_id, false)
	_wound_up.erase(line.actor_id)
	# (In a crowd the one struck at may have an earlier blow to meet yet: it is in this one from then on.)
	var busy: float = 0.0
	if not _duel:
		for earlier: BattleDuelTake in _takes:
			if earlier.part_of(line.target_id) != null and earlier.part_of(line.actor_id) == null:
				busy = maxf(busy, earlier.parts_at - earlier.me.at)
	for id: StringName in [line.actor_id] if busy > 0.0 else [line.actor_id, line.target_id]:
		_stop(id)
		_still(id)
	var take: BattleDuelTake = BattleDuelTake.of(me, you, home, theirs, _stand(line.target_id), direction, apart, template, line.way, line.outcome, wound, scale, stop, not _duel, brief, busy)
	take.me.id = line.actor_id
	take.you.id = line.target_id
	take.told = _told + 1
	_takes.append(take)
	for part: BattleDuelTake.Part in [take.me, take.you]:
		if part.turned_by > 0.0 and not part.waits:
			view.led[part.id] = true
	if heavy and not wound and not brief:
		_charge(me, take.sets_off, _colour_of(line.actor_id, CHARGE_MOTE))
		_gather(line.actor_id, me, take.sets_off)
	take.then(take.sets_off, _take_sets_off.bind(line, me, take, heavy))
	if take.released >= 0.0:
		take.then(take.released, _take_throws.bind(line, me, take, take.meeting))
	take.then(take.meets, _tell_meeting.bind(line, you, direction, take, stop, fatal))
	if take.pressed:
		take.then(take.parts_at, _take_parts.bind(me, you, direction, take))
	if fatal:
		_approach(line, true, take.meets)
	set_process(true)
	return take.meets


## `take` is over with. (What it still had to do holds on to it: let go of that too.)
func _drop(take: BattleDuelTake, stands: bool = true) -> void:
	take.events.clear()
	_takes.erase(take)
	for part: BattleDuelTake.Part in [take.me, take.you]:
		# (One that waits is in another yet.)
		if not part.gone and not part.waits:
			part.let_go()
			if stands:
				_on_guard(part.figure)
			_unlead(part.id)
	_landed(take.told)


func _drop_all() -> void:
	for take: BattleDuelTake in _takes.duplicate():
		_drop(take, false)
	for solo: BattleDuelTake.Part in _solos.values():
		solo.let_go()
		_unlead(solo.id)
	_solos.clear()


## `id`'s limbs out of the older motions, where they are (how it leans, the exchange straightens).
func _still(id: StringName) -> void:
	var reel: Tween = _side_tweens.get(id)
	if reel != null and reel.is_valid():
		reel.kill()
	var limb: Tween = _limb_tweens.get(id)
	if limb != null and limb.is_valid():
		limb.kill()
	var person: Person = _model(id) as Person
	if person != null:
		person.swing = 0.0
		person.react = ""
		person.react_amount = 0.0


## (Here and below: either may have been taken off the map since the blow was told.)
func _take_sets_off(line: BattleNarrationLine, striker: Variant, take: BattleDuelTake, heavy: bool) -> void:
	if not is_instance_valid(striker):
		return
	var me: Node3D = striker
	if not take.brief:
		_ghost(me, Color(GHOST, 0.22), 0.7)
	if not take.brief and not _effects.is_empty() and is_instance_valid(_effects.back()) and String(_effects.back().name).begins_with("Afterimage"):
		# Not over the figure itself: seen once it has left the place.
		var left_behind: Node3D = _effects.back()
		left_behind.visible = false
		take.then(take.sets_off + (take.meets - take.sets_off) * 0.4, _unveil.bind(left_behind))
	var fade: float = _seconds(_feel().afterimage_seconds)
	var edge: Array = (me as Person).strike_edge() if me is Person else (me as VoxelBeast).strike_edge(take.with)
	if edge.is_empty() or fade <= 0.0:
		return
	var trail := BattleSwingTrail.new()
	trail.name = "SwingTrail"
	trail.led = true
	trail.source = edge[0]
	trail.to = edge[2]
	trail.from = (edge[1] as Vector3).lerp(edge[2], 0.45 if heavy else 0.55)
	if bool(take.cut.get("line", false)):
		# A thrust leaves the line its point drew.
		trail.from = (edge[2] as Vector3) + Vector3(0, -0.05, -0.05)
		trail.to = (edge[2] as Vector3) + Vector3(0, 0.05, -0.05)
	trail.colour = blow_colour(line)
	trail.sampling = take.meets - take.sets_off
	trail.held = take.freeze
	trail.fade = fade * (1.3 if heavy else 1.0)
	me.get_parent().add_child(trail)
	_effects.append(trail)
	take.trail = trail
	var tween: Tween = _new_tween()
	_effect_tweens[trail] = tween
	tween.tween_interval(trail.sampling + take.freeze * 5.0 + trail.fade + 0.05)
	tween.tween_callback(_drop_effect.bind(trail))


## (It may have faded by then.)
func _unveil(left_behind: Variant) -> void:
	if is_instance_valid(left_behind):
		(left_behind as Node3D).visible = true


## What is thrown leaves the hand, and gets there as the two meet (`to`: where what turns it aside will be then,
## not where it is now).
func _take_throws(line: BattleNarrationLine, striker: Variant, take: BattleDuelTake, to: Vector3) -> void:
	if not is_instance_valid(striker) or not to.is_finite():
		return
	(striker as Person).let_fly()
	_throw(line.actor_id, line.target_id, line.outcome, maxf(take.meets - take.released, 0.01), to)


func _tell_meeting(line: BattleNarrationLine, struck: Variant, direction: Vector3, take: BattleDuelTake, stop: float, fatal: bool) -> void:
	_meeting = take
	_take_meets(line, struck, direction, take, stop, fatal)
	_meeting = null


## They meet: the light, the sparks, the sound, the word over it and the flash, all in the one frame.
func _take_meets(line: BattleNarrationLine, struck: Variant, direction: Vector3, take: BattleDuelTake, stop: float, fatal: bool) -> void:
	var heavy: bool = template_of(line.tag) == TEMPLATE_HEAVY
	var seconds: float = _seconds(_feel().impact_burst_seconds)
	_landed(take.told)
	if not is_instance_valid(struck):
		return
	var you: Node3D = struck
	match line.outcome:
		CombatAttackResult.Outcome.HIT:
			var colour: Color = FLASH_COUNTER if line.ring > 0 else FLASH_COUNTERED if line.ring < 0 else FLASH_HIT
			_flash(you, Color(colour, colour.a * 0.5), _seconds(_feel().scene_flash_seconds) * 0.35)
			_dust(you, 2.0 if heavy else 1.0)
			_chips(line.target_id, direction, heavy)
			_sparks(take, direction, 4, FLASH_HIT, 0.7)
			if line.in_special:
				_motif(line.target_id, line.actor_id, direction)
			if stop > 0.0:
				_jolt_stage(line.target_id, heavy)
				_burst(line, fatal, stop, false)
				return
			_meeting_light(you, take.meeting, 0.6, seconds)
		CombatAttackResult.Outcome.PARRY:
			if take.rings:
				_sparks(take, -direction, 14 if heavy else 7, SPARK, 1.25 if heavy else 0.9)
				_meeting_light(you, take.meeting, 1.3 if heavy else 0.7, take.freeze + seconds * 0.4)
			else:
				# A hand on a wrist, a lash round a haft: no steel, no sparks.
				_sparks(take, -direction, 5 if heavy else 3, FLASH_HIT, 0.6)
				_meeting_light(you, take.meeting, 0.5 if heavy else 0.3, take.freeze + seconds * 0.4)
			if heavy and not take.brief:
				_dust(you, 1.4)
				if BattlePace.hit_flash:
					view.shake(0.05, take.freeze)
				_punch(0.93, take.parts_at - take.meets, seconds * 0.8, take.meeting, 0.5)
		CombatAttackResult.Outcome.DODGE:
			_dust(you)
	_contact(line, direction)


## 角力 is over: thrown apart, a second, smaller light where the blades were.
func _take_parts(striker: Variant, struck: Variant, direction: Vector3, take: BattleDuelTake) -> void:
	if not is_instance_valid(striker) or not is_instance_valid(struck):
		return
	_dust(striker as Node3D, 1.6)
	if not take.rings:
		BattleSounds.cue(BattleSounds.WHOOSH, 0.8, -6.0)
		return
	_sparks(take, -direction, 9, SPARK, 1.1)
	_meeting_light(struck as Node3D, take.meeting, 0.8, _seconds(_feel().impact_burst_seconds) * 0.4)
	BattleSounds.cue(BattleSounds.CLANG, 1.35, -7.0)


## Whether a parry of `line`'s blow rings: not where a bare hand, a lash or a whisk is all one of the two
## has. In a fight of more, one told by the older motions always does (as 战斗特效 has it).
func rings(line: BattleNarrationLine) -> bool:
	if not _takes.is_empty() and _takes.back().told == _told and _takes.back().me.id == line.actor_id:
		return _takes.back().rings
	if not _duel:
		return true
	for id: StringName in [line.actor_id, line.target_id]:
		var person: Person = _model(id) as Person
		if person != null and not BattleDuelTake.is_hard(person):
			return false
	return true


func _meeting_light(beside: Node3D, at: Vector3, power: float, seconds: float) -> void:
	if beside.get_parent() is Node3D:
		_light("ImpactLight", beside.get_parent(), (beside.get_parent() as Node3D).to_local(at), Color("ffe2a0"), {"range": 3.2, "energy": 3.0 * power}, seconds)


## `count` bits of hot metal off where `take`'s two meet, mostly the way `toward` and up.
func _sparks(take: BattleDuelTake, toward: Vector3, count: int, colour: Color, speed: float) -> void:
	var seconds: float = _seconds(_feel().scene_dust_seconds) * CHIP_FLIGHT
	var at: Vector3 = take.meeting
	if seconds <= 0.0 or not take.you.here() or not at.is_finite():
		return
	var parent: Node3D = take.you.figure.get_parent() as Node3D
	var burst := Node3D.new()
	burst.name = "Sparks"
	parent.add_child(burst)
	burst.global_transform = Transform3D(Basis.IDENTITY, at)
	_effects.append(burst)
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(colour, 1.0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035, 0.035, 0.13)
	var side := Vector3(-toward.z, 0.0, toward.x)
	var tween: Tween = _new_tween().set_parallel(true)
	_effect_tweens[burst] = tween
	var flights: Array[Array] = []
	for index: int in count:
		var bit := MeshInstance3D.new()
		bit.mesh = mesh
		bit.material_override = hot
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		burst.add_child(bit)
		var velocity: Vector3 = (toward * _dust_rng.randf_range(-0.7, 1.5) + side * _dust_rng.randf_range(-1.0, 1.0) + Vector3.UP * _dust_rng.randf_range(0.2, 1.7)) * speed * 2.4
		flights.append([bit, velocity])
		tween.tween_property(bit, "scale", Vector3.ONE * 0.15, seconds * _dust_rng.randf_range(0.6, 1.0)).set_ease(Tween.EASE_IN)
	tween.tween_method(_fly_sparks.bind(burst, flights), 0.0, seconds, seconds)
	tween.chain().tween_callback(_drop_effect.bind(burst))


func _fly_sparks(t: float, burst: Variant, flights: Array) -> void:
	if not is_instance_valid(burst):
		return
	for flight: Array in flights:
		var now: Vector3 = (flight[1] as Vector3) + Vector3.DOWN * 9.0 * t
		var bit: Node3D = flight[0]
		bit.position = (flight[1] as Vector3) * t + Vector3.DOWN * 4.5 * t * t
		if now.length_squared() > 0.001 and absf(now.normalized().y) < 0.99:
			bit.basis = Basis.looking_at(now.normalized()).scaled_local(bit.scale)


## A fight begins in `p_view`'s map (null: no scene to show it in): the camera a little nearer,
## unless the fight's opening moves it (`camera_staged`).
func begin(p_view: WorldVoxelView, camera_staged: bool = false) -> void:
	end()
	view = p_view
	_earned_shown = false
	_final_zoomed = false
	zoom_moves = 0
	played.clear()
	if not camera_staged:
		_zoom(ZOOM_OPEN)


## The fight is over (or the panel left it): everything back, the camera back.
func end() -> void:
	_duel = false
	_due.clear()
	_on_landing.clear()
	# (Wound up for a 重 that is never told now.)
	for id: StringName in _wound_up.keys():
		_let_go(id)
	_drop_all()
	set_process(false)
	for id: StringName in _tweens.keys():
		_stop(id)
	for tween: Tween in _side_tweens.values():
		if tween.is_valid():
			tween.kill()
	for id: StringName in _side_tweens.keys():
		var reeled: Node3D = _model(id)
		if reeled != null:
			reeled.rotation.z = 0.0
	_side_tweens.clear()
	for tween: Tween in _limb_tweens.values():
		if tween.is_valid():
			tween.kill()
	_limb_tweens.clear()
	for id: StringName in _guards.keys():
		var person: Person = _model(id) as Person
		if person != null:
			person.stand_down(_seconds(_feel().scene_return_seconds))
			view.sync_player_outfit(id, person)
	_guards.clear()
	for tween: Tween in _fall_tweens:
		if tween.is_valid():
			tween.kill()
	_fall_tweens.clear()
	for tween: Tween in _art_tweens:
		if tween.is_valid():
			tween.kill()
	_art_tweens.clear()
	for tween: Tween in _contact_tweens:
		if tween.is_valid():
			tween.kill()
	_contact_tweens.clear()
	_falling.clear()
	_felled.clear()
	_near.clear()
	stage = null
	_schools.clear()
	_special_hits.clear()
	if _push_tween != null and _push_tween.is_valid():
		_push_tween.kill()
	_pushed = false
	for tween: Tween in _rush_tweens:
		if tween.is_valid():
			tween.kill()
	_rush_tweens.clear()
	if _slow_tween != null and _slow_tween.is_valid():
		_slow_tween.kill()
	_unslow()
	if view != null and is_instance_valid(view):
		view.shake(0.0, 0.0)
	if _punch_tween != null and _punch_tween.is_valid():
		_punch_tween.kill()
	_punch_power = 0.0
	if view != null and is_instance_valid(view):
		view.nudge(1.0, _seconds(_feel().battle_zoom_seconds))
		view.release_falls()
	for id: StringName in _rest.keys():
		var model: Node3D = _model(id)
		if model != null:
			model.position = Vector3.ZERO
			model.scale = Vector3.ONE * _tall(model)
			model.rotation.x = 0.0
			model.rotation.z = 0.0
			_unflash(model)
	_rest.clear()
	_knock.clear()
	_wound_up.clear()
	_go_home.clear()
	# An effect parented to a fighter can disappear before the closing hold ends.
	# Never query the typed dictionary with an already freed key.
	for tween: Tween in _effect_tweens.values():
		if tween != null and tween.is_valid():
			tween.kill()
	for effect: Node3D in _effects:
		if is_instance_valid(effect):
			effect.queue_free()
	_effects.clear()
	_effect_tweens.clear()
	# A staged camera is the opening's to give back (BattleStageOpening.close()).
	if view != null and is_instance_valid(view) and not is_equal_approx(view.zoom(), view.rest_zoom) and not view.staged:
		_zoom(view.rest_zoom)
	view = null


## How big `model`'s look has it (a beast; a person's size is in its limbs).
static func _tall(model: Node3D) -> float:
	return model.get_meta(&"size", 1.0)


## Where the fighters stand: `stances` is [id, target_id, close, weapon skill] each (the
## projection; the weapon may be left out: bare-handed); a figure close to its target stands
## CLOSE_STANCE nearer it. One not in a show eases there. 战斗肢体: each stands on guard with that
## weapon in its hand; one no longer listed (it walked out of the fight) stands down.
func settle(stances: Array, keep_weapon_of: StringName = &"") -> void:
	if view == null:
		return
	var seconds: float = _seconds(_feel().scene_return_seconds)
	var listed: Dictionary[StringName, bool] = {}
	for stance: Array in stances:
		var id: StringName = stance[0]
		var model: Node3D = _model(id)
		if model == null:
			continue
		listed[id] = true
		if _feel().fall_seconds > 0.0 and not _felled.has(id):
			view.hold_fall(id)
		_schools[id] = StringName(String(stance[4])) if stance.size() > 4 else &""
		var person: Person = model as Person
		if person != null and not (id == keep_weapon_of and person.fighting):
			view.sync_player_outfit(id, person)
			var weapon: String = String(stance[3]) if stance.size() > 3 else ""
			if _guards.get(id) != weapon or not person.fighting:
				person.take_guard(weapon, seconds)
			_guards[id] = weapon
	_duel = _are_duelling(stances)
	for stance: Array in stances:
		var id: StringName = stance[0]
		var model: Node3D = _model(id)
		if model == null:
			continue
		var rest := Vector3.ZERO
		if bool(stance[2]):
			var target: Node3D = _model(stance[1])
			rest = _direction(model, target) * CLOSE_STANCE
		rest += _nearer(id, stances)
		var changed: bool = not _rest.has(id) or not _rest[id].is_equal_approx(rest)
		_rest[id] = rest
		if changed:
			if _running(id):
				_go_home[id] = true
			else:
				_ease_home(id, model, seconds)
	for id: StringName in listed:
		# (One wound up for its 重 stays so until the blow is told.)
		if _model(id) is Person and not _in_take(id) and not _felled.has(id) and not _wound_up.has(id):
			_on_guard(_model(id) as Person)
	for id: StringName in _guards.keys():
		if not listed.has(id):
			_guards.erase(id)
			var gone: Person = _model(id) as Person
			if gone != null:
				gone.stand_down(seconds)


## 打斗动作: how much nearer `id` stands to the other of the two than its place in the formation: bare hands
## and short weapons fight from close by (the figure only: its body on the map stays where it is). From the
## one place to the other, not from where the figures are: they may be on their way there, or in the middle of
## a blow. Until both have a place, none; the last one up, and the one down, stay where they were.
func _nearer(id: StringName, stances: Array) -> Vector3:
	if not _duel:
		_near.erase(id)
		return Vector3.ZERO
	for stance: Array in stances:
		if stance[0] == id or _felled.has(id) or _felled.has(stance[0]):
			continue
		var me: Person = _model(id) as Person
		var you: Person = _model(stance[0]) as Person
		var here: Variant = view.placed_at(id)
		var there: Variant = view.placed_at(stance[0])
		if me == null or you == null or here == null or there == null:
			break
		var way: Vector3 = there - here
		way.y = 0.0
		var apart: float = way.length()
		_near[id] = Vector3.ZERO if apart < 0.01 else way/apart*(apart - BattleDuelTake.stand_off(me, you, apart))*0.5
		break
	return _near.get(id, Vector3.ZERO)


## 打斗动作: whether those still up of `stances` are two alone, each a person on foot with a weapon the
## new motions know (or bare hands); the last one up stands as it did.
func _are_duelling(stances: Array) -> bool:
	var up: int = 0
	for stance: Array in stances:
		if _felled.has(stance[0]):
			continue
		up += 1
		var person: Person = _model(stance[0]) as Person
		if person == null or not _exchanges(person):
			return false
	return up == 2 or (up == 1 and _duel)


## The round is over: everyone knocked back eases home (回合间归位).
func round_over() -> void:
	if view == null:
		return
	var seconds: float = _seconds(_feel().scene_return_seconds)
	for id: StringName in _knock.keys():
		_knock.erase(id)
		var model: Node3D = _model(id)
		if model == null:
			continue
		# Still in the blow's own show (the round ended on it): home once that is done.
		if _running(id):
			_go_home[id] = true
		else:
			_ease_home(id, model, seconds)


## The half beat before a 重: the attacker crouches now (the strip waits scene_windup_ms
## before telling the blow); play_line() lunges from the crouch. `words`: the move's own text.
func windup(actor_id: StringName, words: String = "") -> void:
	var model: Node3D = _model(actor_id)
	var seconds: float = _seconds(_feel().scene_windup_seconds)
	if model == null or seconds <= 0.0:
		return
	_stop(actor_id)
	_wound_up[actor_id] = true
	_charge(model, seconds, _colour_of(actor_id, CHARGE_MOTE))
	_gather(actor_id, model, seconds)
	if _exchanges(model):
		_solos[actor_id] = BattleDuelTake.wound(actor_id, model, _stand(actor_id), model.basis.z.normalized(), seconds, words)
		if _solos[actor_id].turned_by > 0.0:
			view.led[actor_id] = true
		set_process(true)
		return
	_raise(actor_id, model, TEMPLATE_HEAVY, seconds * 0.5)
	var tween: Tween = _tween(actor_id)
	tween.set_parallel(true)
	tween.tween_property(model, "scale:y", CROUCH * _tall(model), seconds * 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(model, "rotation:x", LEAN * 0.5, seconds * 0.5).set_ease(Tween.EASE_OUT)


## 战斗观感 B: a 重 gathers light as it is wound up — a light of its school's colour on the one
## who winds it, `seconds` and a little more.
func _gather(id: StringName, model: Node3D, seconds: float) -> void:
	if model.get_parent() != null and _seconds(_feel().impact_burst_seconds) > 0.0:
		_light("GatherLight", model.get_parent(), model.position + Vector3.UP * 1.2, _colour_of(id, CHARGE_MOTE), _impact("burst").get("gather", {}), seconds * 1.2)


## The line told now plays in the scene: a blow's attacker steps by its template, the one
## hit answers (flash, dust, recoil, or the dodge aside, or the parry's arc); `fatal`: the
## blow fells its target (the hit-stop, the camera's last move). A special's opening line is
## the attacker's windup with a gold flash; a beat won is a gold flash on the one who won
## it, with a hop the first time in the fight. `mine`: the player is in it (in a crowd the others' are short).
func play_line(line: BattleNarrationLine, fatal: bool = false, mine: bool = true) -> void:
	if view == null:
		return
	if line.is_special:
		_special_hits.erase(line.actor_id)
	if line.cue == BattleNarrationLine.CUE_EARNED:
		_earned(line.actor_id)
		return
	if line.cue == BattleNarrationLine.CUE_STAGGER:
		_staggered(line.actor_id)
		return
	if line.cue == BattleNarrationLine.CUE_EXPOSED:
		_exposed(line.actor_id, line.target_id)
		return
	# 战斗运功: an exert or a spell has its own art (none to show: it opens as any special does).
	if not line.art.is_empty() and not line.has_blow and play_art(line):
		return
	if line.is_special and not line.has_blow:
		_special_opening(line.actor_id, line.target_id)
		return
	if not line.has_blow:
		return
	var me: Node3D = _model(line.actor_id)
	if me == null:
		return
	var you: Node3D = _model(line.target_id)
	var direction: Vector3 = _direction(me, you)
	var template: StringName = template_of(line.tag)
	var landed: bool = line.outcome == CombatAttackResult.Outcome.HIT
	fatal = fatal and landed
	var stop: float = _seconds(_feel().hit_stop_seconds) if landed and (template == TEMPLATE_HEAVY or line.in_special or fatal) else 0.0
	if template == TEMPLATE_HEAVY:
		stop *= HEAVY_STOP
	var taken: bool = not line.in_special and you != null and _exchanges(me) and _exchanges(you) and not _felled.has(line.target_id)
	var brief: bool = taken and not mine and not _duel and not fatal
	if brief:
		stop = 0.0
	played.append([line.actor_id, template, line.outcome, stop > 0.0])
	if played.size() > 64:
		played.pop_front()
	_blow_colour = blow_colour(line)
	_blow_target = line.target_id
	_blow_outcome = line.outcome
	_blow_fatal = fatal
	# How far the one struck at is from where the striker stands (not from where a blow just
	# before left it: a beast still coming back leaps from its place all the same).
	var stand: Vector3 = me.global_position - me.position + _stand(line.actor_id)
	var apart: float = 0.0 if you == null else Vector2(you.global_position.x - stand.x, you.global_position.z - stand.z).length()
	if apart > 0.01:
		# A second strike may start before the previous lunge has come home.
		direction = Vector3(you.global_position.x - stand.x, 0.0, you.global_position.z - stand.z) / apart
	var impact: float = 0.0
	if taken:
		impact = _play_take(line, me, you, direction, apart, template, stop, fatal, brief)
	else:
		impact = _attack(line.actor_id, me, direction, template, stop, line.in_special, motion_of(line.weapon_skill, template), apart)
		if you != null and not line.target_id.is_empty():
			_defend(line.target_id, you, direction, line, impact, stop)
	_told += 1
	if impact > 0.0:
		_due[_told] = line.target_id
	if impact > 0.0 and not taken:
		var arrives: Tween = _new_tween()
		_contact_tweens = _contact_tweens.filter(func(waiting: Tween) -> bool: return waiting.is_valid())
		_contact_tweens.append(arrives)
		arrives.tween_interval(impact)
		arrives.tween_callback(_landed.bind(_told))
	if fatal and not line.target_id.is_empty():
		# The one felled falls as the blow lands (after its freeze), dust rising where it comes down.
		var fall: Tween = _new_tween()
		_fall_tweens = _fall_tweens.filter(func(tween: Tween) -> bool: return tween.is_valid() and tween.is_running())
		_fall_tweens.append(fall)
		_falling[line.target_id] = true
		fall.tween_interval(maxf(impact, 0.001))
		fall.tween_callback(_flare_stage)
		fall.tween_interval(maxf(stop, 0.001))
		fall.tween_callback(_fell.bind(line.target_id))
		var landing: float = _feel().fall_seconds * 0.8
		if landing > 0.0 and _seconds(_feel().scene_dust_seconds) > 0.0:
			fall.tween_interval(landing)
			fall.tween_callback(_dust_of.bind(line.target_id, 2.0))
	if fatal and not _final_zoomed and not view.staged:
		_final_zoomed = true
		_zoom(minf(ZOOM_FINAL, view.zoom() - FINAL_PUSH))


## The template a move's tag plays.
static func template_of(tag: StringName) -> StringName:
	if tag == CombatMoveTags.QUICK:
		return TEMPLATE_QUICK
	if tag == CombatMoveTags.HEAVY:
		return TEMPLATE_HEAVY
	if tag == CombatMoveTags.FEINT:
		return TEMPLATE_FEINT
	if tag == CombatMoveTags.GUARD:
		return TEMPLATE_GUARD
	return TEMPLATE_PLAIN


## 战斗肢体: the motion a blow with `weapon_skill` swings by (VoxelPerson.STRIKES): the weapon's
## own (battle_stage.json), or for a 重 with a weapon that cuts down, sideways or up, the
## two-handed blow from overhead.
static func motion_of(weapon_skill: StringName, template: StringName) -> String:
	var motion: String = String(BattleSounds.weapon_look(weapon_skill).get("motion", "fist"))
	if template == TEMPLATE_HEAVY and motion in ["slam", "slash", "rise"]:
		return "heavy"
	return motion


## Stop at arm's length instead of swinging at empty air. Never rush across the whole
## formation or through an opponent already in close. A throw keeps its small step.
static func _advance(template: StringName, motion: String, apart: float, special: bool) -> float:
	var step: float = STEP_SPECIAL if special else STEP_PLAIN
	if template == TEMPLATE_QUICK:
		step = STEP_QUICK
	elif template == TEMPLATE_HEAVY:
		step = STEP_HEAVY
	if motion == "thrown" or apart <= 0.0:
		return step
	var data: Dictionary = _impact("advance")
	var gap: float = float(data.get("special" if special else String(template), 1.0))
	return clampf(apart - gap, 0.0, float(data.get("reach", step)))


## The attacker's step by `template`; returns when its blow lands (seconds from now). 战斗肢体:
## its arm swings by `motion` with the step; a beast leaps.
func _attack(id: StringName, model: Node3D, direction: Vector3, template: StringName, stop: float, special: bool, motion: String = "fist", apart: float = 0.0) -> float:
	var feel: FeelDefinition = _feel()
	var step: float = _seconds(feel.scene_step_seconds)
	var windup_seconds: float = _seconds(feel.scene_windup_seconds)
	var back: float = _seconds(feel.scene_return_seconds)
	var home: Vector3 = _stand(id)
	var side := Vector3(-direction.z, 0.0, direction.x)
	_stop(id)
	if step <= 0.0 and windup_seconds <= 0.0 and stop <= 0.0:
		# The feel off: nothing moves.
		model.position = home
		model.scale = Vector3.ONE * _tall(model)
		model.rotation.x = 0.0
		return 0.0
	var tween: Tween = _tween(id)
	var impact: float = 0.0
	var pounce: float = float(model.get_meta("pounce", 0.0))
	var reach: float = _advance(template, motion, apart, special)
	# Where a beast's leap comes down (INF: no leap).
	var landing := Vector3.INF
	var wound: bool = _wound_up.get(id, false)
	var lead_in: float = 0.0
	match template:
		TEMPLATE_QUICK:
			_ghost(model)
			if pounce > 0.0:
				landing = home + direction * _beast_reach(STEP_QUICK, apart)
				_leap(tween, model, landing, step, pounce * 0.6)
				impact = step
			else:
				tween.tween_property(model, "position", home + direction * reach, step * QUICK_LUNGE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
				impact = step * QUICK_LUNGE
		TEMPLATE_HEAVY:
			if not wound and windup_seconds > 0.0:
				lead_in = windup_seconds
				_charge(model, windup_seconds, _colour_of(id, CHARGE_MOTE))
				_gather(id, model, windup_seconds)
				_together(tween).tween_property(model, "scale:y", CROUCH * _tall(model), windup_seconds * 0.5).set_ease(Tween.EASE_OUT)
				tween.tween_property(model, "rotation:x", LEAN * 0.5, windup_seconds * 0.5).set_ease(Tween.EASE_OUT)
				tween.set_parallel(false)
				tween.tween_interval(windup_seconds * 0.5)
				impact += windup_seconds
			if pounce > 0.0:
				_together(tween).tween_property(model, "scale:y", _tall(model), step * 1.3)
				landing = home + direction * _beast_reach(STEP_HEAVY, apart)
				_leap(tween, model, landing, step * 1.3, pounce * HEAVY_POUNCE)
			else:
				_rush_ghosts(id, model, lead_in, step * 1.3)
				_together(tween).tween_property(model, "position", home + direction * reach, step * 1.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				tween.tween_property(model, "scale:y", _tall(model), step * 1.3)
				tween.tween_property(model, "rotation:x", LEAN, step * 1.3)
			tween.set_parallel(false)
			impact += step * 1.3
		TEMPLATE_FEINT:
			reach = STEP_FEINT * 0.5
			_ghost(model)
			tween.tween_property(model, "position", home + direction * STEP_FEINT * 0.5, step * 0.6).set_trans(Tween.TRANS_LINEAR)
			tween.tween_property(model, "position", home + direction * STEP_FEINT * 0.5 + side * FEINT_SIDE, step * 0.5).set_ease(Tween.EASE_OUT)
			impact = step * 0.6
		TEMPLATE_GUARD:
			reach = 0.0
			_together(tween).tween_property(model, "scale:y", SINK * _tall(model), step).set_ease(Tween.EASE_OUT)
			tween.tween_property(model, "rotation:x", -LEAN * 0.4, step).set_ease(Tween.EASE_OUT)
			tween.set_parallel(false)
			tween.tween_interval(step)
			impact = step
		_:
			if pounce > 0.0:
				landing = home + direction * _beast_reach(STEP_SPECIAL if special else STEP_PLAIN, apart)
				_leap(tween, model, landing, step, pounce)
			else:
				if special:
					_rush_ghosts(id, model, lead_in, step)
				tween.tween_property(model, "position", home + direction * reach, step).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			impact = step
	_wound_up.erase(id)
	_swing(id, model, motion, template, wound, lead_in, impact - lead_in, stop, back)
	if stop > 0.0:
		# The hit-stop: held at the lunge's end, a 2 px shake across it.
		var struck: Vector3 = landing if landing.is_finite() else home + direction * reach
		for shake: int in 2:
			tween.tween_property(model, "position", struck + side * SHAKE, stop * 0.25)
			tween.tween_property(model, "position", struck - side * SHAKE, stop * 0.25)
		tween.tween_property(model, "position", struck, 0.0)
	if template == TEMPLATE_QUICK:
		back *= 0.6 # 快 is back on guard at once.
	_together(tween).tween_property(model, "position", home, back).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(model, "scale:y", _tall(model), back)
	tween.tween_property(model, "rotation:x", 0.0, back)
	tween.set_parallel(false)
	tween.tween_callback(_done.bind(id))
	return impact


## The one hit answers the blow at `impact`: a hit flashes (by the ring), raises dust,
## leans back and falls back after the hit-stop; a dodge steps aside; a parry shows the
## arc and sparks and gives a little.
func _defend(id: StringName, model: Node3D, direction: Vector3, line: BattleNarrationLine, impact: float, stop: float) -> void:
	var feel: FeelDefinition = _feel()
	var step: float = _seconds(feel.scene_step_seconds)
	var back: float = _seconds(feel.scene_return_seconds)
	var flash_seconds: float = _seconds(feel.scene_flash_seconds)
	var side := Vector3(-direction.z, 0.0, direction.x)
	_stop(id)
	if step <= 0.0 and flash_seconds <= 0.0 and back <= 0.0:
		model.position = _stand(id)
		return
	_answer(id, model, line.outcome, impact, stop, step, back)
	# A heavy, special or felling hit has its own burst during the stop.
	var burst: bool = stop > 0.0 and line.outcome == CombatAttackResult.Outcome.HIT
	if _seconds(feel.impact_burst_seconds) > 0.0 and (burst or is_instance_valid(view.camera)):
		var arrival: Tween = _new_tween()
		_contact_tweens = _contact_tweens.filter(func(waiting: Tween) -> bool: return waiting.is_valid())
		_contact_tweens.append(arrival)
		arrival.tween_interval(impact)
		if burst:
			var first: bool = line.in_special and not _special_hits.has(line.actor_id)
			if first:
				_special_hits[line.actor_id] = true
			if _blow_fatal or first:
				_approach(line, _blow_fatal, impact)
			arrival.tween_callback(_burst.bind(line, _blow_fatal, stop, first))
		else:
			arrival.tween_callback(_contact.bind(line, direction))
	var tween: Tween = _tween(id)
	if impact > 0.0:
		tween.tween_interval(impact)
	match line.outcome:
		CombatAttackResult.Outcome.HIT:
			var colour: Color = FLASH_COUNTER if line.ring > 0 else FLASH_COUNTERED if line.ring < 0 else FLASH_HIT
			var heavy: bool = template_of(line.tag) == TEMPLATE_HEAVY
			tween.tween_callback(_flash.bind(model, colour, flash_seconds * (2.0 if heavy else 1.0)))
			tween.tween_callback(_dust.bind(model, 2.0 if heavy else 1.0))
			tween.tween_callback(_chips.bind(id, direction, heavy))
			if line.in_special:
				tween.tween_callback(_motif.bind(id, line.actor_id, direction))
			if stop > 0.0:
				tween.tween_callback(_jolt_stage.bind(id, heavy))
			var knocked: Vector3 = _knock.get(id, Vector3.ZERO) + direction * KNOCKBACK.get(line.ring, KNOCKBACK[0]) * (HEAVY_KNOCK if heavy else 1.0)
			if knocked.length() > KNOCKBACK_CAP:
				knocked = knocked.normalized() * KNOCKBACK_CAP
			_knock[id] = knocked
			tween.tween_property(model, "rotation:x", -LEAN, 0.0)
			if stop > 0.0:
				tween.tween_interval(stop)
			_together(tween).tween_property(model, "position", _stand(id), step).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tween.tween_property(model, "rotation:x", 0.0, back).set_ease(Tween.EASE_OUT)
			tween.tween_property(model, "scale:y", _tall(model), back)
			tween.set_parallel(false)
		CombatAttackResult.Outcome.DODGE:
			var home: Vector3 = _stand(id)
			tween.tween_property(model, "position", home + side * DODGE_SIDE, step * 0.5).set_ease(Tween.EASE_OUT)
			tween.tween_callback(_dust.bind(model))
			_together(tween).tween_property(model, "position", home, back * 0.5).set_ease(Tween.EASE_IN_OUT)
			tween.tween_property(model, "scale:y", _tall(model), back * 0.5)
			tween.tween_property(model, "rotation:x", 0.0, back * 0.5)
			tween.set_parallel(false)
		CombatAttackResult.Outcome.PARRY:
			var home: Vector3 = _stand(id)
			tween.tween_callback(_parry_arc.bind(model, -direction))
			_together(tween).tween_property(model, "position", home + direction * PARRY_BACK, step * 0.5).set_ease(Tween.EASE_OUT)
			tween.tween_property(model, "scale:y", SINK * _tall(model), step * 0.5)
			_together(tween).tween_property(model, "position", home, back * 0.6).set_ease(Tween.EASE_IN_OUT)
			tween.tween_property(model, "scale:y", _tall(model), back * 0.6)
			tween.tween_property(model, "rotation:x", 0.0, back * 0.6)
			tween.set_parallel(false)
	tween.tween_callback(_done.bind(id))


## Track the moving chest, not the actor's place in the formation, for both the camera
## and the ink. A beast's centre is much lower than a person's.
func contact_point(id: StringName) -> Vector3:
	var model: Node3D = _model(id)
	if model is VoxelBeast and model.is_inside_tree():
		return (model as VoxelBeast).part_at(&"breast")
	if model != null and model.is_inside_tree():
		return model.global_position + Vector3.UP * (0.55 if model.has_meta("pounce") else 1.0)
	if is_instance_valid(view) and view.actors.has(id):
		var actor: Node3D = view.actors[id]
		if is_instance_valid(actor) and actor.is_inside_tree():
			return actor.global_position + Vector3.UP
	return Vector3.INF


func _contact(line: BattleNarrationLine, direction: Vector3) -> void:
	var chest: Vector3 = blow_point(line.target_id)
	if line.outcome == CombatAttackResult.Outcome.PARRY and not crossed(line.target_id):
		chest = _guard_point(_model(line.target_id), chest)
	if not chest.is_finite() or not is_instance_valid(view.camera) or not view.camera.is_inside_tree():
		return
	var at: Vector2 = view.camera.unproject_position(chest)
	contact.emit(line, at, view.camera.unproject_position(chest + direction) - at, _seconds(_feel().impact_burst_seconds))


## A special's opening line: the attacker gathers (the crouch and lean) in a gold flash.
func _special_opening(actor_id: StringName, target_id: StringName) -> void:
	var model: Node3D = _model(actor_id)
	var windup_seconds: float = _seconds(_feel().scene_windup_seconds)
	if model == null or windup_seconds <= 0.0:
		return
	_stop(actor_id)
	_flash(model, FLASH_SPECIAL, _seconds(_feel().scene_flash_seconds) * 2.0)
	_raise(actor_id, model, TEMPLATE_PLAIN, windup_seconds * 0.5)
	_flare_stage()
	var direction: Vector3 = _direction(model, _model(target_id))
	var tween: Tween = _tween(actor_id)
	tween.set_parallel(true)
	tween.tween_property(model, "scale:y", CROUCH * _tall(model), windup_seconds * 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(model, "rotation:x", LEAN * 0.5, windup_seconds * 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(model, "position", _stand(actor_id) - direction * 0.1, windup_seconds * 0.5)
	tween.set_parallel(false)
	tween.tween_callback(_done.bind(actor_id))
	_wound_up[actor_id] = true


## A beat won: the winner flashes gold; the first time in a fight, a hop with it.
func _earned(actor_id: StringName) -> void:
	var model: Node3D = _model(actor_id)
	var flash_seconds: float = _seconds(_feel().scene_flash_seconds)
	if model == null or flash_seconds <= 0.0:
		return
	_flash(model, Color(FLASH_EARNED, 0.3) if _exchanges(model) else FLASH_EARNED, flash_seconds * 3.0)
	if _earned_shown or _running(actor_id):
		return
	_earned_shown = true
	var hop: float = _seconds(_feel().scene_step_seconds)
	if hop <= 0.0:
		return
	var tween: Tween = _tween(actor_id)
	var home: Vector3 = _stand(actor_id)
	tween.tween_property(model, "position", home + Vector3.UP * 0.12, hop * 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(model, "position", home, hop * 0.5).set_ease(Tween.EASE_IN)
	tween.tween_callback(_done.bind(actor_id))


## 战斗拍数 E: 失衡 — the one a 重 landed on reels side to side in a dull red, after the blow's
## freeze and recoil (the note comes the frame after the blow's line).
func _staggered(actor_id: StringName) -> void:
	var model: Node3D = _model(actor_id)
	var seconds: float = _seconds(_feel().scene_return_seconds)
	if model == null or seconds <= 0.0:
		return
	if _in_take(actor_id):
		# (The exchange itself shows it reel.)
		_flash(model, Color(FLASH_STAGGER, 0.35), seconds * 0.6)
		return
	var tween: Tween = _side_tween(actor_id)
	tween.tween_interval(_seconds(_feel().hit_stop_seconds) * HEAVY_STOP + _seconds(_feel().scene_step_seconds))
	tween.tween_callback(_flash.bind(model, FLASH_STAGGER, seconds * 1.2))
	for sway: float in [REEL, -REEL * 0.8, REEL * 0.5, 0.0]:
		tween.tween_property(model, "rotation:z", sway, seconds * 0.3).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


## 战斗拍数 E: 露空 — the striker whose 重 missed lurches on past where it meant to land, in a
## cold flash, and rights itself.
func _exposed(actor_id: StringName, _target_id: StringName) -> void:
	var model: Node3D = _model(actor_id)
	var seconds: float = _seconds(_feel().scene_return_seconds)
	if model == null or seconds <= 0.0:
		return
	if _in_take(actor_id):
		_flash(model, Color(FLASH_EXPOSED, 0.3), seconds * 0.6)
		return
	var tween: Tween = _side_tween(actor_id)
	tween.tween_interval(_seconds(_feel().scene_step_seconds) * 1.3)
	tween.tween_callback(_flash.bind(model, FLASH_EXPOSED, seconds * 0.8))
	tween.tween_property(model, "rotation:z", -REEL * 0.6, seconds * 0.25).set_ease(Tween.EASE_OUT)
	tween.tween_property(model, "rotation:z", REEL * 0.3, seconds * 0.3).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(model, "rotation:z", 0.0, seconds * 0.3).set_ease(Tween.EASE_IN_OUT)


func _side_tween(id: StringName) -> Tween:
	var old: Tween = _side_tweens.get(id)
	if old != null and old.is_valid():
		old.kill()
	var tween: Tween = _new_tween()
	_side_tweens[id] = tween
	return tween


## Whether `id` reels or lurches now (tests).
func side_running(id: StringName) -> bool:
	var tween: Tween = _side_tweens.get(id)
	return tween != null and tween.is_valid() and tween.is_running()


## Whether the first beat won this fight had its whole ceremony already (the sounds follow).
func earned_shown() -> bool:
	return _earned_shown


# --- 战斗肢体: the fall and the limbs -------------------------------------------------------------


## The fight's lines are all told (`told`) or some still wait: told, whoever fell without a
## felling blow of its own being told (a poison, a blow the strip folded away) falls now; one
## whose felling blow is told and still on its way waits for it to land.
func lines_told(told: bool) -> void:
	if told and view != null and is_instance_valid(view):
		for id: StringName in view.release_fallen(_falling):
			_felled[id] = true


## `id`'s felling blow has landed: its figure falls.
func _fell(id: StringName) -> void:
	_falling.erase(id)
	_felled[id] = true
	if view != null and is_instance_valid(view):
		view.release_fall(id)


func _dust_of(id: StringName, amount: float) -> void:
	var model: Node3D = _model(id)
	if model != null:
		_dust(model, amount)


## The arm goes up before the blow (a 重's half beat, a special's opening line): wound up within
## `seconds`, by the motion of the weapon the figure stands on guard with.
func _raise(id: StringName, model: Node3D, template: StringName, seconds: float) -> void:
	var person: Person = model as Person
	if person == null or seconds <= 0.0:
		return
	person.begin_strike(motion_of(StringName(_guards.get(id, "")), template), SWING_POWER.get(template, 1.0))
	_limb(id).tween_property(person, "swing", -1.0, seconds).set_ease(Tween.EASE_OUT)


## The blow's swing: wound up (over `lead_in`, or at once when the figure is `wound` up already or
## the blow has no windup of its own: the travel is what is seen), through within `strike`, held
## over the hit-stop and a moment more, back on guard within `back`.
func _swing(id: StringName, model: Node3D, motion: String, template: StringName, wound: bool, lead_in: float, strike: float, stop: float, back: float) -> void:
	var person: Person = model as Person
	if person == null or strike <= 0.0:
		return
	# Wound up already (a 重's half beat, a special's opening): the hand that is up strikes.
	person.begin_strike(motion, SWING_POWER.get(template, 1.0), wound and person.swing < 0.0)
	var tween: Tween = _limb(id)
	if lead_in > 0.0:
		tween.tween_property(person, "swing", -1.0, lead_in * 0.5).set_ease(Tween.EASE_OUT)
		tween.tween_interval(lead_in * 0.5)
	elif not wound or person.swing > -1.0:
		person.swing = -1.0
	# 战斗特效: as the blow sets off its edge leaves its light; what is thrown leaves the hand.
	if motion == "thrown":
		tween.tween_callback(_throw.bind(id, _blow_target, _blow_outcome, strike))
	else:
		tween.tween_callback(_trail.bind(id, strike, _blow_colour))
	tween.tween_property(person, "swing", float(SWING_REACH.get(template, 1.0)), strike).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(stop + _seconds(_feel().scene_step_seconds))
	if template == TEMPLATE_FEINT:
		tween.tween_property(person, "swing", FEINT_DRAW, back * 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(person, "swing", 0.0, back).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)


## The one struck at answers with its limbs at `impact`: thrown open by a hit (held over the
## hit-stop), leaning out of a miss, the weapon across for a parry (up a little before the blow).
func _answer(id: StringName, model: Node3D, outcome: int, impact: float, stop: float, step: float, back: float) -> void:
	var person: Person = model as Person
	if person == null or back <= 0.0:
		return
	var tween: Tween = _limb(id)
	person.swing = 0.0
	match outcome:
		CombatAttackResult.Outcome.HIT:
			tween.tween_interval(impact)
			tween.tween_callback(_react.bind(id, "hit", 1.0))
			tween.tween_interval(stop + step)
			tween.tween_property(person, "react_amount", 0.0, back).set_ease(Tween.EASE_OUT)
		CombatAttackResult.Outcome.DODGE:
			tween.tween_interval(impact)
			tween.tween_callback(_react.bind(id, "dodge", 0.0))
			tween.tween_property(person, "react_amount", 1.0, step * 0.5).set_ease(Tween.EASE_OUT)
			tween.tween_property(person, "react_amount", 0.0, back * 0.5).set_ease(Tween.EASE_IN_OUT)
		CombatAttackResult.Outcome.PARRY:
			tween.tween_interval(impact * 0.5)
			tween.tween_callback(_react.bind(id, "parry", 0.0))
			tween.tween_property(person, "react_amount", 1.0, impact * 0.5).set_ease(Tween.EASE_OUT)
			tween.tween_interval(stop + step * 0.5)
			tween.tween_property(person, "react_amount", 0.0, back * 0.6).set_ease(Tween.EASE_IN_OUT)
		_:
			tween.tween_interval(impact)


## `id`'s figure answers a blow now (the figure may be gone by then).
func _react(id: StringName, kind: String, amount: float) -> void:
	var person: Person = _model(id) as Person
	if person != null:
		person.swing = 0.0
		person.react = kind
		person.react_amount = amount


## A new show for `id`'s limbs (the one before it stops where it is).
func _limb(id: StringName) -> Tween:
	var old: Tween = _limb_tweens.get(id)
	if old != null and old.is_valid():
		old.kill()
	var tween: Tween = _new_tween()
	_limb_tweens[id] = tween
	return tween


## Whether `id`'s limbs are in a blow or an answer now (tests).
func limbs_running(id: StringName) -> bool:
	var tween: Tween = _limb_tweens.get(id)
	return tween != null and tween.is_valid() and tween.is_running()


## A beast's leap to `to` within `seconds`: an arc `height` high from where it is, nose up as it
## leaves the ground and down as it lands.
func _leap(tween: Tween, model: Node3D, to: Vector3, seconds: float, height: float) -> void:
	tween.tween_method(_leap_step.bind(model, [], to, height), 0.0, 1.0, seconds)


## One moment `t` (0..1) of a leap (`model` may be gone by then; `from` holds where it began).
func _leap_step(t: float, model: Variant, from: Array, to: Vector3, height: float) -> void:
	if not is_instance_valid(model):
		return
	var beast: Node3D = model
	if from.is_empty():
		from.append(beast.position)
	beast.position = (from[0] as Vector3).lerp(to, t) + Vector3.UP * height * sin(t * PI)
	beast.rotation.x = lerpf(-POUNCE_PITCH, POUNCE_PITCH, t)


# --- the figures ----------------------------------------------------------------------------


## The figure's model: the first child of the view's actor node for `id` (its position is the
## show's; the actor node's is the body's), null when there is none.
func _model(id: StringName) -> Node3D:
	if view == null or not is_instance_valid(view) or id.is_empty() or not view.actors.has(id):
		return null
	var actor: Node3D = view.actors[id]
	if not is_instance_valid(actor) or actor.get_child_count() == 0:
		return null
	return actor.get_child(0) as Node3D


## Where `id` stands now: its rest (nearer its target when close) plus what it was knocked
## back by this round (战斗观感 A: its place in the formation is the actor node's, not the model's).
func _stand(id: StringName) -> Vector3:
	return _rest.get(id, Vector3.ZERO) + _knock.get(id, Vector3.ZERO)


## The way from `me` to `you` along the ground; without `you`, the way `me` faces.
static func _direction(me: Node3D, you: Node3D) -> Vector3:
	var way := Vector3.ZERO
	if you != null and is_instance_valid(you):
		way = you.global_position - me.global_position
	else:
		way = me.global_transform.basis.z
	way.y = 0.0
	return way.normalized() if way.length_squared() > 0.0001 else Vector3.FORWARD


func _ease_home(id: StringName, model: Node3D, seconds: float) -> void:
	var home: Vector3 = _stand(id)
	if model.position.is_equal_approx(home) and model.scale.is_equal_approx(Vector3.ONE * _tall(model)) and is_zero_approx(model.rotation.x):
		return
	if seconds <= 0.0:
		model.position = home
		model.scale = Vector3.ONE * _tall(model)
		model.rotation.x = 0.0
		return
	var tween: Tween = _tween(id)
	tween.set_parallel(true)
	tween.tween_property(model, "position", home, seconds).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(model, "scale:y", _tall(model), seconds)
	tween.tween_property(model, "rotation:x", 0.0, seconds)
	tween.set_parallel(false)
	tween.tween_callback(_done.bind(id))


func _tween(id: StringName) -> Tween:
	_stop(id)
	var tween: Tween = _new_tween()
	_tweens[id] = tween
	return tween


## The tweeners appended next run together, after everything appended before (a parallel
## group after sequential steps: set_parallel() alone would join the last step).
static func _together(tween: Tween) -> Tween:
	tween.set_parallel(true)
	return tween.chain()


func _stop(id: StringName) -> void:
	_let_go(id)
	var tween: Tween = _tweens.get(id)
	if tween != null and tween.is_valid():
		tween.kill()
	_tweens.erase(id)


func _done(id: StringName) -> void:
	_tweens.erase(id)
	if _go_home.erase(id):
		var model: Node3D = _model(id)
		if model != null:
			_ease_home(id, model, _seconds(_feel().scene_return_seconds))


## Whether a blow is still playing in the scene: a figure in its swing or its answer, the camera
## in for a blow or a special (战斗观感 B: the panel stays out of the way until it is over).
func blows_playing() -> bool:
	if punched() or _pushed or _takes.any(func(take: BattleDuelTake) -> bool: return take.me.at < take.free_at):
		return true
	for tween: Tween in _tweens.values():
		if tween != null and tween.is_valid() and tween.is_running():
			return true
	return false


## Whether `id`'s figure is in a show now.
func _running(id: StringName) -> bool:
	if _in_take(id):
		return true
	var tween: Tween = _tweens.get(id)
	return tween != null and tween.is_valid() and tween.is_running()


# --- the flash, the ghost, the dust, the arc --------------------------------------------------


## One frame of `colour` over every part of the figure (material_overlay), off after `seconds`.
func _flash(model: Node3D, colour: Color, seconds: float) -> void:
	if seconds <= 0.0 or not is_instance_valid(model):
		return
	var overlay := StandardMaterial3D.new()
	overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.albedo_color = colour
	for part: GeometryInstance3D in _parts(model):
		part.material_overlay = overlay
	model.set_meta("battle_flash", overlay)
	var tween: Tween = _new_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(_unflash.bind(model, overlay))


func _unflash(model: Node3D, overlay: Material = null) -> void:
	if not is_instance_valid(model):
		return
	if overlay != null and (not model.has_meta("battle_flash") or model.get_meta("battle_flash") != overlay):
		return # A newer flash took over (or the show ended and took it off).
	for part: GeometryInstance3D in _parts(model):
		part.material_overlay = null
	model.remove_meta("battle_flash")


## The afterimage: the figure's parts copied where it stands, pale and seen through, fading.
func _ghost(model: Node3D, colour: Color = GHOST, lasting: float = 1.0) -> void:
	var seconds: float = _seconds(_feel().afterimage_seconds) * lasting
	if seconds <= 0.0 or not is_instance_valid(model) or model.get_parent() == null:
		return
	var ghost := model.duplicate(0) as Node3D
	if ghost == null:
		return
	ghost.name = "Afterimage"
	var pale := StandardMaterial3D.new()
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pale.albedo_color = colour
	pale.render_priority = VoxelBackdrop.OVER_BACKDROP
	for part: GeometryInstance3D in _parts(ghost):
		part.material_override = pale
		part.material_overlay = null
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.get_parent().add_child(ghost)
	ghost.transform = model.transform
	_effects.append(ghost)
	var tween: Tween = _new_tween()
	_effect_tweens[ghost] = tween
	tween.tween_property(pale, "albedo_color:a", 0.0, seconds)
	tween.tween_callback(_drop_effect.bind(ghost))


## A puff of dust at the figure's feet: a few small cubes rising and spreading, shrinking away.
func _dust(model: Node3D, amount: float = 1.0) -> void:
	var seconds: float = _seconds(_feel().scene_dust_seconds) * sqrt(amount)
	if seconds <= 0.0 or not is_instance_valid(model) or model.get_parent() == null:
		return
	var puff := Node3D.new()
	puff.name = "Dust"
	puff.position = model.position
	model.get_parent().add_child(puff)
	_effects.append(puff)
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.13
	var material := StandardMaterial3D.new()
	material.albedo_color = DUST
	material.roughness = 1.0
	var tween: Tween = _new_tween().set_parallel(true)
	_effect_tweens[puff] = tween
	for index: int in roundi(4.0 * amount):
		var mote := MeshInstance3D.new()
		mote.mesh = mesh
		mote.material_override = material
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle: float = _dust_rng.randf_range(0.0, TAU)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		mote.position = out * 0.12 + Vector3.UP * 0.06
		puff.add_child(mote)
		tween.tween_property(mote, "position", out * 0.4 * amount + Vector3.UP * 0.25 * sqrt(amount), seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(mote, "scale", Vector3.ONE * 0.05, seconds).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_drop_effect.bind(puff))


## 战斗拍数 E: the 气 gathering before a 重 — a warm glow over the figure the crouch long, and
## eight motes drawn in from a ring round it to its chest, brightening as they come.
func _charge(model: Node3D, seconds: float, colour: Color = CHARGE_MOTE) -> void:
	if seconds <= 0.0 or not is_instance_valid(model) or model.get_parent() == null:
		return
	_flash(model, Color(FLASH_CHARGE, 0.12) if _exchanges(model) else FLASH_CHARGE, seconds)
	var gather := Node3D.new()
	gather.name = "Charge"
	gather.position = model.position
	model.get_parent().add_child(gather)
	_effects.append(gather)
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.09
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(colour, 0.25)
	glow.render_priority = VoxelBackdrop.OVER_BACKDROP
	var tween: Tween = _new_tween().set_parallel(true)
	_effect_tweens[gather] = tween
	var chest := Vector3.UP * 1.0
	for index: int in 8:
		var mote := MeshInstance3D.new()
		mote.mesh = mesh
		mote.material_override = glow
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle: float = TAU * float(index) / 8.0 + _dust_rng.randf_range(-0.2, 0.2)
		mote.position = Vector3(cos(angle) * 0.75, _dust_rng.randf_range(0.3, 1.6), sin(angle) * 0.75)
		gather.add_child(mote)
		tween.tween_property(mote, "position", chest, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(mote, "scale", Vector3.ONE * 0.4, seconds).set_ease(Tween.EASE_IN)
	tween.tween_property(glow, "albedo_color:a", 0.95, seconds * 0.8)
	tween.chain().tween_callback(_drop_effect.bind(gather))


## A blow told outside an exchange (one on horseback) has nothing solving the meeting. Follow
## the visible guard for the arc and the ink, just as an exchange follows it for the sparks.
static func _guard_point(model: Node3D, fallback: Vector3) -> Vector3:
	var person := model as Person
	if person != null and person.is_inside_tree() and person.off_guard() != &"":
		return person.limb(person.off_guard())[1]
	return fallback


## A parry: an arc of light before the chest, facing `toward`, and three sparks off it.
func _parry_arc(model: Node3D, toward: Vector3) -> void:
	var seconds: float = _seconds(_feel().scene_step_seconds)
	if seconds <= 0.0 or not is_instance_valid(model) or model.get_parent() == null:
		return
	var arc := Node3D.new()
	arc.name = "ParryArc"
	model.get_parent().add_child(arc)
	arc.global_position = _guard_point(model, model.global_position + Vector3.UP * 1.1 + toward * 0.35)
	_effects.append(arc)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = ARC
	glow.render_priority = VoxelBackdrop.OVER_BACKDROP
	var side := Vector3(-toward.z, 0.0, toward.x)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.1, 0.1, 0.04)
	for index: int in 5:
		var angle: float = (float(index) - 2.0) * 0.4
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = glow
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.position = side * sin(angle) * 0.45 + Vector3.UP * (cos(angle) * 0.45 - 0.3)
		arc.add_child(part)
	var spark := StandardMaterial3D.new()
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.albedo_color = SPARK
	var tween: Tween = _new_tween().set_parallel(true)
	_effect_tweens[arc] = tween
	for index: int in 3:
		var bit := MeshInstance3D.new()
		bit.mesh = mesh
		bit.scale = Vector3.ONE * 0.5
		bit.material_override = spark
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arc.add_child(bit)
		var fly: Vector3 = (side * (float(index) - 1.0) * 0.5 + Vector3.UP * 0.6 + toward * 0.3)
		tween.tween_property(bit, "position", fly, seconds * 1.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(bit, "scale", Vector3.ZERO, seconds * 1.5).set_ease(Tween.EASE_IN)
	tween.tween_property(glow, "albedo_color:a", 0.0, seconds * 1.2)
	tween.chain().tween_callback(_drop_effect.bind(arc))


# --- 战斗绝招: the schools' colours, a special's opening, its figure --------------------------------


## The look of the school of `skill` (battle_stage.json `schools`): its colour and figure; the
## default's for a skill not named there.
static func school_look(skill: StringName) -> Dictionary:
	var schools: Dictionary = BattleArena.data().get("schools", {})
	var look: Variant = schools.get(String(skill), schools.get("default", {}))
	return look if look is Dictionary else {}


static func school_colour(skill: StringName) -> Color:
	return Color(String(school_look(skill).get("colour", "ffd98a")))


## Whether `skill` has a look of its own (not the default's).
static func school_named(skill: StringName) -> bool:
	return not skill.is_empty() and skill != &"default" and BattleArena.data().get("schools", {}).has(String(skill))


static func _special(key: String, fallback: Variant) -> Variant:
	return BattleArena.data().get("special", {}).get(key, fallback)


## `id`'s school's colour, or `fallback` when its school has none of its own.
func _colour_of(id: StringName, fallback: Color) -> Color:
	var skill: StringName = _schools.get(id, &"")
	return school_colour(skill) if school_named(skill) else fallback


## The colour of `id`'s school (the default school's for one with none).
func school_colour_of(id: StringName) -> Color:
	return _colour_of(id, school_colour(&"default"))


## A special that strikes opens: for `seconds` (the controller holds the lines that long)
## `actor_id` gathers its 气 in a light of its school's colour, the ring is lit and the camera
## pushes in a little, to come back as the moment ends.
func special_gather(actor_id: StringName, seconds: float) -> void:
	var model: Node3D = _model(actor_id)
	if model == null or model.get_parent() == null or seconds <= 0.0:
		return
	var colour: Color = _colour_of(actor_id, school_colour(&"default"))
	_charge(model, seconds, colour)
	if BattlePace.hit_flash:
		var turn: Tween = _new_tween().set_parallel(true)
		var breath: Node3D = BattleSchoolMotifs.gather(model, turn, colour, seconds)
		_effects.append(breath)
		_effect_tweens[breath] = turn
		turn.chain().tween_callback(_drop_effect.bind(breath))
	_flare_stage()
	_light("SpecialLight", model.get_parent(), model.position + Vector3.UP * 1.3, colour, _special("light", {}), seconds * 1.4)
	# A short moment (seen before, or under 自动) has no push: in and out so fast reads as a jerk.
	if seconds >= _seconds(_feel().special_title_seconds) * float(_special("push_from", 0.5)):
		_push(seconds, contact_point(actor_id))


## A light of `colour` under `parent` at `at` for `seconds`, up and down again (`data`: its
## energy and range).
func _light(light_name: String, parent: Node3D, at: Vector3, colour: Color, data: Dictionary, seconds: float) -> void:
	# 手机稳 30 帧: not on a phone's 低 (GraphicsQuality.stage_lights); the charge still shows.
	if not GraphicsQuality.stage_lights():
		return
	var light := OmniLight3D.new()
	light.name = light_name
	light.light_color = colour
	light.omni_range = float(data.get("range", 4.5))
	light.light_energy = 0.0
	light.shadow_enabled = false
	light.position = at
	parent.add_child(light)
	_effects.append(light)
	var tween: Tween = _new_tween()
	_effect_tweens[light] = tween
	tween.tween_method(_light_step.bind(light, float(data.get("energy", 2.4))), 0.0, 1.0, seconds)
	tween.tween_callback(_drop_effect.bind(light))


## One moment `t` (0..1) of a special's light (`light` may be gone with its figure): up in
## the first fifth, held, down over the last quarter.
func _light_step(t: float, light: Variant, energy: float) -> void:
	if not is_instance_valid(light):
		return
	(light as OmniLight3D).light_energy = energy * minf(clampf(t / 0.2, 0.0, 1.0), clampf((1.0 - t) / 0.25, 0.0, 1.0))


## The camera a little nearer for `seconds`, then back where it stood (not once the fight's
## last blow has drawn it in, nor while a push is under way).
func _push(seconds: float, pivot: Vector3) -> void:
	var share: float = float(_special("push", 0.94))
	var ease: float = _seconds(_feel().battle_zoom_seconds)
	if view == null or not is_instance_valid(view) or _final_zoomed or _pushed or ease <= 0.0 or share >= 1.0 or share <= 0.0:
		return
	if _punch_tween != null and _punch_tween.is_valid():
		_punch_tween.kill()
	_punch_power = 0.0
	_pushed = true
	view.nudge(share, minf(ease, seconds * 0.5), pivot)
	# Use the same real seconds as the cut-in, even if the previous blow is still slowing.
	_push_tween = create_tween()
	_push_tween.tween_interval(seconds)
	_push_tween.tween_callback(_push_back)


func _push_back() -> void:
	if not _pushed:
		return
	_pushed = false
	if view != null and is_instance_valid(view):
		view.nudge(1.0, _seconds(_feel().battle_zoom_seconds) * 0.6)


## Whether the camera is pushed in for a special now (tests).
func pushed() -> bool:
	return _pushed


## A special's blow has landed on `id`: the figure of `actor_id`'s school round it.
func _motif(id: StringName, actor_id: StringName, direction: Vector3) -> void:
	var model: Node3D = _model(id)
	var seconds: float = _seconds(_feel().scene_dust_seconds) * float(_special("motif", 2.4))
	if model == null or model.get_parent() == null or seconds <= 0.0:
		return
	var look: Dictionary = school_look(_schools.get(actor_id, &""))
	var tween: Tween = _new_tween().set_parallel(true)
	var motif: Node3D = BattleSchoolMotifs.play(model.get_parent(), tween, String(look.get("motif", "ring")), Color(String(look.get("colour", "ffd98a"))), model.position, direction, seconds, _dust_rng)
	_effects.append(motif)
	_effect_tweens[motif] = tween
	tween.chain().tween_callback(_drop_effect.bind(motif))


# --- 战斗运功: an exert's or a spell's art --------------------------------------------------------


## The look of the art `key` ("exert/recover", "cast/netherbolt": battle_stage.json `arts`): its
## own, else its sort's ("exert", "cast"), else none.
static func art_look(key: StringName) -> Dictionary:
	var arts: Dictionary = BattleArena.data().get("arts", {})
	var look: Variant = arts.get(String(key), arts.get(String(key).get_slice("/", 0)))
	return look if look is Dictionary else {}


## The exert or spell `line` tells shows in the scene (DECISIONS「战斗运功」): its figure of
## glowing blocks (BattleArts) in its colour about the one who does it — or about the one it is
## for (`on_target`: 疗伤他人), or flown at the one it is aimed at — a light of that colour, the
## doer's stance (`pose`), the ground's answer (`stage`: jolt — a ripple from the ring / flare — the ring lit), and the flinch of one it
## reached and took. An art may need someone there to be aimed at (`needs`: aim) or to have taken
## (`needs`: took), and name another to show when it has not (`otherwise`: a 召天将 that brought
## nobody is the words alone). False when there is nothing to show (no such art, its need not
## met, no figure, the feel off).
func play_art(line: BattleNarrationLine) -> bool:
	var look: Dictionary = art_look(line.art)
	var me: Node3D = _model(line.actor_id)
	var arts: Dictionary = BattleArena.data().get("arts", {})
	var need: String = String(look.get("needs", ""))
	if (need == "aim" and _model(line.art_target) == null) or (need == "took" and not line.art_landed):
		look = art_look(StringName(String(look.get("otherwise", ""))))
	var seconds: float = _seconds(_feel().scene_dust_seconds) * float(look.get("seconds", arts.get("seconds", 3.2)))
	if look.is_empty() or me == null or me.get_parent() == null or seconds <= 0.0:
		return false
	var kind: String = String(look.get("kind", "swirl"))
	var colour := Color(String(look.get("colour", "ffd98a")))
	var parent: Node3D = me.get_parent()
	var you: Node3D = _model(line.art_target)
	var at: Vector3 = me.position
	var to: Vector3 = parent.to_local(you.global_position) if you != null else at + _direction(me, null) * 2.2
	var landed: bool = line.art_landed and you != null
	if bool(look.get("on_target", false)) and you != null:
		at = to
	var tween: Tween = _new_tween().set_parallel(true)
	var art: Node3D = BattleArts.play(parent, tween, kind, colour, at, to, seconds, _dust_rng, landed, look)
	art.name = "Art"
	art.set_meta(&"art", line.art)
	_effects.append(art)
	_effect_tweens[art] = tween
	tween.chain().tween_callback(_drop_effect.bind(art))
	var glow: Dictionary = arts.get("light", {})
	if float(glow.get("energy", 0.0)) > 0.0:
		_light("ArtLight", parent, at + Vector3.UP * 1.3, colour, glow, seconds)
	var person: Person = me as Person
	var pose: String = String(look.get("pose", ""))
	if person != null and Person.REACTIONS.has(pose):
		var limb: Tween = _limb(line.actor_id)
		limb.tween_callback(_react.bind(line.actor_id, pose, 0.0))
		limb.tween_property(person, "react_amount", 1.0, seconds * 0.2).set_ease(Tween.EASE_OUT)
		limb.tween_interval(seconds * 0.45)
		limb.tween_property(person, "react_amount", 0.0, seconds * 0.3).set_ease(Tween.EASE_IN_OUT)
	match String(look.get("stage", "")):
		"jolt":
			_jolt_stage(line.actor_id, true)
		"flare":
			_flare_stage()
	var reach: float = float(BattleArts.REACHES.get(kind, 0.0)) * seconds
	if reach > 0.0 and landed:
		_art_tweens = _art_tweens.filter(func(waiting: Tween) -> bool: return waiting.is_valid() and waiting.is_running())
		var struck: Tween = _new_tween()
		_art_tweens.append(struck)
		struck.tween_interval(reach)
		struck.tween_callback(_art_struck.bind(line.art_target))
	return true


## How many an art is on its way to now (tests).
func arts_waiting() -> int:
	return _art_tweens.filter(func(waiting: Tween) -> bool: return waiting.is_valid() and waiting.is_running()).size()


## An art has reached `id` and took: it flinches in a flash (the figure may be gone by then).
func _art_struck(id: StringName) -> void:
	var model: Node3D = _model(id)
	if model == null:
		return
	_flash(model, FLASH_HIT, _seconds(_feel().scene_flash_seconds) * 2.0)
	var person: Person = model as Person
	if person == null:
		return
	var limb: Tween = _limb(id)
	limb.tween_callback(_react.bind(id, "hit", 0.7))
	limb.tween_interval(_seconds(_feel().scene_step_seconds))
	limb.tween_property(person, "react_amount", 0.0, maxf(0.01, _seconds(_feel().scene_return_seconds))).set_ease(Tween.EASE_OUT)


# --- 战斗特效: the light of a swing, what is thrown, the chips, the ground -------------------------


static func _impact(key: String) -> Dictionary:
	var block: Variant = BattleArena.data().get("impact", {}).get(key, {})
	return block if block is Dictionary else {}


## The colour of the light a blow's weapon leaves: a special's gold, else by the wound it deals
## (battle_stage.json moves.colours), else the plain one.
static func trail_colour(line: BattleNarrationLine) -> Color:
	var trail: Dictionary = _impact("trail")
	var hex: String = String(trail.get("plain", "f4f1e6"))
	if line.in_special:
		hex = String(trail.get("special", hex))
	else:
		hex = String(BattleArena.data().get("moves", {}).get("colours", {}).get(line.damage_type, hex))
	return Color(Color(hex), float(trail.get("alpha", 0.6)))


## How many dark chips fly off one hit in a fight of `mode` (battle_stage.json impact.blood by
## the fight's look: none in a 切磋 or a 拆招).
static func blood_for(mode: int) -> int:
	return int(_impact("blood").get(BattleArena.look_for(mode), 0))


## How far a beast leaps at one `apart` away: to within the gap of it, never short of the
## step a blow takes anyway (`step`) nor past its reach.
static func _beast_reach(step: float, apart: float) -> float:
	var beast: Dictionary = _impact("beast")
	return maxf(step, minf(apart - float(beast.get("gap", 0.85)), float(beast.get("reach", 2.4))))


## `id`'s weapon leaves its light for the `seconds` its blow travels (nothing for a bare hand).
func _trail(id: StringName, seconds: float, colour: Color) -> void:
	var person: Person = _model(id) as Person
	var fade: float = _seconds(_feel().afterimage_seconds)
	if person == null or fade <= 0.0 or seconds <= 0.0 or person.get_parent() == null:
		return
	var edge: Array = person.strike_edge()
	if edge.is_empty():
		return
	var trail := BattleSwingTrail.new()
	trail.name = "SwingTrail"
	trail.source = edge[0]
	# The outer part of the edge: a band of light, not a filled fan.
	trail.from = (edge[1] as Vector3).lerp(edge[2], float(_impact("trail").get("inner", 0.5)))
	trail.to = edge[2]
	trail.colour = colour
	trail.sampling = seconds
	trail.fade = fade
	person.get_parent().add_child(trail)
	_effects.append(trail)
	var tween: Tween = _new_tween()
	_effect_tweens[trail] = tween
	tween.tween_interval(seconds + fade + 0.05)
	tween.tween_callback(_drop_effect.bind(trail))


## What `id` throws flies from its hand to `target_id`'s chest within `seconds` (the blow's
## travel): gone as it hits, on past one who dodged, spun up and away off a parry.
func _throw(id: StringName, target_id: StringName, outcome: int, seconds: float, at: Vector3 = Vector3.INF) -> void:
	var me: Node3D = _model(id)
	var you: Node3D = _model(target_id)
	if me == null or me.get_parent() == null or seconds <= 0.0:
		return
	var thrown: Dictionary = _impact("thrown")
	var from: Vector3 = (me as Person).striking_hand() if me is Person else me.global_position + Vector3.UP
	var to: Vector3 = you.global_position + Vector3.UP * (1.0 if you is Person else 0.45) if you != null else from + _direction(me, null) * 2.0
	if at.is_finite():
		to = at
	var way: Vector3 = (to - from).normalized() if to.distance_squared_to(from) > 0.0001 else Vector3.FORWARD
	var dart := Node3D.new()
	dart.name = "Thrown"
	dart.top_level = true
	me.get_parent().add_child(dart)
	dart.global_position = from
	if absf(way.dot(Vector3.UP)) < 0.99:
		dart.look_at(from + way, Vector3.UP)
	_effects.append(dart)
	var length: float = float(thrown.get("length", 0.24))
	for part: Array in [[Vector3(0.035, 0.035, length), Vector3.ZERO, Color("d8dce0")], [Vector3(0.06, 0.06, 0.05), Vector3(0, 0, length * 0.5), Color("a8322a")]]:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = part[2]
		material.render_priority = VoxelBackdrop.OVER_BACKDROP
		box.material = material
		mesh.mesh = box
		mesh.position = part[1]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dart.add_child(mesh)
	var tween: Tween = _new_tween()
	_effect_tweens[dart] = tween
	tween.tween_property(dart, "global_position", to, seconds)
	match outcome:
		CombatAttackResult.Outcome.DODGE:
			_together(tween).tween_property(dart, "global_position", to + way * float(thrown.get("past", 1.6)), seconds * 0.8)
			tween.tween_property(dart, "scale", Vector3.ONE * 0.05, seconds * 0.8).set_ease(Tween.EASE_IN)
			tween.set_parallel(false)
		CombatAttackResult.Outcome.PARRY:
			_together(tween).tween_property(dart, "global_position", to + Vector3.UP * 1.1 - way * 0.6, seconds * 1.6).set_ease(Tween.EASE_OUT)
			tween.tween_property(dart, "rotation:x", dart.rotation.x + TAU * 1.5, seconds * 1.6)
			tween.tween_property(dart, "scale", Vector3.ONE * 0.05, seconds * 1.6).set_ease(Tween.EASE_IN)
			tween.set_parallel(false)
	tween.tween_callback(_drop_effect.bind(dart))


## Chips fly off `id` as it is hit, on the blow's way (`direction`) and up, and fall: the
## colours of its coat (a beast's: the plain one), `blood_chips` dark ones among them; more for a 重.
func _chips(id: StringName, direction: Vector3, heavy: bool) -> void:
	var model: Node3D = _model(id)
	var data: Dictionary = _impact("chips")
	var seconds: float = _seconds(_feel().scene_dust_seconds) * CHIP_FLIGHT
	var count: int = int(data.get("heavy_count" if heavy else "count", 5))
	if model == null or model.get_parent() == null or seconds <= 0.0 or count + blood_chips <= 0:
		return
	var burst := Node3D.new()
	burst.name = "Chips"
	burst.position = model.position + Vector3.UP * (1.0 if model is Person else 0.45)
	if model is VoxelBeast:
		burst.position = (model.get_parent() as Node3D).to_local(contact_point(id))
	model.get_parent().add_child(burst)
	_effects.append(burst)
	var shades: Array[Color] = []
	var cloth := Color(String(data.get("plain", "b8a080")))
	if model is Person and Color.html_is_valid((model as Person).coat):
		cloth = Color((model as Person).coat)
	for index: int in count:
		shades.append(cloth.lightened(0.3) if index % 2 == 1 else cloth)
	var blood: Array = _impact("blood").get("colours", ["b3261e"])
	for index: int in blood_chips:
		shades.append(Color(String(blood[index % blood.size()])))
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * float(data.get("size", 0.1))
	var side := Vector3(-direction.z, 0.0, direction.x)
	var gravity: float = float(data.get("gravity", 14.0))
	var floor_y: float = 0.04 - burst.position.y
	var tween: Tween = _new_tween().set_parallel(true)
	_effect_tweens[burst] = tween
	# Each chip's flight: [the chip, the way it flies, how it spins].
	var flights: Array[Array] = []
	for shade: Color in shades:
		var chip := MeshInstance3D.new()
		chip.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = shade
		material.roughness = 1.0
		chip.material_override = material
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		burst.add_child(chip)
		var velocity: Vector3 = (
			direction * float(data.get("speed", 2.4)) * _dust_rng.randf_range(0.35, 1.0)
			+ side * float(data.get("spread", 0.9)) * _dust_rng.randf_range(-1.0, 1.0)
			+ Vector3.UP * float(data.get("rise", 2.0)) * _dust_rng.randf_range(0.45, 1.0)
		)
		flights.append([chip, velocity, Vector3(_dust_rng.randf_range(-9.0, 9.0), _dust_rng.randf_range(-9.0, 9.0), 0.0)])
		tween.tween_property(chip, "scale", Vector3.ONE * 0.25, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_method(_fly_chips.bind(burst, flights, gravity, floor_y), 0.0, seconds, seconds)
	tween.chain().tween_callback(_drop_effect.bind(burst))


## The chips of `burst` `t` seconds into their flight (the burst may be gone with the one it
## flew off): each on its way, pulled down, never under the ground, turning as it goes.
func _fly_chips(t: float, burst: Variant, flights: Array, gravity: float, floor_y: float) -> void:
	if not is_instance_valid(burst):
		return
	for flight: Array in flights:
		var chip: Node3D = flight[0]
		var at: Vector3 = (flight[1] as Vector3) * t + Vector3.DOWN * 0.5 * gravity * t * t
		at.y = maxf(at.y, floor_y)
		chip.position = at
		chip.rotation = (flight[2] as Vector3) * t


## The fight's ground, when its ring is drawn (`stage`: the controller hands over the opening's).
func _stage() -> BattleArena:
	return stage if stage != null and is_instance_valid(stage) and stage.is_inside_tree() else null


## A ripple goes out from the ring as a blow with weight lands on `id` (a 重: slower, so wider).
func _jolt_stage(id: StringName, heavy: bool) -> void:
	var base: BattleArena = _stage()
	var seconds: float = _seconds(_feel().scene_dust_seconds)
	if base == null or _model(id) == null or seconds <= 0.0:
		return
	var data: Dictionary = _impact("stage")
	base.ripple(seconds * float(data.get("ripple", 1.0)) * (float(data.get("heavy_ripple", 1.4)) if heavy else 1.0))


## 战斗观感 B: the moment a blow lands with weight — the camera punches in and the map round the
## fight goes darker for the freeze and a little after, and the panel is told to draw its burst.
func _burst(line: BattleNarrationLine, fatal: bool, stop: float, first: bool) -> void:
	var seconds: float = _seconds(_feel().impact_burst_seconds)
	if seconds <= 0.0:
		return
	var data: Dictionary = _impact("burst")
	var powers: Dictionary = data.get("powers", {})
	var power: float = float(powers.get("fatal" if fatal else "special" if line.in_special else "heavy", 1.0))
	var base: BattleArena = _stage()
	if base != null:
		base.pulse(float(data.get("dark", 0.3)) * power, stop + seconds * 0.2, seconds * 0.7, float(data.get("close", 0.0)) * minf(power, 1.0))
	# In a crowd a felling blow can be the first of many. Give back the frame after
	# the slow motion so the player can see (and select) everyone still standing.
	var focus: Dictionary = _impact("focus")
	var slowing: Dictionary = data.get("slow", {}) if fatal else focus
	var stretch: float = seconds * float(slowing.get("seconds", 0.0)) if fatal or first else 0.0
	if not line.in_special or first or fatal:
		_punch(_impact_zoom(line, fatal), stop + maxf(seconds * 0.25, stretch * 0.75), seconds * 0.6, contact_point(line.target_id), power)
	# The ground thrown out round the one struck, a white light where it landed, the camera shaken
	# the way the blow went (not with the setting's 闪光 off).
	_shock(line.target_id, power, seconds * float(data.get("shock", {}).get("seconds", 0.7)))
	var struck: Node3D = _model(line.target_id)
	if struck != null and struck.get_parent() != null:
		_light("ImpactLight", struck.get_parent(), struck.position + Vector3.UP * 1.1, Color(String(data.get("light_colour", "fff4dc"))), data.get("light", {}), stop + seconds * 0.6)
	var striker: Node3D = _model(line.actor_id)
	# The camera shaken the way the blow went, only for a special's blow and a felling one (a 重
	# has the freeze; not with the setting's 闪光 off).
	if power > 1.0 and BattlePace.hit_flash and view != null and is_instance_valid(view) and view.camera != null and striker != null and struck != null:
		var way: Vector3 = _direction(striker, struck)
		view.shake(float(data.get("shake", 0.08)) * (power - 1.0), stop + seconds * 0.3, Vector2(way.dot(view.camera.basis.x), way.dot(view.camera.basis.y)))
	# A many-hit special gets one slow beat, even when the next blow lands in its
	# freeze. Only the actual fall may supersede the shorter pause.
	if fatal or (first and (_slow_tween == null or not _slow_tween.is_valid())):
		slow(float(slowing.get("pace", 1.0)), stop, stretch)
	impact.emit(line, power, fatal)


## Every tween of the show is made here, at the pace the show runs at now.
func _new_tween() -> Tween:
	var tween: Tween = create_tween()
	if _slow < 1.0:
		tween.set_speed_scale(_slow)
	_made = _made.filter(func(running: Tween) -> bool: return running.is_valid())
	_made.append(tween)
	return tween


## 战斗观感 B: the felling blow in slow motion — `after` real seconds from now (its freeze), all that
## moves in the show (and the fall of the one felled) runs at `pace` of its speed for `seconds`
## real seconds, then as before.
func slow(pace: float, after: float, seconds: float) -> void:
	if pace >= 1.0 or pace <= 0.0 or seconds <= 0.0:
		return
	if _slow_tween != null and _slow_tween.is_valid():
		_slow_tween.kill()
	_slow_tween = create_tween()
	_slow_tween.tween_interval(maxf(after, 0.001))
	_slow_tween.tween_callback(_set_pace.bind(pace))
	_slow_tween.tween_interval(seconds)
	_slow_tween.tween_callback(_unslow)


func _set_pace(pace: float) -> void:
	_slow = pace
	for tween: Tween in _made:
		if tween.is_valid():
			tween.set_speed_scale(pace)
	if view != null and is_instance_valid(view):
		view.fall_pace = pace


func _unslow() -> void:
	if _slow >= 1.0:
		return
	_set_pace(1.0)


## The pace the show runs at now (1 but in a felling blow's slow motion; tests).
func pace_now() -> float:
	return _slow


## The colour of the blow being played (its trail's; a special's in the school's).
func blow_colour(line: BattleNarrationLine) -> Color:
	var colour: Color = trail_colour(line)
	return Color(_colour_of(line.actor_id, colour), colour.a) if line.in_special else colour


## 战斗观感 B: a 重's rush leaves afterimages behind it in the school's 气 colour — three along
## the lunge (`after` seconds from now, `seconds` long), each fading as the next is left.
func _rush_ghosts(id: StringName, model: Node3D, after: float, seconds: float) -> void:
	var count: int = int(_impact("burst").get("rush_ghosts", 3))
	if count <= 0 or seconds <= 0.0 or _seconds(_feel().afterimage_seconds) <= 0.0 or _seconds(_feel().impact_burst_seconds) <= 0.0:
		return
	var colour: Color = Color(_colour_of(id, Color(GHOST.r, GHOST.g, GHOST.b)), 0.45)
	var tween: Tween = _new_tween()
	_rush_tweens = _rush_tweens.filter(func(running: Tween) -> bool: return running.is_valid() and running.is_running())
	_rush_tweens.append(tween)
	tween.tween_interval(maxf(after, 0.001))
	for index: int in count:
		tween.tween_interval(seconds * (0.3 if index == 0 else 0.6 / float(count)))
		tween.tween_callback(_ghost.bind(model, colour, 1.6))


## The ground thrown out round the one struck: a ring of small pieces flung along the ground from
## its feet, `power` wide, shrinking away as they go — what they are by the ground it stands on
## (战斗观感 C; `shock.grounds`: leaves off grass, dust off earth, chips off paving, splinters off
## a wooden floor, spray off water), pale flecks where no entry names the ground.
func _shock(id: StringName, power: float, seconds: float) -> void:
	var model: Node3D = _model(id)
	var data: Dictionary = shock_on(_impact("burst").get("shock", {}), _ground_under(model))
	var count: int = int(data.get("count", 16))
	if model == null or model.get_parent() == null or seconds <= 0.0 or count <= 0:
		return
	var ring := Node3D.new()
	ring.name = "Shock"
	ring.position = model.position
	ring.set_meta(&"ground", String(data.get("ground", "")))
	model.get_parent().add_child(ring)
	_effects.append(ring)
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * float(data.get("size", 0.14))
	var fade: bool = bool(data.get("fade", false))
	var materials: Array[StandardMaterial3D] = []
	for colour: String in [String(data.get("colour", "f6ecd6")), String(data.get("second", data.get("colour", "f6ecd6")))]:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(colour)
		material.render_priority = VoxelBackdrop.OVER_BACKDROP
		if fade:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materials.append(material)
	var reach: float = float(data.get("reach", 1.6)) * (0.7 + 0.3 * power)
	var lift: float = float(data.get("lift", 0.0))
	var shape: Array = data.get("shape", [1.6, 0.5, 0.7])
	var from := Vector3(float(shape[0]), float(shape[1]), float(shape[2]))
	var grow: float = float(data.get("grow", 0.2))
	var spin: float = float(data.get("spin", 0.0))
	var tween: Tween = _new_tween().set_parallel(true)
	_effect_tweens[ring] = tween
	for index: int in count:
		var mote := MeshInstance3D.new()
		mote.mesh = mesh
		mote.material_override = materials[index % 2]
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle: float = TAU * (float(index) + _dust_rng.randf_range(-0.25, 0.25)) / float(count)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		mote.position = out * 0.3 + Vector3.UP * 0.08
		mote.rotation.y = -angle
		mote.scale = from
		ring.add_child(mote)
		var far: float = reach * _dust_rng.randf_range(0.8, 1.15)
		tween.tween_property(mote, "position:x", out.x * far, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
		tween.tween_property(mote, "position:z", out.z * far, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
		if lift > 0.0:
			# Up and down again as it flies.
			var high: float = lift * _dust_rng.randf_range(0.6, 1.2)
			tween.tween_property(mote, "position:y", 0.08 + high, seconds * 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tween.tween_property(mote, "position:y", 0.06, seconds * 0.65).set_delay(seconds * 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		if spin != 0.0:
			tween.tween_property(mote, "rotation:x", spin * _dust_rng.randf_range(0.6, 1.4), seconds)
		tween.tween_property(mote, "scale", from * grow, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if fade:
		for material: StandardMaterial3D in materials:
			tween.tween_property(material, "albedo_color:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_drop_effect.bind(ring))


## The kind of ground under `model` ("" unknown: no view, off the map).
func _ground_under(model: Node3D) -> String:
	if model == null or not model.is_inside_tree() or view == null or not is_instance_valid(view) or view.geometry == null:
		return ""
	var at: Vector3 = model.global_position
	return view.geometry.ground_kind(Vector2(at.x, at.z) * VoxelMapGeometry.UNIT)


## The shock's numbers on `ground`: `shock` with the entry of its `grounds` that names the kind
## laid over it (and `ground` the kind it matched, "" none).
static func shock_on(shock: Dictionary, ground: String) -> Dictionary:
	var merged: Dictionary = shock.duplicate()
	merged.erase("grounds")
	merged["ground"] = ""
	for entry: Dictionary in shock.get("grounds", []):
		if (entry.get("kinds", []) as Array).has(ground):
			merged.merge(entry, true)
			merged.erase("kinds")
			merged["ground"] = ground
			break
	return merged


static func _impact_zoom(line: BattleNarrationLine, fatal: bool) -> float:
	var normal: float = float(_impact("burst").get("zoom", 0.85))
	if not fatal and not line.in_special:
		return normal
	return float(_impact("focus").get("fatal" if fatal else "special", normal))


## Start moving during the lunge so the main camera move finishes before the impact
## ink is placed. Nothing more to do for later strikes in the same rush.
func _approach(line: BattleNarrationLine, fatal: bool, travel: float) -> void:
	if travel <= 0.0 or punched() or _pushed or _feel().battle_zoom_seconds <= 0.0:
		return
	var share: float = lerpf(1.0, _impact_zoom(line, fatal), float(_impact("focus").get("approach", 0.7)))
	view.nudge(share, travel, contact_point(line.target_id))


## Hold one framing through a rapid combination. A heavier blow may take over;
## a lesser blow elsewhere in the crowd cannot drag the camera away.
func _punch(share: float, hold: float, back: float, pivot: Vector3, power: float) -> void:
	if not is_instance_valid(view) or _feel().battle_zoom_seconds <= 0.0 or _pushed or share >= 1.0 or share <= 0.0 or power <= _punch_power:
		return
	if _punch_tween != null and _punch_tween.is_valid():
		_punch_tween.kill()
	_punch_power = power
	var snap: float = _seconds(_feel().hit_stop_seconds) * 0.5
	view.nudge(share, snap, pivot)
	# Camera, hit-stop and the timer ending slow motion all use real seconds.
	_punch_tween = create_tween()
	_punch_tween.tween_interval(snap + hold)
	_punch_tween.tween_callback(func() -> void:
		_punch_power = 0.0
		if view != null and is_instance_valid(view) and not _pushed:
			view.nudge(1.0, back))


## Whether the camera is punched in for a blow now (tests).
func punched() -> bool:
	return _punch_power > 0.0


## The ring lit in its look's glow (a special's opening, a felling blow).
func _flare_stage() -> void:
	var base: BattleArena = _stage()
	var seconds: float = _seconds(_feel().scene_windup_seconds) * 2.0
	if base != null and seconds > 0.0:
		base.flare(float(_impact("stage").get("flare", 1.3)), seconds)


## An effect's time is up (its tween's last step; the effect may be gone with end() already).
func _drop_effect(effect: Variant) -> void:
	if not is_instance_valid(effect):
		return
	_effects.erase(effect)
	_effect_tweens.erase(effect)
	(effect as Node3D).queue_free()


## Every drawn part under `node`.
static func _parts(node: Node) -> Array[GeometryInstance3D]:
	var parts: Array[GeometryInstance3D] = []
	for child: Node in node.get_children():
		if child is GeometryInstance3D:
			parts.append(child)
		parts.append_array(_parts(child))
	return parts


## The effects standing now (tests).
func effect_count() -> int:
	return _effects.size()


# --- time and the camera ---------------------------------------------------------------------


func _feel() -> FeelDefinition:
	return GameContent.catalog().pacing().feel


## The feel's seconds at the 战斗速度 and the strip's pace.
func _seconds(feel_seconds: float) -> float:
	return BattlePace.real_seconds(feel_seconds) * pace if feel_seconds > 0.0 else 0.0


func _zoom(factor: float) -> void:
	var seconds: float = _feel().battle_zoom_seconds
	if seconds <= 0.0 or view == null or not is_instance_valid(view):
		return
	view.set_zoom(factor, _seconds(seconds))
	zoom_moves += 1
