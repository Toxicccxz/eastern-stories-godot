class_name WorldMapActs
extends RefCounted
## ScriptedAct steps on this map, in order: what an NPC's greeting(), a room's own
## command or a carried item's does to the player who is there. The game rule is the
## act's data; this does it to the player, the NPC, the doors and the log.

## No limit on the weight of the change a `pay` step gives back (a shop's till gives none either).
const PAY_CHANGE_CARRY: int = 1 << 30

var _map: WorldMapController

var _player: WorldPlayerRuntimeState:
	get: return _map.player_runtime()


func _init(controller: WorldMapController) -> void:
	_map = controller


## What a branch may ask of the player (ScriptedAct.Facts): their marks, set_temp()
## flags, the ids of what they carry directly (present(id, me)) and the NPCs standing
## where they stand (present(); one lying unconscious says nothing: 默认), their force;
## the flags of the act's room (`room_zone_id`, else where the player stands), which
## items exist in the world, who stands in another room and their kar (the rolls draw only
## once the caller gives the facts a draw).
func facts(room_zone_id: StringName = &"") -> ScriptedAct.Facts:
	var known := ScriptedAct.Facts.new()
	if _player == null:
		return known
	known.marks = _player.state.marks
	known.counters = _player.state.counters
	known.temps = _player.temp_marks
	known.thirsty = _player.state.recovery.water < CharacterRecovery.maximum_water_capacity(_player.body_facts.body_weight)
	known.numbers = {
		"force": _player.state.recovery.inner_force.current,
		"max_force": _player.state.recovery.inner_force.maximum,
		"force_factor": _player.state.attributes.force_factor,
	}
	var here: StringName = _player.world_location().zone_id
	if _map.session != null:
		known.room = _map.session.room_states().flags(here if room_zone_id.is_empty() else room_zone_id)
	known.item_exists = _map.floor_items.item_exists
	known.standing_in = _standing_in
	if _map.npc_life.arrival_zone_id == here:
		known.came_from_zone = _map.npc_life.came_from_zone_id
	known.kar = _player.state.attributes.karma
	known.ghost = _player.state.ghost
	known.sees_ghosts = _player.state.sees_ghosts()
	known.per = _player.state.attributes.personality
	if _map.session != null:
		known.phase_id = _map.session.day_phase_id()
		var session: WorldSessionController = _map.session
		var state: CharacterState = _player.state
		var temps: Dictionary[String, int] = _player.temp_marks
		known.holds = func(condition: JournalEntryDefinition) -> bool:
			return JournalLog.holds(condition, state, temps, session.player_held_item_ids(), here, session.player_worn_item_ids(), session.day_phase_id())
	known.present_npcs = _map.npcs.standing_kinds(here)
	var carried := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, _player.character_id)
	for item_id: StringName in _map.inventory_state().direct_children(carried):
		var item: ItemInstance = _map.item_instance_index().resolve(item_id)
		var content: ItemContentDefinition = null if item == null else GameContent.catalog().item(item.item_definition_id)
		if content != null:
			known.carried.append_array(content.aliases())
	if _player.armor != null:
		for slot: StringName in _player.armor.occupied_slots():
			var reference: EquippedArmorRef = _player.armor.equipped_ref_in_slot(slot)
			var content: ItemContentDefinition = null if reference == null else GameContent.catalog().item(reference.item_definition_id)
			if content != null:
				known.worn.append_array(content.aliases())
	return known


## The player as a gate, a clue's door and a room's command would find them now, on whichever map
## those are: who asks the way (WorldRoute.guided(); the quest marker and the 沙盘). The maps are
## looked at as they stand, not caught up. Null before there is a player.
func walker() -> WorldRoute.Walker:
	if _player == null:
		return null
	var asking := WorldRoute.Walker.new()
	asking.leaver = ZoneExitRuleDefinition.Leaver.of(_player.state)
	asking.leaver.temps = _player.temp_marks
	asking.class_id = _player.state.affiliation.class_id
	asking.been = _player.state.visited_maps
	asking.facts = facts()
	asking.look_into = func(zone_id: StringName, known: ScriptedAct.Facts) -> void:
		var there: WorldMapController = _holding(zone_id)
		known.present_npcs = [] as Array[StringName] if there == null else there.npcs.standing_kinds(zone_id)
		if _map.session != null:
			known.room = _map.session.room_states().flags(zone_id)
	asking.guarded = func(rule: ZoneExitRuleDefinition) -> bool:
		var there: WorldMapController = _holding(rule.from_zone_id)
		return there != null and there.guards(rule)
	return asking


func _holding(zone_id: StringName) -> WorldMapController:
	return _map if _map.session == null else _map.session.world_map_of_zone(zone_id)


## Whether an NPC of `definition_id` stands in `zone_id`, on whichever map the room lies (the
## 瓜农 in his 瓜棚, a map of its own since the remap).
func _standing_in(definition_id: StringName, zone_id: StringName) -> bool:
	var there: WorldMapController = null if _map.session == null else _map.session.caught_up_map_of_zone(zone_id)
	return (_map if there == null else there).npcs.npc_present_in_zone(definition_id, zone_id, true)


