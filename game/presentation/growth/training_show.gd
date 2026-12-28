class_name TrainingShow
extends Node

## 练功演出 (DECISIONS「练功演出」): what a continuous 练习 / 请教 / 打坐 / 冥思 / 修行 shows on the
## map while its window stands aside (TrainingProgress): the player's own figure at it where it
## stands — the fight's guard and strokes (打斗动作: BattleDuelTake) with the skill's weapon and its school's
## light, the fight's dodge or parry, or seated cross-legged with its 气 climbing about it — and for 请教
## the master showing the stroke a moment ahead (one seated or stone talks instead).
## The figures are the view's own (WorldVoxelView.actors); this only moves their limbs, as the
## fight's show does, and puts them back. Presentation only: it reads nothing of the run but
## what it is, takes no step of it and changes nothing saved.
## 练功 三 (kept by DECISIONS「请教一页」): a school's art is drilled its own way (growth.json
## training.drills, by the skill): a round of beats — a stroke (a step forward with it), an answer held (a parry, a blow taken, the hand on the hilt), a pause — so 候隙 guards,
## waits half a beat and strikes, 抢压 presses in step by step, 按刀 holds and strikes once. The
## master either shows the same round a moment ahead or feeds it (training.drill_pair "feed":
## the blow the student answers, a parry under the student's stroke, a step back before the one
## pressing in): near enough to each other, with nothing between them, each such beat is one exchange, blade
## on blade; else each does its own side of it in the air. A skill with no drill is stroke after stroke.
## 跟师父学 (DECISIONS「跟师父学」): each beat is one of the art's moves (TrainingMoves): the figure
## strikes as the fight strikes with a move of that kind, a 守 one is held as an answer, and what is
## under way is told as it begins (move_shown), with the school's seal as a beat wins it (seal_lit),
## for TrainingHud. The first time an art with moves of its own is learned the master goes through
## all of them first, one after another, the student watching (`form` "first").

## A move begins: the one training's (`mine`) or the master's, for `seconds`; `named`: its name is
## told with it (the master going through the art).
signal move_shown(mine: bool, piece: BattleMoveRow.Piece, seconds: float, named: bool)
## The school's seal lights (a beat won it), or goes dark (the stroke after spent it).
signal seal_lit(on: bool)
## The master has shown `piece` to one learning the art: it is theirs now.
signal move_taught(piece: BattleMoveRow.Piece)

const Person = preload("res://presentation/voxel/actors/voxel_person.gd")

const FORM_STRIKE: String = "strike"
const FORM_REACT: String = "react"
const FORM_SIT: String = "sit"
const FORM_STUDY: String = "study"
const FORMS: Array[String] = [FORM_STRIKE, FORM_REACT, FORM_SIT, FORM_STUDY]
## What a drill's beat does: a stroke, an answer held (one of ANSWERS), a pause on guard.
const BEAT_STRIKE: String = "strike"
const BEAT_REACT: String = "react"
const BEAT_HOLD: String = "hold"
const BEATS: Array[String] = [BEAT_STRIKE, BEAT_REACT, BEAT_HOLD]
## How the master takes part in a drill: showing the round a moment ahead, or feeding it.
const PAIR_FOLLOW: String = "follow"
const PAIR_FEED: String = "feed"
const PAIRS: Array[String] = [PAIR_FOLLOW, PAIR_FEED]
## What an answer is (BattleDuelTake.answer_of()), and those a blow is fed for (the hand on the hilt is held alone).
const ANSWERS: Array[String] = ["parry", "dodge", "hit", "gather"]
const FED_ANSWERS: Dictionary[String, int] = {"parry": CombatAttackResult.Outcome.PARRY, "hit": CombatAttackResult.Outcome.HIT, "dodge": CombatAttackResult.Outcome.DODGE}
## A stroke's parts, as shares of its time: drawn back, held, struck, held; the rest back on guard. A drill's
## beat; a fed blow in the air (it lands as the answer to it is up).
const STROKE: Array[float] = [0.22, 0.08, 0.13, 0.15]
const BEAT: Array[float] = [0.26, 0.08, 0.16, 0.18]
const FED: Array[float] = [0.12, 0.02, 0.12, 0.18]
## The strokes of an art with no moves of its own are not all alike: the kind of each in turn.
const KINDS: Array[StringName] = [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.FEINT]
## A pair drills blade on blade this near to each other (voxel units); one nearer than ROOM gives ground for it, each
## half of it. An exchange is told no faster or slower than this.
const IN_REACH := Vector2(1.0, 3.4)
const ROOM: float = 2.2
const EXCHANGE_PACE := Vector2(0.5, 1.15)
## The limbs come on guard and stand down over this long.
const SETTLE: float = 0.25
## One in nothing of its own goes back to where it stands at this pace.
const WALK_BACK: float = 1.6

