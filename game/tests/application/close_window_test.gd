extends RefCounted

## 关窗口先存一份 (DECISIONS): the window's own close (its ×, Alt+F4, the taskbar). With no journey the
## game quits, as before; over one the journey is saved into the autosave's slot and the game quits
## without a word, whatever the shell has open over it and wherever the focus is; where it cannot be
## saved (a fight, a ghost, a disk that refuses) the question 返回主菜单 asks comes up, with the
## reason, and 取消 gives the journey back untouched. On New Game's opening card nothing has happened
## yet: it quits and leaves the autosave there was. As the shipped game does it too: the save on its
## worker thread, an autosave under way, a map's world going up over frames. A disk that never answers
## does not hold the window: closed again after a long while the process ends, and once the player has
## said 退出游戏 it ends by itself.

const ShellTests := preload("res://tests/application/application_shell_test.gd")
const InputPaths := preload("res://tests/application/input_paths_test.gd")
const SHELL_SCENE: PackedScene = preload("res://scenes/application/application_shell.tscn")
const RETURN_LINE: String = "上次存档之后的进度可能会丢失。"
const FRAME_IDLE_MS: int = 8
const ENDED_FOR_GOOD: String = "res://tests/run_end_now_process.gd"

var _count: int = 0
var _failures: Array[String] = []
var _files: DiskThatRefuses
var _exit: CountedExit


## TEST-ONLY: the game would quit here, or be ended there and then.
class CountedExit extends ApplicationExitCapability:
	var asked: int = 0
	var ended: int = 0

	func request_quit(_tree: SceneTree) -> void:
		asked += 1

	func end_now(_tree: SceneTree) -> void:
		ended += 1


class DiskThatRefuses extends ShellTests.MemoryFiles:
	## However long the disk is told to keep a write, the suite is not held for good by it.
	const LONGEST_MS: int = 12000
	var full: bool = false
	## A write does not come back while this is set; `kept` while one waits.
	var stuck: bool = false
	var kept: bool = false

	func write_bytes(path: String, bytes: PackedByteArray) -> int:
		var since: int = Time.get_ticks_msec()
		while stuck and Time.get_ticks_msec() - since < LONGEST_MS:
			kept = true
			OS.delay_msec(2)
		kept = false
		return ERR_FILE_CANT_WRITE if full else super.write_bytes(path, bytes)


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDeath.use() # pacing.json's autosave.
	_files = DiskThatRefuses.new()
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	_check(tree.auto_accept_quit, "before the shell stands the tree answers a close itself")
	shell.configure_before_start(GameSaveStorageProfile.isolated_test("close-window"), _files, null, ShellTests.MemoryFiles.new())
	_exit = CountedExit.new()
	shell.set_exit_capability(_exit)
	tree.root.add_child(shell)
	await _frames(tree, 4)
	shell.lifecycle_adapter().set_capability(InputPaths.DesktopWindow.new())
	_check(not tree.auto_accept_quit, "with it, the shell does")
	await _test_no_journey(tree, shell)
	shell.player_name_edit.text = "关窗"
	shell.select_new_game_gender(CharacterState.GENDER_FEMALE)
	_check(shell.submit_new_game_setup(), "New Game")
	_test_not_begun(tree, shell, "the journey being made")
	await _until(tree, func() -> bool: return shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING)
	var session: WorldSessionController = shell.runtime_host().current_session()
	if _check(session != null, "a journey"):
		await _test_opening_card(tree, shell, session)
		await _test_saved_then_quit(tree, shell, session)
		await _test_closed_again_over_a_long_save(tree, shell)
		await _test_over_what_is_open(tree, shell)
		await _test_window_not_in_front(tree, shell)
		await _test_during_a_save(tree, shell)
		await _test_disk_refuses(tree, shell, session)
		await _test_ghost(tree, shell, session)
		await _test_no_autosave(tree, shell)
		await _test_as_shipped(tree, shell, session)
		await _test_disk_never_answers(tree, shell, session)
		await _test_left_while_the_disk_keeps(tree, shell, session)
		await _test_fight(tree, shell, session)
	shell.queue_free()
	await _frames(tree, 2)
	_check(tree.auto_accept_quit and not tree.paused, "the shell gone, the tree answers a close again")
	await _test_ended_for_good(tree)
	TestDeath.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_no_journey(tree: SceneTree, shell: ApplicationShellController) -> void:
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.MAIN_MENU, "the main menu")
	_close(tree)
	_check(_quits(shell) == 1 and shell.shell_state().mode() == ApplicationShellState.Mode.MAIN_MENU, "the main menu: closed at once, nothing asked")
	_check(shell.request_settings_from_main_menu(), "设置 from the main menu")
	_close(tree)
	_check(_quits(shell) == 1, "its 设置: at once")
	shell.cancel_settings()
	_check(shell.request_new_game_from_menu(), "a new character")
	_close(tree)
	_check(_quits(shell) == 1 and _files.files.is_empty(), "while naming a character: at once, no file written")
	await _frames(tree, 1)


