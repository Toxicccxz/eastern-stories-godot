class_name WorldResidentMapController
extends Node2D

signal passage_requested(portal: PortalDefinition)

## Shared physical-map contract. Authorities are injected references, never born here.
## No Session implementation, service locator or copied gameplay state.

var _player: WorldPlayerRuntimeState
var _inventory: InventoryState
var _stacks: CombinedStackCollection
var _foods: FoodCollection
var _liquids: LiquidCollection
var _item_index: WorldItemInstanceIndex
var _npc_random: NpcInitializationRandomSource
var _combat_random: CombatRandomSource
var _world_interaction_random: WorldInteractionRandomSource
var _item_id_allocator: SessionItemIdAllocator
var _world_simulation_gate: WorldSimulationGate
var _configured: bool = false
var _passage_definitions: Array[PortalDefinition] = []
var _passages: Array[WorldPassageArea2D] = []

var _staged_area_monitoring: Dictionary[int, bool] = {}
var _staged_area_monitorable: Dictionary[int, bool] = {}
var _staged_area_input: Dictionary[int, bool] = {}


func map_id() -> StringName:
	return &""


func configure_world_authorities(
	p_player: WorldPlayerRuntimeState,
	p_inventory: InventoryState,
	p_stacks: CombinedStackCollection,
	p_item_index: WorldItemInstanceIndex,
	p_npc_random: NpcInitializationRandomSource,
	p_combat_random: CombatRandomSource,
	p_world_interaction_random: WorldInteractionRandomSource,
	p_item_id_allocator: SessionItemIdAllocator,
	p_world_simulation_gate: WorldSimulationGate,
	p_foods: FoodCollection = null,
	p_liquids: LiquidCollection = null,
) -> bool:
	if (
		_configured
		or p_player == null
		or not p_player.is_valid()
		or p_inventory == null
		or p_stacks == null
		or p_item_index == null
		or p_npc_random == null
		or p_combat_random == null
		or p_world_interaction_random == null
		or p_item_id_allocator == null
		or not p_item_id_allocator.is_valid()
		or p_world_simulation_gate == null
	):
		return false
	_player = p_player
	_inventory = p_inventory
	_stacks = p_stacks
	_foods = p_foods
	_liquids = p_liquids
	_item_index = p_item_index
	_npc_random = p_npc_random
	_combat_random = p_combat_random
	_world_interaction_random = p_world_interaction_random
	_item_id_allocator = p_item_id_allocator
	_world_simulation_gate = p_world_simulation_gate
	_configured = true
	return true


func initialize_map() -> bool:
	return false


## How a piece of a map's start came out (initialize_step()).
enum StartStep { MORE, DONE, FAILED }
## Set before the map enters the tree by a start in slices (WorldSessionController): _ready
## leaves the start to the one who calls initialize_step().
var starts_in_steps: bool = false


## initialize_map() a piece at a time: MORE until the map is initialized.
func initialize_step() -> StartStep:
	return StartStep.FAILED


var _steps_shown: bool = true
var _steps_layers: Array[TileMapLayer] = []


## Before the map enters the tree to start in steps, frames going by with it there: it is not
## drawn, and its tile layers are off (a layer in the tree builds its collision at the frame's
## end: a town's worth, for a map that leaves the tree as soon as its people are made).
func begin_start_in_steps() -> void:
	starts_in_steps = true
	_steps_shown = visible
	visible = false
	_steps_layers = []
	for node: Node in find_children("*", "TileMapLayer", true, false):
		var layer: TileMapLayer = node as TileMapLayer
		if layer.enabled:
			layer.enabled = false
			_steps_layers.append(layer)


## The start in steps is over (before the map leaves the tree in that same frame): as it was.
func end_start_in_steps() -> void:
	starts_in_steps = false
	for layer: TileMapLayer in _steps_layers:
		layer.enabled = true
	_steps_layers = []
	visible = _steps_shown


func is_map_initialized() -> bool:
	return false


func initialization_count() -> int:
	return 0


func runtime_player_body() -> WorldCharacterBody2D:
	return null


func resident_npcs() -> Array[NpcRuntimeState]:
	return []


func find_resident_npc(_character_id: StringName) -> NpcRuntimeState:
	return null


func resolve_spawn_marker(_spawn_point_id: StringName) -> WorldSpawnMarker2D:
	return null


func spawn_matches_zone(
	_spawn_point_id: StringName,
	_zone_id: StringName,
) -> bool:
	return false


## Whether `point` lies in the zone (its centre rule, as a body's).
func point_in_zone(_point: Vector2, _zone_id: StringName) -> bool:
	return false


func resolve_location(
	_zone_id: StringName,
	_combat_location_id: StringName,
) -> WorldLocationState:
	return null


func location_for_zone(_zone_id: StringName) -> WorldLocationState:
	return null


func configure_passage(portal: PortalDefinition) -> bool:
	if is_map_initialized() or portal == null or not portal.is_valid() or portal.source_map_id != map_id():
		return false
	for existing: PortalDefinition in _passage_definitions:
		if existing.portal_id == portal.portal_id:
			return false
	_passage_definitions.append(portal)
	return true


