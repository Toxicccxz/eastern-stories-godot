extends RefCounted

## Snow's NPCs (4A), imported from d/snow by tools/migration/content_importer.py:
## every Snow spawn stands in its zone with its authored facts and loadout, and
## the temple (set("no_fight")) refuses an attack.
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	# ES2's NPC numbers and combatd.c's own curve (DECISIONS「战斗数值」: the dog's kill is the
	# LPC's); the 木人 and the rest of the pacing stay the game's (the population count).
	var pacing_es2: PacingDefinition = Es2Pacing.use_combat()
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	_test_population(session)
	_test_authored_facts(session)
	await _test_temple_forbids_fighting(tree, session)
	session.free()
	await tree.process_frame
	await _test_dog_fight_ends(tree)
	Es2Pacing.restore(pacing_es2)
	return {"assertions": _count, "failures": _failures}


func _test_population(session: WorldSessionController) -> void:
	var placed: int = 0
	for spawn: NpcSpawnDefinition in GameContent.catalog().spawns():
		if GameContent.catalog().map(spawn.map_id).region_id != &"snow":
			continue
		var map: WorldMapController = session.world_map_of(spawn.map_id)
		for point_id: StringName in spawn.spawn_point_ids():
			var npc: NpcRuntimeState = map.find_resident_npc(StringName("%s.character" % point_id))
			_check(npc != null and npc.definition_id == spawn.npc_definition_id and npc.world_location().zone_id == spawn.zone_id, "%s stands in %s" % [point_id, spawn.zone_id])
			if npc != null:
				var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
				_check(body != null and MapPlacementValidator.is_valid_character_position(map, spawn.zone_id, body.global_position), "%s body is inside its zone, clear of walls" % point_id)
				placed += 1
	_check(placed == 77, "seventy-seven Snow NPCs (雪亭广场: the cook and the young boxer; 练功五: the 武馆's 小师弟 asking, reciting and drilling, one at a time by the story; 路甲: the 青石官道's 卖茶的老汉, 老邢 by his cart and by 雪亭驿's door, the man behind the woodpile, two soldiers, the 货郎; 师娘彩蛋 A: 沈疏雨 and 何守拙 in the yard north of the 黄土小径; 势力线第二批 官府 A: 钱贵 on the 青石官道's 路口 while the case runs; 花紫会 A: 陆得财's stand-in on the square while the line runs; 势力线 封山 B: 柳绘心 in the 内院 with two children and the 铁盾会's boy, once the 竹书 is given; 封山 A: 罗七 and his two on the 青石官道, 刘安禄 at the 山坳 once 说破; 主线修补 B: the inn's two white-clad after the 堂审): travellers 2, dogs 2, keeper, drunk, scavenger, guard, trainees 6, trainer (4A); farmers 2, crazy dog, teacher, woodcutter, post officer (4B); rats 6 (4C); waiter, 安惜迩, 柳淳风, smith, herbalist (4E); 柳绘心 (offense/defense routes); 飞刀 travellers 3 (Old Pine B); the 武馆's five 木人 (A2, native); the square's 冯策, 宋朴, three 白衣武官, 信使 and 江湖客 (任务系统, native); the 宣诏's three heralds (终章 C, native)")