## Before the journey begins there is none to save: closed at once, no file written.
func _test_not_begun(tree: SceneTree, shell: ApplicationShellController, when: String) -> void:
	_close(tree)
	_check(_quits(shell) == 1 and _files.files.is_empty(), "%s: closed at once, no file written" % when)


## The opening card waits, then is up, then is gone: only then is there something to save. The slot may
## hold the journey of the character before this one.
func _test_opening_card(tree: SceneTree, shell: ApplicationShellController, session: WorldSessionController) -> void:
	var auto: String = _auto_path(shell)
	_check(session.opening_card_due() or session.shared_ui().life_overlay.opening_shown(), "the opening card is due")
	_test_not_begun(tree, shell, "the opening card due")
	await _until(tree, func() -> bool: return session.shared_ui().life_overlay.opening_shown() and session.shared_ui().life_overlay.card_shown())
	_files.files[auto] = "another's journey".to_utf8_buffer() # TEST-ONLY
	_close(tree)
	_check(_quits(shell) == 1 and _files.files.size() == 1 and _files.files[auto].get_string_from_utf8() == "another's journey", "the opening card up: closed at once, the autosave there was untouched")
	_files.files.clear()
	session.shared_ui().life_overlay.go_on()
	await _frames(tree, 3)
	_check(not session.shared_ui().life_overlay.opening_shown() and not session.opening_card_due(), "继续: the journey begins")


## A save that never ends does not keep the window open: closed again after a long while, it is gone.
func _test_closed_again_over_a_long_save(tree: SceneTree, shell: ApplicationShellController) -> void:
	shell.request_close(100_000)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.SAVING, "正在存档……")
	shell.request_close(100_000 + ApplicationShellController.SAVING_TOO_LONG_MS - 1)
	_check(_quits(shell) == 0, "closed again while a save may still take: waited for")
	shell.request_close(100_000 + ApplicationShellController.SAVING_TOO_LONG_MS)
	_check(_ends(shell) == 1 and _quits(shell) == 0, "closed again after %d s: ended, not waited for" % (ApplicationShellController.SAVING_TOO_LONG_MS / 1000))
	await _saved(tree, shell)
	_quits(shell)
	await _play_on(tree, shell)


## On the road: the world as it stands is in the autosave's slot, only there, and the game quits.
func _test_saved_then_quit(tree: SceneTree, shell: ApplicationShellController, session: WorldSessionController) -> void:
	session.player_runtime().state.progression.combat_experience = 4321
	shell.runtime_host().autosave().restart_interval() # One was just made: the next is minutes away, but not for this.
	_files.files.clear()
	_close(tree)
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.SAVING and tree.paused and shell.busy_visible(), "正在存档……, the world standing still")
	_close(tree) # The second click of a double one.
	await _saved(tree, shell)
	_check(_quits(shell) == 1, "saved, then closed, once")
	var auto: String = _auto_path(shell)
	_check(_files.files.has(auto) and not _files.files.keys().any(func(path: String) -> bool: return not path.begins_with(auto)), "the autosave's file and no other: %s" % [_files.files.keys()])
	_check(_saved_experience(auto) == 4321, "it holds the journey as it stood (%d)" % _saved_experience(auto))
	_check(shell.runtime_host().selected_slot() != GameSaveSnapshot.AUTO_SLOT_ID, "the player's own slot stays the one they save in: %s" % shell.runtime_host().selected_slot())
	await _play_on(tree, shell)