## Runs `act` on the player; `npc` is the one acting (a greeting) or null (a room's or an
## item's command). `draw` is MudOS random(n). The player reads the lines only while
## conscious (damage.c block_msg); what is done to them is done either way. Lines go to
## the log before a door, a move or a fight, which say their own; the fight's opening
## says the lines before it. A move to another map is a handoff and ends the act (the
## steps after it would act on the map left behind); a greeting's NPC moves the player
## only on its own map (a room's act moves them anywhere, after a `by` too). `room_zone_id` is the act's room (else where the player stands).
## An NPC that `comes` is the act's NPC from then on (its kill, its flag).
## `room_act`: the steps after a choice in a room's act, run with the NPC who spoke before it (still
## a room's act: it may take the player to another map).
## A paged reply stays together through a change of hour or map. It is shown after the handoff,
## so arriving at the destination cannot dismiss the first part of the story.
## `unasked`: the place does it by itself (a trap, a gust): its words never stop the world.
## One who falls while the act waits (`until_phase`; DECISIONS「等的时候倒下」) has not waited: nothing after
## the wait happens to them, and they may wait again once up. Only whoever was called over for the act
## goes back all the same (its `home` steps).
func run(act: ScriptedAct, acting_npc: NpcRuntimeState, draw: Callable, room_zone_id: StringName = &"", room_act: bool = false, unasked: bool = false) -> void:
	if act == null or _player == null:
		return
	# An NPC's own act (its greeting) keeps the player on its map; a room's moves them anywhere.
	var greeting: bool = acting_npc != null and not room_act
	var room: StringName = _player.world_location().zone_id if room_zone_id.is_empty() else room_zone_id
	var npc: NpcRuntimeState = acting_npc
	var state: CharacterState = _player.state
	var hears: bool = _player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
	var npc_name: String = "" if npc == null else npc.definition().display_name
	var respect: String = RankWords.query_respect(state.gender, _player.facts.age, state.affiliation.class_id)
	var said: Array[ColoredLine] = []
	# What the NPC itself says, for the bubble over its head (DECISIONS「手感」).
	var spoken: Array[String] = []
	var pages: Array[String] = []
	var moved_away: bool = false
	# A step's own `when` (DECISIONS「步骤条件」) is judged as it is reached: the facts once, their
	# marks the player's own (what an earlier step marked counts).
	var holds: Callable = Callable()
	# A mark written here may change what the picture shows (DECISIONS「舞台道具」: the black flame over
	# the 封坛 as 侮天鬼 takes shape): the map's staged props are judged again at the end; people wait.
	var marked: bool = false
	# 过场演出 B (DECISIONS「过场动作」): a scene told in the dialogue box shows what its steps `do`
	# (WorldMapStaging): each line is a page, and a cue begins with its page or once the lines
	# before it have been read. Every step is settled here as ever; only a `leave` that walks out
	# or dissolves waits until that has been shown.
	var stage: WorldMapStaging = _map.staging
	var staged: bool = hears and stage.directs()
	var told: WorldMapStaging.Beat = null
	# Capture each page while its speaker is still here and dressed for this hour. The same
	# act settles at once, even if a later step changes map, sends the speaker home or waits.
	# DECISIONS「长话进对话框」: so is read what a glance does not take in, or what would be off the
	# screen before it is read, marked `paged` or not; and what a thing in the 背包 does (the menu
	# lies over the toasts).
	var reading: bool = hears and not staged and _map.hud() != null and GameContent.catalog().pacing().feel.shows_dialogue_box() and (
		act.paged or (not unasked and _map.npc_life.teller.is_empty() and (_map.hud().inventory_is_open() or _needs_reading(act, npc, room)))
	)
	var dialogue: Array[Callable] = []
	# The gift step whose cue its own first page took (-1: none).
	var gift_told: int = -1
	# The player fell in the middle of the act's wait.
	var gave_way: bool = false
	for index: int in act.steps.size():
		var step: ScriptedAct.Step = act.steps[index]
		if moved_away:
			break
		if gave_way and step.kind != ScriptedAct.Kind.HOME:
			continue
		if step.only_when != null:
			if not holds.is_valid():
				holds = facts(room).holds
			if not holds.is_valid() or not bool(holds.call(step.only_when)):
				continue
		# DECISIONS「说话的人得在场」: a step for one who is not here is passed over.
		if not step.only_present.is_empty() and not _map.npcs.npc_present_in_zone(step.only_present, room, true):
			continue
		match step.kind:
			ScriptedAct.Kind.LINE:
				var line: ColoredLine = step.line.colored(npc_name, respect)
				if reading:
					dialogue.append(_map.hud().dialogue_page(npc, line, step.outfit, step.expression))
					continue
				said.append(line)
				spoken.append(said[-1].text)
				if staged:
					told = stage.line(step.cue, npc, room)
					said[-1].beat = told
			ScriptedAct.Kind.DAMAGE:
				for key: String in ScriptedAct.RESOURCES:
					if step.amounts.has(key):
						ScriptedAct.resource_of(state, key).apply_damage(step.amounts[key])
			ScriptedAct.Kind.HURT:
				for key: String in ScriptedAct.RESOURCES:
					if step.amounts.has(key):
						var random_of: int = step.randoms.get(key, 0)
						var hurt: int = step.amounts[key] + (int(draw.call(random_of)) if random_of > 0 else 0)
						# eff_x and x each lowered by n: receive_damage() then receive_wound().
						ScriptedAct.resource_of(state, key).apply_damage(hurt)
						ScriptedAct.resource_of(state, key).apply_wound(hurt)
			ScriptedAct.Kind.HEAL:
				var amount: int = step.base + (int(draw.call(step.random_of)) if step.random_of > 0 else 0)
				ScriptedAct.resource_of(state, step.resource).heal(amount)
			ScriptedAct.Kind.CONDITION:
				state.conditions.add_or_replace_duration(step.condition_id, step.duration)
			ScriptedAct.Kind.CALM:
				# uproom3.c: only a bellicosity above 0 goes down, and it may go below 0;
				# random(n) with n <= 0 is 0 (DECISIONS' global rule).
				if state.attributes.bellicosity > 0:
					var kar: int = state.attributes.karma
					state.attributes.bellicosity -= (int(draw.call(kar)) if kar > 0 else 0) + step.value
			ScriptedAct.Kind.NPC_FORCE:
				if npc != null:
					npc.character_state.recovery.inner_force.current += step.value
			ScriptedAct.Kind.NPC_WOUND:
				if npc != null:
					for key: String in ScriptedAct.RESOURCES:
						if step.amounts.has(key):
							var track: CharacterResourceState = ScriptedAct.resource_of(npc.character_state, key)
							var wound: int = track.maximum * step.amounts[key] / 100
							track.apply_damage(wound)
							track.apply_wound(wound)
			ScriptedAct.Kind.CLOSE_DOOR:
				_show(said, hears, npc, spoken)
				if npc != null:
					_close_door(npc, hears)
			ScriptedAct.Kind.MOVE:
				_show(said, hears, npc, spoken)
				var zone: ZoneDefinition = GameContent.catalog().zone(step.zone_id)
				# Only a greeting (an NPC's own act) is kept on its map; a room's act whose lines someone
				# came to speak (`by`, `comes`) still takes the player where it says (师娘彩蛋 花紫会 H3:
				# 七娘 has the boat poled out to the lake's middle, and back).
				if zone != null and zone.map_id != _map.map_id() and greeting:
					push_error("%s's greeting cannot move the player off its map to %s" % [npc_name, step.zone_id])
				elif not move_player(step.zone_id, step.point_id):
					push_error("%s could not move the player to %s at %s" % [npc_name, step.zone_id, step.point_id])
				else:
					moved_away = zone.map_id != _map.map_id()
			ScriptedAct.Kind.KILL:
				if npc == null:
					continue
				var opening: Array[ColoredLine] = []
				if hears:
					opening = said.duplicate()
				# Staged lines told as the fight's opening are read on its panel, not in the box.
				_pass_pages(said)
				said.clear()
				spoken.clear()
				var started: CombatSliceInitiationResult = _map.hostilities.npc_kills(npc, ColoredLine.texts(opening), opening)
				if started.outcome != CombatSliceInitiationResult.Outcome.COMPLETED and not opening.is_empty() and _map.hud() != null:
					_map.hud().append_colored_lines(opening)
			ScriptedAct.Kind.GIVE:
				if not step.unless_temp.is_empty() and _player.temp_marks.get(step.unless_temp, 0) != 0:
					continue
				var made: StringName = step.item_id if step.pick.is_empty() else step.pick[clampi(int(draw.call(step.pick.size())), 0, step.pick.size() - 1)]
				# 成长曲线 C: `wield` puts the weapon in hand, in place of one held; trained bare hands (a fist
				# art enabled, nothing held) stay empty. One who only put their sword away is given it. One
				# who holds another kind of weapon and knows it better keeps that, and who has it in the bag
				# draws it: the bag cannot be opened in the fight that follows.
				var own: bool = step.wield and _own_weapon_in_hand(GameContent.catalog().item(made).weapon_skill_type)
				var bare: bool = step.wield and not own and CombatPowerRules.trained_bare_hands(_player.state)
				var gift_lines: Array[NpcLine] = step.lines
				if bare and not step.bare_lines.is_empty():
					gift_lines = step.bare_lines
				elif own and not step.own_lines.is_empty():
					gift_lines = step.own_lines
				var made_id: StringName = _map.give_new_item_to_player(made)
				if not step.unless_temp.is_empty():
					_player.temp_marks[step.unless_temp] = 1
				var gift_page: bool = false
				for line: NpcLine in gift_lines:
					if reading:
						dialogue.append(_map.hud().dialogue_page(npc, line.colored(npc_name, respect), "", ""))
						continue
					# What comes with a gift is seen where the rest of the act is.
					said.append(line.colored(npc_name, respect))
					spoken.append(said[-1].text)
					if staged:
						# The gift's own cue begins with its first line's page.
						told = stage.line(null if gift_page else step.cue, npc, room)
						said[-1].beat = told
						gift_told = index
						gift_page = true
				# Too heavy to carry, it lies at their feet; they are told so, by nobody.
				var made_item: ItemInstance = null if made_id.is_empty() else _map.item_instance_index().resolve(made_id)
				if made_item != null:
					var feet: String = _map.floor_items.at_feet_line(made_id, GameContent.catalog().item(made_item.item_definition_id))
					if not feet.is_empty() and reading:
						dialogue.append(_map.hud().dialogue_page(null, ColoredLine.new(feet), "", ""))
					elif not feet.is_empty():
						_show(said, hears, npc, spoken)
						if hears and _map.hud() != null:
							_map.hud().append_log_lines([feet])
					elif step.wield and not bare and not own and not _wield_given(made_id):
						push_error("the act could not put %s in the player's hand" % made)
			ScriptedAct.Kind.COMES:
				var comer: NpcRuntimeState = _map.npcs.first_npc_in_zone(step.npc_id, step.zone_id, true)
				# From a room on another map (the 瓜农 out of his own 瓜棚 since the remap): he comes
				# through onto this one first.
				if comer == null and _map.session != null:
					var home: WorldMapController = _map.session.caught_up_map_of_zone(step.zone_id)
					if home != null and home != _map:
						comer = home.npcs.first_npc_in_zone(step.npc_id, step.zone_id, true)
						if comer != null and not _map.session.bring_npc_onto(comer, home, _map, _player.world_location().zone_id):
							comer = null
				if comer != null and _map.npcs.bring_beside_player(comer):
					npc = comer
					npc_name = comer.definition().display_name
					if staged:
						var who: Array[NpcRuntimeState] = [comer]
						stage.after(step.cue, who, comer, room, told)
			ScriptedAct.Kind.NPC_FLAG:
				if npc != null:
					npc.set_flag(StringName(step.flag), true)
			ScriptedAct.Kind.UNFOLLOW:
				if npc != null:
					npc.clear_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER)
			ScriptedAct.Kind.SET_TEMP:
				_player.temp_marks[step.flag] = 1
			ScriptedAct.Kind.CLEAR_TEMP:
				_player.temp_marks.erase(step.flag)
			ScriptedAct.Kind.UNMARK:
				state.marks.erase(step.flag)
				state.counters.erase(ScriptedAct.NIGHT_PREFIX + step.flag)
				marked = true
			ScriptedAct.Kind.MARK:
				state.marks[step.flag] = 1
				if step.count_nights:
					state.counters[ScriptedAct.NIGHT_PREFIX + step.flag] = 1
				_map.open_found_ways(step.flag)
				marked = true
			ScriptedAct.Kind.SUMMON:
				_show(said, hears, npc, spoken)
				# A scene pressed again while its people still stand (the 番坊 clerk's 动手 before the
				# four 浪人 are down): those that come are new; those already there come at the player anew.
				var came: Array[NpcRuntimeState] = _map.summon(step.spawn_id)
				var standing: Array[NpcRuntimeState] = _map.npcs.standing_of(step.spawn_id)
				if came.is_empty() and standing.is_empty():
					push_error("%s could not summon %s" % [npc_name, step.spawn_id])
				for again: NpcRuntimeState in standing:
					if not came.has(again):
						_map.hostilities.call_again(again)
				if staged:
					stage.after(step.cue, came, npc, room, told, true)
			ScriptedAct.Kind.NPC_MOOD:
				var hooks: NpcHooks = null if npc == null else npc.definition().hooks()
				if hooks != null and hooks.moods.has(step.flag):
					npc.put_in_mood(hooks.moods[step.flag])
			ScriptedAct.Kind.NPC_WIELD:
				# carry_object(item)->wield(): a new one, in its hand.
				if npc != null and not _map.floor_items.give_new_item_to(npc, step.item_id).is_empty():
					_map.npcs.npc_wield_item(npc.character_id, step.item_id)
			ScriptedAct.Kind.LEAVE:
				if step.value != 0:
					# `every`: all of them in the room, the ones lying unconscious too.
					var where: StringName = room if npc == null else npc.world_location().zone_id
					for other: NpcRuntimeState in _map.npcs.residents.duplicate():
						if (
							NpcDefinition.unnamed_id(other.definition().definition_id) == step.npc_id and other.exists_in_map
							and other.life_status != CharacterRuntimeLifeStatus.Value.DEAD and other.world_location().zone_id == where
						):
							_map.npcs.leave_for_good(other)
				var leaving: NpcRuntimeState = npc
				if not step.npc_id.is_empty():
					# A room's own act (no NPC acting) sends off one standing in the act's room.
					leaving = _map.npcs.first_npc_in_zone(step.npc_id, room if npc == null else npc.world_location().zone_id, true)
				if leaving != null and staged and step.cue != null and step.cue.leaving():
					# It goes once its way out has been shown (at once if the scene is cut short).
					stage.leave_after(leaving, step.cue, npc, room, told)
				elif leaving != null:
					_map.npcs.leave_for_good(leaving)
					if staged:
						var nobody: Array[NpcRuntimeState] = []
						stage.after(step.cue, nobody, npc, room, told)
			ScriptedAct.Kind.HOME:
				# DECISIONS「演完回屋」: one called over walks back to its own spot (npc.c return_home()).
				var going_home: NpcRuntimeState = _map.npcs.first_npc_in_zone(step.npc_id, room if npc == null else npc.world_location().zone_id, true)
				if going_home != null:
					_map.npcs.return_home(going_home, true)
			ScriptedAct.Kind.UNTIL_PHASE:
				_show(said, hears, npc, spoken)
				# Begun in one of those phases already (dawn at the 午门; one who fell waiting and wakes in it):
				# there is nothing to wait for.
				if _map.session != null and not _map.session.wait_until_phase(step.phases) and not step.phases.has(_map.session.day_phase_id()):
					push_error("the act could not wait for %s" % [step.phases])
				if _player.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
					gave_way = true
					if hears and _player.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS:
						_tell_gave_way(dialogue, reading)
			ScriptedAct.Kind.WATER:
				state.recovery.water += step.value
			ScriptedAct.Kind.DRAIN_FORCE:
				state.recovery.inner_force.current = maxi(0, state.recovery.inner_force.current - step.value)
			ScriptedAct.Kind.REINCARNATE:
				# reincarnate() and the move to REVIVE_ROOM: the lines first, then the session's move.
				_show(said, hears, npc, spoken)
				if _map.session != null:
					_map.session.request_reincarnation()
			ScriptedAct.Kind.BY:
				# The lines so far are the last speaker's; from here they are this one's.
				_show(said, hears, npc, spoken)
				var speaker: NpcRuntimeState = _map.npcs.first_npc_in_zone(step.npc_id, room, true)
				# Nobody of them here (a scene cut short and replayed): the rest of the act is
				# theirs and does not happen.
				if speaker == null:
					moved_away = true
					continue
				npc = speaker
				npc_name = speaker.definition().display_name
				# Staged, the camera goes to each speaker as their page shows.
				if not staged:
					_map.npc_life.scene_look_at(npc)
			ScriptedAct.Kind.DROP:
				_show(said, hears, npc, spoken)
				var feet: Vector2 = Vector2.INF
				var body: WorldCharacterBody2D = null if npc == null else _map.npcs.runtime_body_for_character(npc.character_id)
				if body != null and npc.exists_in_map:
					feet = body.global_position
				if _map.floor_items.place_new_floor_item(step.item_id, feet).is_empty():
					push_error("%s could not drop %s" % [npc_name, step.item_id])
				if npc != null:
					_map.npc_life.scene_look_at(npc)
			ScriptedAct.Kind.TAKE:
				_take_from_player(step.item_id)
			ScriptedAct.Kind.PAY:
				# DECISIONS「路上的事」: the money out of the purse, or what one who has not got it hears
				# and nothing more of the act.
				if not pay(step.value):
					for line: NpcLine in step.lines:
						if reading:
							dialogue.append(_map.hud().dialogue_page(npc, line.colored(npc_name, respect), "", ""))
							continue
						said.append(line.colored(npc_name, respect))
						spoken.append(said[-1].text)
					break
			ScriptedAct.Kind.EPILOGUE:
				_show(said, hears, npc, spoken)
				# The ending waits for the box: what leads up to it is read first.
				_show_dialogue(dialogue)
				if _map.session != null:
					_map.session.play_epilogue(StringName(step.flag))
			ScriptedAct.Kind.KEEP_SAVE:
				if _map.session != null:
					_map.session.request_kept_save()
			ScriptedAct.Kind.QUESTIONS:
				# The questions wait on the player; the rest of the act is theirs to answer.
				_show(said, hears, npc, spoken)
				_show_dialogue(dialogue)
				_ask_questions(step, 0, true, npc, draw, room, act.paged or reading)
				return
			ScriptedAct.Kind.CHOOSE:
				# The options wait on the player; the steps after this one follow the one picked
				# (DECISIONS「台上的选择」). None offered now: passed over.
				_show(said, hears, npc, spoken)
				_show_dialogue(dialogue)
				if _choose(step, act.steps.slice(index + 1), npc, draw, room, greeting, act.paged or reading):
					if marked and _map.session != null:
						WorldStoryPresence.stage_props(_map.session, _map)
					return
			ScriptedAct.Kind.RESTAGE:
				# The stage judged in front of the player (大会 B: the nine 派 come up); the lines so
				# far are said first.
				_show(said, hears, npc, spoken)
				if _map.session != null:
					WorldStoryPresence.stage(_map.session, _map)
				marked = false
			ScriptedAct.Kind.SPAR_BOARD:
				_read_out(_standings(state, step.flag == "enter"), pages, dialogue, reading)
			ScriptedAct.Kind.DRAW_READING:
				var slips := GameContent.catalog().available_readings(step.flag, state, facts(room).holds)
				var drawn: Array[String] = []
				if slips.is_empty():
					drawn.append(tr("筒里剩的签，都是你走过的路了。钱收回去吧。"))
				elif not pay(step.value):
					drawn.append(tr("一支签要{fee}文。你摸了摸钱袋，还是先放下了。").format({"fee": step.value}))
				else:
					var slip: ReadingDefinition = slips[int(draw.call(slips.size()))]
					for text: String in slip.read(state):
						drawn.append(TranslationServer.translate(text))
				_read_out(drawn, pages, dialogue, reading)
			ScriptedAct.Kind.READING:
				if not holds.is_valid():
					holds = facts(room).holds
				var series: Array[String] = []
				for text: String in GameContent.catalog().read_series(step.flag, state, holds):
					series.append(TranslationServer.translate(text))
				_read_out(series, pages, dialogue, reading)
				if _map.session != null:
					_map.session.record_journal()
			ScriptedAct.Kind.DISPATCH:
				if not state.marks.has(step.flag):
					state.marks[step.flag] = ReadingDefinition.postmark(state)
			ScriptedAct.Kind.DEED:
				if _map.session != null:
					_map.session.deeds().report(step.flag)
			ScriptedAct.Kind.TITLE:
				_player.take_title(step.flag)
			ScriptedAct.Kind.SET_ROOM:
				if _map.session != null:
					_map.session.room_states().set_flag(room, step.flag)
			ScriptedAct.Kind.CLEAR_ROOM:
				if _map.session != null:
					_map.session.room_states().clear_flag(room, step.flag)
		# What any other step shows is about the act's NPC (a gift whose lines are pages showed it
		# with the first of them).
		if staged and step.cue != null and not step.kind in [ScriptedAct.Kind.LINE, ScriptedAct.Kind.COMES, ScriptedAct.Kind.SUMMON, ScriptedAct.Kind.LEAVE] and not (step.kind == ScriptedAct.Kind.GIVE and gift_told == index):
			var about: Array[NpcRuntimeState] = []
			if npc != null:
				about.append(npc)
			stage.after(step.cue, about, npc, room, told)
	_show(said, hears, npc, spoken)
	# DECISIONS「倒下的人醒来再读」: knocked down by what the act does, or down before its wait was over, the
	# player reads what they were told once they are up; in the box now it would be gone with the dark.
	var falls: bool = gave_way or state.life_threshold() != CharacterState.LifeThreshold.ACTIVE
	if falls and not dialogue.is_empty():
		_map.hud().read_when_up(dialogue)
		dialogue.clear()
	_show_dialogue(dialogue)
	if marked and not moved_away and _map.session != null:
		WorldStoryPresence.stage_props(_map.session, _map)
	var hud: SharedGameplayUI = _map.hud()
	# A long reading needs pages, not a vanishing bubble. A night's story is
	# read after the handoff, so the new map cannot dismiss it.
	if hud != null and hears and not pages.is_empty():
		if hud.inventory_is_open():
			hud.close_menu()
		var recorded: Array[ColoredLine] = []
		for page: String in pages:
			recorded.append(ColoredLine.new(page))
		hud.append_read_lines(recorded)
		if GameContent.catalog().pacing().feel.shows_dialogue_box():
			hud.dialogue_box.say("" if moved_away or npc == null else TranslationServer.translate(npc_name), pages)
	if hud != null and hud.inventory_is_open():
		hud.show_inventory(_map.session.player_inventory_rows())
	# std/char.c heart_beat(): gone below zero, the player falls where they now are; one
	# already lying unconscious dies (!living() → die()).
	# (One who fell in the act's own wait has fallen already.)
	var here: WorldMapController = _map.session.active_map() as WorldMapController if _map.session != null else null
	if falls and not gave_way:
		(here if here != null else _map).player_fall_below_zero(true)