func _test_authored_facts(session: WorldSessionController) -> void:
	var outdoor: WorldMapController = session.world_map_of(&"snow.outdoor")
	var guard: NpcRuntimeState = outdoor.find_resident_npc(&"snow.school1.guard.1.character")
	_check(guard.definition().short_name() == "门房 刘安禄" and guard.definition().attitude == NpcDefinition.Attitude.HEROISM, "guard.c title and heroism")
	_check(guard.character_state.equipment.primary_weapon_skill_type() == &"blade" and guard.armor.occupied_slots() == [&"cloth"], "guard wields the blade and wears cloth")
	_check(guard.character_state.skills.raw_level(&"blade") == 40 and guard.character_state.skills.raw_level(&"parry") == 40 and guard.character_state.attributes.strength == 29, "guard skills and attributes")
	# The 武馆's court and hall are on the school compound's own map since the remap.
	var compound: WorldMapController = session.world_map_of(&"snow.school_compound")
	var trainer: NpcRuntimeState = compound.find_resident_npc(&"snow.school2.fist_trainer.1.character")
	_check(trainer.character_state.skills.mapped_skill(&"unarmed") == &"liuh-ken", "李火狮 fights with 柳家拳 (map_skill)")
	var trainee: NpcRuntimeState = compound.find_resident_npc(&"snow.school2.trainee.1.character")
	_check(trainee.armor.aggregate_numeric_modifiers().armor == 2 and trainee.character_state.progression.combat_experience == 100, "trainee wears linen (armor 2)")
	var dog: NpcRuntimeState = outdoor.find_resident_npc(&"snow.eroad2.dog.1.character")
	_check(dog.definition().race_id == &"beast" and dog.loadout_items().is_empty() and dog.definition().authored_combat_facts().verbs() == [&"bite", &"claw"], "野狗 is a beast that bites and claws")
	var drunk: NpcRuntimeState = outdoor.find_resident_npc(&"snow.mstreet2.drunk.1.character")
	var wine: LiquidState = null
	for item: ItemInstance in drunk.loadout_items():
		if item.item_definition_id == &"es2:obj/example/wineskin":
			wine = session.liquid_collection().state(item.item_instance_id)
	_check(wine != null and wine.content == LiquidState.Content.RED_WINE and wine.remaining == 15, "the drunk's wineskin starts full of red wine")
	var inn: WorldMapController = session.world_map_of(&"snow.inn")
	for point: int in [1, 2]:
		var traveller: NpcRuntimeState = inn.find_resident_npc(StringName("snow.inn.main_floor.inn.traveller.%d.character" % point))
		_check(
			traveller.character_state.gender in [&"男性", &"女性"]
			and traveller.age >= 15 and traveller.age < 65
			and traveller.character_state.progression.combat_experience >= 600
			and traveller.character_state.progression.combat_experience < 1000,
			"traveller %d drew gender, 15+random(50) and 600+random(400)" % point,
		)


func _test_temple_forbids_fighting(tree: SceneTree, session: WorldSessionController) -> void:
	# Inn east door to the square, then the temple's west door (d/snow/temple.c). Nobody chats or
	# wanders on the way (TEST-ONLY): the travellers would otherwise leave the Inn for the square
	# on some draws of the shared NPC stream, which every spawn in the world shifts.
	session.configure_npc_ambience_random_source(SouthRoad.Still.new())
	for _step: int in range(400):
		MapRoute.press_toward(session.active_map().runtime_player_body(), Vector2.RIGHT)
		await tree.physics_frame
		if session.active_map_id() == &"snow.outdoor":
			break
	MapPlaces.release()
	await tree.physics_frame
	# The temple is a map of its own since the remap: from the square next door the keeper (inside a
	# no_fight room) has no body to select, so there is nothing to attack from outside.
	var outdoor: WorldMapController = session.active_map() as WorldMapController
	_check(session.player_runtime().world_location().zone_id == &"snow.square" and not outdoor.select_npc(&"snow.temple.keeper.1.character"), "remap: the keeper cannot be selected from the square (the temple is another map)")
	var square_log: int = session.shared_ui().log_lines().size()
	var attacked: CombatSliceInitiationResult = outdoor.attack_selected()
	_check(attacked.outcome != CombatSliceInitiationResult.Outcome.COMPLETED and not session.combat_encounter_coordinator().has_active_encounter() and GameContent.catalog().zone_forbids_fighting(&"snow.temple") and session.shared_ui().log_lines().slice(square_log).is_empty(), "no fight with someone standing in the temple either: nobody here to attack, nothing said")
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var map: WorldMapController = await MapPlaces.go_to(tree, session, &"snow.temple")
	_check(map != null and player.world_location().zone_id == &"snow.temple", "walked from the Inn through the square into the temple")
	# The HUD meets the new map on its next frame and clears the selection then.
	await tree.process_frame
	await tree.process_frame
	_check(map.select_npc(&"snow.temple.keeper.1.character"), "the keeper can be selected")
	var before: int = session.shared_ui().log_lines().size()
	var result: CombatSliceInitiationResult = map.attack_selected()
	_check(result.outcome != CombatSliceInitiationResult.Outcome.COMPLETED and not session.combat_encounter_coordinator().has_active_encounter(), "no fight starts in the temple")
	var lines: Array[String] = session.shared_ui().log_lines()
	_check(lines.size() == before + 1 and lines[-1] == "这里不准战斗。", "kill.c: 这里不准战斗。")


