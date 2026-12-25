class_name RestLedger
extends RefCounted

## Native (请教一页 一; DECISIONS「练完是歇好的」; pacing training_ends_rested): the rests of a run,
## reckoned before it begins. 精, 气 and 神 go down as its steps would take them; where a step
## cannot be paid the run rests, as it does (自动歇): until all three are whole and a wound is
## mended (RestRules.rested()), heal_up() giving each its own amount a tick; and once more at its
## end (finish()), so the time told is the whole of it. A tick is taken at its average length
## (LearnEstimate.MEAN_TICK_BEATS), so the time is 约; the count of steps is not the ledger's.

## The rests reckoned so far.
var rests: int = 0

## 精, 气, 神 in x, y, z: at hand, their most, and what a tick gives each.
var _at_hand: Vector3i
var _pool: Vector3i
var _tick: Vector3i
## What a wound took from the deepest hurt of the three (mended in the first rest), and what a
## tick mends of it.
var _hurt: int = 0
var _mend: int = 1
var _ticks: float = 0.0


static func of(state: CharacterState, pacing: PacingDefinition) -> RestLedger:
	var ledger := RestLedger.new()
	var gain: int = maxi(1, pacing.player_recovery_gain)
	@warning_ignore("integer_division")
	var constitution: int = state.attributes.constitution / 3
	ledger._at_hand = Vector3i(state.essence.current, state.vitality.current, state.spirit.current)
	ledger._pool = Vector3i(state.essence.maximum, state.vitality.maximum, state.spirit.maximum)
	# damage.c heal_up(): gin by atman, kee by force, sen by mana, a tenth of each over con / 3.
	@warning_ignore("integer_division")
	ledger._tick = Vector3i(
		constitution + state.recovery.atman.current / 10, constitution + state.recovery.inner_force.current / 10,
		constitution + state.recovery.mana.current / 10,
	) * gain
	for resource: CharacterResourceState in [state.essence, state.vitality, state.spirit]:
		ledger._hurt = maxi(ledger._hurt, resource.maximum - resource.effective)
	ledger._mend = gain
	return ledger


## `times` steps of the run, each taking `cost` (精, 气, 神) and asking `needs` of them at hand
## (a lesson: more 精 than it takes; a practice: what practice_skill() asks). The run rests before
## a step it cannot pay; one it cannot pay rested either is counted all the same (the run would
## stop there and say so).
func pay(cost: Vector3i, needs: Vector3i, times: int = 1) -> void:
	for _step: int in times:
		if _at_hand.x < needs.x or _at_hand.y < needs.y or _at_hand.z < needs.z:
			rest()
		_at_hand -= cost


## One rest: as long as the slowest of the three (and the wound) takes; nothing where all is whole.
func rest() -> void:
	var ticks: float = ceilf(float(_hurt) / float(_mend))
	for which: int in 3:
		if _tick[which] > 0 and _at_hand[which] < _pool[which]:
			ticks = maxf(ticks, ceilf(float(_pool[which] - _at_hand[which]) / float(_tick[which])))
	_at_hand = _pool
	_hurt = 0
	if ticks > 0.0:
		rests += 1
		_ticks += ticks


## The run's last rest (it ends rested).
func finish() -> void:
	rest()


## The game minutes the rests reckoned take.
func minutes(pacing: PacingDefinition) -> int:
	return RestRules.game_minutes(_ticks * LearnEstimate.MEAN_TICK_BEATS * pacing.heart_beat_seconds, pacing.day_length_minutes)
