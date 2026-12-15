class_name RoadHappenings
extends RefCounted

## Native (路甲; DECISIONS「路上的事」): the rule of a map's RoadHappeningTable. Everything it
## remembers is in CharacterState.roads (saved), so a Continue finds the road as it was left and
## draws nothing again:
## - "<map>#rolls": how many draws this map has made (the position in its own stream);
## - "<map>/<id>": the happening under way there, with how many walk-ins it has seen (1: the one
##   that drew it);
## - "<map>/<id>#over": it has ended, and is never drawn again;
## - "<map>#rest": one ended as the player left; the next walk-in brings nothing.
## The draws are a stream of their own: hash(seed, map, the draw's number), `seed` the world's
## interaction seed (saved), so they take nothing from the NPC, combat or interaction streams and
## no spawn baseline moves.
## A walk-in (the player coming onto the map on foot: a passage, never a cart, a Continue or a
## scene's move):
## - with a happening under way and settled (its `over` holds): it ends; nothing else comes this time;
## - with one under way and not settled: its next `passes` mark is set on the player; after the last
##   (or with none) it ends, else it stays;
## - with nothing under way: one draw, one in `one_in` bringing one of the happenings whose `when`
##   holds and that never ended, picked by a second draw.
## Leaving the map, by any way (leave()): a happening under way and settled ends there, so what
## follows it elsewhere (the one helped, met again in town) is there at once, however the player
## goes; the next walk-in then brings nothing.
## So a happening is on for the walk-in that drew it at least, the walk-in after it never brings a
## new one, and nothing else is drawn on a map until its happening is over.
## A street table (RoadHappeningTable.by_street(); DECISIONS「城里的事」) takes its walk-ins from the
## streets instead (street_step()): the player walking into one of its `zones` in a phase of the
## day that has had none yet ("<map>#phase": that phase's number + 1). A draw picks only from the
## happenings whose `near` holds the street walked into and whose place (`at`) the player cannot
## see (`in_sight`: the zones on their screen); a street no open happening is near uses up nothing;
## and while the one under way has its place in sight the step waits (the phase is not used up),
## so nothing is put up or taken down in front of the player. The phase is kept by its place in the
## day, so the same phase a day later with no walk-in between counts as had (one draw fewer, once).

const ROLLS: String = "#rolls"
const OVER: String = "#over"
const REST: String = "#rest"
const PHASE: String = "#phase"


## What a walk-in did.
class Result:
	extends RefCounted
	## The happening this walk-in drew; &"" none.
	var began: StringName = &""
	## The one that was under way and stays.
	var stays: StringName = &""
	## The one that ended as the player came.
	var ended: StringName = &""
	## The `passes` mark this walk-in set; "" none.
	var passed: String = ""


## The happening under way on `map_id`; &"" none.
static func now(state: CharacterState, map_id: StringName) -> StringName:
	if state == null:
		return &""
	var prefix: String = "%s/" % map_id
	for key: String in state.roads:
		if key.begins_with(prefix) and not key.ends_with(OVER):
			return StringName(key.substr(prefix.length()))
	return &""


## Whether the happening `key` ("<map>/<id>") is under way (a `happening` condition).
static func is_on(state: CharacterState, key: String) -> bool:
	return state != null and int(state.roads.get(key, 0)) > 0


## Whether the happening `key` has ended.
static func is_over(state: CharacterState, key: String) -> bool:
	return state != null and state.roads.has(key + OVER)


