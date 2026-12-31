class_name WorldMapNpcs
extends RefCounted
## The NPCs standing on this map: spawned or restored in authored order, each with a
## body and its services; summoned ones, respawns and reset_room(); what they wield.
## Code moved from WorldMapController as it was; the map is `_map`.

var _map: WorldMapController
var map_characters: MapCharacterRuntimeState
var residents: Array[NpcRuntimeState] = []
var _npc_bodies: Dictionary[StringName, WorldCharacterBody2D] = {}
## The spawn each summoned NPC here came by (SummonedNpc), by spawn ID: none is in the catalog.
var _summon_spawns: Dictionary[StringName, NpcSpawnDefinition] = {}
## How far from its caller a summoned NPC comes in: clear of both 34 px bodies first
## (diagonals too), nearer only where nothing else fits.
const BESIDE: Array[int] = [48, 64, 96, 44, 28]
## Body meta: true on one that left for good by an act's `leave` (leave_for_good()): gone, not felled.
const LEFT: StringName = &"npc_left"
## Who called each summoned NPC still here (set("possessed", who)): its character ID.
var summoners: Dictionary[StringName, StringName] = {}
var npc_presence: Dictionary[StringName, Area2D] = {}
var _registered_npc_content: Dictionary[StringName, CombatSliceContentProfile] = {}
## npc_content()'s profiles, each made once: of a weapon by its item definition, of what an NPC
## comes armed with by its definition (neither changes while the game runs). What was kept of a
## definition goes with its NPC (_forget_content()).
var _weapon_content: Dictionary[StringName, CombatSliceContentProfile] = {}
var _authored_content: Dictionary[NpcDefinition, CombatSliceContentProfile] = {}

# The map's authorities, read as the controller reads them.
var session: WorldSessionController:
	get: return _map.session
var player_body: WorldCharacterBody2D:
	get: return _map.player_body
var map: StringName:
	get: return _map.map
var _initialized: bool:
	get: return _map.is_map_initialized()
var _player: WorldPlayerRuntimeState:
	get: return _map.player_runtime()
var _inventory: InventoryState:
	get: return _map.inventory_state()
var _stacks: CombinedStackCollection:
	get: return _map.stack_collection()
var _foods: FoodCollection:
	get: return _map.food_collection()
var _liquids: LiquidCollection:
	get: return _map.liquid_collection()
var _item_index: WorldItemInstanceIndex:
	get: return _map.item_instance_index()
var _item_id_allocator: SessionItemIdAllocator:
	get: return _map.item_id_allocator()
var _npc_random: NpcInitializationRandomSource:
	get: return _map.npc_random_source()
var _world_simulation_gate: WorldSimulationGate:
	get: return _map.world_simulation_gate()


func _init(controller: WorldMapController) -> void:
	_map = controller


## The map's spawns in authored order and the one spawn_next() makes next (-1: not begun).
var _spawns_due: Array[NpcSpawnDefinition] = []
var _spawn_at: int = -1
## Where the NPC stream stood as each spawn was made: a `same_person` spawn is made from there again.
## (Only the game's own stream can be read back; a scripted one of a test just draws on.)
var _rolled_from: Dictionary[StringName, RandomStreamSnapshot] = {}


## Spawns are created in authored order: it fixes each NPC's random draws and loadout item
## identities. A spawn a call (a journey's start in slices breathes between two): the next
## spawn's people, MORE until the last is made; then what follows them all, and DONE. The
## same people in the same order with the same draws, however the calls are spread.
func spawn_next() -> WorldResidentMapController.StartStep:
	var catalog: ContentCatalog = GameContent.catalog()
	if _spawn_at < 0:
		_spawns_due = catalog.spawns_for_map(map)
		_rolled_from = {}
		_spawn_at = 0
	if _spawn_at < _spawns_due.size():
		if not _make_spawn(_spawns_due[_spawn_at], catalog):
			return WorldResidentMapController.StartStep.FAILED
		_spawn_at += 1
		return WorldResidentMapController.StartStep.MORE
	_spawns_due = []
	_rolled_from = {}
	# road2.c: create() → setup() → reset() puts the first draw on duty.
	for group: StringName in _draw_groups(""):
		_draw_on_duty(group, false)
	return WorldResidentMapController.StartStep.DONE if _map.floor_items.spawn_floor_items() else WorldResidentMapController.StartStep.FAILED


func _make_spawn(spawn: NpcSpawnDefinition, catalog: ContentCatalog) -> bool:
	var stream: GodotNpcInitializationRandomSource = _npc_random as GodotNpcInitializationRandomSource
	var rolls: NpcInitializationRandomSource = _npc_random
	if stream != null and not spawn.same_person.is_empty():
		# DECISIONS「同一个人的另一处」: the first one's rolls over again, none taken from the stream.
		var replay := GodotNpcInitializationRandomSource.new()
		if not _rolled_from.has(spawn.same_person) or not replay.restore_random_state(_rolled_from[spawn.same_person]):
			push_error("spawn %s: %s was not made before it on this map" % [spawn.spawn_id, spawn.same_person])
			return false
		rolls = replay
	elif stream != null:
		_rolled_from[spawn.spawn_id] = stream.capture_random_state()
	var created: Array[NpcRuntimeState] = NpcCharacterStateFactory.new().create_spawn_instances_with(
		spawn,
		catalog.npc(spawn.npc_definition_id),
		_map.location_for_zone(spawn.zone_id),
		_inventory,
		_stacks,
		rolls,
		catalog.loadout_items_by_id(),
		_item_id_allocator.scope,
	)
	if created.size() != spawn.quantity:
		push_error("spawn %s could not be created; check its npc, map and zone" % spawn.spawn_id)
		return false
	for npc: NpcRuntimeState in created:
		if not _register_loadout(npc):
			return false
	for npc: NpcRuntimeState in created:
		var marker: WorldSpawnMarker2D = _map.resolve_spawn_marker(npc.spawn_point_id)
		if marker == null or not _add_npc_body(npc, marker.global_position):
			return false
		if spawn.starts_absent:
			npc.set_exists_in_map(false)
			_npc_bodies[npc.character_id].refresh_runtime_state()
	return true


func _register_loadout(npc: NpcRuntimeState) -> bool:
	for item: ItemInstance in npc.loadout_items():
		if not _item_index.register_snapshot(item):
			return false
		# The drunk's wineskin starts full, as a bought one does.
		var content: ItemContentDefinition = GameContent.catalog().item(item.item_definition_id)
		if content != null and not ItemRoleStates.register_fresh(content, item.item_instance_id, _foods, _liquids):
			return false
	return true


## The saved NPCs standing on this map in saved order and the one restore_next() places next
## (-1: not begun).
var _restores_due: Array[OldPineRestoredNpcEntry] = []
var _restore_at: int = -1


## Restore places the saved NPCs and corpses of this map, exactly where they were. An NPC a
## call (a Continue's start in slices breathes between two, as spawn_next()), MORE until the
## last stands; then the corpses and what lies on the floor, and DONE.
func restore_next() -> WorldResidentMapController.StartStep:
	if _restore_at < 0:
		_restores_due = []
		for entry: OldPineRestoredNpcEntry in session.restored_npc_entries():
			if entry.runtime.world_location().map_id == map:
				_restores_due.append(entry)
		_restore_at = 0
	if _restore_at < _restores_due.size():
		var entry: OldPineRestoredNpcEntry = _restores_due[_restore_at]
		var npc: NpcRuntimeState = entry.runtime
		# register_npc() is a live-spawn API and marks existence true. Restore
		# immediately reapplies the persisted tombstone fact before any frame.
		var saved_exists: bool = npc.exists_in_map
		if not _add_npc_body(npc, entry.map_position):
			return WorldResidentMapController.StartStep.FAILED
		npc.set_exists_in_map(saved_exists)
		_npc_bodies[npc.character_id].refresh_runtime_state()
		_restore_at += 1
		return WorldResidentMapController.StartStep.MORE
	_restores_due = []
	return WorldResidentMapController.StartStep.DONE if _restore_rest() else WorldResidentMapController.StartStep.FAILED


