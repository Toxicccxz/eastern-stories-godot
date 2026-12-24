extends RefCounted

## 现代基线 A (DECISIONS「存档位」「自动存档」「减轻死亡」): the slots through the shell: three
## to save in and the autosave's, never mixed; the list that reads files lightly; a Load in play
## that replaces the world or leaves it as it was; the autosave at its
## moments, skipped when it cannot, on its own thread; and the death card's way back to it.
const MemoryFiles = preload("res://tests/application/application_shell_test.gd").MemoryFiles
const SHELL = preload("res://scenes/application/application_shell.tscn")
const SouthRoad = preload("res://tests/runtime/snow_south_road_test.gd")
const SLOT_1: StringName = &"slot-1"
const SLOT_2: StringName = &"slot-2"
const SLOT_3: StringName = &"slot-3"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_newest()
	_summary_of_bad_text()
	_slot_ids()
	_refusals_say_why()
	await _slots_stay_apart(tree)
	await _load_in_play(tree)
	await _saves_from_two_paces(tree)
	await _failed_row_leaves_the_menu_as_it_was(tree)
	TestDeath.use()
	await _autosave_moments(tree)
	await _autosave_rolls(tree)
	await _kept_save(tree)
	await _failed_saves_are_told(tree)
	await _death_card_goes_back(tree)
	await _death_save(tree)
	await _broken_autosave_keeps_the_card(tree)
	TestDeath.restore()
	await _no_autosave_when_off(tree)
	return {"assertions": _count, "failures": _failures}


func _newest() -> void:
	var older := GameSaveSlotSummary.new(SLOT_1, GameSaveSlotSummary.State.READY)
	older.saved_at_utc = "2026-10-31T10:00:00Z"
	var newer := GameSaveSlotSummary.new(GameSaveSnapshot.AUTO_SLOT_ID, GameSaveSlotSummary.State.READY)
	newer.saved_at_utc = "2026-10-31T11:00:00Z"
	var broken := GameSaveSlotSummary.new(SLOT_2, GameSaveSlotSummary.State.UNREADABLE)
	var empty := GameSaveSlotSummary.new(SLOT_3)
	_check(GameSaveSlotSummary.newest([older, broken, empty, newer], SLOT_1) == GameSaveSnapshot.AUTO_SLOT_ID, "继续 reads the newest, the autosave among them")
	_check(GameSaveSlotSummary.newest([empty, broken], SLOT_1) == SLOT_2, "with none whole, the one that holds something")
	_check(GameSaveSlotSummary.newest([empty, GameSaveSlotSummary.new(SLOT_2, GameSaveSlotSummary.State.EMPTY, true)], SLOT_1) == SLOT_2, "a slot with only a .bak counts as holding something")
	_check(GameSaveSlotSummary.newest([empty], SLOT_1) == SLOT_1, "with nothing, the fallback")


func _summary_of_bad_text() -> void:
	_check(GameSaveSlotSummary.of_text(SLOT_1, "not json", true, false).state == GameSaveSlotSummary.State.UNREADABLE, "not JSON: unreadable")
	_check(GameSaveSlotSummary.of_text(SLOT_1, "[]", true, false).state == GameSaveSlotSummary.State.UNREADABLE, "not an object: unreadable")
	_check(GameSaveSlotSummary.of_text(SLOT_1, "{\"metadata\": {\"format_id\": \"other\"}, \"player\": {}}", true, false).state == GameSaveSlotSummary.State.UNREADABLE, "another format: unreadable")
	var old: String = JSON.stringify({"metadata": {"format_id": GameSaveSnapshot.FORMAT_ID, "schema_version": GameSaveSnapshot.CURRENT_SCHEMA_VERSION - 1}, "player": {}, "world_content_revision": WorldContentRevision.serialized(WorldContentRevision.CURRENT_PUBLIC)})
	_check(GameSaveSlotSummary.of_text(SLOT_1, old, true, false).state == GameSaveSlotSummary.State.UNSUPPORTED, "an older schema: unsupported")
	var world: String = JSON.stringify({"metadata": {"format_id": GameSaveSnapshot.FORMAT_ID, "schema_version": GameSaveSnapshot.CURRENT_SCHEMA_VERSION}, "player": {}, "world_content_revision": WorldContentRevision.serialized(WorldContentRevision.Value.SOURCE_ENTRY_V1)})
	_check(GameSaveSlotSummary.of_text(SLOT_1, world, true, false).state == GameSaveSlotSummary.State.UNSUPPORTED, "an older world: unsupported")
	_check(GameSaveSlotSummary.of_text(SLOT_1, "{\"metadata\": {\"format_id\": 7}, \"player\": {}}", true, false).state == GameSaveSlotSummary.State.UNREADABLE, "a format of the wrong type: unreadable, no error")
	var typed: String = JSON.stringify({"metadata": {"format_id": GameSaveSnapshot.FORMAT_ID, "schema_version": "4"}, "player": {}, "world_content_revision": WorldContentRevision.serialized(WorldContentRevision.CURRENT_PUBLIC)})
	_check(GameSaveSlotSummary.of_text(SLOT_1, typed, true, false).state == GameSaveSlotSummary.State.UNSUPPORTED, "a schema of the wrong type: unsupported, no error")
	var ghost: String = JSON.stringify({"metadata": {"format_id": GameSaveSnapshot.FORMAT_ID, "schema_version": GameSaveSnapshot.CURRENT_SCHEMA_VERSION}, "player": {"identity": {}, "world_location": {}, "character": {"ghost": "yes"}}, "world_content_revision": WorldContentRevision.serialized(WorldContentRevision.CURRENT_PUBLIC)})
	_check(not GameSaveSlotSummary.of_text(SLOT_1, ghost, true, false).ghost, "a ghost mark of the wrong type: no error")


func _slot_ids() -> void:
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-ids")
	_check(profile.canonical_path().ends_with("/slot-1-v1.json") and profile.for_slot(GameSaveSnapshot.AUTO_SLOT_ID).canonical_path().ends_with("/auto-v1.json"), "each slot has its own file")
	_check(profile.for_slot(SLOT_3).backup_path().ends_with("/slot-3-v1.json.bak") and profile.for_slot(SLOT_3).temp_path().ends_with("/slot-3-v1.json.tmp"), "and its own .bak and .tmp")
	_check(not profile.for_slot(&"slot-4").is_valid() and not profile.for_slot(GameSaveSnapshot.LEGACY_SLOT_ID).is_valid(), "no slot beyond the game's; the old one is not written")
	_check(GameSaveStorageProfile.release().canonical_path() == "user://save-data/release/slot-1-v1.json", "release keeps its folder")
	_check(GameSaveSnapshot.is_slot_id(GameSaveSnapshot.KEEP_SLOT_ID) and profile.for_slot(GameSaveSnapshot.KEEP_SLOT_ID).canonical_path().ends_with("/keep-v1.json") and ApplicationSlotText.slot_name(GameSaveSnapshot.KEEP_SLOT_ID) == "决战前", "the 决战前 slot: a file of its own, its name")


