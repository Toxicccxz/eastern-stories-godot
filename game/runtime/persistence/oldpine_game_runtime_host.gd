class_name OldPineGameRuntimeHost
extends Node

const NamePolicy = preload("res://application/new_game/new_player_name_policy.gd")

const SESSION_SCENE: PackedScene = preload(
	"res://scenes/world/oldpine/oldpine_world_session.tscn"
)

signal save_completed(result: OldPineRuntimeSaveLoadResult)
signal load_completed(result: OldPineRuntimeSaveLoadResult)
signal startup_completed(result: OldPineRuntimeSaveLoadResult)
signal slot_inspection_completed(result: GameSaveSlotInspectionResult)
signal new_game_completed(result: OldPineRuntimeSaveLoadResult)
signal continue_completed(result: OldPineRuntimeSaveLoadResult)
signal recovery_completed(result: OldPineRuntimeSaveLoadResult)
signal end_session_completed(result: OldPineRuntimeSaveLoadResult)

enum StartupMode {
	NEW_GAME,
	LOAD,
	MANUAL,
}

@onready var session_slot: Node = get_node("SessionSlot")
@onready var staging_slot: Node = get_node("StagingSlot")

var _profile: GameSaveStorageProfile = GameSaveStorageProfile.release()
var _files: SaveFileOperations
var _startup_mode: int = StartupMode.NEW_GAME
var _coordinator: OldPineSessionLoadCoordinator
var _current_session: WorldSessionController
var _request_pending: bool = false
var _last_save: OldPineRuntimeSaveLoadResult
var _last_load: OldPineRuntimeSaveLoadResult
var _last_new_game: OldPineRuntimeSaveLoadResult
var _last_end_session: OldPineRuntimeSaveLoadResult
var _configured: bool = false
## 现代基线 A (DECISIONS「自动存档」): the autosave of whichever Session stands here.
var _autosave: GameAutosave
## 终章 A (DECISIONS「决战前存档」): the 决战前 save an act asks for, on its own slot.
var _kept: GameAutosave
## DECISIONS「死前存档」: the autosave copied as the player dies.
var _death_save: GameDeathSave
var _slots: Array[GameSaveSlotSummary] = []
## While no journey runs and starts go in slices (DECISIONS「加载画面」), every map's scene is
## read on worker threads and held here, so a start does not read them; let go once a journey
## stands. Paths asked for and not yet taken, and the scenes taken.
var _scenes_asked: Array[String] = []
var _scenes_held: Dictionary[String, PackedScene] = {}
## Once a frame (_process): a start waits on it to let the frame that asked for it draw.
signal _frame


func configure_before_start(
	profile: GameSaveStorageProfile,
	files: SaveFileOperations = null,
	startup_load: bool = false,
	coordinator: OldPineSessionLoadCoordinator = null,
) -> bool:
	if _configured or is_node_ready() or profile == null or not profile.is_valid():
		return false
	_profile = profile
	_files = files
	_startup_mode = StartupMode.LOAD if startup_load else StartupMode.NEW_GAME
	_coordinator = coordinator
	_configured = true
	return true


func configure_manual_before_start(
	profile: GameSaveStorageProfile,
	files: SaveFileOperations = null,
	coordinator: OldPineSessionLoadCoordinator = null,
) -> bool:
	if not configure_before_start(profile, files, false, coordinator):
		return false
	_startup_mode = StartupMode.MANUAL
	return true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _coordinator == null:
		_coordinator = OldPineSessionLoadCoordinator.new(
			SourceEntrySaveRepository.new(_profile, _files)
			if _startup_mode == StartupMode.MANUAL
			else GameSaveRepository.new(_profile, _files)
		)
	_autosave = GameAutosave.new(_coordinator.repository_for(GameSaveSnapshot.AUTO_SLOT_ID))
	_kept = GameAutosave.new(_coordinator.repository_for(GameSaveSnapshot.KEEP_SLOT_ID), GameSaveSnapshot.KEEP_SLOT_ID, false)
	_death_save = GameDeathSave.new(_coordinator.repository_for(GameSaveSnapshot.AUTO_SLOT_ID), _coordinator.repository_for(GameSaveSnapshot.DEATH_SLOT_ID))
	if _startup_mode == StartupMode.MANUAL:
		var manual_result: OldPineRuntimeSaveLoadResult = (
			OldPineRuntimeSaveLoadResult.success(null)
			if session_invariant_holds()
			else OldPineRuntimeSaveLoadResult.failure(
				OldPineRuntimeSaveLoadResult.Outcome.SESSION_INVARIANT_FAILED
			)
		)
		startup_completed.emit(manual_result)
		_read_scenes_ahead()
		return
	if _startup_mode == StartupMode.LOAD:
		_last_load = _coordinator.load_replacing(
			null,
			session_slot,
			staging_slot,
		)
		if _last_load.succeeded():
			_current_session = _last_load.session
		startup_completed.emit(_last_load)
		return
	# Explicit auto-start fixture mode. Public Shell always configures MANUAL.
	var result: OldPineRuntimeSaveLoadResult = _attach_new_game_session(_instantiate_new_game_session())
	startup_completed.emit(result)