func _restore_rest() -> bool:
	for entry: OldPineRestoredCorpseEntry in session.restored_corpse_entries():
		if entry.world_location.map_id == map and _map.corpses.publish_corpse_view(entry.state, entry.map_position, entry.world_location):
			_map.corpses.set_age(entry.state.corpse_item_instance_id, entry.age_ms)
		elif entry.world_location.map_id == map:
			return false
	# Every saved NPC standing on this map is here: its own spawn's, and one that followed
	# the player here from another (小娟).
	var placed: int = 0
	for entry: OldPineRestoredNpcEntry in session.restored_npc_entries():
		if entry.runtime.world_location().map_id == map:
			placed += 1
	return residents.size() == placed and _map.floor_items.restore_floor_items() and _map.mazes.restore()


## A body for `npc` at `position`; `at` keeps a respawned NPC in its spawn order.
func _add_npc_body(npc: NpcRuntimeState, position: Vector2, at: int = -1) -> bool:
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(npc.spawn_id)
	if spawn == null:
		spawn = _summon_spawns.get(npc.spawn_id)
	if spawn == null or not map_characters.register_npc(npc):
		return false
	var body: WorldNpcBody2D = _map.NpcBodyScene.instantiate() as WorldNpcBody2D
	body.name = String(npc.spawn_point_id).replace(".", "_")
	body.configure_npc(spawn, npc.definition())
	# Enter the physics space already at the spawn point, never at the origin.
	var parent: Node = _characters_node()
	body.position = (parent as Node2D).to_local(position) if parent is Node2D else position
	parent.add_child(body)
	if at < 0 or at > residents.size():
		residents.append(npc)
	else:
		residents.insert(at, npc)
	if not body.bind_world_simulation_gate(_world_simulation_gate) or not body.bind_npc(npc):
		return false
	body.set_ghost_sight(_map.player_sees_ghosts())
	_connect_npc_body(npc.character_id, body, body.presence())
	_bind_npc_services(npc)
	return true


## What the NPC offers from its body: its goods (`vendor`), its teaching and its quests.
func _bind_npc_services(npc: NpcRuntimeState) -> void:
	var services: Array[NpcService] = []
	if not npc.definition().dealings().vendor_id.is_empty():
		services.append(VendorService.new())
	if npc.definition().dealings().quest_giver:
		services.append(QuestService.new())
	if npc.definition().dealings().shop_front != null:
		services.append(ShopFrontService.new())
	if not NpcTeacher.teachable_skills(npc.definition(), GameContent.catalog()).is_empty():
		services.append(TeacherService.new())
	for service: NpcService in services:
		service.bind_npc(_map, npc)
		_map.add_child(service)
		_map.service_nodes.append(service)


func _unbind_npc_services(character_id: StringName) -> void:
	for service: WorldService in _map.service_nodes.duplicate():
		if service is NpcService and (service as NpcService).npc.character_id == character_id:
			_map.service_nodes.erase(service)
			service.name = "%s_replaced" % service.name
			service.queue_free()


func _characters_node() -> Node:
	var node: Node = _map.get_node_or_null("Characters")
	return _map if node == null else node


func _connect_npc_body(character_id: StringName, body: WorldCharacterBody2D, presence: Area2D) -> void:
	_npc_bodies[character_id] = body
	npc_presence[character_id] = presence
	body.selection_requested.connect(_map.selection.on_npc_selection_requested)
	presence.body_entered.connect(_map.hostilities.on_presence_entered.bind(character_id))
	presence.body_exited.connect(_map.hostilities.on_presence_exited.bind(character_id))


## Binds an already-created NPC to a caller-owned physical body. This does not
## author a spawn, initialize a character, or establish combat relationships.
func register_npc_body(npc: NpcRuntimeState, body: WorldCharacterBody2D, presence: Area2D, content: CombatSliceContentProfile) -> bool:
	if (
		not _initialized or not _map.gameplay_open()
		or npc == null or not npc.is_valid() or not npc.exists_in_map
		or npc.character_id == _player.character_id or find_resident_npc(npc.character_id) != null
		or not is_instance_valid(body) or not _map.is_ancestor_of(body)
		or not body.character_id.is_empty() or body.player_controlled
		or not body.get_node_or_null("CollisionShape2D") is CollisionShape2D
		or not is_instance_valid(presence) or not body.is_ancestor_of(presence)
		or npc.world_location().map_id != map
		or map_characters.has_character(npc.character_id)
		or WorldCombatBindingAdapter.from_npc(npc, content) == null
	):
		return false
	if not map_characters.register_npc(npc):
		return false
	if not body.bind_world_simulation_gate(_world_simulation_gate) or not body.bind_npc(npc):
		map_characters.remove_character(npc.character_id)
		return false
	body.set_ghost_sight(_map.player_sees_ghosts())
	_registered_npc_content[npc.character_id] = content
	residents.append(npc)
	_connect_npc_body(npc.character_id, body, presence)
	return true


## Caller owns physical-node removal. Never detach a live Encounter participant.
func unregister_npc_body(character_id: StringName) -> bool:
	if not _map.gameplay_open() or not _registered_npc_content.has(character_id):
		return false
	var npc: NpcRuntimeState = find_resident_npc(character_id)
	if npc == null or npc.relationship.is_fighting():
		return false
	var body: WorldCharacterBody2D = _npc_bodies[character_id]
	if is_instance_valid(body):
		body.selection_requested.disconnect(_map.selection.on_npc_selection_requested)
	var area: Area2D = npc_presence[character_id]
	if is_instance_valid(area):
		area.body_entered.disconnect(_map.hostilities.on_presence_entered.bind(character_id))
		area.body_exited.disconnect(_map.hostilities.on_presence_exited.bind(character_id))
	_npc_bodies.erase(character_id)
	npc_presence.erase(character_id)
	_registered_npc_content.erase(character_id)
	residents.erase(npc)
	_forget_content(npc)
	map_characters.remove_character(character_id)
	_map.hostilities.aggression.clear_npc(character_id)
	_map.hostilities.forget_npc(character_id)
	if _map.selection.selected_character_id() == character_id:
		_map.selection.selected_target = null
	return true


func npc_runtimes() -> Array[NpcRuntimeState]:
	return residents.duplicate()


func resident_npcs() -> Array[NpcRuntimeState]:
	return residents.duplicate()


func find_resident_npc(character_id: StringName) -> NpcRuntimeState:
	for npc: NpcRuntimeState in residents:
		if npc.character_id == character_id:
			return npc
	return null


## The combat content a binding of this NPC gets now (_npc_content(), with its race and
## authored facts), or null when it is not here.
func npc_combat_content(character_id: StringName) -> CombatSliceContentProfile:
	var npc: NpcRuntimeState = find_resident_npc(character_id)
	return null if npc == null else npc_content(npc).for_npc_definition(npc.definition())


