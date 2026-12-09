extends RefCounted

## 战前预判照实打 (DECISIONS「预判照实打」): CombatForecast reads a round as the fight plays it —
## each move under its tag and the stance, a 重 whole only when its two beats are paid, the 加力
## and the force hook's share, the beats a side has (its own, the one its school may win, less
## those the other's landed 重 take), the player's own pick of moves, a gang felled in order.

var _assertion_count: int = 0
var _failures: Array[String] = []
var _rules: CombatPowerRules = CombatPowerRules.new(CombatPowerRules.PowerCurve.MODERN, 100, 10, 4, 50, CombatPowerRules.ExperienceDefense.MODERN, 40, 200).with_heavy_blow(150)
var _beats: CombatBeatRules = CombatBeatRules.new(2, {&"heavy": 2}, 1, true, true).with_heavy(1, 30)

const QUICK := &"quick-move"
const HEAVY := &"heavy-move"


func run_all() -> Dictionary[String, Variant]:
	_rules.action_tag_bonus_percent = 15
	_rules.tag_counter_percent = 15
	_test_plain_reads_as_before()
	_test_heavy_paid_only_with_two_beats()
	_test_force_factor_and_stance()
	_test_orders_pick_the_best_move()
	_test_stagger_and_earned_beat()
	_test_gang_falls_in_order()
	return {"assertions": _assertion_count, "failures": _failures.duplicate()}


func _moves(tags: Array[StringName]) -> CombatActionSet:
	var actions: Array[CombatActionDefinition] = []
	for tag: StringName in tags:
		actions.append(CombatActionDefinition.new(StringName("%s-move" % tag), 0, 0, &"伤害", &"", "", "", &"", tag))
	return CombatActionSet.new(actions)


func _input(attack_level: int, dodge_level: int, tags: Array[StringName] = [], strength: int = 20, damage_bonus: int = 0, rules: CombatPowerRules = _rules) -> CombatAttackInput:
	var attacker := CombatAttackerSnapshot.new(
		&"attacker-1", true, 0, 0, 0, &"unarmed", attack_level, 0, 20,
		CombatStrengthProjection.new(strength, 0, 0), false, &"", CombatHitPolicyStatus.Value.NOT_APPLICABLE,
		&"", CombatHitPolicyStatus.Value.NOT_APPLICABLE, CombatHitPolicyStatus.Value.PROVEN_NO_AUTHORED_EFFECT, null, &"force", 0,
	)
	attacker.damage_percent_bonus = damage_bonus
	var set: CombatActionSet = _moves(tags) if not tags.is_empty() else null
	var selected: CombatActionDefinition = set.action_at(0) if set != null else CombatActionDefinition.new(&"ordinary-action", 0, 0, &"伤害")
	return CombatAttackInput.new(
		attacker,
		CombatDefenderSnapshot.new(&"defender-1", true, false, 0, 0, 0, dodge_level, 0, 0, 0, 0, false, [&"头"]),
		selected, set, rules,
	)


func _fighter(beats: int = 1, orders: bool = false, earn: StringName = &"") -> CombatForecastFighter:
	var fighter := CombatForecastFighter.new()
	fighter.beats = beats
	fighter.orders = orders
	fighter.earn = earn
	return fighter


## ES2's one beat, one move drawn at random, no lean: the read is the old land × damage.
func _test_plain_reads_as_before() -> void:
	var classic: CombatPowerRules = CombatPowerRules.classic()
	var input: CombatAttackInput = _input(10, 10, [], 20, 0, classic)
	var read: CombatForecast.MoveRead = CombatForecast.read_moves(input, CombatForecastFighter.plain())
	_assert_true(absf(read.per_beat - CombatForecast.damage_per_round(input)) < 0.001, "a plain fighter under ES2 reads land × damage (%f, %f)" % [read.per_beat, CombatForecast.damage_per_round(input)])
	_assert_true(absf(read.moves_per_beat - 1.0) < 0.001 and read.heavy_per_beat == 0.0, "one move a beat, no whole 重")


## A 重 weighs ×2.5 only when its two beats are paid (战斗拍数 E); a one-beat NPC's 重 eats its beat
## and strikes as an ordinary 重 (+15 %).
func _test_heavy_paid_only_with_two_beats() -> void:
	var input: CombatAttackInput = _input(10, 10, [CombatMoveTags.HEAVY])
	var two: CombatForecast.MoveRead = CombatForecast.read_moves(input, _fighter(2), _beats)
	var one: CombatForecast.MoveRead = CombatForecast.read_moves(input, _fighter(1), _beats)
	_assert_true(two.heavy_per_beat > 0.0 and one.heavy_per_beat == 0.0, "only the two-beat fighter's 重 is whole")
	# Two beats spent on a ×(1 + 1.5) blow against one beat on a ×(1 + 0.15) blow: per beat 2.5 / 2 against 1.15.
	_assert_true(absf(two.per_beat / one.per_beat - (2.5 / 2.0) / 1.15) < 0.001, "per beat: 1.25 of a blow against 1.15 (%f)" % (two.per_beat / one.per_beat))
	_assert_true(absf(two.moves_per_beat - 0.5) < 0.001 and absf(one.moves_per_beat - 1.0) < 0.001, "a paid 重 is one move for two beats")
	var classic: CombatForecast.MoveRead = CombatForecast.read_moves(input, _fighter(2), null)
	_assert_true(classic.heavy_per_beat == 0.0, "no beat rules: no whole 重")


