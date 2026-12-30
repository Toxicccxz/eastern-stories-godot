class_name CombatForecast
extends RefCounted

## 战前预判 (战斗决策层 1A, DECISIONS「战斗数值」): what a fight would come to, from the
## expected values of the same inputs the resolver draws on (CombatAttackInput both ways,
## under the same CombatPowerRules), with no draw: how many rounds the player needs to fell
## the other side and how many it needs to fell the player; the ratio is the verdict. A gang
## (DECISIONS「进门一起上」) is felled one after the other while every member strikes.
## Guarding, ripostes, specials, force hits and wounds are left out: a read, not a replay.

enum Verdict { SURE_WIN, FAVOURED, EVEN, UNFAVOURED, SURE_LOSS }
## The one thing that weighs most, for the line's second sentence.
enum Reason { NONE, NUMBERS, DODGE, WEAPON_PARRY, EXPERIENCE, DAMAGE, MY_WEAPON }

## rounds_to_win / rounds_to_lose at which each verdict ends (the last is open). DECISIONS「预判照实打」:
## set on the must-win, ordinary, faction and bounty fights the fight sim plays (96 of them, 12 duels
## each): a fight of a few big blows swings, so 占优 needs the player four times as fast and 稳赢
## eight; at 0.3 it is still a coin toss. What the bands call a win the sim won as often (none
## read better than it played); a mirror image stays 五五开.
const FIGHT_BANDS: Array[float] = [0.12, 0.25, 1.25, 2.0]
## The 切磋's bands, over the rounds to the first blow each way (a ratio of two chances).
const SPAR_BANDS: Array[float] = [0.5, 0.8, 1.25, 2.0]
const LOOP_FACTOR: float = 2.0 / 3.0

var verdict: Verdict = Verdict.EVEN
var reason: Reason = Reason.NONE
## The other side's count.
var enemies: int = 0
## How many already at the player's side the read counts with them (DECISIONS「预判算上在场的帮手」).
var helpers: int = 0
## Expected rounds for the player to fell them all, and for them to fell the player
## (INF when a side cannot land a blow).
var rounds_to_win: float = INF
var rounds_to_lose: float = INF
## The player's chance to land a blow on the first enemy, both gates passed, and the
## first enemy's on the player.
var land_chance: float = 0.0
var enemy_land_chance: float = 0.0
## The expected 气 a round takes from the first enemy and from the player (attacks, lands,
## damage and ripostes all in), for the probe and the tests.
var mine_per_round: float = 0.0
var theirs_per_round: float = 0.0
## A 切磋 ends on the first blow that draws 气 (fight.c): its verdict is who lands first.
var spar_verdict: Verdict = Verdict.EVEN