## A finished autosave is told once (已自动存档, unless turned off; a failure always).
func _process(_delta: float) -> void:
	_frame.emit()
	_take_read_scenes()
	_tell_kept()
	_tell_death_save()
	var saved: GameSaveResult = null if _autosave == null else _autosave.take_finished()
	if saved == null:
		return
	if not saved.succeeded():
		_log_failed("autosave", saved)
		_tell_failed(tr("自动存档失败，原因已记入日志"), saved)
	elif AutosaveNotice.shown and _hears():
		_current_session.shared_ui().toasts().push(tr(AutosaveNotice.SAVED_LINE))


## The 决战前 save, once written, is told (always: it is asked for once, before the battle).
func _tell_kept() -> void:
	var kept: GameSaveResult = null if _kept == null else _kept.take_finished()
	if kept == null:
		return
	if not kept.succeeded():
		_log_failed("kept save", kept)
		_tell_failed(tr("「决战前」存档没能存下，原因已记入日志"), kept)
	elif _hears():
		# TRANSLATORS: native (终章 A): the save kept from before the finale's battle was written (DECISIONS「决战前存档」).
		_current_session.shared_ui().toasts().push(tr("已存下「决战前」存档"))


## The 死前存档 is told only when it could not be written (DECISIONS「死前存档」).
func _tell_death_save() -> void:
	var copied: GameSaveResult = null if _death_save == null else _death_save.take_finished()
	if copied == null or copied.succeeded():
		return
	_log_failed("death save", copied)
	# TRANSLATORS: native: the autosave could not be copied as the player died (DECISIONS「死前存档」).
	_tell_failed(tr("「死前存档」没能存下"), copied)


## A save the game made by itself was not kept (DECISIONS「存档没成要说清楚」): `line` as a toast and in
## 消息 — once nothing lies over the toasts: a fight, the menu, the death card — and under it, when it was
## the disk, what to look at there.
func _tell_failed(line: String, saved: GameSaveResult = null) -> void:
	if not _hears():
		return
	var lines: Array[ColoredLine] = [ColoredLine.new(line, ColoredLine.PLAIN)]
	if saved != null and saved.of_the_disk():
		lines.append(ColoredLine.new(ApplicationMessageCatalog.text_for(&"save.write_failure"), ColoredLine.PLAIN))
	_current_session.shared_ui().append_when_seen(lines)


## Whether a journey is there to be told: a save may end after it (back at the title).
func _hears() -> bool:
	return _current_session != null and is_instance_valid(_current_session)


## A save the game made by itself failed: the log keeps what stopped it, where in the save, and
## which values did not agree (DECISIONS「存档没成要说清楚」). Without it there was nothing to go by.
static func _log_failed(which: String, saved: GameSaveResult) -> void:
	push_warning("%s: %s %s %s" % [which, GameSaveResult.Outcome.keys()[saved.outcome], saved.path, saved.detail])


## The same of one that was not begun.
static func _log_refused(which: String, refused: OldPineSaveEligibilityResult) -> void:
	push_warning("%s: not begun, %s %s %s" % [which, OldPineSaveEligibilityResult.Outcome.keys()[refused.outcome], refused.subject_id, refused.detail])