## command("wield <type>") / command("unwield <type>") for an NPC: wield.c takes the
## first carried weapon of that skill type into a free hand (present(), inventory
## order); unwield.c puts the wielded one of that type away. False when nothing
## changed (none carried, hands full, none held).
func npc_wield_by_type(character_id: StringName, skill_type: StringName, on: bool) -> bool:
	var npc: NpcRuntimeState = find_resident_npc(character_id)
	if npc == null:
		return false
	var equipment: EquipmentState = npc.character_state.equipment
	if not on:
		var held: EquippedWeaponRef = equipment.primary_weapon()
		return held != null and held.skill_type == skill_type and equipment.unwield(held.instance_id).succeeded
	for item_id: StringName in _inventory.direct_children(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, character_id)):
		var item: ItemInstance = _item_index.resolve(item_id)
		var content: ItemContentDefinition = null if item == null else GameContent.catalog().item(item.item_definition_id)
		var weapon: WeaponDefinition = null if content == null else content.weapon_definition()
		if weapon != null and weapon.skill_type == skill_type and not equipment.has_weapon_instance(item_id):
			return equipment.wield(EquippedWeaponRef.new(item_id, weapon), npc.armor.is_slot_occupied(OldPineEquipmentInteractionAdapter.SHIELD_SLOT)).succeeded
	return false


## command("wear all") (u/cp/chater2.c, cmds/std/wear.c): every armor the NPC carries and does
## not wear yet goes on, in inventory order, while its slot is free (a 女性's things only on a
## woman: wear.c tells only the wearer); wear.c's own line for each (an item's own wear_msg is
## not shown yet, as the player's).
func npc_wear_all(character_id: StringName) -> Array[String]:
	var lines: Array[String] = []
	var npc: NpcRuntimeState = find_resident_npc(character_id)
	if npc == null:
		return lines
	var holder := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, character_id)
	for item_id: StringName in _inventory.direct_children(holder):
		var item: ItemInstance = _item_index.resolve(item_id)
		var content: ItemContentDefinition = null if item == null else GameContent.catalog().item(item.item_definition_id)
		var armor: ArmorDefinition = null if content == null else content.armor_definition()
		if armor == null or npc.armor.is_worn(item_id):
			continue
		if content.female_only and npc.character_state.gender != CharacterState.GENDER_FEMALE:
			continue
		if not ArmorService.wear(npc.armor, _inventory, holder, item, armor).succeeded:
			continue
		lines.append(_wear_line(npc, content, armor))
	return lines


## wear.c's line by armor_type (YEL in ES2; the log shows it plain).
func _wear_line(npc: NpcRuntimeState, content: ItemContentDefinition, armor: ArmorDefinition) -> String:
	var name: String = tr(npc.definition().display_name)
	var item: String = tr(content.display_name)
	var unit: String = tr(content.unit)
	match String(armor.armor_type):
		"cloth", "armor", "boots":
			# TRANSLATORS: wear.c: an NPC ({npc}) puts on clothes, armour or boots ({unit} the measure word, {item}).
			return tr("{npc}穿上一{unit}{item}。").format({"npc": name, "unit": unit, "item": item})
		"head", "neck", "wrists", "finger", "hands":
			# TRANSLATORS: wear.c: an NPC ({npc}) puts on a hat, a necklace, a bracelet, a ring or gloves.
			return tr("{npc}戴上一{unit}{item}。").format({"npc": name, "unit": unit, "item": item})
		"waist":
			# TRANSLATORS: wear.c: an NPC ({npc}) ties something round its waist (ES2 names only its measure word).
			return tr("{npc}将一{unit}绑在腰间。").format({"npc": name, "unit": unit})
	# TRANSLATORS: wear.c: an NPC ({npc}) puts on anything else ({item}).
	return tr("{npc}装备{item}。").format({"npc": name, "item": item})


## command("wield all") (u/cp/chater2.c, cmds/std/wield.c): every weapon it carries and does not
## wield yet, in inventory order, while a hand is free; wield.c's own line for each (an item's
## own wield_msg is not shown yet, as the player's).
func npc_wield_all(character_id: StringName) -> Array[String]:
	var lines: Array[String] = []
	var npc: NpcRuntimeState = find_resident_npc(character_id)
	if npc == null:
		return lines
	var equipment: EquipmentState = npc.character_state.equipment
	for item_id: StringName in _inventory.direct_children(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, character_id)):
		var item: ItemInstance = _item_index.resolve(item_id)
		var content: ItemContentDefinition = null if item == null else GameContent.catalog().item(item.item_definition_id)
		var weapon: WeaponDefinition = null if content == null else content.weapon_definition()
		if weapon == null or equipment.has_weapon_instance(item_id):
			continue
		if not equipment.wield(EquippedWeaponRef.new(item_id, weapon), npc.armor.is_slot_occupied(OldPineEquipmentInteractionAdapter.SHIELD_SLOT)).succeeded:
			continue
		# TRANSLATORS: wield.c: an NPC ({npc}) takes up a weapon ({item}).
		lines.append(tr("{npc}装备{item}作武器。").format({"npc": tr(npc.definition().display_name), "item": tr(content.display_name)}))
	return lines


## command("wield <id>") for an NPC: a carried, not yet wielded item of that kind.
func npc_wield_item(character_id: StringName, item_definition_id: StringName) -> bool:
	var npc: NpcRuntimeState = find_resident_npc(character_id)
	if npc == null:
		return false
	var equipment: EquipmentState = npc.character_state.equipment
	for item_id: StringName in _inventory.direct_children(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, character_id)):
		var item: ItemInstance = _item_index.resolve(item_id)
		var content: ItemContentDefinition = null if item == null or item.item_definition_id != item_definition_id else GameContent.catalog().item(item.item_definition_id)
		var weapon: WeaponDefinition = null if content == null else content.weapon_definition()
		if weapon != null and not equipment.has_weapon_instance(item_id):
			return equipment.wield(EquippedWeaponRef.new(item_id, weapon), npc.armor.is_slot_occupied(OldPineEquipmentInteractionAdapter.SHIELD_SLOT)).succeeded
	return false


## present(<id>, room): an NPC of `definition_id` in `zone_id` that has not died
## (standing or lying unconscious; a corpse is another object). `standing`: only a
## conscious one, for an NPC that speaks up (kitchen.c's cook: 默认, one lying there
## says nothing and stops nobody).
func npc_present_in_zone(definition_id: StringName, zone_id: StringName, standing: bool = false) -> bool:
	return first_npc_in_zone(definition_id, zone_id, standing) != null


## The first such NPC in spawn order (present() finds the first in the room; one that drew its
## name answers to its kind: road2.c's present("trainer")), holding the
## object flag `flag` when one is named (its set_temp(): the 瓜农 who caught the player).
## One a scene has sent off who only waits for its way out to be shown (过场演出 B: a `leave` with
## an exit or a dissolve) has left by the rules and is not found — unless `leaving_too` (the
## scene's own picture still shows it).
func first_npc_in_zone(definition_id: StringName, zone_id: StringName, standing: bool = false, flag: StringName = &"", leaving_too: bool = false, except_id: StringName = &"") -> NpcRuntimeState:
	for npc: NpcRuntimeState in residents:
		if (
			NpcDefinition.unnamed_id(npc.definition().definition_id) == definition_id
			and npc.character_id != except_id and _present(npc, zone_id, standing, leaving_too)
			and (flag.is_empty() or npc.has_flag(flag))
		):
			return npc
	return null


func _present(npc: NpcRuntimeState, zone_id: StringName, standing: bool, leaving_too: bool) -> bool:
	return (
		npc.exists_in_map and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD
		and npc.world_location().zone_id == zone_id
		and (not standing or npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE)
		and (leaving_too or not _map.staging.leaving(npc.character_id))
	)


## A room act asks for all the kinds standing here at once. Scan once rather
## than searching the whole town again for every resident on each HUD refresh.
func standing_kinds(zone_id: StringName) -> Array[StringName]:
	var kinds: Dictionary[StringName, bool] = {}
	for npc: NpcRuntimeState in residents:
		if _present(npc, zone_id, true, false):
			kinds[NpcDefinition.unnamed_id(npc.definition().definition_id)] = true
	return kinds.keys()


