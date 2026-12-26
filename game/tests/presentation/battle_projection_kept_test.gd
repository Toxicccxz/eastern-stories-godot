extends RefCounted

## The battle panel's view of the fight (BattleProjectionBuilder) is made anew every frame, and what
## cannot change is kept rather than made again: the tables of moves (CombatActionSet), the combat
## profile of a weapon and of an NPC (CombatSliceContentProfile, WorldMapNpcs.npc_content()), and,
## within one read, the player's own moves (MoveRecognition.Reader) and the fighters' match. Here a
## fight of two against three goes through each kind of change a fight knows, and after each: the
## view shows it, it is the same as one made with every kept profile thrown away, and each enemy is
## read as the rule reads them one at a time, over the whole tables. (The tables themselves are found
## to be the data's before the fight and after it.) What is kept of an NPC goes with the NPC.

const Roster := preload("res://tests/dev/battle_lab/battle_lab_roster.gd")
const CHAMPION: String = "common.npc.fighter.champion"
const BANDIT: String = "oldpine.npc.bandit"
## What is kept on a profile: no part of what it says.
const KEPT: Array[String] = ["_for_npcs", "_is_ready"]

var _assertions: int = 0
var _failures: Array[String] = []
var _lab: BattleLabFight
var _coordinator: CombatEncounterCoordinator
var _player: WorldPlayerRuntimeState


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var paces: Array = [BattlePace.manual_turns, BattlePace.opening, BattlePace.after_knockout, BattlePace.stance]
	BattlePace.manual_turns = true
	BattlePace.opening = BattlePace.Opening.OFF
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	BattlePace.stance = CombatStance.Value.ATTACK
	_tables_are_their_own()
	_offers()
	var tables: String = _tables()
	await _fight(tree)
	_check(_tables() == tables, "a whole fight leaves the tables of moves as the data made them")
	BattlePace.manual_turns = paces[0]
	BattlePace.opening = paces[1]
	BattlePace.after_knockout = paces[2]
	BattlePace.stance = paces[3]
	return {"assertions": _assertions, "failures": _failures}


# ---------------------------------------------------------------- what is kept for good

## A table handed on as it is can be changed by nobody it is handed to, and answers for one move
## what the whole table says.
func _tables_are_their_own() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var wrong: Array[String] = []
	var sets: int = 0
	for skill_id: StringName in catalog.skill_ids():
		var skill: SkillDefinition = catalog.skill(skill_id)
		var set: CombatActionSet = skill.action_set()
		_check(set == skill.action_set(), "%s: one table, not one a time asked" % skill.skill_id)
		if set == null:
			continue
		sets += 1
		var ids: Array[StringName] = []
		for move: CombatActionDefinition in set.actions():
			ids.append(move.action_id)
			if not set.has_action(move.action_id) or _written(set.action_named(move.action_id)) != _written(move):
				wrong.append(String(move.action_id))
		if ids != set.action_ids() or set.has_action(&"no.such.move") or set.action_named(&"no.such.move") != null:
			wrong.append(String(skill.skill_id))
	_check(sets >= 20 and wrong.is_empty(), "a move asked for by name is the table's (%d tables): %s" % [sets, wrong])
	var blade: CombatActionSet = catalog.combat_actions().weapon_action_set(&"sword")
	var before: String = _written(blade.actions())
	var handed: CombatActionDefinition = blade.action_named(blade.action_ids()[0])
	handed._tag = &"changed" # TEST-ONLY: what a careless caller might do to the copy it was given
	blade.actions().clear()
	blade.action_ids().clear()
	_check(_written(blade.actions()) == before and catalog.combat_actions().weapon_action_set(&"sword") == blade, "what is handed out is a copy: the table stays")
	_check(_written(catalog.combat_actions().weapon_action_set(&"no such weapon").actions()) == _written(catalog.combat_actions()._set_of([CombatActionTables.SLASH_VERB]).actions()), "a weapon kind with no verbs of its own slashes")