## The player fell before the act's wait was over: said after what they were told before it.
func _tell_gave_way(dialogue: Array[Callable], reading: bool) -> void:
	if _map.hud() == null:
		return
	# TRANSLATORS: native: the player waited (for nightfall, for morning: a night's lodging, a watch by the lake) and fell senseless, of poison or drink, before that hour came. Read once they come to.
	var line := ColoredLine.new(tr("还没等到时候，你先支撑不住，倒了下去。"))
	if reading:
		dialogue.append(_map.hud().dialogue_page(null, line, "", ""))
	else:
		_map.hud().append_when_seen([line])


## A `questions` step: question `index` put to the player by the act's NPC (the HUD asks; without
## one nothing is asked), `truthful` so far; after the last, the step's true or false steps run as
## an act of their own. Walking away (取消) ends it with nothing done. Presentation only chooses;
## the answer's truth is the rule's (ScriptedAct.Answer against the saved marks). `paged`: what was
## read in the dialogue box goes on there.
func _ask_questions(step: ScriptedAct.Step, index: int, truthful: bool, npc: NpcRuntimeState, draw: Callable, room: StringName, paged: bool) -> void:
	if _player == null:
		return
	if index >= step.questions.size():
		var rest := ScriptedAct.new()
		rest.paged = paged
		rest.steps = step.when_true if truthful else step.when_false
		if not rest.steps.is_empty():
			run(rest, npc, draw, room)
		return
	var hud: SharedGameplayUI = _map.hud()
	if hud == null:
		return
	var question: ScriptedAct.Question = step.questions[index]
	var choices: Array[String] = []
	for answer: ScriptedAct.Answer in question.answers:
		choices.append(answer.text)
	hud.ask_choices(npc, question.text, choices, func(chosen: int) -> void:
		var answer: ScriptedAct.Answer = question.answers[clampi(chosen, 0, question.answers.size() - 1)]
		# TRANSLATORS: what the player answered ({answer}), in 消息.
		hud.append_log_lines([TranslationServer.translate("你答道：{answer}").format({"answer": TranslationServer.translate(answer.text)})])
		_ask_questions(step, index + 1, truthful and answer.is_true(_player.state.marks), npc, draw, room, paged))