## 存档 opens the list; three rows to save in, the autosave's greyed; an empty one saves at once,
## a used one asks, and 取消 is back on the list. Each file holds only its own.
func _slots_stay_apart(tree: SceneTree) -> void:
	var files: MemoryFiles = MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-apart")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	_check(shell.load_button.disabled, "with no saves 读取存档 is off")
	await _new_game(tree, shell)
	var session: WorldSessionController = shell.runtime_host().current_session()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	_check(shell.request_pause() and shell.request_save_slots(), "系统's 存档 opens the list")
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.SLOT_LIST and shell.slot_panel.visible and tree.paused, "over the paused world")
	var buttons: Array[Button] = shell.slot_panel.buttons()
	_check(buttons.size() == 4 and buttons[3].disabled and not buttons[0].disabled, "three to save in; the autosave's row only shows")
	_check(buttons[0].text == "手动存档 1（空）", "an empty row says so: " + buttons[0].text)
	await tree.process_frame
	_check(tree.root.gui_get_focus_owner() == buttons[0], "keys and pad start on the first row")
	_check(shell.choose_slot_row(1), "an empty slot saves at once")
	await _frames(tree)
	_check(shell.last_result() != null and shell.last_result().succeeded(), "saved: %s" % shell.last_result())
	_check(files.files.has(profile.for_slot(SLOT_2).canonical_path()) and not files.files.has(profile.for_slot(SLOT_1).canonical_path()), "slot 2's file, and only it")
	shell.dismiss_current_result()
	player.state.progression.combat_experience = 777
	_check(shell.request_save_slots(), "the list again")
	await tree.process_frame
	var used: String = shell.slot_panel.buttons()[1].text
	_check(used.contains("手动存档 2") and used.contains("凌雪") and used.contains("雪亭镇"), "a used row says who and where: " + used)
	_check(shell.choose_slot_row(2), "slot 3 saves too")
	await _frames(tree)
	shell.dismiss_current_result()
	player.state.progression.combat_experience = 888
	_check(shell.request_save_slots() and shell.choose_slot_row(1), "a used slot")
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.RESULT and shell.result_prompt.is_asking() and shell.result_label.text.contains("覆盖") and shell.result_prompt.detail.text.contains("凌雪"), "asks, naming what it replaces")
	await tree.process_frame
	_check(tree.root.gui_get_focus_owner() == shell.cancel_button, "the question starts on 取消")
	_check(shell.dismiss_current_result() and shell.shell_state().mode() == ApplicationShellState.Mode.SLOT_LIST, "取消: back on the list")
	_check(_exp(files, profile, SLOT_2) == 0, "and nothing was written")
	_check(shell.choose_slot_row(1) and shell.confirm_current_result(), "覆盖")
	await _frames(tree)
	_check(_exp(files, profile, SLOT_2) == 888 and _exp(files, profile, SLOT_3) == 777, "each slot holds its own save")
	_check(files.files.has(profile.for_slot(SLOT_2).backup_path()), "slot 2 keeps its .bak")
	_check(not files.files.has(profile.for_slot(SLOT_3).backup_path()), "slot 3 has none yet")
	shell.dismiss_current_result()
	_check(shell.request_save_slots() and shell.cancel_slots() and shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED, "返回: the pause")
	shell.free()
	await _frames(tree)
	# The menu of a fresh start: the newest slot is selected, the broken one is named on its row.
	files.files[profile.for_slot(SLOT_1).canonical_path()] = "broken".to_utf8_buffer()
	shell = await _shell(tree, files, profile)
	_check(not shell.load_button.disabled, "with saves 读取存档 is on")
	_check(shell.continue_enabled() and shell.runtime_host().selected_slot() in [SLOT_2, SLOT_3], "继续 stands on a whole save: %s" % shell.runtime_host().selected_slot())
	_check(shell.request_load_slots(), "读取存档 opens the list")
	_check(shell.slot_panel.buttons()[0].text.contains("无法读取") and not shell.slot_panel.buttons()[0].disabled, "the broken row says so and can be looked into")
	_check(shell.slot_panel.buttons()[3].disabled, "the empty autosave row cannot be picked")
	_check(shell.choose_slot_row(0), "picking it")
	await _frames(tree)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.MAIN_MENU and not shell.continue_enabled() and shell.runtime_host().selected_slot() == SLOT_1, "the main menu says what is wrong with it")
	_check(shell.request_load_slots() and shell.choose_slot_row(2), "slot 3 from the list")
	await _frames(tree)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and shell.runtime_host().current_session().player_runtime().state.progression.combat_experience == 777, "starts the journey from it")
	shell.free()
	await _frames(tree)


## 读档 in play: asks, replaces the world, one Session in the slot, the old one gone.
func _load_in_play(tree: SceneTree) -> void:
	var files: MemoryFiles = MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-load")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	var first: WorldSessionController = shell.runtime_host().current_session()
	first.player_runtime().state.progression.combat_experience = 500
	_check(shell.request_pause() and shell.request_save_slots() and shell.choose_slot_row(0), "saved in slot 1")
	await _frames(tree)
	shell.dismiss_current_result()
	first.player_runtime().state.progression.combat_experience = 900
	_check(shell.request_load_slots(), "系统's 读档 opens the list")
	_check(not shell.slot_panel.buttons()[0].disabled and shell.slot_panel.buttons()[1].disabled, "a used slot can be picked, an empty one not")
	_check(shell.choose_slot_row(0) and shell.result_prompt.is_asking() and shell.result_label.text.contains("丢失"), "asks: what is unsaved is lost")
	_check(shell.dismiss_current_result() and shell.shell_state().mode() == ApplicationShellState.Mode.SLOT_LIST, "取消: back on the list")
	_check(shell.cancel_slots(), "out of the list")
	_check(shell.request_load_slots() and shell.choose_slot_row(0) and shell.confirm_current_result(), "读取")
	await _frames(tree)
	var second: WorldSessionController = shell.runtime_host().current_session()
	_check(second != first and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and not tree.paused, "a new Session, playing")
	_check(second.player_runtime().state.progression.combat_experience == 500, "as saved")
	_check(not is_instance_valid(first) or first.get_parent() == null, "the old one out of the slot")
	_check(shell.runtime_host().session_invariant_holds() and shell.runtime_host().session_slot.get_child_count() == 1, "one Session stands")
	# A bad file changes nothing.
	files.files[profile.canonical_path()] = "broken".to_utf8_buffer()
	_check(shell.request_pause() and shell.request_load_slots(), "the list")
	_check(shell.slot_panel.buttons()[0].disabled, "from play a broken save cannot be picked")
	_check(shell.cancel_slots(), "out of the list")
	shell.free()
	await _frames(tree)