## Waits for the autosave, the 决战前 save and the 死前存档 copy under way.
func _wait_saves() -> void:
	if _autosave != null:
		_autosave.wait()
	if _kept != null:
		_kept.wait()
	if _death_save != null:
		_death_save.wait()


func _exit_tree() -> void:
	_wait_saves()
	# Nothing is left loading on a worker thread when the game closes.
	if _coordinator != null:
		_coordinator.wait_for_reads()
	for path: String in _scenes_asked:
		ResourceLoader.load_threaded_get(path)
	_scenes_asked.clear()
	_scenes_held.clear()


## How long a start builds the world per frame (the feel's session_start_slice_ms; 0 in the
## suites: the start is one frame and its result comes within the deferred call).
func _start_slice_usec() -> int:
	return roundi(GameContent.catalog().pacing().feel.session_start_slice_seconds * 1000000.0)


## A start in slices lets the frame that asked for it draw first (the title's first burn).
func _let_frame_draw() -> void:
	if _start_slice_usec() > 0:
		await _frame


## Every map's scene asked of the worker threads (the starts go in slices only).
func _read_scenes_ahead() -> void:
	if _start_slice_usec() <= 0 or _current_session != null or not _scenes_asked.is_empty() or not _scenes_held.is_empty():
		return
	for map: MapDefinition in GameContent.catalog().maps():
		if ResourceLoader.load_threaded_request(map.scene_path, "PackedScene") == OK:
			_scenes_asked.append(map.scene_path)


## The scenes read so far are taken; once a journey stands none is held.
func _take_read_scenes() -> void:
	for i: int in range(_scenes_asked.size() - 1, -1, -1):
		var path: String = _scenes_asked[i]
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var scene: PackedScene = ResourceLoader.load_threaded_get(path) as PackedScene if status == ResourceLoader.THREAD_LOAD_LOADED else null
		if scene != null and _current_session == null:
			_scenes_held[path] = scene
		_scenes_asked.remove_at(i)
	if _current_session != null and not _scenes_held.is_empty():
		_scenes_held.clear()


## How many map scenes are read ahead and held now.
func scenes_read_ahead() -> int:
	return _scenes_held.size()


func autosave() -> GameAutosave:
	return _autosave


## The 决战前 save (DECISIONS「决战前存档」): an act's keep_save writes through it.
func kept_save() -> GameAutosave:
	return _kept


## The Session in the slot from now on: the autosave follows it. A New Game's first moment
## saves; a loaded one's interval starts with the load, its slots have nothing to add yet.
func _session_began(session: WorldSessionController, loaded: bool) -> void:
	# The stance is no save's: every character, new or loaded, starts at 攻 (DECISIONS「姿态整记」).
	BattlePace.stance = CombatStance.Value.ATTACK
	CombatArtReminder.muted.clear()
	# What the menu's check of a slot kept for 继续 is not needed once a session runs.
	GameSaveRepository.forget_checked()
	session.autosave_moment.connect(_on_autosave_moment.bind(session), CONNECT_DEFERRED)
	session.quiet_moment.connect(_on_quiet_moment.bind(session), CONNECT_DEFERRED)
	# Not deferred: the world is taken as the act's step finds it, before the steps after it.
	session.keep_save_requested.connect(_on_keep_save.bind(session))
	session.epilogue_ended.connect(_on_epilogue_ended.bind(session), CONNECT_DEFERRED)
	session.player_died.connect(_on_player_died.bind(session))
	if loaded:
		_autosave.restart_interval()
	else:
		_autosave.restart_interval(-1)


func _on_autosave_moment(session: WorldSessionController) -> void:
	if session == _current_session and not _request_pending:
		_autosave.begin(session)


## A moment that waited (GameAutosave.WAITED: the player in a doorway, someone making a thing
## for them) is not tried while the player walks (the capture's long frame would fall on a
## step): it is taken at the next map change, fight's end or window opened (审查修补 X).
func _on_quiet_moment(session: WorldSessionController) -> void:
	if session != _current_session or _request_pending:
		return
	if _autosave.waiting():
		_autosave.begin(session)