## What is shown now ({}: nothing): form, weapon / react / colour, drill (form_for()); first: the
## master goes through the art's moves before anything else.
var form: Dictionary = {}
## The moves of the art shown (null or empty: a skill without any).
var moves: TrainingMoves
## Strokes, dodges, parries or risings of the 气 begun so far (tests, kits).
var rounds: int = 0
## The run is over and the stage about to be left: what is under way is finished, nothing new
## begun — but for the first round (a run of a step or two is over before the figure is on guard:
## it still gets its one stroke, its one rising of the 气).
var closing: bool = false
## The run rests by itself on the way (自动歇): rest().
var _resting: bool = false
var _view: WorldVoxelView
var _player: Person
var _teacher: Person
## The master shows the stroke itself (it stands and has hands); else it talks.
var _teacher_strikes: bool = false
var _colour: Color = Color.WHITE
var _clock: float = 0.0
var _next: float = 0.0
var _zoom_before: float = -1.0
## 战斗界面重做 包 3 (计划八.1): the show is seen through the fight's lens (BattleLens.hold():
## the show it holds on the view, empty when it does not).
var _lens_show: Dictionary = {}
## What each figure does by itself now (its instance id -> its part), the exchange of the two, and what is due:
## [by the show's clock, what to call], in order.
var _solos: Dictionary[int, BattleDuelTake.Part] = {}
var _exchange: BattleDuelTake
var _due: Array[Array] = []
var _effects: Array[Node] = []
var _rng := RandomNumberGenerator.new()
## Where each figure a drill moves stood on its own spot (instance id -> its model's place).
var _home: Dictionary[int, Vector3] = {}
## The two stand as far apart as an exchange asks for (ROOM), each a little off its own spot.
var _apart: bool = false
## Those still on their way back to their own spots after the show (instance id -> [tween, spot]).
var _homeward: Dictionary[int, Array] = {}
## The figures turned to face each other for a fed drill (WorldVoxelView.turn_actor()).
var _turned: Array[StringName] = []
## The status card's share of the screen (lens_band()).
var card := Rect2()
var _player_id: StringName = &""
var _teacher_id: StringName = &""
## The moves the master has still to go through.
var _to_show: Array[BattleMoveRow.Piece] = []
## The school's seal as the beats scheduled so far leave it.
var _seal: bool = false


## How a run of `kind` is shown: `skill` the skill a step improves (null for cultivation),
## `use_id` the use it is practised as (练习), `wielded` the skill of the weapon in the player's
## hand ("" none). {} when growth.json says nothing for it.
static func form_for(kind: TrainingRun.Kind, skill: SkillDefinition, use_id: StringName, wielded: StringName = &"") -> Dictionary:
	var training: Dictionary = GrowthFx.training()
	var names: Dictionary[TrainingRun.Kind, String] = {
		TrainingRun.Kind.EXERCISE: "exercise", TrainingRun.Kind.MEDITATE: "meditate", TrainingRun.Kind.RESPIRATE: "respirate",
	}
	if names.has(kind):
		var look: Dictionary = training.get("cultivation", {}).get(names[kind], {})
		return {"form": FORM_SIT, "colour": String(look.get("colour", "ffe2a8"))}
	var shown: Dictionary = {}
	if kind == TrainingRun.Kind.PRACTICE:
		shown = _form_of_use(use_id)
	elif skill != null:
		# 请教: a basic skill is its own use; a school's skill is shown as the first use it serves.
		shown = _form_of_use(skill.skill_id)
		for use: StringName in skill.valid_enabled_uses():
			if not shown.is_empty():
				break
			shown = _form_of_use(use)
	if shown.is_empty():
		var fallback: Variant = training.get("forms", {}).get("default", {})
		shown = (fallback as Dictionary).duplicate() if fallback is Dictionary else {}
	if not FORMS.has(String(shown.get("form", ""))):
		return {}
	if shown["form"] == FORM_STRIKE:
		shown["colour"] = BattleSceneShow.school_colour(skill.skill_id if skill != null else &"default").to_html(false)
		# The school's own way of drilling it, where it has one.
		if skill != null and training.get("drills", {}).has(String(skill.skill_id)):
			shown["drill"] = String(skill.skill_id)
	elif shown["form"] == FORM_REACT:
		# A parry is made with what is in the hand.
		shown["weapon"] = String(wielded) if shown.get("react", "") == "parry" else ""
	return shown


## The form of the use `use_id`: a weapon's is a stroke with it; the others are growth.json's.
static func _form_of_use(use_id: StringName) -> Dictionary:
	var key: String = String(use_id)
	if key.is_empty():
		return {}
	var weapons: Dictionary = BattleArena.data().get("moves", {}).get("weapons", {})
	if weapons.has(key):
		return {"form": FORM_STRIKE, "weapon": key}
	var entry: Variant = GrowthFx.training().get("forms", {}).get(key)
	return (entry as Dictionary).duplicate() if entry is Dictionary and key != "default" else {}