## 取消经典模式 (DECISIONS「取消经典模式」): a save from the time of two paces. One that was 现代
## reads on; one that was 经典 is named on its row, cannot be continued, and stays on disk.
func _saves_from_two_paces(tree: SceneTree) -> void:
	var own: PacingDefinition = GameContent.catalog().pacing()
	var files: MemoryFiles = MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-paces")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	_check(shell.request_pause() and shell.request_save_slots() and shell.choose_slot_row(0), "a save in slot 1")
	await _frames(tree)
	shell.free()
	await _frames(tree)
	var path: String = profile.for_slot(SLOT_1).canonical_path()
	var written: String = files.files[path].get_string_from_utf8()
	var at: int = written.find("\"character\": {", written.find("\"player\""))
	_check(at >= 0 and not written.contains("\"pace\""), "a save writes no pace")
	at += "\"character\": {".length()
	files.files[path] = (written.substr(0, at) + "\"pace\": \"modern\"," + written.substr(at)).to_utf8_buffer()
	shell = await _shell(tree, files, profile)
	_check(shell.continue_enabled() and shell.request_load_slots() and shell.choose_slot_row(0), "an older 现代 save is picked from the list")
	await _frames(tree, 12)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and GameContent.catalog().pacing() == own, "and played on, on the catalog's own pacing")
	shell.free()
	await _frames(tree)
	var classic: PackedByteArray = (written.substr(0, at) + "\"pace\": \"classic\"," + written.substr(at)).to_utf8_buffer()
	files.files[path] = classic
	shell = await _shell(tree, files, profile)
	_check(not shell.continue_enabled(), "an older 经典 save cannot be continued")
	_check(shell.request_load_slots() and shell.slot_panel.buttons()[0].text.contains("来自不兼容的版本"), "its row says it is from another version: " + shell.slot_panel.buttons()[0].text)
	_check(shell.choose_slot_row(0), "picking it")
	await _frames(tree)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.MAIN_MENU and not shell.continue_enabled() and shell.status_text().contains("不兼容"), "the main menu says to start a new game: " + shell.status_text())
	_check(files.files[path] == classic, "and the file is left as it was")
	shell.free()
	await _frames(tree)


## A row that looks whole and does not load: told, and 继续 and 恢复 still mean the slot the
## menu spoke of.
func _failed_row_leaves_the_menu_as_it_was(tree: SceneTree) -> void:
	var files: MemoryFiles = MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-row")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	shell.runtime_host().current_session().player_runtime().state.progression.combat_experience = 444
	_check(shell.request_pause() and shell.request_save_slots() and shell.choose_slot_row(1), "slot 2")
	await _frames(tree)
	shell.free()
	await _frames(tree)
	# Whole as JSON, wrong as a save, and older than slot 2.
	var text: String = files.files[profile.for_slot(SLOT_2).canonical_path()].get_string_from_utf8()
	files.files[profile.for_slot(SLOT_1).canonical_path()] = text.replace("\"day_seconds\"", "\"day_second\"").replace("\"saved_at_utc\": \"2", "\"saved_at_utc\": \"1").to_utf8_buffer()
	shell = await _shell(tree, files, profile)
	_check(shell.continue_enabled() and shell.runtime_host().selected_slot() == SLOT_2, "继续 stands on slot 2")
	_check(shell.request_load_slots() and not shell.slot_panel.buttons()[0].disabled and shell.choose_slot_row(0), "slot 1 from the list")
	await _frames(tree)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.RESULT and shell.runtime_host().current_session() == null, "it does not load, and says so")
	_check(shell.dismiss_current_result() and shell.continue_enabled(), "the menu again")
	_check(shell.request_continue_from_menu(), "继续")
	await _frames(tree)
	var session: WorldSessionController = shell.runtime_host().current_session()
	_check(session != null and session.player_runtime().state.progression.combat_experience == 444, "reads slot 2, not the row that failed")
	shell.free()
	await _frames(tree)


## Save's refusals for where the player stands and for what an NPC is still making say so; a
## Continue refused for the protagonist's saved spot says the map changed (全项目审查第四批).
func _refusals_say_why() -> void:
	var save: int = ApplicationOperationResult.Operation.SAVE
	for case: Array in [
		[OldPineSaveEligibilityResult.Outcome.PLAYER_POSITION, &"save.blocked.position", "这里不能存档，挪一步再试。"],
		[OldPineSaveEligibilityResult.Outcome.NPC_WORKING, &"save.blocked.npc_working", "有人正在替你做的事还没完，等一会儿再存档。"],
		[OldPineSaveEligibilityResult.Outcome.GHOST, &"save.blocked.ghost", "做鬼的时候不自动存档。想留住现在，先取消，到「系统」里手动存一份。"],
	]:
		var blocked := OldPineRuntimeSaveLoadResult.failure(OldPineRuntimeSaveLoadResult.Outcome.SAVE_BLOCKED)
		blocked.eligibility = OldPineSaveEligibilityResult.block(case[0])
		var mapped: ApplicationOperationResult = ApplicationProductResultMapper.runtime_result(save, blocked)
		_check(mapped.message_key() == case[1] and ApplicationMessageCatalog.text_for(mapped.message_key()) == case[2], "a refused Save says %s" % case[2])
	# Refused by the disk, or too large to be a save at all: the second is no fault of the disk's.
	var unwritten := OldPineRuntimeSaveLoadResult.failure(OldPineRuntimeSaveLoadResult.Outcome.REPOSITORY_FAILED)
	unwritten.repository = GameSaveResult.failure(GameSaveResult.Outcome.WRITE_FAILED, "x")
	var disk: StringName = ApplicationProductResultMapper.runtime_result(save, unwritten).message_key()
	unwritten.repository = GameSaveResult.failure(GameSaveResult.Outcome.FILE_TOO_LARGE, "encoded_save", "70000000 bytes, at most 67108864")
	var large: StringName = ApplicationProductResultMapper.runtime_result(save, unwritten).message_key()
	unwritten.repository = GameSaveResult.failure(GameSaveResult.Outcome.INVALID_FINITE_NUMBER, "npcs[0].x")
	var odd: StringName = ApplicationProductResultMapper.runtime_result(save, unwritten).message_key()
	_check(disk == &"save.write_failure" and large == &"save.capture_failure" and odd == large, "a save the disk refuses says %s, one too large %s, one no file can hold %s" % [disk, large, odd])
	var restore := OldPineRuntimeSaveLoadResult.failure(OldPineRuntimeSaveLoadResult.Outcome.RESTORE_FAILED)
	restore.restore = OldPineWorldRestoreResult.failure(OldPineWorldRestoreResult.Outcome.INVALID_PHYSICAL_POSITION, "candidate.initialize")
	var load: int = ApplicationOperationResult.Operation.CONTINUE
	_check(ApplicationProductResultMapper.runtime_result(load, restore).message_key() == &"continue.map_changed", "the protagonist's saved spot gone: the map changed since the save")
	restore.restore = OldPineWorldRestoreResult.failure(OldPineWorldRestoreResult.Outcome.CHARACTER_RESTORE_FAILED, "x")
	_check(ApplicationProductResultMapper.runtime_result(load, restore).message_key() == &"continue.restore_failure", "anything else: 存档无法恢复")