## An ending that ends the journey (终章 C, the player stayed in the ice; DECISIONS「结局讲述」): the
## shell takes the game back to the main menu (the 决战前 save is still there).
signal journey_ended


func _on_epilogue_ended(final: bool, session: WorldSessionController) -> void:
	if final and session == _current_session:
		journey_ended.emit()


## The death card comes up (DECISIONS「死前存档」): the autosave, once the one under way is written,
## is copied as it lies on disk.
func _on_player_died(corpse_id: StringName, session: WorldSessionController) -> void:
	if session != _current_session or _request_pending or _death_save == null:
		return
	_autosave.wait()
	_death_save.begin(session, corpse_id)


## The 死前存档 (DECISIONS「死前存档」).
func death_save() -> GameDeathSave:
	return _death_save


## An act's `keep_save` (DECISIONS「决战前存档」): the 决战前 slot, now; what the NPCs make for
## the player is done first, as for a Save. It never waits for a later moment: the act's next
## steps are the point of no return (下了决战), so a 决战前 save taken after them would not be one.
func _on_keep_save(session: WorldSessionController) -> void:
	if session != _current_session or _request_pending or _kept == null:
		return
	if OldPineSaveEligibility.inspect(session, true).allowed():
		session.finish_npc_work()
	if not _kept.begin(session):
		_kept.restart_interval() # No waiting moment is kept for it.
		# Said once, here: a capture that failed left its result behind, taken now so _tell_kept()
		# does not say it again.
		var failed: GameSaveResult = _kept.take_finished()
		if failed != null:
			_log_failed("kept save", failed)
		else:
			_log_refused("kept save", OldPineSaveEligibility.inspect(session))
		_tell_failed(tr("「决战前」存档没能存下，原因已记入日志"), failed)


func current_session() -> WorldSessionController:
	return _current_session


func last_save_result() -> OldPineRuntimeSaveLoadResult:
	return _last_save


func last_load_result() -> OldPineRuntimeSaveLoadResult:
	return _last_load


func last_new_game_result() -> OldPineRuntimeSaveLoadResult:
	return _last_new_game


func last_end_session_result() -> OldPineRuntimeSaveLoadResult:
	return _last_end_session


func is_configured() -> bool:
	return _configured


func storage_profile_id() -> StringName:
	return _profile.profile_id if _profile != null else &""


func request_pending() -> bool:
	return _request_pending


func session_invariant_holds() -> bool:
	if session_slot == null or staging_slot == null or staging_slot.get_child_count() != 0:
		return false
	if _current_session == null:
		return session_slot.get_child_count() == 0
	return (
		session_slot.get_child_count() == 1
		and session_slot.get_child(0) == _current_session
		and _current_session.get_parent() == session_slot
		and _current_session.is_initialized()
		and _current_session.active_map_child_count() == 1
	)


func request_slot_inspection() -> bool:
	if not _empty_session_invariant_holds() or not _begin_request():
		return false
	call_deferred("_execute_slot_inspection")
	return true


## The slots' rows as the last inspection read them.
func slots() -> Array[GameSaveSlotSummary]:
	return _slots


## Whether a save the game makes by itself (the autosave, 决战前, the 死前存档 copy) is being
## written now, on its own thread.
func saves_under_way() -> bool:
	return (_autosave != null and _autosave.running()) or (_kept != null and _kept.running()) or (_death_save != null and _death_save.running())


## The slots' rows now (once the autosave under way is done).
func read_slots() -> Array[GameSaveSlotSummary]:
	_wait_saves()
	_slots = _coordinator.slot_summaries()
	return _slots


## The autosave before the last one (its .bak), for the list's 上一份自动存档 row.
func previous_autosave() -> GameSaveSlotSummary:
	_autosave.wait()
	return _coordinator.repository_for(GameSaveSnapshot.AUTO_SLOT_ID).read_backup_summary()


## The autosave's row now.
func autosave_row() -> GameSaveSlotSummary:
	_autosave.wait()
	return _coordinator.repository_for(GameSaveSnapshot.AUTO_SLOT_ID).read_summary()


func selected_slot() -> StringName:
	return _coordinator.selected_slot()