## A `choose` step (大会 B; DECISIONS「台上的选择」): the options whose `when` holds, greyed where a `locked`
## entry holds (its text after the option's); the one picked is asked first when it says so (取消 asks
## the options again), then its steps and `rest` run as an act of their own. Walking away (走开) ends it
## with nothing done. Whether anything was offered (none: the act goes on past the step). `boxed`: the
## question was in the dialogue box before the player thought better of it, and comes back there.
func _choose(step: ScriptedAct.Step, rest: Array[ScriptedAct.Step], npc: NpcRuntimeState, draw: Callable, room: StringName, greeting: bool, paged: bool, boxed: bool = false) -> bool:
	var hud: SharedGameplayUI = _map.hud()
	# Nobody to ask: the act stops here, as a `questions` step does (nothing is chosen for the player).
	if hud == null or _player == null:
		return true
	var holds: Callable = facts(room).holds
	var offered: Array[ScriptedAct.Option] = []
	var texts: Array[String] = []
	var greyed: Array[int] = []
	for option: ScriptedAct.Option in step.options:
		if option.when != null and not (holds.is_valid() and bool(holds.call(option.when))):
			continue
		var why: String = option.locked_reason(holds)
		if why.is_empty():
			texts.append(TranslationServer.translate(option.text))
		else:
			greyed.append(offered.size())
			# TRANSLATORS: an option that cannot be taken yet ({option}: 我也算一个) and why ({why}: 还差两派).
			texts.append(TranslationServer.translate("{option}（{why}）").format({"option": TranslationServer.translate(option.text), "why": TranslationServer.translate(why)}))
		offered.append(option)
	if offered.is_empty():
		return false
	var in_box: bool = boxed or hud.dialogue_box.is_open()
	var again: Callable = func() -> void: _choose(step, rest, npc, draw, room, greeting, paged, in_box)
	hud.ask_choices(npc, step.flag, texts, func(chosen: int) -> void:
		var index: int = clampi(chosen, 0, offered.size() - 1)
		if greyed.has(index):
			again.call()
			return
		var option: ScriptedAct.Option = offered[index]
		var go: Callable = func() -> void:
			if _player == null:
				return
			# TRANSLATORS: what the player chose ({option}), in 消息.
			hud.append_log_lines([TranslationServer.translate("你选了：{option}").format({"option": TranslationServer.translate(option.text)})])
			var next := ScriptedAct.new()
			next.paged = paged
			next.steps.append_array(option.steps)
			next.steps.append_array(rest)
			if not next.steps.is_empty():
				run(next, npc, draw, room, not greeting)
		# What the option does to the player may knock them out (a `hurt` among its steps): asked
		# first, as a command that would is (ActService.ask_first_or_run(); owner's rule on choices
		# that knock out), after the option's own question.
		var costly := ScriptedAct.new()
		costly.steps.append_array(option.steps)
		var verb: String = TranslationServer.translate(option.text if option.choice.is_empty() else option.choice)
		var weighed: Callable = func() -> void:
			if _player == null:
				return
			if costly.fainting_costs(_player.state).is_empty():
				go.call()
			else:
				ActService.ask_first_or_run(_map, costly, verb, go, Callable(), again)
		if option.confirm.is_empty():
			weighed.call()
		else:
			hud.ask_first(TranslationServer.translate(option.confirm), TranslationServer.translate(option.choice), weighed, Callable(), again),
		Callable(), greyed, in_box)
	return true