## A landed map change saves; the interval holds the next; a scene, a ghost or a fight skips it,
## and it is not made up later. Reads the world only.
func _autosave_moments(tree: SceneTree) -> void:
	var files: MemoryFiles = MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-auto")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	var host: OldPineGameRuntimeHost = shell.runtime_host()
	var session: WorldSessionController = host.current_session()
	var auto_path: String = profile.for_slot(GameSaveSnapshot.AUTO_SLOT_ID).canonical_path()
	_check(not files.files.has(auto_path), "no autosave before a moment")
	var combat: RandomStreamSnapshot = session.combat_random_source().capture_random_state()
	var npc: RandomStreamSnapshot = session.npc_random_source().capture_random_state()
	var world: RandomStreamSnapshot = session.world_interaction_random_source().capture_random_state()
	var zone: ZoneDefinition = GameContent.catalog().zone(&"snow.square")
	_check(session.handoff_to(&"snow.outdoor", &"snow.square", zone.combat_location_id, &"snow.square.inn_entry").succeeded(), "out onto the square")
	await tree.process_frame
	# On a busy machine the worker may be done, and collected, before this frame comes round.
	_check(host.autosave().running() or files.files.has(auto_path), "the map change sets it off, on the first frame after")
	_check(_same(combat, session.combat_random_source().capture_random_state()) and _same(npc, session.npc_random_source().capture_random_state()) and _same(world, session.world_interaction_random_source().capture_random_state()), "it draws from none of the streams")
	await _autosaved(tree, host)
	_check(files.files.has(auto_path), "auto-v1.json")
	var repository: GameSaveRepository = SourceEntrySaveRepository.new(profile.for_slot(GameSaveSnapshot.AUTO_SLOT_ID), files)
	var saved: GameSaveResult = repository.load()
	_check(saved.succeeded() and saved.snapshot.metadata.slot_id == GameSaveSnapshot.AUTO_SLOT_ID and saved.snapshot.player.world_location.zone_id == &"snow.square", "a whole save of the square, in the auto slot")
	await _frames(tree)
	# Not the latest line, and maybe still waiting its turn: on a slow machine someone on the
	# square may walk off after it.
	var toasts: MessageToasts = session.shared_ui().toasts()
	var told: Array[String] = toasts.shown_texts()
	for waiting: MessageToasts.Entry in toasts._waiting:
		told.append(waiting.text)
	_check(told.has("已自动存档"), "the line is told: %s" % [told])
	var written: PackedByteArray = files.files[auto_path]
	_check(session.handoff_to(&"snow.inn", &"snow.inn.main_floor", GameContent.catalog().zone(&"snow.inn.main_floor").combat_location_id, &"snow.inn.entry_from_square").outcome in [OldPineMapHandoffResult.Outcome.COMPLETED, OldPineMapHandoffResult.Outcome.DESTINATION_MARKER_MISSING], "back or not, the interval holds")
	await _frames(tree)
	_check(files.files[auto_path] == written and not host.autosave().running(), "within 180 s nothing is written")
	var later: int = Time.get_ticks_msec() + 181_000
	var autosave: GameAutosave = host.autosave()
	_check(autosave.due(session, later), "after it, the next moment saves")
	session.hold_scene(true)
	_check(not autosave.due(session, later), "not while a scene plays (Save's own check)")
	session.hold_scene(false)
	session.player_runtime().state.ghost = true
	_check(OldPineSaveEligibility.inspect(session).allowed() and not autosave.due(session, later), "a ghost may Save but never autosaves")
	_check(not autosave.begin(session, later) and not autosave.running() and not autosave.waiting(), "the moment passes")
	session.player_runtime().state.ghost = false
	# 全项目审查第四批: where the player stands is no place a save can put them back (a doorway:
	# door state is not saved): Save says so, the autosave's moment waits, quietly, for the next.
	var body: WorldCharacterBody2D = session.active_map().runtime_player_body()
	var stood: Vector2 = body.global_position
	body.global_position = Vector2(-5000, -5000) # TEST-ONLY: a spot no zone of the map holds
	var refused: OldPineSaveEligibilityResult = OldPineSaveEligibility.inspect(session)
	_check(refused.outcome == OldPineSaveEligibilityResult.Outcome.PLAYER_POSITION, "Save is refused for where the player stands: %d" % refused.outcome)
	_check(not autosave.begin(session, later) and autosave.waiting() and not autosave.running(), "the autosave's moment waits")
	_check(autosave.take_finished() == null, "and nothing is told: no 自动存档失败")
	_check(not autosave.begin(session, later + 1200) and autosave.waiting(), "the next moment, still standing there: still waiting")
	body.global_position = stood
	# Not tried while the player walks (save_waiting_test, through the host): the next moment.
	_check(autosave.begin(session, later + 2400) and autosave.running() and not autosave.waiting(), "a step away, the next moment saves")
	await _autosaved(tree, host)
	await _frames(tree)
	var said: Array[String] = session.shared_ui().toasts().shown_texts()
	for queued: MessageToasts.Entry in session.shared_ui().toasts()._waiting:
		said.append(queued.text)
	_check(not said.any(func(text: String) -> bool: return text.begins_with("自动存档失败")), "no failure was told: %s" % [said])
	var moment: Signal = session.autosave_moment
	var fired: Array[int] = [0]
	moment.connect(func() -> void: fired[0] += 1)
	session._fight_shown = true
	session._note_fight_over()
	_check(fired[0] == 1, "a fight over is a moment, once")
	session._note_fight_over()
	_check(fired[0] == 1, "and not again")
	await _frames(tree)
	shell.free()
	await _frames(tree)