## Every table as it stands, beside what the data's own moves make.
func _tables() -> String:
	var catalog: ContentCatalog = GameContent.catalog()
	var all := PackedStringArray()
	for skill_id: StringName in catalog.skill_ids():
		var skill: SkillDefinition = catalog.skill(skill_id)
		if skill.action_set() != null:
			var kept: String = _written(skill.action_set().actions())
			if kept != _written(CombatActionSet.new(skill._actions).actions()):
				_check(false, "%s: the kept table is what its moves make" % skill.skill_id)
			all.append(kept)
	for race: StringName in catalog.combat_actions()._race_actions:
		all.append(_written(catalog.combat_actions().race_action_set(race).actions()))
	for kind: StringName in catalog.combat_actions().weapon_skill_types():
		all.append(_written(catalog.combat_actions().weapon_action_set(kind).actions()))
	return "\n".join(all)


## An order asked about alone is offered when the list of all has it: every family's fighter, armed
## and bare-handed, and one who knows nothing.
func _offers() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var wrong: Array[String] = []
	var offered: int = 0
	var fighters: Array[CharacterState] = [CharacterState.new()]
	for family: BattleLabRoster.Family in Roster.families():
		var template: NpcDefinition = catalog.npc(family.template_id)
		for weapon: StringName in [&"", Roster.weapon_of(template)]:
			var state := CharacterState.new()
			Roster.level_player(state, template, 120, 30)
			var content: ItemContentDefinition = null if weapon.is_empty() else catalog.item(weapon)
			if content != null and content.weapon_definition() != null:
				state.equipment.wield(EquippedWeaponRef.new(&"test:kept:weapon", content.weapon_definition()), false)
			fighters.append(state)
	for state: CharacterState in fighters:
		var lists: Array[Array] = [
			PerformService.offered(state, catalog), CastService.offered(state, catalog), ConjureService.offered(state, catalog),
			ExertService.offered(state, catalog, true), ExertService.offered(state, catalog, false),
		]
		for list: Array in lists:
			offered += list.size()
		for id: StringName in SpecialFunctions.PERFORMS + ([&"no.such"] as Array[StringName]):
			if PerformService.offers(state, catalog, id) != lists[0].has(id):
				wrong.append("perform " + id)
		for id: StringName in SpecialFunctions.CASTS + ([&"no.such"] as Array[StringName]):
			if CastService.offers(state, catalog, id) != lists[1].has(id):
				wrong.append("cast " + id)
		for id: StringName in SpecialFunctions.CONJURES + ([&"no.such"] as Array[StringName]):
			if ConjureService.offers(state, catalog, id) != lists[2].has(id):
				wrong.append("conjure " + id)
		var force: StringName = state.skills.mapped_skill(ExertService.BASIC_FORCE)
		for id: StringName in ExertFunctions.ORDER + ([&"no.such"] as Array[StringName]):
			for fighting: bool in [true, false]:
				# exert.c's own words: the enabled force's file, else the basic one's.
				var function: ExertFunction = ExertFunctions.find(id)
				var reaches: bool = function != null and not function.targets_other and (fighting or not function.fight_only) and not force.is_empty() and (
					catalog.skill(force).exerts(id, state) or catalog.skill(ExertService.BASIC_FORCE).exerts(id, state))
				if ExertService.offers(state, catalog, id, fighting) != reaches or lists[3 if fighting else 4].has(id) != reaches:
					wrong.append("exert %s %s" % [id, fighting])
	_check(offered > 60 and wrong.is_empty(), "one order asked about alone: as the list of all has it (%d fighters, %d orders offered): %s" % [fighters.size(), offered, wrong])


# ---------------------------------------------------------------- a fight, change by change