## Over 系统's 设置, its slot list and a question on it, the same.
func _test_over_what_is_open(tree: SceneTree, shell: ApplicationShellController) -> void:
	var opened: Dictionary[String, Callable] = {
		"设置": func() -> bool: return shell.request_pause() and shell.request_settings_from_pause(),
		"存档条": func() -> bool: return shell.request_pause() and shell.request_save_slots(),
		"返回主菜单 asked": func() -> bool: return shell.request_pause() and shell.request_return_to_main_menu(),
	}
	for place: String in opened:
		_files.files.clear()
		_check(opened[place].call(), "%s open" % place)
		await _frames(tree, 2)
		_close(tree)
		await _saved(tree, shell)
		_check(_quits(shell) == 1 and _files.files.has(_auto_path(shell)), "%s: saved and closed" % place)
		await _play_on(tree, shell)


## Closed from the taskbar while another window is in front: saved and gone, nothing to click.
func _test_window_not_in_front(tree: SceneTree, shell: ApplicationShellController) -> void:
	_files.files.clear()
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(tree, 3)
	_check(shell.focus_held() and not shell.interaction_allowed(), "away, the focus pause up")
	_close(tree)
	await _saved(tree, shell)
	_check(_quits(shell) == 1 and _files.files.has(_auto_path(shell)), "saved and closed from behind another window")
	# And where it cannot be saved the question waits there for the window to come back.
	shell._closing = false
	shell._set_state(ApplicationShellState.playing())
	_files.full = true
	_close(tree)
	await _until(tree, func() -> bool: return shell.shell_state().mode() == ApplicationShellState.Mode.RESULT)
	_check(_asks(shell) and shell.confirm_button.disabled and _quits(shell) == 0, "refused: the question is up, not to be answered from behind")
	_files.full = false
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(tree, 4)
	_check(_asks(shell) and not shell.confirm_button.disabled and shell.result_visible(), "back in front it can be answered")
	_check(shell.dismiss_current_result() and shell.focus_held() and tree.paused, "取消: the focus pause again, as it was left")
	_check(shell.resume_from_focus_pause(), "继续")
	await _play_on(tree, shell)


## A save the player asked for is being written: the close waits for it and makes no other.
func _test_during_a_save(tree: SceneTree, shell: ApplicationShellController) -> void:
	_files.files.clear()
	_check(shell.request_pause() and shell.request_save_from_pause() and shell.shell_state().mode() == ApplicationShellState.Mode.SAVING, "存档 under way")
	_close(tree)
	_check(_quits(shell) == 0, "closed meanwhile: not yet")
	await _saved(tree, shell)
	_check(_quits(shell) == 1, "written, then closed")
	_check(not _files.files.has(_auto_path(shell)) and _files.files.size() > 0, "the player's own save, and no second one: %s" % [_files.files.keys()])
	await _play_on(tree, shell)


## The disk refuses: nothing is lost without a word.
func _test_disk_refuses(tree: SceneTree, shell: ApplicationShellController, session: WorldSessionController) -> void:
	_files.full = true
	_close(tree)
	await _until(tree, func() -> bool: return shell.shell_state().mode() == ApplicationShellState.Mode.RESULT)
	_check(_asks(shell) and shell.result_prompt.detail.text.contains("写不进磁盘") and _quits(shell) == 0, "asked, saying the disk refused it: %s" % shell.result_prompt.detail.text)
	_check(tree.paused and shell.runtime_host().current_session() == session, "the world stands still behind it")
	await _frames(tree, 1)
	_check(tree.root.gui_get_focus_owner() == shell.cancel_button, "the question starts on 取消")
	_check(shell.confirm_current_result() and _quits(shell) == 1, "退出游戏: closed without a save")
	_files.full = false
	await _play_on(tree, shell)