## The show begins on `view`: `player_id`'s figure by `shown` (form_for()), `teacher_id`'s with
## it (&"" none). False (nothing shown) without a view, a figure or a form.
func begin(view: WorldVoxelView, player_id: StringName, teacher_id: StringName, shown: Dictionary, with: TrainingMoves = null) -> bool:
	end()
	if view == null or not view.actors.has(player_id) or not FORMS.has(String(shown.get("form", ""))):
		return false
	_player = _person(view, player_id)
	if _player == null:
		return false
	_view = view
	_player_id = player_id
	_teacher_id = teacher_id
	_teacher = _person(view, teacher_id) if not teacher_id.is_empty() else null
	for figure: Person in [_player, _teacher]:
		_arrive(figure)
	_clock = 0.0
	_resting = false
	_take(shown, with)
	var training: Dictionary = GrowthFx.training()
	_zoom_before = view.zoom()
	# The fight's lens, near and low, on the one training and the master; the plain push-in
	# where the view is a fight's already.
	var figures: Array[Node3D] = [view.actors[player_id] as Node3D]
	if is_instance_valid(_teacher) and view.actors.has(teacher_id) and (view.actors[teacher_id] as Node3D).visible:
		figures.append(view.actors[teacher_id] as Node3D)
	_lens_show = BattleLens.hold(view, figures, lens_band(card), float(training.get("zoom_seconds", 0.0)))
	if _lens_show.is_empty():
		view.set_zoom(minf(_zoom_before, float(training.get("zoom", 1.0))), float(training.get("zoom_seconds", 0.0)))
	_face()
	_stance()
	return true


## The run goes on to another skill: the figures leave what they are at and take up `shown` (as
## begin()'s), the camera staying where it is.
func turn_to(shown: Dictionary, with: TrainingMoves = null) -> void:
	if form.is_empty() or not is_instance_valid(_player) or not FORMS.has(String(shown.get("form", ""))):
		return
	_still()
	for figure: Variant in [_player, _teacher]:
		if is_instance_valid(figure):
			(figure as Person).stand_down(SETTLE)
			(figure as Person).sitting = false
			(figure as Person).showing = ""
	_take(shown, with)
	_face()
	_stance()


## What is shown from now on.
func _take(shown: Dictionary, with: TrainingMoves) -> void:
	form = shown
	moves = with
	_teacher_strikes = is_instance_valid(_teacher) and form["form"] == FORM_STRIKE and _teacher.stone.is_empty() and not Person.POSE_LEGS.has(_teacher.pose) and _teacher.pose != Person.LIE
	_colour = Color(String(form.get("colour", "ffd98a")))
	_next = _clock + SETTLE
	rounds = 0
	closing = false
	_apart = false
	_to_show.clear()
	if bool(form.get("first", false)) and moves != null:
		_to_show.assign(moves.pieces)
	if _seal:
		_seal = false
		seal_lit.emit(false)


## A fed drill is a pair's, and one who is shown an art looks at who shows it: the two face each
## other where they stand.
func _face() -> void:
	if not _teacher_strikes or not (fed(form) or not _to_show.is_empty()) or not _turned.is_empty() or not _view.actors.has(_teacher_id):
		return
	var between: Vector3 = (_view.actors[_teacher_id] as Node3D).position - (_view.actors[_player_id] as Node3D).position
	if Vector2(between.x, between.z).length() > 0.01:
		_view.turn_actor(_player_id, atan2(between.x, between.z))
		_view.turn_actor(_teacher_id, atan2(-between.x, -between.z))
		_turned = [_player_id, _teacher_id]


## The limbs stop where they are, and nothing more is to come.
func _still() -> void:
	_due.clear()
	_part()
	for solo: BattleDuelTake.Part in _solos.values():
		solo.let_go()
	_solos.clear()


## The exchange on now is over with.
func _part() -> void:
	if _exchange != null:
		_exchange.events.clear()
		_exchange.me.let_go()
		_exchange.you.let_go()
		_exchange = null


## `what` is called `after` seconds from now.
func _then(after: float, what: Callable) -> void:
	var when: float = _clock + after
	var index: int = _due.size()
	while index > 0 and float(_due[index - 1][0]) > when:
		index -= 1
	_due.insert(index, [when, what])


## What is due happens, and who moves goes on by `delta`.
func _advance(delta: float) -> void:
	while not _due.is_empty() and float(_due[0][0]) <= _clock:
		(_due.pop_front()[1] as Callable).call()
	if _exchange != null:
		_exchange.advance(delta)
		if _exchange != null and _exchange.over():
			_part()
	for key: int in _solos.keys():
		var solo: BattleDuelTake.Part = _solos[key]
		solo.at += delta
		solo.show(solo.at, Vector3.INF)
		if solo.over():
			solo.let_go()
			_solos.erase(key)
	for figure: Variant in [_player, _teacher]:
		if is_instance_valid(figure) and _home.has((figure as Person).get_instance_id()) and not moving(figure == _player):
			(figure as Person).position = (figure as Person).position.move_toward(_ground(figure), WALK_BACK * delta)


## Whether the one training (`mine`), or the master, is in a stroke or an answer now (tests, kits).
func moving(mine: bool) -> bool:
	var person: Person = _player if mine else _teacher
	return is_instance_valid(person) and (_solos.has(person.get_instance_id()) or (_exchange != null and (_exchange.me.figure == person or _exchange.you.figure == person)))


## The exchange the two are in now, null between two and where each drills in the air (tests, kits).
func exchange() -> BattleDuelTake:
	return _exchange


## The share of the screen the figures stand in under the lens (battle_stage.json lens.training):
## over the band the window leaves at the foot. `card`: the share the status card takes: one that comes
## down as far as the heads (a large interface, longer words) has them stand to its right.
static func lens_band(card: Rect2 = Rect2()) -> Rect2:
	var training: Dictionary = BattleLens.data().get("training", {})
	var band: Array = training.get("band", [0.1, 0.12, 0.8, 0.66])
	var out := Rect2(float(band[0]), float(band[1]), float(band[2]), float(band[3]))
	if card.end.y > float(training.get("heads", 0.32)) and card.end.x < 0.7:
		var left: float = maxf(out.position.x, card.end.x)
		out = Rect2(left, out.position.y, out.end.x - left, out.size.y)
	return out