## The autosave rolls: the one before stays as the .bak, and the list offers it.
func _autosave_rolls(tree: SceneTree) -> void:
	var files: MemoryFiles = MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-roll")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	var host: OldPineGameRuntimeHost = shell.runtime_host()
	var session: WorldSessionController = host.current_session()
	session.player_runtime().state.progression.combat_experience = 100
	_check(host.autosave().begin(session), "first")
	await _autosaved(tree, host)
	session.player_runtime().state.progression.combat_experience = 200
	_check(host.autosave().begin(session, Time.get_ticks_msec() + 200_000), "second, past the interval")
	await _autosaved(tree, host)
	_check(_exp(files, profile, GameSaveSnapshot.AUTO_SLOT_ID) == 200, "the slot holds the last")
	var auto: GameSaveStorageProfile = profile.for_slot(GameSaveSnapshot.AUTO_SLOT_ID)
	_check(GameSaveJsonCodec.decode(files.files[auto.backup_path()].get_string_from_utf8()).snapshot.player.character.progression.combat_experience == 100, "its .bak the one before")
	_check(shell.request_pause() and shell.request_load_slots(), "the list")
	var buttons: Array[Button] = shell.slot_panel.buttons()
	_check(buttons.size() == 5 and buttons[4].text.contains("上一份自动存档"), "offers 上一份自动存档")
	_check(shell.choose_slot_row(4) and shell.confirm_current_result(), "读取 it")
	await _frames(tree)
	var back: WorldSessionController = host.current_session()
	_check(back != session and back.player_runtime().state.progression.combat_experience == 100, "the one before")
	shell.free()
	await _frames(tree)


## The 决战前 save (终章 A; DECISIONS「决战前存档」): no row until something is in it; an act's
## keep_save writes it now (whatever the autosave's interval), on its own slot, and says so; the list to
## load shows it after the autosave, the list to save in never.
func _kept_save(tree: SceneTree) -> void:
	var files: MemoryFiles = MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-kept")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	var host: OldPineGameRuntimeHost = shell.runtime_host()
	var session: WorldSessionController = host.current_session()
	var kept_path: String = profile.for_slot(GameSaveSnapshot.KEEP_SLOT_ID).canonical_path()
	_check(host.read_slots().size() == 4 and not files.files.has(kept_path), "no 决战前 row before one is kept")
	_check(host.autosave().begin(session), "an autosave just now: its interval runs")
	await _autosaved(tree, host)
	session.request_kept_save()
	var frames: int = 0
	while host.kept_save().running() and frames < 5000:
		frames += 1
		await tree.process_frame
	await _frames(tree)
	_check(files.files.has(kept_path), "keep-v1.json written at once, the autosave's interval notwithstanding")
	var saved: GameSaveResult = SourceEntrySaveRepository.new(profile.for_slot(GameSaveSnapshot.KEEP_SLOT_ID), files).load()
	_check(saved.succeeded() and saved.snapshot.metadata.slot_id == GameSaveSnapshot.KEEP_SLOT_ID, "a whole save in the 决战前 slot")
	var toasts: MessageToasts = session.shared_ui().toasts()
	var told: Array[String] = toasts.shown_texts()
	for waiting: MessageToasts.Entry in toasts._waiting:
		told.append(waiting.text)
	_check(told.has("已存下「决战前」存档"), "the line is told: %s" % [told])
	var rows: Array[GameSaveSlotSummary] = host.read_slots()
	_check(rows.size() == 5 and rows[4].slot_id == GameSaveSnapshot.KEEP_SLOT_ID and rows[4].state == GameSaveSlotSummary.State.READY, "the load list: the 决战前 row after the autosave's")
	shell.free()
	await _frames(tree)


## A disk that takes no more.
class FullDisk extends MemoryFiles:
	var full: bool = false

	func write_bytes(path: String, bytes: PackedByteArray) -> int:
		return ERR_FILE_CANT_WRITE if full else super.write_bytes(path, bytes)