## The autosave's slot is always someone alive: a ghost is asked and told so, and can save on 系统.
func _test_ghost(tree: SceneTree, shell: ApplicationShellController, session: WorldSessionController) -> void:
	session.player_runtime().state.ghost = true # TEST-ONLY
	_files.files.clear()
	_close(tree)
	_check(_asks(shell) and shell.result_prompt.detail.visible and shell.result_prompt.detail.text == "做鬼的时候不自动存档。想留住现在，先取消，到「系统」里手动存一份。" and _files.files.is_empty(), "a ghost: asked at once, saying what to do, nothing written: %s" % shell.result_prompt.detail.text)
	_check(shell.dismiss_current_result() and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and not tree.paused, "取消: on the road again")
	_check(shell.request_pause() and shell.request_save_from_pause(), "系统 → 存档, as it says")
	await _until(tree, func() -> bool: return shell.shell_state().mode() != ApplicationShellState.Mode.SAVING)
	_check(_files.files.size() > 0 and not _files.files.has(_auto_path(shell)), "takes a ghost, in the player's own slot: %s" % [_files.files.keys()])
	session.player_runtime().state.ghost = false
	await _play_on(tree, shell)


## As the shipped game has it (DECISIONS「加载画面」「手感」): saves on a worker thread, a map's world built
## over frames. An autosave being written is waited for, and the close's own comes after it; a world
## still going up is no reason to ask.
func _test_as_shipped(tree: SceneTree, shell: ApplicationShellController, session: WorldSessionController) -> void:
	TestFeel.use_shipped()
	_files.files.clear()
	session.player_runtime().state.progression.combat_experience = 1111
	var next_moment: int = Time.get_ticks_msec() + 3_600_000
	_check(shell.runtime_host().autosave().begin(session, next_moment) and shell.runtime_host().autosave().running(), "an autosave under way")
	session.player_runtime().state.progression.combat_experience = 2222 # TEST-ONLY: something happened since
	_close(tree)
	_check(_quits(shell) == 0 and shell.shell_state().mode() == ApplicationShellState.Mode.SAVING, "closed meanwhile: not yet")
	await _saved(tree, shell)
	_check(_quits(shell) == 1 and _saved_experience(_auto_path(shell)) == 2222, "the close's own save comes last: %d" % _saved_experience(_auto_path(shell)))
	await _play_on(tree, shell)

	var map: WorldMapController = session.active_map() as WorldMapController
	var chain: Array[PortalDefinition] = MapPlaces.portal_chain(map.map_id(), MapPlaces.map_of(&"snow.square"))
	if session.player_runtime().world_location().zone_id != chain[0].source_zone_id:
		await MapPlaces.drive_to_zone(tree, map, chain[0].source_zone_id)
	await MapPlaces.take_passage(tree, map, chain[0].portal_id)
	await _until(tree, func() -> bool: return session.world_building(), 240)
	_check(session.world_building() and session.active_map_id() == MapPlaces.map_of(&"snow.square"), "out onto the street, its world going up")
	_files.files.clear()
	_close(tree)
	await _saved(tree, shell)
	var read: GameSaveResult = GameSaveJsonCodec.decode(_files.files.get(_auto_path(shell), PackedByteArray()).get_string_from_utf8())
	_check(_quits(shell) == 1 and read.succeeded() and read.snapshot.player.world_location.map_id == session.active_map_id(), "closed over it: saved on the street and gone")
	await _play_on(tree, shell)
	await _until(tree, func() -> bool: return not session.world_building() and not session.world_time_held())
	_check(not session.world_building() and not session.world_time_held(), "the street goes up to the end after it")
	TestFeel.restore()
	_check(await MapPlaces.go_to(tree, session, &"snow.inn.main_floor") != null, "back into the inn")