## Whether the show is seen through the fight's lens now (tests, kits).
func lensed() -> bool:
	return not _lens_show.is_empty()


## Whether the form `shown` is a school's drill the master feeds (training.drill_pair).
static func fed(shown: Dictionary) -> bool:
	return not drill_of(shown).is_empty() and String(GrowthFx.training().get("drill_pair", PAIR_FOLLOW)) == PAIR_FEED


## How long the first round of `shown` takes from the show's start, the figures coming on guard
## included: a settled run's show lasts at least this (TrainingProgress), so a school's drill is
## seen whole once. 0 for a form with no drill (its one stroke is short).
static func first_round_seconds(shown: Dictionary) -> float:
	var drill: Dictionary = drill_of(shown)
	if drill.is_empty():
		return 0.0
	var lead: float = 0.0 if fed(shown) else clampf(float(GrowthFx.training().get("teacher_lead", 0.5)), 0.0, 0.9)
	return SETTLE + maxf(0.4, float(drill.get("round", 1.1))) * (1.0 + lead)


## The form `shown` of an art with moves and no drill gone through at the pace of a settled run: one
## move after another (training.stroke), so that several are seen in it.
static func at_pace(shown: Dictionary) -> Dictionary:
	if shown.get("form", "") == FORM_STRIKE and drill_of(shown).is_empty():
		shown["round"] = maxf(0.2, float(GrowthFx.training().get("stroke", 0.5)))
	return shown


func brisk() -> bool:
	return form.has("round") and _to_show.is_empty()


## The time one stroke of at_pace()'s asks for, the master's a moment ahead (`taught`) included.
static func stroke_seconds(taught: bool) -> float:
	var training: Dictionary = GrowthFx.training()
	return maxf(0.2, float(training.get("stroke", 0.5))) * (1.0 + (clampf(float(training.get("teacher_lead", 0.5)), 0.0, 0.9) if taught else 0.0))


## How long `count` moves gone through so take, taking guard included.
static func strokes_seconds(count: int, taught: bool) -> float:
	return SETTLE + maxi(0, count - 1) * maxf(0.2, float(GrowthFx.training().get("stroke", 0.5))) + stroke_seconds(taught)


## How long the master takes over the `count` moves of an art learned for the first time, the last
## one's tile in its slot included.
static func form_seconds(count: int) -> float:
	return SETTLE + count * _form_move() + _form_land()


static func _form_move() -> float:
	return maxf(0.2, float(GrowthFx.training().get("form", {}).get("move", 0.5)))


static func _form_land() -> float:
	return maxf(0.05, float(GrowthFx.training().get("form", {}).get("land", 0.35)))


## The figures take up what the form asks of them: on guard, seated, the master talking.
func _stance() -> void:
	match String(form["form"]):
		FORM_STRIKE, FORM_REACT:
			_player.sitting = false
			# (One the master shows an art to for the first time watches, hands down.)
			if _to_show.is_empty() or not _teacher_strikes:
				_player.take_guard(String(form.get("weapon", "")), SETTLE)
			if _teacher_strikes and is_instance_valid(_teacher):
				_teacher.take_guard(String(form.get("weapon", "")), SETTLE)
		FORM_SIT:
			_player.sitting = true
	if is_instance_valid(_teacher) and not _teacher_strikes:
		_teacher.showing = "teach"


## A run that rests by itself on the way (自动歇; the world goes on meanwhile): the figures put
## their work down and the player's sits the rest out, no 气 rising; the rest over, they take it
## up again.
func rest(on: bool) -> void:
	if on == _resting or form.is_empty() or not is_instance_valid(_player):
		return
	_resting = on
	if not on:
		_stance()
		_next = _clock + SETTLE
		return
	_still()
	_apart = false
	_player.stand_down(SETTLE)
	_player.sitting = true
	if is_instance_valid(_teacher):
		_teacher.stand_down(SETTLE)
		_teacher.showing = ""


func resting() -> bool:
	return _resting


func showing() -> bool:
	return not form.is_empty()


## The show is over: the figures stand as they stood, the camera goes back.
func end() -> void:
	if form.is_empty():
		return
	form = {}
	moves = null
	_to_show.clear()
	_seal = false
	_resting = false
	_still()
	if is_instance_valid(_view) and not _lens_show.is_empty():
		BattleLens.release(_view, _lens_show, float(GrowthFx.training().get("zoom_seconds", 0.0)))
	_lens_show = {}
	_step_home()
	_home.clear()
	# Either may be gone with its map (one freed cannot be handed to a typed variable).
	var figures: Array = [_player, _teacher]
	for index: int in figures.size():
		var figure: Variant = figures[index]
		if is_instance_valid(figure):
			(figure as Person).stand_down(SETTLE)
			(figure as Person).sitting = false
			(figure as Person).showing = ""
	_player = null
	_teacher = null
	if is_instance_valid(_view):
		for id: StringName in _turned:
			_view.release_turn(id)
	_turned.clear()
	# (A view staged by now is a fight's that opened over the show: its camera is its own.)
	if is_instance_valid(_view) and _zoom_before > 0.0 and not _view.staged:
		_view.set_zoom(_zoom_before, float(GrowthFx.training().get("zoom_seconds", 0.0)))
	_view = null
	_zoom_before = -1.0