## The three saves the game makes by itself, each refused by the disk (DECISIONS「存档没成要说清楚」): each
## says it was not kept and, under it, what to look at — as toasts and in 消息. One the journey stopped
## says only the first and sends nobody to look at the disk. Where a toast would run out unread (under the
## menu, a scene, a panel, a map going up, the death card) or be cleared before its turn, it waits (during a
## fight: close_window_test).
func _failed_saves_are_told(tree: SceneTree) -> void:
	const DISK: String = "存档写不进磁盘。看看磁盘还有没有空间，存档文件是不是正被别的程序占着。"
	const AUTO: String = "自动存档失败，原因已记入日志"
	var files := FullDisk.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-failed")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	var host: OldPineGameRuntimeHost = shell.runtime_host()
	var session: WorldSessionController = host.current_session()
	# TEST-ONLY: nobody chats or wanders. The world runs on while a save is written: on a slow machine long
	# enough for 旅客往东离开。 to come into 消息 before what is told of the save.
	session.configure_npc_ambience_random_source(SouthRoad.Still.new())
	var later: Array[int] = [Time.get_ticks_msec()]
	var autosaves: Callable = func() -> bool:
		later[0] += 200_000
		return host.autosave().begin(session, later[0])
	_check(autosaves.call(), "one that is written first, for the 死前存档 to copy")
	await _autosaved(tree, host)
	files.full = true
	for case: Array in [
		[AUTO, autosaves, host.autosave()],
		["「决战前」存档没能存下，原因已记入日志", func() -> bool: session.request_kept_save(); return true, host.kept_save()],
		["「死前存档」没能存下", func() -> bool: return host.death_save().begin(session, &"a corpse"), host.death_save()],
	]:
		session.shared_ui().message_log.clear()
		session.shared_ui().toasts().clear()
		_check(case[1].call(), "%s: set off" % case[0])
		for frame: int in 5000:
			if not case[2].running():
				break
			await tree.process_frame
		await tree.process_frame
		var says: Array[String] = [case[0], DISK]
		_check(session.shared_ui().log_lines() == says and _toasted(session) == says, "told, and what to look at: %s; as toasts %s" % [session.shared_ui().log_lines(), _toasted(session)])
	files.full = false
	session.shared_ui().message_log.clear()
	session.shared_ui().toasts().clear()
	host.autosave()._saved = GameSaveResult.failure(GameSaveResult.Outcome.INVALID_SNAPSHOT, "npcs[0]", "TEST-ONLY")
	await _frames(tree, 2)
	var only: Array[String] = [AUTO]
	_check(session.shared_ui().log_lines() == only, "stopped by the journey: nothing of the disk (%s)" % [session.shared_ui().log_lines()])

	# With something over the toasts.
	var ui: SharedGameplayUI = session.shared_ui()
	var both: Array[String] = [AUTO, DISK]
	var panel := Label.new()
	ui.add_child(panel)
	panel.hide()
	var page := Label.new()
	for over: Array in [
		["the open menu", func() -> void: ui.open_menu(), func() -> void: ui.close_menu()],
		["a scene's black bars", func() -> void: ui.scene_cover(1.0), func() -> void: ui.scene_cover(0.0)],
		["a conversation", func() -> void: ui.dialogue_box.host("店小二", page), func() -> void: ui.dialogue_box.close()],
		["a panel with its own lines", func() -> void: ui.message_log.open_panel_with_lines("店", panel), func() -> void: ui._presentation_layout.close_panel()],
		["a map going up", session.hold_presentation.bind(WorldSessionController.WORLD_BUILD_HOLD, true), session.hold_presentation.bind(WorldSessionController.WORLD_BUILD_HOLD, false)],
	]:
		ui.message_log.clear()
		ui.toasts().clear()
		over[1].call()
		host.autosave()._saved = GameSaveResult.failure(GameSaveResult.Outcome.WRITE_FAILED, "x", "TEST-ONLY")
		await _frames(tree, 4)
		_check(host.autosave().take_finished() == null and _of_a_save(session).is_empty() and _toasted(session).is_empty(), "%s over them: not said yet (%s)" % [over[0], ui.log_lines()])
		over[2].call()
		await _frames(tree, 2)
		_check(_of_a_save(session) == both and _toasted(session) == both, "%s gone: said (%s)" % [over[0], ui.log_lines()])
	page.free()

	# Behind others that wait their turn: a fight beginning now would take it away with them.
	ui.message_log.clear()
	ui.toasts().clear()
	ui.append_log_lines(["甲", "乙", "丙", "丁"])
	host.autosave()._saved = GameSaveResult.failure(GameSaveResult.Outcome.WRITE_FAILED, "x", "TEST-ONLY")
	await _frames(tree, 4)
	_check(host.autosave().take_finished() == null and ui.toasts().has_waiting() and _of_a_save(session).is_empty(), "others wait their turn: not said yet (%s)" % [_toasted(session)])
	for frame: int in 600:
		if not _of_a_save(session).is_empty():
			break
		await tree.process_frame
	_check(_of_a_save(session) == both and both.all(func(line: String) -> bool: return _toasted(session).has(line)), "they had their turn: said (%s; as toasts %s)" % [ui.log_lines(), _toasted(session)])

	# Killed, the 死前存档 not to be written: said once the card is away.
	files.full = true
	session.shared_ui().message_log.clear()
	session.shared_ui().toasts().clear()
	await _die(tree, session)
	for frame: int in 5000:
		if not host.death_save().running():
			break
		await tree.process_frame
	await _frames(tree, 4)
	var card := _overlay(session)._death
	_check(card != null and host.death_save().take_finished() == null and _of_a_save(session).is_empty() and _toasted(session).is_empty(), "under the death card: not said yet (%s)" % [session.shared_ui().log_lines()])
	if card != null:
		card.proceed.pressed.emit()
		await _frames(tree, 8)
		both = ["「死前存档」没能存下", DISK]
		_check(_of_a_save(session) == both and both.all(func(line: String) -> bool: return _toasted(session).has(line)), "the card away, in 阴间: said (%s; as toasts %s)" % [session.shared_ui().log_lines(), _toasted(session)])
	shell.free()
	await _frames(tree)


## What 消息 says of saves that were not kept.
func _of_a_save(session: WorldSessionController) -> Array[String]:
	return session.shared_ui().log_lines().filter(func(line: String) -> bool: return line.contains("存档"))


## The toasts showing and still waiting their turn, oldest first.
func _toasted(session: WorldSessionController) -> Array[String]:
	var texts: Array[String] = session.shared_ui().toasts().shown_texts()
	for waiting: MessageToasts.Entry in session.shared_ui().toasts()._waiting:
		texts.append(waiting.text)
	return texts