func _fight(tree: SceneTree) -> void:
	_lab = BattleLabFight.new(tree)
	var ready: bool = await _lab.setup({
		"player": {"family": "family.fonxan", "level": 60}, "allies": [{"family": "family.fonxan", "level": 40}],
		# (The bandit makes it a fight to the death: one who falls waits for the player's word.)
		"foes": [{"npc": BANDIT, "level": 20}, {"family": "family.celestial", "level": 30}, {"npc": CHAMPION, "level": 25, "count": 2}],
		"seed": 7, "place": "temple.square",
	})
	_check(ready, "the fight is set up: %s" % _lab.error)
	if not ready:
		await _lab.close()
		return
	_player = _lab.session.player_runtime()
	_coordinator = _lab.session.combat_encounter_coordinator()
	_lab.session.configure_combat_random_source(BattleLabFight._Seeded.new(7))
	# The last of them waits outside, to come in later.
	var late: NpcRuntimeState = _lab.foes.pop_back()
	_check(_lab.start() and _lab.lineup() == ([2, 3] as Array[int]), "two against three: %s" % [_lab.lineup()])
	for npc: NpcRuntimeState in _lab.foes + _lab.allies:
		npc.character_state.vitality = CharacterResourceState.new(2000, 2000, 2000)
	_player.state.vitality = CharacterResourceState.new(90000, 90000, 90000)
	var bandit: NpcRuntimeState = _lab.foes[0]
	var sect: NpcRuntimeState = _lab.foes[1]
	var first: NpcRuntimeState = _lab.foes[2]
	var one: BattleParticipantProjection = _seen("the fight opened", first)
	_check(one.vitality.current == 2000 and one.targetable and one.conditions.is_empty(), "the fight opened: they stand there whole")

	first.character_state.vitality.current -= 321
	_check(_seen("a wound", first).vitality.current == 1679, "a wound: their 气 is what is left")
	first.character_state.conditions.add_or_replace_duration(ConditionIds.ROSE_POISON, 5)
	_check(_seen("a poison", first).conditions == ([ConditionIds.ROSE_POISON] as Array[StringName]), "a poison taken: it shows")
	first.character_state.conditions.remove_condition(ConditionIds.ROSE_POISON)
	_check(_seen("the poison gone", first).conditions.is_empty(), "the poison gone: so is its mark")

	_what_is_read(first, sect)
	_what_is_in_hand(first)
	_what_the_player_can()

	var intent := BattleIntentAdapter.new(_coordinator, _player.character_id)
	for npc: NpcRuntimeState in [sect, first]:
		intent.change_target(_coordinator.active_encounter().encounter_id, npc.character_id)
		_seen("another target", npc)
		_check(_view().current_target_id == npc.character_id, "another target: the view turns to them")

	await _on_the_screen(tree, first)
	_rounds()
	_one_comes_in(late)
	_one_falls(bandit)
	_one_is_gone(first)
	await _lab.close()


## 识招: a move watched often enough, a school learned and forgotten.
func _what_is_read(npc: NpcRuntimeState, sect: NpcRuntimeState) -> void:
	for step: int in 40:
		if _coordinator.next_move(npc.character_id) != null and _coordinator.next_move(sect.character_id) != null:
			break
		_coordinator.advance_scheduler(0.5)
		_order()
	var move: CombatActionDefinition = _coordinator.next_move(npc.character_id)
	_check(move != null, "they have a next move drawn")
	if move == null:
		return
	_player.state.known_moves.clear()
	var enough: int = _coordinator.decision_rules().recognise_after
	for count: int in enough:
		_check(not _seen("a move seen %d times" % count, npc).next_move_known, "their next move seen %d times: not read yet" % count)
		MoveRecognition.note(_player.state, move.action_id)
	_check(_seen("a move seen enough", npc).next_move_known, "seen %d times: read in the same moment" % enough)
	_player.state.known_moves.clear()
	_check(not _seen("a move forgotten", npc).next_move_known, "and not once it is forgotten")
	var school: SkillDefinition = _coordinator.school_of(sect.character_id)
	_check(school != null and school.skeleton != null and _seen("a school not known", sect).style_word.is_empty(), "a school the player never met: no word for it")
	if school == null:
		return
	_player.state.skills.set_raw_level(school.skill_id, 1)
	_check(_seen("a school learned", sect).style_word == school.skeleton.style_word, "learned: its word is on their plate")
	_player.state.skills.remove_skill(school.skill_id)
	_check(_seen("a school forgotten", sect).style_word.is_empty(), "forgotten: gone again")
	var watched: Array[StringName] = school.action_set().action_ids()
	for count: int in enough + 1:
		_check(_seen("a school watched %d times" % count, sect).style_word.is_empty(), "its moves watched %d times in all: not known yet" % count)
		MoveRecognition.note(_player.state, watched[count % watched.size()])
	_check(_seen("a school watched enough", sect).style_word == school.skeleton.style_word, "watched once more than a move needs: known")
	_player.state.known_moves.clear()