## ob->move(room): within this map the player is put at `point_id`; another map's room is
## a handoff there. Whether the player is there now.
func move_player(zone_id: StringName, point_id: StringName) -> bool:
	var zone: ZoneDefinition = GameContent.catalog().zone(zone_id)
	if zone == null:
		return false
	# The player is led (a climb, a fall): who follows them every way comes along (F2).
	if zone.map_id == _map.map_id():
		var left: StringName = _player.world_location().zone_id
		if not _map.relocate_player(zone_id, point_id, true):
			return false
		_map.npc_life.lead_followers(left, zone_id)
		return true
	if _map.session == null:
		return false
	return _map.session.handoff_led(zone.map_id, zone.zone_id, zone.combat_location_id, point_id).succeeded()


## `texts` (shown) that a step has the player read, told by nobody: in their place among what is said while the
## act is read in the dialogue box (the night's talk at an inn before the morning), else after it (`pages`).
func _read_out(texts: Array[String], pages: Array[String], dialogue: Array[Callable], reading: bool) -> void:
	if not reading:
		pages.append_array(texts)
		return
	for text: String in texts:
		dialogue.append(_map.hud().dialogue_page(null, ColoredLine.new(text), "", ""))


func _show_dialogue(dialogue: Array[Callable]) -> void:
	# Read from the 背包 (a letter unfolded): the menu makes way for the box.
	if not dialogue.is_empty() and _map.hud().inventory_is_open():
		_map.hud().close_menu()
	for show_page: Callable in dialogue:
		show_page.call()
	dialogue.clear()