## The card offers the autosave of this character; asks; 取消 is back on the card; 读取 replaces
## the dead world with the living one. Another journey's autosave is not offered.
func _death_card_goes_back(tree: SceneTree) -> void:
	var files: MemoryFiles = MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-death")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	var host: OldPineGameRuntimeHost = shell.runtime_host()
	var session: WorldSessionController = host.current_session()
	var overlay: PlayerLifeOverlay = _overlay(session)
	await _die(tree, session)
	_check(overlay.text().contains("你死了。"), "the card")
	_check(not _to_autosave(overlay).visible, "no autosave yet: no way back offered")
	var card := overlay._death
	_check(card != null and card.proceed.has_focus() and card.proceed.text == "前往阴间", "the single way on has the keys")
	if card != null:
		card.proceed.pressed.emit()
		await _frames(tree, 8)
		_check(overlay._death == null and session.active_map_id() == &"death.realm", "the boat gives way to 阴间")
	shell.free()
	await _frames(tree)
	shell = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	host = shell.runtime_host()
	session = host.current_session()
	session.player_runtime().state.progression.combat_experience = 321
	_check(host.autosave().begin(session), "an autosave of this character")
	await _autosaved(tree, host)
	overlay = _overlay(session)
	session.player_runtime().state.progression.combat_experience = 400
	await _die(tree, session)
	_check(_to_autosave(overlay).visible and _to_autosave(overlay).text == "回到上次自动存档", "the card offers it")
	await tree.process_frame
	_check(tree.root.gui_get_focus_owner() != null and tree.root.gui_get_focus_owner().name == &"ToAutosave", "回到上次自动存档 has the keys, not 继续 (DECISIONS「死前存档」)")
	_check(_to_autosave(overlay).focus_mode != Control.FOCUS_NONE, "the pad can reach it")
	card = overlay._death
	if card != null:
		_check(not card.proceed.get_global_rect().intersects(card.autosave.get_global_rect()), "separate ways on and back")
		card.proceed.grab_focus()
		await _frames(tree, 3)
		_check(card.proceed.has_focus(), "the default does not steal the focus back")
		# A long loss list must scroll without moving either choice off screen.
		# Test the 720p UI grid explicitly: headless windows can be much taller.
		card.size = Vector2(960, 540)
		var result := session.player_life_flow().death_result
		result.penalized = true
		var changes := result.skill_changes
		for level: int in range(22, 2, -1):
			changes.append(SkillDeathPenaltyChange.new(&"parry", level, level - 1, false))
		await _frames(tree, 8)
		_check(PadSupport.scroll_target(tree) == card.scroll, "the pad finds the long report")
		PadSupport.scroll(card.scroll, 10000)
		_check(card.scroll.scroll_vertical > 0, "long list scrolls")
		_check(card.scroll.get_global_rect().end.y <= card.proceed.get_global_rect().position.y, "choices outside the scroll")
		_check(overlay.text().contains("基本招架 3→2"), "last skill included")
		card.autosave.grab_focus()
	_to_autosave(overlay).pressed.emit()
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.RESULT and shell.result_prompt.is_asking() and shell.result_label.text.contains("回到上次自动存档") and shell.result_prompt.detail.text.contains("雪亭镇"), "asks, saying where: " + shell.result_prompt.detail.text)
	await _frames(tree)
	_check(tree.paused and tree.root.gui_get_focus_owner() == shell.cancel_button, "the question holds the keys over the card")
	_check(shell.dismiss_current_result() and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and not tree.paused, "取消: back on the card")
	await _frames(tree)
	_check(overlay.text().contains("你死了。") and tree.root.gui_get_focus_owner() != null and tree.root.gui_get_focus_owner().name == &"ToAutosave", "the card has the keys again")
	_check(overlay._death == card, "cancel returns to the same scene")
	overlay.return_to_autosave()
	_check(shell.confirm_current_result(), "读取")
	await _frames(tree)
	var back: WorldSessionController = host.current_session()
	_check(back != session and back.player_runtime().state.progression.combat_experience == 321, "the world of the autosave")
	_check(back.player_runtime().life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not back.player_runtime().state.ghost and not back.player_life_flow().is_active(), "alive, the death undone")
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and not tree.paused, "playing")
	shell.free()
	await _frames(tree)
	# Another journey's autosave lies in the slot, under the very same name.
	shell = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	session = shell.runtime_host().current_session()
	_check(shell.runtime_host().autosave_row().display_name == session.player_runtime().facts.display_name, "the slot holds a save of the same name")
	overlay = _overlay(session)
	await _die(tree, session)
	_check(not _to_autosave(overlay).visible, "another journey's autosave is not offered, whatever the name")
	shell.free()
	await _frames(tree)


## DECISIONS「死前存档」: as the card comes up the autosave is copied byte for byte into the 死前存档;
## the autosave rolls on after the return to life, the copy stays; a second death while the first
## corpse still holds things keeps it; once that corpse is empty the next death replaces it. The
## load list names it, the save list does not offer it, and it loads.
func _death_save(tree: SceneTree) -> void:
	var files: MemoryFiles = MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-before-death")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	var host: OldPineGameRuntimeHost = shell.runtime_host()
	var session: WorldSessionController = host.current_session()
	var auto_path: String = profile.for_slot(GameSaveSnapshot.AUTO_SLOT_ID).canonical_path()
	var death_path: String = profile.for_slot(GameSaveSnapshot.DEATH_SLOT_ID).canonical_path()
	session.player_runtime().state.progression.combat_experience = 321
	_check(host.autosave().begin(session), "an autosave")
	await _autosaved(tree, host)
	_check(host.read_slots().all(func(row: GameSaveSlotSummary) -> bool: return row.slot_id != GameSaveSnapshot.DEATH_SLOT_ID), "no 死前存档 row before a death")
	# Something in the bag (what is worn stays on the player: DECISIONS「减轻死亡」).
	_check(not (session.active_map() as WorldMapController).give_new_item_to_player(&"es2:obj/longsword").is_empty(), "TEST-ONLY: a sword in the bag")
	await _die(tree, session)
	await _death_copied(tree, host)
	_check(files.files.has(death_path) and files.files[death_path] == files.files[auto_path], "the autosave copied byte for byte as the card came up")
	_check(WorldLeftBehind.corpses(session).size() == 1, "the corpse holds the things")
	var rows: Array[GameSaveSlotSummary] = host.read_slots()
	_check(rows[rows.size() - 1].slot_id == GameSaveSnapshot.DEATH_SLOT_ID and rows[rows.size() - 1].state == GameSaveSlotSummary.State.READY, "the load list has the 死前存档 row")
	_check(ApplicationSlotText.row(rows[rows.size() - 1]).begins_with("死前存档"), "named plainly: " + ApplicationSlotText.row(rows[rows.size() - 1]))
	# Back to life at the 城隍庙: the autosave rolls on, the copy stays.
	await _back_to_life(tree, session)
	session.player_runtime().state.progression.combat_experience = 500
	host.autosave().restart_interval(-1)
	_check(host.autosave().begin(session), "the autosave after the return to life")
	await _autosaved(tree, host)
	_check(_exp(files, profile, GameSaveSnapshot.AUTO_SLOT_ID) == 500 and _exp(files, profile, GameSaveSnapshot.DEATH_SLOT_ID) == 321, "the autosave rolled on, the 死前存档 kept the world before the death")
	# Dead again on the way back, the first corpse still full: the copy from before it stays.
	await _die(tree, session)
	await _death_copied(tree, host)
	_check(_exp(files, profile, GameSaveSnapshot.DEATH_SLOT_ID) == 321, "a second death while the first corpse holds things keeps it")
	# The things fetched (the first corpse emptied): the next death replaces it.
	await _back_to_life(tree, session)
	for place: WorldLeftBehind.Place in WorldLeftBehind.corpses(session):
		var map: WorldMapController = session.world_map_of(place.map_id)
		map.corpses._destruct_corpse(map.corpses.find_corpse(place.id))
	_check(WorldLeftBehind.corpses(session).is_empty(), "no corpse holds anything now")
	_check(shell.request_pause(), "系统")
	await _frames(tree)
	_check(shell.request_save_slots(), "the save list")
	_check(shell._slot_rows.all(func(row: GameSaveSlotSummary) -> bool: return row.slot_id != GameSaveSnapshot.DEATH_SLOT_ID), "nobody saves to the 死前存档")
	_check(shell.cancel_slots() and shell.request_resume(), "back to the world")
	await _frames(tree)
	session.player_runtime().state.progression.combat_experience = 600
	host.autosave().restart_interval(-1)
	_check(host.autosave().begin(session), "an autosave")
	await _autosaved(tree, host)
	await _die(tree, session)
	await _death_copied(tree, host)
	_check(_exp(files, profile, GameSaveSnapshot.DEATH_SLOT_ID) == 600 and files.files[death_path] == files.files[auto_path], "the next death replaced it")
	# It loads, from the main menu too.
	shell.free()
	await _frames(tree)
	shell = await _shell(tree, files, profile)
	host = shell.runtime_host()
	_check(shell.request_load_slots(), "读取存档")
	var row: int = -1
	for index: int in shell.slot_panel.buttons().size():
		if shell.slot_panel.buttons()[index].text.begins_with("死前存档"):
			row = index
	_check(row >= 0 and shell.choose_slot_row(row), "the 死前存档 row, picked")
	await _frames(tree)
	var back: WorldSessionController = host.current_session()
	_check(back != null and back.player_runtime().state.progression.combat_experience == 600 and not back.player_runtime().state.ghost, "alive, before the death")
	shell.free()
	await _frames(tree)