## The weapon in their hand put away, another taken up, their own again: the moves and the
## profile are the hand's of that moment.
func _what_is_in_hand(npc: NpcRuntimeState) -> void:
	var equipment: EquipmentState = npc.character_state.equipment
	var own: EquippedWeaponRef = equipment.primary_weapon()
	_check(own != null, "they came with a weapon")
	if own == null:
		return
	var armed: String = _content_of(npc)
	_check(_seen("armed", npc).weapon_skill == own.skill_type, "their weapon's kind")
	equipment.unwield(own.instance_id)
	_check(_seen("bare hands", npc).weapon_skill.is_empty() and _coordinator.next_move(npc.character_id) == null, "it leaves their hand: bare-handed, the move drawn with it is none of theirs now")
	var other: StringName = &"es2:obj/longsword" if own.skill_type != &"sword" else &"es2:obj/weapon/sixhammer"
	var content: ItemContentDefinition = GameContent.catalog().item(other)
	_check(content != null, "the game has %s" % other)
	if content != null:
		var item := ItemInstance.new(&"test:kept:other", other)
		_lab.session.inventory_state().register_item(item, content.own_weight)
		_lab.session.item_instance_index().register_snapshot(item)
		_check(equipment.wield(EquippedWeaponRef.new(item.item_instance_id, content.weapon_definition()), false).succeeded, "another weapon in their hand")
		_check(_seen("another weapon", npc).weapon_skill == content.weapon_skill_type and _content_of(npc) != armed, "another weapon: its kind, and its own profile")
		_check(_lab.map.npcs.npc_combat_content(npc.character_id)._verified_weapon_id == other, "the profile is of what is in the hand: %s" % _lab.map.npcs.npc_combat_content(npc.character_id)._verified_weapon_id)
		equipment.unwield(item.item_instance_id)
	equipment.wield(own, false)
	_check(_seen("their own again", npc).weapon_skill == own.skill_type and _content_of(npc) == armed, "their own again: as they came")


## What the player may order follows what they know and what is in their hand.
func _what_the_player_can() -> void:
	var state: CharacterState = _player.state
	var weapon: EquippedWeaponRef = state.equipment.primary_weapon()
	var orders := func() -> Array: return _view().actions().map(func(info: CombatTacticalActionInfo) -> StringName: return info.action_id)
	var moves := func() -> Array: return _view().moves.map(func(move: CombatActionDefinition) -> StringName: return move.action_id)
	var all: Array = orders.call()
	var drawn: Array = moves.call()
	_check(all.has(&"perform.counterattack") and drawn.size() > 3, "封山剑 in hand: its order and its moves: %s" % [all])
	state.equipment.unwield(weapon.instance_id)
	_seen("the player's sword put away")
	_check(not orders.call().has(&"perform.counterattack") and moves.call() != drawn, "the sword put away: neither")
	state.equipment.wield(weapon, false)
	_seen("the player's sword drawn")
	_check(orders.call() == all and moves.call() == drawn, "drawn again: both back")
	var mapped: StringName = state.skills.mapped_skill(&"sword")
	state.skills.unmap_skill(&"sword")
	_seen("the player's school laid down")
	_check(not orders.call().has(&"perform.counterattack") and moves.call() != drawn, "the school laid down: neither")
	state.skills.map_skill(&"sword", mapped)
	_seen("the player's school taken up")
	_check(orders.call() == all and moves.call() == drawn, "taken up again: both back")
	var force: int = state.recovery.inner_force.current
	state.recovery.inner_force.current = 0
	_check(force > 0 and _seen("the player's 内力 spent").force.current == 0, "内力 spent: the view has none")
	state.recovery.inner_force.current = force
	_check(_seen("the player's 内力 back").force.current == force, "and all of it once it is back")


