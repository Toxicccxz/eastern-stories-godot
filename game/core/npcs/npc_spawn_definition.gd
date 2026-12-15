class_name NpcSpawnDefinition
extends RefCounted

const DEFAULT_PRESENCE_RADIUS: int = 120

enum InitialSpawnPolicy {
	INVALID,
	INITIAL_ONLY,
	## Made with the world but absent until a room rule calls them in (keep2.c
	## valid_leave() new()s its guards); a room reset does not remake them.
	SUMMONED,
	## One of a `draw` group (d/temple/road2.c's guards on duty): made with the world
	## but absent; at the world's start and at each reset of its room one spawn of the
	## group is drawn and comes, or is made anew, or is called home. The others stay as
	## they are (an earlier draw stays on duty; a dead one waits until it is drawn).
	DRAWN,
}

## An ordinary street resident who spends the night on another map instead of
## disappearing indoors. Their original spawn and identity stay with them.
var night_zone: StringName = &""
var _spawn_id: StringName
var _npc_definition_id: StringName
var _map_id: StringName
var _zone_id: StringName
var _spawn_point_ids: Array[StringName] = []
var _quantity: int
var _legacy_source_room_path: String
var _legacy_quantity: int
var _initial_spawn_policy: int
var _presence_radius: int
var _draw_group: StringName = &""
var _once: bool = false

var spawn_id: StringName:
	get:
		return _spawn_id
var npc_definition_id: StringName:
	get:
		return _npc_definition_id
var map_id: StringName:
	get:
		return _map_id
var zone_id: StringName:
	get:
		return _zone_id
var quantity: int:
	get:
		return _quantity
var legacy_source_room_path: String:
	get:
		return _legacy_source_room_path
var legacy_quantity: int:
	get:
		return _legacy_quantity
var initial_spawn_policy: int:
	get:
		return _initial_spawn_policy
## Pixels around the NPC body in which the player is "in its room" for aggression.
var presence_radius: int:
	get:
		return _presence_radius
var summoned: bool:
	get:
		return _initial_spawn_policy == InitialSpawnPolicy.SUMMONED
## The group a DRAWN spawn is one of; "" for the others.
var draw_group: StringName:
	get:
		return _draw_group
var drawn: bool:
	get:
		return _initial_spawn_policy == InitialSpawnPolicy.DRAWN
## Absent when the world is made (SUMMONED or DRAWN), or on the story's stage (`present`).
var starts_absent: bool:
	get:
		return _initial_spawn_policy != InitialSpawnPolicy.INITIAL_ONLY or staged


## Native (主线 A; DECISIONS「剧情演出」): a spawn on the story's stage is there only while
## `present` holds (a JournalEntryDefinition `when`: a quest ledger key, a mark …) and `until`
## does not, judged when the player comes onto its map (WorldStoryPresence), never in front
## of them; off the stage its NPCs leave for good. Null: no such condition.
var _present: JournalEntryDefinition
var _until: JournalEntryDefinition
var present: JournalEntryDefinition:
	get:
		return _present
var until: JournalEntryDefinition:
	get:
		return _until
var staged: bool:
	get:
		return _present != null or _until != null


## Native (主线卡死点; DECISIONS「主线卡死点」): an ES2 room's own people whom the story takes off its
## stage one day (`until`) or for a while (`present`, 修补 Z: 乔阴's 骆云舟 while he is in the capital):
## there from the world's start, as in ES2. While they are on the stage, a room reset makes one who
## died anew, as ES2's reset() does. A native room's own people are residents when their spawn says
## `resident` true (势力线复查: the 逆灵宫's 道士, there until its 余孽 are settled); a native spawn that does
## not is one of the story's own, gone for good once dead.
var resident: bool:
	get:
		return (
			staged and _initial_spawn_policy == InitialSpawnPolicy.INITIAL_ONLY
			and not _once and (_native_resident or not _legacy_source_room_path.begins_with("native"))
		)
var _native_resident: bool = false
## A resident the story takes away only for a while (its `present`): off the stage it steps aside and
## comes back when `present` holds again, as a day phase's people do (WorldStoryPresence.stage).
## Story guests whose invitations can recur also withdraw, but are not remade on death.
var returns_to_stage: bool = false
var away_for_a_while: bool:
	get:
		return (resident or returns_to_stage) and _present != null


## Whether a room reset makes one of this spawn who died anew: an ES2 room's object (not on the
## story's stage, not summoned, not made once), one of a draw group, or a resident on its stage.
func remade_by_reset() -> bool:
	if _once or summoned:
		return false
	return drawn or not staged or resident


func with_presence(p_present: JournalEntryDefinition, p_until: JournalEntryDefinition) -> NpcSpawnDefinition:
	_present = p_present
	_until = p_until
	return self