## `outgoing[i]`: the player's attack on enemy i; `incoming[i]`: enemy i's on the player;
## `enemy_kee[i]` their 气 now; `player_kee` the player's. `outgoing_chance[i]` /
## `incoming_chance[i]`: how often each side attacks at a beat (attack_chance(); left out:
## every beat). `me` / `them[i]`: how the player and enemy i spend a round
## (CombatForecastFighter; left out: one move a round, drawn at random); `beat_rules`: the
## round's beats and what a 重 does (CombatBeatRules; null: ES2's one beat).
## DECISIONS「预判照实打」: each side's moves are read one by one under the stance and tag leans,
## the 加力 and its force hook, a 重's whole-blow weight when its two beats are paid; a round is
## the beats it has (its own, the one its school may win, less those the other's landed 重 take
## away), each beat worth the damage per beat its way of choosing gets. A gang falls one after
## the other, those still standing striking on. `helpers`: those already at the player's side who
## come in as it opens (DECISIONS「预判算上在场的帮手」, _with_helpers()).
static func estimate(
	outgoing: Array[CombatAttackInput], incoming: Array[CombatAttackInput],
	enemy_kee: Array[int], player_kee: int,
	outgoing_chance: Array[float] = [], incoming_chance: Array[float] = [], read_reason: bool = true,
	me: CombatForecastFighter = null, them: Array[CombatForecastFighter] = [], beat_rules: CombatBeatRules = null,
	helpers: Array[CombatForecastHelper] = [],
) -> CombatForecast:
	var result := CombatForecast.new()
	result.enemies = outgoing.size()
	result.helpers = helpers.size()
	if outgoing.is_empty() or outgoing.size() != incoming.size() or enemy_kee.size() != outgoing.size():
		return result
	var mine_side: CombatForecastFighter = me if me != null else CombatForecastFighter.plain()
	var stagger: float = 0.0 if beat_rules == null else float(beat_rules.stagger_beats)
	var cap: float = 0.0 if beat_rules == null else minf(1.0, float(beat_rules.earned_beat_cap))
	var count: int = outgoing.size()
	var my_reads: Array[MoveRead] = []
	var their_reads: Array[MoveRead] = []
	var sides: Array[CombatForecastFighter] = []
	var a: Array[float] = []
	var b: Array[float] = []
	for index: int in count:
		var side: CombatForecastFighter = them[index] if index < them.size() and them[index] != null else CombatForecastFighter.plain()
		sides.append(side)
		my_reads.append(read_moves(outgoing[index], mine_side, beat_rules))
		their_reads.append(null if incoming[index] == null else read_moves(incoming[index], side, beat_rules))
		a.append(outgoing_chance[index] if index < outgoing_chance.size() else 1.0)
		b.append(incoming_chance[index] if index < incoming_chance.size() else 1.0)
	# The player's beats: its own, the one its school may win, less those the gang's landed 重 take.
	var my_attacks: float = float(mine_side.beats) * my_reads[0].moves_per_beat * a[0]
	var lost: float = 0.0
	var their_attacks: Array[float] = []
	for index: int in count:
		var read: MoveRead = their_reads[index]
		var attacks: float = 0.0 if read == null else float(sides[index].beats) * read.moves_per_beat * b[index]
		their_attacks.append(attacks)
		if read != null:
			lost += float(sides[index].beats) * b[index] * read.heavy_per_beat * stagger
	var my_beats: float = maxf(0.0, float(mine_side.beats) + cap * _earn_chance(mine_side.earn, my_reads[0], my_attacks, their_reads, their_attacks) - lost)
	var mine: Array[float] = []
	var theirs: Array[float] = []
	for index: int in count:
		var read: MoveRead = their_reads[index]
		var my_land: float = my_reads[index].land
		var their_land: float = 0.0 if read == null else read.land
		mine.append(my_reads[index].per_beat * my_beats * (a[index] + (1.0 - a[index]) * b[index] * (1.0 - their_land)))
		var damage: float = 0.0
		if read != null:
			var mine_at_them: Array[MoveRead] = [my_reads[index]]
			var their_lost: float = float(mine_side.beats) * a[index] * my_reads[index].heavy_per_beat * stagger
			var their_beats: float = maxf(0.0, float(sides[index].beats) + cap * _earn_chance(sides[index].earn, read, their_attacks[index], mine_at_them, [my_attacks]) - their_lost)
			damage = read.per_beat * their_beats * (b[index] + (1.0 - b[index]) * a[index] * (1.0 - my_land))
		theirs.append(damage)
	# The gang falls in order; while one is felled, every one still standing strikes.
	var to_win: float = 0.0
	var taken: float = 0.0
	for index: int in count:
		if mine[index] <= 0.0:
			to_win = INF
			break
		var rounds: float = float(enemy_kee[index] + 1) / mine[index]
		to_win += rounds
		var standing: float = 0.0
		for later: int in range(index, count):
			standing += theirs[later]
		taken += rounds * standing
	var all_theirs: float = 0.0
	for value: float in theirs:
		all_theirs += value
	result.rounds_to_win = to_win
	if not helpers.is_empty():
		_with_helpers(result, mine, theirs, enemy_kee, player_kee, helpers, sides, beat_rules)
	elif to_win == INF:
		result.rounds_to_lose = INF if all_theirs <= 0.0 else float(player_kee + 1) / all_theirs
	else:
		result.rounds_to_lose = INF if taken <= 0.0 else float(player_kee + 1) * to_win / taken
	result.mine_per_round = mine[0]
	result.theirs_per_round = theirs[0]
	result.land_chance = land_chance_of(outgoing[0])
	result.enemy_land_chance = 0.0 if incoming[0] == null else land_chance_of(incoming[0])
	result.verdict = _verdict(result.rounds_to_win, result.rounds_to_lose)
	# Rounds to the first blow each way: 1 / chance; the spar's bands over their ratio.
	result.spar_verdict = _verdict(
		INF if result.land_chance <= 0.0 else 1.0 / result.land_chance,
		INF if result.enemy_land_chance <= 0.0 else 1.0 / result.enemy_land_chance,
		SPAR_BANDS,
	)
	if read_reason:
		result.reason = _reason(result, outgoing, incoming, enemy_kee, player_kee, outgoing_chance, incoming_chance, me, them, beat_rules, helpers)
	return result