func _exit_tree() -> void:
	end()
	GrowthFx.clear(_effects)


func _process(delta: float) -> void:
	if form.is_empty():
		return
	if not is_instance_valid(_player) or not is_instance_valid(_view):
		end()
		return
	_clock += delta
	_advance(delta)
	if form.is_empty() or _clock < _next or _resting:
		return
	if not _to_show.is_empty():
		_show_next()
		return
	if closing and rounds > 0:
		return
	var training: Dictionary = GrowthFx.training()
	var round_seconds: float = maxf(0.2, float(form.get("round", training.get("round", 1.1))))
	rounds += 1
	match String(form["form"]):
		FORM_STRIKE:
			var lead: float = clampf(float(training.get("teacher_lead", 0.5)), 0.0, 0.9) * round_seconds if _teacher_strikes else 0.0
			var drill: Dictionary = drill_of(form)
			if not drill.is_empty():
				round_seconds = maxf(0.4, float(drill.get("round", round_seconds)))
				var paired: bool = fed(form) and not _turned.is_empty()
				if paired:
					lead = 0.0
				var beats: Array = cast(drill.get("beats", []), moves)
				_apart = paired and _in_reach()
				if _apart:
					_exchanges(beats, round_seconds)
				else:
					if _teacher_strikes and is_instance_valid(_teacher):
						_drill(_teacher, fed_beats(beats) if paired else beats, round_seconds, false)
					_then(lead, _drill.bind(_player, beats, round_seconds, true))
			else:
				var piece: BattleMoveRow.Piece = moves.strike() if moves != null else null
				if _teacher_strikes and is_instance_valid(_teacher):
					_stroke(_teacher, round_seconds, false, piece)
				# (Begun only then: the student's one before it is not cut short by it.)
				_then(lead, _stroke.bind(_player, round_seconds, true, piece))
				if brisk():
					# One move after another: he is at the next while the student's last one ends.
					lead = 0.0
			_next += round_seconds + lead
		FORM_REACT:
			_answer(_player, String(form.get("react", "dodge")), round_seconds)
			_next += round_seconds
		FORM_SIT:
			var sit: Dictionary = training.get("sit", {})
			_effects = GrowthFx.live(_effects)
			_effects.append_array(GrowthFx.play(self, _player, String(sit.get("art", "swirl")), _colour, float(sit.get("seconds", 1.3)), sit.get("light", {}), _rng))
			_next += maxf(0.3, float(sit.get("every", 1.5)))
		_:
			_next += round_seconds


## The next move of the art the master goes through (the student does, where he cannot: one seated,
## a stone, a book): shown, named, and its tile on its way as the blow is over.
func _show_next() -> void:
	var piece: BattleMoveRow.Piece = _to_show.pop_front()
	var seconds: float = _form_move()
	var by_master: bool = _teacher_strikes and is_instance_valid(_teacher)
	rounds += 1
	_stroke(_teacher if by_master else _player, seconds, not by_master, piece, true)
	_then(seconds * 0.78, func() -> void:
		if not form.is_empty() and moves != null and moves.pieces.has(piece):
			move_taught.emit(piece))
	_next += seconds
	if _to_show.is_empty():
		# All of it shown: the student takes guard to try it.
		_next += _form_land()
		if by_master:
			_player.take_guard(String(form.get("weapon", "")), _form_land())


## `person` begins something by itself, from how it stands now.
func _solo(person: Person) -> BattleDuelTake.Part:
	var key: int = person.get_instance_id()
	if _exchange != null and (_exchange.me.figure == person or _exchange.you.figure == person):
		# (The other one of the two is not left as the blow had it.)
		var other: Variant = _exchange.you.figure if _exchange.me.figure == person else _exchange.me.figure
		_part()
		if is_instance_valid(other):
			var back: BattleDuelTake.Part = _solo(other)
			back.add(SETTLE, back.guard(), _ground(other))
	if _solos.has(key):
		_solos[key].let_go()
	var part := BattleDuelTake.Part.new()
	part.take_up(person, SETTLE)
	part.add(0.0, part.now(), part.feet())
	person.poised = true
	_solos[key] = part
	return part


## Where `person` stands on its own spot.
func _spot(person: Person) -> Vector3:
	var key: int = person.get_instance_id()
	if not _home.has(key):
		_home[key] = person.position
	return _home[key]


## Where `person` stands between two motions: its own spot, or a little off it to make room for the other's blows.
func _ground(person: Person) -> Vector3:
	var spot: Vector3 = _spot(person)
	if not _apart or closing or not is_instance_valid(_player) or not is_instance_valid(_teacher):
		return spot
	var way: Vector3 = _between()
	return spot + way.normalized() * maxf(0.0, ROOM - way.length()) * (-0.5 if person == _player else 0.5)