## DECISIONS「长话进对话框」: whether `act`, begun by `npc` (null: a room's or a thing's own), is read in the
## dialogue box: it says more than a glance takes in (FeelDefinition.reads_in_box()), or its words would
## be off the screen before they are read — their speaker goes or the player is taken elsewhere as they
## are said (a bubble stays with its speaker), a rest or the ending covers them, a question or a text to
## read comes up over them, or what it takes from the player knocks them down (DECISIONS
## 「倒下的人醒来再读」). Up to where it waits for an answer; a step's `when` is judged before the act
## changes anything. What comes before a fight is its opening, read on the fight's own panel.
func _needs_reading(act: ScriptedAct, npc: NpcRuntimeState, room: StringName) -> bool:
	var lines: Array[String] = []
	# Who speaks now, and who has spoken (a room's own words are nobody's).
	var speaker: StringName = &"" if npc == null else NpcDefinition.unnamed_id(npc.definition().definition_id)
	var spoke: Array[StringName] = []
	var waits: bool = false
	var holds: Callable = Callable()
	for step: ScriptedAct.Step in act.steps:
		if step.only_when != null:
			if not holds.is_valid():
				holds = facts(room).holds
			if not holds.is_valid() or not bool(holds.call(step.only_when)):
				continue
		if not step.only_present.is_empty() and not _map.npcs.npc_present_in_zone(step.only_present, room, true):
			continue
		var said: Array[String] = []
		match step.kind:
			ScriptedAct.Kind.LINE:
				said.append(NpcTalk.line(step.line.text))
			ScriptedAct.Kind.GIVE:
				for line: NpcLine in step.lines:
					said.append(NpcTalk.line(line.text))
			ScriptedAct.Kind.BY, ScriptedAct.Kind.COMES:
				speaker = step.npc_id
			ScriptedAct.Kind.KILL:
				return false
			ScriptedAct.Kind.MOVE:
				if not spoke.is_empty():
					return true
			ScriptedAct.Kind.LEAVE, ScriptedAct.Kind.HOME:
				if spoke.has(speaker if step.npc_id.is_empty() else step.npc_id):
					return true
			ScriptedAct.Kind.UNTIL_PHASE, ScriptedAct.Kind.EPILOGUE, ScriptedAct.Kind.READING, ScriptedAct.Kind.DRAW_READING, ScriptedAct.Kind.SPAR_BOARD:
				waits = true
			ScriptedAct.Kind.CHOOSE, ScriptedAct.Kind.QUESTIONS:
				return not lines.is_empty()
		if not said.is_empty():
			lines.append_array(said)
			if not speaker.is_empty() and not spoke.has(speaker):
				spoke.append(speaker)
	waits = waits or not act.fainting_costs(_player.state).is_empty()
	return (waits and not lines.is_empty()) or GameContent.catalog().pacing().feel.reads_in_box(lines)