## The fight with `helpers` beside the player (DECISIONS「预判算上在场的帮手」), read as it runs: the
## player strikes the first enemy still standing; each helper and each enemy picks whom to strike
## as feature/attack.c select_opponent() does — random(4) over its opponents, a draw past them
## falling on the first (the enemies' first is the player, the helpers' the first enemy still
## standing). Between one fall and the next every rate holds, so the read steps from fall to fall:
## rounds_to_win is when the last enemy falls, rounds_to_lose what the player took by then.
static func _with_helpers(
	result: CombatForecast, mine: Array[float], theirs: Array[float], enemy_kee: Array[int], player_kee: int,
	helpers: Array[CombatForecastHelper], sides: Array[CombatForecastFighter], beat_rules: CombatBeatRules,
) -> void:
	var count: int = mine.size()
	# helper_on[j][k]: helper j on enemy k a round; on_helper[j][k]: enemy k on helper j.
	var helper_on: Array = []
	var on_helper: Array = []
	var helper_left: Array[float] = []
	for helper: CombatForecastHelper in helpers:
		var hits: Array[float] = []
		var taken: Array[float] = []
		for index: int in count:
			hits.append(_round_damage(helper.outgoing[index] if index < helper.outgoing.size() else null, helper.fighter, CombatForecastHelper.chance_at(helper.outgoing_chance, index), beat_rules))
			taken.append(_round_damage(helper.incoming[index] if index < helper.incoming.size() else null, sides[index], CombatForecastHelper.chance_at(helper.incoming_chance, index), beat_rules))
		helper_on.append(hits)
		on_helper.append(taken)
		helper_left.append(float(helper.kee + 1))
	var enemy_left: Array[float] = []
	for index: int in count:
		enemy_left.append(float(enemy_kee[index] + 1))
	var elapsed: float = 0.0
	var lost: float = 0.0
	var to_player: float = 0.0
	# Each step fells at least one: enemies and helpers both, at most.
	for step: int in count + helpers.size() + 1:
		var standing: Array[int] = []
		for index: int in count:
			if enemy_left[index] > 0.0:
				standing.append(index)
		if standing.is_empty():
			break
		var beside: Array[int] = []
		for helper: int in helpers.size():
			if helper_left[helper] > 0.0:
				beside.append(helper)
		var on_enemy: Array[float] = []
		on_enemy.resize(count)
		on_enemy.fill(0.0)
		on_enemy[standing[0]] += mine[standing[0]]
		for helper: int in beside:
			for place: int in standing.size():
				on_enemy[standing[place]] += _opponent_share(place, standing.size()) * float(helper_on[helper][standing[place]])
		to_player = 0.0
		var on_beside: Array[float] = []
		for index: int in standing:
			to_player += _opponent_share(0, 1 + beside.size()) * theirs[index]
		for place: int in beside.size():
			var damage: float = 0.0
			for index: int in standing:
				damage += _opponent_share(place + 1, 1 + beside.size()) * float(on_helper[beside[place]][index])
			on_beside.append(damage)
		var step_rounds: float = INF
		for index: int in standing:
			if on_enemy[index] > 0.0:
				step_rounds = minf(step_rounds, enemy_left[index] / on_enemy[index])
		for place: int in beside.size():
			if on_beside[place] > 0.0:
				step_rounds = minf(step_rounds, helper_left[beside[place]] / on_beside[place])
		if step_rounds == INF:
			elapsed = INF
			break
		elapsed += step_rounds
		lost += to_player * step_rounds
		for index: int in standing:
			enemy_left[index] = 0.0 if enemy_left[index] - on_enemy[index] * step_rounds <= 0.0001 else enemy_left[index] - on_enemy[index] * step_rounds
		for place: int in beside.size():
			var helper: int = beside[place]
			helper_left[helper] = 0.0 if helper_left[helper] - on_beside[place] * step_rounds <= 0.0001 else helper_left[helper] - on_beside[place] * step_rounds
	result.rounds_to_win = elapsed
	if elapsed == INF:
		result.rounds_to_lose = INF if to_player <= 0.0 else float(player_kee + 1) / to_player
	else:
		result.rounds_to_lose = INF if lost <= 0.0 else float(player_kee + 1) * elapsed / lost


## How often select_opponent() falls on the opponent at `place` of `size` (random(4); a draw past
## the list falls on the first).
static func _opponent_share(place: int, size: int) -> float:
	if place >= mini(size, CombatOpponentSelectionService.MAX_OPPONENT_SELECTION):
		return 0.0
	var rest: int = maxi(0, CombatOpponentSelectionService.MAX_OPPONENT_SELECTION - size)
	return float(1 + (rest if place == 0 else 0)) / float(CombatOpponentSelectionService.MAX_OPPONENT_SELECTION)


## An NPC's 气 a round on one other (`input`), as `fighter` spends its beats, attacking with
## `chance` a beat.
static func _round_damage(input: CombatAttackInput, fighter: CombatForecastFighter, chance: float, beat_rules: CombatBeatRules) -> float:
	if input == null:
		return 0.0
	var side: CombatForecastFighter = fighter if fighter != null else CombatForecastFighter.plain()
	return read_moves(input, side, beat_rules).per_beat * float(side.beats) * chance


## `helpers` against the first enemy alone (the NUMBERS test).
static func _first_only(helpers: Array[CombatForecastHelper]) -> Array[CombatForecastHelper]:
	var result: Array[CombatForecastHelper] = []
	for helper: CombatForecastHelper in helpers:
		var one := CombatForecastHelper.new()
		one.outgoing = helper.outgoing.slice(0, 1)
		one.incoming = helper.incoming.slice(0, 1)
		one.outgoing_chance = helper.outgoing_chance.slice(0, 1)
		one.incoming_chance = helper.incoming_chance.slice(0, 1)
		one.kee = helper.kee
		one.fighter = helper.fighter
		result.append(one)
	return result


## One side's moves read against one defender: per beat it spends, the 气 it takes and the 重
## that land with their whole weight; the moves it makes a beat; the chance one of them lands; how
## often it stands on a 守; how often it plays the same move twice.
class MoveRead:
	extends RefCounted
	var per_beat: float = 0.0
	var heavy_per_beat: float = 0.0
	var moves_per_beat: float = 1.0
	var land: float = 0.0
	var guard_share: float = 0.0
	var repeat: float = 1.0


