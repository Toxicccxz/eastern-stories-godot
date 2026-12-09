extends RefCounted

## 预判算上在场的帮手 (DECISIONS「预判算上在场的帮手」): those already at the player's side strike
## with them and draw some of the enemies' blows, as select_opponent() shares them out (random(4),
## a draw past the list on the first); the read steps from one fall to the next; the line says so.

var _assertion_count: int = 0
var _failures: Array[String] = []
var _rules: CombatPowerRules = CombatPowerRules.new(CombatPowerRules.PowerCurve.MODERN, 100, 10, 4, 50, CombatPowerRules.ExperienceDefense.MODERN, 40, 200)


func run_all() -> Dictionary[String, Variant]:
	_test_opponent_share()
	_test_none_reads_as_before()
	_test_a_shield_only_draws_blows()
	_test_an_even_helper()
	_test_helper_alone_can_win()
	_test_gang_and_reason()
	return {"assertions": _assertion_count, "failures": _failures.duplicate()}


func _input(attack_level: int, dodge_level: int, apply_damage: int = 20, strength: int = 20) -> CombatAttackInput:
	return CombatAttackInput.new(
		CombatAttackerSnapshot.new(
			&"attacker-1", true, 0, 0, 0, &"unarmed", attack_level, 0, apply_damage,
			CombatStrengthProjection.new(strength, 0, 0), false, &"", CombatHitPolicyStatus.Value.NOT_APPLICABLE,
			&"", CombatHitPolicyStatus.Value.NOT_APPLICABLE, CombatHitPolicyStatus.Value.PROVEN_NO_AUTHORED_EFFECT, null, &"force", 0,
		),
		CombatDefenderSnapshot.new(&"defender-1", true, false, 0, 0, 0, dodge_level, 0, 0, 0, 0, false, [&"头"]),
		CombatActionDefinition.new(&"ordinary-action", 0, 0, &"伤害"), null, _rules,
	)


## One helper striking `on` each enemy and struck by `by` each, with `kee`.
func _helper(on: Array[CombatAttackInput], by: Array[CombatAttackInput], kee: int) -> CombatForecastHelper:
	var helper := CombatForecastHelper.new()
	helper.outgoing = on
	helper.incoming = by
	helper.kee = kee
	return helper


func _alone(enemies: int = 1) -> CombatForecast:
	var outgoing: Array[CombatAttackInput] = []
	var incoming: Array[CombatAttackInput] = []
	var kee: Array[int] = []
	for index: int in enemies:
		outgoing.append(_input(10, 10))
		incoming.append(_input(10, 10))
		kee.append(100)
	return CombatForecast.estimate(outgoing, incoming, kee, 100)


func _with(helpers: Array[CombatForecastHelper], enemies: int = 1) -> CombatForecast:
	var outgoing: Array[CombatAttackInput] = []
	var incoming: Array[CombatAttackInput] = []
	var kee: Array[int] = []
	for index: int in enemies:
		outgoing.append(_input(10, 10))
		incoming.append(_input(10, 10))
		kee.append(100)
	return CombatForecast.estimate(outgoing, incoming, kee, 100, [], [], true, null, [], null, helpers)


## random(4) over the opponents: the first takes its own draw and every draw past the list.
func _test_opponent_share() -> void:
	_assert_near(CombatForecast._opponent_share(0, 1), 1.0, "one opponent takes every blow")
	_assert_near(CombatForecast._opponent_share(0, 2), 0.75, "the first of two: 0, 2, 3")
	_assert_near(CombatForecast._opponent_share(1, 2), 0.25, "the second of two: 1")
	_assert_near(CombatForecast._opponent_share(0, 5), 0.25, "the first of five: its own draw")
	_assert_near(CombatForecast._opponent_share(4, 5), 0.0, "the fifth is never drawn")


func _test_none_reads_as_before() -> void:
	var alone: CombatForecast = _alone()
	var none: CombatForecast = _with([])
	_assert_true(none.helpers == 0 and absf(none.rounds_to_win - alone.rounds_to_win) < 0.0001 and absf(none.rounds_to_lose - alone.rounds_to_lose) < 0.0001, "no helpers: the same read")
	_assert_true(not none.line().contains(CombatForecast.HELPERS_LINE), "and no word of them")