func request_new_game(display_name: String, gender: StringName) -> bool:
	if not NamePolicy.is_valid(display_name) or gender not in [CharacterState.GENDER_MALE, CharacterState.GENDER_FEMALE]:
		return false
	if not _empty_session_invariant_holds() or not _begin_request():
		return false
	call_deferred("_execute_new_game", display_name, gender)
	return true


## Whether Save, Load or the recovery can go to `slot_id` (none: the slot selected).
func _select_for_request(slot_id: StringName) -> bool:
	if slot_id.is_empty() or _coordinator.select_slot(slot_id):
		return true
	_request_pending = false
	return false


func request_continue(slot_id: StringName = &"") -> bool:
	if not _empty_session_invariant_holds() or not _begin_request() or not _select_for_request(slot_id):
		return false
	call_deferred("_execute_continue")
	return true


func request_recovery(source: int, slot_id: StringName = &"") -> bool:
	if (
		not GameSaveRecoverySource.is_valid(source)
		or not _empty_session_invariant_holds()
		or not _begin_request()
		or not _select_for_request(slot_id)
	):
		return false
	call_deferred("_execute_recovery", source)
	return true


func request_end_session() -> bool:
	if _current_session == null or not _begin_request():
		return false
	call_deferred("_execute_end_session")
	return true


func request_save(slot_id: StringName = &"") -> bool:
	if not _begin_request() or not _select_for_request(slot_id):
		return false
	# A making or a test under way is finished first (the thing handed over, the deed told):
	# 等一会儿再存档 could not be waited out on 系统, where the world stands still. Only when
	# nothing else refuses the save: a refused one hands over nothing.
	if _current_session != null and is_instance_valid(_current_session) and OldPineSaveEligibility.inspect(_current_session, true).allowed():
		_current_session.finish_npc_work()
	call_deferred("_execute_save")
	return true


## The window is being closed over the journey (DECISIONS「关窗口先存一份」): what 存档 does, into the
## autosave's slot, at once and whenever the last one was; the slot the player saves in stays theirs.
## Ends in save_completed. False when there is nothing to wait for: last_save_result() then says what
## refused it, or is null where there is no autosave.
func request_closing_save() -> bool:
	_last_save = null
	if _current_session == null or GameContent.catalog().pacing().autosave_min_seconds <= 0 or _current_session.player_runtime() == null:
		return false
	var eligibility: OldPineSaveEligibilityResult = OldPineSaveEligibility.inspect(_current_session, true)
	# The autosave's slot is always someone alive (GameAutosave).
	if eligibility.allowed() and _current_session.player_runtime().state.ghost:
		eligibility = OldPineSaveEligibilityResult.block(OldPineSaveEligibilityResult.Outcome.GHOST, _current_session.player_runtime().character_id)
	if not eligibility.allowed():
		_log_refused("closing save", eligibility)
		_last_save = OldPineRuntimeSaveLoadResult.failure(OldPineRuntimeSaveLoadResult.Outcome.SAVE_BLOCKED)
		_last_save.eligibility = eligibility
		return false
	if not _begin_request(true):
		return false
	_current_session.finish_npc_work()
	call_deferred("_execute_closing_save")
	return true


## A Load in play (DECISIONS「存档位」): the save replaces the Session standing here, which goes
## on as it was if the save fails. `source` a recovery source, for the 上一份自动存档 row.
func request_load(slot_id: StringName = &"", source: int = -1) -> bool:
	if not _begin_request() or not _select_for_request(slot_id):
		return false
	call_deferred("_execute_load", source)
	return true


## What the main menu says of `slot_id` instead of the newest (a row that does not load).
func request_slot_inspection_of(slot_id: StringName) -> bool:
	if not _empty_session_invariant_holds() or not _begin_request() or not _select_for_request(slot_id):
		return false
	call_deferred("_execute_slot_inspection", false)
	return true