## A disk that never answers: while the autosave it keeps, or the close's own save, is waited for, the
## window goes on answering, and closed again after a long while the game ends without it.
func _test_disk_never_answers(tree: SceneTree, shell: ApplicationShellController, session: WorldSessionController) -> void:
	TestFeel.use_shipped()
	for keeps: String in ["an autosave under way", "the close's own save"]:
		_files.files.clear()
		_files.stuck = true
		if keeps == "an autosave under way":
			_check(shell.runtime_host().autosave().begin(session, Time.get_ticks_msec() + 7_200_000), "an autosave under way")
			await _until(tree, _disk_keeps)
		var closed: int = Time.get_ticks_msec()
		shell.request_close(200_000)
		_check(Time.get_ticks_msec() - closed < DiskThatRefuses.LONGEST_MS / 2, "the disk keeps %s: the close does not hold the window (%d ms)" % [keeps, Time.get_ticks_msec() - closed])
		await _until(tree, _disk_keeps)
		await _frames(tree, 5)
		_check(_files.kept and shell.shell_state().mode() == ApplicationShellState.Mode.SAVING and _quits(shell) == 0, "the disk keeps %s: 正在存档……, frame after frame" % keeps)
		shell.request_close(200_000 + ApplicationShellController.SAVING_TOO_LONG_MS)
		_check(_files.kept and _ends(shell) == 1 and _quits(shell) == 0, "the disk keeps %s: closed again, the game ends without it" % keeps)
		_files.stuck = false # TEST-ONLY: it did not end, and the disk answers after all.
		await _saved(tree, shell)
		_check(_quits(shell) == 1 and _files.files.has(_auto_path(shell)), "the disk had kept %s: once it answers, saved and closed" % keeps)
		await _play_on(tree, shell)
	TestFeel.restore()


## The same disk where the close can make no save of its own (a ghost): asked at once, and 退出游戏 — or the
## × again — waits for the autosave the disk keeps, 正在存档…… on the screen, but no longer than a save may take.
func _test_left_while_the_disk_keeps(tree: SceneTree, shell: ApplicationShellController, session: WorldSessionController) -> void:
	TestFeel.use_shipped()
	_check(shell.leave_wait_ms == ApplicationShellController.SAVING_TOO_LONG_MS, "it waits as long as for any save")
	for case: Array in [["退出游戏", true], ["the × again", false]]:
		_files.files.clear()
		_files.stuck = true
		shell.runtime_host().autosave().restart_interval(-1)
		_check(shell.runtime_host().autosave().begin(session), "%s: an autosave under way" % case[0])
		await _until(tree, _disk_keeps)
		session.player_runtime().state.ghost = true # TEST-ONLY
		shell.request_close(400_000)
		_check(_asks(shell) and _files.kept, "%s: asked at once" % case[0])
		shell.leave_wait_ms = DiskThatRefuses.LONGEST_MS if case[1] else 200 # TEST-ONLY
		if case[1]:
			_check(shell.confirm_current_result(), "退出游戏")
		else:
			shell.request_close(400_000 + ApplicationShellController.QUIT_AGAIN_MS)
		await _frames(tree, 5)
		_check(_files.kept and _exit.asked == 0 and shell.shell_state().mode() == ApplicationShellState.Mode.SAVING and shell.busy_visible() and tree.paused, "%s: 正在存档……, frame after frame" % case[0])
		if case[1]:
			_files.stuck = false
			await _until(tree, func() -> bool: OS.delay_msec(FRAME_IDLE_MS); return _exit.asked + _exit.ended > 0)
			_check(_quits(shell) == 1 and _ends(shell) == 0 and _files.files.has(_auto_path(shell)), "the disk answers: the autosave written, then gone")
		else:
			await _until(tree, func() -> bool: OS.delay_msec(FRAME_IDLE_MS); return _exit.asked + _exit.ended > 0)
			_check(_files.kept and _ends(shell) == 1 and _quits(shell) == 0, "the disk never answers: the game ends without it, by itself")
			_files.stuck = false # TEST-ONLY: it did not end, and the disk answers after all.
			await _until(tree, func() -> bool: OS.delay_msec(FRAME_IDLE_MS); return not shell.runtime_host().saves_under_way())
		session.player_runtime().state.ghost = false
		shell.leave_wait_ms = ApplicationShellController.SAVING_TOO_LONG_MS
		await _play_on(tree, shell)
	TestFeel.restore()