## ob->move(the player's room) (d/village/melonfarm.c's 瓜农 coming over): `npc` is in the
## player's place at once, its body on a free spot beside them; the player's init() for it,
## and none of its own (no greeting: it comes to fight). False when it could not come.
func bring_beside_player(npc: NpcRuntimeState) -> bool:
	var body: WorldCharacterBody2D = runtime_body_for_character(npc.character_id)
	var player_body: WorldCharacterBody2D = null if _player == null else runtime_body_for_character(_player.character_id)
	if body == null or player_body == null or not npc.exists_in_map:
		return false
	var location: WorldLocationState = _player.world_location()
	_map.npc_life.npc_walker().cancel(npc.character_id)
	if _map.npc_life.follows_every_way(npc):
		body.global_position = _map.npc_walker().follower_spot(npc.character_id, location)
	else:
		body.global_position = _map.floor_items.at_feet(location, player_body.global_position, false, BESIDE)
	npc.set_world_location(_map.location_for_zone(location.zone_id))
	_map.npc_life.npc_walked_in(npc)
	return true


## present(<partner>, environment(npc)): an NPC of `definition_id` in the same room,
## standing (living()) and not fighting; null when there is none.
func idle_npc_beside(character_id: StringName, definition_id: StringName) -> NpcRuntimeState:
	var npc: NpcRuntimeState = find_resident_npc(character_id)
	if npc == null:
		return null
	for other: NpcRuntimeState in residents:
		if (
			other != npc and other.definition().definition_id == definition_id and other.exists_in_map
			and other.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not other.relationship.is_fighting()
			and other.world_location().zone_id == npc.world_location().zone_id
		):
			return other
	return null


## Where a save puts an NPC: its body, or the end of the walk it is on.
func npc_rest_position(character_id: StringName) -> Vector2:
	var body: WorldCharacterBody2D = runtime_body_for_character(character_id)
	return Vector2.INF if body == null else _map.npc_life.npc_walker().rest_position(character_id, body)


## The player became a ghost or lives again: the ghosts here are seen or not (char.c visible()).
func refresh_ghost_sight() -> void:
	var sees: bool = _map.player_sees_ghosts()
	for body: WorldCharacterBody2D in _npc_bodies.values():
		if is_instance_valid(body):
			body.set_ghost_sight(sees)
	# A ghost no longer seen is no longer there to be addressed (name.c id() fails): an open
	# panel keeps the selection, so it is dropped here.
	var selected: NpcRuntimeState = _map.selection.selected_npc()
	if selected != null and not _map.player_sees(selected):
		_map.selection.selected_target = null


func runtime_body_for_character(character_id: StringName) -> WorldCharacterBody2D:
	if _player != null and character_id == _player.character_id:
		return player_body
	return _npc_bodies.get(character_id)


## The body of the NPC spawned at `spawn_point_id` (a spawns[] point).
func runtime_body_for_spawn_point(spawn_point_id: StringName) -> WorldCharacterBody2D:
	for npc: NpcRuntimeState in residents:
		if npc.spawn_point_id == spawn_point_id:
			return _npc_bodies.get(npc.character_id)
	return null


func character_bodies() -> Array[WorldCharacterBody2D]:
	var result: Array[WorldCharacterBody2D] = [player_body]
	result.append_array(_npc_bodies.values())
	return result


## The weapon an NPC is authored to wield, as its verified combat weapon.
## The NPC's combat content: its registered (loadout) profile, unless the weapon now in
## its hand is another one (萧辟尘 takes up his carried sword mid-fight, consider()): then
## that weapon's, so its blows are the sword's after the draw and after Continue.
func npc_content(npc: NpcRuntimeState) -> CombatSliceContentProfile:
	# Not get()'s default: that would look the authored profile up on every call.
	var registered: CombatSliceContentProfile = (
		_registered_npc_content[npc.character_id] if _registered_npc_content.has(npc.character_id)
		else _authored_weapon_profile(npc.definition())
	)
	var held: EquippedWeaponRef = npc.character_state.equipment.primary_weapon()
	if held == null or registered.is_verified_primary(held):
		return registered
	var item: ItemInstance = _item_index.resolve(held.instance_id)
	var content: ItemContentDefinition = null if item == null else GameContent.catalog().item(item.item_definition_id)
	if content == null or content.weapon_definition() == null:
		return registered
	if not _weapon_content.has(content.item_definition_id):
		_weapon_content[content.item_definition_id] = CombatSliceContentProfile.new(content.item_definition_id, content.weapon_skill_type, content.weapon_damage)
	return _weapon_content[content.item_definition_id]


func _authored_weapon_profile(definition: NpcDefinition) -> CombatSliceContentProfile:
	if not _authored_content.has(definition):
		_authored_content[definition] = _made_authored(definition)
	return _authored_content[definition]


## The profiles kept of an NPC's definition, dropped as the NPC is: one named or raised for the
## moment (a 天神兵, a 鬼卒) has a definition of its own, and they come and go all through a game.
## Another NPC of the same definition has them made again when next asked.
func _forget_content(npc: NpcRuntimeState) -> void:
	_authored_content.erase(npc.definition())
	for profile: CombatSliceContentProfile in _weapon_content.values():
		profile.forget_npc_definition(npc.definition())


static func _made_authored(definition: NpcDefinition) -> CombatSliceContentProfile:
	for entry: NpcLoadoutEntry in definition.loadout_entries():
		# A drawn weapon (worker2.c's hammer) is the weapon in hand, if it was drawn.
		if entry.is_choice() or entry.equipment_intent != NpcLoadoutEntry.EquipmentIntent.WIELD_PRIMARY:
			continue
		var content: ItemContentDefinition = GameContent.catalog().item(entry.item_definition_id)
		if content != null and content.weapon_definition() != null:
			return CombatSliceContentProfile.new(content.item_definition_id, content.weapon_skill_type, content.weapon_damage)
	return CombatSliceContentProfile.new(&"", &"", 0)


## std/room.c reset() for one ES2 room's set("objects") on this map: a new NPC
## where one died (make_inventory() for a destructed object), the others called
## home (npc.c return_home()), and an item laid down again once the one it put
## there is gone from the world (owner, DECISIONS 4D). One gone for good (an act's
## `leave`) or made only once (a `once` spawn, dead) is not made anew; a living one's
## mood is over (owner, 黑松山 plan M7, 默认: 刘老农's 悲愤欲绝).
func reset_room(legacy_room: String) -> void:
	if not _initialized or session == null:
		return
	var catalog: ContentCatalog = GameContent.catalog()
	# house3.c reset(): num_of_spider = 3.
	for landmark: WorldLandmarkDefinition in catalog.landmarks_for_map(map):
		if landmark.legacy_source_path == legacy_room:
			_map.floor_items.landmark_use_counts.erase(landmark.landmark_id)
	for spawn: NpcSpawnDefinition in catalog.spawns_for_map(map):
		if spawn.legacy_source_room_path != legacy_room:
			continue
		# DECISIONS「主线卡死点」: an ES2 room's own people the story takes off one day are made anew
		# where they died while they are on the stage (NpcSpawnDefinition.resident); the living are
		# left as the story has them (陈显祖 following the player out of the 福林酒楼).
		var resident: bool = spawn.resident and _resident_on_stage(spawn)
		if spawn.starts_absent and not resident:
			continue
		for point_id: StringName in spawn.spawn_point_ids():
			var npc: NpcRuntimeState = _npc_at_point(point_id)
			if resident and (npc == null or npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD):
				continue
			if npc == null:
				# Gone through a door onto another map (a wanderer): brought home from there.
				npc = session.bring_npc_home(point_id, _map)
			if npc == null:
				continue
			if npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
				if made_anew(spawn, npc):
					_respawn_npc(spawn, npc)
				continue
			# oldman.c reset(): set("pills", 9).
			npc.pills_left = -1
			# One following the player every way (小娟, owner F2; 芳绫 on her way to dance) stays with
			# them, the mood that has her follow too (DECISIONS「跟着走的人不随重置回去」).
			if _map.npc_life.follows_every_way(npc):
				continue
			npc.end_mood(true)
			if npc.world_location().zone_id != spawn.zone_id and not _map.patrols.keeps_out(npc):
				return_home(npc)
	for spawn: ItemSpawnDefinition in catalog.item_spawns_for_map(map):
		if spawn.legacy_source_room_path != legacy_room or spawn.staged:
			continue
		for point_id: StringName in spawn.spawn_point_ids():
			if not _inventory.is_registered(ItemSpawnDefinition.item_instance_id(_item_id_allocator.scope, point_id)):
				if not _map.floor_items.place_floor_item(spawn, point_id):
					push_error("room reset could not lay %s on %s" % [spawn.item_definition_id, point_id])
	for group: StringName in _draw_groups(legacy_room):
		_draw_on_duty(group, true)