## The stance's 加力 (force_factor) and its damage lean reach the blow.
func _test_force_factor_and_stance() -> void:
	var input: CombatAttackInput = _input(10, 10)
	var plain: float = CombatForecast.read_moves(input, _fighter()).per_beat
	var enforced := _fighter()
	enforced.force_factor = 30
	var land: float = CombatForecast.land_chance_of(input)
	# E[(s + random(s)) / 2] goes from s = 20 to 50: (50 + 24.5) / 2 − (20 + 9.5) / 2 = 22.5.
	_assert_true(absf((CombatForecast.read_moves(input, enforced).per_beat - plain) / land - 22.5) < 0.001, "加力 30 adds its expected share of the strength draw")
	var leaning: CombatAttackInput = _input(10, 10, [], 20, 20)
	_assert_true(absf(CombatForecast.read_moves(leaning, _fighter()).per_beat / plain - 1.2) < 0.001, "攻's +20 % weighs the whole blow")


## The player under player_turns picks the most damage per beat (守 left out), not a random draw.
func _test_orders_pick_the_best_move() -> void:
	var input: CombatAttackInput = _input(10, 10, [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.GUARD])
	var picked: CombatForecast.MoveRead = CombatForecast.read_moves(input, _fighter(2, true), _beats)
	var drawn: CombatForecast.MoveRead = CombatForecast.read_moves(input, _fighter(2, false), _beats)
	_assert_true(picked.per_beat > drawn.per_beat, "the pick beats the draw (%f, %f)" % [picked.per_beat, drawn.per_beat])
	_assert_true(picked.guard_share == 0.0 and drawn.guard_share > 0.3, "the pick leaves 守 out, the draw weighs it in")
	var weighted := _fighter(2)
	weighted.tag_weights = {CombatMoveTags.QUICK: 0, CombatMoveTags.GUARD: 0}
	_assert_true(CombatForecast.read_moves(input, weighted, _beats).heavy_per_beat > drawn.heavy_per_beat, "a style's weights steer the draw")


## A landed whole 重 takes a beat from its victim (失衡); a school that wins a beat when the other
## misses (隙) fights with more.
func _test_stagger_and_earned_beat() -> void:
	var mine: Array[CombatAttackInput] = [_input(10, 10, [CombatMoveTags.QUICK])]
	var theirs: Array[CombatAttackInput] = [_input(10, 10, [CombatMoveTags.HEAVY])]
	var no_stagger: CombatBeatRules = _beats.duplicate_snapshot().with_heavy(0, 30)
	var staggered: CombatForecast = CombatForecast.estimate(mine, theirs, [100], 100, [], [], false, _fighter(2), [_fighter(2)], _beats)
	var steady: CombatForecast = CombatForecast.estimate(mine, theirs, [100], 100, [], [], false, _fighter(2), [_fighter(2)], no_stagger)
	_assert_true(staggered.mine_per_round < steady.mine_per_round, "their landed 重 cost the player beats (%f, %f)" % [staggered.mine_per_round, steady.mine_per_round])
	var gap: CombatForecast = CombatForecast.estimate(mine, theirs, [100], 100, [], [], false, _fighter(2, false, CombatSchoolSkeleton.EARN_OPPONENT_MISSED), [_fighter(2)], no_stagger)
	_assert_true(gap.mine_per_round > steady.mine_per_round, "隙 wins a beat off their misses")
	var held: CombatForecast = CombatForecast.estimate(mine, theirs, [100], 100, [], [], false, _fighter(2, false, CombatSchoolSkeleton.EARN_HELD_BEAT), [_fighter(2)], no_stagger)
	_assert_true(absf(held.mine_per_round - steady.mine_per_round) < 0.001, "蓄 spends a beat to win one: nothing over the round")


## A gang is felled one after the other; those still standing strike on: three even foes take less
## of the player than three striking the whole fight.
func _test_gang_falls_in_order() -> void:
	var one: CombatForecast = CombatForecast.estimate([_input(10, 10)], [_input(10, 10)], [100], 100)
	var three: CombatForecast = CombatForecast.estimate([_input(10, 10), _input(10, 10), _input(10, 10)], [_input(10, 10), _input(10, 10), _input(10, 10)], [100, 100, 100], 100)
	# Each takes t rounds: 3t·d + 2t·d + t·d = 6t·d taken over 3t rounds, an even 2d a round.
	_assert_true(absf(three.rounds_to_win - 3.0 * one.rounds_to_win) < 0.01, "three in turn take three times as long")
	_assert_true(absf(three.rounds_to_lose - one.rounds_to_lose / 2.0) < 0.01, "and strike as two the whole time (%f, %f)" % [three.rounds_to_lose, one.rounds_to_lose])


func _assert_true(value: bool, message: String) -> void:
	_assertion_count += 1
	if not value:
		_failures.append(message)
