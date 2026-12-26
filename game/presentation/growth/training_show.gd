class_name TrainingShow
extends Node

## 练功演出 (DECISIONS「练功演出」): what a continuous 练习 / 请教 / 打坐 / 冥思 / 修行 shows on the
## map while its window stands aside (TrainingProgress): the player's own figure at it where it
## stands — the fight's guard and strokes with the skill's weapon and its school's light, the
## fight's dodge or parry, or seated cross-legged with its 气 climbing about it — and for 请教
## the master showing the stroke a moment ahead (one seated or stone talks instead).
## The figures are the view's own (WorldVoxelView.actors); this only moves their limbs, as the
## fight's show does, and puts them back. Presentation only: it reads nothing of the run but
## what it is, takes no step of it and changes nothing saved.
## 练功 三 (kept by DECISIONS「请教一页」): a school's art is drilled its own way (growth.json
## training.drills, by the skill): a round of beats — a stroke (its motion, a step forward with
## it), an answer held (a parry, a blow taken, the hand on the hilt), a pause — so 候隙 guards,
## waits half a beat and strikes, 抢压 presses in step by step, 按刀 holds and strikes once. The
## master either shows the same round a moment ahead or feeds it (training.drill_pair "feed":
## the blow the student answers, a parry under the student's stroke, a step back before the one
## pressing in). A skill with no drill is stroke after stroke.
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
## What a drill's beat does: a stroke, an answer held (VoxelPerson.REACTIONS), a pause on guard.
const BEAT_STRIKE: String = "strike"
const BEAT_REACT: String = "react"
const BEAT_HOLD: String = "hold"
const BEATS: Array[String] = [BEAT_STRIKE, BEAT_REACT, BEAT_HOLD]
## How the master takes part in a drill: showing the round a moment ahead, or feeding it.
const PAIR_FOLLOW: String = "follow"
const PAIR_FEED: String = "feed"
const PAIRS: Array[String] = [PAIR_FOLLOW, PAIR_FEED]
## A fed blow's parts, as shares of its beat: it lands as the answer to it is up.
const FED_DRAW: float = 0.12
const FED_STRIKE: float = 0.12
## The answers a blow is fed for (the others are held alone: the hand on the hilt).
const FED_ANSWERS: Array[String] = ["parry", "hit", "dodge"]
## A stroke's parts, as shares of its round: drawn back, held, struck, held, back on guard.
const DRAW: float = 0.22
const HOLD: float = 0.08
const STRIKE: float = 0.13
const STAY: float = 0.15
const BACK: float = 0.27
## The strokes of a run are not all alike: each one's reach in turn.
const POWERS: Array[float] = [1.0, 0.85, 1.12]
## The limbs come on guard and stand down over this long.
const SETTLE: float = 0.25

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
var _limbs: Dictionary[int, Tween] = {}
## The student's next stroke, waiting its moment behind the master's (_follow()).
var _late: Tween
var _effects: Array[Node] = []
var _rng := RandomNumberGenerator.new()
## Where each figure a drill moves stood on its own spot (instance id -> its model's place).
var _home: Dictionary[int, Vector3] = {}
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
	_step_home()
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


## The limbs stop where they are.
func _still() -> void:
	for tween: Tween in _limbs.values():
		if tween.is_valid():
			tween.kill()
	_limbs.clear()
	if _late != null and _late.is_valid():
		_late.kill()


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
	_step_home()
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
	if is_instance_valid(_view) and not _lens_show.is_empty():
		BattleLens.release(_view, _lens_show, float(GrowthFx.training().get("zoom_seconds", 0.0)))
	_lens_show = {}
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
	if _clock < _next or _resting:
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
				if _teacher_strikes and is_instance_valid(_teacher):
					_drill(_teacher, fed_beats(beats) if paired else beats, round_seconds, 0.0, false)
				_drill(_player, beats, round_seconds, lead, true)
			else:
				var piece: BattleMoveRow.Piece = moves.strike() if moves != null else null
				if _teacher_strikes and is_instance_valid(_teacher):
					_stroke(_teacher, round_seconds, 0.0, false, piece)
				if brisk() and lead > 0.0:
					# One move after another: he is at the next while the student's last one ends.
					_follow(piece, round_seconds, lead)
					lead = 0.0
				else:
					_stroke(_player, round_seconds, lead, true, piece)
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


## The student's stroke `after` seconds behind the master's, begun only then: the one before it is not
## cut short by it.
func _follow(piece: BattleMoveRow.Piece, round_seconds: float, after: float) -> void:
	_late = create_tween()
	_late.tween_interval(after)
	_late.tween_callback(func() -> void:
		if not form.is_empty() and is_instance_valid(_player):
			_stroke(_player, round_seconds, 0.0, true, piece))