## A helper who cannot hurt anyone and never falls only draws a quarter of the blows.
func _test_a_shield_only_draws_blows() -> void:
	var alone: CombatForecast = _alone()
	var shield: CombatForecast = _with([_helper([_input(10, 10, 0, 0)], [_input(10, 10)], 1000000)])
	_assert_near(shield.rounds_to_win, alone.rounds_to_win, "it fells no one: the player's rounds to win stay")
	_assert_near(shield.rounds_to_lose, alone.rounds_to_lose / 0.75, "three blows in four still come at the player")
	var paper: CombatForecast = _with([_helper([_input(10, 10, 0, 0)], [_input(10, 10)], 0)])
	_assert_true(paper.rounds_to_lose > alone.rounds_to_lose and paper.rounds_to_lose < shield.rounds_to_lose, "one who falls at once draws a blow or two, no more (%f)" % paper.rounds_to_lose)


func _test_an_even_helper() -> void:
	var alone: CombatForecast = _alone()
	var even: CombatForecast = _with([_helper([_input(10, 10)], [_input(10, 10)], 100)])
	_assert_near(even.rounds_to_win, alone.rounds_to_win / 2.0, "two of the same strength fell him in half the time")
	# Half the rounds, three blows in four on the player: 1 × 1/2 × 3/4 of the kee by the end.
	_assert_near(even.rounds_to_win / even.rounds_to_lose, 0.375, "the player takes 3/8 of what they would alone")
	_assert_eq(even.helpers, 1, "one helper counted")
	_assert_true(even.line().ends_with(CombatForecast.HELPERS_LINE), "the line says the helpers are counted: %s" % even.line())
	_assert_true(not even.line(true).contains(CombatForecast.HELPERS_LINE), "a spar has none (nobody draws into a 切磋)")


## The player who cannot hurt him still wins when the helper can.
func _test_helper_alone_can_win() -> void:
	var outgoing: Array[CombatAttackInput] = [_input(10, 10, 0, 0)]
	var incoming: Array[CombatAttackInput] = [_input(10, 10)]
	var lost: CombatForecast = CombatForecast.estimate(outgoing, incoming, [100], 100)
	var carried: CombatForecast = CombatForecast.estimate(outgoing, incoming, [100], 100, [], [], true, null, [], null, [_helper([_input(30, 0, 40, 40)], [_input(10, 10)], 1000)])
	_assert_true(lost.rounds_to_win == INF and carried.rounds_to_win < INF, "the helper fells him (%f)" % carried.rounds_to_win)


## Three even foes against the player and one even helper: better than alone; the numbers still
## weigh most when the first alone (with the helper) reads better.
func _test_gang_and_reason() -> void:
	var alone: CombatForecast = _alone(3)
	var helped: CombatForecast = _with([_helper([_input(10, 10), _input(10, 10), _input(10, 10)], [_input(10, 10), _input(10, 10), _input(10, 10)], 100)], 3)
	_assert_true(helped.rounds_to_win < alone.rounds_to_win and helped.rounds_to_lose > alone.rounds_to_lose, "a helper shortens the fight and takes blows (%f / %f against %f / %f)" % [helped.rounds_to_win, helped.rounds_to_lose, alone.rounds_to_win, alone.rounds_to_lose])
	_assert_true(helped.verdict <= alone.verdict and helped.enemies == 3, "never worse, three enemies")
	if helped.verdict > CombatForecast.Verdict.SURE_WIN:
		_assert_eq(helped.reason, CombatForecast.Reason.NUMBERS, "still the numbers")


func _assert_near(actual: float, expected: float, message: String) -> void:
	_assert_true(absf(actual - expected) < 0.001, "%s (%f, expected %f)" % [message, actual, expected])


func _assert_true(value: bool, message: String) -> void:
	_assertion_count += 1
	if not value:
		_failures.append(message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	_assertion_count += 1
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, expected, actual])