## `input`'s moves as `fighter` plays them under `beat_rules` (CombatForecastFighter, MoveRead).
static func read_moves(input: CombatAttackInput, fighter: CombatForecastFighter, beat_rules: CombatBeatRules = null) -> MoveRead:
	var read := MoveRead.new()
	if input == null or not input.is_valid():
		return read
	var side: CombatForecastFighter = fighter if fighter != null else CombatForecastFighter.plain()
	var rules: CombatPowerRules = input.rules
	var approved: CombatActionSet = input.approved_actions()
	var actions: Array[CombatActionDefinition] = []
	if approved != null and not approved.is_empty():
		actions = approved.actions()
	else:
		actions.append(input.selected_action)
	var beats: int = maxi(1, side.beats)
	var pays: bool = beat_rules != null and not beat_rules.is_classic()
	var lands: Array[float] = []
	var blows: Array[float] = []
	var costs: Array[float] = []
	var whole: Array[bool] = []
	for action: CombatActionDefinition in actions:
		var cost: int = 1 if beat_rules == null else beat_rules.cost_of_tag(action.tag)
		# A 重 weighs its whole blow only when its two beats are paid; one that cannot be paid eats
		# what is left of the round and strikes as an ordinary 重 (DECISIONS「战斗拍数 E · 重招」).
		var paid: bool = pays and action.tag == CombatMoveTags.HEAVY and rules.heavy_blow_percent > 0 and cost <= beats
		lands.append(_move_land(input, action.tag))
		blows.append(_move_damage(input, action, side, paid))
		costs.append(float(mini(cost, beats)))
		whole.append(paid)
	var weights: Array[float] = []
	if side.orders:
		# The player's own pick: the most damage per beat, a 守 only when nothing else is there.
		var best: int = -1
		for index: int in actions.size():
			if actions[index].tag == CombatMoveTags.GUARD and actions.size() > 1:
				continue
			if best < 0 or lands[index] * blows[index] / costs[index] > lands[best] * blows[best] / costs[best]:
				best = index
		for index: int in actions.size():
			weights.append(1.0 if index == best else 0.0)
	else:
		var total: float = 0.0
		for action: CombatActionDefinition in actions:
			weights.append(float(side.weight_of(action.tag)))
			total += weights[-1]
		if total <= 0.0:
			weights.fill(1.0)
	var sum_w: float = 0.0
	var sum_cost: float = 0.0
	var damage: float = 0.0
	var heavy: float = 0.0
	var land: float = 0.0
	var guard: float = 0.0
	for index: int in actions.size():
		sum_w += weights[index]
		sum_cost += weights[index] * costs[index]
		damage += weights[index] * lands[index] * blows[index]
		land += weights[index] * lands[index]
		if whole[index]:
			heavy += weights[index] * lands[index]
		if actions[index].tag == CombatMoveTags.GUARD:
			guard += weights[index]
	if sum_w <= 0.0 or sum_cost <= 0.0:
		return read
	read.per_beat = damage / sum_cost
	read.heavy_per_beat = heavy / sum_cost
	read.moves_per_beat = sum_w / sum_cost
	read.land = land / sum_w
	read.guard_share = guard / sum_w
	var repeat: float = 0.0
	for weight: float in weights:
		repeat += (weight / sum_w) * (weight / sum_w)
	read.repeat = repeat
	return read


## The chance a fighter whose school wins a beat by `earn` wins it in a round: its own moves
## `own` (`own_attacks` a round), the other side's at it (`others[i]`, `other_attacks[i]` a round).
static func _earn_chance(earn: StringName, own: MoveRead, own_attacks: float, others: Array[MoveRead], other_attacks: Array[float]) -> float:
	if earn.is_empty():
		return 0.0
	var none_missed: float = 1.0
	var none_landed: float = 1.0
	var attacks: float = 0.0
	for index: int in others.size():
		if others[index] == null:
			continue
		none_missed *= pow(others[index].land, other_attacks[index])
		none_landed *= pow(1.0 - others[index].land, other_attacks[index])
		attacks += other_attacks[index]
	match earn:
		CombatSchoolSkeleton.EARN_OPPONENT_MISSED:
			return 1.0 - none_missed
		CombatSchoolSkeleton.EARN_OPPONENT_LANDED:
			return 1.0 - none_landed
		CombatSchoolSkeleton.EARN_OWN_HIT_WHILE_CLOSE:
			return 1.0 - pow(1.0 - own.land, own_attacks)
		CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE:
			return 1.0 - own.repeat if own.repeat < 1.0 else 1.0
		CombatSchoolSkeleton.EARN_OWN_GUARD_MET:
			return own.guard_share * minf(1.0, attacks)
	# 蓄 (held_beat) spends a beat to win one: no beat gained over the round.
	return 0.0