## The player walks onto `table`'s map. `holds`: (JournalEntryDefinition) -> whether it holds for
## them now (none: nothing does).
static func walk_in(state: CharacterState, table: RoadHappeningTable, seed: int, holds: Callable, to_zone_id: StringName = &"", in_sight: Array[StringName] = []) -> Result:
	var result := Result.new()
	if state == null or table == null:
		return result
	if state.roads.erase(String(table.map_id) + REST):
		return result
	var on: StringName = now(state, table.map_id)
	if not on.is_empty():
		var key: String = RoadHappeningTable.key_of(table.map_id, on)
		var under_way: RoadHappeningTable.Happening = table.happening(on)
		if under_way == null or _holds(holds, under_way.over):
			_end(state, key)
			result.ended = on
			return result
		var seen: int = int(state.roads[key])
		var index: int = seen - 1
		if index < under_way.passes.size():
			result.passed = under_way.passes[index]
			state.marks[result.passed] = 1
		if index >= under_way.passes.size() - 1:
			_end(state, key)
			result.ended = on
		else:
			state.roads[key] = seen + 1
			result.stays = on
		return result
	var rolls_key: String = String(table.map_id) + ROLLS
	var roll: int = int(state.roads.get(rolls_key, 0)) + 1
	state.roads[rolls_key] = roll
	if draw(seed, table.map_id, roll, 0, table.one_in) != 0:
		return result
	var open: Array[RoadHappeningTable.Happening] = _open(state, table, holds, to_zone_id, in_sight)
	if open.is_empty():
		return result
	var picked: RoadHappeningTable.Happening = open[draw(seed, table.map_id, roll, 1, open.size())]
	state.roads[RoadHappeningTable.key_of(table.map_id, picked.happening_id)] = 1
	result.began = picked.happening_id
	return result


## The happenings a draw on `table` may pick now: never ended, their `when` holding, not settled
## already; a street table's only those near the street walked into, their place out of sight.
static func _open(state: CharacterState, table: RoadHappeningTable, holds: Callable, to_zone_id: StringName, in_sight: Array[StringName]) -> Array[RoadHappeningTable.Happening]:
	var open: Array[RoadHappeningTable.Happening] = []
	for each: RoadHappeningTable.Happening in table.happenings:
		var key: String = RoadHappeningTable.key_of(table.map_id, each.happening_id)
		if is_over(state, key) or not (each.when == null or _holds(holds, each.when)) or _holds(holds, each.over):
			continue
		if table.by_street() and ((not each.near.is_empty() and not each.near.has(to_zone_id)) or each.at == to_zone_id or in_sight.has(each.at)):
			continue
		open.append(each)
	return open


## The player walks into `to_zone_id` on a street table's map, in the day's `phase_number`-th phase,
## seeing the zones `in_sight`: the table's walk-in when the street counts and the phase has had
## none. Null when it was no walk-in (not a street of the table, the phase used, the happening
## under way in sight, or nothing under way and nothing that could begin from here); else what
## walk_in() did.
static func street_step(state: CharacterState, table: RoadHappeningTable, seed: int, holds: Callable, phase_number: int, to_zone_id: StringName, in_sight: Array[StringName]) -> Result:
	if state == null or table == null or not table.by_street() or not table.zones.has(to_zone_id):
		return null
	var phase_key: String = String(table.map_id) + PHASE
	if int(state.roads.get(phase_key, 0)) == phase_number + 1:
		return null
	var on: StringName = now(state, table.map_id)
	if on.is_empty():
		if not state.roads.has(String(table.map_id) + REST) and _open(state, table, holds, to_zone_id, in_sight).is_empty():
			return null
	else:
		var under_way: RoadHappeningTable.Happening = table.happening(on)
		if under_way != null and (under_way.at == to_zone_id or in_sight.has(under_way.at)):
			return null
	state.roads[phase_key] = phase_number + 1
	return walk_in(state, table, seed, holds, to_zone_id, in_sight)


## The player leaves `table`'s map, by any way: the happening under way ends if it is settled (its
## `over` holds), and the next walk-in brings nothing. Returns the one that ended; &"" none.
static func leave(state: CharacterState, table: RoadHappeningTable, holds: Callable) -> StringName:
	if state == null or table == null:
		return &""
	var on: StringName = now(state, table.map_id)
	if on.is_empty():
		return &""
	var under_way: RoadHappeningTable.Happening = table.happening(on)
	if under_way != null and not _holds(holds, under_way.over):
		return &""
	_end(state, RoadHappeningTable.key_of(table.map_id, on))
	state.roads[String(table.map_id) + REST] = 1
	return on


## The `which`-th number of the map's `roll`-th draw, 0 to `below` - 1.
static func draw(seed: int, map_id: StringName, roll: int, which: int, below: int) -> int:
	if below <= 1:
		return 0
	return absi(hash([seed, String(map_id), roll, which])) % below


static func _holds(holds: Callable, condition: JournalEntryDefinition) -> bool:
	return condition != null and holds.is_valid() and bool(holds.call(condition))


static func _end(state: CharacterState, key: String) -> void:
	state.roads.erase(key)
	state.roads[key + OVER] = 1