func _disk_keeps() -> bool:
	OS.delay_msec(FRAME_IDLE_MS)
	return _files.kept


## And ending it is no figure of speech: a game of its own with a write that never comes back, which
## the usual way out would wait for.
func _test_ended_for_good(tree: SceneTree) -> void:
	var said: String = ProjectSettings.globalize_path("user://end_now_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	var game: int = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", ENDED_FOR_GOOD, "--", said])
	var since: int = Time.get_ticks_msec()
	while OS.is_process_running(game) and Time.get_ticks_msec() - since < 60_000:
		OS.delay_msec(20)
		await tree.process_frame
	var over: bool = game > 0 and not OS.is_process_running(game)
	if game > 0 and not over:
		OS.kill(game)
	_check(FileAccess.file_exists(said), "a second game got to its end_now()")
	_check(over, "and was over at once, a write still under way")
	DirAccess.remove_absolute(said)


## With no autosave in the pacing (ES2, and every other suite) there is no slot to save in: asked.
func _test_no_autosave(tree: SceneTree, shell: ApplicationShellController) -> void:
	TestDeath.restore()
	_files.files.clear()
	_check(shell.request_pause(), "系统")
	_close(tree)
	_check(_asks(shell) and _files.files.is_empty(), "no autosave: asked")
	_check(shell.dismiss_current_result() and shell.shell_state().mode() == ApplicationShellState.Mode.PAUSED and tree.paused, "取消: 系统 as it was")
	shell.request_resume()
	TestDeath.use()
	await _frames(tree, 1)


## A fight cannot be saved: asked at once, with the reason, and closing again is an answer only
## once the question could have been read.
func _test_fight(tree: SceneTree, shell: ApplicationShellController, session: WorldSessionController) -> void:
	var map := session.active_map() as WorldMapController
	var foe: NpcRuntimeState = null
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not npc.definition().spar_only() and map.runtime_body_for_character(npc.character_id) != null:
			foe = npc
			break
	if not _check(foe != null, "someone on the map"):
		return
	map.runtime_player_body().global_position = map.runtime_body_for_character(foe.character_id).global_position + Vector2(0, 40) # TEST-ONLY
	for frame: int in 4:
		await tree.physics_frame
	map.select_npc(foe.character_id)
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED and session.combat_encounter_coordinator().has_active_encounter(), "a fight with %s" % foe.definition().display_name)
	_files.files.clear()
	shell.request_close(10_000)
	_check(_asks(shell) and shell.result_prompt.detail.text == "战斗中或动作还没完成时不能存档。" and shell.result_label.text == RETURN_LINE, "asked: %s / %s" % [shell.result_prompt.detail.text, shell.result_label.text])
	_check(shell.confirm_button.text == "退出游戏" and _files.files.is_empty(), "退出游戏 or 取消; nothing written")
	shell.request_close(10_300)
	_check(_quits(shell) == 0 and _asks(shell), "a double click on the × is one close")
	_check(shell.dismiss_current_result() and session.combat_encounter_coordinator().has_active_encounter() and not tree.paused, "取消: the fight goes on")
	shell.request_close(20_000)
	shell.request_close(21_500)
	_check(_quits(shell) == 1, "closed again over the question: that is the answer")
	await _frames(tree, 1)
	_check(shell.dismiss_current_result(), "取消, TEST-ONLY: played on")
	await _told_after_it(tree, shell, session)