## The panel itself: what changed is in its view the next frame it runs.
func _on_the_screen(tree: SceneTree, npc: NpcRuntimeState) -> void:
	var panel: BattlePresentationController = _lab.session.get_node("BattlePresentationLayer/BattleSurface")
	await tree.process_frame
	await tree.process_frame
	npc.character_state.vitality.current = 777
	npc.character_state.conditions.add_or_replace_duration(ConditionIds.ROSE_POISON, 5)
	await tree.process_frame
	await tree.process_frame
	var shown: BattleParticipantProjection = panel._projection.participant(npc.character_id)
	_check(shown != null and shown.vitality.current == 777 and shown.conditions.has(ConditionIds.ROSE_POISON), "the panel shows a change at once")
	npc.character_state.conditions.clear()
	npc.character_state.vitality.current = 2000


## The clock runs: moves chosen, beats spent, stances changed, orders given, round after round.
func _rounds() -> void:
	var spent: bool = false
	var stood: Dictionary[int, bool] = {}
	var asked: Dictionary[StringName, bool] = {}
	var rounds: int = _view().round_number
	for step: int in 60:
		if _coordinator.waiting_for_player():
			var before: BattlePresentationProjection = _seen_all("waiting for the player %d" % step)
			_check(before.waiting, "the view waits with the fight")
			if step % 4 == 1:
				_coordinator.set_stance((BattlePace.stance + 1) % CombatStance.Value.size())
				var turned: BattlePresentationProjection = _seen_all("another stance %d" % step)
				stood[turned.stance] = true
				_check(turned.stance == BattlePace.stance, "the stance is the one taken")
			if step % 5 == 2:
				for info: CombatTacticalActionInfo in _view().actions():
					if info.unavailable_reason.is_empty() and String(info.action_id).begins_with("perform."):
						var request := StringName("test:kept:%d" % step)
						var target: StringName = _coordinator.active_encounter().current_target_for(_player.character_id)
						if _coordinator.submit_player_action(CombatTacticalRequest.new(request, before.encounter_id, _player.character_id, info.action_id, info.category, target)).accepted():
							asked[info.action_id] = true
							_check(_seen_all("an order %d" % step).queued_action().request.request_id == request, "the order waits in the view")
							break
			_order()
			var after: BattlePresentationProjection = _seen_all("a move chosen %d" % step)
			_check(after.chosen_action_id == _coordinator.player_choice(), "the move chosen is the fight's")
		_coordinator.advance_scheduler(0.5)
		var now: BattlePresentationProjection = _seen_all("the clock ran %d" % step)
		if now.player_beats != null and not now.player_beats.spent.is_empty():
			spent = true
			_check(now.player_beats.remaining == _coordinator.beats_now(_player.character_id).remaining, "the beats left are the fight's")
		_check(now.beat_order == _coordinator.active_scheduler().beat_order(), "the order of blows is the fight's")
		_mend()
	_check(spent and stood.size() == 3 and not asked.is_empty() and _view().round_number > rounds + 5, "rounds were fought: beats spent, every stance, orders: %s %s, %d rounds" % [stood.keys(), asked.keys(), _view().round_number - rounds])


func _one_comes_in(npc: NpcRuntimeState) -> void:
	var before: int = _view().participants().size()
	_check(_view().participant(npc.character_id) == null, "one stands by")
	var joins: Array[CombatJoin] = [CombatJoin.new(npc.character_id, [_player.character_id], true)]
	_coordinator.resolution().admit(_lab.session.encounter_combat_bindings(_coordinator.active_encounter()), CombatTacticalExecutionResult.new(CombatTacticalExecutionResult.Outcome.APPLIED).with_joins(joins))
	var come: BattleParticipantProjection = _seen("one comes in", npc)
	_check(come != null and come.targetable and _view().participants().size() == before + 1, "one comes in: there at once, and can be aimed at")