## A resident spawn (only `until`) the story has not taken off its stage yet, by the player's state now.
func _resident_on_stage(spawn: NpcSpawnDefinition) -> bool:
	var player: WorldPlayerRuntimeState = null if session == null else session.player_runtime() as WorldPlayerRuntimeState
	if player == null or player.state == null:
		return false
	return WorldStoryPresence.on_stage(spawn.present, spawn.until, player, session.player_held_item_ids(), session.player_worn_item_ids(), session.day_phase_id())


## The draw groups of this map's spawns, in authored order; of one room's, unless "".
func _draw_groups(legacy_room: String) -> Array[StringName]:
	var groups: Array[StringName] = []
	for spawn: NpcSpawnDefinition in GameContent.catalog().spawns_for_map(map):
		if spawn.drawn and not groups.has(spawn.draw_group) and (legacy_room.is_empty() or spawn.legacy_source_room_path == legacy_room):
			groups.append(spawn.draw_group)
	return groups


## d/temple/road2.c reset(): one spawn of `group` is drawn ("guard_taoist" +
## (random(3)+1), on the world's interaction stream as room resets draw) and
## std/room.c's reset() makes its NPC anew where it died, brings an absent one in or
## calls one away home; the group's others stay as they are. road2.c sets the objects
## after ::reset(), so ES2 put on duty the draw of the reset before: the same odds, one
## reset apart. `arrive`: the room sees it come (not while the world is being made).
func _draw_on_duty(group: StringName, arrive: bool) -> void:
	var spawns: Array[NpcSpawnDefinition] = []
	for spawn: NpcSpawnDefinition in GameContent.catalog().spawns_for_map(map):
		if spawn.draw_group == group:
			spawns.append(spawn)
	if spawns.is_empty():
		return
	var drawn: NpcSpawnDefinition = spawns[clampi(_map.world_interaction_random_source().legacy_random(spawns.size()), 0, spawns.size() - 1)]
	for point_id: StringName in drawn.spawn_point_ids():
		var npc: NpcRuntimeState = _npc_at_point(point_id)
		if npc == null:
			continue
		if npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
			if made_anew(drawn, npc):
				_respawn_npc(drawn, npc)
		elif not npc.exists_in_map:
			_appear(npc, drawn, arrive)
		elif npc.world_location().zone_id != drawn.zone_id and not _map.npc_life.follows_every_way(npc):
			return_home(npc)


## An absent NPC of a summoned or drawn spawn appears on its marker; `arrive`: as one
## that comes into the room (its init() for whoever is there).
func _appear(npc: NpcRuntimeState, spawn: NpcSpawnDefinition, arrive: bool = true) -> bool:
	var marker: WorldSpawnMarker2D = _map.resolve_spawn_marker(npc.spawn_point_id)
	var body: WorldCharacterBody2D = runtime_body_for_character(npc.character_id)
	if marker == null or body == null:
		return false
	body.global_position = marker.global_position
	npc.set_world_location(_map.location_for_zone(spawn.zone_id))
	npc.set_exists_in_map(true)
	body.refresh_runtime_state()
	if arrive:
		_map.npc_life.npc_arrived(npc)
	return true


## One NPC of a summoned spawn comes in (house3.c call_spider(): new(...)->move(room)):
## the first whose point is free, absent or dead (made anew). Null when every one
## stands here already.
func summon_one(spawn_id: StringName) -> NpcRuntimeState:
	var npc: NpcRuntimeState = _summonable(spawn_id)
	if npc == null:
		return null
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(spawn_id)
	if npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
		return _npc_at_point(npc.spawn_point_id) if _respawn_npc(spawn, npc) else null
	return npc if _appear(npc, spawn) else null


## Whether summon_one() would bring one in.
func can_summon_one(spawn_id: StringName) -> bool:
	return _summonable(spawn_id) != null


## The NPC of the summoned spawn that summon_one() brings: the first on a point that is
## dead or absent. Null when every one stands here already.
func _summonable(spawn_id: StringName) -> NpcRuntimeState:
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(spawn_id)
	if not _initialized or spawn == null or not spawn.summoned or spawn.map_id != map:
		return null
	for point_id: StringName in spawn.spawn_point_ids():
		var npc: NpcRuntimeState = _npc_at_point(point_id)
		if npc == null:
			continue
		var dead: bool = npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD
		if (dead and made_anew(spawn, npc)) or (not dead and not npc.exists_in_map):
			return npc
	return null


## A summoned spawn's NPCs come in on their markers (keep2.c valid_leave()'s
## new(...)->move(this_object())): an absent one appears, a dead one is made anew
## as a room reset would; one already here stays. Returns those that came.
func summon(spawn_id: StringName) -> Array[NpcRuntimeState]:
	var came: Array[NpcRuntimeState] = []
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(spawn_id)
	if not _initialized or spawn == null or not spawn.summoned or spawn.map_id != map:
		return came
	for point_id: StringName in spawn.spawn_point_ids():
		var npc: NpcRuntimeState = _npc_at_point(point_id)
		if npc == null:
			continue
		if npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
			if made_anew(spawn, npc) and _respawn_npc(spawn, npc):
				came.append(_npc_at_point(point_id))
		elif not npc.exists_in_map and _appear(npc, spawn):
			came.append(npc)
	# One that fights beside the player (NpcHooks.fights_beside_player: the 王府's riders) comes
	# as the player's own summons, as the 天将 do: set("possessed", the player).
	for npc: NpcRuntimeState in came:
		var hooks: NpcHooks = npc.definition().hooks()
		if hooks != null and hooks.fights_beside_player and _player != null:
			summoners[npc.character_id] = _player.character_id
	return came


## Whether a reset makes a dead NPC of `spawn` anew: not one gone for good (FLAG_GONE)
## nor one of a spawn made once (小娟).
static func made_anew(spawn: NpcSpawnDefinition, dead: NpcRuntimeState) -> bool:
	return not spawn.once and not dead.has_flag(NpcDefinition.FLAG_GONE)


## A dead one whom the story still waits for is made anew where they stand by the story's own
## word, not a reset's (WorldStoryPresence.arrive()). False when no reset would either.
func make_anew(spawn: NpcSpawnDefinition, dead: NpcRuntimeState) -> bool:
	return made_anew(spawn, dead) and _respawn_npc(spawn, dead)


func _npc_at_point(point_id: StringName) -> NpcRuntimeState:
	for npc: NpcRuntimeState in residents:
		if npc.spawn_point_id == point_id:
			return npc
	return null


## The NPC made for spawn point `point_id` (absent, dead or standing), or null.
func npc_at_point(point_id: StringName) -> NpcRuntimeState:
	return _npc_at_point(point_id)


## An absent NPC of a spawn on the story's stage comes onto its marker (WorldStoryPresence).
func appear(npc: NpcRuntimeState, spawn: NpcSpawnDefinition) -> bool:
	return _appear(npc, spawn)


