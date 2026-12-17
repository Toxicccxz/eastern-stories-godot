extends SceneTree

## Runs test suites. tools/ci/verify.py runs every *_test.gd this way, one per process.
## Usage: godot --headless --path game --script res://tests/run_suite.gd -- <path>...
## Each path is a *_test.gd script or a directory searched recursively for *_test.gd.
## A suite fails on any script error it logs: such an error ends only the helper it is
## in, and the suite would still report PASS. It fails too on any ERROR or SHADER ERROR (an
## engine error, a push_error()) it does not declare in EXPECTED_ERRORS (SuiteErrors).
## verify.py judges the error lines outside this runner's hearing: before "[gate] listening"
## and after the summary.


class ScriptErrors extends Logger:
	## Every SCRIPT ERROR, and every other error the engine or a push_error() logs: ERROR
	## and SHADER ERROR lines. Warnings are not counted.
	var _mutex: Mutex = Mutex.new()
	var _count: int = 0
	var _errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		if error_type == ERROR_TYPE_SCRIPT:
			_count += 1
		else:
			_errors.append("%s %s @ %s" % [
				"SHADER ERROR" if error_type == ERROR_TYPE_SHADER else "ERROR",
				(rationale if not rationale.is_empty() else code).strip_edges().replace("
", " "),
				ScriptErrors._where(function, file, line, script_backtraces),
			])
		_mutex.unlock()

	## The first script frame when there is one (a push_error() names its caller), else the
	## engine source line.
	static func _where(function: String, file: String, line: int, script_backtraces: Array) -> String:
		for backtrace: Variant in script_backtraces:
			var frames: ScriptBacktrace = backtrace as ScriptBacktrace
			if frames != null and frames.get_frame_count() > 0:
				return "%s:%d" % [frames.get_frame_file(0), frames.get_frame_line(0)]
		return "%s:%d (%s)" % [file, line, function]

	func count() -> int:
		_mutex.lock()
		var value: int = _count
		_mutex.unlock()
		return value

	func error_count() -> int:
		_mutex.lock()
		var value: int = _errors.size()
		_mutex.unlock()
		return value

	func errors_since(start: int) -> Array[String]:
		_mutex.lock()
		var value: Array[String] = _errors.slice(start)
		_mutex.unlock()
		return value


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var suite_paths: Array[String] = []
	for argument: String in OS.get_cmdline_user_args():
		_collect(_as_resource_path(argument), suite_paths)
	if suite_paths.is_empty():
		printerr("usage: --script res://tests/run_suite.gd -- <suite.gd | directory>...")
		quit(2)
		return

	# Suites build many worlds; parse each map scene once per process.
	WorldSessionController.keep_map_scenes = true
	# 战斗决策层 1B: the suites drive fights with advance_scheduler(); the clock rolls on (自动).
	BattlePace.manual_turns = false
	# 战斗演出 B: the suites lay the stage at once (the opening has its own suite).
	BattlePace.opening = BattlePace.Opening.OFF
	# The card after a spar holds world time until it is closed: a suite's spar goes on without it
	# (spar_summary_test turns it on).
	SparSummaryPanel.shown_in_play = false
	TestFeel.turn_off()
	TestAway.turn_off()
	TestAlert.turn_off()
	TestDay.turn_off()
	TestDeath.turn_off()
	TestAging.turn_off()
	TestSettle.turn_off()
	var assertions: int = 0
	var failures: Array[String] = []
	var script_errors := ScriptErrors.new()
	OS.add_logger(script_errors)
	print("[gate] listening")
	for path: String in suite_paths:
		# From before the load: an error loading the suite's own resources is the suite's.
		var engine_errors_before: int = script_errors.error_count()
		var script: Script = load(path) as Script
		if script == null or not script.can_instantiate():
			failures.append("%s: cannot load or instantiate" % path)
			continue
		var suite: Object = script.new()
		if not suite.has_method("run_all"):
			failures.append("%s: no run_all()" % path)
			continue
		# 击倒后 at 直接了结 (DECISIONS「了结 / 放过」): the suites pin ES2's rules, where one
		# killed who falls dies on the next blow; spare_or_finish_test turns on 询问.
		BattlePace.after_knockout = BattlePace.AfterKnockout.FINISH
		var arguments: Array = [self] if _run_all_argument_count(suite) == 1 else []
		var started_msec: int = Time.get_ticks_msec()
		var errors_before: int = script_errors.count()
		var result: Dictionary = SuiteResult.checked(path.get_file().get_basename(), await suite.callv("run_all", arguments))
		# A shell started without test settings reads the developer's own file, 界面缩放
		# included: no suite hands a scaled window on to the next.
		root.content_scale_factor = 1.0
		var suite_failures: Array = result["failures"]
		if script_errors.count() > errors_before:
			suite_failures.append("%d script error(s) (see SCRIPT ERROR above)" % (script_errors.count() - errors_before))
		suite_failures.append_array(SuiteErrors.judge(script_errors.errors_since(engine_errors_before), SuiteErrors.expected_of(script)))
		assertions += int(result.get("assertions", 0))
		for failure: Variant in suite_failures:
			failures.append("%s: %s" % [path.get_file(), str(failure)])
		print("%s  %d assertions, %d failures, %d ms" % [
			path, int(result.get("assertions", 0)), suite_failures.size(),
			Time.get_ticks_msec() - started_msec,
		])

	# An error a worker thread logs after the last suite was judged (a save still writing)
	# is nobody's to declare: it fails the run.
	var judged: int = script_errors.error_count()
	await process_frame
	for late: String in script_errors.errors_since(judged):
		failures.append("after the last suite: %s" % late)
	OS.remove_logger(script_errors)
	for failure: String in failures:
		printerr(failure)
	print("%s: %d suite(s), %d assertions, %d failure(s)" % [
		"PASS" if failures.is_empty() else "FAIL", suite_paths.size(), assertions, failures.size(),
	])
	quit(0 if failures.is_empty() else 1)


func _as_resource_path(argument: String) -> String:
	if argument.begins_with("res://"):
		return argument
	var relative: String = argument.replace("\\", "/").trim_prefix("./").trim_prefix("game/")
	return "res://" + relative


func _collect(path: String, into: Array[String]) -> void:
	if DirAccess.dir_exists_absolute(path):
		var directory: DirAccess = DirAccess.open(path)
		for file: String in directory.get_files():
			if file.ends_with("_test.gd"):
				into.append(path.path_join(file))
		for child: String in directory.get_directories():
			_collect(path.path_join(child), into)
		return
	into.append(path)


func _run_all_argument_count(suite: Object) -> int:
	for method: Dictionary in suite.get_method_list():
		if method["name"] == "run_all":
			return (method["args"] as Array).size()
	return 0
