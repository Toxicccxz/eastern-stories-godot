class_name CombatBeatRules
extends RefCounted

## 战斗拍数 A (DECISIONS「战斗拍数」): a round is a string of beats, not one move. Each knob
## keeps ES2's value as the value left out — a record without them is ES2's one heart beat, one
## move, one busy count per round:
## - round_beats: the beats each side has in a round (the player's; an NPC's own `beats`
##   stands in for it, DECISIONS「战斗拍数」). 1 (ES2): one move a round.
## - beat_costs: what a beat of each kind costs, by the move's tag (quick / heavy / feint /
##   guard / plain) or the action's key (perform/<id>, stance, exert, item, flee, hold); a key left
##   out costs 1. All 1 (ES2): every action is one heart beat.
## - earned_beat_cap: how many beats a fighter may win in one round through its school's
##   skeleton (CombatSchoolSkeleton). 0 (ES2): none.
## - busy_in_beats: busy N confiscates the fighter's next N beats, from its nearest beat on
##   and across rounds; false (ES2): busy counts down once a heart beat, whatever the beats.
## - interleaved: the round resolves in exchange order — the player's first beat, each
##   NPC's first beat, then the remaining beats by turns; false (ES2): combatd.c's
##   participant order, each one's beats together.
## 战斗拍数 E (DECISIONS「战斗拍数 E · 重招」), what a 重 does besides its blow (the blow itself is
## CombatPowerRules.heavy_blow_percent):
## - stagger_beats: a 重 that lands throws its victim off balance (失衡): busy this many beats,
##   so the victim's nearest beat is lost (the next round's first when none is left in this).
##   0 (ES2): none.
## - exposed_percent: a 重 dodged or parried leaves its striker open (露空): the next blow at
##   them finds their dodge and parry this much lower. 0 (ES2): none.
## 师娘线修补二 (DECISIONS「玄羽乱舞的忙」):
## - perform_busy: the busy a perform leaves its performer in, by the perform's id, where the
##   game's is not its file's (PerformFunction.own_busy: hasten.c's start_busy(3)). A perform
##   left out (ES2: all of them) keeps its file's.

const COST_STANCE: StringName = &"stance"
const COST_EXERT: StringName = &"exert"
const COST_ITEM: StringName = &"item"
const COST_FLEE: StringName = &"flee"
## 战斗拍数 B: a spell cast as an order (not in the data: it costs 1, as a key left out).
const COST_CAST: StringName = &"cast"
const COST_PLAIN: StringName = &"plain"
## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): 按刀 — a beat that strikes nothing, so a 蓄
## school (CombatSchoolSkeleton.EARN_HELD_BEAT) wins a beat at the next round's start. Not in
## the data: it costs 1, as a key left out.
const COST_HOLD: StringName = &"hold"
const PERFORM_PREFIX: String = "perform/"

var round_beats: int = 1
var beat_costs: Dictionary[StringName, int] = {}
var earned_beat_cap: int = 0
var busy_in_beats: bool = false
var interleaved: bool = false
var stagger_beats: int = 0
var exposed_percent: int = 0
var perform_busy: Dictionary[StringName, int] = {}


func _init(p_round_beats: int = 1, p_beat_costs: Dictionary[StringName, int] = {}, p_earned_beat_cap: int = 0, p_busy_in_beats: bool = false, p_interleaved: bool = false) -> void:
	round_beats = p_round_beats
	beat_costs = p_beat_costs.duplicate()
	earned_beat_cap = p_earned_beat_cap
	busy_in_beats = p_busy_in_beats
	interleaved = p_interleaved


static func classic() -> CombatBeatRules:
	return CombatBeatRules.new()


func is_valid() -> bool:
	if round_beats < 1 or earned_beat_cap < 0 or stagger_beats < 0 or exposed_percent < 0 or exposed_percent > 100:
		return false
	for key: StringName in beat_costs:
		if beat_costs[key] < 1:
			return false
	for function_id: StringName in perform_busy:
		if perform_busy[function_id] < 0:
			return false
	return true


## Whether the beats change anything from ES2's one beat a round.
func is_classic() -> bool:
	return round_beats <= 1 and earned_beat_cap == 0 and not busy_in_beats and not interleaved and stagger_beats == 0 and exposed_percent == 0 and perform_busy.is_empty() and beat_costs.values().all(func(cost: int) -> bool: return cost == 1)


## The cost of a move with `tag` (平 under &"").
func cost_of_tag(tag: StringName) -> int:
	return beat_costs.get(COST_PLAIN if tag.is_empty() else tag, 1)


## The cost of an action by its key (perform/<id>, stance, exert, item, flee).
func cost_of_action(key: StringName) -> int:
	return beat_costs.get(key, 1)


## The busy the perform `function_id` leaves its performer in: the game's where it gives one,
## else `own` (its file's, PerformFunction.own_busy).
func busy_of_perform(function_id: StringName, own: int) -> int:
	return perform_busy.get(function_id, own)


## The key of a perform's cost.
static func perform_key(function_id: StringName) -> StringName:
	return StringName(PERFORM_PREFIX + String(function_id))


## Whether `key` names a perform (perform/<id>), and which.
static func perform_of(key: StringName) -> StringName:
	var text: String = String(key)
	return StringName(text.trim_prefix(PERFORM_PREFIX)) if text.begins_with(PERFORM_PREFIX) else &""


func duplicate_snapshot() -> CombatBeatRules:
	return CombatBeatRules.new(round_beats, beat_costs, earned_beat_cap, busy_in_beats, interleaved).with_heavy(stagger_beats, exposed_percent).with_perform_busy(perform_busy)


## This record with the 重's 失衡 and 露空 set (战斗拍数 E).
func with_heavy(p_stagger_beats: int, p_exposed_percent: int) -> CombatBeatRules:
	stagger_beats = p_stagger_beats
	exposed_percent = p_exposed_percent
	return self


## This record with the performs' own busy set (师娘线修补二; {} leaves each its file's).
func with_perform_busy(p_perform_busy: Dictionary[StringName, int]) -> CombatBeatRules:
	perform_busy = p_perform_busy.duplicate()
	return self


static func from_record(reader: ContentRecordReader) -> CombatBeatRules:
	var costs: Dictionary[StringName, int] = {}
	if reader.has("beat_costs"):
		var map: Dictionary[String, int] = reader.integer_map("beat_costs")
		for key: String in map:
			costs[StringName(key)] = map[key]
	var rules := CombatBeatRules.new(
		reader.integer("round_beats", 1), costs, reader.integer("earned_beat_cap", 0),
		reader.boolean("busy_in_beats", false), reader.boolean("interleaved", false),
	).with_heavy(reader.integer("stagger_beats", 0), reader.integer("exposed_percent", 0))
	if reader.has("perform_busy"):
		var busy: Dictionary[StringName, int] = {}
		var given: Dictionary[String, int] = reader.integer_map("perform_busy")
		for function_id: String in given:
			if SpecialFunctions.perform(StringName(function_id)) == null or SpecialFunctions.perform(StringName(function_id)).own_busy <= 0:
				reader.fail("perform_busy", "%s is no perform that leaves a busy of its own" % function_id)
			busy[StringName(function_id)] = given[function_id]
		rules.with_perform_busy(busy)
	if not rules.is_valid():
		reader.fail("round_beats", "round_beats and every beat cost are at least 1, earned_beat_cap, stagger_beats and every perform_busy at least 0, exposed_percent 0 to 100")
	return rules