## make_inventory() where an NPC died: a new one, its create() drawn afresh from
## the NPC stream, on its marker and in its old place in spawn order.
func _respawn_npc(spawn: NpcSpawnDefinition, dead: NpcRuntimeState) -> bool:
	var catalog: ContentCatalog = GameContent.catalog()
	var marker: WorldSpawnMarker2D = _map.resolve_spawn_marker(dead.spawn_point_id)
	if marker == null or catalog.npc(spawn.npc_definition_id) == null:
		push_error("room reset has no marker or NPC for %s" % dead.spawn_point_id)
		return false
	var fresh: NpcRuntimeState = NpcCharacterStateFactory.new().create_one_with(
		catalog.npc(spawn.npc_definition_id),
		NpcGeneration.next(dead.character_id, dead.spawn_point_id),
		spawn.spawn_id,
		dead.spawn_point_id,
		_map.location_for_zone(spawn.zone_id),
		_inventory,
		_stacks,
		_npc_random,
		catalog.loadout_items_by_id(),
		_item_id_allocator.scope,
	)
	if fresh == null or not _register_loadout(fresh):
		push_error("room reset could not make a new NPC at %s" % dead.spawn_point_id)
		return false
	var at: int = residents.find(dead)
	_drop_npc(dead)
	if not _add_npc_body(fresh, marker.global_position, at):
		return false
	_map.npc_life.npc_arrived(fresh)
	return true


## new(<summoned NPC>)->move(environment(caster)) (saveme.c): one of `definition_id`
## comes into the place of `caster_id` (an NPC here, or the player), on a free spot
## beside them, drawn afresh from the NPC stream like any new NPC. Returns its character
## ID, or "" when it could not come (no such summoned NPC, nobody to stand beside).
func summon_beside(caster_id: StringName, definition_id: StringName) -> StringName:
	var definition: NpcDefinition = GameContent.catalog().npc(definition_id)
	if definition == null or definition.summoning() == null:
		return &""
	var npc: NpcRuntimeState = _new_beside(caster_id, definition)
	if npc == null:
		return &""
	summoners[npc.character_id] = caster_id
	return npc.character_id


## necromancy.c practice_skill(): new("/obj/npc/mind_bug")->move(environment(me)) beside
## the player practising, its create() reading this_player() (NpcConjuring: combat_exp
## from their raw level of the skill, their bellicosity) and its kill_ob(me) kept as
## attack.c's hatred (FLAG_HUNTS_PLAYER). Null when it could not come.
func conjure_beside_player(definition_id: StringName) -> NpcRuntimeState:
	var definition: NpcDefinition = GameContent.catalog().npc(definition_id)
	if definition == null or definition.conjuring() == null or _player == null:
		return null
	var npc: NpcRuntimeState = _new_beside(_player.character_id, definition)
	if npc == null:
		return null
	npc.character_state.progression.combat_experience = definition.conjuring().combat_experience(_player.state.skills.raw_level(definition.conjuring().skill_id))
	npc.character_state.attributes.bellicosity = _player.state.attributes.bellicosity
	npc.set_flag(NpcDefinition.FLAG_HUNTS_PLAYER, true)
	return npc


## One NPC of `definition`, no room's, made beside `caster_id` (SummonedNpc). Null when
## it could not come.
func _new_beside(caster_id: StringName, definition: NpcDefinition) -> NpcRuntimeState:
	var caster: NpcRuntimeState = find_resident_npc(caster_id)
	var location: WorldLocationState = null
	if caster != null:
		location = caster.world_location()
	elif _player != null and caster_id == _player.character_id:
		location = _player.world_location()
	var body: WorldCharacterBody2D = runtime_body_for_character(caster_id)
	if not _initialized or location == null or body == null or location.map_id != map:
		return null
	# Clear of the caller's body (34 px), so neither is pushed when the world moves again.
	return _new_summoned(definition, location, _map.floor_items.at_feet(location, body.global_position, false, BESIDE), caster_id)


## corpse.c animate(): new("/obj/npc/zombie"), named after the corpse's victim
## (NpcDefinition.raised_as()), moved where the corpse lay (`position` in `location`);
## zombie.c animate() makes `caster_id` its master (set("possessed")) and its leader
## (set_leader(): it follows the player, FLAG_FOLLOWS_PLAYER). Null when it could not come.
func raise_at(caster_id: StringName, definition_id: StringName, victim_display_name: String, location: WorldLocationState, position: Vector2) -> NpcRuntimeState:
	var definition: NpcDefinition = GameContent.catalog().npc(definition_id)
	if not _initialized or definition == null or definition.raising() == null or location == null or location.map_id != map:
		return null
	var npc: NpcRuntimeState = _new_summoned(definition.raised_as(victim_display_name), location, position, caster_id)
	if npc == null:
		return null
	summoners[npc.character_id] = caster_id
	if _player != null and caster_id == _player.character_id:
		npc.set_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER, true)
	return npc


## One NPC of `definition`, no room's (SummonedNpc), standing at `position` in `location`.
## Null when it could not come.
func _new_summoned(definition: NpcDefinition, location: WorldLocationState, position: Vector2, caster_id: StringName) -> NpcRuntimeState:
	var catalog: ContentCatalog = GameContent.catalog()
	var definition_id: StringName = definition.definition_id
	var allocation: SessionItemIdAllocationResult = _item_id_allocator.allocate(_inventory)
	if not allocation.succeeded:
		return null
	var number: int = String(allocation.item_instance_id).get_slice(SessionItemIdAllocator.DYNAMIC_SEPARATOR, 1).to_int()
	var point_id: StringName = SummonedNpc.point_id(number, definition_id)
	var spawn: NpcSpawnDefinition = SummonedNpc.spawn(point_id, definition_id, map, location.zone_id)
	var npc: NpcRuntimeState = NpcCharacterStateFactory.new().create_one_with(
		definition, NpcGeneration.character_id(point_id, 1), spawn.spawn_id, point_id,
		_map.location_for_zone(location.zone_id), _inventory, _stacks, _npc_random,
		catalog.loadout_items_by_id(), _item_id_allocator.scope,
	)
	if npc == null:
		push_error("could not summon %s beside %s" % [definition_id, caster_id])
		return null
	if not _register_loadout(npc):
		push_error("could not summon %s beside %s" % [definition_id, caster_id])
		_take_away(npc)
		return null
	_summon_spawns[spawn.spawn_id] = spawn
	if not _add_npc_body(npc, position):
		push_error("could not summon %s beside %s" % [definition_id, caster_id])
		_take_away(npc)
		_summon_spawns.erase(spawn.spawn_id)
		if residents.has(npc):
			_drop_npc(npc)
		return null
	return npc


## Who called the summoned NPC `character_id` (set("possessed", who)), or "". One of a summoned
## spawn that fights beside the player (the 王府's riders, 冯策 in the 太和殿) is the player's
## whoever brought it: summon() says so as it comes, and one still standing after a Continue (no
## save holds `summoners`) is the player's all the same (DECISIONS「帮手等仗打完」).
func summoner_of(character_id: StringName) -> StringName:
	var caller: StringName = summoners.get(character_id, &"")
	if caller.is_empty() and _player != null and spawned_helper(find_resident_npc(character_id)):
		return _player.character_id
	return caller


## Whoever's the blows of `character_id` are (combatd.c killer_reward(): a possessed one's go to
## who called it): its summoner's, else its own.
func caller_of(character_id: StringName) -> StringName:
	var caller: StringName = summoner_of(character_id)
	return character_id if caller.is_empty() else caller


## Whether `npc` is one of a summoned spawn that fights beside the player (NpcHooks.fights_beside_player).
static func spawned_helper(npc: NpcRuntimeState) -> bool:
	if npc == null or SummonedNpc.is_summoned(npc.character_id):
		return false
	var hooks: NpcHooks = npc.definition().hooks()
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(npc.spawn_id)
	return hooks != null and hooks.fights_beside_player and spawn != null and spawn.summoned