## combatd.c fight(): an attack comes when random(victim cps × 3) < cor + bellicosity / 50,
## else the attacker guards that round. The chance of it, 1 when the victim has no composure
## (random(0) is 0) or is busy.
static func attack_chance(courage: int, bellicosity: int, victim_composure: int, victim_busy: bool = false) -> float:
	var bound: int = victim_composure * 3
	@warning_ignore("integer_division")
	var threshold: int = courage + bellicosity / 50
	if victim_busy or bound <= 0:
		return 1.0
	return clampf(float(threshold) / float(bound), 0.0, 1.0)


## The verdict of `to_win` rounds against `to_lose`, by `bands` (FIGHT_BANDS, SPAR_BANDS).
static func _verdict(to_win: float, to_lose: float, bands: Array[float] = FIGHT_BANDS) -> Verdict:
	if to_win == INF:
		return Verdict.SURE_LOSS
	if to_lose == INF:
		return Verdict.SURE_WIN
	var ratio: float = to_win / to_lose
	for index: int in bands.size():
		if ratio <= bands[index]:
			return index as Verdict
	return Verdict.SURE_LOSS


static func _reason(
	result: CombatForecast, outgoing: Array[CombatAttackInput], incoming: Array[CombatAttackInput],
	enemy_kee: Array[int], player_kee: int, outgoing_chance: Array[float] = [], incoming_chance: Array[float] = [],
	me: CombatForecastFighter = null, them: Array[CombatForecastFighter] = [], beat_rules: CombatBeatRules = null,
	helpers: Array[CombatForecastHelper] = [],
) -> Reason:
	var first: CombatAttackInput = outgoing[0]
	if outgoing.size() > 1:
		# Would the first alone have gone better? Then it is the numbers.
		var alone: CombatForecast = estimate([first], [incoming[0]], [enemy_kee[0]], player_kee, outgoing_chance.slice(0, 1), incoming_chance.slice(0, 1), false, me, them.slice(0, 1), beat_rules, _first_only(helpers))
		if alone.verdict < result.verdict:
			return Reason.NUMBERS
	var attacker: CombatAttackerSnapshot = first.attacker
	var defender: CombatDefenderSnapshot = first.defender
	if result.verdict >= Verdict.UNFAVOURED or result.land_chance < 0.3:
		# Bare hands against their weapons (DECISIONS「空手对兵器」): when the fight would read
		# better with the bare-hand rules even (parry the same either way), that is what loses it.
		if not attacker.has_weapon and defender.has_primary_weapon and _bare_hands_weigh(result, outgoing, incoming, enemy_kee, player_kee, outgoing_chance, incoming_chance, me, them, beat_rules, helpers):
			return Reason.WEAPON_PARRY
		# A wide experience gap lifts everything of theirs (power and defense): it comes first.
		if experience_multiplier(first) < 0.7:
			return Reason.EXPERIENCE
		if result.land_chance < 0.3:
			if defender.has_primary_weapon and not attacker.has_weapon and parry_gate(first) < dodge_gate(first):
				return Reason.WEAPON_PARRY
			return Reason.DODGE
		if result.rounds_to_lose < 4.0:
			return Reason.DAMAGE
		return Reason.NONE
	if attacker.has_weapon and not defender.has_primary_weapon and result.verdict <= Verdict.FAVOURED:
		return Reason.MY_WEAPON
	return Reason.NONE


## Whether the verdict would be better were the player's bare hands trained and met evenly (a fist
## art's bare share, both parries as their own kind; DECISIONS「空手对兵器」).
static func _bare_hands_weigh(
	result: CombatForecast, outgoing: Array[CombatAttackInput], incoming: Array[CombatAttackInput],
	enemy_kee: Array[int], player_kee: int, outgoing_chance: Array[float], incoming_chance: Array[float],
	me: CombatForecastFighter = null, them: Array[CombatForecastFighter] = [], beat_rules: CombatBeatRules = null,
	helpers: Array[CombatForecastHelper] = [],
) -> bool:
	var rules: CombatPowerRules = outgoing[0].rules
	var even: CombatPowerRules = rules.duplicate_snapshot().with_parries(
		maxi(100, rules.player_bare_parry_percent), rules.player_armed_parry_percent,
		rules.foe_bare_parry_percent, mini(100, rules.foe_armed_parry_percent),
	)
	var even_out: Array[CombatAttackInput] = []
	var even_in: Array[CombatAttackInput] = []
	for index: int in outgoing.size():
		even_out.append(_with_rules(outgoing[index], even, true))
		even_in.append(_with_rules(incoming[index], even, false))
	var evened: CombatForecast = estimate(even_out, even_in, enemy_kee, player_kee, outgoing_chance, incoming_chance, false, me, them, beat_rules, helpers)
	return evened.verdict < result.verdict


## `input` under `rules`, the player's bare hands (an outgoing attacker, an incoming defender) as
## trained ones.
static func _with_rules(input: CombatAttackInput, rules: CombatPowerRules, outgoing: bool) -> CombatAttackInput:
	if input == null:
		return null
	var attacker: CombatAttackerSnapshot = input.attacker
	var defender: CombatDefenderSnapshot = input.defender
	if outgoing:
		attacker.trained_bare_hands = not attacker.has_weapon
	else:
		defender.trained_bare_hands = not defender.has_primary_weapon
	return CombatAttackInput.new(attacker, defender, input.selected_action, input.approved_actions(), rules)


