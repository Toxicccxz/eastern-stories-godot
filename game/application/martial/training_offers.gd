class_name TrainingOffers
extends RefCounted

## Native (DECISIONS「一行一块牌」「下一步只说做得成的」): what 练习, 打坐, 冥思 and 修行 come to as the
## player stands now, each asked once and kept. A page's plates and its 下一步 say the same because
## they read the same answer; and a long one (打坐 over thousands of points) is reckoned once. Made
## anew when something it was judged from changed (PlayerMartialArts.facts()).

## skill -> PracticeOffer (null: practice has no level to give), and skill -> PracticeBar: why not.
var _asked_practice: Callable
var _asked_bar: Callable
## TrainingRun.Kind -> CultivationOffer (null: it cannot be done now).
var _asked_sitting: Callable
var _practices: Dictionary[StringName, PracticeOffer] = {}
var _bars: Dictionary[StringName, PracticeBar] = {}
var _sittings: Dictionary[TrainingRun.Kind, CultivationOffer] = {}
## By Vector2i(kind, goal).
var _told: Dictionary[Vector2i, CultivationEstimate] = {}


func _init(practice_of: Callable, bar_of: Callable, sitting_of: Callable) -> void:
	_asked_practice = practice_of
	_asked_bar = bar_of
	_asked_sitting = sitting_of


## How far 练习 takes `skill_id`; null where it has no level to give.
func practice(skill_id: StringName) -> PracticeOffer:
	if not _practices.has(skill_id):
		_practices[skill_id] = _asked_practice.call(skill_id)
	return _practices[skill_id]


## What keeps 练习 of `skill_id` from giving a level.
func bar(skill_id: StringName) -> PracticeBar:
	if not _bars.has(skill_id):
		_bars[skill_id] = _asked_bar.call(skill_id)
	return _bars[skill_id]


## 打坐 (冥思, 修行) now; null where it cannot be done.
func sitting(kind: TrainingRun.Kind) -> CultivationOffer:
	if not _sittings.has(kind):
		_sittings[kind] = _asked_sitting.call(kind)
	return _sittings[kind]


## What a run of it to `goal` comes to (CultivationOffer.estimate()); null where it cannot be done.
func sit(kind: TrainingRun.Kind, goal: int) -> CultivationEstimate:
	var offer: CultivationOffer = sitting(kind)
	if offer == null:
		return null
	var asked := Vector2i(kind, goal)
	if not _told.has(asked):
		_told[asked] = offer.estimate(goal)
	return _told[asked]


## The run a plate towards the maximum `goal` begins: to where sit() comes to, and it stops there. (The
## sum to a goal the water does not last for goes on until that is out: its time is not this run's.)
func sit_to(kind: TrainingRun.Kind, goal: int) -> CultivationEstimate:
	var most: CultivationEstimate = sit(kind, goal)
	return most if most == null or most.maximum >= goal else sit(kind, most.maximum)


## What keeps it from raising its maximum by a point now though the bottleneck would let it (no rest
## to take, no water), in the shown language; "" where nothing does, or it cannot be done at all.
func sitting_why(kind: TrainingRun.Kind) -> String:
	var offer: CultivationOffer = sitting(kind)
	if offer == null or not offer.rises():
		return ""
	var told: CultivationEstimate = sit(kind, offer.cap)
	return "" if told.maximum > offer.maximum else CultivationLines.why(told)