func _death_copied(tree: SceneTree, host: OldPineGameRuntimeHost) -> void:
	var frames: int = 0
	while host.death_save().running() and frames < 5000:
		frames += 1
		await tree.process_frame
	await tree.process_frame


## 继续 on the card, then the gargoyle's word: back at the 城隍庙.
func _back_to_life(tree: SceneTree, session: WorldSessionController) -> void:
	session.continue_after_death()
	await _frames(tree)
	session.request_reincarnation()
	await _frames(tree, 12)
	_check(not session.player_runtime().state.ghost and session.active_map_id() == SnowWorldDefinitions.temple_map_id(), "back to life at the temple")


## The file turned bad: told, and the player is back on the card, the world as it was.
func _broken_autosave_keeps_the_card(tree: SceneTree) -> void:
	var files: MemoryFiles = MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-bad")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	var host: OldPineGameRuntimeHost = shell.runtime_host()
	var session: WorldSessionController = host.current_session()
	_check(host.autosave().begin(session), "an autosave")
	await _autosaved(tree, host)
	var overlay: PlayerLifeOverlay = _overlay(session)
	await _die(tree, session)
	_check(_to_autosave(overlay).visible, "offered")
	var auto: GameSaveStorageProfile = profile.for_slot(GameSaveSnapshot.AUTO_SLOT_ID)
	var text: String = files.files[auto.canonical_path()].get_string_from_utf8()
	files.files[auto.canonical_path()] = text.replace("\"day_seconds\"", "\"day_second\"").to_utf8_buffer()
	overlay.return_to_autosave()
	_check(shell.confirm_current_result(), "读取")
	await _frames(tree)
	_check(host.current_session() == session and shell.shell_state().mode() == ApplicationShellState.Mode.RESULT and not shell.result_prompt.detail.visible, "told, over the same world")
	_check(shell.dismiss_current_result() and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and session.player_life_flow().phase == PlayerLifeFlow.Phase.DEATH_SEQUENCE, "back on the card")
	await _frames(tree)
	session.continue_after_death()
	await _frames(tree)
	_check(session.active_map_id() == DeathWorldDefinitions.MAP_ID and session.player_runtime().state.ghost, "the world goes on: 继续 still leads to 阴间")
	shell.free()
	await _frames(tree)


## autosave_min_seconds 0 (ES2, and every suite): no moment saves, the card offers nothing.
func _no_autosave_when_off(tree: SceneTree) -> void:
	var files: MemoryFiles = MemoryFiles.new()
	var profile: GameSaveStorageProfile = GameSaveStorageProfile.isolated_test("baseline-off")
	var shell: ApplicationShellController = await _shell(tree, files, profile)
	await _new_game(tree, shell)
	var session: WorldSessionController = shell.runtime_host().current_session()
	var zone: ZoneDefinition = GameContent.catalog().zone(&"snow.square")
	_check(session.handoff_to(&"snow.outdoor", &"snow.square", zone.combat_location_id, &"snow.square.inn_entry").succeeded(), "a map change")
	await _frames(tree)
	_check(not shell.runtime_host().autosave().running() and files.files.is_empty(), "writes nothing")
	var overlay: PlayerLifeOverlay = _overlay(session)
	await _die(tree, session)
	_check(not _to_autosave(overlay).visible, "and the card offers nothing")
	shell.free()
	await _frames(tree)


func _shell(tree: SceneTree, files: MemoryFiles, profile: GameSaveStorageProfile) -> ApplicationShellController:
	var shell: ApplicationShellController = SHELL.instantiate()
	shell.configure_before_start(profile, files, null, MemoryFiles.new())
	tree.root.add_child(shell)
	await _frames(tree)
	return shell


func _new_game(tree: SceneTree, shell: ApplicationShellController, display_name: String = "凌雪") -> void:
	if shell.request_new_game_from_menu() and shell.shell_state().mode() == ApplicationShellState.Mode.RESULT:
		shell.confirm_current_result()
	shell.runtime_host().opening_card = false
	shell.player_name_edit.text = display_name
	shell.select_new_game_gender(CharacterState.GENDER_FEMALE)
	_check(shell.submit_new_game_setup(), "New Game")
	await _frames(tree)


func _frames(tree: SceneTree, count: int = 8) -> void:
	for _frame: int in count:
		await tree.process_frame


func _autosaved(tree: SceneTree, host: OldPineGameRuntimeHost) -> void:
	var frames: int = 0
	while host.autosave().running() and frames < 5000:
		frames += 1
		await tree.process_frame
	await tree.process_frame


func _overlay(session: WorldSessionController) -> PlayerLifeOverlay:
	return session.shared_ui().life_overlay


func _to_autosave(overlay: PlayerLifeOverlay) -> Button:
	return overlay.find_child("ToAutosave", true, false) as Button


## TEST-ONLY: a mortal wound.
func _die(tree: SceneTree, session: WorldSessionController) -> void:
	session.player_runtime().state.vitality.effective = -1
	(session.active_map() as WorldMapController).player_fall_below_zero()
	await tree.physics_frame
	await _frames(tree, 3)


func _exp(files: MemoryFiles, profile: GameSaveStorageProfile, slot_id: StringName) -> int:
	var path: String = profile.for_slot(slot_id).canonical_path()
	if not files.files.has(path):
		return -1
	return GameSaveJsonCodec.decode(files.files[path].get_string_from_utf8()).snapshot.player.character.progression.combat_experience


func _same(left: RandomStreamSnapshot, right: RandomStreamSnapshot) -> bool:
	return left.seed == right.seed and left.state == right.state


func _check(condition: bool, label: String) -> void:
	_count += 1
	if not condition:
		_failures.append(label)