func _show(said: Array[ColoredLine], hears: bool, npc: NpcRuntimeState, spoken: Array[String]) -> void:
	if hears and not said.is_empty() and _map.hud() != null:
		_map.hud().npc_says(npc, said.duplicate(), spoken.duplicate())
	else:
		_pass_pages(said)
	# A scene's camera goes to whoever speaks (DECISIONS「剧情演出」); staged (过场演出 B), as each
	# line's page shows.
	if not said.is_empty() and npc != null and not said.any(func(line: ColoredLine) -> bool: return line.beat != null):
		_map.npc_life.scene_look_at(npc)
	said.clear()
	spoken.clear()


## 过场演出 B: `lines` of a staged scene that will not be read in the dialogue box (told as a
## fight's opening, or to nobody): their pages are gone through now, what they show with them.
func _pass_pages(lines: Array[ColoredLine]) -> void:
	for line: ColoredLine in lines:
		if line.beat != null:
			_map.staging.page_left(line.beat as WorldMapStaging.Beat)


## command("close door") (cmds/std/close.c): the door the player came in by, else the
## room's first (DECISIONS 晚月庄 A: the one the player came by); one already shut stays
## so, without a word (close_door()'s notify_fail()).
func _close_door(npc: NpcRuntimeState, hears: bool) -> void:
	var zone_id: StringName = npc.world_location().zone_id
	var came_from: StringName = _map.npc_life.came_from_zone_id
	var chosen: DoorDefinition = null
	for door: WorldDoor in _map.doors():
		var definition: DoorDefinition = GameContent.catalog().door(door.door_id)
		if definition == null or not definition.zone_ids().has(zone_id):
			continue
		# A way found by a clue (found_by) is no door to shut: once found it stays open.
		if not definition.found_by.is_empty():
			continue
		if definition.zone_ids().has(came_from):
			chosen = definition
			break
		if chosen == null:
			chosen = definition
	if chosen == null or _map.door(chosen.door_id) == null or not _map.door(chosen.door_id).is_open():
		return
	_map.set_door_open(chosen.door_id, false)
	if hears and _map.hud() != null:
		# TRANSLATORS: close.c: an NPC ({npc}) shuts a door ({door}) in the player's room.
		_map.hud().append_log_lines([TranslationServer.translate("{npc}将{door}关上。").format({
			"npc": TranslationServer.translate(npc.definition().display_name),
			"door": TranslationServer.translate(chosen.display_name),
		})])


## `give`'s `wield` (DECISIONS「穿灵在手」): the weapon `item_id` the player was just given goes into
## their hand; what they held goes back into the bag (unwield, as the 装备 page does). Whether it is
## in hand now. Not called for trained bare hands (成长曲线 C: one who fights with a fist art keeps
## to it), nor for one who knows the other kind of weapon they hold better.
func _wield_given(item_id: StringName) -> bool:
	var adapter := OldPineEquipmentInteractionAdapter.new()
	for held: EquippedWeaponRef in [_player.state.equipment.primary_weapon(), _player.state.equipment.secondary_weapon()]:
		if held != null and held.instance_id != item_id:
			adapter.unwield(_player, held.instance_id, _map.inventory_state())
	adapter.wield(_player, item_id, _map.inventory_state(), _map.item_instance_index())
	var primary: EquippedWeaponRef = _player.state.equipment.primary_weapon()
	if _map.runtime_player_body() != null:
		_map.runtime_player_body().refresh_runtime_state()
	return primary != null and primary.instance_id == item_id