func initialize_passages() -> bool:
	for node: Node in find_children("*", "Area2D", true, false):
		var passage: WorldPassageArea2D = node as WorldPassageArea2D
		if passage == null:
			continue
		for portal: PortalDefinition in _passage_definitions:
			if portal.portal_id == passage.portal_id:
				if location_for_zone(portal.source_zone_id) == null or not passage.configure(portal, self):
					return false
				_passages.append(passage)
	return _passages.size() == _passage_definitions.size()


## Opens or shuts the scene passage of `portal_id` (a hidden passage). False
## when this map has no configured passage for it.
func set_portal_open(portal_id: StringName, open: bool) -> bool:
	for passage: WorldPassageArea2D in _passages:
		if passage.portal_id == portal_id:
			passage.set_open(open)
			return true
	return false


## Where the scene passage of `portal_id` stands, or Vector2.INF when this map has none.
func passage_position(portal_id: StringName) -> Vector2:
	for passage: WorldPassageArea2D in _passages:
		if passage.portal_id == portal_id:
			return passage.global_position
	return Vector2.INF


func is_portal_open(portal_id: StringName) -> bool:
	for passage: WorldPassageArea2D in _passages:
		if passage.portal_id == portal_id:
			return passage.is_open()
	return false


func clear_passage_contacts() -> void:
	for passage: WorldPassageArea2D in _passages:
		passage.clear_contact()


## The room's valid_leave() for a passage the player stepped onto: false when it
## refuses (the map tells why and keeps the player back); else it does what leaving
## does (a portal's set_mark). The plain physical map has no rules.
func leave_by_passage(_portal: PortalDefinition, _passage: WorldPassageArea2D) -> bool:
	return true


## Whether a way back to the map `map_id` lies ahead of the player where they stand now, walking
## on by `heading` (the way the held keys point on the map): an open passage of this map that leads
## there, its nearest edge no more than `reach` px off and within the cone `cosine` of the heading
## (WorldResidentMapCoordinator: a staircase sets one down facing the stairs back).
func way_back_ahead(map_id: StringName, heading: Vector2, reach: float, cosine: float) -> bool:
	var body: WorldCharacterBody2D = runtime_player_body()
	if body == null or heading.is_zero_approx():
		return false
	var from: Vector2 = body.global_position
	for passage: WorldPassageArea2D in _passages:
		if not passage.is_open() or passage.portal() == null or passage.portal().destination_map_id != map_id:
			continue
		var rect: Rect2 = passage.global_rect()
		var toward: Vector2 = from.clamp(rect.position, rect.end) - from
		if toward.length() <= reach and (toward.is_zero_approx() or toward.normalized().dot(heading.normalized()) >= cosine):
			return true
	return false


## Whether a body centred on `point` would stand on an open passage (and walk on through it).
func point_in_passage(point: Vector2) -> bool:
	for passage: WorldPassageArea2D in _passages:
		if passage.is_open() and passage.global_rect().grow(MapPlacementValidator.CHARACTER_FOOTPRINT.x / 2.0).has_point(point):
			return true
	return false


func is_passage_current(portal: PortalDefinition) -> bool:
	for passage: WorldPassageArea2D in _passages:
		if passage.is_current(portal):
			return true
	return false


func prepare_for_activation(_spawn_point_id: StringName) -> bool:
	return false


## prepare_for_activation() with the player's body put at `point` instead of a marker.
func prepare_for_activation_at(_point: Vector2) -> bool:
	return false


func complete_activation() -> bool:
	return false


func prepare_for_deactivation() -> void:
	pass


func resume_after_relationship_reconciliation() -> void:
	pass


## The player left this map for another one: the handoff completed.
func player_departed() -> void:
	pass


func encounter_combat_bindings(
	_encounter: CombatEncounter,
) -> Array[CombatSliceCharacterBinding]:
	return []


func encounter_skill_effect_registry() -> SkillImprovementEffectRegistry:
	return null


func freeze_world_gameplay(_encounter_id: StringName) -> bool:
	return false


func thaw_world_gameplay(_encounter_id: StringName) -> bool:
	return false


func suspend_for_session_swap() -> bool:
	return false


func resume_after_session_swap_rollback() -> bool:
	return false


func replace_combat_random_source(_value: CombatRandomSource) -> bool:
	return false


func replace_world_interaction_random_source(
	_value: WorldInteractionRandomSource,
) -> bool:
	return false


## RESTORE candidates use the real authored scenes while keeping every Area,
## input surface, and process callback inert until the candidate is activated.
func set_restore_staging(staged: bool) -> void:
	process_mode = Node.PROCESS_MODE_DISABLED if staged else Node.PROCESS_MODE_INHERIT
	for node: Node in find_children("*", "Area2D", true, false):
		var area: Area2D = node as Area2D
		if area == null:
			continue
		var key: int = area.get_instance_id()
		if staged:
			if not _staged_area_monitoring.has(key):
				_staged_area_monitoring[key] = area.monitoring
				_staged_area_monitorable[key] = area.monitorable
				_staged_area_input[key] = area.input_pickable
			area.monitoring = false
			area.monitorable = false
			area.input_pickable = false
		elif _staged_area_monitoring.has(key):
			area.monitoring = _staged_area_monitoring[key]
			area.monitorable = _staged_area_monitorable[key]
			area.input_pickable = _staged_area_input[key]
	if not staged:
		_staged_area_monitoring.clear()
		_staged_area_monitorable.clear()
		_staged_area_input.clear()