func with_native_resident(flag: bool) -> NpcSpawnDefinition:
	_native_resident = flag
	return self


func _init(
	p_spawn_id: StringName = &"",
	p_npc_definition_id: StringName = &"",
	p_map_id: StringName = &"",
	p_zone_id: StringName = &"",
	p_spawn_point_ids: Array[StringName] = [],
	p_quantity: int = 0,
	p_legacy_source_room_path: String = "",
	p_legacy_quantity: int = 0,
	p_initial_spawn_policy: int = InitialSpawnPolicy.INVALID,
	p_presence_radius: int = DEFAULT_PRESENCE_RADIUS,
) -> void:
	_spawn_id = p_spawn_id
	_npc_definition_id = p_npc_definition_id
	_map_id = p_map_id
	_zone_id = p_zone_id
	_spawn_point_ids = p_spawn_point_ids.duplicate()
	_quantity = p_quantity
	_legacy_source_room_path = p_legacy_source_room_path
	_legacy_quantity = p_legacy_quantity
	_initial_spawn_policy = p_initial_spawn_policy
	_presence_radius = p_presence_radius


func spawn_point_ids() -> Array[StringName]:
	return _spawn_point_ids.duplicate()


## d/temple/road2.c reset()'s set("objects", ([ ... + (random(3)+1) : 1 ])): one of the
## group's spawns.
## Made once in the world's life (owner, 黑松山 plan Q2 (a): 小娟): dead or gone, no room
## reset makes it anew.
var once: bool:
	get:
		return _once


## Native (A2): the pacing knob that places this spawn at all (`training_dummies`: the
## 武馆's 木人); "" for every ES2 spawn. With the knob off the world has no such spawn.
const PACING_KNOBS: Array[StringName] = [&"training_dummies"]
var _pacing: StringName = &""
var pacing: StringName:
	get:
		return _pacing


func with_pacing(knob: StringName) -> NpcSpawnDefinition:
	_pacing = knob
	return self


## Native (前两小时 B; DECISIONS「客栈的老鼠」): the mark set on the player once none of
## this spawn's NPCs stands any more (all down or dead); "" for a spawn nobody asks about.
var _cleared_mark: String = ""
var cleared_mark: String:
	get:
		return _cleared_mark


## Native (势力线 封山 A; DECISIONS「同一个人的另一处」): `same_person` — this spawn is another place
## the person of that spawn (on the same map, made before it) stands at another time of the story
## (刘安禄 at the 山坳 once he has left the 武馆's gate). It is made with the rolls that one was made
## with: the same attributes, and no draw taken from the world's NPC stream.
var _same_person: StringName = &""
var same_person: StringName:
	get:
		return _same_person


func with_same_person(spawn_id: StringName) -> NpcSpawnDefinition:
	_same_person = spawn_id
	return self


func with_cleared_mark(mark: String) -> NpcSpawnDefinition:
	_cleared_mark = mark
	return self


## Native (路乙; DECISIONS「老松岭南坡」): `stays` — one of this spawn keeps to its place: its own chat's
## random_move() does nothing here, seen or while the player is away (the 樵夫 at his bend, whom the
## road's 柴税 is done to). False for every ES2 spawn: its people wander as npc.c lets them.
var _stays: bool = false
var stays: bool:
	get:
		return _stays


func with_stays(flag: bool) -> NpcSpawnDefinition:
	_stays = flag
	return self


func with_once(value: bool) -> NpcSpawnDefinition:
	_once = value
	return self


func with_draw_group(group: StringName) -> NpcSpawnDefinition:
	_draw_group = group
	if not group.is_empty():
		_initial_spawn_policy = InitialSpawnPolicy.DRAWN
	return self


func is_valid() -> bool:
	if (
		_spawn_id.is_empty()
		or _npc_definition_id.is_empty()
		or _map_id.is_empty()
		or _zone_id.is_empty()
		or _quantity <= 0
		or _legacy_quantity <= 0
		or _quantity != _legacy_quantity
		or _spawn_point_ids.size() != _quantity
		or _legacy_source_room_path.is_empty()
		or _initial_spawn_policy not in [InitialSpawnPolicy.INITIAL_ONLY, InitialSpawnPolicy.SUMMONED, InitialSpawnPolicy.DRAWN]
		or (_initial_spawn_policy == InitialSpawnPolicy.DRAWN) == _draw_group.is_empty()
	):
		return false
	var seen: Dictionary[StringName, bool] = {}
	for spawn_point_id: StringName in _spawn_point_ids:
		if spawn_point_id.is_empty() or seen.has(spawn_point_id):
			return false
		seen[spawn_point_id] = true
	return true