## Whether the player meets the fight with a weapon of their own, of another kind than `skill_type` and known
## better: the one in hand, or with nothing in hand the best of those in the bag, drawn now (the one they
## know best, of two alike the one that hits harder; not a handful of darts). One who fights with trained
## bare hands draws only what they know better than their fists.
func _own_weapon_in_hand(skill_type: StringName) -> bool:
	var state: CharacterState = _player.state
	if CombatPowerRules.knows_held_weapon_better(state, skill_type):
		return true
	if not state.equipment.is_primary_hand_empty():
		return false
	var trained: bool = CombatPowerRules.trained_bare_hands(state)
	var own: Array[StringName] = []
	var worth: Dictionary[StringName, Vector2i] = {}
	for item_id: StringName in _map.inventory_state().direct_children(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, _player.character_id)):
		var item: ItemInstance = _map.item_instance_index().resolve(item_id)
		var content: ItemContentDefinition = null if item == null else GameContent.catalog().item(item.item_definition_id)
		if content == null or content.category != ItemContentDefinition.CATEGORY_WEAPON or content.stack_definition() != null:
			continue
		var kind: StringName = content.weapon_skill_type
		if CombatPowerRules.knows_better(state, kind, skill_type) and not (trained and not CombatPowerRules.knows_better(state, kind, SkillIds.UNARMED)):
			own.append(item_id)
			worth[item_id] = Vector2i(state.skills.effective_level(kind), content.weapon_damage)
	own.sort_custom(func(a: StringName, b: StringName) -> bool: return worth[a] > worth[b])
	return own.any(func(item_id: StringName) -> bool: return _wield_given(item_id))


## An inquiry answer's `takes` (东方神教 B, DECISIONS「收走」): as an act's `take`.
func take_from_player(definition_id: StringName) -> void:
	_take_from_player(definition_id)


## `take` (第十章 C, DECISIONS「拿走」): destruct(present(id, me)), one the player carries
## directly of that definition; none carried, nothing (the act's branch asked for it).
## `amount` 文 out of the player's purse, change made (MoneyPaymentService, as a shop's till);
## false when they have not got it, and nothing is taken.
func pay(amount: int) -> bool:
	if not _map.player_can_afford(amount):
		return false
	var context := MoneyInventoryContext.new(
		ItemLifecycleOwnerContext.new(_player.character_id, _player.state.equipment, _player.armor),
		_map.inventory_state(), _map.stack_collection(), _map.item_instance_index(),
	)
	var paid: bool = MoneyPaymentService.pay_making_change(context, _map.item_id_allocator(), PAY_CHANGE_CARRY, amount)
	if paid and _map.hud() != null and _map.hud().inventory_is_open() and _map.session != null:
		_map.hud().show_inventory(_map.session.player_inventory_rows())
	return paid


func _take_from_player(definition_id: StringName) -> void:
	var carried := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, _player.character_id)
	for item_id: StringName in _map.inventory_state().direct_children(carried):
		var item: ItemInstance = _map.item_instance_index().resolve(item_id)
		if item == null or item.item_definition_id != definition_id:
			continue
		# What was in it (silver in the 杀手令牌) stays the player's, who is told so.
		var told: Array[String] = []
		if not ItemHandlingService.empty_into_hands(_map.floor_items.item_authorities(), item_id, told) or not _map.floor_items.use_up_one(item_id, ItemLifecycleOwnerContext.new(_player.character_id, _player.state.equipment, _player.armor)):
			push_error("could not take %s from the player" % definition_id)
		elif _map.hud() != null:
			_map.hud().append_log_lines(told)
			if _map.hud().inventory_is_open() and _map.session != null:
				_map.hud().show_inventory(_map.session.player_inventory_rows())
		return


## The nameplates are read from the top. A victory changes the order only on handing in the slip.
func _standings(state: CharacterState, enter: bool) -> Array[String]:
	var catalog: ContentCatalog = GameContent.catalog()
	var ladder: SparLadder = catalog.ladder
	var pages: Array[String] = []
	var current: SparLadder.Rung = ladder.current(state)
	if enter:
		var previous: SparLadder.Rung = current
		current = ladder.enter(state)
		if previous != current:
			pages.append(tr("书办验过胜帖，把你的名牌往上挪了一格。"))
			if not previous.title.is_empty():
				pages.append(tr("你挣得了「{title}」。想换称谓时，可在榜前挑选。").format({"title": tr(previous.title)}))
		if _map.session != null:
			WorldStoryPresence.stage(_map.session, _map)
	else:
		var names: Array[String] = []
		for rung: SparLadder.Rung in ladder.rungs:
			if current == rung:
				names.push_front(_player.facts.display_name)
			names.push_front(tr(catalog.npc(rung.opponents[0]).display_name))
		if current == null:
			names.push_front(_player.facts.display_name)
		pages.append(tr("较技榜 · 自上而下") + "\n" + " · ".join(names))
	if current == null:
		pages.append(tr("九帖尽销。你的名牌挂在最高处。"))
	elif state.marks.has(current.victory()):
		pages.append(tr("胜帖在手。选「领帖或交帖」便可升榜。"))
	else:
		var name: String = tr(catalog.npc(current.opponents[0]).display_name)
		pages.append(ShownText.of(tr("本轮对手：{npc}").format({"npc": name})) + "\n" + tr(current.hint))
		if state.marks.has(current.invitation()):
			pages.append(tr("帖子在你手中。找本人切磋，胜了回来交帖。"))
		else:
			pages.append(tr("先在榜前领帖，切磋才算数。"))
	return pages