## The main menu's look at the saves (at boot, back from a journey): a whole save is decoded
## and checked, seconds for a big one, so a start in slices does it on a worker thread while
## the busy note animates (owner, 2026-11-07: 回到主菜单 froze).
func _execute_slot_inspection(newest: bool = true) -> void:
	if _start_slice_usec() <= 0:
		_slots = _coordinator.slot_summaries()
		if newest:
			_coordinator.select_slot(GameSaveSlotSummary.newest(_slots, _coordinator.selected_slot()))
		var inspected: GameSaveSlotInspectionResult = _coordinator.inspect_slot()
		_request_pending = false
		slot_inspection_completed.emit(inspected)
		return
	await _let_frame_draw()
	var out: Array = await _coordinator.inspect_aside(newest, _start_slice_usec(), _frame)
	_slots = out[0]
	_coordinator.select_slot(out[1])
	var result: GameSaveSlotInspectionResult = out[2]
	_request_pending = false
	slot_inspection_completed.emit(result)


func _execute_new_game(display_name: String, gender: StringName) -> void:
	await _let_frame_draw()
	_last_new_game = await _create_new_game(display_name, gender)
	_request_pending = false
	new_game_completed.emit(_last_new_game)


func _execute_continue() -> void:
	await _let_frame_draw()
	_last_load = await _coordinator.load_replacing_in_slices(null, session_slot, staging_slot, _start_slice_usec(), _frame)
	if _last_load.succeeded():
		_current_session = _last_load.session
		if not session_invariant_holds():
			_discard_current_session()
			_last_load = OldPineRuntimeSaveLoadResult.failure(
				OldPineRuntimeSaveLoadResult.Outcome.SESSION_INVARIANT_FAILED
			)
		else:
			_session_began(_current_session, true)
	_request_pending = false
	continue_completed.emit(_last_load)


func _execute_recovery(source: int) -> void:
	await _let_frame_draw()
	_last_load = await _coordinator.load_recovery_replacing_in_slices(
		source,
		null,
		session_slot,
		staging_slot,
		_start_slice_usec(),
		_frame,
	)
	if _last_load.succeeded():
		_current_session = _last_load.session
		if not session_invariant_holds():
			_discard_current_session()
			_last_load = OldPineRuntimeSaveLoadResult.failure(
				OldPineRuntimeSaveLoadResult.Outcome.SESSION_INVARIANT_FAILED
			)
		else:
			_session_began(_current_session, true)
	_request_pending = false
	recovery_completed.emit(_last_load)


func _execute_end_session() -> void:
	# 正在返回主菜单…… is on the screen before the world is taken down.
	await _let_frame_draw()
	var session: WorldSessionController = _current_session
	if session == null or not session_invariant_holds():
		_last_end_session = OldPineRuntimeSaveLoadResult.failure(
			OldPineRuntimeSaveLoadResult.Outcome.SESSION_INVARIANT_FAILED
		)
	else:
		# A start in slices takes the world down in slices too (WorldSessionController.take_down_slice()).
		var slice: int = _start_slice_usec()
		if slice > 0:
			while not session.take_down_slice(slice):
				await _frame
		session_slot.remove_child(session)
		_current_session = null
		session.queue_free()
		_last_end_session = OldPineRuntimeSaveLoadResult.success(null)
		_read_scenes_ahead()
	_request_pending = false
	end_session_completed.emit(_last_end_session)


## Into the slot selected, or `slot_id` when one is named.
func _execute_save(slot_id: StringName = &"") -> void:
	# 正在存档…… is on the screen first; the writing goes on beside the frames.
	await _let_frame_draw()
	_last_save = await _coordinator.save_current_aside(_current_session, _start_slice_usec(), _frame, slot_id)
	if not _last_save.succeeded():
		push_warning("save: %s" % _last_save.save_failure())
	_request_pending = false
	save_completed.emit(_last_save)


## The save under way goes first here too, waited for over frames.
func _execute_closing_save() -> void:
	while saves_under_way():
		await _frame
	_execute_save(GameSaveSnapshot.AUTO_SLOT_ID)


func _execute_load(source: int = -1) -> void:
	await _let_frame_draw()
	if source < 0:
		_last_load = await _coordinator.load_replacing_in_slices(_current_session, session_slot, staging_slot, _start_slice_usec(), _frame)
	else:
		_last_load = await _coordinator.load_recovery_replacing_in_slices(source, _current_session, session_slot, staging_slot, _start_slice_usec(), _frame)
	if _last_load.succeeded():
		_current_session = _last_load.session
		_session_began(_current_session, true)
	elif _last_load.outcome == OldPineRuntimeSaveLoadResult.Outcome.ROLLBACK_FAILED:
		# Neither world stands: the main menu, not a frozen one.
		_discard_current_session()
	_request_pending = false
	load_completed.emit(_last_load)