## One falls and waits for 了结 / 放过, and is let go.
func _one_falls(npc: NpcRuntimeState) -> void:
	BattleIntentAdapter.new(_coordinator, _player.character_id).change_target(_coordinator.active_encounter().encounter_id, npc.character_id)
	for step: int in 120:
		if _coordinator.held_victims().has(npc.character_id) or not _coordinator.has_active_encounter():
			break
		npc.character_state.vitality.current = mini(npc.character_state.vitality.current, 1)
		if _coordinator.waiting_for_player():
			_order()
		_coordinator.advance_scheduler(0.5)
		_mend(npc)
	_check(_coordinator.held_victims().has(npc.character_id), "one of them falls, held for the player's word")
	if not _coordinator.held_victims().has(npc.character_id):
		return
	var down: BattleParticipantProjection = _seen("one falls", npc)
	_check(down.knockout != null and _view().current_target_id != npc.character_id, "the fallen one is held in the view, and nobody's target")
	_check(_coordinator.spare_downed(npc.character_id), "let go")
	var spared: BattleParticipantProjection = _seen("one let go", npc)
	_check(spared == null or spared.knockout == null, "let go: held no more")


## One taken off the map (a 天神兵 going home, a 鬼卒 replaced: many have a definition of their own):
## nothing kept for them stays behind, of their own weapon or of one they took up.
func _one_is_gone(npc: NpcRuntimeState) -> void:
	var npcs: WorldMapNpcs = _lab.map.npcs
	var definition: NpcDefinition = npc.definition()
	_what_is_in_hand(npc)
	var held := func() -> bool: return npcs._weapon_content.values().any(func(profile: CombatSliceContentProfile) -> bool: return profile._for_npcs.has(definition))
	npcs._registered_npc_content.erase(npc.character_id) # TEST-ONLY: as one never registered, by its definition alone
	npcs.npc_combat_content(npc.character_id)
	npcs._weapon_content[&"test"] = CombatSliceContentProfile.new(&"es2:obj/longsword", &"sword", 1)
	npcs._weapon_content[&"test"].for_npc_definition(definition)
	_check(npcs._authored_content.has(definition) and held.call(), "their profiles are kept while they are here")
	npcs.destruct_summoned(npc)
	_check(not npcs._authored_content.has(definition) and not held.call(), "and gone when they are")


# ---------------------------------------------------------------- the comparison

func _view() -> BattlePresentationProjection:
	return BattleProjectionBuilder.build(_lab.session)


## `npc` (the player when null) in the view after `what`, once the view is found true.
func _seen(what: String, npc: NpcRuntimeState = null) -> BattleParticipantProjection:
	return _seen_all(what).participant(_player.character_id if npc == null else npc.character_id)


func _seen_all(what: String) -> BattlePresentationProjection:
	var shown: BattlePresentationProjection = _view()
	var kept: String = _written(shown)
	var profiles: String = _profiles()
	_as_the_rules_say(what, shown)
	_throw_away()
	var fresh: String = _written(_view())
	_check(kept == fresh, "%s: the view is what one made from nothing is: %s" % [what, _apart(kept, fresh)])
	var made: String = _profiles()
	_check(profiles == made, "%s: every fighter's profile, too: %s" % [what, _apart(profiles, made)])
	return shown


## The fighters' combat profiles as the fight reads them now.
func _profiles() -> String:
	return "\n".join(_coordinator.read().bindings().map(func(binding: CombatSliceCharacterBinding) -> String:
		return "%s %s %s" % [binding.character_id, binding.content.is_valid(), _written(binding.content)]))


func _content_of(npc: NpcRuntimeState) -> String:
	return _written(_lab.map.npcs.npc_combat_content(npc.character_id))


## Everything kept between two looks thrown away.
func _throw_away() -> void:
	var npcs: WorldMapNpcs = _lab.map.npcs
	for profile: CombatSliceContentProfile in npcs._registered_npc_content.values() + npcs._weapon_content.values() + npcs._authored_content.values():
		profile._for_npcs.clear()
		profile._is_ready = -1
	npcs._weapon_content.clear()
	npcs._authored_content.clear()