## The next move of the art the master goes through (the student does, where he cannot: one seated,
## a stone, a book): shown, named, and its tile on its way as the blow is over.
func _show_next() -> void:
	var piece: BattleMoveRow.Piece = _to_show.pop_front()
	var seconds: float = _form_move()
	var by_master: bool = _teacher_strikes and is_instance_valid(_teacher)
	rounds += 1
	_stroke(_teacher if by_master else _player, seconds, 0.0, not by_master, piece, true)
	var taught: Tween = create_tween()
	taught.tween_interval(seconds * 0.78)
	taught.tween_callback(func() -> void:
		if not form.is_empty() and moves != null and moves.pieces.has(piece):
			move_taught.emit(piece))
	_next += seconds
	if _to_show.is_empty():
		# All of it shown: the student takes guard to try it.
		_next += _form_land()
		if by_master:
			_player.take_guard(String(form.get("weapon", "")), _form_land())


## How a blow with the move `piece` is swung with `weapon` (VoxelPerson.STRIKES): as the fight swings
## one of its kind; bare hands, whose blows all share one motion there, jab with a 快 and come up from
## below with a 虚, so that a row of them is not one blow over and over.
static func motion_for(weapon: StringName, piece: BattleMoveRow.Piece) -> String:
	var tag: StringName = piece.tag if piece != null else &""
	var motion: String = BattleSceneShow.motion_of(weapon, BattleSceneShow.template_of(tag))
	if motion == "fist":
		return {CombatMoveTags.QUICK: "quick", CombatMoveTags.FEINT: "rise"}.get(tag, motion)
	return motion


## One stroke of `person`'s, `after` seconds from now, within `round_seconds`: drawn back, struck
## (its edge leaving its light, the whoosh for the player's own), back on guard. `piece`: the move it
## is (null: none to tell); a 守 one is held up before the body instead.
func _stroke(person: Person, round_seconds: float, after: float, mine: bool, piece: BattleMoveRow.Piece = null, named: bool = false) -> void:
	var motion: String = motion_for(StringName(String(form.get("weapon", ""))), piece)
	var tween: Tween = _limb(person)
	if after > 0.0:
		tween.tween_interval(after)
	if piece != null:
		tween.tween_callback(_tell_move.bind(mine, piece, round_seconds, named))
		if piece.tag == CombatMoveTags.GUARD:
			tween.tween_callback(_begin_answer.bind(person, "parry"))
			tween.tween_property(person, "react_amount", 1.0, round_seconds * 0.2).set_ease(Tween.EASE_OUT)
			tween.tween_interval(round_seconds * 0.4)
			tween.tween_property(person, "react_amount", 0.0, round_seconds * 0.25).set_ease(Tween.EASE_IN_OUT)
			return
	tween.tween_callback(_begin_stroke.bind(person, motion, POWERS[rounds % POWERS.size()]))
	tween.tween_property(person, "swing", -1.0, round_seconds * DRAW).set_ease(Tween.EASE_OUT)
	tween.tween_interval(round_seconds * HOLD)
	tween.tween_callback(_trail.bind(person, round_seconds * STRIKE, mine))
	tween.tween_property(person, "swing", 1.0, round_seconds * STRIKE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(round_seconds * STAY)
	tween.tween_property(person, "swing", 0.0, round_seconds * BACK).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)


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
				fed.append({"do": BEAT_STRIKE, "span": span, "power": 0.9, "fed": true, "piece": beat.get("theirs")})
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