## The kind of blow `piece` is (null, or one whose kind is not read: the next in turn).
func _kind(piece: BattleMoveRow.Piece) -> StringName:
	return BattleSceneShow.template_of(piece.tag if piece != null and not piece.tag.is_empty() else KINDS[rounds % KINDS.size()])


## One stroke of `person`'s within `round_seconds`: drawn back, struck (its edge leaving its light, the whoosh for
## the player's own), back on guard. `piece`: the move it is (null: none to tell); a 守 one is held up before the
## body instead.
func _stroke(person: Variant, round_seconds: float, mine: bool, piece: BattleMoveRow.Piece = null, named: bool = false) -> void:
	if form.is_empty() or not is_instance_valid(person):
		return
	if piece != null:
		_tell_move(mine, piece, round_seconds, named)
	var part: BattleDuelTake.Part = _solo(person)
	var spot: Vector3 = _spot(person)
	if piece != null and piece.tag == CombatMoveTags.GUARD:
		part.answers("parry", round_seconds * 0.85, 0.24, 0.3, spot)
	else:
		_swings(part, piece, round_seconds * 0.85, STROKE, spot, mine)


## The next blow of `part`, `seconds` long, to `to`; when it lands.
func _swings(part: BattleDuelTake.Part, piece: BattleMoveRow.Piece, seconds: float, shares: Array[float], to: Vector3, mine: bool) -> float:
	var when: Vector2 = part.strikes(part.cut(_kind(piece), piece.way if piece != null else ""), seconds, shares, to, to)
	_then(when.x, _trail.bind(part.person, when.y - when.x, mine))
	return when.y


## The drill a form is shown by (growth.json training.drills), {} for stroke after stroke.
static func drill_of(shown: Dictionary) -> Dictionary:
	var drill: Variant = GrowthFx.training().get("drills", {}).get(String(shown.get("drill", "")))
	return drill as Dictionary if drill is Dictionary else {}


## The round the master feeds a student's `beats` with: a blow for each answer it can be the
## cause of, a parry under each stroke (giving ground before one that steps in), a pause else.
static func fed_beats(beats: Array) -> Array:
	var fed: Array = []
	for beat: Dictionary in beats:
		var span: float = float(beat.get("span", 0.3))
		match String(beat.get("do", BEAT_HOLD)):
			BEAT_STRIKE:
				fed.append({"do": BEAT_REACT, "react": "parry", "span": span, "step": -float(beat.get("step", 0.0))})
			BEAT_REACT when FED_ANSWERS.has(String(beat.get("react", ""))):
				fed.append({"do": BEAT_STRIKE, "span": span, "fed": true, "piece": beat.get("theirs")})
			_:
				fed.append({"do": BEAT_HOLD, "span": span})
	return fed


## A round's `beats` with the move each is (`with`; none: as they are): `piece` the student's own,
## `theirs` the blow the master feeds for an answer — of the kind that answer beats, or, for a blow
## taken, the kind the stroke after it does.
static func cast(beats: Array, with: TrainingMoves) -> Array:
	if with == null or not with.any():
		return beats
	var answers: bool = beats.any(func(beat: Dictionary) -> bool: return beat.get("do") == BEAT_REACT and StringName(String(beat.get("tag", ""))) == CombatMoveTags.GUARD)
	var out: Array = []
	for index: int in beats.size():
		var beat: Dictionary = (beats[index] as Dictionary).duplicate()
		var tag := StringName(String(beat.get("tag", "")))
		match String(beat.get("do", BEAT_HOLD)):
			BEAT_STRIKE:
				beat["piece"] = with.strike(tag, answers)
			BEAT_REACT:
				beat["piece"] = with.answer(tag)
				var met: StringName = tag
				for later: int in range(index + 1, beats.size()):
					if met.is_empty() and beats[later].get("do") == BEAT_STRIKE:
						met = StringName(String(beats[later].get("tag", "")))
				beat["theirs"] = with.fed(met)
		out.append(beat)
	return out


## One round of `person`'s drill by itself, within `round_seconds`: its `beats` one after another, each over its
## `span` (a share of the round) — a stroke (a `step` along the way it faces with the blow; `fed`: a quick one,
## landing as its answer is up), an answer held (`react`; a `step` with it), a pause. The move each is (`piece`) is
## told as it begins, the school's seal as a beat wins it (`earn`) and the stroke after has spent it. The figure is
## back on its spot as the round ends.
func _drill(person: Variant, beats: Array, round_seconds: float, mine: bool) -> void:
	if form.is_empty() or not is_instance_valid(person):
		return
	var spot: Vector3 = _spot(person)
	var ahead: Vector3 = (person as Person).basis.z.normalized()
	var part: BattleDuelTake.Part = _solo(person)
	var stepped: float = 0.0
	for beat: Dictionary in beats:
		var begins: float = part.length()
		var span: float = _span(beat, round_seconds)
		var piece: BattleMoveRow.Piece = beat.get("piece") as BattleMoveRow.Piece
		stepped += float(beat.get("step", 0.0))
		var to: Vector3 = spot + ahead * stepped
		if piece != null:
			_then(begins, _tell_move.bind(mine, piece, span, false))
		var done: float = begins + span
		match String(beat.get("do", BEAT_HOLD)):
			BEAT_STRIKE:
				done = _swings(part, piece, span, FED if bool(beat.get("fed", false)) else BEAT, to, mine)
			BEAT_REACT:
				part.answers(String(beat.get("react", "parry")), span, 0.25, 0.3, to)
				done = begins + span * 0.7
			_:
				part.hold(begins + span)
		if mine:
			_seals(beat, done, begins + span)
	if stepped != 0.0:
		part.add(part.length() + round_seconds * 0.12, part.guard(), spot)