## d/snow/npc/dog.c bites and claws (beast.c query_action draws one verb per
## attack, forward or riposte). A claw must not stall the encounter.
func _test_dog_fight_ends(tree: SceneTree) -> void:
	var session: WorldSessionController = Work.create_session(tree)
	# TEST-ONLY: no chat beat fires, so the dogs stay on the east road; every map's NPCs
	# draw from the one ambience stream, and a new region shifts when they wander.
	session.configure_npc_ambience_random_source(SouthRoad.Still.new())
	await tree.process_frame
	for _step: int in range(400):
		MapRoute.press_toward(session.active_map().runtime_player_body(), Vector2.RIGHT)
		await tree.physics_frame
		if session.active_map_id() == &"snow.outdoor":
			break
	MapPlaces.release()
	await tree.physics_frame
	var road: WorldMapController = session.active_map() as WorldMapController
	_check(await MapPlaces.drive_through(tree, road, [&"snow.square", &"snow.sroad1", &"snow.eroad1", &"snow.eroad2"]) and session.player_runtime().world_location().zone_id == &"snow.eroad2", "walked to the dogs on the east road")
	session.set_process(false)
	var map: WorldMapController = session.active_map() as WorldMapController
	map.select_npc(&"snow.eroad2.dog.1.character")
	# A hurt new character (70 kee), so the seeded fight ends in a death after a claw, as
	# the owner's playtest did before race/human.c's five moves shifted the draws.
	var hurt: CharacterResourceState = session.player_runtime().state.vitality
	hurt.effective = 70
	hurt.current = 70
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the fight with the dog starts")
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var claws: int = 0
	var stalled: bool = false
	for _second: int in range(120):
		var advanced: CombatSchedulerAdvanceResult = coordinator.advance_scheduler(1.0)
		for event: CombatSchedulerEvent in advanced.events():
			var resolution: CombatSliceOpportunityResult = event.resolution
			if resolution == null:
				continue
			if resolution.forward_result != null and resolution.forward_result.selected_action_id == &"es2:adm/daemons/race/beast/claw":
				claws += 1
			if resolution.chain_result != null and resolution.chain_result.reverse_selected_action_id == &"es2:adm/daemons/race/beast/claw":
				claws += 1
			stalled = stalled or resolution.outcome == CombatSliceOpportunityResult.Outcome.ATTACK_CHAIN_INCOMPLETE
		if not coordinator.has_active_encounter():
			break
	_check(not stalled and not coordinator.has_active_encounter(), "the dog fight runs to its end, no incomplete attack chain")
	_check(claws > 0, "the dog clawed at least once")
	# The dog kills the hurt new character on Snow's own map (as in the owner's playtest); the
	# ghost goes through 阴间 (wgargoyle.c) and comes back to Snow's own temple.
	var player: WorldPlayerRuntimeState = session.player_runtime()
	_check(player.life_status == CharacterRuntimeLifeStatus.Value.DEAD and session.player_life_flow().phase == PlayerLifeFlow.Phase.DEATH_SEQUENCE, "the dog killed the new character on the east road")
	session.continue_after_death()
	await tree.physics_frame
	session.world_map_of(DeathWorldDefinitions.MAP_ID).npc_life._advance_ambience(0.0)
	for _second: int in range(60):
		session._process(1.0)
		await tree.process_frame
		if not player.state.ghost:
			break
	await tree.physics_frame
	var body: WorldCharacterBody2D = session.active_map().runtime_player_body()
	_check(
		player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and session.active_map_id() == SnowWorldDefinitions.temple_map_id()
		and player.world_location().zone_id == &"snow.temple" and body.visible
		and body.global_position == (session.active_map() as WorldMapController).resolve_spawn_marker(&"snow.temple.revive").global_position,
		"继续, 阴间 and the white gargoyle bring the player back at the temple",
	)
	# The former body still lies on the east road; saving and Continue keep it exactly.
	session.set_process(false)
	var corpses: int = session.world_map_of(&"snow.outdoor").corpse_states().size()
	var saved: GameSaveSnapshot = Work.capture(session)
	_check(saved != null and corpses == 1 and saved.corpses.size() == 1 and saved.corpses[0].victim_character_id == player.character_id, "Save works after reincarnation, with the player's corpse")
	if saved == null:
		session.free()
		await tree.process_frame
		return
	var text: String = GameSaveJsonCodec.encode(saved).text
	session.free()
	await tree.process_frame
	var restored: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(GameSaveJsonCodec.decode(text).snapshot, tree.root)
	_check(restored.succeeded(), "Continue accepts the reincarnated player's corpse: " + restored.path)
	if restored.succeeded():
		var fresh: WorldSessionController = restored.candidate
		_check(fresh.activate_restore_candidate(), "the restored session activates")
		var again: GameSaveSnapshot = Work.capture(fresh)
		_check(again != null and GameSaveJsonCodec.encode(again).text == text, "the restored world saves exactly as it was")
		fresh.free()
		await tree.process_frame


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("4A Snow NPCs: " + label)