## The expected 气 one round of `input`'s attacks takes: the chance to land times the
## expected damage of do_attack() (5) and the experience defense.
static func damage_per_round(input: CombatAttackInput) -> float:
	if input == null or not input.is_valid():
		return 0.0
	return land_chance_of(input) * expected_damage(input)


## P(random(ap + dp) >= dp) × P(random(ap + pp) >= pp), the resolver's two gates.
static func land_chance_of(input: CombatAttackInput) -> float:
	return _land_at(input, float(attack_power(input)), float(dodge_power(input)), float(parry_power(input)))


## The share of blows at power `ap` that land past the dodge `dp` and the parry `pp`. At a small beast
## (DECISIONS「小野兽」) one that never parries has the dodge alone, and the player's misses in a row
## wear its defense down (CombatPowerRules.small_beast_defense_percent()): one over the blows it
## takes on average for one to land.
static func _land_at(input: CombatAttackInput, ap: float, dp: float, pp: float) -> float:
	if not input.defender.small_beast:
		return ap / (ap + dp) * ap / (ap + pp)
	var rules: CombatPowerRules = input.rules
	var last: int = maxi(rules.small_beast_ease_after, rules.small_beast_sure_after) if input.attacker.player else 0
	var blows: float = 0.0
	# How often a run of misses gets this long.
	var reached: float = 1.0
	for misses: int in last + 1:
		var left: float = float(rules.small_beast_defense_percent(misses)) / 100.0
		var land: float = ap / (ap + dp * left)
		if rules.small_beast_parry_percent > 0:
			land *= ap / (ap + pp * left)
		blows += reached if misses < last else reached / land
		reached *= 1.0 - land
	return 1.0 / blows


static func attack_power(input: CombatAttackInput) -> int:
	var attacker: CombatAttackerSnapshot = input.attacker
	return maxi(1, CombatMath.skill_power(CombatSkillPowerInput.new(
		attacker.living, attacker.effective_attack_skill_level, attacker.attack_usage_bonus,
		attacker.combat_experience, attacker.maximum_spirit, attacker.current_spirit,
	), input.rules))


static func dodge_gate(input: CombatAttackInput) -> float:
	var ap: int = attack_power(input)
	return float(ap) / float(ap + dodge_power(input))


static func dodge_power(input: CombatAttackInput) -> int:
	var defender: CombatDefenderSnapshot = input.defender
	return maxi(1, CombatMath.skill_power(CombatSkillPowerInput.new(
		defender.living, defender.effective_dodge_skill_level, defender.defense_usage_bonus,
		defender.combat_experience, defender.maximum_spirit, defender.current_spirit,
	), input.rules, true))


static func parry_gate(input: CombatAttackInput) -> float:
	if input.defender.small_beast and input.rules.small_beast_parry_percent == 0:
		return 1.0
	var ap: int = attack_power(input)
	return float(ap) / float(ap + parry_power(input))


static func parry_power(input: CombatAttackInput) -> int:
	var attacker: CombatAttackerSnapshot = input.attacker
	var defender: CombatDefenderSnapshot = input.defender
	var pp: int
	var side: CombatPowerRules.ParrySide = CombatPowerRules.parry_side(attacker.player, defender.player)
	if defender.has_primary_weapon:
		pp = input.rules.parry_power(true, attacker.has_weapon, _power(defender, defender.effective_parry_skill_level, input.rules), 0, side)
	elif attacker.has_weapon and input.rules.bare_parry_percent_for(side) == 0:
		pp = 0
	else:
		pp = input.rules.parry_power(false, attacker.has_weapon, 0, _power(defender, defender.effective_unarmed_skill_level, input.rules), side)
	if defender.small_beast:
		@warning_ignore("integer_division")
		pp = pp * input.rules.small_beast_parry_percent / 100
	return maxi(1, pp)


static func _power(defender: CombatDefenderSnapshot, level: int, rules: CombatPowerRules) -> int:
	return CombatMath.skill_power(CombatSkillPowerInput.new(
		defender.living, level, defender.defense_usage_bonus,
		defender.combat_experience, defender.maximum_spirit, defender.current_spirit,
	), rules, true)


## E[(d + random(d)) / 2] with the action's damage percent, plus E[(str + random(str)) / 2],
## averaged over the actions the fight may select (the input's approved set: random(n) picks
## any of them; Codex on #206), then the experience defense's expected share.
static func expected_damage(input: CombatAttackInput) -> float:
	var attacker: CombatAttackerSnapshot = input.attacker
	var approved: CombatActionSet = input.approved_actions()
	var actions: Array[CombatActionDefinition] = []
	if approved != null and not approved.is_empty():
		actions = approved.actions()
	else:
		actions.append(input.selected_action)
	var total: float = 0.0
	for action: CombatActionDefinition in actions:
		total += _action_damage(attacker, action, input.rules)
	return maxf(0.0, total / float(actions.size()) * experience_multiplier(input))