static func _span(beat: Dictionary, round_seconds: float) -> float:
	return round_seconds * clampf(float(beat.get("span", 0.3)), 0.05, 1.0)


## The seal as the student's `beat` leaves it: won as it is `done`, spent by the stroke once that is `over` (seconds
## from now).
func _seals(beat: Dictionary, done: float, over: float) -> void:
	if bool(beat.get("earn", false)) and _earned():
		_seal = true
		_then(done, _tell_seal.bind(true))
	elif _seal and beat.get("do") == BEAT_STRIKE:
		_seal = false
		_then(over, _tell_seal.bind(false))


## From the one training to the master, over the ground, as each stands on its own spot.
func _between() -> Vector3:
	var way: Vector3 = (_teacher.global_position - _teacher.position + _spot(_teacher)) - (_player.global_position - _player.position + _spot(_player))
	return Vector3(way.x, 0.0, way.z)


## Whether the two can strike at each other where they stand: near enough, with nothing between them.
func _in_reach() -> bool:
	if not is_instance_valid(_teacher) or not BattleDuelTake.fights(_player) or not BattleDuelTake.fights(_teacher):
		return false
	var apart: float = _between().length()
	if apart < IN_REACH.x or apart > IN_REACH.y:
		return false
	var one: WorldCharacterBody2D = _view.map.player_body
	var other: WorldCharacterBody2D = _view.map.runtime_body_for_character(_teacher_id)
	if one == null or other == null:
		return true
	var line := PhysicsRayQueryParameters2D.create(one.global_position, other.global_position, one.collision_mask, [one.get_rid(), other.get_rid()])
	return one.get_world_2d().direct_space_state.intersect_ray(line).is_empty()


## One round of a fed drill, the two together: a stroke of the student's is parried by the master, the master's blow
## meets the student's answer; what is held alone is held alone.
func _exchanges(beats: Array, round_seconds: float) -> void:
	var begins: float = 0.0
	var stepped: float = 0.0
	for beat: Dictionary in beats:
		var span: float = _span(beat, round_seconds)
		var piece: BattleMoveRow.Piece = beat.get("piece") as BattleMoveRow.Piece
		if piece != null:
			_then(begins, _tell_move.bind(true, piece, span, false))
		var react: String = String(beat.get("react", "parry"))
		match String(beat.get("do", BEAT_HOLD)):
			BEAT_STRIKE:
				_then(begins, _meet.bind(true, piece, CombatAttackResult.Outcome.PARRY, span, stepped))
			BEAT_REACT when FED_ANSWERS.has(react):
				var theirs: BattleMoveRow.Piece = beat.get("theirs") as BattleMoveRow.Piece
				if theirs != null:
					_then(begins, _tell_move.bind(false, theirs, span, false))
				_then(begins, _meet.bind(false, theirs, FED_ANSWERS[react], span, stepped))
			BEAT_REACT:
				_then(begins, _holds.bind(react, span))
		_seals(beat, begins + span * 0.7, begins + span)
		stepped += float(beat.get("step", 0.0))
		begins += span
	if stepped != 0.0:
		_then(begins, _step_back.bind(round_seconds * 0.12))


## One of the two strikes at the other (`mine`: the student at the master), within `seconds`, both `stepped` along
## the way from the student to the master.
func _meet(mine: bool, piece: BattleMoveRow.Piece, outcome: int, seconds: float, stepped: float) -> void:
	if form.is_empty() or not is_instance_valid(_player) or not is_instance_valid(_teacher):
		return
	_part()
	for person: Person in [_player, _teacher]:
		if _solos.has(person.get_instance_id()):
			_solos[person.get_instance_id()].let_go()
			_solos.erase(person.get_instance_id())
	var way: Vector3 = _between()
	var apart: float = way.length()
	way /= apart
	var room: float = maxf(0.0, ROOM - apart) * 0.5
	var student: Vector3 = _spot(_player) + way * (stepped - room)
	var master: Vector3 = _spot(_teacher) + way * (stepped + room)
	var striker: Person = _player if mine else _teacher
	var struck: Person = _teacher if mine else _player
	var home: Vector3 = student if mine else master
	var theirs: Vector3 = master if mine else student
	var at: Vector3 = way if mine else -way
	var kind: StringName = _kind(piece)
	var words: String = piece.way if piece != null else ""
	var pace: float = clampf(seconds / BattleDuelTake.takes(striker, kind, words, outcome), EXCHANGE_PACE.x, EXCHANGE_PACE.y)
	_exchange = BattleDuelTake.of(striker, struck, home, theirs, theirs + at * 0.1, at, apart + room * 2.0, kind, words, outcome, false, pace, 0.0)
	_exchange.then(_exchange.sets_off, _trail.bind(striker, _exchange.meets - _exchange.sets_off, mine, _exchange))
	if _exchange.rings:
		_exchange.then(_exchange.meets, BattleSounds.cue.bind(BattleSounds.CLANG, 1.2, float(GrowthFx.training().get("clang_db", -16.0))))