## The NPCs of the spawn `spawn_id` standing on this map (here and alive).
func standing_of(spawn_id: StringName) -> Array[NpcRuntimeState]:
	var standing: Array[NpcRuntimeState] = []
	for npc: NpcRuntimeState in residents:
		if npc.spawn_id == spawn_id and npc.exists_in_map and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD:
			standing.append(npc)
	return standing


## A summoned NPC goes with the player onto another map (a raised one following them):
## it leaves this map, body and all, and keeps its state and what it carries. Returns
## who called it ("" when it was not here).
func release(npc: NpcRuntimeState) -> StringName:
	if npc == null or find_resident_npc(npc.character_id) == null or not SummonedNpc.is_summoned(npc.character_id):
		return &""
	var caster_id: StringName = summoners.get(npc.character_id, &"")
	_summon_spawns.erase(npc.spawn_id)
	summoners.erase(npc.character_id)
	_drop_npc(npc)
	return caster_id


## A placed NPC that goes onto another map (小娟 following the player every way, a wanderer
## through a door): it leaves this map, body and all, and keeps its state and what it
## carries. False when it was not here (or is a summoned one: release()).
func release_follower(npc: NpcRuntimeState) -> bool:
	if npc == null or find_resident_npc(npc.character_id) == null or SummonedNpc.is_summoned(npc.character_id):
		return false
	_drop_npc(npc)
	return true


## ...and comes onto this map, the same NPC with its own spawn, at `position` in `location`.
func admit_follower(npc: NpcRuntimeState, location: WorldLocationState, position: Vector2) -> bool:
	if not _initialized or npc == null or location == null or location.map_id != map or find_resident_npc(npc.character_id) != null:
		return false
	return npc.set_world_location(location) and _add_npc_body(npc, position)


## ...and comes onto this map, the same NPC, at `position` in `location`, still called
## by `caster_id`. False when it could not.
func admit(npc: NpcRuntimeState, caster_id: StringName, location: WorldLocationState, position: Vector2) -> bool:
	if not _initialized or npc == null or location == null or location.map_id != map or find_resident_npc(npc.character_id) != null:
		return false
	var definition_id: StringName = SummonedNpc.definition_id_of(npc.character_id)
	var spawn: NpcSpawnDefinition = SummonedNpc.spawn(npc.spawn_point_id, definition_id, map, location.zone_id)
	_summon_spawns[spawn.spawn_id] = spawn
	if not npc.set_world_location(location) or not _add_npc_body(npc, position):
		_summon_spawns.erase(spawn.spawn_id)
		return false
	if not caster_id.is_empty():
		summoners[npc.character_id] = caster_id
	return true


## zombie.c dispell(): destruct() a summoned NPC where it stands: no corpse, what it
## carries goes with it.
func destruct_summoned(npc: NpcRuntimeState) -> void:
	if npc == null or find_resident_npc(npc.character_id) == null or not SummonedNpc.is_summoned(npc.character_id):
		return
	_take_away(npc)
	_summon_spawns.erase(npc.spawn_id)
	summoners.erase(npc.character_id)
	_drop_npc(npc)


## heaven_soldier.c heal_up() once it is not fighting: call_out("leave", 1), its leave
## lines where the player is (and can read them), then destruct() with all it carries.
## Here every summoned NPC still standing leaves as the fight it came into ends (its
## lines after the fight's result, unless the player left it by a spell: gone before
## it says them; those of one card who fought beside the player are told once, of several in
## their card's words of several: DECISIONS「退场的话」); a dead one is forgotten and its corpse
## stays. A conjured one (the 观想虫) stays until it dies, as in ES2, and so does a raised one (the
## zombie; it has its own end, WorldMapSpells). One of a summoned spawn that fights beside the player stays while a
## foe of the fight still stands (foe_standing()).
func dismiss_summoned() -> void:
	var coordinator: CombatEncounterCoordinator = null if session == null else session.combat_encounter_coordinator()
	var departing: bool = coordinator != null and coordinator.player_departing()
	# DECISIONS「帮手等仗打完」: helpers stay while a foe of the fight that ends still stands (a fight
	# lost or fled): the player comes back to the same fight with them.
	var unfinished: bool = coordinator != null and foe_standing(coordinator.active_encounter())
	# DECISIONS「退场的话」: those of one card who go home together are told once ([its definition, how many]).
	var going: Dictionary[StringName, Array] = {}
	for npc: NpcRuntimeState in residents.duplicate():
		if not SummonedNpc.is_summoned(npc.character_id):
			# One of a summoned spawn that fights beside the player (关北 C: the 王府's riders,
			# the player's own summons by summon()): it goes as the fight is won, as the 天将 do,
			# keeping all it has for the next time its spawn is called.
			if (
				not unfinished and _player != null and spawned_helper(npc) and summoner_of(npc.character_id) == _player.character_id
				and npc.exists_in_map and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD
			):
				if _map.npc_life.player_hears(npc) and session != null and not departing:
					var card_id: StringName = npc.definition().definition_id
					if not going.has(card_id):
						going[card_id] = [npc.definition(), 0]
					going[card_id][1] += 1
				withdraw(npc)
				summoners.erase(npc.character_id)
			continue
		if (npc.definition().conjuring() != null or npc.definition().raising() != null) and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD:
			continue
		# A2: a bounty's outlaw came for no fight; it stays until it falls or is taken away.
		if npc.definition().native_role() == NpcDefinition.ROLE_BOUNTY_TARGET and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD:
			continue
		if npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD:
			var summoning: NpcSummoning = npc.definition().summoning()
			if summoning != null and _map.npc_life.player_hears(npc) and session != null and not departing:
				var lines: Array[ColoredLine] = []
				for text: String in summoning.leave:
					lines.append(ColoredLine.new(MessageGrammar.fill(tr(text), MessageGrammar.other(npc.character_state.gender), tr(npc.definition().display_name)), summoning.color))
				session.shared_ui().append_after_fight(lines)
			_take_away(npc)
		_summon_spawns.erase(npc.spawn_id)
		summoners.erase(npc.character_id)
		_drop_npc(npc)
	for told: Array in going.values():
		var card: NpcDefinition = told[0]
		# TRANSLATORS: one who fought beside the player ({npc}) leaves as the fight ends (its record may say how).
		var leaves: String = "{npc}收了刀，走了。"
		if not card.hooks().beside_parting_line(told[1]).is_empty():
			leaves = card.hooks().beside_parting_line(told[1])
		session.shared_ui().append_after_fight([ColoredLine.new(TranslationServer.translate(leaves).format({"npc": TranslationServer.translate(card.display_name)}))])


## Whether one who fought against the player in `encounter` (another side than theirs) still
## stands on this map, conscious: the fight was lost or fled, not won. One that walked out of it
## (go.c's 落荒而逃) is not standing against them any more.
func foe_standing(encounter: CombatEncounter) -> bool:
	var player: CombatParticipant = null if encounter == null or _player == null else encounter.participant_for(_player.character_id)
	if player == null:
		return false
	var coordinator: CombatEncounterCoordinator = null if session == null else session.combat_encounter_coordinator()
	for participant: CombatParticipant in encounter.participants():
		if participant.side_id == player.side_id:
			continue
		if coordinator != null and coordinator.walked_out_of_active_fight(participant.participant_id):
			continue
		var npc: NpcRuntimeState = find_resident_npc(participant.participant_id)
		if npc != null and npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
			return true
	return false


