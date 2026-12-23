extends RefCounted

## DECISIONS「存档只为要紧的事拒收」「一处地面放得下」: a world the player can play can be saved, whoever
## lies dead in it. Asked by the data, not by the case: everyone the maps hold is killed where they
## stand, their rooms are made anew over the bodies, and the new ones are killed too. What else can
## become of people and things: always_saves_test.

const SaveCheck := preload("res://tests/support/save_check.gd")

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var session: WorldSessionController = await SaveCheck.new_session(tree)
	await _test_everyone_dead(tree, session)
	await _test_one_place_cleared_again_and_again(tree, session)
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


## Everyone on every map killed by the player where they stand (朱鸿雪 among them, whom a floor of
## 1,000,000 could not hold); every room made anew over their bodies; and the new ones killed too.
func _test_everyone_dead(tree: SceneTree, session: WorldSessionController) -> void:
	var kinds: Dictionary[StringName, bool] = {}
	for round: int in 2:
		var lay: int = SaveCheck.bodies(session)
		for map: WorldMapController in session.world_maps():
			for npc: NpcRuntimeState in map.npc_runtimes():
				if SaveCheck.wound(session, npc):
					kinds[NpcDefinition.unnamed_id(npc.definition().definition_id)] = true
			map.combat_lifecycle.fall_below_zero()
			if map.lifecycle_is_pending():
				_check(false, "round %d: someone on %s could not die: %s" % [round, map.map_id(), SaveCheck.last_lifecycle(map)])
				return
		var fell: int = SaveCheck.bodies(session) - lay
		_check(fell > 300, "round %d: %d fell, on the %d before them" % [round, fell, lay])
		_check_saves(session, "round %d: everyone dead where they stood" % round)
		session.advance_room_resets(1801.0) # Every room's reset(): new people over the old bodies.
		await tree.process_frame
		_check_saves(session, "round %d: the rooms made anew, the bodies still there" % round)
	_check(kinds.size() > 250 and kinds.has(&"cloud.npc.god"), "every kind of person there is (%d), 朱鸿雪 too" % kinds.size())
	await _check_comes_back(tree, session, "two generations dead")


## 聚义厅 cleared, its people's things left lying, its room made anew, again and again: the twelfth
## time there was no room for another body, and no save after it.
func _test_one_place_cleared_again_and_again(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.world_map_of(&"oldpine.keep_hall")
	var floor: ContainmentEndpoint = WorldMapFloorItems.floor_endpoint(map.location_for_zone(&"oldpine.outdoor.keep_hall"))
	var clears: int = 0
	for clear: int in 16:
		var killed: int = 0
		for npc: NpcRuntimeState in map.npc_runtimes():
			killed += int(SaveCheck.wound(session, npc))
		map.combat_lifecycle.fall_below_zero()
		if killed == 0 or map.lifecycle_is_pending():
			break
		clears += 1
		for corpse: CorpseState in map.corpse_states():
			map.corpses.set_age(corpse.corpse_item_instance_id, 300_000) # TEST-ONLY: five minutes gone
		map.corpses.advance_decay()
		session.advance_room_resets(1801.0)
		await tree.process_frame
	var lying: int = session.inventory_state().contents_weight(floor)
	_check(clears == 16 and lying > 1_000_000, "聚义厅 cleared sixteen times, %d lying there (%d clears)" % [lying, clears])
	_check_saves(session, "聚义厅 cleared sixteen times")


func _check_saves(session: WorldSessionController, label: String) -> void:
	var refusal: String = SaveCheck.refusal(session)
	_check(refusal.is_empty(), "%s: a save is taken (%s)" % [label, refusal])


func _come_back(tree: SceneTree, session: WorldSessionController, label: String) -> WorldSessionController:
	var why: Array[String] = []
	var again: WorldSessionController = await SaveCheck.come_back(tree, session, why)
	_check(again != null, "%s: Continue stands the world up %s" % [label, why])
	return again


func _check_comes_back(tree: SceneTree, session: WorldSessionController, label: String) -> void:
	var bodies: int = SaveCheck.bodies(session)
	var again: WorldSessionController = await _come_back(tree, session, label)
	if again == null:
		return
	_check(SaveCheck.bodies(again) == bodies, "%s: the same %d bodies after Continue (%d)" % [label, bodies, SaveCheck.bodies(again)])
	again.free()
	await tree.process_frame


func _check(condition: bool, label: String) -> void:
	_count += 1
	if not condition:
		_failures.append(label)