## The student holds `react` with no blow to it.
func _holds(react: String, seconds: float) -> void:
	if not form.is_empty() and is_instance_valid(_player):
		_solo(_player).answers(react, seconds, 0.25, 0.3, _ground(_player))


## The two back where they began the round within `seconds`.
func _step_back(seconds: float) -> void:
	for figure: Variant in [_player, _teacher]:
		if not form.is_empty() and is_instance_valid(figure):
			var part: BattleDuelTake.Part = _solo(figure)
			part.add(seconds, part.guard(), _ground(figure))


## Whether a beat that wins the school's seal wins it now: 连 asks a move to change from.
func _earned() -> bool:
	var school: CombatSchoolSkeleton = moves.skeleton() if moves != null else null
	return school != null and (school.earn != CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE or moves.strokes > 1)


func _tell_move(mine: bool, piece: BattleMoveRow.Piece, seconds: float, named: bool) -> void:
	move_shown.emit(mine, piece, seconds, named)


func _tell_seal(on: bool) -> void:
	seal_lit.emit(on)


## The figures a drill moved go back to their own spots, at once where a fight has the view by now.
func _step_home() -> void:
	for figure: Variant in [_player, _teacher]:
		if not is_instance_valid(figure) or not _home.has((figure as Person).get_instance_id()):
			continue
		var person: Person = figure
		var home: Vector3 = _home[person.get_instance_id()]
		if person.position.is_equal_approx(home) or not person.is_inside_tree() or not is_instance_valid(_view) or _view.staged or _view.placing():
			person.position = home
			continue
		var back: Tween = person.create_tween()
		back.tween_method(_carry.bind(person), person.position, home, minf(person.position.distance_to(home) / WALK_BACK, SETTLE * 1.5))
		_homeward[person.get_instance_id()] = [back, home]


## (A fight begun meanwhile has it where it wants it.)
func _carry(at: Vector3, person: Person) -> void:
	if not person.fighting:
		person.position = at


## `person` is on its own spot now, if it was still on its way there.
func _arrive(person: Person) -> void:
	if person == null or not _homeward.has(person.get_instance_id()):
		return
	var back: Array = _homeward[person.get_instance_id()]
	_homeward.erase(person.get_instance_id())
	if (back[0] as Tween).is_valid():
		(back[0] as Tween).kill()
		person.position = back[1]


## One dodge or parry of `person`'s within `round_seconds`, a dodge to one side and then the other.
func _answer(person: Person, react: String, round_seconds: float) -> void:
	if not ANSWERS.has(react):
		return
	var spot: Vector3 = _spot(person)
	var part: BattleDuelTake.Part = _solo(person)
	if react != "dodge":
		part.answers(react, round_seconds * 0.7, 0.26, 0.42, spot)
		return
	var other: bool = rounds % 2 == 0
	part.add(round_seconds * 0.16, part.pose("slip" if other else "dodge"), spot + person.basis.x.normalized() * (0.16 if other else -0.16), &"out")
	part.hold(round_seconds * 0.4)
	part.add(round_seconds * 0.7, part.guard(), spot)
	BattleSounds.cue(BattleSounds.WHOOSH, BattleSounds.WHOOSH_QUICK_PITCH, float(GrowthFx.training().get("whoosh_db", -12.0)))


## The light `person`'s edge leaves over `seconds` (the blow's travel), in the school's colour,
## and the whoosh of the player's own stroke. `of`: the exchange that lays it by its own clock.
func _trail(person: Variant, seconds: float, mine: bool, of: BattleDuelTake = null) -> void:
	var training: Dictionary = GrowthFx.training()
	if mine:
		BattleSounds.cue(BattleSounds.WHOOSH, 1.0, float(training.get("whoosh_db", -12.0)))
	var fade: float = GameContent.catalog().pacing().feel.afterimage_seconds
	if not is_instance_valid(person) or not bool(training.get("trail", true)) or fade <= 0.0 or (person as Person).get_parent() == null:
		return
	var edge: Array = (person as Person).strike_edge()
	if edge.is_empty():
		return
	var look: Dictionary = BattleArena.data().get("impact", {}).get("trail", {})
	var trail := BattleSwingTrail.new()
	trail.name = "SwingTrail"
	trail.source = edge[0]
	trail.from = (edge[1] as Vector3).lerp(edge[2], float(look.get("inner", 0.5)))
	trail.to = edge[2]
	trail.colour = Color(_colour, float(look.get("alpha", 0.6)))
	trail.sampling = seconds
	trail.fade = fade
	if of != null:
		trail.led = true
		trail.held = of.freeze
		of.trail = trail
	(person as Person).get_parent().add_child(trail)
	_effects = GrowthFx.live(_effects)
	_effects.append(trail)
	var tween: Tween = create_tween()
	tween.tween_interval(seconds + fade + 0.05)
	tween.tween_callback(GrowthFx.drop.bind(trail))


static func _person(view: WorldVoxelView, id: StringName) -> Person:
	var actor: Node3D = view.actors.get(id)
	return actor.get_child(0) as Person if actor != null and actor.get_child_count() > 0 else null