## Native (A2): a bounty's outlaw (`definition_id`) comes out beside the player, as a
## summoned NPC does (no room placed it; a save leaves it out, OldPineSaveEligibility).
## Null when it could not come.
func bring_outlaw(definition_id: StringName) -> NpcRuntimeState:
	var definition: NpcDefinition = GameContent.catalog().npc(definition_id)
	if definition == null or definition.native_role() != NpcDefinition.ROLE_BOUNTY_TARGET or _player == null:
		return null
	return _new_beside(_player.character_id, definition)


## Native (A2): a bounty's outlaw the player spared is taken away to the 驿站 (押送官府),
## with what it carries; no corpse.
func escort_away(npc: NpcRuntimeState) -> void:
	if npc == null or find_resident_npc(npc.character_id) == null:
		return
	_take_away(npc)
	_summon_spawns.erase(npc.spawn_id)
	summoners.erase(npc.character_id)
	if _map.selection.selected_character_id() == npc.character_id:
		_map.selection.selected_target = null
	_drop_npc(npc)


## An act's `leave` (d/village/npc/oldliu.c destruct() after his thanks; owner, 黑松山 plan
## Q2 (a)): gone as vanish() takes it, and no reset makes it anew.
func leave_for_good(npc: NpcRuntimeState) -> void:
	if npc == null or find_resident_npc(npc.character_id) == null:
		return
	npc.set_flag(NpcDefinition.FLAG_GONE, true)
	# It walked off, it was not felled: the view shows no fall (过场演出 B; before, its figure
	# fell on its back as one killed does, then was gone).
	var body: WorldCharacterBody2D = runtime_body_for_character(npc.character_id)
	if body != null:
		body.set_meta(LEFT, true)
	vanish(npc)


## Native (关北 C; DECISIONS「关北 C」): an NPC steps off the map for a while and keeps everything —
## alive, its things on it, its record here — to come back onto its marker (appear()) when the
## stage wants it again: the 工地's officers in their tents by night, the 王府's riders riding
## home after the fight. Nothing a room reset need remake.
func withdraw(npc: NpcRuntimeState) -> void:
	if npc == null or find_resident_npc(npc.character_id) == null or not npc.exists_in_map:
		return
	npc.set_exists_in_map(false)
	if _map.selection.selected_character_id() == npc.character_id:
		_map.selection.selected_target = null
	var body: WorldCharacterBody2D = runtime_body_for_character(npc.character_id)
	if body != null:
		body.refresh_runtime_state()
	_map.hostilities.aggression.clear_npc(npc.character_id)
	_map.hostilities.forget_npc(npc.character_id)


## destruct() of an NPC a room placed (oldman.c kill_ob()): it is gone with all it
## carries and leaves no corpse; its room's reset makes a new one, as for one that died.
func vanish(npc: NpcRuntimeState) -> void:
	if npc == null or find_resident_npc(npc.character_id) == null:
		return
	_take_away(npc)
	npc.set_life_status(CharacterRuntimeLifeStatus.Value.DEAD)
	npc.set_exists_in_map(false)
	if _map.selection.selected_character_id() == npc.character_id:
		_map.selection.selected_target = null
	var body: WorldCharacterBody2D = runtime_body_for_character(npc.character_id)
	if body != null:
		body.refresh_runtime_state()


## destruct(): what a summoned NPC carries goes with it.
func _take_away(npc: NpcRuntimeState) -> void:
	var owner := ItemLifecycleOwnerContext.new(npc.character_id, npc.character_state.equipment, npc.armor)
	for item_id: StringName in _inventory.direct_children(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, npc.character_id)):
		var removal: ItemLifecycleResult = ItemLifecycleService.destroy_item(_inventory, _stacks, item_id, ItemLifecycleResult.ChildDisposition.DESTROY_SUBTREE, owner)
		if not (
			removal.succeeded
			and _foods.forget_removed(removal.removed_instance_ids, _inventory)
			and _liquids.forget_removed(removal.removed_instance_ids, _inventory)
			and _item_index.forget_destroyed_snapshots(removal.removed_instance_ids, _inventory)
		):
			push_error("%s could not take %s away" % [npc.character_id, item_id])


## Forgets a dead NPC the room has replaced; its corpse stays.
func _drop_npc(npc: NpcRuntimeState) -> void:
	var character_id: StringName = npc.character_id
	var body: WorldCharacterBody2D = _npc_bodies.get(character_id)
	if is_instance_valid(body):
		body.selection_requested.disconnect(_map.selection.on_npc_selection_requested)
		body.name = "%s_replaced" % body.name
		body.queue_free()
	_npc_bodies.erase(character_id)
	npc_presence.erase(character_id)
	residents.erase(npc)
	_forget_content(npc)
	map_characters.remove_character(character_id)
	_map.hostilities.aggression.clear_npc(character_id)
	_map.hostilities.forget_npc(character_id)
	_unbind_npc_services(character_id)
	if _map.npc_life.ambience != null:
		_map.npc_life.ambience.cancel_greeting(character_id)
		_map.npc_life.ambience.cancel_call(character_id)
	_map.npc_life.pending_steals.erase(character_id)
	_map.npc_life.departures.erase(character_id)
	if _map.npc_life.walker != null:
		_map.npc_life.walker.cancel(character_id)
	if _map.npc_life.npc_heartbeat != null:
		_map.npc_life.npc_heartbeat.forget(character_id)
	if _map.selection.selected_character_id() == character_id:
		_map.selection.selected_target = null
		if _map.hud() != null:
			_map.hud().set_selected_target(null)


## npc.c return_home(): a conscious NPC that is not fighting leaves for home
## (急急忙忙地离开了。 where it was); move() says nothing where it arrives. The body
## walks home on the map the player is on and is simply there elsewhere. `quiet`: a scene's own line
## told its going (DECISIONS「演完回屋」), the 急急忙忙 is not said.
func return_home(npc: NpcRuntimeState, quiet: bool = false) -> bool:
	var catalog: ContentCatalog = GameContent.catalog()
	var spawn: NpcSpawnDefinition = catalog.spawn(npc.spawn_id)
	var from_zone_id: StringName = npc.world_location().zone_id
	if spawn == null or from_zone_id == spawn.zone_id:
		return true
	# One who followed the player onto another map (郭承 after chapter 6; DECISIONS「郭承回校场」) goes
	# back to its own map's spot, the same NPC there from now on.
	if spawn.map_id != map:
		return session != null and session.send_npc_home(npc, _map)
	var zone: ZoneDefinition = catalog.zone(from_zone_id)
	if (
		npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or npc.relationship.is_fighting()
		or zone == null or catalog.room(zone.room_ids()[0]).exits().is_empty()
	):
		return false
	# One not on the map (indoors for the night, DECISIONS「夜里冷清」) is called home where it is:
	# put on its spot at once, off the map still. Nobody walks a street they are not on, nothing is
	# said of one nobody saw leave, and it greets nobody where it would stand.
	var out: bool = npc.exists_in_map
	var seen: bool = out and not quiet and _map.npc_life.player_hears(npc)
	var body: WorldCharacterBody2D = runtime_body_for_character(npc.character_id)
	var marker: WorldSpawnMarker2D = _map.resolve_spawn_marker(npc.spawn_point_id)
	if body == null or marker == null:
		return false
	_map.npc_life.npc_walker().cancel(npc.character_id)
	_map.npc_life.departures.erase(npc.character_id)
	var watched: bool = out and session != null and session.active_map() == _map
	if not watched or not _map.npc_life.npc_walker().walk_to(npc.character_id, body, _map.physical_zone(from_zone_id), _map.physical_zone(spawn.zone_id), marker.global_position):
		body.global_position = marker.global_position
	npc.set_world_location(_map.location_for_zone(spawn.zone_id))
	if seen:
		_map.hud().append_log_lines([tr("%s急急忙忙地离开了。") % tr(npc.definition().display_name)])
	if out:
		_map.npc_life.npc_arrived(npc)
	return true