static func _action_damage(attacker: CombatAttackerSnapshot, action: CombatActionDefinition, rules: CombatPowerRules = null) -> float:
	var bare: int = 0 if rules == null else rules.bare_damage(attacker.has_weapon, attacker.effective_attack_skill_level, attacker.trained_bare_hands)
	var damage: float = _half_with_draw(attacker.projected_apply_damage + bare)
	if action != null and action.damage_percent != 0:
		damage += float(action.damage_percent) * damage / 100.0
	var strength: int = CombatMath.effective_strength(attacker.strength_projection)
	if action != null and action.force_percent != 0:
		@warning_ignore("integer_division")
		strength += action.force_percent * strength / 100
	if strength > 0:
		damage += _half_with_draw(strength)
	return damage


## The chance a move with `tag` lands: the gates with the stance's and the tag's leans on the
## attack power and on the defender's dodge and parry (CombatAttackResolver's percent sites).
static func _move_land(input: CombatAttackInput, tag: StringName) -> float:
	var rules: CombatPowerRules = input.rules
	var attacker: CombatAttackerSnapshot = input.attacker
	var defender: CombatDefenderSnapshot = input.defender
	var ap: float = float(attack_power(input))
	var lean: int = attacker.attack_power_percent + CombatMoveTags.attack_percent(tag, CombatMoveTags.NONE, rules.action_tag_bonus_percent, 0)
	ap = maxf(1.0, ap + ap * float(lean) / 100.0)
	var dp: float = float(dodge_power(input))
	dp = maxf(1.0, dp + dp * float(defender.dodge_power_percent) / 100.0)
	var pp: float = float(parry_power(input))
	var parry_lean: int = defender.parry_power_percent + CombatMoveTags.parry_percent(tag, rules.action_tag_bonus_percent)
	pp = maxf(1.0, pp + pp * float(parry_lean) / 100.0)
	return _land_at(input, ap, dp, pp)


## The expected 气 a landed `action` of `input` takes as `fighter` strikes it: do_attack() (5) with
## the fighter's 加力 and the force hook's expected share in the strength, the stance's and the
## tag's lean on the whole blow, a paid 重's whole-blow weight, the experience defense.
static func _move_damage(input: CombatAttackInput, action: CombatActionDefinition, fighter: CombatForecastFighter, paid_heavy: bool) -> float:
	var rules: CombatPowerRules = input.rules
	var attacker: CombatAttackerSnapshot = input.attacker
	var bare: int = rules.bare_damage(attacker.has_weapon, attacker.effective_attack_skill_level, attacker.trained_bare_hands)
	var damage: float = _half_with_draw(attacker.projected_apply_damage + bare)
	if action != null and action.damage_percent != 0:
		damage += float(action.damage_percent) * damage / 100.0
	var projection: CombatStrengthProjection = attacker.strength_projection
	var factor: int = projection.force_factor if fighter.force_factor < 0 else fighter.force_factor
	var strength: float = float(projection.base_strength + factor + projection.strength_modifier)
	strength += _force_share(input, fighter, factor, strength)
	if action != null and action.force_percent != 0:
		strength += float(action.force_percent) * strength / 100.0
	if strength > 0.0:
		damage += (strength + (strength - 1.0) / 2.0) / 2.0
	damage = maxf(0.0, damage)
	var tag: StringName = CombatMoveTags.NONE if action == null else action.tag
	var lean: int = attacker.damage_percent_bonus + CombatMoveTags.damage_percent(tag, CombatMoveTags.NONE, rules.action_tag_bonus_percent, 0, rules.heavy_blow_percent > 0 and paid_heavy)
	damage += damage * float(lean) / 100.0
	if paid_heavy:
		damage += damage * float(rules.heavy_blow_percent) / 100.0
	return maxf(0.0, damage * experience_multiplier(input))


## The force hook's expected share of a landed blow's strength (StandardForceHitPolicy): with
## `factor` 加力 and the fighter's 内力 above it, (内力 − factor) / 20 + factor − the defender's
## 内力 / 25, less their armour against force, taken when random(force level) falls under it.
static func _force_share(input: CombatAttackInput, fighter: CombatForecastFighter, factor: int, strength: float) -> float:
	var attacker: CombatAttackerSnapshot = input.attacker
	var defender: CombatDefenderSnapshot = input.defender
	if (
		factor == 0 or attacker.mapped_force_skill_id.is_empty() or attacker.inner_force_percent <= 0
		or fighter.current_force <= factor
		or attacker.force_hit_policy_status != CombatHitPolicyStatus.Value.STANDARD_FORCE
		or attacker.projected_force_skill_type != StandardForceHitPolicy.FORCE_SKILL_ID
		or defender.projected_force_skill_type != StandardForceHitPolicy.FORCE_SKILL_ID
	):
		return 0.0
	var share: float = float(fighter.current_force - factor) / 20.0 + float(factor) - float(defender.current_inner_force) / 25.0
	if share < 0.0:
		return maxf(share, -strength) * float(attacker.inner_force_percent) / 100.0
	share -= float(defender.armor_vs_force)
	if strength + share < 0.0:
		return -strength
	if share <= 0.0:
		return 0.0
	var level: int = attacker.effective_force_skill_level
	var chance: float = 1.0 if level <= 0 else clampf(share / float(level), 0.0, 1.0)
	return share * chance * float(attacker.inner_force_percent) / 100.0