## An autosave that failed is told once the fight is over, its screen away: a toast under it is not seen.
func _told_after_it(tree: SceneTree, shell: ApplicationShellController, session: WorldSessionController) -> void:
	var log: SharedUiMessageLog = session.shared_ui().message_log
	var said: Callable = func() -> Array: return log.log_lines().filter(func(line: String) -> bool: return line.contains("存档"))
	log.clear()
	shell.runtime_host().autosave()._saved = GameSaveResult.failure(GameSaveResult.Outcome.WRITE_FAILED, "x") # TEST-ONLY
	await _frames(tree, 4)
	_check(session.combat_encounter_coordinator().has_active_encounter() and shell.runtime_host().autosave().take_finished() == null and said.call().is_empty(), "a failed autosave in the middle of a fight: not said yet (%s)" % [log.log_lines()])
	_check(session.combat_encounter_coordinator().stop_where_it_stands(), "the fight over")
	await _until(tree, func() -> bool: return not said.call().is_empty())
	_check(said.call() == ["自动存档失败，原因已记入日志", "存档写不进磁盘。看看磁盘还有没有空间，存档文件是不是正被别的程序占着。"] and session.shared_ui().visible, "said after it: %s" % [log.log_lines()])


# --- helpers ---


## The window's own close, as the engine tells it.
func _close(tree: SceneTree) -> void:
	tree.root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)


## How often the game quit since the last look; TEST-ONLY: it plays on.
func _quits(shell: ApplicationShellController) -> int:
	var asked: int = _exit.asked
	_exit.asked = 0
	shell._quit_requested = false
	return asked


## The same of the times it was ended there and then.
func _ends(shell: ApplicationShellController) -> int:
	var ended: int = _exit.ended
	_exit.ended = 0
	shell._quit_requested = false
	return ended


func _asks(shell: ApplicationShellController) -> bool:
	return shell.shell_state().mode() == ApplicationShellState.Mode.RESULT and shell.result_prompt.is_asking() and shell.last_result() != null and shell.last_result().operation() == ApplicationOperationResult.Operation.QUIT


## Saved or refused. A save on a worker thread is left the idle a frame of the game leaves it: under
## --fixed-fps the frames come back to back and starve it.
func _saved(tree: SceneTree, shell: ApplicationShellController) -> void:
	await _until(tree, func() -> bool:
		if GameContent.catalog().pacing().feel.map_loading_slice_seconds > 0.0:
			OS.delay_msec(FRAME_IDLE_MS)
		return _exit.asked > 0 or shell.shell_state().mode() == ApplicationShellState.Mode.RESULT)


## TEST-ONLY: the game did not quit after all; the world goes on from wherever the shell stands.
func _play_on(tree: SceneTree, shell: ApplicationShellController) -> void:
	shell._last_result = null
	shell._set_state(ApplicationShellState.playing())
	await _frames(tree, 2)
	_check(not tree.paused, "TEST-ONLY: playing on")


func _auto_path(shell: ApplicationShellController) -> String:
	return shell.runtime_host().autosave()._repository._profile.canonical_path()


func _saved_experience(path: String) -> int:
	if not _files.files.has(path):
		return -1
	var read: GameSaveResult = GameSaveJsonCodec.decode(_files.files[path].get_string_from_utf8())
	return read.snapshot.player.character.progression.combat_experience if read.succeeded() else -2


func _until(tree: SceneTree, done: Callable, limit: int = 4000) -> void:
	for frame: int in limit:
		if done.call():
			return
		await tree.process_frame


func _frames(tree: SceneTree, count: int) -> void:
	for frame: int in count:
		await tree.process_frame


func _check(condition: bool, label: String) -> bool:
	_count += 1
	if not condition:
		_failures.append(label)
	return condition