## New Game opens on the theme story's card over the world (DECISIONS「开场卡片」); a suite that
## drives the world from its first moment through the shell turns it off (PublicNewGameTestFixture).
var opening_card: bool = true


func _create_new_game(display_name: String, gender: StringName) -> OldPineRuntimeSaveLoadResult:
	var session: WorldSessionController = _instantiate_new_game_session()
	if session == null:
		return OldPineRuntimeSaveLoadResult.failure(OldPineRuntimeSaveLoadResult.Outcome.NEW_GAME_FAILED)
	if not session.configure_source_entry(display_name, gender):
		_discard_session(session)
		return OldPineRuntimeSaveLoadResult.failure(OldPineRuntimeSaveLoadResult.Outcome.NEW_GAME_FAILED)
	if opening_card:
		session.request_opening_card()
	# Its start goes over frames while the title plays (DECISIONS「加载画面」).
	session.start_slice_usec = _start_slice_usec()
	var refused: OldPineRuntimeSaveLoadResult = _place_new_game_session(session)
	if refused != null:
		return refused
	if not session.start_finished():
		await session.start_done
	return _adopt_new_game_session(session)


func _attach_new_game_session(session: WorldSessionController) -> OldPineRuntimeSaveLoadResult:
	var refused: OldPineRuntimeSaveLoadResult = _place_new_game_session(session)
	return refused if refused != null else _adopt_new_game_session(session)


## The new session goes beneath the committed slot, where it starts (null), or why not.
func _place_new_game_session(session: WorldSessionController) -> OldPineRuntimeSaveLoadResult:
	if _current_session != null or session_slot.get_child_count() != 0 or staging_slot.get_child_count() != 0:
		_discard_session(session)
		return OldPineRuntimeSaveLoadResult.failure(
			OldPineRuntimeSaveLoadResult.Outcome.SESSION_INVARIANT_FAILED
		)
	if session == null:
		return OldPineRuntimeSaveLoadResult.failure(
			OldPineRuntimeSaveLoadResult.Outcome.NEW_GAME_FAILED
		)
	# New Game initializes beneath the committed slot after explicit user intent (within
	# add_child, or over frames with a start_slice_usec). Host authority remains null until
	# the graph validates; a failed graph is detached before the deferred request completes.
	session_slot.add_child(session)
	return null


## Once its start is over, the new session becomes the Host's, or is discarded.
func _adopt_new_game_session(session: WorldSessionController) -> OldPineRuntimeSaveLoadResult:
	if not session.is_initialized() or session.active_map_child_count() != 1:
		_discard_session(session)
		return OldPineRuntimeSaveLoadResult.failure(
			OldPineRuntimeSaveLoadResult.Outcome.NEW_GAME_FAILED
		)
	_current_session = session
	if not session_invariant_holds():
		_discard_current_session()
		return OldPineRuntimeSaveLoadResult.failure(
			OldPineRuntimeSaveLoadResult.Outcome.SESSION_INVARIANT_FAILED
		)
	_session_began(session, false)
	return OldPineRuntimeSaveLoadResult.success(session)


func _instantiate_new_game_session() -> WorldSessionController:
	return SESSION_SCENE.instantiate() as WorldSessionController


func _discard_current_session() -> void:
	var session: WorldSessionController = _current_session
	_current_session = null
	_discard_session(session)


func _discard_session(session: WorldSessionController) -> void:
	if session == null:
		return
	if session.get_parent() != null:
		session.get_parent().remove_child(session)
	session.queue_free()


## Whatever is asked comes after the autosave (and a 决战前 save) under way: waited for here, or by the
## one who asks (`aside`), over frames, so that the window still answers.
func _begin_request(aside: bool = false) -> bool:
	if _request_pending or _coordinator == null:
		return false
	_request_pending = true
	if not aside:
		_wait_saves()
	return true


func _empty_session_invariant_holds() -> bool:
	return _current_session == null and session_invariant_holds()
