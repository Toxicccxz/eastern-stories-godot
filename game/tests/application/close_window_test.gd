extends RefCounted

## 关窗口先存一份 (DECISIONS): the window's own close (its ×, Alt+F4, the taskbar). With no journey the
## game quits, as before; over one the journey is saved into the autosave's slot and the game quits
## without a word, whatever the shell has open over it and wherever the focus is; where it cannot be
## saved (a fight, a ghost, a disk that refuses) the question 返回主菜单 asks comes up, with the
## reason, and 取消 gives the journey back untouched.

const ShellTests := preload("res://tests/application/application_shell_test.gd")
const InputPaths := preload("res://tests/application/input_paths_test.gd")
const SHELL_SCENE: PackedScene = preload("res://scenes/application/application_shell.tscn")
const RETURN_LINE: String = "上次存档之后的进度可能会丢失。"

var _count: int = 0
var _failures: Array[String] = []
var _files: DiskThatRefuses
var _exit: CountedExit


## TEST-ONLY: the game would quit here.
class CountedExit extends ApplicationExitCapability:
	var asked: int = 0

	func request_quit(_tree: SceneTree) -> void:
		asked += 1


class DiskThatRefuses extends ShellTests.MemoryFiles:
	var full: bool = false

	func write_bytes(path: String, bytes: PackedByteArray) -> int:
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
	shell.runtime_host().opening_card = false
	shell.player_name_edit.text = "关窗"
	shell.select_new_game_gender(CharacterState.GENDER_FEMALE)
	_check(shell.submit_new_game_setup(), "New Game")
	await _until(tree, func() -> bool: return shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING)
	var session: WorldSessionController = shell.runtime_host().current_session()
	if _check(session != null, "a journey"):
		await _test_saved_then_quit(tree, shell, session)
		await _test_over_what_is_open(tree, shell)
		await _test_window_not_in_front(tree, shell)
		await _test_during_a_save(tree, shell)
		await _test_disk_refuses(tree, shell, session)
		await _test_ghost(tree, shell, session)
		await _test_no_autosave(tree, shell)
		await _test_fight(tree, shell, session)
	shell.queue_free()
	await _frames(tree, 2)
	_check(tree.auto_accept_quit and not tree.paused, "the shell gone, the tree answers a close again")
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


## The autosave's slot is always someone alive: a ghost is asked, and can save on 系统.
func _test_ghost(tree: SceneTree, shell: ApplicationShellController, session: WorldSessionController) -> void:
	session.player_runtime().state.ghost = true # TEST-ONLY
	_files.files.clear()
	_close(tree)
	_check(_asks(shell) and not shell.result_prompt.detail.visible and _files.files.is_empty(), "a ghost: asked at once, nothing written")
	_check(shell.dismiss_current_result() and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING and not tree.paused, "取消: on the road again")
	session.player_runtime().state.ghost = false
	await _frames(tree, 1)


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


func _asks(shell: ApplicationShellController) -> bool:
	return shell.shell_state().mode() == ApplicationShellState.Mode.RESULT and shell.result_prompt.is_asking() and shell.last_result() != null and shell.last_result().operation() == ApplicationOperationResult.Operation.QUIT


func _saved(tree: SceneTree, shell: ApplicationShellController) -> void:
	await _until(tree, func() -> bool: return _exit.asked > 0 or shell.shell_state().mode() == ApplicationShellState.Mode.RESULT)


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