## Each enemy read one at a time, over the whole tables: whether their next move and their school
## are known, and whether they can be aimed at.
func _as_the_rules_say(what: String, shown: BattlePresentationProjection) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var need: int = _coordinator.decision_rules().recognise_after
	var state: CharacterState = _player.state
	for value: BattleParticipantProjection in shown.participants():
		if value.participant_id == shown.player_id:
			continue
		var move: CombatActionDefinition = _coordinator.next_move(value.participant_id)
		var known: bool = move == null or _own(state, move.action_id, catalog) or state.known_moves.get(move.action_id, 0) >= need
		var school: SkillDefinition = _coordinator.school_of(value.participant_id)
		var word: String = ""
		if value.hostile_to_player and school != null and school.skeleton != null and school.action_set() != null:
			var seen: int = 0
			var own: bool = false
			for each: CombatActionDefinition in school.action_set().actions():
				own = own or _own(state, each.action_id, catalog)
				seen += state.known_moves.get(each.action_id, 0)
			word = school.skeleton.style_word if own or seen >= need + 1 else ""
		_check(value.next_move_known == known and value.next_move_tag == (&"" if move == null else move.tag), "%s: %s's next move as the rule reads it" % [what, value.participant_id])
		_check(value.style_word == word, "%s: %s's school as the rule reads it: '%s', '%s'" % [what, value.participant_id, value.style_word, word])
		_check(value.targetable == _coordinator.player_can_target(value.participant_id), "%s: %s can be aimed at or not" % [what, value.participant_id])


## MoveRecognition.is_own(), the long way: every move of every table the player has.
static func _own(state: CharacterState, action_id: StringName, catalog: ContentCatalog) -> bool:
	var moves: Array[CombatActionDefinition] = catalog.combat_actions().race_action_set(NpcCharacterStateFactory.HUMAN_RACE_ID).actions()
	for skill_id: StringName in state.skills.raw_skill_ids():
		var skill: SkillDefinition = catalog.skill(skill_id)
		if skill == null or state.skills.raw_level(skill_id) <= 0:
			continue
		if skill.action_set() != null:
			moves.append_array(skill.action_set().actions())
		if skill.kind == SkillDefinition.Kind.BASIC:
			moves.append_array(catalog.combat_actions().weapon_action_set(skill_id).actions())
	return moves.any(func(move: CombatActionDefinition) -> bool: return move.action_id == action_id)


## The first move the player can make, else 收势.
func _order() -> void:
	for move: CombatActionDefinition in _coordinator.player_moves():
		if _coordinator.choose_attack(move.action_id):
			return
	_coordinator.yield_round()


## Nobody falls before their time (`but` may).
func _mend(but: NpcRuntimeState = null) -> void:
	_player.state.vitality.effective = _player.state.vitality.maximum
	_player.state.vitality.current = _player.state.vitality.maximum
	for npc: NpcRuntimeState in _lab.foes + _lab.allies:
		if npc != but:
			npc.character_state.vitality.effective = npc.character_state.vitality.maximum
			npc.character_state.vitality.current = maxi(npc.character_state.vitality.current, 900)


## A value and all it holds, in words.
static func _written(value: Variant) -> String:
	if value is Array:
		return "[%s]" % ", ".join((value as Array).map(func(each: Variant) -> String: return _written(each)))
	if value is Dictionary:
		var pairs := PackedStringArray()
		for key: Variant in value:
			pairs.append("%s: %s" % [key, _written(value[key])])
		return "(%s)" % ", ".join(pairs)
	if value is Object:
		var parts := PackedStringArray()
		for property: Dictionary in (value as Object).get_property_list():
			if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not KEPT.has(property["name"]):
				parts.append("%s=%s" % [property["name"], _written((value as Object).get(property["name"]))])
		return "{%s}" % ", ".join(parts)
	return var_to_str(value)


## Where two of them part, "" when nowhere.
static func _apart(a: String, b: String) -> String:
	if a == b:
		return ""
	var at: int = 0
	while at < mini(a.length(), b.length()) and a[at] == b[at]:
		at += 1
	return "…%s | %s" % [a.substr(maxi(0, at - 60), 120), b.substr(maxi(0, at - 60), 120)]


func _check(condition: bool, message: String) -> void:
	_assertions += 1
	if not condition:
		_failures.append("battle_projection_kept: " + message)