## E[(n + random(n)) / 2] = (n + (n - 1) / 2) / 2 for n > 0.
static func _half_with_draw(n: int) -> float:
	if n <= 0:
		return 0.0
	return (float(n) + float(n - 1) / 2.0) / 2.0


## The share of a blow the experience defense leaves: MODERN's one bounded reduction, or
## the expected value of combatd.c's `while random(f) > exp: damage -= damage / 3; f /= 2`.
static func experience_multiplier(input: CombatAttackInput) -> float:
	var rules: CombatPowerRules = input.rules
	var mine: int = input.attacker.combat_experience
	var theirs: int = input.defender.combat_experience
	if rules.experience_defense == CombatPowerRules.ExperienceDefense.MODERN:
		return 1.0 - float(rules.experience_defense_percent(mine, theirs)) / 100.0
	var alive: float = 1.0
	var expected: float = 0.0
	var factor: int = theirs
	var kept: float = 1.0
	for _step: int in 64:
		var go_on: float = 0.0 if factor <= 0 else maxf(0.0, float(factor - mine - 1)) / float(factor)
		expected += alive * (1.0 - go_on) * kept
		alive *= go_on
		if alive < 0.0001:
			break
		kept *= LOOP_FACTOR
		@warning_ignore("integer_division")
		factor /= 2
	return expected + alive * kept


## TRANSLATORS: the fight forecast's one word, after an enemy's name on its battle card (DECISIONS「战斗界面」).
const VERDICT_WORDS: Dictionary[Verdict, String] = {
	Verdict.SURE_WIN: "稳赢",
	Verdict.FAVOURED: "占优",
	Verdict.EVEN: "五五开",
	Verdict.UNFAVOURED: "吃亏",
	Verdict.SURE_LOSS: "必败",
}
## TRANSLATORS: the fight forecast before a fight (native): {pronoun} is 他/她/它.
const VERDICT_LINES: Dictionary[Verdict, String] = {
	Verdict.SURE_WIN: "稳赢：{pronoun}远不是你的对手。",
	Verdict.FAVOURED: "占优：你比{pronoun}强一些。",
	Verdict.EVEN: "五五开：{pronoun}和你不相上下。",
	Verdict.UNFAVOURED: "吃亏：{pronoun}比你强，打起来要吃亏。",
	Verdict.SURE_LOSS: "必败：{pronoun}远比你强，别打。",
}
## TRANSLATORS: the fight forecast's second sentence, what weighs most: {pronoun} is 他/她/它, {count} how many stand on that side.
const REASON_LINES: Dictionary[Reason, String] = {
	Reason.NUMBERS: "{pronoun}这边有 {count} 个人一起上。",
	Reason.DODGE: "{pronoun}的闪躲比你高得多，你很难打中。",
	Reason.WEAPON_PARRY: "{pronoun}有兵刃在手，你空手难以近身。",
	Reason.EXPERIENCE: "{pronoun}的经验比你多得多，你的拳脚落不实。",
	Reason.DAMAGE: "{pronoun}下手太重，你撑不了几回合。",
	Reason.MY_WEAPON: "你有兵刃在手，{pronoun}空手挡不住。",
}

## TRANSLATORS: the fight forecast's last sentence when it counts those already at the player's side (DECISIONS「预判算上在场的帮手」).
const HELPERS_LINE: String = "这是算上你身边帮手的。"

## TRANSLATORS: the 切磋 forecast (native): {pronoun} is 他/她/它; a spar ends on the first blow that lands.
const SPAR_LINES: Dictionary[Verdict, String] = {
	Verdict.SURE_WIN: "切磋稳赢：{pronoun}的招式你一眼看穿。",
	Verdict.FAVOURED: "切磋占优：你多半先打中{pronoun}。",
	Verdict.EVEN: "切磋五五开：谁先打中谁赢。",
	Verdict.UNFAVOURED: "切磋吃亏：{pronoun}多半先打中你。",
	Verdict.SURE_LOSS: "切磋必输：{pronoun}的招式你接不住。",
}


## The one word of `verdict`, translated.
static func verdict_word(verdict: int) -> String:
	return TranslationServer.translate(VERDICT_WORDS.get(verdict, VERDICT_WORDS[Verdict.EVEN]))


## The line, untranslated, with {pronoun} and {count} left to the caller; `spar` reads a
## 切磋 (who lands first, no reason).
func line(spar: bool = false) -> String:
	return "".join(line_parts(spar))


## The line's sentences, untranslated, each a message of its own (the verdict, then the reason):
## a translation has the sentences, not the two run together.
func line_parts(spar: bool = false) -> PackedStringArray:
	if spar:
		return PackedStringArray([SPAR_LINES[spar_verdict]])
	var parts := PackedStringArray([VERDICT_LINES[verdict]])
	if reason != Reason.NONE:
		parts.append(REASON_LINES[reason])
	if helpers > 0:
		parts.append(HELPERS_LINE)
	return parts