## One round of `person`'s drill, `after` seconds from now, within `round_seconds`: its `beats` one
## after another, each over its `span` (a share of the round) — a stroke (by its `motion`, one of
## `motions` by the kind of its move, or as the fight swings that kind; a `step` along the way it
## faces with the blow; `fed`: a quick one, landing as its answer is up), an answer held (`react`; a
## `step` with it), a pause. The move each is (`piece`) is told as it begins, the school's seal as
## a beat wins it (`earn`) and the stroke after has spent it. The figure is back on its spot as the
## round ends.
func _drill(person: Person, beats: Array, round_seconds: float, after: float, mine: bool) -> void:
	var key: int = person.get_instance_id()
	if not _home.has(key):
		_home[key] = person.position
	var home: Vector3 = _home[key]
	var ahead := Vector3(sin(person.rotation.y), 0.0, cos(person.rotation.y))
	var tween: Tween = _limb(person)
	if after > 0.0:
		tween.tween_interval(after)
	var stepped: float = 0.0
	for index: int in beats.size():
		var beat: Dictionary = beats[index]
		var span: float = round_seconds * clampf(float(beat.get("span", 0.3)), 0.05, 1.0)
		var step: float = float(beat.get("step", 0.0))
		var piece: BattleMoveRow.Piece = beat.get("piece") as BattleMoveRow.Piece
		if piece != null:
			tween.tween_callback(_tell_move.bind(mine, piece, span, false))
		var earns: bool = mine and bool(beat.get("earn", false)) and _earned()
		match String(beat.get("do", BEAT_HOLD)):
			BEAT_STRIKE:
				var motions: Dictionary = beat.get("motions", {})
				var motion: String = String(beat.get("motion", ""))
				if piece != null and motions.has(String(piece.tag)):
					motion = String(motions[String(piece.tag)])
				elif motion.is_empty() and beat.has("template"):
					motion = BattleSceneShow.motion_of(StringName(String(form.get("weapon", ""))), StringName(String(beat["template"])))
				elif motion.is_empty():
					motion = motion_for(StringName(String(form.get("weapon", ""))), piece)
				var quick: bool = bool(beat.get("fed", false))
				var draw: float = FED_DRAW if quick else 0.26
				var strike: float = FED_STRIKE if quick else 0.16
				var hold: float = 0.02 if quick else 0.08
				tween.tween_callback(_begin_stroke.bind(person, motion, float(beat.get("power", POWERS[rounds % POWERS.size()]))))
				tween.tween_property(person, "swing", -1.0, span * draw).set_ease(Tween.EASE_OUT)
				tween.tween_interval(span * hold)
				tween.tween_callback(_trail.bind(person, span * strike, mine))
				tween.tween_property(person, "swing", 1.0, span * strike).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				if step != 0.0:
					stepped += step
					tween.parallel().tween_property(person, "position", home + ahead * stepped, span * strike).set_ease(Tween.EASE_OUT)
				if earns:
					tween.tween_callback(_tell_seal.bind(true))
				tween.tween_interval(span * 0.18)
				tween.tween_property(person, "swing", 0.0, span * (0.82 - draw - hold - strike)).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
				if mine and _seal and not earns:
					tween.tween_callback(_tell_seal.bind(false))
					_seal = false
			BEAT_REACT:
				tween.tween_callback(_begin_answer.bind(person, String(beat.get("react", "parry"))))
				tween.tween_property(person, "react_amount", 1.0, span * 0.25).set_ease(Tween.EASE_OUT)
				if step != 0.0:
					stepped += step
					tween.tween_property(person, "position", home + ahead * stepped, span * 0.3).set_ease(Tween.EASE_OUT)
					tween.tween_interval(span * 0.15)
				else:
					tween.tween_interval(span * 0.45)
				if earns:
					tween.tween_callback(_tell_seal.bind(true))
				tween.tween_property(person, "react_amount", 0.0, span * 0.3).set_ease(Tween.EASE_IN_OUT)
			_:
				tween.tween_interval(span)
		_seal = _seal or earns
	if stepped != 0.0:
		tween.tween_property(person, "position", home, round_seconds * 0.12).set_ease(Tween.EASE_IN_OUT)


## Whether a beat that wins the school's seal wins it now: 连 asks a move to change from.
func _earned() -> bool:
	var school: CombatSchoolSkeleton = moves.skeleton() if moves != null else null
	return school != null and (school.earn != CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE or moves.strokes > 1)


func _tell_move(mine: bool, piece: BattleMoveRow.Piece, seconds: float, named: bool) -> void:
	move_shown.emit(mine, piece, seconds, named)


func _tell_seal(on: bool) -> void:
	seal_lit.emit(on)


## The figures a drill moved stand on their own spots again.
func _step_home() -> void:
	for figure: Variant in [_player, _teacher]:
		if is_instance_valid(figure) and _home.has((figure as Person).get_instance_id()):
			(figure as Person).position = _home[(figure as Person).get_instance_id()]


func _begin_stroke(person: Variant, motion: String, power: float) -> void:
	if is_instance_valid(person):
		(person as Person).begin_strike(motion, power)


## One dodge or parry of `person`'s within `round_seconds`.
func _answer(person: Person, react: String, round_seconds: float) -> void:
	if not Person.REACTIONS.has(react):
		return
	var tween: Tween = _limb(person)
	tween.tween_callback(_begin_answer.bind(person, react))
	tween.tween_property(person, "react_amount", 1.0, round_seconds * 0.18).set_ease(Tween.EASE_OUT)
	tween.tween_interval(round_seconds * 0.22)
	tween.tween_property(person, "react_amount", 0.0, round_seconds * 0.3).set_ease(Tween.EASE_IN_OUT)
	if react == "dodge":
		BattleSounds.cue(BattleSounds.WHOOSH, BattleSounds.WHOOSH_QUICK_PITCH, float(GrowthFx.training().get("whoosh_db", -12.0)))


func _begin_answer(person: Variant, react: String) -> void:
	if is_instance_valid(person):
		(person as Person).swing = 0.0
		(person as Person).react = react
		(person as Person).react_amount = 0.0


## The light `person`'s edge leaves over `seconds` (the blow's travel), in the school's colour,
## and the whoosh of the player's own stroke.
func _trail(person: Variant, seconds: float, mine: bool) -> void:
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
	(person as Person).get_parent().add_child(trail)
	_effects = GrowthFx.live(_effects)
	_effects.append(trail)
	var tween: Tween = create_tween()
	tween.tween_interval(seconds + fade + 0.05)
	tween.tween_callback(GrowthFx.drop.bind(trail))


## A fresh tween for `person`'s limbs (the one before, still running, is cut short).
func _limb(person: Person) -> Tween:
	var key: int = person.get_instance_id()
	if _limbs.has(key) and _limbs[key].is_valid():
		_limbs[key].kill()
	_limbs[key] = create_tween()
	return _limbs[key]


static func _person(view: WorldVoxelView, id: StringName) -> Person:
	var actor: Node3D = view.actors.get(id)
	return actor.get_child(0) as Person if actor != null and actor.get_child_count() > 0 else null
